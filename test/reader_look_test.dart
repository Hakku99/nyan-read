/// The reader's look (AGENTS.md §4) and what it must leave alone: the layout
/// of the text, stored settings, and pages that have not moved to it yet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/highlight.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/theme/nyan_colors.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_pill_button.dart';
import 'package:nyan_read/core/ui/components/nyan_primary_button.dart';
import 'package:nyan_read/core/ui/components/segmented_tab_control.dart';
import 'package:nyan_read/core/utils/snackbar_utils.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/l10n/app_localizations_en.dart';
import 'package:nyan_read/modules/reader/brightness/brightness_orchestrator.dart';
import 'package:nyan_read/modules/reader/brightness/brightness_repository.dart';
import 'package:nyan_read/modules/reader/controllers/brightness_controller.dart';
import 'package:nyan_read/modules/reader/controllers/reader_settings_manager.dart';
import 'package:nyan_read/modules/reader/reader_engine/epub/epub_reader.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';
import 'package:nyan_read/modules/reader/widgets/highlight_note_dialog.dart';
import 'package:nyan_read/modules/reader/widgets/highlightable_text.dart';
import 'package:nyan_read/modules/reader/widgets/reader_brightness_popover.dart';
import 'package:nyan_read/modules/reader/widgets/reader_footer_text.dart';
import 'package:nyan_read/modules/reader/widgets/rest_reminder_overlay.dart';
import 'package:nyan_read/modules/reader/widgets/text_selection_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/reader_baseline/baseline_support.dart';
import 'reader_controller_brightness_test.dart'
    show FakeSystemBrightnessAdapter;

double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

Widget app(Widget home, {ThemeData? theme, double scale = 1}) => MaterialApp(
      theme: theme ?? readerThemeData(NyanColors.paperLight),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    );

