import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_spacing.dart';
import '../nyan_theme_context.dart';

/// An icon button of the shelf toolbar. [isActive] gives it an accent edge:
/// what it stands for is not at its default (AGENTS.md §4.3).
class NyanSquareActionButton extends StatelessWidget {
  const NyanSquareActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Semantics(
      selected: isActive ? true : null,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(NyanSpacing.minTapTarget),
          minimumSize: const Size.square(NyanSpacing.minTapTarget),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: isActive ? nyan.primaryDeep : nyan.textPrimary,
          backgroundColor: isActive ? nyan.surface : null,
          side: isActive ? BorderSide(color: nyan.primaryDeep, width: 1.5) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NyanRadius.control),
          ),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
  }
}
