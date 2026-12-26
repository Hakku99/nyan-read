import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_switch.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/reader/widgets/reader_settings/reader_settings_text_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('indent and justify are independent switches', (tester) async {
    SharedPreferences.setMockInitialValues({});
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
              textColor: Colors.black,
              backgroundColor: Colors.white,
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