void main() {
  final loc = AppLocalizationsEn();

  for (final (name, canvas) in [
    ('light', NyanColors.paperLight),
    ('dark', NyanColors.paperDark),
    ('sepia', NyanColors.readerBgSepia),
    ('charcoal', NyanColors.readerBgCharcoal),
    ('old cream', NyanColors.readerBgCream),
  ]) {
    test('$name paper: text and edges can be told apart (§4.2.1)', () {
      final nyan = readerNyanTheme(canvas);
      expect(nyan.surface, canvas);
      for (final ground in [
        nyan.surface,
        nyan.background,
        nyan.surfaceMuted,
      ]) {
        expect(contrast(nyan.textPrimary, ground), greaterThanOrEqualTo(4.5));
        expect(contrast(nyan.textSecondary, ground), greaterThanOrEqualTo(4.5));
        expect(contrast(nyan.borderColor, ground), greaterThanOrEqualTo(3));
        expect(contrast(nyan.primary, ground), greaterThanOrEqualTo(3));
      }
      expect(contrast(nyan.errorPrimaryTextColor, canvas),
          greaterThanOrEqualTo(4.5));
      expect(contrast(nyan.onPrimary, nyan.primary), greaterThanOrEqualTo(4.5));

      // Marked and selected text stays readable.
      final dark = canvas.computeLuminance() < .5;
      for (final mark in [
        for (final pen in HighlightColors.all) highlightFill(pen, onDark: dark),
        nyan.themeData.textSelectionTheme.selectionColor!,
      ]) {
        expect(contrast(nyan.textPrimary, Color.alphaBlend(mark, canvas)),
            greaterThanOrEqualTo(4.5));
      }
      if (canvas == NyanColors.readerBgSepia) {
        // Yellow on sepia is no darker than the page; its line is.
        for (final pen in HighlightColors.all) {
          expect(contrast(highlightLine(pen), canvas), greaterThanOrEqualTo(3));
        }
      }
    });

    test('$name paper: what floats is lighter and just as readable (§4.3)', () {
      final page = readerNyanTheme(canvas);
      final float = floatingNyanTheme(page);
      expect(float.surface.computeLuminance(),
          greaterThan(canvas.computeLuminance()));
      for (final ground in [float.surface, float.surfaceMuted]) {
        expect(contrast(float.textPrimary, ground), greaterThanOrEqualTo(4.5));
        expect(
            contrast(float.textSecondary, ground), greaterThanOrEqualTo(4.5));
        expect(contrast(float.borderColor, ground), greaterThanOrEqualTo(3));
        expect(contrast(float.primary, ground), greaterThanOrEqualTo(3));
      }
      expect(contrast(float.errorPrimaryTextColor, float.surface),
          greaterThanOrEqualTo(4.5));
      // The words of what is chosen, on every tint it may have.
      for (final (ground, tint) in [
        (float.surface, .12),
        (float.surface, .20),
        (float.surfaceMuted, .16),
      ]) {
        expect(
            contrast(float.primaryDeep,
                Color.lerp(ground, float.primary, tint)!),
            greaterThanOrEqualTo(4.5));
      }
      // A prompt over a dialog lies on the same paper.
      expect(floatingNyanTheme(float), same(float));
    });
  }

  test('the standard papers move on, any other stored colour is painted as is',
      () {
    Color painted(Color c) => ReaderSettingsManager.paintedCanvas(c);
    expect(painted(NyanColors.readerPaperDefault), NyanColors.paperLight);
    expect(painted(NyanColors.readerBgSumi), NyanColors.paperDark);
    for (final c in [
      NyanColors.readerBgCream,
      NyanColors.readerBgSepia,
      NyanColors.readerBgCharcoal,
      const Color(0xFF123456),
    ]) {
      expect(painted(c), c);
    }
  });

  // The text inherits letter spacing and the like from the theme (§3.5).
  for (final format in ['txt', 'epub']) {
    testWidgets('the look does not move a single line of $format',
        (tester) async {
      final engine = await mountFixture(tester, format, PageTurnMode.tap);
      Future<List<Object?>> layoutUnder(ThemeData theme) async {
        await tester.pumpWidget(app(
          Scaffold(body: Builder(builder: engine.buildReader)),
          theme: theme,
        ));
        await tester.pumpAndSettle();
        await perform(
            tester,
            () => engine
                .goToPosition(const ReadingPosition(paragraphIndex: 20)));
        return [
          for (final e in find.byType(EditableText).evaluate())
            () {
              final style = (e.widget as EditableText).style;
              final box = e.renderObject! as RenderBox;
              return (
                box.localToGlobal(Offset.zero),
                box.size,
                style.letterSpacing,
                style.wordSpacing,
                style.fontWeight,
              );
            }(),
        ];
      }

      final before =
          await layoutUnder(themePresets[ThemePreset.creamLight]!.themeData);
      expect(before, isNotEmpty);
      expect(await layoutUnder(readerThemeData(NyanColors.paperLight)), before);
      expect(await layoutUnder(readerThemeData(NyanColors.paperDark)), before);
    });
  }

  testWidgets('footer text stays inside its fixed room at any font size',
      (tester) async {
    for (final scale in [1.0, 1.3, 3.0]) {
      await tester.pumpWidget(app(
        const Center(
            child: ReaderFooterText('12%', canvas: NyanColors.paperLight)),
        scale: scale,
      ));
      final height = tester.getSize(find.text('12%')).height;
      expect(height, lessThanOrEqualTo(20), reason: 'TXT bar at $scale');
      // It sits up to 16 above the edge of the EPUB text area.
      expect(16 + height, lessThanOrEqualTo(kEpubFooterReserve));
    }
  });

  testWidgets('a chosen pill is a tint without a line on the new look',
      (tester) async {
    Future<BoxDecoration> pill(ThemeData theme) async {
      await tester.pumpWidget(app(
        const Center(child: NyanPillButton(label: 'x', selected: true)),
        theme: theme,
      ));
      await tester.pumpAndSettle();
      return tester
          .widget<AnimatedContainer>(find.byType(AnimatedContainer))
          .decoration! as BoxDecoration;
    }

    expect((await pill(themePresets[ThemePreset.creamLight]!.themeData)).color,
        Colors.transparent);
    final paper = await pill(readerThemeData(NyanColors.paperLight));
    expect(
        paper.color,
        Color.lerp(
            NyanColors.paperLight, NyanColors.paperLightPrimary, 0.20));
    expect(paper.border!.top.color, Colors.transparent);
  });

  testWidgets('a chosen tab is a tint without a line',
      (tester) async {
    await tester.pumpWidget(app(SegmentedTabControl(
      tabs: const [SegmentedTab(label: 'a'), SegmentedTab(label: 'b')],
      selectedIndex: 0,
      onTabChanged: (_) {},
    )));
    final chip = tester
        .widget<Container>(find.descendant(
            of: find.byType(AnimatedPositioned),
            matching: find.byType(Container)))
        .decoration! as BoxDecoration;
    expect(chip.color, NyanColors.paperLightPrimary.withValues(alpha: 0.16));
    expect(chip.border, isNull);
    expect(tester.widget<Text>(find.text('a')).style!.fontWeight,
        FontWeight.w600);
  });

  testWidgets('brightness set from the top bar is still there next time',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ReaderPreferencesService();
    await prefs.initialize();
    final adapter = FakeSystemBrightnessAdapter();
    final controller = BrightnessController(BrightnessOrchestrator(
        repository: BrightnessRepository(prefs), systemAdapter: adapter));
    await controller.initialize();
    await tester.pumpWidget(app(Scaffold(
      body: Stack(children: [
        ReaderBrightnessPopover(
            visible: true, controller: controller, onDismiss: () {}),
      ]),
    )));
    final bar = tester.getRect(find.byType(Slider));
    await tester.tapAt(Offset(bar.left + bar.width * .8, bar.center.dy));
    await tester.pumpAndSettle();
    // Settings are written with a delay.
    await tester.pump(const Duration(seconds: 1));

    final reopened = ReaderPreferencesService();
    await reopened.initialize();
    expect(reopened.brightness, closeTo(.8, .05));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the button of a toast takes the toast with it', (tester) async {
    var back = 0;
    late BuildContext page;
    await tester.pumpWidget(app(Scaffold(body: Builder(builder: (context) {
      page = context;
      return const SizedBox.expand();
    }))));
    void show(String text, {VoidCallback? onTap}) => SnackBarUtils.show(
        page, text,
        actionLabel: 'back', onActionTap: onTap ?? () {}, bottomClearance: 120);

    show('first', onTap: () {
      back++;
      // What the button does may have something to say, too.
      show('second');
    });
    await tester.pumpAndSettle();
    expect(SnackBarUtils.clearance.value, 120);
    await tester.tap(find.text('back'));
    await tester.pumpAndSettle();
    expect(back, 1);
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);
    await tester.tap(find.text('back'));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect(SnackBarUtils.clearance.value, 0);
  });

  testWidgets('a mark has a line on sepia only', (tester) async {
    for (final (canvas, lined) in [
      (NyanColors.paperLight, false),
      (NyanColors.paperDark, false),
      (NyanColors.readerBgSepia, true),
    ]) {
      await tester.pumpWidget(app(Scaffold(
        body: HighlightableText(
          key: UniqueKey(),
          text: 'harbour light',
          paragraphIndex: 0,
          highlights: [
            Highlight(
              id: 'h',
              bookId: 'b',
              paragraphIndex: 0,
              startOffset: 0,
              endOffset: 7,
              selectedText: 'harbour',
              colorCode: HighlightColors.all.first,
              createdAt: DateTime(2026),
            ),
          ],
          style: const TextStyle(fontSize: 18),
          backgroundColor: canvas,
          onTextSelected: (_, __, ___, ____, _____) {},
        ),
      )));
      await tester.pumpAndSettle();
      final text = tester.widget<EditableText>(find.byType(EditableText));
      var marked = 0;
      text.controller
          .buildTextSpan(
              context: tester.element(find.byType(EditableText)),
              style: text.style,
              withComposing: false)
          .visitChildren((span) {
        if (span.style?.backgroundColor != null) {
          marked++;
          expect(span.style!.decoration,
              lined ? TextDecoration.underline : isNot(TextDecoration.underline));
        }
        return true;
      });
      expect(marked, 1);
    }
  });

  testWidgets('choosing a pen lets go of the selection', (tester) async {
    // Losing the focus in the background keeps a selection.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    String? marked;
    await tester.pumpWidget(app(Scaffold(
      body: Center(
        child: HighlightableText(
          text: 'harbour light',
          paragraphIndex: 0,
          highlights: const [],
          style: const TextStyle(fontSize: 18),
          backgroundColor: NyanColors.paperLight,
          onTextSelected: (_, __, ___, text, ____) => marked = text,
        ),
      ),
    )));
    await tester.longPressAt(
        tester.getTopLeft(find.byType(EditableText)) + const Offset(20, 9));
    await tester.pumpAndSettle();
    EditableText text() => tester.widget(find.byType(EditableText));
    expect(text().controller.selection.isCollapsed, isFalse);
    // All in one row, so that it covers little of the page.
    expect(tester.getSize(find.byType(TextSelectionMenu)).height,
        lessThanOrEqualTo(60));
    await tester.tap(find.byType(HighlightSwatch).first);
    await tester.pumpAndSettle();
    expect(marked, 'harbour');
    expect(text().controller.selection.isCollapsed, isTrue);
    expect(text().showSelectionHandles, isFalse);
  });

  testWidgets('selection menu: big enough to touch, and always on the screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (above, below) in [
      (const Offset(10, 300), const Offset(10, 320)),
      (const Offset(310, 5), const Offset(310, 25)),
      // Everything on the page is selected.
      (const Offset(160, 0), const Offset(160, 600)),
    ]) {
      await tester.pumpWidget(app(
        PositionedSelectionMenu(
          anchors: TextSelectionToolbarAnchors(
              primaryAnchor: above, secondaryAnchor: below),
          child: TextSelectionMenu(
            selectedText: 't',
            position: above,
            onHighlight: (_) {},
            onCopy: () {},
            onSearch: () {},
            onDismiss: () {},
          ),
        ),
        scale: 1.3,
      ));
      expect(tester.takeException(), isNull);
      final menu = tester.getRect(find.byType(TextSelectionMenu));
      expect((Offset.zero & const Size(320, 600)).contains(menu.topLeft),
          isTrue);
      expect(menu.right, lessThanOrEqualTo(320));
      expect(menu.bottom, lessThanOrEqualTo(600));
      for (final e in find.byType(HighlightSwatch).evaluate()) {
        expect(e.size, const Size(44, 44));
      }
    }
  });

  group('note dialog', () {
    final highlight = Highlight(
      id: 'h',
      bookId: 'b',
      paragraphIndex: 0,
      startOffset: 0,
      endOffset: 2,
      selectedText: 'hi',
      colorCode: HighlightColors.green,
      note: 'old',
      createdAt: DateTime(2026),
    );

    var deleted = 0;
    setUp(() => deleted = 0);

    Future<void> open(WidgetTester tester, {ThemeData? theme}) async {
      await tester.pumpWidget(app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showHighlightNoteDialog(context,
                highlight: highlight, onSave: (_, __) {},
                onDelete: () => deleted++),
            child: const Text('open'),
          ),
        ),
        theme: theme,
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(HighlightNoteDialog), findsOneWidget);
    }

    testWidgets('leaves at once when nothing changed', (tester) async {
      await open(tester);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(HighlightNoteDialog), findsNothing);
    });

    testWidgets('asks before throwing away a change (§4.1.5)', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'new');
      await tester.pump();
      for (final leave in [
        () => tester.tapAt(const Offset(4, 4)),
        () => tester.tap(find.text(loc.cancel)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await leave();
        await tester.pumpAndSettle();
        expect(find.text(loc.discardChangesTitle), findsOneWidget);
        await tester.tap(find.text(loc.keepEditing));
        await tester.pumpAndSettle();
        expect(find.text('new'), findsOneWidget);
      }
      await tester.tap(find.text(loc.cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.discardChanges));
      await tester.pumpAndSettle();
      expect(find.byType(HighlightNoteDialog), findsNothing);
    });

    testWidgets('asks before deleting, and keeping is the button that stands out',
        (tester) async {
      await open(tester);
      NyanPrimaryButtonVariant variant(String label) => tester
          .widget<NyanPrimaryButton>(
              find.widgetWithText(NyanPrimaryButton, label).last)
          .variant;

      await tester.tap(find.byTooltip(loc.deleteHighlight));
      await tester.pumpAndSettle();
      expect(find.text(loc.deleteHighlightTitle), findsOneWidget);
      expect(variant(loc.cancel), NyanPrimaryButtonVariant.primary);
      expect(variant(loc.delete), NyanPrimaryButtonVariant.ghost);
      await tester.tap(find.text(loc.cancel).last);
      await tester.pumpAndSettle();
      expect(deleted, 0);
      expect(find.byType(HighlightNoteDialog), findsOneWidget);

      await tester.tap(find.byTooltip(loc.deleteHighlight));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.delete));
      await tester.pumpAndSettle();
      expect(deleted, 1);
      expect(find.byType(HighlightNoteDialog), findsNothing);
    });

    testWidgets('has the new look over a page with the old one',
        (tester) async {
      await open(tester, theme: themePresets[ThemePreset.sumiDark]!.themeData);
      final nyan = Theme.of(tester.element(find.byType(HighlightNoteDialog)))
          .extension<NyanTheme>()!;
      expect(nyan.paper, isTrue);
      expect(nyan.surface, NyanColors.paperDarkRaised);
    });
  });

  testWidgets('the rest reminder speaks the language of the app',
      (tester) async {
    var skipped = false;
    await tester.pumpWidget(app(
      RestReminderOverlay(
          remaining: 20, total: 20, onSkip: () => skipped = true),
      scale: 1.3,
    ));
    expect(find.text(loc.restReminderTitle), findsOneWidget);
    await tester.tap(find.text(loc.continueReading));
    expect(skipped, isTrue);
  });
}
