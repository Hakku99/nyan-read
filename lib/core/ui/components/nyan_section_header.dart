import 'package:flutter/material.dart';

import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';

/// Small heading above a group of rows.
///
/// [withLeadingDot] sets a small dot before the title.
class NyanSectionHeader extends StatelessWidget {
  const NyanSectionHeader({
    super.key,
    required this.title,
    this.padding,
    this.withLeadingDot = false,
  });

  final String title;
  final EdgeInsetsGeometry? padding;
  final bool withLeadingDot;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;

    final titleWidget = Text(
      title.toUpperCase(),
      style: TextStyle(
        fontFamily: NyanTypography.uiFontFamily,
        fontSize: NyanTypography.label,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: nyan.primaryDeep,
      ),
    );

    return Padding(
      // Horizontal padding is provided by the parent (ListView or Column).
      padding: padding ??
          const EdgeInsets.only(
              top: NyanSpacing.space20, bottom: NyanSpacing.space8),
      child: withLeadingDot
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: nyan.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                titleWidget,
              ],
            )
          : titleWidget,
    );
  }
}
