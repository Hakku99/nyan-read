import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_book_cover.dart';
import 'package:nyan_read/core/ui/components/nyan_book_grid_card.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';

Book _book({String title = '长夜行舟', double progress = 0}) => Book(
      id: '1',
      title: title,
      author: '作者',
      format: 'txt',
      currentProgress: progress,
      contentSignature: 'sig',
    );

Future<void> _pump(WidgetTester tester, Widget child,
    {double width = 112, ThemeData? theme}) =>
    tester.pumpWidget(MaterialApp(
      theme: theme ?? themePresets[ThemePreset.creamLight]!.themeData,
      home:
          Scaffold(body: Center(child: SizedBox(width: width, child: child))),
    ));

void main() {
  group('cover of a book without a picture', () {
    Color tint(WidgetTester tester) => tester
        .widgetList<ColoredBox>(find.descendant(
            of: find.byType(NyanBookCover), matching: find.byType(ColoredBox)))
        .last
        .color;

    testWidgets('a soft tint with the book glyph, and no writing',
        (tester) async {
      await _pump(tester, NyanBookCover(book: _book()));
      expect(find.byIcon(NyanIcons.book), findsOneWidget);
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('is plain grey in the dark', (tester) async {
      await _pump(tester, NyanBookCover(book: _book()),
          theme: themePresets[ThemePreset.sumiDark]!.themeData);
      final color = tint(tester);
      expect(color.r, closeTo(color.g, 0.001));
      expect(color.g, closeTo(color.b, 0.001));
    });
  });

  group('grid card', () {
    NyanBookGridCard card(
            {double progress = 0, bool selecting = false, bool on = false}) =>
        NyanBookGridCard(
          book: _book(progress: progress),
          isSelectionMode: selecting,
          isSelected: on,
          onTap: () {},
        );

    testWidgets('titles line up with and without progress', (tester) async {
      await _pump(tester, card());
      expect(find.byType(LinearProgressIndicator), findsNothing);
      final y = tester.getTopLeft(find.text('长夜行舟')).dy;
      await _pump(tester, card(progress: 0.4));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.getTopLeft(find.text('长夜行舟')).dy, y);
    });

    testWidgets('the file type is on the cover', (tester) async {
      await _pump(tester, card());
      final badge = tester.getRect(find.text('TXT'));
      final cover = tester.getRect(find.byType(NyanBookCover));
      expect(cover.contains(badge.topLeft), isTrue);
      expect(cover.contains(badge.bottomRight), isTrue);
    });

    testWidgets('multi-select shows a tick, not only a colour',
        (tester) async {
      await _pump(tester, card(selecting: true));
      expect(find.byIcon(NyanIcons.check), findsNothing);
      await _pump(tester, card(selecting: true, on: true));
      expect(find.byIcon(NyanIcons.check), findsOneWidget);
    });

    testWidgets('reads out title, progress and selection', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, card(progress: 0.42, selecting: true, on: true));
      expect(
        tester.getSemantics(find.bySemanticsLabel('长夜行舟, TXT, 42%')),
        matchesSemantics(
          label: '长夜行舟, TXT, 42%',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    for (final scale in [1.0, 1.3]) {
      testWidgets('fits its grid cell at $scale x text', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: themePresets[ThemePreset.sumiDark]!.themeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => GridView(
                padding: const EdgeInsets.all(16),
                gridDelegate: NyanBookGridCard.gridDelegate(context),
                children: [
                  NyanBookGridCard(
                    book: _book(title: '很长的书名' * 8, progress: 0.5),
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
