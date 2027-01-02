/// System back inside the reader peels one layer at a time: a grown One Paper
/// sheet (or the brightness popover) closes first; only a resting dock exits.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/feature_manager.dart';
import 'package:nyan_read/core/services/privacy_screen_service.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/services/reading_reminder_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/nyan_colors.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/bookmark/bookmark_list_page.dart';
import 'package:nyan_read/modules/reader/controllers/reader_controller_provider.dart';
import 'package:nyan_read/modules/reader/reader_engine/page_turn_request.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';
import 'package:nyan_read/modules/reader/reader_page.dart';
import 'package:nyan_read/modules/reader/widgets/one_paper_dock.dart';
import 'package:nyan_read/modules/reader/widgets/reader_brightness_popover.dart';
import 'package:nyan_read/modules/reader/widgets/reader_settings/reader_settings_theme_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reader_menu_test.dart' show MockReaderController, MockThemeManager;

class _OneBookDb extends DatabaseService {
  @override
  Future<Map<String, dynamic>?> getBookById(String bookId) async => {
        'id': bookId,
        'title': 'Test Book',
        'file_path': '/test/path',
        'format': 'txt',
        'is_private': 0,
      };
}

class _CanvasController extends MockReaderController {
  _CanvasController(this.canvas);
  final Color canvas;
  @override
  Color get backgroundColor => canvas;
}

class _TurnCounter extends MockReaderController {
  final turns = <String>[];
  @override
  Future<void> nextPage({PageTurnRequest? request}) async => turns.add('next');
  @override
  Future<void> previousPage({PageTurnRequest? request}) async =>
      turns.add('previous');
}

class _SeekController extends MockReaderController {
  ReadingPosition place = const ReadingPosition(paragraphIndex: 3);
  final jumps = <int>[];
  @override
  ReadingPosition? get currentPosition => place;
  @override
  ReadingPosition? positionForProgress(double progress) =>
      ReadingPosition(paragraphIndex: (progress * 100).round());
  @override
  Future<void> jumpToPosition(ReadingPosition position) async {
    place = position;
    jumps.add(position.paragraphIndex!);
  }
}

class _PagedController extends _TurnCounter {
  @override
  ({int page, int count})? get realPage => (page: 7, count: 12);
  @override
  List<ReaderChapter> get chapters => const [
        ReaderChapter(
            title: '',
            index: 0,
            locator: ChapterLocator(pageNumber: 1),
            isSynthetic: true),
      ];
}

