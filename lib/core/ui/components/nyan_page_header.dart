import 'package:flutter/material.dart';

import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';
import 'nyan_square_action_button.dart';

/// Back, the page's name and at most one action.
class NyanPageHeader extends StatelessWidget {
  const NyanPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Padding(
      // The icon, not its tap area, lines up with the cards.
      padding: const EdgeInsets.fromLTRB(NyanSpacing.space4, NyanSpacing.space8,
          NyanSpacing.space4, NyanSpacing.space8),
      child: Row(
        spacing: NyanSpacing.space4,
        children: [
          NyanSquareActionButton(
            icon: NyanIcons.back,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.heading,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: nyan.textPrimary,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.small,
                      height: 1.5,
                      color: nyan.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}
