import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/book.dart';
import '../../../core/models/highlight.dart';
import '../../../core/services/database_service.dart';
import '../../../core/utils/anchor_healer.dart';
import '../reader_engine/reader_engine.dart';
import '../reader_engine/text_search.dart';

/// How many paragraphs either side of a highlight's stored paragraph the
/// healer searches. 20 covers a book with a cover page plus a few dozen
/// inline illustrations before the highlight; wider windows start to risk
/// cross-paragraph false hits. ponytail: a fixed window, not an exact
/// old→new index remap — add the remap if highlights past ~20 inserted
/// slots go missing in real books.
const int _kHealWindow = 20;

typedef _HealRequest = ({
  List<String?> window,
  String pre,
  String exact,
  String post,
});

/// Top-level on purpose: an `Isolate.run` closure is sent together with the
/// whole context it was created in. Created inside `_healHighlights` that
/// context also holds the engine (via the paragraph-text closure), and real
/// engines hold Futures, which cannot cross isolates, so every highlight
/// silently failed to load on EPUB. Here the closure only captures
/// [requests].
Future<List<({int delta, int offset})?>> _healBatch(
        List<_HealRequest> requests) =>
    Isolate.run(
      () => [
        for (final r in requests)
          AnchorHealer.findHealedInWindow(r.window, r.pre, r.exact, r.post),
      ],
    );

class ContentMetaManager {
  final ReaderEngine engine;
  final Book book;
  final VoidCallback onMetaChanged;
  final DatabaseService databaseService;

  List<ReaderChapter> _chapters = const [];
  int? _currentChapterIndex;
  List<Highlight> _highlights = [];

  DatabaseService get _db => databaseService;
  TextReaderCapability? get _textCapability => engine.textCapability;
  TextExtractionCapability? get _textExtractionCapability =>
      engine.textExtractionCapability;

  ContentMetaManager({
    required this.engine,
    required this.book,
    required this.onMetaChanged,
    required this.databaseService,
  });

  List<ReaderChapter> get chapters => _chapters;
  int? get currentChapterIndex => _currentChapterIndex;
  List<Highlight> get highlights => List<Highlight>.unmodifiable(_highlights);

  Highlight? findHighlightById(String highlightId) {
    for (final highlight in _highlights) {
      if (highlight.id == highlightId) return highlight;
    }
    return null;
  }

  Future<void> loadChapters() async {
    _chapters = await engine.getChapters();
    onMetaChanged();
  }

  /// Loads persisted highlights and heals stale anchors *before* handing the
  /// list to the render layer (TxtReaderEngine), so the UI only ever sees
  /// highlights whose offsets are valid for the current text.
  Future<void> loadHighlights() async {
    try {
      final rawData = await _db.getHighlights(book.id);
      final rawHighlights = rawData.map((m) => Highlight.fromMap(m)).toList();

      List<Highlight> healthyHighlights;
      if (engine.capabilities.supportsHighlights && _textCapability != null) {
        healthyHighlights = await _healHighlights(rawHighlights, _textCapability!);
      } else {
        healthyHighlights = rawHighlights;
      }

      _replaceSessionHighlights(healthyHighlights);
    } catch (e) {
      debugPrint('[ContentMetaManager] Error loading highlights: ${e.runtimeType}');
    }
  }

  void _replaceSessionHighlights(List<Highlight> highlights) {
    _highlights = List<Highlight>.unmodifiable(highlights);
    _syncTxtRenderHighlights();
    onMetaChanged();
  }

  /// Marks a search result on the page. Never stored, never listed.
  static const String foundMarkId = 'search-result';
  Highlight? _foundMark;

  void markFound(ReaderSearchHit? hit) {
    if (hit == null && _foundMark == null) return;
    _foundMark = hit == null
        ? null
        : Highlight(
            id: foundMarkId,
            bookId: book.id,
            paragraphIndex: hit.index,
            startOffset: hit.start,
            endOffset: hit.end,
            selectedText: hit.match,
            colorCode: HighlightColors.orange,
            createdAt: DateTime.now(),
          );
    _syncTxtRenderHighlights();
    onMetaChanged();
  }

  void _syncTxtRenderHighlights() {
    final found = _foundMark;
    _textCapability?.setHighlights(
        found == null ? _highlights : [..._highlights, found]);
  }

