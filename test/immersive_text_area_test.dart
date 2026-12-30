/// Immersive reading gives the text the room of the navigation bar. Places
/// saved with the old, shorter text area must still open on the same line.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';

import '../tool/reader_baseline/baseline_support.dart';

void main() {
  final taller = baselineViewport + const Offset(0, 34);

  for (final format in ['txt', 'epub']) {
    for (final mode in [PageTurnMode.tap, PageTurnMode.swipe]) {
      testWidgets('$format ${mode.name}: an old place opens on the same line',
          (tester) async {
        final before =
            await mountFixture(tester, format, mode, oversized: true);
        for (var i = 0; i < 3; i++) {
          await perform(tester, before.nextPage);
        }
        final saved = ReadingPosition.fromJson(
            format, before.getCurrentPosition()!.toJson());
        expect(saved.textOffset, greaterThan(0));

        final after =
            await mountFixture(tester, format, mode, oversized: true);
        tester.view.physicalSize = taller * tester.view.devicePixelRatio;
        await tester.pumpAndSettle();
        await perform(tester, () => after.goToPosition(saved));

        final now = after.getCurrentPosition()!;
        expect(now.paragraphIndex, saved.paragraphIndex);
        expect(now.textOffset, saved.textOffset);
        expect(after.positionVisibilityCapability!.isPositionVisible(saved),
            isTrue);
      });
    }
  }

  testWidgets('the TXT footer goes away with the controls up', (tester) async {
    final engine = await mountFixture(tester, 'txt', PageTurnMode.tap);
    Future<void> show(bool footer) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderFooterVisibility(
          visible: footer,
          child: Material(child: Builder(builder: engine.buildReader)),
        ),
      ));
      await tester.pumpAndSettle();
    }

    final pages = find.textContaining(RegExp(r'^\d+ / \d+$'));
    await show(true);
    expect(pages, findsOneWidget);
    await show(false);
    expect(pages, findsNothing);
  });
}
