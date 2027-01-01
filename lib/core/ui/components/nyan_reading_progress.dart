import 'package:flutter/material.dart';

import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';

/// How far a book has been read: a thin line, with the figure when [labelled].
class NyanReadingProgress extends StatelessWidget {
  const NyanReadingProgress({
    super.key,
    required this.value,
    this.labelled = true,
  });

  final double value;
  final bool labelled;

  static const double thickness = 3;

  static String percent(double value) =>
      '${(value.clamp(0.0, 1.0) * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(thickness / 2),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: thickness,
        backgroundColor: nyan.primary.withValues(alpha: 0.16),
        color: nyan.primary,
      ),
    );
    if (!labelled) return bar;
    return Row(
      spacing: NyanSpacing.space8,
      children: [
        Expanded(child: bar),
        Text(
          percent(value),
          style: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.small,
            height: 1.2,
            color: nyan.textSecondary,
          ),
        ),
      ],
    );
  }
}
