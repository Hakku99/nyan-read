import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_shadows.dart';
import '../../theme/nyan_spacing.dart';
import '../nyan_theme_context.dart';

/// Rows on one sheet of paper, parted by lines.
class NyanRowGroup extends StatelessWidget {
  const NyanRowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final radius = BorderRadius.circular(NyanRadius.cardNested);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: NyanShadows.onPage(nyan),
      ),
      // A Material, or the rows' touch feedback stays hidden below the paper.
      child: Material(
        color: nyan.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: NyanSpacing.space16,
                  endIndent: NyanSpacing.space16,
                  color: nyan.surfaceMuted,
                ),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
