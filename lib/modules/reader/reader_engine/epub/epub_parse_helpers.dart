// EPUB parse pipeline for the self-hosted renderer (2026-07 "EPUB 自研").
//
// Fully owned end to end (P3c dropped epubx): the package structure comes
// from epub_package_parser.dart, paragraph enumeration is our own HTML
// linearization (see _linearizeChapterDocument), and chapter anchors resolve
// through a per-file id → paragraph map. The historical upstream-epub_view
// mirror was abandoned because its element-only walk dropped raw-text-node
// prose entirely (common in Chinese light-novel transcriptions) and
// mis-indexed anchored chapters.
//
// DETERMINISM (AGENTS.md §3.6): same book + same code MUST enumerate the
// same paragraphs — persisted positions address paragraphs by absolute flat
// index. Any change to the linearization rules shifts every persisted EPUB
// anchor; golden tests in test/epub_parse_helpers_test.dart lock the current
// behavior — keep them green, and treat linearization changes as protected-
// surface work (§3.5).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

// archive_io re-exports archive.dart and adds InputFileStream (random-access
// zip reads from disk without loading the whole file).
import 'package:archive/archive_io.dart';
import 'package:flutter/painting.dart' show TextAlign;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../inline_run.dart';
import 'epub_block_format.dart';
import 'epub_package_parser.dart';

/// Paragraph block kinds emitted by [computeEpubParseResult].
/// Stored as one byte per paragraph in [EpubParseResult.paragraphKinds].
class EpubParagraphKind {
  EpubParagraphKind._();

  static const int text = 0;

  /// The paragraph content identifies an image resource, not display text.
  static const int image = 1;

  /// Text that lives inside an `<h1>`–`<h6>` element — rendered with the
  /// house heading style (larger, w600). Kind-only distinction: heading
  /// paragraphs occupy the same enumeration slots as text (§3.6 anchors
  /// unaffected).
  static const int heading = 2;
}

/// Lightweight DTO for the main isolate.  We intentionally avoid shipping
/// `Paragraph` objects (they hold `dom.Element` which drags the whole
/// Document graph and is expensive to deep-copy across isolates); the
/// engine gets the counts/offsets plus the paragraph *content* flattened
/// into UTF-8 bytes + range pairs (same memory trick as the TXT engine —
/// roughly halves steady-state heap vs a `List<String>`).
class EpubParseResult {
  EpubParseResult({
    required this.paragraphCount,
    required this.chapterStartIndexes,
    required this.chapters,
    this.missingResourcePaths = const <String>[],
    Uint8List? paragraphBytes,
    List<int>? paragraphRanges,
    Uint8List? paragraphKinds,
    this.formats = const {},
  })  : paragraphBytes = paragraphBytes ?? Uint8List(0),
        paragraphRanges = paragraphRanges ?? const <int>[],
        paragraphKinds = paragraphKinds ?? Uint8List(0);

  final int paragraphCount;
  final List<int> chapterStartIndexes;
  final List<EpubChapterMeta> chapters;
  final List<String> missingResourcePaths;

  /// UTF-8 of every paragraph's content concatenated; index with
  /// [paragraphRanges] (flat `[start, end]` pairs, 2 ints per paragraph).
  /// Package parsing stores a chapter-resolved ZIP path for image slots.
  /// The source-only golden helper stores the original `src`.
  final Uint8List paragraphBytes;
  final List<int> paragraphRanges;
  final Uint8List paragraphKinds;

  /// Publisher formatting by paragraph index; plain paragraphs are absent.
  final Map<int, EpubBlockFormat> formats;
}

class EpubChapterMeta {
  EpubChapterMeta({required this.title});

  final String? title;
}

/// Chapter-document preparation:
///   1. Normalise XHTML self-closing tags (`<br/>` → `<br></br>`), because
///      `package:html`'s lenient parser handles them inconsistently.
///   2. Regex-extract the `<body>…</body>` slab.
///   3. Parse the slab with `package:html`.
///
/// Returns `null` for chapters with no HTML content or no body match — both
/// are legitimate for navigation-only TOC entries in real EPUBs.
dom.Document? _chapterDocument(String? htmlContent) {
  if (htmlContent == null) return null;

  final normalised = htmlContent.replaceAllMapped(
    RegExp(r'<\s*([^\s>]+)([^>]*)\/\s*>'),
    (match) => '<${match.group(1)}${match.group(2)}></${match.group(1)}>',
  );
  final bodyMatch = RegExp(
    r'<body.*?>.+?</body>',
    caseSensitive: false,
    multiLine: true,
    dotAll: true,
  ).firstMatch(normalised);
  if (bodyMatch == null) return null;

  return html_parser.parse(bodyMatch.group(0));
}

