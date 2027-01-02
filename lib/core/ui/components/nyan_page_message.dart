import 'package:flutter/material.dart';

import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';
import 'nyan_empty_state.dart';

/// Takes the place of a page's content: nothing there yet, or it did not load.
class NyanPageMessage extends StatelessWidget {
  const NyanPageMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    // Scrolls where large text does not fit.
    return Align(
      alignment: const Alignment(0, -0.24),
      child: SingleChildScrollView(
        child: NyanEmptyState(
          contentMaxWidth: 280,
          icon: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                  nyan.primary.withValues(alpha: 0.08), nyan.surface),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: nyan.primary),
          ),
          title: title,
          titleStyle: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.heading,
            fontWeight: FontWeight.w600,
            height: 1.3,
            color: nyan.textPrimary,
          ),
          description: description,
          descriptionStyle: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.row,
            height: 1.5,
            color: nyan.textSecondary,
          ),
          actionSpacing: NyanSpacing.space12,
          action: action,
        ),
      ),
    );
  }
}