void main() {
  Future<void> openReader(WidgetTester tester,
      {Color canvas = Colors.white,
      Map<String, Object> settings = const {},
      ReaderController? controller}) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(settings);
    final prefs = ReaderPreferencesService();
    await prefs.initialize();
    final themeManager = MockThemeManager();
    final navKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceRpProvider.overrideWithValue(_OneBookDb()),
        readerPreferencesRpProvider.overrideWithValue(prefs),
        readingReminderRpProvider.overrideWithValue(ReadingReminderService()),
        themeManagerRpProvider.overrideWithValue(themeManager),
        featureManagerRpProvider.overrideWithValue(FeatureManager()),
        privacyScreenRpProvider
            .overrideWithValue(PrivacyScreenService(nativeEnabled: false)),
        readerControllerRpProvider
            .overrideWith(
                (ref, args) => controller ?? _CanvasController(canvas)),
      ],
      child: MaterialApp(
        navigatorKey: navKey,
        theme: themeManager.currentThemeData,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Text('shelf'),
      ),
    ));
    navKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const ReaderPage(bookId: 'b1'),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
  }

  bool sheetOpen(WidgetTester tester) =>
      tester.widget<OnePaperDock>(find.byType(OnePaperDock)).sheetOpen;

  testWidgets('chrome takes its brightness from the canvas, not the app',
      (tester) async {
    await openReader(tester, canvas: NyanColors.readerBgCharcoal);
    Brightness chrome() =>
        Theme.of(tester.element(find.byType(OnePaperDock))).brightness;
    expect(chrome(), Brightness.dark);
  });

  testWidgets('pages that have not moved to the new look keep the old one',
      (tester) async {
    await openReader(tester, canvas: NyanColors.readerBgCharcoal);
    NyanTheme look(Type page) =>
        Theme.of(tester.element(find.byType(page))).extension<NyanTheme>()!;
    expect(look(OnePaperDock).paper, isTrue);
    expect(look(OnePaperDock).surface, NyanColors.readerBgCharcoal);

    await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bookmarks'));
    await tester.pumpAndSettle();
    expect(look(BookmarkListPage).paper, isFalse);
    expect(look(BookmarkListPage).brightness, Brightness.dark);
  });

  testWidgets('every top-bar button has a name; the bookmark one has two',
      (tester) async {
    await openReader(tester);
    await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
    await tester.pumpAndSettle();
    for (final name in [
      'Back',
      'Brightness',
      'Bookmark this page',
      'App settings',
    ]) {
      expect(find.byTooltip(name), findsOneWidget, reason: name);
    }

    await tester.tap(find.byTooltip('Bookmark this page'));
    await tester.pumpAndSettle();
    expect(find.byIcon(NyanIcons.bookmarkFilled), findsOneWidget);
    expect(find.text('Bookmark removed'), findsNothing);

    await tester.tap(find.byTooltip('Remove bookmark'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Bookmark this page'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove bookmark'), findsOneWidget);
    // Outlive the toast: the next test must not inherit it.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  });

  testWidgets('re-tapping the ticked swatch keeps follow-theme on',
      (tester) async {
    var picks = 0;
    await tester.pumpWidget(MaterialApp(
      theme: MockThemeManager().currentThemeData,
      home: Scaffold(
        body: ReaderSettingsThemePanel(
          currentBackground: NyanColors.paperLight,
          onSelectBackground: (_) => picks++,
          followsAppTheme: true,
          onToggleFollowsAppTheme: (_) {},
          loc: lookupAppLocalizations(const Locale('en')),
        ),
      ),
    ));
    await tester.tap(find.text('Off-white'));
    expect(picks, 0);
    await tester.tap(find.text('Sepia'));
    expect(picks, 1);
  });

  testWidgets('back collapses a grown sheet before leaving the reader',
      (tester) async {
    await openReader(tester);
    tester
        .widget<DockFooter>(find.byType(DockFooter))
        .onAction(DockAction.settings);
    await tester.pumpAndSettle();
    expect(sheetOpen(tester), isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(sheetOpen(tester), isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsNothing);
    expect(find.text('shelf'), findsOneWidget);
  });

  testWidgets('back closes the brightness popover before leaving the reader',
      (tester) async {
    await openReader(tester);
    // Centre tap raises the chrome so the top-bar sun button is hittable.
    await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(NyanIcons.sun));
    await tester.pumpAndSettle();
    bool popoverVisible() => tester
        .widget<ReaderBrightnessPopover>(find.byType(ReaderBrightnessPopover))
        .visible;
    expect(popoverVisible(), isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(popoverVisible(), isFalse);
  });

  testWidgets('several drags lead back to where the first one began',
      (tester) async {
    final controller = _SeekController();
    await openReader(tester, controller: controller);
    await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(Slider));
    for (final x in [.8, .2]) {
      await tester.tapAt(Offset(bar.left + bar.width * x, bar.center.dy));
      await tester.pumpAndSettle();
    }
    expect(controller.jumps, hasLength(2));
    // The way back must not lie on the controls.
    expect(tester.getRect(find.text('Go back')).bottom,
        lessThan(tester.getRect(find.byType(DockFooter)).top));
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(controller.jumps.last, 3);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  });

  testWidgets('a PDF without an outline shows and steps through pages',
      (tester) async {
    final controller = _PagedController();
    await openReader(tester, controller: controller);
    // The caption while reading, and the bar with the controls.
    expect(find.text('Page 7 of 12'), findsNWidgets(2));
    await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(NyanIcons.chevronRight));
    await tester.pumpAndSettle();
    expect(controller.turns, ['next']);
  });

  testWidgets('adjusting the page never covers it', (tester) async {
    await openReader(tester);
    await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
    await tester.pumpAndSettle();
    final topBar = tester.getRect(find.byTooltip('Brightness'));
    // Bars and cards are one kind of layer (AGENTS.md §4.3).
    Color paperAround(Finder inside) =>
        Theme.of(tester.element(inside)).colorScheme.surface;
    final page = Theme.of(tester.element(find.byType(OnePaperDock)));
    final bar = paperAround(find.byTooltip('Brightness'));
    expect(bar, isNot(page.colorScheme.surface));
    expect(paperAround(find.byType(DockFooter)), bar);

    await tester.tap(find.byIcon(NyanIcons.sun));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    final slider = tester.getRect(find.descendant(
        of: find.byType(ReaderBrightnessPopover),
        matching: find.byType(Slider)));
    expect(tester.getRect(find.text('Brightness')).top,
        greaterThan(topBar.bottom));
    expect(
        paperAround(find.descendant(
            of: find.byType(ReaderBrightnessPopover),
            matching: find.byType(Slider))),
        bar);
    expect(slider.bottom, lessThan(1200 * .3));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    tester
        .widget<DockFooter>(find.byType(DockFooter))
        .onAction(DockAction.settings);
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    final dock = tester.getRect(find
        .descendant(
            of: find.byType(OnePaperDock),
            matching: find.byType(AnimatedContainer))
        .first);
    expect(dock.top, greaterThanOrEqualTo(1200 * .55));
  });

  for (final (name, size, scale) in [
    ('landscape', const Size(844, 390), 1.0),
    ('a small phone at 1.3x text', const Size(320, 640), 1.3),
  ]) {
    testWidgets('the controls fit $name', (tester) async {
      await openReader(tester);
      tester.view.physicalSize = size * 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(ReaderPage)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(NyanIcons.sun));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      for (final sheet in [DockAction.settings, DockAction.chapters]) {
        tester.widget<DockFooter>(find.byType(DockFooter)).onAction(sheet);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$sheet');
        // The way out must stay on the screen.
        final panel = tester.getRect(find
            .descendant(
                of: find.byType(OnePaperDock),
                matching: find.byType(AnimatedContainer))
            .first);
        expect(panel.top, greaterThanOrEqualTo(0), reason: '$sheet');
      }
    });
  }

  testWidgets('volume keys turn pages only when asked to', (tester) async {
    final off = _TurnCounter();
    await openReader(tester, controller: off);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown),
        isFalse);
    expect(off.turns, isEmpty);
  });

  testWidgets('volume down is forward; an open sheet gives the keys back',
      (tester) async {
    final controller = _TurnCounter();
    await openReader(tester,
        controller: controller,
        settings: {'reader_volume_keys_turn_pages': true});
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown),
        isTrue);
    await tester.pumpAndSettle();
    // Turns are spaced by a real clock.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)));
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeUp), isTrue);
    await tester.pumpAndSettle();
    expect(controller.turns, ['next', 'previous']);

    tester
        .widget<DockFooter>(find.byType(DockFooter))
        .onAction(DockAction.settings);
    await tester.pumpAndSettle();
    expect(sheetOpen(tester), isTrue);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown),
        isFalse);
    expect(controller.turns, hasLength(2));
  });
}
