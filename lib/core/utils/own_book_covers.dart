import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/book.dart';
import 'book_cover_cache.dart';
import 'book_source_access.dart';

/// The covers that come inside books, for pages that show many at once.
///
/// A book is opened for its cover only when a page asks for it, one book at a
/// time; what was found, also "none", stays in [BookCoverCache].
class OwnBookCovers {
  OwnBookCovers._();

  /// Reads the cover of the EPUB at a path as JPEG. Set at start-up: the parser
  /// belongs to a module that core must not import.
  static Future<Uint8List?> Function(String path)? extractor;

  static final _known = <String, File?>{};
  static Future<void> _queue = Future<void>.value();

  // A PDF has no cover of its own: its first page may be plain text, which
  // must not show on the shelf (AGENTS.md §4.1).
  static bool mayHaveOne(Book book) => book.format.toLowerCase() == 'epub';

  /// Whether [known] has the answer for the book already.
  static bool isKnown(String bookId) => _known.containsKey(bookId);

  static File? known(String bookId) => _known[bookId];

  /// The cover file, or null without one. [isWanted] is asked when the book's
  /// turn comes: a cover scrolled past is not worth opening the book for.
  static Future<File?> load(Book book, {required bool Function() isWanted}) async {
    final id = book.id;
    if (!isKnown(id)) await _readCache(id);
    if (!isKnown(id)) {
      await (_queue = _queue.then((_) async {
        if (isKnown(id) || !isWanted()) return;
        await _extract(book);
      }));
    }
    return _known[id];
  }

  static Future<void> _readCache(String id) async {
    final entry = await BookCoverCache.lookUp(id);
    if (entry != null) _known[id] = entry.cover;
  }

  static Future<void> _extract(Book book) async {
    final extract = extractor;
    if (extract == null) return;
    try {
      final source = await BookSourceAccess.prepareReadableFile(
        book,
        extension: '.epub',
        // A look at the cover must not push books being read out of the cache.
        keepCopy: false,
      );
      try {
        await remember(book.id, await extract(source.path));
      } finally {
        if (source.isTemporary) {
          try {
            await File(source.path).delete();
          } catch (_) {
            // Leftovers age out with the other temporary files.
          }
        }
      }
    } catch (e) {
      // Not written down: the file may be back at the next start.
      debugPrint('[OwnBookCovers] cover unreadable (${e.runtimeType})');
      _known[book.id] = null;
    }
  }

  /// Stores what was found in a book; null when it has no cover.
  static Future<void> remember(String bookId, Uint8List? jpeg) async {
    await BookCoverCache.write(bookId, jpeg ?? Uint8List(0));
    _known.remove(bookId);
    await _readCache(bookId);
  }

  /// Drops the covers of books that are gone.
  static Future<void> forget(Iterable<String> bookIds) async {
    for (final id in bookIds) {
      _known.remove(id);
      await BookCoverCache.remove(id);
    }
  }

  @visibleForTesting
  static void reset() {
    _known.clear();
    _queue = Future<void>.value();
  }
}
