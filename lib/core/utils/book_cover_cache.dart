import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Disk cache for extracted book covers (AGENTS §2.4: cover cache ≤100 MB
/// with LRU eviction). Keyed by book id; one JPEG per book.
///
/// Lives under the application *cache* directory — deliberately NOT the
/// temporary directory, whose files our scavenger ages out after 24h, and
/// NOT documents, which iOS backs up to iCloud (covers are re-derivable).
/// Caveat: on Android both directories are the same `cacheDir`, so the
/// scavenger (BackupRecoveryService.cacheCleanupTask) skips `covers/`.
class BookCoverCache {
  BookCoverCache._();

  /// Also referenced by the cache scavenger, which must not age this out.
  static const String dirName = 'covers';
  static const int _maxBytes = 100 * 1024 * 1024;

  @visibleForTesting
  static Future<Directory> Function() cacheRoot = getApplicationCacheDirectory;

  static Future<File> _fileFor(String bookId) async {
    final cacheDir = await cacheRoot();
    return File(path.join(cacheDir.path, dirName, '$bookId.jpg'));
  }

  /// Returns the cached cover JPEG, or null on miss. A hit refreshes the
  /// file's mtime so LRU eviction sees it as recently used.
  static Future<Uint8List?> read(String bookId) async {
    try {
      final file = await _fileFor(bookId);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;
      // Touch for LRU; failure is harmless (eviction just sees it older).
      try {
        await file.setLastModified(DateTime.now());
      } catch (_) {}
      return bytes;
    } catch (e) {
      debugPrint('[BookCoverCache] read failed: ${e.runtimeType}');
      return null;
    }
  }

  /// What is known about the cover of [bookId]: null when nothing is, a null
  /// cover when the book was found to have none.
  static Future<({File? cover})?> lookUp(String bookId) async {
    try {
      final file = await _fileFor(bookId);
      if (!await file.exists()) return null;
      return (cover: await file.length() > 0 ? file : null);
    } catch (e) {
      debugPrint('[BookCoverCache] look-up failed: ${e.runtimeType}');
      return null;
    }
  }

  static Future<void> remove(String bookId) async {
    try {
      final file = await _fileFor(bookId);
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('[BookCoverCache] remove failed: ${e.runtimeType}');
    }
  }

  /// Deletes the covers of books that are not in [liveIds]. Run with the full
  /// shelf, public and private.
  static Future<void> sweepOrphans(Iterable<String> liveIds) async {
    try {
      final dir = Directory(path.join((await cacheRoot()).path, dirName));
      if (!await dir.exists()) return;
      final live = liveIds.toSet();
      for (final entry in await dir.list().toList()) {
        if (entry is File &&
            !live.contains(path.basenameWithoutExtension(entry.path))) {
          await entry.delete();
        }
      }
    } catch (e) {
      debugPrint('[BookCoverCache] sweep failed: ${e.runtimeType}');
    }
  }

  /// Persists [jpegBytes] for [bookId] and prunes the cache directory back
  /// under the 100 MB budget (oldest-mtime-first, in a helper isolate). Empty
  /// bytes stand for a book without a cover.
  static Future<void> write(String bookId, Uint8List jpegBytes) async {
    try {
      final file = await _fileFor(bookId);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(jpegBytes, flush: true);
      if (jpegBytes.isEmpty) return;
      final dirPath = file.parent.path;
      await Isolate.run(() => _evictLruSync(dirPath, _maxBytes, null));
    } catch (e) {
      debugPrint('[BookCoverCache] write failed: ${e.runtimeType}');
    }
  }

  /// Oldest-mtime-first prune of [dirPath] to [maxBytes]. Also used by the SAF
  /// copy cache (`BookSourceAccess`), which has the same eviction rule.
  ///
  /// [keepPath] is never deleted, even if it alone exceeds [maxBytes]: the SAF
  /// copy cache passes the file it just handed to a reader, and a book bigger
  /// than the cap must stay openable (the cap is soft for that one entry).
  static void evictLruSync(String dirPath, int maxBytes, {String? keepPath}) =>
      _evictLruSync(dirPath, maxBytes, keepPath);

  static void _evictLruSync(String dirPath, int maxBytes, String? keepPath) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return;

    final files = dir.listSync().whereType<File>().toList();
    var total = 0;
    final stats = <({File file, int size, DateTime modified})>[];
    for (final f in files) {
      try {
        final s = f.statSync();
        total += s.size;
        stats.add((file: f, size: s.size, modified: s.modified));
      } catch (_) {}
    }
    if (total <= maxBytes) return;

    stats.sort((a, b) => a.modified.compareTo(b.modified));
    for (final entry in stats) {
      if (total <= maxBytes) break;
      if (entry.file.path == keepPath) continue;
      try {
        entry.file.deleteSync();
        total -= entry.size;
      } catch (_) {}
    }
  }
}
