/// The version shown, the privacy policy, and what an error report contains.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/router/app_router.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/utils/app_version.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/reader/reader_error.dart';
import 'package:nyan_read/modules/reader/widgets/reader_error_view.dart';
import 'package:nyan_read/modules/settings/privacy_policy_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the app version is the one in pubspec.yaml', () async {
    final version = await appVersion();
    expect(version, matches(RegExp(r'^\d+\.\d+\.\d+$')));
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('\nversion: $version'));
  });

  testWidgets('the launch intent cannot choose the first page', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/admin';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    expect(appRouter.routeInformationProvider.value.uri.path, '/splash');
  });

  test('a report leaves out the technical message', () async {
    final report = await readerErrorReport(ReaderErrorState(
      type: ReaderErrorType.fileNotFound,
      technicalMessage: 'Source [/storage/My Secret Book.epub] is unavailable',
      report: 'Book: epub, file_path',
    ));
    expect(report, isNot(contains('Secret')));
    expect(report, contains('Error: fileNotFound\nBook: epub, file_path'));
    expect(report, contains('Nyan Read ${await appVersion()}'));
  });

  test('every translation of the policy has the same sections', () {
    List<String> outline(String name) => [
          for (final line
              in File('assets/privacy/$name.md').readAsLinesSync())
            if (line.startsWith(RegExp('#|- '))) line.split(' ').first,
        ];
    expect(outline('en'), hasLength(greaterThan(10)));
    expect(outline('zh'), outline('en'));
    expect(outline('zh_Hant'), outline('en'));
  });

  for (final (locale, text) in [
    (const Locale('en'), 'What the developer receives'),
    (const Locale('zh'), '开发者会收到什么'),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      '開發者會收到什麼'
    ),
  ]) {
    testWidgets('the policy shows in $locale', (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          theme: themePresets[ThemePreset.creamLight]!.themeData,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          home: const PrivacyPolicyPage(),
        ));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(find.textContaining('**'), findsNothing);
    });
  }
}
