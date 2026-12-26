import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'reader_engine.dart';

/// One place where the query occurs in the book.
class ReaderSearchHit {
  const ReaderSearchHit({
    required this.position,
    required this.index,
    required this.start,
    required this.end,
    required this.before,
    required this.match,
    required this.after,
  });

  final ReadingPosition position;

  /// Paragraph (TXT, EPUB) or zero-based page (PDF): the same address a
  /// highlight uses.
  final int index;
  final int start;
  final int end;

  /// Surrounding text for the result list, on one line.
  final String before;
  final String match;
  final String after;
}

/// More than anyone reads through; keeps a one-letter query cheap.
const int kMaxSearchHits = 500;

const _beforeLength = 16;
const _afterLength = 60;

/// Matches [query] ignoring case; any run of spaces matches any other.
/// [acrossLines] also matches words broken by the line ends of a PDF page.
RegExp? searchPattern(String query, {bool acrossLines = false}) {
  final words = query.trim().split(RegExp(r'\s+'));
  if (words.first.isEmpty) return null;
  // \u0002 is how PDFium reports a hyphen that only breaks a line.
  final glue = acrossLines ? '[\\r\\n\\u0002]*' : '';
  return RegExp(
    words
        .map((word) => word.runes
            .map((rune) => RegExp.escape(String.fromCharCode(rune)))
            .join(glue))
        .join(r'\s+'),
    caseSensitive: false,
    unicode: true,
  );
}

Iterable<ReaderSearchHit> findInText(String text, RegExp pattern, int index,
    {bool isPage = false}) sync* {
  for (final match in pattern.allMatches(text)) {
    // A cut through a surrogate pair would draw as a replacement character.
    var from = (match.start - _beforeLength).clamp(0, text.length);
    if (from > 0 && _isLowSurrogate(text, from)) from--;
    var to = (match.end + _afterLength).clamp(0, text.length);
    if (to < text.length && _isLowSurrogate(text, to)) to--;
    yield ReaderSearchHit(
      position: isPage
          ? ReadingPosition(pageNumber: index + 1)
          : ReadingPosition(
              paragraphIndex: index,
              textOffset: match.start,
              textViewportOffset: 0,
              anchorVersion: 1,
            ),
      index: index,
      start: match.start,
      end: match.end,
      before: _oneLine(text.substring(from, match.start)),
      match: _oneLine(match[0]!),
      after: _oneLine(text.substring(match.end, to)),
    );
  }
}

bool _isLowSurrogate(String text, int i) =>
    (text.codeUnitAt(i) & 0xFC00) == 0xDC00;

String _oneLine(String text) =>
    text.replaceAll('\u0002', '').replaceAll(RegExp(r'\s+'), ' ');

/// Searches paragraphs stored as UTF-8 [bytes] with start/end pairs in
/// [ranges]. Runs in its own isolate: a long novel is tens of megabytes.
Future<List<ReaderSearchHit>> searchParagraphs(
    Uint8List bytes, List<int> ranges, String query,
    {bool Function(int index)? skip, bool trim = false}) {
  final skipped = <int>{
    if (skip != null)
      for (var i = 0; i < ranges.length ~/ 2; i++)
        if (skip(i)) i,
  };
  return _run(bytes, ranges, query, skipped, trim);
}

// Separate function: the closure must not capture the caller's `skip`, which
// holds the engine and cannot cross into an isolate.
Future<List<ReaderSearchHit>> _run(Uint8List bytes, List<int> ranges,
        String query, Set<int> skipped, bool trim) =>
    Isolate.run(() {
      final hits = <ReaderSearchHit>[];
      final pattern = searchPattern(query);
      if (pattern == null) return hits;
      for (var i = 0; i < ranges.length ~/ 2; i++) {
        if (skipped.contains(i)) continue;
        var text = utf8.decode(
            Uint8List.sublistView(bytes, ranges[i * 2], ranges[i * 2 + 1]),
            allowMalformed: true);
        // Offsets must address the text the engine draws.
        if (trim) text = text.trim();
        hits.addAll(findInText(text, pattern, i));
        if (hits.length >= kMaxSearchHits) {
          return hits.sublist(0, kMaxSearchHits);
        }
      }
      return hits;
    });
