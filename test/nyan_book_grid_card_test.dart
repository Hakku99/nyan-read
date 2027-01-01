import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/theme/nyan_colors.dart';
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
    {double width = 112, double scale = 1}) =>
    tester.pumpWidget(MaterialApp(
      theme: readerThemeData(NyanColors.paperLight),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
            body: Center(child: SizedBox(width: width, child: child))),
      ),
    ));

void main() {
  group('cloth cover', () {
    test('a book always has the same colour, and all six are used', () {
      final used = {
        for (var i = 0; i < 200; i++) NyanClothCover.colorFor('signature $i')
      };
      expect(used, NyanColors.cloth.toSet());
      // Pinned: another hash would repaint every shelf.
      expect(NyanColors.cloth.indexOf(NyanClothCover.colorFor('sig')), 5);
    });

    testWidgets('has the title on its label, upright in columns',
        (tester) async {
      await _pump(tester, NyanBookCover(book: _book(title: '北境守望者与无名之城')));
      final right = tester.getRect(find.text('北\n境\n守\n望\n者'));
      final left = tester.getRect(find.text('与\n无\n名\n之\n城'));
      expect(left.right, lessThanOrEqualTo(right.left));
      final cover = tester.getRect(find.byType(NyanBookCover));
      expect(cover.contains(right.bottomRight), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not grow its label with the system font',
        (tester) async {
      await _pump(tester, NyanBookCover(book: _book()));
      final before = tester.getSize(find.text('长\n夜\n行\n舟'));
      await _pump(tester, NyanBookCover(book: _book()), scale: 1.3);
      expect(tester.getSize(find.text('长\n夜\n行\n舟')), before);
    });

    testWidgets('a thumbnail has no writing', (tester) async {
      await _pump(tester, NyanBookCover(book: _book()), width: 44);
      expect(find.byType(Text), findsNothing);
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
        tester.getSemantics(find.bySemanticsLabel('长夜行舟, 42%')),
        matchesSemantics(
          label: '长夜行舟, 42%',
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
          theme: readerThemeData(NyanColors.paperDark),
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
