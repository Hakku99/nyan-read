import 'package:flutter/material.dart';

import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_square_action_button.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';

/// Back button, title and an optional [action], for the pages about one book.
class BookPageHeader extends StatelessWidget {
  const BookPageHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(NyanSpacing.space4,
            NyanSpacing.space8, NyanSpacing.space4, NyanSpacing.space4),
        child: Row(
          spacing: NyanSpacing.space4,
          children: [
            NyanSquareActionButton(
              icon: NyanIcons.back,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    fontSize: NyanTypography.body,
                    fontWeight: FontWeight.w600,
                    color: context.nyanTheme.textPrimary,
                  ),
                ),
              ),
            ),
            if (action != null) action!,
          ],
        ),
      );
}
