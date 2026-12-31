import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/nyan_radius.dart';
import '../../../../core/theme/nyan_spacing.dart';
import '../../../../core/theme/nyan_typography.dart';
import '../../../../core/ui/components/nyan_switch.dart';
import '../../../../core/ui/nyan_theme_context.dart';

/// Minimum / maximum for reader typography controls (matches layout auto-scale range).
const double kReaderFontSizeMin = 12.0;
const double kReaderFontSizeMax = 32.0;
const double kReaderLineHeightMin = 1.1;
const double kReaderLineHeightMax = 2.5;

/// One group of options: a name, an optional hint, and the controls.
class ReaderSettingsKnob extends StatelessWidget {
  const ReaderSettingsKnob({
    super.key,
    required this.label,
    required this.child,
    this.hint,
  });

  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Container(
      decoration: BoxDecoration(
        color: nyan.surfaceMuted,
        borderRadius: BorderRadius.circular(NyanRadius.paperControl),
      ),
      padding: const EdgeInsets.all(NyanSpacing.space12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              // Flexible + ellipsis: at large accessibility text scales the
              // label/hint pair can exceed the knob width; hint yields first.
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    fontSize: NyanTypography.body,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: nyan.textPrimary,
                  ),
                ),
              ),
              if (hint != null)
                Flexible(
                  // Names are short, hints are sentences.
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(left: NyanSpacing.space8),
                    child: Text(
                      hint!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: NyanTypography.uiFontFamily,
                        fontSize: NyanTypography.small,
                        fontWeight: FontWeight.w400,
                        height: 1.35,
                        color: nyan.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: NyanSpacing.space8),
          child,
        ],
      ),
    );
  }
}

/// A paper disc in an accent ring.
class _NyanRingThumbShape extends SliderComponentShape {
  const _NyanRingThumbShape({
    required this.surfaceColor,
    required this.ringColor,
  });

  final Color surfaceColor;
  final Color ringColor;

  static const double _kRadius = 10.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(_kRadius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas
      ..drawCircle(center, _kRadius, Paint()..color = ringColor)
      ..drawCircle(center, _kRadius - 2, Paint()..color = surfaceColor);
  }
}

/// The slider of the reader's panels.
class ReaderSettingsSlider extends StatefulWidget {
  const ReaderSettingsSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.enabled = true,
    this.showPercent = false,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final bool enabled;

  /// Shows the percentage below the track during a drag.
  final bool showPercent;

  @override
  State<ReaderSettingsSlider> createState() => _ReaderSettingsSliderState();
}

class _ReaderSettingsSliderState extends State<ReaderSettingsSlider> {
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final effective = widget.enabled ? widget.onChanged : null;
    // A control that is off for now is grey, not see-through.
    final accent = widget.enabled ? nyan.primary : nyan.borderColor;
    final inactive = nyan.textPrimary.withValues(alpha: 0.16);

    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 6,
        // Divisions only snap the value; no tick dots.
        tickMarkShape: SliderTickMarkShape.noTickMark,
        thumbShape: _NyanRingThumbShape(
          surfaceColor: nyan.surface,
          ringColor: accent,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
        trackShape: const _EdgeToEdgeRoundedSliderTrackShape(),
        activeTrackColor: accent,
        disabledActiveTrackColor: accent,
        inactiveTrackColor: inactive,
        disabledInactiveTrackColor: inactive,
      ),
      child: Slider(
        value: widget.value,
        min: widget.min,
        max: widget.max,
        divisions: widget.divisions,
        onChanged: effective,
        onChangeStart: effective != null
            ? (_) => setState(() => _isDragging = true)
            : null,
        onChangeEnd: effective != null
            ? (value) {
                setState(() => _isDragging = false);
                HapticFeedback.lightImpact();
                widget.onChangeEnd?.call(value);
              }
            : null,
      ),
    );
    if (!widget.showPercent) return slider;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        slider,
        Positioned(
          bottom: -NyanSpacing.space4,
          child: AnimatedOpacity(
            opacity: _isDragging && effective != null ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 160),
            child: Text(
              '${(widget.value * 100).round()}%',
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.small,
                fontWeight: FontWeight.w600,
                height: 1.0,
                color: nyan.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Label and switch; the whole row toggles, for a full-height tap target.
class ReaderSettingsSwitchRow extends StatelessWidget {
  const ReaderSettingsSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!value),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    fontSize: NyanTypography.label,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                    color: context.nyanTheme.textPrimary,
                  ),
                ),
              ),
              NyanSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      );
}

/// Uses the whole available width for track rect to align sliders with
/// surrounding text/action baselines instead of keeping Material's inner inset.
class _EdgeToEdgeRoundedSliderTrackShape extends RoundedRectSliderTrackShape {
  const _EdgeToEdgeRoundedSliderTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackHeight = sliderTheme.trackHeight ?? 0;
    final trackLeft = offset.dx;
    final trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    final trackWidth = parentBox.size.width;
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }
}
