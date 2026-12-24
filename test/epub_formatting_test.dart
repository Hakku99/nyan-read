/// Publisher formatting: it is read next to the text, maps to the collapsed
/// text exactly, and is drawn and tappable.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/highlight.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/modules/reader/reader_engine/epub/epub_block_format.dart';
import 'package:nyan_read/modules/reader/reader_engine/epub/epub_parse_helpers.dart';
import 'package:nyan_read/modules/reader/reader_engine/epub/epub_reader.dart';
import 'package:nyan_read/modules/reader/reader_engine/inline_run.dart';
import 'package:nyan_read/modules/reader/widgets/highlightable_text.dart';

import '../tool/reader_baseline/baseline_support.dart';

List<int> _epub(Map<String, String> files) {
  final archive = Archive();
  void add(String name, String value) {
    final bytes = utf8.encode(value);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }

  add('META-INF/container.xml',
      '<container><rootfiles><rootfile full-path="O/c.opf"/></rootfiles></container>');
  final pages = files.keys.where((f) => f.endsWith('.xhtml')).toList();
  add('O/c.opf', '''
<package><metadata/><manifest>
${pages.map((p) => '<item id="$p" href="$p" media-type="application/xhtml+xml"/>').join()}
</manifest><spine>${pages.map((p) => '<itemref idref="$p"/>').join()}</spine></package>''');
  files.forEach((name, body) => add(
      'O/$name',
      name.endsWith('.xhtml')
          ? '<html><head><link rel="stylesheet" href="s.css"/></head><body>$body</body></html>'
          : body));
  return ZipEncoder().encode(archive);
}

typedef _Parsed = ({List<String> texts, Map<int, EpubBlockFormat> formats});

Future<_Parsed> _parse(Map<String, String> files) async {
  final result = await parseEpubBytesInIsolate(
      Uint8List.fromList(_epub(files)));
  return (
    texts: [
      for (var i = 0; i < result.paragraphCount; i++)
        utf8.decode(result.paragraphBytes.sublist(
            result.paragraphRanges[i * 2], result.paragraphRanges[i * 2 + 1]))
    ],
    formats: result.formats,
  );
}

/// `flags:text` for each run of paragraph [index].
List<String> _runs(_Parsed parsed, [int index = 0]) => [
      for (final run in parsed.formats[index]?.runs ?? const <InlineRun>[])
        '${run.flags}:${parsed.texts[index].substring(run.start, run.end)}'
    ];

