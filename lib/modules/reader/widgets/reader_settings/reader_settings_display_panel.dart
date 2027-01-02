import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:nyan_read/l10n/app_localizations.dart';

import '../../../../core/services/reader_preferences_service.dart';
import '../../../../core/theme/nyan_spacing.dart';
import '../../../../core/ui/components/nyan_pill_button.dart';
import '../../controllers/brightness_controller.dart';
import 'reader_settings_common.dart';

/// Brightness, warmth, and page-turn mode (Display tab).
class ReaderSettingsDisplayPanel extends StatelessWidget {
  const ReaderSettingsDisplayPanel({
    super.key,
    required this.brightnessController,
    required this.loc,
    required this.onWarmthChanged,
    required this.pageTurnMode,
    required this.onSetPageTurnMode,
  });

  final BrightnessController brightnessController;
  final AppLocalizations loc;
  final ValueChanged<double> onWarmthChanged;
  final PageTurnMode pageTurnMode;
  final ValueChanged<PageTurnMode> onSetPageTurnMode;

  @override
  Widget build(BuildContext context) {
    const gap = NyanSpacing.space8;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Brightness ────────────────────────────────────────────────────
        ListenableBuilder(
          listenable: brightnessController,
          builder: (context, _) {
            final follow = brightnessController.followSystem;
            return ReaderSettingsKnob(
              label: loc.readerBrightness,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ValueListenableBuilder<double>(
                    valueListenable: brightnessController.uiBrightnessValue,
                    builder: (context, brightness, _) => ReaderSettingsSlider(
                      value: brightness.clamp(0.0, 1.0),
                      onChanged: brightnessController.setFromSlider,
                      onChangeEnd: brightnessController.commitFromSlider,
                      // Free while following the system, as in the top bar's
                      // card: a drag takes over from it.
                      showPercent: true,
                    ),
                  ),
                  ReaderSettingsSwitchRow(
                    label: loc.readerFollowSystemBrightness,
                    value: follow,
                    onChanged: (_) => brightnessController.toggleFollowSystem(),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: gap),
        // ── Warmth ────────────────────────────────────────────────────────
        ReaderSettingsKnob(
          label: loc.readerWarmth,
          hint: loc.readerWarmthHint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueListenableBuilder<double>(
                valueListenable: brightnessController.warmthListenable,
                builder: (context, warmth, _) {
                  return ReaderSettingsSlider(
                    value: warmth.clamp(0.0, 1.0),
                    onChanged: onWarmthChanged,
                    showPercent: true,
                  );
                },
              ),
              const SizedBox(height: NyanSpacing.space4),
              _WarmthPresetRow(
                lowLabel: loc.readerWarmthLow,
                mediumLabel: loc.readerWarmthMedium,
                highLabel: loc.readerWarmthHigh,
                warmthListenable: brightnessController.warmthListenable,
                onSelect: onWarmthChanged,
              ),
            ],
          ),
        ),
        const SizedBox(height: gap),
        // ── Page Turn Mode ────────────────────────────────────────────────
        ReaderSettingsKnob(
          label: loc.pageTurnMode,
          child: _PageTurnModeRow(
            pageTurnMode: pageTurnMode,
            tapLabel: loc.pageTurnTap,
            swipeLabel: loc.pageTurnSwipe,
            disabledLabel: loc.pageTurnDisabled,
            onSelect: onSetPageTurnMode,
          ),
        ),
      ],
    );
  }
}

class _WarmthPresetRow extends StatelessWidget {
  const _WarmthPresetRow({
    required this.lowLabel,
    required this.mediumLabel,
    required this.highLabel,
    required this.warmthListenable,
    required this.onSelect,
  });

  final String lowLabel;
  final String mediumLabel;
  final String highLabel;
  final ValueListenable<double> warmthListenable;
  final ValueChanged<double> onSelect;

  static const _presets = [0.0, 0.5, 1.0];

  @override
  Widget build(BuildContext context) {
    final labels = [lowLabel, mediumLabel, highLabel];

    return ValueListenableBuilder<double>(
      valueListenable: warmthListenable,
      builder: (context, warmth, _) {
        final w = warmth.clamp(0.0, 1.0);
        return Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: NyanSpacing.space8),
              Expanded(
                child: NyanPillButton(
                  label: labels[i],
                  selected: (w - _presets[i]).abs() < 0.06,
                  onPressed: () => onSelect(_presets[i]),
                  horizontalPadding: NyanSpacing.space4,
                  shrinkLabel: true,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PageTurnModeRow extends StatelessWidget {
  const _PageTurnModeRow({
    required this.pageTurnMode,
    required this.tapLabel,
    required this.swipeLabel,
    required this.disabledLabel,
    required this.onSelect,
  });

  final PageTurnMode pageTurnMode;
  final String tapLabel;
  final String swipeLabel;
  final String disabledLabel;
  final ValueChanged<PageTurnMode> onSelect;

  @override
  Widget build(BuildContext context) {
    // Explicit, not `PageTurnMode.values`: the enum's index order
    // (swipe, tap, disabled) is persisted and must not change, while the
    // chips follow the design pack's order (`DisplayPanel.jsx`). Pairing
    // them by index labelled each mode with the other's name (audit N16).
    const modes = [PageTurnMode.tap, PageTurnMode.swipe, PageTurnMode.disabled];
    final labels = [tapLabel, swipeLabel, disabledLabel];

    return Row(
      children: [
        for (var i = 0; i < modes.length; i++) ...[
          if (i > 0) const SizedBox(width: NyanSpacing.space8),
          Expanded(
            child: NyanPillButton(
              label: labels[i],
              selected: pageTurnMode == modes[i],
              onPressed: () => onSelect(modes[i]),
              horizontalPadding: NyanSpacing.space4,
              shrinkLabel: true,
            ),
          ),
        ],
      ],
    );
  }
}