/// Public seam between the package structure and the paragraph walk — also
/// what golden tests construct directly.
class EpubChapterSource {
  EpubChapterSource({
    required this.title,
    required this.contentFileName,
    required this.anchor,
    required this.readHtml,
  });

  final String? title;
  final String? contentFileName;
  final String? anchor;
  final Future<String?> Function() readHtml;
}

/// Persisted-anchor enumeration version. Bumped to 2 when enumeration went
/// spine-primary (2026-07): EPUB positions written since then carry this in
/// their payload, so a future migration (or a rollback post-mortem) can tell
/// which enumeration a stored anchor was measured against. Version-1
/// (TOC-driven) payloads have no marker.
///
/// Version 3 (2026-11): `<svg><image>` pages become image paragraphs and
/// `<rt>`/`<rp>` text is dropped. Books containing svg images gain slots, so
/// their stored positions/bookmarks drift once (a Sigil cover page shifts
/// everything by 1); highlights re-locate via AnchorHealer's neighbour
/// window. Books without svg images keep version 2's paragraph indices, but
/// ruby books change paragraph text (a highlight that included annotation
/// text cannot heal).
const int kEpubEnumerationVersion = 3;

/// Walks an [EpubPackage] (own parser, P3c): content enumeration follows the
/// SPINE — the authoritative linear reading order (standard EPUB reader
/// semantics) — with TOC-referenced files missing from the spine appended
/// afterwards, so no book renders less than it did under the old TOC-driven
/// enumeration. Each file is linearized exactly once (a TOC interleaving the
/// same file twice used to duplicate its paragraphs and shift every later
/// anchor). The flattened TOC (DFS pre-order) maps titles/anchors into the
/// stream; missing chapter files resolve to zero-paragraph chapters instead
/// of throwing, so broken books degrade instead of failing to open.
/// Images/fonts are NEVER materialized during parse.
///
/// ANCHOR SHIFT (§3.5, approved 2026-07-18): books whose TOC already
/// mirrored the spine — the vast majority — enumerate identically to the old
/// walk (locked by the package-parser golden tests). TOC-sparse, reordered
/// or interleaved books gain/lose/move paragraphs, shifting their persisted
/// anchors once: highlights re-locate via AnchorHealer; progress and
/// bookmarks take a one-time drift. New position payloads carry
/// [kEpubEnumerationVersion] as the forensic marker.
Future<EpubParseResult> computeEpubParseResultForPackage(
    EpubPackage package) async {
  final flat = <EpubTocEntry>[];
  void flatten(List<EpubTocEntry> entries) {
    for (final entry in entries) {
      flat.add(entry);
      flatten(entry.children);
    }
  }

  flatten(package.toc);

  // Content order: spine first, then TOC-only files in first-appearance
  // order. The set doubles as the exactly-once guarantee.
  final seen = <String>{};
  final contentOrder = <String>[
    for (final path in package.spinePaths)
      if (seen.add(path)) path,
    for (final entry in flat)
      if (entry.fileName != null && seen.add(entry.fileName!))
        entry.fileName!,
  ];

  // Linearize each file exactly once, accumulating the flat stream. Same
  // structural guarantee as computeEpubParseResultFromSources: the walk
  // that counts paragraphs is the walk that emits content (§3.6).
  final contentBytes = BytesBuilder(copy: false);
  final contentRanges = <int>[];
  final kinds = BytesBuilder(copy: false);
  var contentCursor = 0;
  var paragraphCount = 0;
  final fileStart = <String, int>{};
  final fileEnd = <String, int>{};
  final fileAnchors = <String, Map<String, int>>{};
  Map<String, String?>? foldedImagePaths;
  final formats = <int, _RawFormat>{};
  final fileNoteEnds = <String, Map<String, int>>{};
  final css = <String, String>{};

  for (final path in contentOrder) {
    fileStart[path] = paragraphCount;
    final entry = findZipEntry(package.archive, path);
    final html = entry == null ? null : readZipEntryText(entry);
    final document = _chapterDocument(html);
    if (entry == null || document == null) {
      fileAnchors[path] = const {};
    } else {
      final chapterDir = zipParentDir(entry.name);
      final linearized = _linearizeChapterDocument(document,
          _chapterStylesheet(package.archive, html!, chapterDir, css));
      fileAnchors[path] = linearized.anchorToParagraph;
      fileNoteEnds[path] = linearized.anchorEnds;
      linearized.formats.forEach((index, format) =>
          formats[paragraphCount + index] = format
            ..chapterDir = chapterDir
            ..path = path);
      paragraphCount += linearized.texts.length;
      for (var i = 0; i < linearized.texts.length; i++) {
        var content = linearized.texts[i];
        if (linearized.kinds[i] == EpubParagraphKind.image) {
          content = _resolveImagePath(chapterDir, content);
          if (content.isNotEmpty &&
              package.archive.findFile(content)?.isFile != true) {
            final paths =
                foldedImagePaths ??= _uniqueFoldedPaths(package.archive);
            // Keep a missing or ambiguous path unresolved for exact lookup.
            content = paths[content.toLowerCase()] ?? content;
          }
        }
        final encoded = utf8.encode(content);
        contentBytes.add(encoded);
        contentRanges
          ..add(contentCursor)
          ..add(contentCursor + encoded.length);
        contentCursor += encoded.length;
        kinds.addByte(linearized.kinds[i]);
      }
    }
    fileEnd[path] = paragraphCount;
  }

  // Chapters: one per flattened TOC entry, anchored into the stream.
  final starts = List<int?>.filled(flat.length, null);
  for (var i = 0; i < flat.length; i++) {
    final file = flat[i].fileName;
    if (file == null) continue;
    final start = fileStart[file] ?? 0;
    final anchorOffset =
        flat[i].anchor == null ? null : fileAnchors[file]?[flat[i].anchor];
    starts[i] = anchorOffset == null
        ? start
        : (start + anchorOffset).clamp(start, fileEnd[file] ?? start);
  }
  // Label-only entries (section headers without hrefs) point at the next
  // resolvable entry's start — the first content beneath them; trailing
  // ones inherit the previous start.
  int? following;
  for (var i = flat.length - 1; i >= 0; i--) {
    if (starts[i] != null) {
      following = starts[i];
    } else {
      starts[i] = following;
    }
  }
  final chapterIndexes = <int>[];
  var previous = 0;
  for (final start in starts) {
    previous = start ?? previous;
    chapterIndexes.add(previous);
  }

  final paragraphKinds = kinds.takeBytes();
  final chapterMeta = flat
      .map((entry) => EpubChapterMeta(title: entry.title))
      .toList(growable: false);

  return EpubParseResult(
    paragraphCount: paragraphCount,
    chapterStartIndexes: chapterIndexes,
    chapters: chapterMeta,
    paragraphBytes: contentBytes.takeBytes(),
    paragraphRanges: contentRanges,
    paragraphKinds: paragraphKinds,
    formats: {
      for (final MapEntry(key: index, value: format) in formats.entries)
        index: format.resolve((link, text) {
          final href = link.href;
          if (_urlSchemePattern.hasMatch(href)) {
            return _externalSchemes.contains(Uri.tryParse(href)?.scheme)
                ? ReaderLink(url: href)
                : null;
          }
          final String target;
          final String? anchor;
          try {
            final resolved = resolveHref(format.chapterDir, href);
            // "#note" alone stays in the same file.
            target = href.startsWith('#') ? format.path : resolved.path;
            anchor = resolved.anchor;
          } on ArgumentError {
            return null; // Broken percent-encoding.
          }
          final start = fileStart[target];
          if (start == null || start >= paragraphCount) return null;
          final offset = fileAnchors[target]?[anchor];
          final paragraph =
              (start + (offset ?? 0)).clamp(0, paragraphCount - 1);
          // The way back from a note points up the book; it is a jump.
          final isNote = offset != null &&
              paragraph > index &&
              paragraphKinds[paragraph] == EpubParagraphKind.text &&
              (link.isNoteRef || _noteMark.hasMatch(text.trim()));
          final end = fileNoteEnds[target]?[anchor];
          return ReaderLink(
            paragraphIndex: paragraph,
            noteEnd: !isNote
                ? null
                : (start + (end ?? 0)).clamp(
                    paragraph + 1, paragraph + _maxNoteParagraphs),
          );
        }),
    },
  );
}