  /// Heals highlight anchors whose stored offsets no longer select the
  /// original text (e.g. after a decode or parse change shifted paragraph
  /// offsets).
  ///
  /// Fast-Path: stored offsets still match [Highlight.selectedText] — no I/O.
  /// Slow-Path: AnchorHealer re-locates the anchor off the UI thread, then
  /// writes the healed offsets back to DB fire-and-forget.
  Future<List<Highlight>> _healHighlights(
    List<Highlight> raw,
    TextReaderCapability textCapability,
  ) async {
    // Pass 1 (sync, cheap): classify every row. Slow-path candidates are
    // queued so the string matching runs as ONE batched Isolate.run — the
    // trigger scenario ("decode change shifted every anchor in the book")
    // used to spawn one isolate per highlight, serially, on book open.
    final results = List<Highlight?>.filled(raw.length, null);
    final slowIndexes = <int>[];
    final slowWindows = <List<String?>>[];
    // Neighbouring highlights share most of their windows: decode each
    // paragraph once per batch, and let the windows share the String objects
    // (an isolate message copies a shared object once).
    final textCache = <int, String?>{};
    String? textAt(int index) => index < 0
        ? null
        : textCache.putIfAbsent(
            index, () => textCapability.getParagraphText(index));

    for (var i = 0; i < raw.length; i++) {
      final h = raw[i];
      final paragraphText = textAt(h.paragraphIndex);

      // Fast-Path: stored offsets still select the original text AND the
      // stored context still surrounds it. The context check matters after
      // an index shift: a short selection ("No.") can equal text at the same
      // offsets of an unrelated paragraph that now sits at this index.
      // Legacy rows have empty contexts, which trivially match.
      final start = h.startOffset;
      final end = h.endOffset;
      final isOffsetValid = paragraphText != null &&
          start >= 0 &&
          end <= paragraphText.length &&
          start < end &&
          paragraphText.substring(start, end) == h.selectedText &&
          paragraphText.substring(
                  (start - h.preContext.length).clamp(0, start), start) ==
              h.preContext &&
          paragraphText.substring(end,
                  (end + h.postContext.length).clamp(end, paragraphText.length)) ==
              h.postContext;

      if (isOffsetValid) {
        results[i] = h;
        continue;
      }

      // Texts are gathered here because the engine cannot cross into the
      // isolate; unavailable slots (image paragraphs, out of range) are null.
      // Rows without context go through the same path: the healer accepts
      // them only when the text is unique in the window.
      slowIndexes.add(i);
      slowWindows.add([
        for (var d = -_kHealWindow; d <= _kHealWindow; d++)
          textAt(h.paragraphIndex + d),
      ]);
    }

    // Pass 2: one isolate heals the whole batch.
    if (slowIndexes.isNotEmpty) {
      final requests = <_HealRequest>[
        for (var k = 0; k < slowIndexes.length; k++)
          (
            window: slowWindows[k],
            pre: raw[slowIndexes[k]].preContext,
            exact: raw[slowIndexes[k]].selectedText,
            post: raw[slowIndexes[k]].postContext,
          ),
      ];
      final healed = await _healBatch(requests);

      for (var k = 0; k < slowIndexes.length; k++) {
        final h = raw[slowIndexes[k]];
        final result = healed[k];
        if (result == null) {
          if (slowWindows[k][_kHealWindow] == null) {
            // The stored slot has no text (image paragraph / not loaded) and
            // no neighbour matched: nothing was wrong that we can prove, so
            // keep it as before.
            results[slowIndexes[k]] = h;
            continue;
          }
          // Healing failed: drop from the render list (offsets would paint
          // in the wrong place) but leave the DB row so the user's note
          // text survives and healing can retry on the next open.
          debugPrint(
              '[ContentMetaManager] Anchor healing failed; highlight ${h.id} will not render (row kept, retried on next open)');
          continue;
        }

        final newStart = result.offset;
        final newEnd = newStart + h.selectedText.length;
        final newParagraph = h.paragraphIndex + result.delta;
        debugPrint(
            '[ContentMetaManager] Healed highlight ${h.id}: ${h.paragraphIndex}:${h.startOffset} -> $newParagraph:$newStart');
        results[slowIndexes[k]] = h.copyWith(
          paragraphIndex: newParagraph,
          startOffset: newStart,
          endOffset: newEnd,
          isHealed: 1,
        );
        // Fire-and-forget write-back: a lost write only means healing
        // re-runs on the next open, so blocking the load loop is not worth it.
        unawaited(_db.updateHighlightHealedOffset(h.id, newStart, newEnd,
            paragraphIndex: newParagraph));
      }
    }

    return results.whereType<Highlight>().toList();
  }

  Future<void> updateCurrentChapterIndex() async {
    await syncCurrentChapterFromPosition(engine.getCurrentPosition());
  }

