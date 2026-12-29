/// The diagnostic log is handed to other people, so the redaction rules are
/// checked against the shapes real error messages have.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/backup_recovery_service.dart';
import 'package:nyan_read/core/services/diagnostic_log.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('redact', () {
    const secret = '秘密 Book';
    final leaks = {
      'file system':
          "PathNotFoundException: Cannot open file, path = '/storage/emulated/0/My Books/$secret's.txt' (OS Error: No such file, errno = 2)",
      'Android errno':
          'PlatformException(error, /storage/emulated/0/$secret.txt: open failed: ENOENT, null, null)',
      'content uri':
          'Unable to open Uri: content://com.android.externalstorage.documents/tree/primary%3A$secret',
      'document id': 'Missing file for primary:Documents/$secret.txt at x',
      'SD card id': 'Missing file for 1A2B-3C4D:$secret.txt',
      'Windows path': r'Cannot rename C:\Users\me\' '$secret.db',
      'sqlite':
          "DatabaseException(UNIQUE constraint failed: books.id (code 1555)) sql 'INSERT INTO books VALUES (?)' args [1, $secret]",
      'parse excerpt':
          'FormatException: Unexpected character (at character 3)\n{"title": "$secret"}\n  ^',
      'quoted': 'Bad title "$secret"',
      'book marks': '打不开《$secret》',
    };
    leaks.forEach((name, message) {
      test(name, () {
        final clean = DiagnosticLog.redact(message);
        expect(clean, isNot(contains('秘密')));
        expect(clean, isNot(contains('Book')));
        expect(clean.trim(), isNotEmpty);
      });
    });

    test('what a developer needs stays', () {
      const stack = '#0      main (package:nyan_read/main.dart:12:3)\n'
          '#1      _rootRun (dart:async/zone.dart:1525:13)';
      expect(
          DiagnosticLog.redact(
              "type 'int' is not a subtype of type 'String'\n$stack"),
          "type 'int' is not a subtype of type 'String'\n$stack");
      expect(DiagnosticLog.redact("PDF can't open, don't retry (PdfError)"),
          "PDF can't open, don't retry (PdfError)");
      expect(
          DiagnosticLog.redact(leaks['sqlite']!),
          startsWith(
              'DatabaseException(UNIQUE constraint failed: books.id (code 1555))'));
    });
  });

  group('files', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('nyan_log_');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              (_) async => dir.path);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    DiagnosticLog log(DateTime now) =>
        DiagnosticLog(directory: () async => dir, now: () => now);

    test('keeps three days and exports them oldest first', () async {
      for (final day in [26, 27, 28, 29]) {
        await (log(DateTime(2026, 12, day))..add('day $day')).flush();
      }
      final path = await log(DateTime(2026, 12, 29)).export(details: 'v1');
      final text = File(path).readAsStringSync();
      expect(text, startsWith('v1\n'));
      expect(text, isNot(contains('day 26')));
      expect(RegExp(r'day \d+').allMatches(text).map((m) => m[0]),
          ['day 27', 'day 28', 'day 29']);

      BackupRecoveryService.cacheCleanupTask(dir.path);
      expect(File(path).existsSync(), isFalse);
      expect(Directory(p.join(dir.path, 'logs')).listSync(), hasLength(3));
    });

    test('a noisy day stays bounded and keeps its latest lines', () async {
      final before = DiagnosticLog.maxFileBytes;
      DiagnosticLog.maxFileBytes = 1000;
      addTearDown(() => DiagnosticLog.maxFileBytes = before);
      final noisy = log(DateTime(2026, 12, 29));
      for (var i = 0; i < 100; i++) {
        noisy.add('line $i ${'x' * 80}');
        await noisy.flush();
      }
      final text = File(await noisy.export()).readAsStringSync();
      expect(text.length, lessThan(3000));
      expect(text, contains('line 99 '));
      expect(text.indexOf('line 98 '), lessThan(text.indexOf('line 99 ')));
    });

    test('attach records what is printed, redacted', () async {
      final console = debugPrint;
      addTearDown(() => debugPrint = console);
      final subject = log(DateTime(2026, 12, 29))..attach();
      debugPrint('opened "Dune"');
      debugPrint = console;
      final text = File(await subject.export()).readAsStringSync();
      expect(text, contains('opened <removed>'));
      expect(text, isNot(contains('Dune')));
    });
  });

  test('font licences: a name, a blank line, LF only (Flutter splits on it)',
      () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final file in Directory('assets/licenses').listSync()) {
      final text = (file as File).readAsStringSync();
      expect(text, isNot(contains('\r')));
      expect(text, matches(RegExp(r'^[^\n]+\n\n')));
      expect(pubspec, contains('assets/licenses/${p.basename(file.path)}'));
    }
  });
}
