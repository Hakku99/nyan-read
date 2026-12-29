import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:pdfrx_engine/pdfrx_engine.dart' as pdfrx;

/// The text of one PDF page and where each character is drawn.
class PdfTextPage {
  PdfTextPage(this.text, this.boxes) : assert(text.length == boxes.length);

  final String text;

  /// One box per UTF-16 unit, as fractions of the page, top-left origin.
  /// Line ends and other undrawn characters have an empty box.
  final List<Rect> boxes;

  /// The character at [point], or the nearest one within [reach].
  int? charAt(Offset point, {double reach = double.infinity}) {
    int? nearest;
    var best = reach;
    for (var i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      if (box.isEmpty) continue;
      final dx = math.max(0.0, math.max(box.left - point.dx, point.dx - box.right));
      final dy = math.max(0.0, math.max(box.top - point.dy, point.dy - box.bottom));
      // Reading along a line: being on it counts for more than being beside
      // a character of the next one.
      final distance = dx + dy * 4;
      if (distance == 0) return i;
      if (distance < best) {
        best = distance;
        nearest = i;
      }
    }
    return nearest;
  }

  static final _wordChar = RegExp(r"[A-Za-z0-9\u00C0-\u024F\u0370-\u052F'’]");

  /// The word around [index]; a single character in scripts without spaces.
  (int, int) wordAt(int index) {
    var start = index, end = index + 1;
    if (!_wordChar.hasMatch(text[index])) {
      if (start > 0 && (text.codeUnitAt(start) & 0xFC00) == 0xDC00) start--;
      if (end < text.length && (text.codeUnitAt(end) & 0xFC00) == 0xDC00) end++;
      return (start, end);
    }
    while (start > 0 && _wordChar.hasMatch(text[start - 1])) {
      start--;
    }
    while (end < text.length && _wordChar.hasMatch(text[end])) {
      end++;
    }
    return (start, end);
  }

  /// One rectangle per line covered by `[start, end)`.
  List<Rect> lineRects(int start, int end) {
    final lines = <Rect>[];
    for (var i = math.max(0, start); i < math.min(end, boxes.length); i++) {
      final box = boxes[i];
      if (box.isEmpty) continue;
      final last = lines.isEmpty ? null : lines.last;
      final sameLine = last != null &&
          box.center.dy > last.top &&
          box.center.dy < last.bottom &&
          // A jump back is the next column or line at the same height.
          box.left >= last.left - box.width;
      if (sameLine) {
        lines.last = last.expandToInclude(box);
      } else {
        lines.add(box);
      }
    }
    return lines;
  }
}

typedef PdfOutlineEntry = ({String title, int page});

/// What the reader needs besides page pictures. pdfx draws the pages but
/// knows neither the outline nor the text.
abstract interface class PdfTextSource {
  /// Entries with a target page (1-based), in reading order.
  Future<List<PdfOutlineEntry>> outline();

  /// Null when the page cannot be read.
  Future<PdfTextPage?> page(int index);

  Future<void> close();
}

typedef PdfTextOpener = Future<PdfTextSource?> Function(String path);

/// Whether PDFium can be called here; prepares it when it can.
bool initPdfium() {
  // ponytail: not on Windows. pdfx and pdfrx would share one pdfium.dll there
  // and call it from two threads, which PDFium does not allow. Moving page
  // drawing to pdfrx as well would lift this.
  if (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS) return false;
  pdfrx.Pdfrx.getCacheDirectory ??=
      () async => (await getTemporaryDirectory()).path;
  return true;
}

/// Opens [path] with PDFium; null where that is not available.
Future<PdfTextSource?> openPdfTextSource(String path) async => initPdfium()
    ? PdfiumTextSource(await pdfrx.PdfDocument.openFile(path))
    : null;

class PdfiumTextSource implements PdfTextSource {
  PdfiumTextSource(this._document, {bool ownsIt = true}) : _ownsIt = ownsIt;

  final pdfrx.PdfDocument _document;
  final bool _ownsIt;

  @override
  Future<List<PdfOutlineEntry>> outline() async {
    final entries = <PdfOutlineEntry>[];
    void visit(List<pdfrx.PdfOutlineNode> nodes) {
      for (final node in nodes) {
        final page = node.dest?.pageNumber ?? 0;
        final title = node.title.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (page > 0 && title.isNotEmpty) entries.add((title: title, page: page));
        visit(node.children);
      }
    }

    visit(await _document.loadOutline());
    return entries;
  }

  @override
  Future<PdfTextPage?> page(int index) async {
    if (index < 0 || index >= _document.pages.length) return null;
    final page = _document.pages[index];
    final raw = await page.loadText();
    if (raw == null) return null;
    final boxes = [
      for (final rect in raw.charRects) _fraction(rect, page),
    ];
    final text = raw.fullText;
    if (boxes.length == text.length) return PdfTextPage(text, boxes);
    // One box per character, two units for characters beyond the basic plane.
    final perUnit = <Rect>[];
    var i = 0;
    for (final rune in text.runes) {
      if (i >= boxes.length) return null;
      perUnit.add(boxes[i]);
      if (rune > 0xFFFF) perUnit.add(boxes[i]);
      i++;
    }
    return PdfTextPage(text, perUnit);
  }

  static Rect _fraction(pdfrx.PdfRect rect, pdfrx.PdfPage page) {
    final r = rect.rotate(page.rotation.index, page);
    return Rect.fromLTRB(
      r.left / page.width,
      1 - r.top / page.height,
      r.right / page.width,
      1 - r.bottom / page.height,
    );
  }

  @override
  Future<void> close() async {
    if (_ownsIt) await _document.dispose();
  }
}
