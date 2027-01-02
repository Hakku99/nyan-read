/// A whole settings row turns its switch, and is read out as one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/bookshelf_preferences_service.dart';
import 'package:nyan_read/core/services/feature_manager.dart';
import 'package:nyan_read/core/services/language_manager.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/services/reading_reminder_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/theme_manager.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ReaderPreferencesService readerPrefs;
  late BookshelfPreferencesService shelfPrefs;

  Future<void> pumpPage(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    readerPrefs = ReaderPreferencesService();
    await readerPrefs.initialize();
    shelfPrefs = BookshelfPreferencesService();
    await shelfPrefs.initialize();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          readerPreferencesRpProvider.overrideWithValue(readerPrefs),
          bookshelfPreferencesRpProvider.overrideWithValue(shelfPrefs),
          readingReminderRpProvider
              .overrideWithValue(ReadingReminderService()),
          languageManagerRpProvider.overrideWithValue(LanguageManager()),
          themeManagerRpProvider.overrideWithValue(ThemeManager()),
          featureManagerRpProvider.overrideWithValue(FeatureManager()),
        ],
        child: MaterialApp(
          theme: themePresets[ThemePreset.creamLight]!.themeData,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tap on the words turns the switch', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);
    final row = find.text('Keep Screen On');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();

    final before = readerPrefs.keepScreenOn;
    expect(tester.getSemantics(row),
        containsSemantics(hasToggledState: true, isToggled: before));
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(readerPrefs.keepScreenOn, !before);
    expect(tester.getSemantics(row),
        containsSemantics(hasToggledState: true, isToggled: !before));
    semantics.dispose();
  });

  testWidgets('deleting files along with a book is set by its row',
      (tester) async {
    await pumpPage(tester);
    final row = find.text('Delete Files on Remove');
    await tester.scrollUntilVisible(row, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    final before = shelfPrefs.deleteFilesOnRemove;
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(shelfPrefs.deleteFilesOnRemove, !before);
  });
}
