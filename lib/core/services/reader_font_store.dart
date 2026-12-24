import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The reader's own font file. One at a time: importing replaces the last.
class ReaderFontStore {
  ReaderFontStore._();

  /// Generous: a full CJK family is 15-30 MB.
  static const int _maxBytes = 64 * 1024 * 1024;

  static Future<Directory> _directory() async {
    final root = await getApplicationSupportDirectory();
    return Directory(p.join(root.path, 'fonts'));
  }

  /// Lets the user choose a font and registers it. Returns null when they
  /// cancel; throws [FormatException] when the file is not a usable font.
  static Future<({String file, String name})?> import() async {
    // Any type: Android does not know the MIME type of .otf on every device,
    // so the content decides instead.
    final picked = await FilePicker.platform.pickFiles();
    final source = picked?.files.singleOrNull;
    final path = source?.path;
    if (source == null || path == null) return null;
    if (source.size > _maxBytes) throw const FormatException('Font too large');
    final bytes = await File(path).readAsBytes();
    if (!isFontData(bytes)) throw const FormatException('Not a font file');

    // A registered family cannot be replaced, so each import gets a new name,
    // which is also the family. It is stored, so layouts stay deterministic.
    final file = 'user-font-${DateTime.now().millisecondsSinceEpoch}';
    await _register(file, bytes);
    final directory = await _directory();
    await directory.create(recursive: true);
    await File(p.join(directory.path, file)).writeAsBytes(bytes, flush: true);
    await for (final old in directory.list()) {
      if (old is File && p.basename(old.path) != file) await old.delete();
    }
    return (file: file, name: p.basenameWithoutExtension(source.name));
  }

  /// Registers the stored font [file]; false when it is gone or unreadable.
  static Future<bool> load(String file) async {
    try {
      final stored = File(p.join((await _directory()).path, file));
      await _register(file, await stored.readAsBytes());
      return true;
    } catch (e) {
      // The reader falls back to the built-in fonts.
      debugPrint('Reader font unavailable (${e.runtimeType})');
      return false;
    }
  }

  static Future<void> _register(String family, Uint8List bytes) =>
      (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();

  /// TrueType, OpenType/CFF or a collection, by signature.
  @visibleForTesting
  static bool isFontData(Uint8List bytes) =>
      bytes.length > 12 &&
      const {0x00010000, 0x4F54544F, 0x74727565, 0x74746366}
          .contains(ByteData.sublistView(bytes).getUint32(0));
}
