import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'backup_recovery_service.dart';

/// Keeps the last days of [debugPrint] output on this device, so a user can
/// choose to hand it over when something goes wrong. Nothing is ever sent.
///
/// What it must never hold: book titles, file names or paths, and text from
/// books or notes. Call sites leave those out (§2.2.4); [redact] catches what
/// arrives inside exception messages.
class DiagnosticLog {
  DiagnosticLog({
    Future<Directory> Function() directory = getApplicationSupportDirectory,
    DateTime Function() now = DateTime.now,
  })  : _parent = directory,
        _now = now;

  static const int _daysKept = 3;

  /// A day's file starts over at this size, keeping one older part.
  @visibleForTesting
  static int maxFileBytes = 256 * 1024;

  final Future<Directory> Function() _parent;
  final DateTime Function() _now;

  late final Future<Directory> _directory = _open();
  final _pending = StringBuffer();
  Timer? _timer;
  Future<void> _writes = Future<void>.value();

  /// Starts recording everything printed on the main isolate.
  void attach() {
    final console = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message == null) return console(message, wrapWidth: wrapWidth);
      final clean = redact(message);
      add(clean);
      // A release build prints to the system log, which others can read too.
      console(kDebugMode ? message : clean, wrapWidth: wrapWidth);
    };
  }

  /// Records [message], already redacted.
  @visibleForTesting
  void add(String message) {
    _pending.writeln('${_now().toIso8601String()} $message');
    _timer ??= Timer(const Duration(seconds: 1), () => unawaited(flush()));
  }

  Future<void> flush() {
    _timer?.cancel();
    _timer = null;
    return _writes = _writes.then((_) => _write());
  }

  Future<void> _write() async {
    if (_pending.isEmpty) return;
    final text = _pending.toString();
    _pending.clear();
    try {
      final directory = await _directory;
      final day = _dayOf(_now());
      final file = File(p.join(directory.path, '$day.log'));
      if (await file.exists() && await file.length() > maxFileBytes) {
        await file.rename(p.join(directory.path, '$day.1.log'));
      }
      await file.writeAsString(text, mode: FileMode.append, flush: true);
    } catch (_) {
      // Printing the failure would log it, and fail again.
    }
  }

  Future<Directory> _open() async {
    final directory = Directory(p.join((await _parent()).path, 'logs'));
    await directory.create(recursive: true);
    final now = _now();
    final oldest =
        _dayOf(DateTime(now.year, now.month, now.day - (_daysKept - 1)));
    await for (final entry in directory.list()) {
      if (entry is File && p.basename(entry.path).compareTo(oldest) < 0) {
        await entry.delete();
      }
    }
    return directory;
  }

  static String _dayOf(DateTime d) => d.toIso8601String().substring(0, 10);

  /// Writes the log to a temporary file to hand on and returns its path. The
  /// next launch removes it, like every export.
  Future<String> export({String details = ''}) async {
    await flush();
    final source = (await _directory).path;
    final target = p.join((await getTemporaryDirectory()).path,
        '${BackupRecoveryService.exportFilePrefix}log_${_now().millisecondsSinceEpoch}.txt');
    final header = '$details\n${Platform.operatingSystem} '
        '${Platform.operatingSystemVersion}\n\n';
    await Isolate.run(() => _join(source, target, header));
    return target;
  }

  static void _join(String source, String target, String header) {
    // "2026-12-29.1.log" is older than "2026-12-29.log", and sorts before it.
    final files = Directory(source).listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    File(target).writeAsStringSync(
        header + [for (final file in files) file.readAsStringSync()].join());
  }

  static final _stackLine =
      RegExp(r'^\s*(#\d+\s|build_id:|isolate_dso_base:|vm_dso_base:)');

  /// Order matters: whatever runs to the end of the line comes first.
  static final _private = [
    // sqflite appends the statement and its values.
    RegExp(r"\bsql '.*|\bargs \[.*"),
    RegExp(r'\b[A-Za-z][A-Za-z0-9+.-]*://.*'),
    // Android document ids: "primary:Books/x.txt", "1A2B-3C4D:x.txt".
    RegExp(r'\b(primary|raw|msf|home|[0-9A-F]{4}-[0-9A-F]{4})(:|%3A).*'),
    // File names may contain spaces and quotes, so nothing marks their end.
    RegExp(r'(?<![\w.:/])/(data|storage|sdcard|mnt|var|private|Users|home|tmp)/.*'),
    RegExp(r'\b[A-Za-z]:[\\/].*'),
    RegExp(r'".*"|“.*”|《.*》|「.*」'),
    // Not after a letter (don't) and not "type 'int'" in a cast error.
    RegExp(r"(?<![A-Za-z])(?<!\btype )'.*'"),
  ];

  /// Removes what could identify a book. Only the first line and stack frames
  /// survive: the lines between hold excerpts of what failed to parse.
  @visibleForTesting
  static String redact(String message) {
    final lines = message.split('\n');
    var first = lines.first;
    for (final pattern in _private) {
      first = first.replaceAll(pattern, '<removed>');
    }
    return [first, ...lines.skip(1).where(_stackLine.hasMatch)].join('\n');
  }
}