void main() {
  test('tags and classes map onto the collapsed text', () async {
    final parsed = await _parse({
      's.css': '/* x */ .k, h1 {font-style:italic} p.big{font-weight:700;} '
          '.c{text-align:center} @media all {.u{text-decoration:underline}} '
          'div .k2 {font-weight:bold}',
      'a.xhtml': '<p>\n  a \n\n <b> bold\n </b>  and <em>it<b>both</b></em></p>'
          '<p class="big">x<span class="k">y</span></p>'
          '<p class="c">mid</p>'
          '<p>q<span class="u">u</span><span class="k2">no</span></p>'
          '<p><b style="font-weight:normal">plain</b></p>'
          '<h1>Head <strong>S</strong></h1>',
    });
    expect(parsed.texts.first, 'a bold and itboth');
    expect(_runs(parsed), ['1:bold ', '2:it', '3:both']);
    expect(_runs(parsed, 1), ['1:x', '3:y']);
    expect(parsed.formats[2]!.align, TextAlign.center);
    expect(_runs(parsed, 3), ['4:u']);
    expect(_runs(parsed, 4), isEmpty);
    expect(_runs(parsed, 5), ['2:Head S'],
        reason: 'headings are bold already');
  });

  test('lists, quotes, readings and table rows', () async {
    final parsed = await _parse({
      's.css': '.bare{list-style:none}',
      'a.xhtml': '<ol start="3"><li><p>c</p><p>c2</p></li><li>d'
          '<ul><li>e</li></ul></li></ol>'
          '<ul class="bare"><li>f</li></ul>'
          '<blockquote><p>g</p></blockquote>'
          '<p>x<ruby>漢<rt>かん</rt>字<rt>じ</rt></ruby></p>'
          '<table><tr><th> A </th>\n<td colspan="2">B <b>b</b></td></tr>'
          '<tr><td><p>1</p></td><td><p>2</p></td></tr></table>',
    });
    String shape(int i) {
      final f = parsed.formats[i];
      return '${f?.indent ?? 0}${f?.marker ?? ''}${parsed.texts[i]}';
    }

    expect([for (var i = 0; i < 6; i++) shape(i)],
        ['13. c', '1c2', '14. d', '2• e', '1f', '1g']);
    expect(parsed.texts[6], 'x漢字');
    expect([
      for (final r in parsed.formats[6]!.runs) (r.start, r.end, r.ruby)
    ], [
      (1, 2, 'かん'),
      (2, 3, 'じ')
    ]);
    final cells = parsed.formats[7]!.cells;
    expect([
      for (final c in cells)
        (parsed.texts[7].substring(c.start, c.end).trim(), c.span)
    ], [
      ('A', 1),
      ('B b', 2)
    ]);
    expect(parsed.texts.sublist(8), ['1', '2']);
  });

  test('links resolve to paragraphs, notes and web addresses', () async {
    final parsed = await _parse({
      'a.xhtml': '<p>See <a href="b.xhtml#n1"><sup>[1]</sup></a>, '
          '<a href="b.xhtml">next</a>, <a href="https://example.com/x">web</a>, '
          '<a href="javascript:x()">js</a>, <a href="gone.xhtml">gone</a> '
          '<a href="b.xhtml#n2" epub:type="noteref">long words here</a></p>',
      'b.xhtml': '<h1>Notes</h1><div id="n1"><p>one</p><p>two</p></div>'
          '<p><a id="n2" href="a.xhtml#top">[2]</a> second</p><p>after</p>',
    });
    final links = {
      for (final run in parsed.formats[0]!.runs)
        parsed.texts[0].substring(run.start, run.end): run.link
    };
    expect(links['[1]'], const ReaderLink(paragraphIndex: 2, noteEnd: 4));
    expect(links['next'], const ReaderLink(paragraphIndex: 1));
    expect(links['web'], const ReaderLink(url: 'https://example.com/x'));
    expect(links.containsKey('js'), isFalse);
    expect(links.containsKey('gone'), isFalse);
    expect(links['long words here'],
        const ReaderLink(paragraphIndex: 4, noteEnd: 5));
    // The way back is a jump, not a note.
    expect(parsed.formats[4]!.runs.single.link,
        const ReaderLink(paragraphIndex: 0));
  });

  testWidgets('draws table cells and reports taps and selections by row',
      (tester) async {
    final dir = Directory.systemTemp.createTempSync('nyan_fmt');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/b.epub')
      ..writeAsBytesSync(_epub({
        'a.xhtml': '<table><tr><td>left</td> <td>right</td></tr></table>'
            '<p>go <a href="b.xhtml">there</a></p>'
            '<p><ruby>漢字<rt>かんじ</rt></ruby></p>',
        'b.xhtml': '<p>end</p>',
      }));
    final engine = await mountFixture(tester, 'epub', PageTurnMode.swipe,
        path: file.path, initialIndex: 0) as EpubReaderEngine;
    ReaderLink? followed;
    (int, int, String)? selected;
    Highlight? tapped;
    engine.configureInteractions(
      onLinkTapped: (link) => followed = link,
      onTextHighlighted: (_, start, end, text, __) =>
          selected = (start, end, text),
      onHighlightTapped: (h) => tapped = h,
    );
    final stored = Highlight(
        id: 'h',
        bookId: 'baseline',
        paragraphIndex: 0,
        startOffset: 5,
        endOffset: 10,
        selectedText: 'right',
        colorCode: '#F2E58A',
        createdAt: DateTime(2026));
    engine.setHighlights([stored]);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    HighlightableText cell(String text) => tester
        .widgetList<HighlightableText>(find.byType(HighlightableText))
        .singleWhere((w) => w.text == text);
    expect(cell('left').highlights, isEmpty);
    final right = cell('right');
    expect(right.highlights.single.startOffset, 0);
    right.onTextSelected!(0, 1, 3, 'ig', '#fff');
    expect(selected, (6, 8, 'ig'));
    right.onHighlightTap!(right.highlights.single);
    expect(tapped, same(stored));

    void tapLink(InlineSpan span) => span.visitChildren((child) {
          final recognizer = child is TextSpan ? child.recognizer : null;
          if (recognizer is TapGestureRecognizer) recognizer.onTap!();
          return true;
        });
    final editable = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .singleWhere((e) => e.controller.text == 'go there');
    tapLink(editable.controller.buildTextSpan(
        context: tester.element(find.byWidget(editable)),
        withComposing: false));
    expect(followed, const ReaderLink(paragraphIndex: 3));
  });
}
