import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_action_sheet_row.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';

void main() {
  final nyan = themePresets[ThemePreset.creamLight]!;
  late int taps;

  Future<void> pumpRow(WidgetTester tester, {bool danger = false}) {
    taps = 0;
    return tester.pumpWidget(MaterialApp(
      theme: nyan.themeData,
      home: Scaffold(
        body: NyanActionSheetRows(children: [
          NyanActionSheetRow(
            icon: NyanIcons.book,
            title: 'Import',
            subtitle: 'Add a book file',
            danger: danger,
            onTap: () => taps++,
          ),
        ]),
      ),
    ));
  }

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  testWidgets('title 14/500, subtitle 12, bare 22 icon, no arrow',
      (tester) async {
    await pumpRow(tester);
    expect(styleOf(tester, 'Import').fontSize, 14);
    expect(styleOf(tester, 'Import').fontWeight, FontWeight.w500);
    expect(styleOf(tester, 'Import').color, nyan.textPrimary);
    expect(styleOf(tester, 'Add a book file').fontSize, 12);
    expect(styleOf(tester, 'Add a book file').color, nyan.textSecondary);
    expect(tester.widget<Icon>(find.byType(Icon)).size, 22);
    expect(find.byIcon(NyanIcons.chevronRight), findsNothing);
  });

  testWidgets('rows lie on the inset tone', (tester) async {
    await pumpRow(tester);
    final inset = tester.widget<Material>(find
        .descendant(
            of: find.byType(NyanActionSheetRows),
            matching: find.byType(Material))
        .first);
    expect(inset.color, nyan.overlayField);
  });

  testWidgets('what loses something is written in the error colour (§4.1)',
      (tester) async {
    await pumpRow(tester, danger: true);
    expect(styleOf(tester, 'Import').color, nyan.errorPrimaryTextColor);
    expect(tester.widget<Icon>(find.byType(Icon)).color,
        nyan.errorPrimaryTextColor);
  });

  testWidgets('the whole row can be tapped and is tall enough',
      (tester) async {
    await pumpRow(tester);
    expect(tester.getSize(find.byType(InkWell)).height,
        greaterThanOrEqualTo(44));
    await tester.tap(find.byType(InkWell));
    expect(taps, 1);
  });
}