const Set<String> _externalSchemes = {'http', 'https', 'mailto'};

/// Longer than this and the "note" is a chapter: show its start, offer to go.
const int _maxNoteParagraphs = 12;

/// `1`, `[12]`, `(3)`, `①`, `*`, `†`, `注1`, `[注]`.
final RegExp _noteMark = RegExp(
    r'^[\[(〔【（［]?(?:注释?|註)?\s*(?:\d{1,4}|[\u2460-\u24ff\u2776-\u2793]|[*＊†‡※]+)?[\])〕】）］]?$');

final RegExp _stylesheetLink = RegExp(r'<link\b[^>]*>', caseSensitive: false);
final RegExp _hrefAttribute =
    RegExp(r'''\bhref\s*=\s*["']([^"']+)["']''', caseSensitive: false);
final RegExp _styleElement = RegExp(r'<style\b[^>]*>(.*?)</style>',
    caseSensitive: false, dotAll: true);

/// The CSS that applies to one chapter: linked files, then inline blocks.
/// [cache] keeps each file's text, as most books share one.
EpubStylesheet _chapterStylesheet(Archive archive, String html,
    String chapterDir, Map<String, String> cache) {
  final sheet = EpubStylesheet();
  for (final link in _stylesheetLink.allMatches(html)) {
    final tag = link.group(0)!;
    final href = _hrefAttribute.firstMatch(tag)?.group(1);
    if (href == null || !tag.toLowerCase().contains('stylesheet')) continue;
    try {
      final path = resolveHref(chapterDir, href).path;
      sheet.addCss(cache[path] ??= readZipText(archive, path) ?? '');
    } on ArgumentError {
      continue; // Broken percent-encoding: unstyled is still readable.
    }
  }
  for (final style in _styleElement.allMatches(html)) {
    sheet.addCss(style.group(1)!);
  }
  return sheet;
}

