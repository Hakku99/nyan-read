/// The shelf screen around a reload: it keeps its place, and a read that
/// failed never looks like an empty shelf.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyan_read/core/router/app_router.dart';
import 'package:nyan_read/core/services/bookshelf_preferences_service.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/feature_manager.dart';
import 'package:nyan_read/core/services/privacy_screen_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_primary_button.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/l10n/app_localizations_en.dart';
import 'package:nyan_read/modules/bookshelf/bookshelf_view_model_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Db extends DatabaseService {
  bool fail = false;

  @override
  Future<List<Map<String, dynamic>>> getBooks(
      {bool isPrivate = false, String orderBy = ''}) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    if (fail) throw StateError('db');
    return [
      if (!isPrivate)
        for (var i = 0; i < 90; i++)
          {
            'id': 'b$i',
            'title': 'Book $i',
            'file_path': '/x/$i.txt',
            'format': 'txt',
            if (i == 4) ...{'current_progress': 0.3, 'last_read_at': 9},
          }
    ];
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late _Db db;
  late ProviderContainer container;

  Future<void> pumpShelf(WidgetTester tester,
      {bool fail = false, Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    final shelfPrefs = BookshelfPreferencesService();
    await shelfPrefs.initialize();
    db = _Db()..fail = fail;
    container = ProviderContainer(overrides: [
      databaseServiceRpProvider.overrideWithValue(db),
      bookshelfPreferencesRpProvider.overrideWithValue(shelfPrefs),
      featureManagerRpProvider.overrideWithValue(FeatureManager()),
      privacyScreenRpProvider
          .overrideWithValue(PrivacyScreenService(nativeEnabled: false)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      // The app's own route: back on the bottom page is the router's business.
      child: MaterialApp.router(
        theme: themePresets[ThemePreset.creamLight]!.themeData,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(routes: [
          for (final route in appRouter.configuration.routes)
            if (route is GoRoute && route.path == '/') route,
        ]),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
  }

  double offset(WidgetTester tester) => tester
      .state<ScrollableState>(find
          .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable))
          .first)
      .position
      .pixels;

  void usePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(392, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('a reload keeps the books on screen and the scroll position',
      (tester) async {
    await pumpShelf(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
    await tester.pump();
    final before = offset(tester);
    expect(before, greaterThan(500));

    final reload = container.read(bookshelfViewModelRpProvider).loadBooks();
    await tester.pump(const Duration(milliseconds: 16));
    expect(offset(tester), before);
    await tester.pump(const Duration(milliseconds: 60));
    await reload;
    await tester.pump();
    expect(offset(tester), before);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a failed first read offers a retry, not an empty shelf',
      (tester) async {
    await pumpShelf(tester, fail: true);
    expect(find.text(loc.failedToLoadShelf), findsOneWidget);
    expect(find.text(loc.emptyShelfTitle), findsNothing);
    // As wide as its words, not as the page (the notes page has the same).
    expect(
        tester.getSize(find.widgetWithText(NyanPrimaryButton, loc.retry)).width,
        lessThan(160));

    db.fail = false;
    await tester.tap(find.text(loc.retry));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(find.text(loc.failedToLoadShelf), findsNothing);
    expect(find.text('Book 0'), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('multi-select moves nothing and back leaves it', (tester) async {
    usePhone(tester);
    await pumpShelf(tester, prefs: {
      'bookshelf_chapter_names': '{"b4":"Chapter 9"}',
    });
    final vm = container.read(bookshelfViewModelRpProvider);
    List<Rect> places() => [
          for (final text in ['Book 0', 'Book 7', loc.shelfFilterUnread, 'Chapter 9'])
            tester.getRect(find.text(text).last),
        ];
    final before = places();

    await tester.longPress(find.text('Book 0').last);
    await tester.pumpAndSettle();
    expect(vm.selectedCount, 1);
    expect(find.text('1 selected'), findsOneWidget);
    expect(places(), before);

    // A filter would hide picked books.
    await tester.tap(find.text(loc.shelfFilterUnread), warnIfMissed: false);
    await tester.pump();
    expect(vm.statusFilterFor(isPrivate: false), ShelfStatusFilter.all);

    // An open sheet goes first.
    await tester.tap(find.text(loc.delete));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(loc.cancel), findsNothing);
    expect(vm.isSelectionMode, isTrue);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(vm.isSelectionMode, isFalse);
    expect(places(), before);
    // Nothing left to close but the app.
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('the end of the shelf stays put when multi-select starts',
      (tester) async {
    usePhone(tester);
    await pumpShelf(tester);
    await tester.fling(
        find.byType(CustomScrollView), const Offset(0, -9000), 9000);
    await tester.pumpAndSettle();
    final before = offset(tester);
    await tester.longPress(find.text('Book 89').last);
    await tester.pumpAndSettle();
    expect(offset(tester), before);
    // The last title is clear of the action bar.
    expect(tester.getRect(find.text('Book 89').last).bottom,
        lessThan(tester.getRect(find.text(loc.delete)).top));
  });

  for (final setting in [true, false]) {
    testWidgets('"delete files on remove" = $setting presets the delete sheet',
        (tester) async {
      await pumpShelf(tester,
          prefs: {'bookshelf_delete_files_on_remove': setting});
      container
          .read(bookshelfViewModelRpProvider)
          .toggleSelectionMode(active: true, initialBookId: 'b0');
      await tester.pump();
      await tester.tap(find.text(loc.delete));
      await tester.pumpAndSettle();
      expect(find.text(loc.deleteBooksWithFilesBody),
          setting ? findsOneWidget : findsNothing);
      // Still only a default: one tap changes it for this delete.
      await tester.tap(find.text(loc.alsoDeleteFilesFromDevice));
      await tester.pump();
      expect(find.text(loc.deleteBooksWithFilesBody),
          setting ? findsNothing : findsOneWidget);
    });
  }
}
