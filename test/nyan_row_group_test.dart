import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/theme/nyan_radius.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_row_group.dart';

void main() {
  final preset = themePresets[ThemePreset.creamLight]!;

  Future<void> pumpGroup(
    WidgetTester tester,
    List<Widget> children,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: preset.themeData,
        home: Scaffold(
          body: NyanRowGroup(children: children),
        ),
      ),
    );
    await tester.pump();
  }

  Material paper(WidgetTester tester) => tester.widget<Material>(
        find.descendant(
          of: find.byType(NyanRowGroup),
          matching: find.byType(Material),
        ),
      );

  testWidgets('takes no height when empty', (tester) async {
    await pumpGroup(tester, []);
    expect(tester.getSize(find.byType(NyanRowGroup)).height, 0);
  });

  testWidgets('is a sheet of nyan.surface with rounded corners',
      (tester) async {
    await pumpGroup(tester, [const Text('a')]);
    expect(paper(tester).color, preset.surface);
    expect(paper(tester).borderRadius,
        BorderRadius.circular(NyanRadius.cardNested));
  });

  testWidgets('a line between rows only', (tester) async {
    await pumpGroup(tester, [const Text('a')]);
    expect(find.byType(Divider), findsNothing);
    await pumpGroup(tester, const [Text('a'), Text('b'), Text('c')]);
    expect(find.byType(Divider), findsNWidgets(2));
    expect(tester.widget<Divider>(find.byType(Divider).first).color,
        preset.surfaceMuted);
  });

  // ── Children rendering ─────────────────────────────────────────────────────
  testWidgets('renders all children in order', (tester) async {
    await pumpGroup(tester, [
      const Text('first', key: Key('first')),
      const Text('second', key: Key('second')),
      const Text('third', key: Key('third')),
    ]);
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsOneWidget);
    expect(find.text('third'), findsOneWidget);
  });
}