/// Block-level tags that force a paragraph boundary when the linearizer
/// enters and leaves them. Everything else (span/a/em/ruby/…) is inline and
/// contributes its text to the current paragraph.
const Set<String> _blockTags = {
  'p', 'div', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'li', 'ul', 'ol', 'blockquote', 'section', 'article', 'aside',
  'header', 'footer', 'figure', 'figcaption', 'table', 'tr', 'pre', 'hr',
  'body',
};

/// One parsed content file: emitted paragraphs plus the paragraph index each
/// `id=` attribute resolves to (for chapter-anchor lookup).
class _FileLinearization {
  final List<String> texts = [];
  final List<int> kinds = [];
  final Map<String, int> anchorToParagraph = {};

  /// Paragraph after the block each `id` belongs to: where a footnote stops.
  final Map<String, int> anchorEnds = {};
  final Map<int, _RawFormat> formats = {};
}

/// A link as written; its target is known once every file is walked.
class _RawLink {
  _RawLink(this.href, {required this.isNoteRef});
  final String href;
  final bool isNoteRef;
}

typedef _RawRun = ({int start, int end, int flags, _RawLink? link, String? ruby});

class _RawFormat {
  _RawFormat({
    this.text = '',
    this.runs = const [],
    this.align,
    this.indent = 0,
    this.marker = '',
    this.cells = const [],
    this.link,
  });

  final String text;
  final List<_RawRun> runs;
  final TextAlign? align;
  final int indent;
  final String marker;
  final List<EpubTableCell> cells;
  final _RawLink? link;
  String chapterDir = '';
  String path = '';

  EpubBlockFormat resolve(
      ReaderLink? Function(_RawLink link, String text) target) {
    final resolved = <_RawLink, ReaderLink?>{};
    ReaderLink? resolveLink(_RawLink? link) => link == null
        ? null
        : resolved.putIfAbsent(
            link,
            () => target(
                link,
                [
                  for (final run in runs)
                    if (identical(run.link, link))
                      text.substring(run.start, run.end)
                ].join()));
    return EpubBlockFormat(
      runs: [
        for (final run in runs)
          if (resolveLink(run.link) case final link
              when link != null || run.flags != 0 || run.ruby != null)
            InlineRun(run.start, run.end,
                flags: run.flags, link: link, ruby: run.ruby),
      ],
      align: align,
      indent: indent,
      marker: marker,
      cells: cells,
      link: resolveLink(link),
    );
  }
}

/// Browser defaults for the tags books style text with.
const Map<String, EpubTextStyle> _tagStyles = {
  'b': EpubTextStyle(bold: true),
  'strong': EpubTextStyle(bold: true),
  'th': EpubTextStyle(bold: true),
  'dt': EpubTextStyle(bold: true),
  'i': EpubTextStyle(italic: true),
  'em': EpubTextStyle(italic: true),
  'cite': EpubTextStyle(italic: true),
  'var': EpubTextStyle(italic: true),
  'dfn': EpubTextStyle(italic: true),
  'address': EpubTextStyle(italic: true),
  'u': EpubTextStyle(underline: true),
  'ins': EpubTextStyle(underline: true),
  's': EpubTextStyle(strike: true),
  'del': EpubTextStyle(strike: true),
  'strike': EpubTextStyle(strike: true),
  'sup': EpubTextStyle(small: true),
  'sub': EpubTextStyle(small: true),
  'center': EpubTextStyle(align: TextAlign.center),
};

final RegExp _whitespaceRun = RegExp(r'\s+');

/// Blocks that hold a page rather than one note.
const Set<String> _containerTags = {'body', 'div', 'section', 'article'};

