import 'package:flutter/material.dart';

import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_shadows.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/theme/theme_presets.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';
import '../controllers/brightness_controller.dart';
import 'reader_settings/reader_settings_common.dart';

/// Brightness card under the top bar, opened by the sun button or the left-edge
/// vertical drag. The page behind it stays untouched, or the reader could not
/// see what the slider does.
class ReaderBrightnessPopover extends StatelessWidget {
  const ReaderBrightnessPopover({
    super.key,
    required this.visible,
    required this.controller,
    required this.onDismiss,
  });

  final bool visible;
  final BrightnessController controller;
  final VoidCallback onDismiss;

  /// Distance below the status bar: just under the top bar.
  static const double topOffset = 78;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();

    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDismiss,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                // As wide as the bars, so no line of text shows cut-off ends
                // on either side.
                NyanSpacing.space12,
                topOffset,
                NyanSpacing.space12,
                0,
              ),
              child: GestureDetector(
                // Taps on the card must not dismiss.
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: Container(
                  padding: const EdgeInsets.all(NyanSpacing.space20),
                  decoration: BoxDecoration(
                    color: nyan.surface,
                    borderRadius: BorderRadius.circular(NyanRadius.paperDialog),
                    border: Border.all(color: nyan.divider),
                    boxShadow: NyanShadows.lightCard(nyan),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(nyan, loc),
                      const SizedBox(height: NyanSpacing.space16),
                      _sliderRow(nyan),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(NyanTheme nyan, AppLocalizations loc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: nyan.surfaceMuted,
            borderRadius: BorderRadius.circular(NyanRadius.paperControl),
          ),
          alignment: Alignment.center,
          child: Icon(NyanIcons.sun, size: 20, color: nyan.textPrimary),
        ),
        const SizedBox(width: NyanSpacing.space12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.readerBrightness,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.body,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  color: nyan.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                loc.readerBrightnessHint,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.small,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                  color: nyan.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: NyanSpacing.space8),
        ValueListenableBuilder<double>(
          valueListenable: controller.uiBrightnessValue,
          builder: (context, v, _) => Text(
            '${(v.clamp(0.0, 1.0) * 100).round()}%',
            style: TextStyle(
              fontFamily: NyanTypography.monoFontFamily,
              fontSize: NyanTypography.body,
              fontWeight: FontWeight.w600,
              height: 1.0,
              color: nyan.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sliderRow(NyanTheme nyan) {
    return Row(
      children: [
        Icon(NyanIcons.moon, size: 20, color: nyan.textSecondary),
        const SizedBox(width: NyanSpacing.space12),
        Expanded(
          child: ValueListenableBuilder<double>(
            valueListenable: controller.uiBrightnessValue,
            builder: (context, v, _) => ReaderSettingsSlider(
              value: v.clamp(0.0, 1.0),
              onChanged: controller.setFromSlider,
            ),
          ),
        ),
        const SizedBox(width: NyanSpacing.space12),
        Icon(NyanIcons.sun, size: 20, color: nyan.textSecondary),
      ],
    );
  }
}