  Future<void> syncCurrentChapterFromPosition(
    ReadingPosition? position, {
    int? preferredIndex,
  }) async {
    if (_chapters.isEmpty || position == null) return;

    final preferredValid = preferredIndex != null &&
        preferredIndex >= 0 &&
        preferredIndex < _chapters.length;

    // After [jumpToChapter], the viewport anchor can still sit on text that
    // resolves to the *previous* TOC entry; paragraph-based sync would then
    // overwrite [preferredIndex] and break prev/next chapter navigation.
    if (preferredValid) {
      final newIndex = preferredIndex;
      if (_currentChapterIndex != newIndex) {
        _currentChapterIndex = newIndex;
        onMetaChanged();
      }
      return;
    }

    final newIndex = chapterIndexFor(position) ?? _currentChapterIndex ?? 0;
    if (_currentChapterIndex != newIndex) {
      _currentChapterIndex = newIndex;
      onMetaChanged();
    }
  }

  /// The chapter [position] is in; null for a position without a place.
  int? chapterIndexFor(ReadingPosition position) {
    if (_chapters.isEmpty) return null;
    int newIndex = 0;

    if (position.paragraphIndex != null) {
      final currentPara = position.paragraphIndex!;
      int maxStartPara = -1;

      for (int i = 0; i < _chapters.length; i++) {
        // TXT uses [ChapterLocator.chapterIndex] (paragraph line); EPUB uses
        // [ChapterLocator.contentIndex] (flat paragraph index in the spine).
        final loc = _chapters[i].locator;
        final chapterPara =
            loc.contentIndex ?? loc.chapterIndex ?? -1;
        if (chapterPara != -1 && chapterPara <= currentPara) {
          if (chapterPara > maxStartPara) {
            maxStartPara = chapterPara;
            newIndex = i;
          } else if (chapterPara == maxStartPara) {
            newIndex = i;
          }
        }
      }
    } else if (position.pageNumber != null) {
      final currentPage = position.pageNumber!;
      int maxStartPage = -1;

      for (int i = 0; i < _chapters.length; i++) {
        final chapterPage = _chapters[i].locator.pageNumber ?? -1;
        if (chapterPage != -1 && chapterPage <= currentPage) {
          if (chapterPage > maxStartPage) {
            maxStartPage = chapterPage;
            newIndex = i;
          }
        }
      }
    } else {
      return null;
    }
    return newIndex;
  }

  Future<void> jumpToChapter(
    int index,
    ChapterLocator locator,
    Future<void> Function() saveProgressFn,
  ) async {
    try {
      await engine.goToChapter(locator);

      await syncCurrentChapterFromPosition(
        engine.getCurrentPosition(),
        preferredIndex: index,
      );
      await saveProgressFn();
    } catch (e) {
      debugPrint('[ContentMetaManager] Error jumping to chapter: ${e.runtimeType}');
    }
  }

  Future<void> jumpToPreviousChapter(
      Future<void> Function() saveProgressFn) async {
    await syncCurrentChapterFromPosition(engine.getCurrentPosition());
    if (_currentChapterIndex == null || _currentChapterIndex! <= 0) return;
    await jumpToChapter(
      _currentChapterIndex! - 1,
      _chapters[_currentChapterIndex! - 1].locator,
      saveProgressFn,
    );
  }

  Future<void> jumpToNextChapter(Future<void> Function() saveProgressFn) async {
    await syncCurrentChapterFromPosition(engine.getCurrentPosition());
    if (_currentChapterIndex == null ||
        _currentChapterIndex! >= _chapters.length - 1) {
      return;
    }
    await jumpToChapter(
      _currentChapterIndex! + 1,
      _chapters[_currentChapterIndex! + 1].locator,
      saveProgressFn,
    );
  }

  Future<void> restoreBookmarkPosition(Map<String, dynamic> bookmarkData) async {
    final type =
        (bookmarkData['position_type'] ?? book.format).toString().toLowerCase();
    final payload = bookmarkData['position_payload'];

    if (payload == null) return;

    try {
      final position = ReadingPosition.fromJson(type, payload);
      if (position.hasLocation) {
        await engine.goToPosition(position);
      }
    } catch (e) {
      debugPrint('[ContentMetaManager] Error restoring bookmark position: ${e.runtimeType}');
    }
  }

  /// The book's bookmarks with their decoded places, so that asking which of
  /// them are on the page costs no parsing while scrolling.
  List<({Map<String, dynamic> row, ReadingPosition position})> _bookmarks =
      const [];

  Future<void> loadBookmarks() async {
    try {
      final rows = await _db.getBookmarks(book.id);
      _bookmarks = [
        for (final row in rows)
          if (_bookmarkPosition(row) case final position?)
            (row: row, position: position),
      ];
    } catch (e) {
      debugPrint('[ContentMetaManager] Loading bookmarks failed '
          '(${e.runtimeType})');
    }
  }

  ReadingPosition? _bookmarkPosition(Map<String, dynamic> row) {
    final payload = row['position_payload'];
    if (payload is! String) return null;
    try {
      final position = ReadingPosition.fromJson(
          (row['position_type'] ?? book.format).toString().toLowerCase(),
          payload);
      return position.hasLocation ? position : null;
    } catch (e) {
      debugPrint('[ContentMetaManager] Skipping a damaged bookmark '
          '(${e.runtimeType})');
      return null;
    }
  }

