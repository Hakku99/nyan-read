import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/highlight.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/modules/reader/reader_engine/inline_run.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';
import 'package:nyan_read/modules/reader/widgets/highlightable_text.dart';

import '../tool/reader_baseline/baseline_support.dart';

const _typeset = ReaderConfig(
  backgroundColor: Color(0xFFF6F3EA),
  textColor: Color(0xFF3F3A34),
  fontSize: 18,
  lineHeight: 1.5,
  marginOffset: 12,
  paragraphSpacing: 1.2,
  firstLineIndent: true,
  justify: true,
);

void main() {
  for (final format in ['txt', 'epub']) {
    testWidgets('$format: typography reflows without losing the place',
        (tester) async {
      final engine = await mountFixture(tester, format, PageTurnMode.swipe,
          oversized: true);
      await perform(tester, engine.nextPage);
      final before = engine.getCurrentPosition()!;
      expect(before.paragraphIndex, 20);
      expect(before.textOffset, greaterThan(0));

      engine.setConfig(_typeset);
      await tester.pumpAndSettle();

      final after = engine.getCurrentPosition()!;
      expect(after.paragraphIndex, 20);
      expect(after.textOffset, before.textOffset);
      final text = tester.widget<EditableText>(find.byType(EditableText).first);
      expect(text.controller.text, startsWith(ReaderConfig.indentPrefix));
      expect(text.textAlign, TextAlign.justify);
    });
  }

  for (final format in ['txt', 'epub']) {
    testWidgets('$format: a place saved before the defaults changed reopens',
        (tester) async {
      final engine = await mountFixture(tester, format, PageTurnMode.swipe,
          oversized: true);
      await perform(tester, engine.nextPage);
      final before = engine.getCurrentPosition()!;
      expect(before.textOffset, greaterThan(0));
      final saved = ReadingPosition.fromJson(format, before.toJson());

      await tester.pumpWidget(const SizedBox());
      final reopened = await mountFixture(tester, format, PageTurnMode.swipe,
          oversized: true, initialIndex: 0);
      reopened.setConfig(_typeset);
      await perform(tester, () => reopened.goToPosition(saved));

      final after = reopened.getCurrentPosition()!;
      expect(after.paragraphIndex, before.paragraphIndex);
      expect(after.textOffset, before.textOffset);
    });
  }

  test('default typography keeps the layout identity of older positions', () {
    expect(baselineConfig(PageTurnMode.swipe).typographyIdentity, isEmpty);
    expect(_typeset.typographyIdentity, isNotEmpty);
  });

  test('text that is already indented is not indented again', () {
    expect(_typeset.wantsIndent('\u3000\u3000text'), isFalse);
    expect(_typeset.wantsIndent('text'), isTrue);
  });

  testWidgets('justified text keeps its first-line indent', (tester) async {
    Future<double> firstCharacter(TextAlign align) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: HighlightableText(
            text: '春天来了花园里的小猫在阳光下打盹' * 8,
            prefix: ReaderConfig.indentPrefix,
            paragraphIndex: 0,
            highlights: const [],
            textAlign: align,
            style: const TextStyle(fontSize: 19, color: Colors.black),
            backgroundColor: Colors.white,
          ),
        ),
      ));
      final state = tester.state<EditableTextState>(find.byType(EditableText));
      // Copying takes the controller's text: real spaces, not the stand-in.
      expect(state.textEditingValue.text, startsWith(ReaderConfig.indentPrefix));
      return state.renderEditable
          .getLocalRectForCaret(const TextPosition(offset: 2))
          .left;
    }

    final plain = await firstCharacter(TextAlign.start);
    expect(plain, closeTo(38, 1));
    // Justifying may widen the gaps a little, never swallow the indent.
    expect(await firstCharacter(TextAlign.justify), closeTo(plain, 3));
    expect(await firstCharacter(TextAlign.start), plain);
  });

  testWidgets('prefix, inline styles, links and highlights share offsets',
      (tester) async {
    ReaderLink? tapped;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HighlightableText(
          text: 'plain bold link',
          prefix: ReaderConfig.indentPrefix,
          paragraphIndex: 0,
          runs: const [
            InlineRun(6, 10, flags: InlineRun.bold),
            InlineRun(11, 15, link: ReaderLink(paragraphIndex: 4)),
          ],
          highlights: [
            Highlight(
                id: 'h',
                bookId: 'b',
                paragraphIndex: 0,
                startOffset: 8,
                endOffset: 13,
                selectedText: 'ld li',
                colorCode: '#F2E58A',
                createdAt: DateTime(2026)),
          ],
          onLinkTap: (link) => tapped = link,
          style: const TextStyle(fontSize: 18, color: Colors.black),
          backgroundColor: Colors.white,
        ),
      ),
    ));
    final state = tester.state<EditableTextState>(find.byType(EditableText));
    final pieces = <String, TextStyle>{};
    state.renderEditable.text!.visitChildren((span) {
      if (span is TextSpan && span.text != null) {
        pieces[span.text!] = span.style!;
      }
      return true;
    });
    expect(pieces.keys,
        [ReaderConfig.indentPrefix, 'plain ', 'bo', 'ld', ' ', 'li', 'nk']);
    expect(pieces['ld']!.fontWeight, FontWeight.w600);
    expect(pieces['ld']!.backgroundColor, isNotNull);
    expect(pieces['bo']!.backgroundColor, isNull);
    expect(pieces['nk']!.decoration, TextDecoration.underline);

    final box = state.renderEditable.getLocalRectForCaret(
        const TextPosition(offset: 2 + 14));
    await tester.tapAt(state.renderEditable.localToGlobal(box.center));
    await tester.pump(const Duration(seconds: 1));
    expect(tapped, const ReaderLink(paragraphIndex: 4));
  });
}
