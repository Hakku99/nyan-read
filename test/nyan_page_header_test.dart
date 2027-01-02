import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/theme/nyan_typography.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_page_header.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';

void main() {
  final preset = themePresets[ThemePreset.creamLight]!;

  Future<void> pumpHeader(WidgetTester tester, NyanPageHeader header) =>
      tester.pumpWidget(
        MaterialApp(
          theme: preset.themeData,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                    builder: (_) => Scaffold(body: header)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ).then((_) => tester.tap(find.text('open')))
          .then((_) => tester.pumpAndSettle());

  testWidgets('title is 18 in w600, subtitle 12', (tester) async {
    await pumpHeader(
        tester, const NyanPageHeader(title: 'Notes', subtitle: '42 books'));
    final title = tester.widget<Text>(find.text('Notes')).style!;
    expect(title.fontSize, NyanTypography.heading);
    expect(title.fontWeight, FontWeight.w600);
    expect(title.color, preset.textPrimary);
    final subtitle = tester.widget<Text>(find.text('42 books')).style!;
    expect(subtitle.fontSize, NyanTypography.small);
    expect(subtitle.color, preset.textSecondary);
  });

  testWidgets('shows its action', (tester) async {
    await pumpHeader(
      tester,
      const NyanPageHeader(title: 'Notes', action: Text('action')),
    );
    expect(find.text('action'), findsOneWidget);
  });

  testWidgets('back is named, large enough to touch, and leaves the page',
      (tester) async {
    await pumpHeader(tester, const NyanPageHeader(title: 'Notes'));
    final back = find.byTooltip('Back');
    expect(tester.getSize(back).shortestSide, greaterThanOrEqualTo(44));
    await tester.tap(find.byIcon(NyanIcons.back));
    await tester.pumpAndSettle();
    expect(find.text('Notes'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