  /// Rows of the bookmarks whose place is on the screen.
  List<Map<String, dynamic>> bookmarksOnPage() {
    final view = engine.positionVisibilityCapability;
    if (view == null || _bookmarks.isEmpty) return const [];
    return [
      for (final b in _bookmarks)
        if (view.isPositionVisible(b.position)) b.row,
    ];
  }

  Future<void> removeBookmarks(List<Map<String, dynamic>> rows) async {
    for (final row in rows) {
      await _db.deleteBookmark(row['id'] as String);
    }
    await loadBookmarks();
  }

  /// Puts back what [removeBookmarks] took, notes included.
  Future<void> restoreBookmarks(List<Map<String, dynamic>> rows) async {
    for (final row in rows) {
      await _db.insertBookmark(row);
    }
    await loadBookmarks();
  }

  Future<bool> addBookmark() async {
    final position = engine.getCurrentPosition();
    if (position == null) return false;

    final snippet = await _textExtractionCapability?.getSnippet();
    final bookmark = {
      'id': const Uuid().v4(),
      'book_id': book.id,
      'page_index': 0,
      'position_type': book.format,
      'position_payload': position.toJson(),
      'content_snippet': snippet,
      'note': '',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    };

    await _db.insertBookmark(bookmark);
    _bookmarks = [..._bookmarks, (row: bookmark, position: position)];
    return true;
  }

  Future<void> backfillBookmarkSnippets() async {
    try {
      final bookmarks = await _db.getBookmarks(book.id);
      for (final bm in bookmarks) {
        if (bm['content_snippet'] == null ||
            (bm['content_snippet'] as String).isEmpty) {
          final payload = bm['position_payload'];
          final type = bm['position_type'] ?? book.format;

          if (payload != null) {
            final pos =
                ReadingPosition.fromJson(type.toString().toLowerCase(), payload);
            if (pos.hasLocation) {
              final text = await _textExtractionCapability?.getTextAtPosition(pos);
              if (text != null && text.isNotEmpty) {
                await _db.updateBookmark(bm['id'], {
                  'content_snippet': text,
                });
                debugPrint('Backfilled snippet for bookmark ${bm['id']}');
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error backfilling snippets: ${e.runtimeType}');
    }
  }

  Future<void> openHighlight(Highlight highlight) async {
    try {
      await engine.goToPosition(
        ReadingPosition(paragraphIndex: highlight.paragraphIndex),
      );
    } catch (e) {
      debugPrint('[ContentMetaManager] Error opening highlight: ${e.runtimeType}');
    }
  }

  /// Adds a highlight, capturing up to 15 chars of surrounding text on each
  /// side as [Highlight.preContext]/[Highlight.postContext] — the anchors
  /// [_healHighlights] needs if offsets ever go stale.
  Future<void> addHighlight(int paragraphIndex, int start, int end, String text,
      String colorCode, String paragraphText) async {
    final preContext = start > 0
        ? paragraphText.substring((start - 15).clamp(0, start), start)
        : '';
    final postContext = end < paragraphText.length
        ? paragraphText.substring(
            end, (end + 15).clamp(end, paragraphText.length))
        : '';

    final highlight = Highlight(
      id: const Uuid().v4(),
      bookId: book.id,
      paragraphIndex: paragraphIndex,
      startOffset: start,
      endOffset: end,
      selectedText: text,
      colorCode: colorCode,
      createdAt: DateTime.now(),
      preContext: preContext,
      postContext: postContext,
    );
    await _db.insertHighlight(highlight.toMap());
    _highlights = List<Highlight>.unmodifiable([..._highlights, highlight]);
    _syncTxtRenderHighlights();
    onMetaChanged();
  }

  Future<void> updateHighlight(String highlightId,
      {String? note, String? colorCode}) async {
    await _db.updateHighlight(highlightId, note: note, colorCode: colorCode);
    final now = DateTime.now();
    _highlights = List<Highlight>.unmodifiable(
      _highlights.map((h) {
        if (h.id != highlightId) return h;
        return h.copyWith(
          note: note,
          clearNote: note != null && note.isEmpty,
          colorCode: colorCode ?? h.colorCode,
          updatedAt: now,
        );
      }),
    );
    _syncTxtRenderHighlights();
    onMetaChanged();
  }

  Future<void> deleteHighlight(String highlightId) async {
    await _db.deleteHighlight(highlightId);
    _highlights = List<Highlight>.unmodifiable(
      _highlights.where((h) => h.id != highlightId),
    );
    _syncTxtRenderHighlights();
    onMetaChanged();
  }
}