String _attribute(dom.Element node, String name) {
  // Namespaced attributes (epub:type) are not always keyed by a String.
  for (final attribute in node.attributes.entries) {
    if (attribute.key.toString() == name) return attribute.value;
  }
  return '';
}

/// Linearizes a chapter document into paragraphs the way a renderer reads
/// it: text NODES accumulate into a buffer, `<br>` and block boundaries
/// flush it, `<img>` emits an image paragraph, empty runs are dropped.
///
/// This deliberately replaces the upstream epub_view enumeration, which
/// counted ELEMENTS only: books whose prose lives in raw text nodes
/// separated by `<br/>` (a common Chinese light-novel transcription layout)
/// enumerated thousands of empty `<br>` "paragraphs" and dropped every line
/// of actual prose.
const Set<String> _headingTags = {'h1', 'h2', 'h3', 'h4', 'h5', 'h6'};

const String _svgNamespace = 'http://www.w3.org/2000/svg';

/// svg containers whose children are reusable resources, not page content.
const Set<String> _svgResourceContainers = {
  'defs', 'pattern', 'mask', 'clippath', 'symbol', 'marker',
};

// `data:`, `http(s):` and friends. Archive hrefs are relative paths, which
// have no scheme before their first `/`.
final RegExp _urlSchemePattern = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:');

bool _isSvgResource(dom.Element node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (_svgResourceContainers.contains(parent.localName?.toLowerCase())) {
      return true;
    }
  }
  return false;
}

/// `package:html` keys `xlink:href` by an `AttributeName` object, not a
/// String, so `attributes['xlink:href']` never matches; compare by text.
String _svgImageHref(dom.Element node) {
  for (final attribute in node.attributes.entries) {
    final name = attribute.key.toString();
    if (name == 'xlink:href' || name == 'href') return attribute.value.trim();
  }
  return '';
}

