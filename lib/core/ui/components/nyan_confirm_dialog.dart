import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_shadows.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';
import 'nyan_floating.dart';
import 'nyan_overlay_style.dart';
import 'nyan_primary_button.dart';

enum NyanConfirmTone { neutral, warning, danger }

Future<bool?> showNyanConfirmDialog(
  BuildContext context, {
  required String title,
  String? description,
  required String confirmLabel,
  required String cancelLabel,
  Widget? extraContent,
  NyanConfirmTone tone = NyanConfirmTone.neutral,
  bool barrierDismissible = true,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: NyanOverlayStyle.modalBarrierColor(context),
    // The route fades it in.
    builder: (_) => NyanFloating(
      builder: (_) => NyanConfirmDialog(
        title: title,
        description: description,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        extraContent: extraContent,
        tone: tone,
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
  });

  final String title;
  final String? description;
  final String confirmLabel;
  final String cancelLabel;
  final Widget? extraContent;
  final NyanConfirmTone tone;

  @override
  Widget build(BuildContext context) {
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
