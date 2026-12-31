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
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/l10n/app_localizations_en.dart';
import 'package:nyan_read/modules/reader/controllers/reader_settings_manager.dart';
import 'package:nyan_read/modules/reader/reader_engine/epub/epub_reader.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';
import 'package:nyan_read/modules/reader/widgets/highlight_note_dialog.dart';
import 'package:nyan_read/modules/reader/widgets/reader_footer_text.dart';
import 'package:nyan_read/modules/reader/widgets/rest_reminder_overlay.dart';
import 'package:nyan_read/modules/reader/widgets/text_selection_menu.dart';

import '../tool/reader_baseline/baseline_support.dart';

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

  testWidgets('a chosen pill is a solid fill only on the new look',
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
    expect((await pill(readerThemeData(NyanColors.paperLight))).color,
        NyanColors.paperLightPrimary);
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

    Future<void> open(WidgetTester tester, {ThemeData? theme}) async {
      await tester.pumpWidget(app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showHighlightNoteDialog(context,
                highlight: highlight, onSave: (_, __) {}, onDelete: () {}),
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

    testWidgets('has the new look over a page with the old one',
        (tester) async {
      await open(tester, theme: themePresets[ThemePreset.sumiDark]!.themeData);
      final nyan = Theme.of(tester.element(find.byType(HighlightNoteDialog)))
          .extension<NyanTheme>()!;
      expect(nyan.paper, isTrue);
      expect(nyan.surface, NyanColors.paperDark);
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
