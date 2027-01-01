import 'package:flutter/material.dart';

import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_shadows.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_floating.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// What can be done with the books picked in multi-select. Floats over the
/// shelf.
class SelectActionBar extends StatelessWidget {
  const SelectActionBar({
    super.key,
    required this.isPrivateShelf,
    required this.allFinished,
    required this.onTags,
    required this.onToggleFinished,
    required this.onMove,
    required this.onDelete,
    this.onDetails,
  });

  final bool isPrivateShelf;

  /// Every picked book is finished: the action then un-marks them.
  final bool allFinished;
  final VoidCallback onTags;
  final VoidCallback onToggleFinished;

  /// To the other shelf.
  final VoidCallback onMove;
  final VoidCallback onDelete;

  /// Null unless exactly one book is picked.
  final VoidCallback? onDetails;

  @override
  Widget build(BuildContext context) => NyanFloating(builder: _build);

  Widget _build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final actions = [
      if (onDetails != null) (NyanIcons.book, loc.viewDetails, onDetails!),
      (NyanIcons.tag, loc.bookTags, onTags),
      (
        allFinished ? NyanIcons.restart : NyanIcons.checkCircle,
        allFinished ? loc.markUnfinished : loc.markFinished,
        onToggleFinished,
      ),
      (
        isPrivateShelf ? NyanIcons.lockOpen : NyanIcons.lock,
        isPrivateShelf ? loc.moveToPublic : loc.moveToPrivate,
        onMove,
      ),
      (NyanIcons.delete, loc.delete, onDelete),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: nyan.surface,
        borderRadius: BorderRadius.circular(NyanRadius.paperDialog),
        border: Border.all(color: nyan.floatingEdge),
        boxShadow: NyanShadows.lightCard(nyan),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (icon, label, onTap) in actions)
                Expanded(
                  child: MergeSemantics(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: onTap,
                        borderRadius:
                            BorderRadius.circular(NyanRadius.paperControl),
                        child: _action(
                          icon,
                          label,
                          onTap == onDelete
                              ? nyan.errorPrimaryTextColor
                              : nyan.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(IconData icon, String label, Color color) => Padding(
        padding: const EdgeInsets.symmetric(
            vertical: NyanSpacing.space12, horizontal: NyanSpacing.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: NyanSpacing.space4,
          children: [
            Icon(icon, size: 22, color: color),
            // Up to five actions share the bar: one word a line, smaller if
            // need be, never cut.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label.replaceAll(' ', '\n'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.small,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
}
