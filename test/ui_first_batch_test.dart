/// Reader comfort: the bookmark button, surfaces opened from a dark page, and
/// names for controls that only show an icon.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/components.dart';
import 'package:nyan_read/core/ui/nyan_page_route.dart';
import 'package:nyan_read/core/ui/nyan_sheet.dart';
import 'package:nyan_read/core/utils/snackbar_utils.dart';
import 'package:nyan_read/modules/reader/controllers/content_meta_manager.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';

import '../tool/reader_baseline/baseline_support.dart';

class _BookmarkDb extends DatabaseService {
  final rows = <Map<String, dynamic>>[];
  @override
  Future<List<Map<String, dynamic>>> getBookmarks(String bookId) async =>
      [...rows];
  @override
  Future<void> insertBookmark(Map<String, dynamic> bookmarkData) async =>
      rows.add(bookmarkData);
  @override
  Future<void> deleteBookmark(String id) async =>
      rows.removeWhere((r) => r['id'] == id);
}

void main() {
  final light = themePresets[ThemePreset.creamLight]!.themeData;
  final dark = themePresets[ThemePreset.sumiDark]!.themeData;

  test('navigation bar: no system band, icons that contrast with the page', () {
    for (final b in Brightness.values) {
      final style = nyanSystemOverlayStyle(b);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
      expect(style.systemNavigationBarIconBrightness, isNot(b));
    }
  });

  test('a book without an author has no author, whatever the row says', () {
    Book by(String author) =>
        Book(id: '1', title: 't', author: author, format: 'txt');
    expect(by('Unknown').knownAuthor, isNull);
    expect(by('  ').knownAuthor, isNull);
    expect(by(' 鲁迅 ').knownAuthor, '鲁迅');
  });

  for (final format in ['txt', 'epub']) {
    for (final mode in [PageTurnMode.tap, PageTurnMode.swipe]) {
      testWidgets('$format ${mode.name}: a bookmark belongs to its own page',
          (tester) async {
        // One paragraph spans many pages, so the paragraph alone cannot tell.
        final engine =
            await mountFixture(tester, format, mode, oversized: true);
        bool visible(ReadingPosition p) =>
            engine.positionVisibilityCapability!.isPositionVisible(p);

        final here = engine.getCurrentPosition()!;
        expect(visible(here), isTrue);
        await perform(tester, engine.nextPage);
        await perform(tester, engine.nextPage);
        final later = engine.getCurrentPosition()!;
        expect(visible(here), isFalse);
        expect(visible(later), isTrue);
        await perform(tester, engine.previousPage);
        await perform(tester, engine.previousPage);
        expect(visible(here), isTrue);
        expect(visible(later), isFalse);
      });
    }
  }

  testWidgets('bookmarks on the page can be taken off and put back',
      (tester) async {
    final engine = await mountFixture(tester, 'txt', PageTurnMode.tap);
    final db = _BookmarkDb();
    final manager = ContentMetaManager(
      engine: engine,
      book: Book(id: 'b', title: 't', author: 'a', format: 'txt'),
      onMetaChanged: () {},
      databaseService: db,
    );
    await manager.loadBookmarks();
    expect(manager.bookmarksOnPage(), isEmpty);

    await manager.addBookmark();
    db.rows.single['note'] = 'keep me';
    final here = manager.bookmarksOnPage();
    expect(here, hasLength(1));

    await perform(tester, engine.nextPage);
    expect(manager.bookmarksOnPage(), isEmpty);
    await perform(tester, engine.previousPage);

    await manager.removeBookmarks(here);
    expect(db.rows, isEmpty);
    expect(manager.bookmarksOnPage(), isEmpty);
    await manager.restoreBookmarks(here);
    expect(db.rows.single['note'], 'keep me');
    expect(manager.bookmarksOnPage(), hasLength(1));
  });

  testWidgets('a damaged bookmark row does not hide the others',
      (tester) async {
    final engine = await mountFixture(tester, 'txt', PageTurnMode.tap);
    final db = _BookmarkDb()
      ..rows.add({'id': 'x', 'position_type': 'txt', 'position_payload': '{'});
    final manager = ContentMetaManager(
      engine: engine,
      book: Book(id: 'b', title: 't', author: 'a', format: 'txt'),
      onMetaChanged: () {},
      databaseService: db,
    );
    await manager.addBookmark();
    await manager.loadBookmarks();
    expect(manager.bookmarksOnPage(), hasLength(1));
  });

  testWidgets('sheets, pages and toasts keep the dark page they came from',
      (tester) async {
    late BuildContext inner;
    await tester.pumpWidget(MaterialApp(
      theme: light,
      home: Theme(
        data: dark,
        child: Builder(builder: (context) {
          inner = context;
          return const Scaffold(body: Text('page'));
        }),
      ),
    ));
    Brightness of(String text) =>
        Theme.of(tester.element(find.text(text))).brightness;

    showNyanSheet<void>(context: inner, builder: (_) => const Text('sheet'));
    await tester.pumpAndSettle();
    expect(of('sheet'), Brightness.dark);
    Navigator.of(inner).pop();
    await tester.pumpAndSettle();

    Navigator.of(inner)
        .push(nyanPageRoute<void>(inner, (_) => const Text('next')));
    await tester.pumpAndSettle();
    expect(of('next'), Brightness.dark);
    expect(
        tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
                find.byType(AnnotatedRegion<SystemUiOverlayStyle>).last)
            .value
            .statusBarIconBrightness,
        Brightness.light);
    Navigator.of(inner).pop();
    await tester.pumpAndSettle();

    SnackBarUtils.show(inner, 'low');
    await tester.pumpAndSettle();
    expect(of('low'), Brightness.dark);
    final low = tester.getCenter(find.text('low')).dy;
    // A later message replaces the first and must clear the dock.
    SnackBarUtils.show(inner, 'high', bottomClearance: 152);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('high')).dy, closeTo(low - 152, 1));
    SnackBarUtils.dismiss();
    await tester.pumpAndSettle();
  });

  testWidgets('the action on a toast is a full-size button of its own',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      theme: light,
      home: Scaffold(
        body: NyanResponse(
          status: NyanResponseStatus.info,
          title: '已移除书签',
          actionLabel: '撤销',
          onActionTap: () {},
        ),
      ),
    ));
    final node = tester.getSemantics(find.bySemanticsLabel('撤销'));
    expect(node.rect.height, greaterThanOrEqualTo(44));
    expect(find.bySemanticsLabel('已移除书签'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a chip is one button that says whether it is chosen',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      theme: light,
      home: Scaffold(
        body: NyanPillButton(label: '在读', selected: true, onPressed: () {}),
      ),
    ));
    expect(find.bySemanticsLabel('在读'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('在读')),
      matchesSemantics(
        label: '在读',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });
}