_FileLinearization _linearizeChapterDocument(dom.Document document,
    [EpubStylesheet? css]) {
  final out = _FileLinearization();
  final buffer = StringBuffer();
  var headingDepth = 0;

  // Formatting state. It only fills out.formats; paragraph boundaries and
  // text must come out the same with or without it.
  var style = const EpubTextStyle();
  TextAlign? align;
  var indent = 0;
  var marker = '';
  _RawLink? link;
  final lists = <({bool ordered, bool plain, int next})>[];
  final runs = <_RawRun>[]; // Offsets into the raw buffer.
  final cells = <EpubTableCell>[]; // Same.
  var flushes = 0;
  var rubyStart = 0;

  int flags() =>
      // Headings are already drawn bold.
      (style.bold == true && headingDepth == 0 ? InlineRun.bold : 0) |
      (style.italic == true ? InlineRun.italic : 0) |
      (style.underline == true ? InlineRun.underline : 0) |
      (style.strike == true ? InlineRun.strike : 0) |
      (style.small == true ? InlineRun.small : 0);

  void flush() {
    final raw = buffer.toString();
    final collapsed = raw.replaceAll(_whitespaceRun, ' ');
    final text = collapsed.trim();
    buffer.clear();
    flushes++;
    rubyStart = 0;
    if (text.isEmpty) {
      runs.clear();
      cells.clear();
      return;
    }
    if (runs.isNotEmpty ||
        cells.length > 1 ||
        align != null ||
        indent > 0 ||
        marker.isNotEmpty) {
      final lead = collapsed.length - collapsed.trimLeft().length;
      final gaps = _whitespaceRun.allMatches(raw).toList(growable: false);
      // Raw offset → offset in [text]. Mostly asked in rising order.
      int Function(int) mapper() {
        var gap = 0;
        var removed = 0;
        return (offset) {
          if (gap > 0 && gaps[gap - 1].end > offset) gap = removed = 0;
          while (gap < gaps.length && gaps[gap].end <= offset) {
            removed += gaps[gap].end - gaps[gap].start - 1;
            gap++;
          }
          final inGap = gap < gaps.length && gaps[gap].start < offset
              ? offset - gaps[gap].start - 1
              : 0;
          return (offset - removed - inGap - lead).clamp(0, text.length);
        };
      }

      final from = mapper(), to = mapper();
      final mapped = <_RawRun>[
        for (final run in runs)
          if ((from(run.start), to(run.end)) case (final start, final end)
              when start < end)
            (
              start: start,
              end: end,
              flags: run.flags,
              link: run.link,
              ruby: run.ruby
            ),
      ];
      // A row is a table only when its cells hold all of its text.
      var rest = raw;
      for (final cell in cells.reversed) {
        rest = rest.replaceRange(cell.start, cell.end, '');
      }
      final cellFrom = mapper(), cellTo = mapper();
      final row = cells.length > 1 && rest.trim().isEmpty
          ? [
              for (final cell in cells)
                (
                  start: cellFrom(cell.start),
                  end: cellTo(cell.end),
                  span: cell.span
                ),
            ]
          : const <EpubTableCell>[];
      if (mapped.isNotEmpty ||
          row.isNotEmpty ||
          align != null ||
          indent > 0 ||
          marker.isNotEmpty) {
        out.formats[out.texts.length] = _RawFormat(
          text: text,
          runs: mapped,
          align: align,
          indent: indent,
          marker: marker,
          cells: row,
        );
      }
      runs.clear();
      cells.clear();
      marker = ''; // Only the item's first paragraph carries the bullet.
    }
    out.texts.add(text);
    out.kinds.add(headingDepth > 0
        ? EpubParagraphKind.heading
        : EpubParagraphKind.text);
  }

  // Ids seen since the last block closed; they end with it.
  final openAnchors = <String>[];

  void walk(dom.Node node) {
    if (node is dom.Text) {
      final start = buffer.length;
      buffer.write(node.text);
      final set = flags();
      if (set == 0 && link == null) return;
      final last = runs.lastOrNull;
      if (last != null &&
          last.end == start &&
          last.flags == set &&
          last.ruby == null &&
          identical(last.link, link)) {
        runs.removeLast();
        runs.add((
          start: last.start,
          end: buffer.length,
          flags: set,
          link: link,
          ruby: null
        ));
      } else {
        runs.add((
          start: start,
          end: buffer.length,
          flags: set,
          link: link,
          ruby: null
        ));
      }
      return;
    }
    if (node is! dom.Element) return;

    final id = node.attributes['id'];
    if (id != null && id.isNotEmpty) {
      // The anchor resolves to wherever the NEXT paragraph lands. Pending
      // buffered text belongs to the paragraph *before* the anchor target,
      // so flush first.
      flush();
      out.anchorToParagraph.putIfAbsent(id, () => out.texts.length);
    }

    final tag = node.localName ?? '';
    if (tag == 'img') {
      flush();
      final src = node.attributes['src'] ?? '';
      if (src.isNotEmpty) {
        if (link != null) {
          out.formats[out.texts.length] = _RawFormat(link: link);
        }
        out.texts.add(src);
        out.kinds.add(EpubParagraphKind.image);
      }
      return;
    }
    // Sigil/Calibre cover and illustration pages wrap the picture as
    // <svg><image xlink:href=…/></svg>; without this they vanish entirely.
    if (tag == 'image' && node.namespaceUri == _svgNamespace) {
      flush();
      final href = _svgImageHref(node);
      // Only a picture the archive can serve is a page slot: not a
      // fill/mask/symbol resource, and not an inline or remote URL (it would
      // bloat the paragraph store and could never load).
      if (href.isNotEmpty &&
          !_urlSchemePattern.hasMatch(href) &&
          !_isSvgResource(node)) {
        out.texts.add(href);
        out.kinds.add(EpubParagraphKind.image);
      }
      return;
    }
    if (tag == 'br') {
      flush();
      return;
    }
    // Ruby annotations are glossing, not prose: keeping them turns
    // <ruby>漢字<rt>かんじ</rt></ruby> into "漢字かんじ".
    if (tag == 'script' || tag == 'style' || tag == 'rt' || tag == 'rp') {
      if (tag == 'rt') {
        final reading = node.text.trim();
        if (reading.isNotEmpty && buffer.length > rubyStart) {
          runs.add((
            start: rubyStart,
            end: buffer.length,
            flags: 0,
            link: null,
            ruby: reading
          ));
        }
        rubyStart = buffer.length;
      }
      return;
    }

    final isBlock = _blockTags.contains(tag);
    final isHeading = _headingTags.contains(tag);
    if (isBlock || isHeading) flush();
    if (isHeading) headingDepth++;

    final outer = (style, align, indent, link);
    var own = const EpubTextStyle()
        .merge(_tagStyles[tag])
        .merge(css?.resolve(tag, node.classes));
    final inline = node.attributes['style'];
    if (inline != null) own = own.merge(EpubTextStyle.parse(inline));
    style = style.merge(own);
    if (isBlock || tag == 'center') align = own.align ?? align;
    if (align == TextAlign.start) align = null;
    if (tag == 'blockquote') indent++;
    final isList = tag == 'ul' || tag == 'ol';
    if (isList) {
      indent++;
      lists.add((
        ordered: tag == 'ol',
        plain: style.plainList == true,
        next: int.tryParse(node.attributes['start'] ?? '') ?? 1,
      ));
    }
    if (tag == 'li' && lists.isNotEmpty) {
      final list = lists.last;
      final number = int.tryParse(node.attributes['value'] ?? '') ?? list.next;
      lists.last = (ordered: list.ordered, plain: list.plain, next: number + 1);
      marker = list.plain || own.plainList == true
          ? ''
          : list.ordered
              ? '$number. '
              : '• ';
    }
    final href = node.attributes['href']?.trim() ?? '';
    if (tag == 'a' && href.isNotEmpty && href != '#') {
      final role = '${_attribute(node, 'epub:type')} '
          '${node.attributes['role'] ?? ''} ${node.className}'.toLowerCase();
      link = _RawLink(href,
          isNoteRef: role.contains('noteref') || role.contains('footnote'));
    }
    if (tag == 'ruby') rubyStart = buffer.length;
    final isCell = tag == 'td' || tag == 'th';
    final cellStart = buffer.length;
    final cellFlush = flushes;

    for (final child in node.nodes) {
      walk(child);
    }

    if (isCell && flushes == cellFlush) {
      cells.add((
        start: cellStart,
        end: buffer.length,
        span: (int.tryParse(node.attributes['colspan'] ?? '') ?? 1)
            .clamp(1, 20),
      ));
    }
    // Flush BEFORE leaving the heading scope so the heading's own text is
    // still tagged with the heading kind.
    if (isBlock || isHeading) flush();
    if (isHeading) headingDepth--;
    if (isList) lists.removeLast();
    (style, align, indent, link) = outer;
    if (tag == 'li' || isList) marker = '';
    if (id != null && id.isNotEmpty) openAnchors.add(id);
    if (isBlock) {
      // An id on a page-sized block must not make the whole page a note.
      for (final anchor in openAnchors) {
        final start = out.anchorToParagraph[anchor]!;
        out.anchorEnds.putIfAbsent(
            anchor,
            () => _containerTags.contains(tag) && anchor != id
                ? start + 1
                : out.texts.length);
      }
      openAnchors.clear();
    }
  }

  final bodies = document.getElementsByTagName('body');
  if (bodies.isNotEmpty) {
    walk(bodies.first);
  }
  flush();
  return out;
}

