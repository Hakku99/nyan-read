import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_response.dart';

/// §4.2.1: the dark theme is black, white and greys; only an error has a
/// colour. A toast lies on the floating tone (§4.3).
void main() {
  bool isGrey(Color c) => c.r == c.g && c.g == c.b;

  for (final status in NyanResponseStatus.values) {
    testWidgets('${status.name} toast in the dark has no tint',
        (tester) async {
      final nyan = themePresets[ThemePreset.sumiDark]!;
      await tester.pumpWidget(MaterialApp(
        theme: nyan.themeData,
        home: Scaffold(body: NyanResponse(status: status, title: 'x')),
      ));
      final icon = find.byType(Icon);
      final tile = tester.widget<Container>(
          find.ancestor(of: icon, matching: find.byType(Container)).first);
      expect(isGrey((tile.decoration! as BoxDecoration).color!), isTrue);
      expect(isGrey(tester.widget<Icon>(icon).color!),
          status != NyanResponseStatus.error);

      final card = tester.widget<DecoratedBox>(find
          .descendant(
              of: find.byType(NyanResponse), matching: find.byType(DecoratedBox))
          .first);
      expect((card.decoration as BoxDecoration).color, nyan.surfaceRaised);
    });
  }
}
