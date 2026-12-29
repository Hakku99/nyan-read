import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/book.dart';

/// Covers the user chose. Unlike BookCoverCache these cannot be re-derived,
/// so they live in application support, outside every cache cleanup, and the
/// book row points at them (`books.cover_path` holds the file name).
class BookCoverStore {
  BookCoverStore._();

  static const int _maxSide = 720;
  static const int _maxSourceBytes = 40 * 1024 * 1024;
  static Directory? _directory;

  /// Resolves the folder once so widgets can build paths synchronously.
  static Future<void> initialize() async {
    try {
      final root = await getApplicationSupportDirectory();
      _directory = Directory(p.join(root.path, 'book_covers'));
    } catch (e) {
      debugPrint('[BookCoverStore] unavailable (${e.runtimeType})');
    }
  }

  /// The book's chosen cover, or null when it has none.
  static File? fileFor(Book book) => fileNamed(book.coverPath);

  static File? fileNamed(String? name) {
    final directory = _directory;
    if (name == null || name.isEmpty || directory == null) return null;
    // basename: the value may come from an imported backup.
    return File(p.join(directory.path, p.basename(name)));
  }

  /// Scales the picture at [sourcePath] down and stores it. Returns the name
  /// for `cover_path`; throws [FormatException] when it is not a picture.
  static Future<String> save(String bookId, String sourcePath) =>
      _save(bookId, () => _shrink(_read(sourcePath)));

  /// As [save], for a picture out of a backup.
  static Future<String> saveBytes(String bookId, Uint8List bytes) =>
      _save(bookId, () => _shrink(bytes));

  static Future<String> _save(
      String bookId, Uint8List Function() makeJpeg) async {
    final directory = _directory;
    if (directory == null) throw const FileSystemException('No cover folder');
    final jpeg = await Isolate.run(makeJpeg);
    await directory.create(recursive: true);
    // A new name per change, so the image cache cannot serve the old picture.
    final name = '$bookId-${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(p.join(directory.path, name)).writeAsBytes(jpeg, flush: true);
    return name;
  }

  static Uint8List _read(String path) {
    final file = File(path);
    if (file.lengthSync() > _maxSourceBytes) {
      throw const FormatException('Picture too large');
    }
    return file.readAsBytesSync();
  }

  static Uint8List _shrink(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Not a picture');
    var cover = img.bakeOrientation(decoded);
    if (cover.width > _maxSide || cover.height > _maxSide) {
      cover = cover.width >= cover.height
          ? img.copyResize(cover, width: _maxSide)
          : img.copyResize(cover, height: _maxSide);
    }
    return img.encodeJpg(cover, quality: 88);
  }

  /// Deletes covers no book in [names] uses. Runs once per launch rather than
  /// on delete, so undoing a delete still finds its cover.
  static Future<void> sweepOrphans(Iterable<String?> names) async {
    final directory = _directory;
    if (directory == null) return;
    try {
      if (!await directory.exists()) return;
      final kept = names.toSet();
      await for (final entry in directory.list()) {
        if (entry is File && !kept.contains(p.basename(entry.path))) {
          await entry.delete();
        }
      }
    } catch (e) {
      debugPrint('[BookCoverStore] sweep failed (${e.runtimeType})');
    }
  }
}