/// Core paragraph walk. Public so golden tests can drive it with
/// hand-constructed [EpubChapterSource]s.
Future<EpubParseResult> computeEpubParseResultFromSources(
    List<EpubChapterSource> parsedChapters) async {
  String? filename = '';
  final List<int> chapterIndexes = [];
  int paragraphCount = 0;
  int currentFileStart = 0;
  Map<String, int> currentFileAnchors = const {};

  // Paragraph content is emitted by the SAME traversal that counts the
  // paragraphs — index alignment between count and content is structural,
  // not something a second walk could drift away from (§3.6 determinism).
  final contentBytes = BytesBuilder(copy: false);
  final contentRanges = <int>[];
  final kinds = BytesBuilder(copy: false);
  var contentCursor = 0;

  for (final chapter in parsedChapters) {
    if (filename != chapter.contentFileName) {
      filename = chapter.contentFileName;
      currentFileStart = paragraphCount;
      final document = _chapterDocument(await chapter.readHtml());
      if (document == null) {
        currentFileAnchors = const {};
      } else {
        final linearized = _linearizeChapterDocument(document);
        currentFileAnchors = linearized.anchorToParagraph;
        paragraphCount += linearized.texts.length;
        for (var i = 0; i < linearized.texts.length; i++) {
          final encoded = utf8.encode(linearized.texts[i]);
          contentBytes.add(encoded);
          contentRanges
            ..add(contentCursor)
            ..add(contentCursor + encoded.length);
          contentCursor += encoded.length;
          kinds.addByte(linearized.kinds[i]);
        }
      }
    }

    if (chapter.anchor == null) {
      chapterIndexes.add(currentFileStart);
      continue;
    }

    final anchorOffset = currentFileAnchors[chapter.anchor];
    chapterIndexes.add(anchorOffset == null
        ? currentFileStart
        : (currentFileStart + anchorOffset)
            .clamp(currentFileStart, paragraphCount));
  }

  final chapterMeta = parsedChapters
      .map((c) => EpubChapterMeta(title: c.title))
      .toList(growable: false);

  return EpubParseResult(
    paragraphCount: paragraphCount,
    chapterStartIndexes: chapterIndexes,
    chapters: chapterMeta,
    paragraphBytes: contentBytes.takeBytes(),
    paragraphRanges: contentRanges,
    paragraphKinds: kinds.takeBytes(),
  );
}

