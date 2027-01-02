import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_primary_button.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// Full-screen eye-rest nudge shown over the reader after the configured
/// reading interval. The page is put away for the while: the point is not to
/// read.
///
/// [remaining] counts down from [total] (seconds). [onSkip] is called when
/// the user taps "Continue reading" before the countdown completes; the reader
/// page also calls it when [remaining] reaches zero.
class RestReminderOverlay extends StatelessWidget {
  const RestReminderOverlay({
    super.key,
    required this.remaining,
    required this.total,
    required this.onSkip,
  });

  final int remaining;
  final int total;
  final VoidCallback onSkip;

  static const double _ringSize = 168;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    TextStyle style(double size, FontWeight weight, Color color) => TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: size,
          fontWeight: weight,
          height: 1.4,
          color: color,
        );

    return Material(
      color: nyan.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(NyanSpacing.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: _ringSize,
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: remaining / total,
                      ringColor: nyan.primary,
                      trackColor: nyan.surfaceMuted,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                          style: style(NyanTypography.title, FontWeight.w600,
                                  nyan.textPrimary)
                              .copyWith(fontFeatures: const [
                            // The digits must not sway as they count.
                            FontFeature.tabularFigures(),
                          ]),
                        ),
                        Text(
                          loc.restReminderRemaining,
                          style: style(NyanTypography.small, FontWeight.w400,
                              nyan.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: NyanSpacing.space24),
                Text(
                  loc.restReminderTitle,
                  textAlign: TextAlign.center,
                  style: style(NyanTypography.heading, FontWeight.w600,
                      nyan.textPrimary),
                ),
                const SizedBox(height: NyanSpacing.space8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: Text(
                    loc.restReminderBody,
                    textAlign: TextAlign.center,
                    style: style(NyanTypography.label, FontWeight.w400,
                        nyan.textSecondary),
                  ),
                ),
                const SizedBox(height: NyanSpacing.space32),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: NyanPrimaryButton(
                    label: loc.continueReading,
                    onPressed: onSkip,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
  });

  /// Fraction of the rest time remaining.
  final double progress;
  final Color ringColor;
  final Color trackColor;

  static const double _strokeWidth = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_strokeWidth / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(rect, paint..color = trackColor);
    if (progress > 0) {
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false,
          paint..color = ringColor);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.ringColor != ringColor ||
      old.trackColor != trackColor;
}
