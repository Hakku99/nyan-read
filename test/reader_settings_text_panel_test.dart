import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_switch.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/reader/widgets/reader_settings/reader_settings_text_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dragging the size keeps a pace the page can follow',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ReaderPreferencesService();
    await prefs.initialize();
    final sizes = <double>[];
    var size = 12.0;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: themePresets[ThemePreset.creamLight]!.themeData,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: ReaderSettingsTextPanel(
              fontSize: size,
              lineHeight: 1.75,
              onSetFontSize: (v) => setState(() => sizes.add(size = v)),
              onSetLineHeight: (_) {},
              preferences: prefs,
              loc: AppLocalizations.of(context)!,
            ),
          ),
        ),
      ),
    ));
    final bar = tester.getRect(find.byType(Slider));
    final finger = await tester.startGesture(bar.centerLeft);
    // 20 steps in 400 ms: a new size every 20 ms.
    for (var i = 1; i <= 20; i++) {
      await finger.moveTo(bar.centerLeft + Offset(bar.width * i / 20, 0));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.text('32pt'), findsOneWidget);
    expect(sizes.length, inInclusiveRange(2, 4));
    await finger.moveTo(bar.centerLeft + Offset(bar.width / 2, 0));
    await finger.up();
    await tester.pump();
    expect(sizes.last, 22);
    final settled = sizes.length;
    await tester.pump(const Duration(seconds: 1));
    expect(sizes, hasLength(settled));
  });

  testWidgets('indent and justify are independent switches', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'reader_first_line_indent': false, 'reader_justify': false});
    final prefs = ReaderPreferencesService();
    await prefs.initialize();
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: themePresets[ThemePreset.creamLight]!.themeData,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ListenableBuilder(
            listenable: prefs,
            builder: (context, _) => ReaderSettingsTextPanel(
              fontSize: 18,
              lineHeight: 1.75,
              onSetFontSize: (_) {},
              onSetLineHeight: (_) {},
              preferences: prefs,
              loc: AppLocalizations.of(context)!,
            ),
          ),
        ),
      ),
    ));
    final loc = AppLocalizations.of(tester.element(find.byType(Scaffold)))!;
    List<bool> shown() => tester
        .widgetList<NyanSwitch>(find.byType(NyanSwitch))
        .map((s) => s.value)
        .toList();

    await tester.ensureVisible(find.text(loc.readerJustify));
    await tester.pumpAndSettle();
    expect(shown(), [false, false]);
    // The label toggles too, not only the switch.
    await tester.tap(find.text(loc.readerFirstLineIndent));
    await tester.pumpAndSettle();
    expect(shown(), [true, false]);
    await tester.tap(find.byType(NyanSwitch).last);
    await tester.pumpAndSettle();
    expect(shown(), [true, true]);
    await tester.tap(find.byType(NyanSwitch).first);
    await tester.pumpAndSettle();
    expect(shown(), [false, true]);
    expect((prefs.firstLineIndent, prefs.justify), (false, true));

    await tester.pump(const Duration(seconds: 1));
  });
}
