import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/theme/nyan_colors.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_square_action_button.dart';

void main() {
  Future<void> pump(WidgetTester tester,
          {bool isActive = false, VoidCallback? onPressed}) =>
      tester.pumpWidget(MaterialApp(
        theme: themePresets[ThemePreset.creamLight]!.themeData,
        home: Scaffold(
          body: Center(
            child: NyanSquareActionButton(
              icon: Icons.sort,
              tooltip: 'Sort',
              isActive: isActive,
              onPressed: onPressed ?? () {},
            ),
          ),
        ),
      ));

  Color? ground(WidgetTester tester) => tester
      .widget<Material>(find.descendant(
          of: find.byType(IconButton), matching: find.byType(Material)))
      .color;

  BorderSide edge(WidgetTester tester) => (tester
          .widget<Material>(find.descendant(
              of: find.byType(IconButton), matching: find.byType(Material)))
          .shape! as RoundedRectangleBorder)
      .side;

  testWidgets('only the active state has a ground, and never a line', (tester) async {
    await pump(tester);
    expect(ground(tester), Colors.transparent);
    await pump(tester, isActive: true);
    await tester.pumpAndSettle();
    expect(ground(tester),
        NyanColors.creamPrimary.withValues(alpha: 0.12));
    expect(edge(tester), BorderSide.none);
  });

  testWidgets('has a name, a 44 pt target and answers a tap', (tester) async {
    var taps = 0;
    await pump(tester, onPressed: () => taps++);
    expect(find.byTooltip('Sort'), findsOneWidget);
    expect(tester.getSize(find.byType(IconButton)), const Size(44, 44));
    await tester.tap(find.byIcon(Icons.sort));
    expect(taps, 1);
  });
}