/// Isolate worker: pulls ONE image resource out of the EPUB zip by matching
/// the raw `src` href against archive entry paths. Suffix matching tolerates
/// relative prefixes (`../images/x.png` vs `OEBPS/images/x.png`). Returns
/// null when the resource is missing or unreadable — callers render a
/// placeholder.
Uint8List? extractEpubImageBytes(Uint8List sourceBytes, String rawSrc) {
  try {
    final needle = _normalizeImageNeedle(rawSrc);
    if (needle == null) return null;
    final archive = ZipDecoder().decodeBytes(sourceBytes);
    return readZipBytes(archive, needle);
  } catch (_) {
    return null;
  }
}

/// Parses raw EPUB bytes into the paragraph DTO. The own package parser
/// (P3c) is tolerant by construction — missing chapter files, absent TOCs
/// and separator-mangled hrefs all degrade instead of throwing, so the old
/// zip-repair retry loop (write empty stubs, re-encode the whole archive)
/// is gone.
Future<EpubParseResult> parseEpubBytesInIsolate(Uint8List bytes) {
  final package = parseEpubPackage(bytes);
  return computeEpubParseResultForPackage(package);
}

/// Isolate entry that reads the EPUB from [path] *inside* the isolate — the
/// book bytes never exist on the main isolate. Feeding parse via a byte
/// array instead means the file is held on the main isolate AND copied
/// across the isolate boundary: 2× the book size of avoidable peak memory,
/// which is exactly what OOM'd large EPUBs on tight devices.
Future<EpubParseResult> parseEpubFileInIsolate(String path,
    {int maxPackageBytes = kMaxEpubPackageBytes}) async {
  final file = File(path);
  final length = await file.length();
  // Refuse before readAsBytes allocates: past this ceiling the "book" is
  // pathological and the whole-package read alone would OOM tight devices.
  if (length > maxPackageBytes) {
    throw FormatException(
        'EPUB package too large: $length > $maxPackageBytes bytes');
  }
  final bytes = await file.readAsBytes();
  return parseEpubBytesInIsolate(bytes);
}

/// Whole-package ceiling (512 MB) for the parse path, which reads the entire
/// EPUB into the isolate heap. Largest real book seen in the field so far:
/// a 184 MB illustrated EPUB — this leaves generous headroom while stopping
/// multi-GB pathological files at the door.
const int kMaxEpubPackageBytes = 512 * 1024 * 1024;

/// Streams the ZIP directory and inflates only the resolved image entry.
/// A suffix search here could substitute another chapter's image.
Uint8List? extractEpubImageBytesFromFile(String path, String entryPath) {
  if (entryPath.isEmpty) return null;
  InputFileStream? input;
  try {
    input = InputFileStream(path);
    final archive = ZipDecoder().decodeStream(input);
    final entry = archive.findFile(entryPath);
    return entry != null && entry.isFile ? readZipEntryBytes(entry) : null;
  } catch (_) {
    return null;
  } finally {
    input?.close();
  }
}

final _imageHrefSuffix = RegExp(r'[?#]');

String _resolveImagePath(String chapterDir, String rawSrc) {
  var href = rawSrc.trim().replaceAll('\\', '/');
  final suffix = href.indexOf(_imageHrefSuffix);
  if (suffix != -1) href = href.substring(0, suffix);
  final uri = Uri.tryParse(href);
  if (href.isEmpty || uri == null || uri.hasScheme || uri.hasAuthority) {
    return '';
  }
  try {
    // Strip literal suffixes before decoding so encoded # and ? can be part
    // of the ZIP entry name.
    return resolveHref(href.startsWith('/') ? '' : chapterDir, href).path;
  } on ArgumentError {
    return '';
  } on FormatException {
    return '';
  }
}

Map<String, String?> _uniqueFoldedPaths(Archive archive) {
  final paths = <String, String?>{};
  for (final entry in archive.files) {
    if (!entry.isFile) continue;
    final path = entry.name.replaceAll('\\', '/').toLowerCase();
    paths.update(path, (_) => null, ifAbsent: () => entry.name);
  }
  return paths;
}

/// Strips query/fragment and leading `./`/`../` segments; lowercases for
/// case-insensitive matching. Returns null for unusable inputs.
String? _normalizeImageNeedle(String rawSrc) {
  var needle = rawSrc.trim();
  if (needle.isEmpty) return null;
  final cut = needle.indexOf(_imageHrefSuffix);
  if (cut != -1) needle = needle.substring(0, cut);
  needle = needle.replaceAll('\\', '/');
  while (needle.startsWith('./') || needle.startsWith('../')) {
    needle = needle.startsWith('./') ? needle.substring(2) : needle.substring(3);
  }
  if (needle.isEmpty) return null;
  return needle.toLowerCase();
}
