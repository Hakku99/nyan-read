import 'package:flutter/material.dart';

import '../../theme/nyan_colors.dart';
import '../../theme/nyan_radius.dart';
import '../../theme/nyan_shadows.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';
import 'nyan_floating.dart';
import 'nyan_overlay_style.dart';
import 'nyan_primary_button.dart';
import '../nyan_icons.dart';

enum NyanConfirmTone { neutral, warning, danger }

Future<bool?> showNyanConfirmDialog(
  BuildContext context, {
  required String title,
  String? description,
  required String confirmLabel,
  required String cancelLabel,
  Widget? extraContent,
  NyanConfirmTone tone = NyanConfirmTone.neutral,
  IconData? icon,
  bool barrierDismissible = true,
  bool plain = false,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    // The old tint is light and would brighten a dark page.
    barrierColor: plain && context.nyanTheme.brightness == Brightness.dark
        ? NyanColors.readerScrim
        : NyanOverlayStyle.modalBarrierColor(context),
    // The route fades it in.
    builder: (_) => NyanFloating(
      builder: (_) => NyanConfirmDialog(
        title: title,
        description: description,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        extraContent: extraContent,
        tone: tone,
        icon: icon,
        plain: plain,
      ),
    ),
  );
}

class NyanConfirmDialog extends StatelessWidget {
  const NyanConfirmDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.cancelLabel,
    this.description,
    this.extraContent,
    this.tone = NyanConfirmTone.neutral,
    this.icon,
    this.plain = false,
  });

  final String title;
  final String? description;
  final String confirmLabel;
  final String cancelLabel;
  final Widget? extraContent;
  final NyanConfirmTone tone;
  final IconData? icon;

  /// The layout of AGENTS.md §4 on the app's own themes, for the pages that have
  /// moved over: no badge, and what loses something does not stand out.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    if (plain || context.nyanTheme.paper) return _buildPaper(context);
    final theme = Theme.of(context);
    final primaryText = context.nyanTheme.textPrimary.withValues(alpha: 0.94);
    final secondaryText =
        context.nyanTheme.textSecondary.withValues(alpha: 0.82);
    final resolvedIcon = icon ??
        switch (tone) {
          NyanConfirmTone.neutral => NyanIcons.info,
          NyanConfirmTone.warning => NyanIcons.warning,
          NyanConfirmTone.danger => NyanIcons.delete,
        };
    final normalizedTitle = _normalizedTitle(title, tone);
    final cancelSurface = Color.alphaBlend(
      context.nyanTheme.textSecondary.withValues(alpha: 0.02),
      NyanOverlayStyle.creamSurface(context),
    );
    const removeFill = NyanColors.confirmOliveFill;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: NyanOverlayStyle.dialogHorizontalInset,
      ),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(maxWidth: NyanOverlayStyle.dialogMaxWidth),
        child: NyanOverlayPanel(
          radius: NyanOverlayStyle.dialogRadius,
          padding: const EdgeInsets.all(NyanOverlayStyle.dialogPadding),
          borderColor: NyanOverlayStyle.divider(context, alpha: 0.16),
          shadows: NyanOverlayStyle.dialogShadow(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _DialogBadge(
                    icon: resolvedIcon,
                    iconColor: NyanColors.confirmBadgeIcon,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.2),
                    borderColor: NyanColors.confirmBadgeBorder,
                  ),
                  const SizedBox(width: NyanSpacing.space12),
                  Expanded(
                    child: Text(
                      normalizedTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w700,
                        height: 1.18,
                        color: primaryText,
                      ),
                    ),
                  ),
                ],
              ),
              if (description != null) ...[
                const SizedBox(height: 18),
                Text(
                  description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 1.4,
                    color: secondaryText,
                  ),
                ),
              ],
              if (extraContent != null) ...[
                const SizedBox(height: 18),
                extraContent!,
              ],
              const SizedBox(height: NyanOverlayStyle.dialogActionGap),
              Row(
                children: [
                  Expanded(
                    child: _DialogActionButton(
                      label: cancelLabel,
                      onTap: () => Navigator.of(context).pop(false),
                      backgroundColor: cancelSurface,
                      borderColor: NyanColors.overlayOptionBorder,
                      foregroundColor: primaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: NyanSpacing.space12),
                  Expanded(
                    child: _DialogActionButton(
                      label: confirmLabel,
                      onTap: () => Navigator.of(context).pop(true),
                      backgroundColor: removeFill,
                      borderColor: removeFill,
                      foregroundColor: Colors.white.withValues(alpha: 0.96),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The look of AGENTS.md §4.
  Widget _buildPaper(BuildContext context) {
    final nyan = context.nyanTheme;
    // What loses something must not be the button that stands out.
    final danger = tone == NyanConfirmTone.danger;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        // Narrower than the dialog it may lie on, so both can be seen.
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.all(NyanSpacing.space20),
        decoration: BoxDecoration(
          color: nyan.paper ? nyan.surface : nyan.surfaceRaised,
          borderRadius: BorderRadius.circular(
              nyan.paper ? NyanRadius.paperDialog : NyanRadius.dock),
          border: Border.all(color: nyan.floatingEdge),
          boxShadow: NyanShadows.lightCard(nyan),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _normalizedTitle(title, tone),
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.heading,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: nyan.textPrimary,
                ),
              ),
              if (description != null) ...[
                const SizedBox(height: NyanSpacing.space8),
                Text(
                  description!,
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    fontSize: NyanTypography.label,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                    color: nyan.textSecondary,
                  ),
                ),
              ],
              if (extraContent != null) ...[
                const SizedBox(height: NyanSpacing.space16),
                extraContent!,
              ],
              const SizedBox(height: NyanSpacing.space20),
              Row(
                children: [
                  Expanded(
                    child: NyanPrimaryButton(
                      label: cancelLabel,
                      variant: danger
                          ? NyanPrimaryButtonVariant.primary
                          : NyanPrimaryButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: NyanSpacing.space12),
                  Expanded(
                    child: NyanPrimaryButton(
                      label: confirmLabel,
                      variant: danger
                          ? NyanPrimaryButtonVariant.ghost
                          : NyanPrimaryButtonVariant.primary,
                      labelColor: danger ? nyan.errorPrimaryTextColor : null,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _normalizedTitle(String rawTitle, NyanConfirmTone tone) {
    if (tone != NyanConfirmTone.danger) {
      return rawTitle.trim();
    }

    const warningEmoji = '\u26A0\uFE0F';
    const warningGlyph = '\u26A0';
    final normalized = rawTitle.trimLeft();
    if (normalized.startsWith(warningEmoji)) {
      return normalized.substring(warningEmoji.length).trimLeft();
    }
    if (normalized.startsWith(warningGlyph)) {
      return normalized.substring(warningGlyph.length).trimLeft();
    }
    return normalized;
  }
}

class _DialogBadge extends StatelessWidget {
  const _DialogBadge({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
      ),
      child: SizedBox(
        width: NyanOverlayStyle.dialogBadgeSize,
        height: NyanOverlayStyle.dialogBadgeSize,
        child: Icon(
          icon,
          size: 14,
          color: iconColor,
        ),
      ),
    );
  }
}

class _DialogActionButton extends StatelessWidget {
  const _DialogActionButton({
    required this.label,
    required this.onTap,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.fontWeight,
  });

  final String label;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NyanOverlayStyle.buttonRadius),
        child: Ink(
          height: NyanOverlayStyle.buttonHeight,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(NyanOverlayStyle.buttonRadius),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                fontWeight: fontWeight,
                color: foregroundColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
