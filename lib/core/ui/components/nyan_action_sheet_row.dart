import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';

/// The ways a sheet offers, on one inset area.
class NyanActionSheetRows extends StatelessWidget {
  const NyanActionSheetRows({super.key, required this.children});

  final List<NyanActionSheetRow> children;

  @override
  Widget build(BuildContext context) => Material(
        color: context.nyanTheme.overlayField,
        borderRadius: BorderRadius.circular(NyanRadius.cardNested),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}

class NyanActionSheetRow extends StatelessWidget {
  const NyanActionSheetRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Something is lost by it.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final color = danger ? nyan.errorPrimaryTextColor : nyan.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(NyanSpacing.space12),
        child: Row(
          spacing: NyanSpacing.space12,
          children: [
            Icon(icon, size: 22, color: color),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.row,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                      color: color,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.small,
                      height: 1.4,
                      color: nyan.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
