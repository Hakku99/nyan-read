import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/feature_manager.dart';
import 'package:nyan_read/core/services/privacy_screen_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/bookshelf/book_details_page.dart';

class _Db extends DatabaseService {
  @override
  Future<List<Map<String, dynamic>>> getHighlights(String bookId) async =>
      const [];
}

void main() {
  for (final scale in [1.0, 1.3]) {
    testWidgets('labels on the left, values on the right at $scale x text',
        (tester) async {
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          databaseServiceRpProvider.overrideWithValue(_Db()),
          featureManagerRpProvider.overrideWithValue(FeatureManager()),
          privacyScreenRpProvider
              .overrideWithValue(PrivacyScreenService(nativeEnabled: false)),
        ],
        child: MaterialApp(
          theme: themePresets[ThemePreset.creamLight]!.themeData,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BookDetailsPage(
            book: Book(
                id: 'a',
                title: 'T',
                author: 'A',
                filePath: '/a.txt',
                format: 'txt',
                currentProgress: 0.42),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final label in ['Reading Progress', 'Format', 'Tags']) {
        expect(tester.getRect(find.text(label)).left, 32, reason: label);
      }
      for (final value in ['42%', 'TXT', 'Public Shelf']) {
        expect(tester.getRect(find.text(value)).right, 360 - 32, reason: value);
      }
      // A way in has its arrow after the value.
      expect(tester.getRect(find.text('No tags')).right, 360 - 32 - 16 - 12);
    });
  }
}
