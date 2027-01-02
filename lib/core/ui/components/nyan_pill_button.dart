import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_theme_context.dart';

/// Nyan's signature option chip / segmented button.
///
/// Shape: squared `r-chip` (12pt) — NOT a stadium pill.
/// Selection = outline only: the unselected state has a recessed `surfaceMuted`
/// fill with a transparent border; the selected state drops the fill to
/// transparent and adds a `primaryDeep` border + `primaryDeep` text.
/// The chip "lifts off the track" when selected — no fill, just a matcha edge.
///
/// Source: `colors_and_type.css` `--r-chip`; `components/primitives.jsx`
/// `PillButton`.
class NyanPillButton extends StatelessWidget {
  const NyanPillButton({
    super.key,
    required this.label,
    required this.selected,
    this.onPressed,
    this.icon,
    this.horizontalPadding,
    this.shrinkLabel = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;
  final IconData? icon;
  // Optional horizontal padding override — spec allows 6pt for dense rows
  // (e.g. Compact/Standard/Comfortable line-height pills).
  final double? horizontalPadding;

  /// Makes a label that is too long smaller instead of cutting it. Not for
  /// names of any length.
  final bool shrinkLabel;

  static const Duration _kDuration = Duration(milliseconds: 160);
  static const Curve _kCurve = Curves.easeOutCubic; // ≈ ease-paper

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;

    // On the new look tone alone does it, without a line (AGENTS.md §4.3).
    final (Color bg, Color borderColor, Color textColor) = switch ((
      nyan.paper,
      selected
    )) {
      (true, true) => (
          Color.lerp(nyan.surface, nyan.primary, 0.20)!,
          Colors.transparent,
          nyan.primaryDeep
        ),
      (true, false) => (
          nyan.surface,
          Colors.transparent,
          nyan.textSecondary
        ),
      (false, true) => (Colors.transparent, nyan.primaryDeep, nyan.primaryDeep),
      // Out of use, as the filters are during multi-select.
      (false, false) when onPressed == null => (
          Colors.transparent,
          Colors.transparent,
          nyan.textMuted
        ),
      (false, false) => (
          nyan.surfaceMuted,
          Colors.transparent,
          nyan.textSecondary
        ),
    };
    final radius = BorderRadius.circular(
        nyan.paper ? NyanRadius.paperControl : NyanRadius.chip);

    // AnimatedContainer owns the background + border so they cross-fade.
    // Material is transparent and only provides the InkWell ripple clip.
    // Visual chip stays at the spec's 36pt; the outer box extends the hit area
    // to the 44pt minimum (AGENTS.md §4.4).
    // One node for the chip: the hit box and the ink would otherwise each be
    // read out, without saying which chip is chosen.
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: NyanSpacing.minTapTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: _buildChip(
                bg,
                borderColor,
                textColor,
                radius,
                nyan.paper ? 1 : 1.5,
                nyan.paper && selected ? FontWeight.w600 : FontWeight.w500),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(Color bg, Color borderColor, Color textColor,
      BorderRadius radius, double borderWidth, FontWeight weight) {
    return AnimatedContainer(
      duration: _kDuration,
      curve: _kCurve,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              // Spec PillButton: minHeight 36 — dense settings panel; the outer box
              // above supplies the 44pt tap target.
              minHeight: 36.0,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding ?? NyanSpacing.space16,
                // Spec: padding "9px 16px".
                vertical: 9.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: textColor),
                    const SizedBox(width: 6),
                  ],
                  // [Flexible] prevents overflow when 3 pills share a Row on
                  // narrow phones (e.g. compact/standard/comfortable row).
                  Flexible(
                    child: shrinkLabel
                        ? FittedBox(
                            fit: BoxFit.scaleDown, child: _label(textColor, weight))
                        : _label(textColor, weight),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(Color color, FontWeight weight) => Text(
        label,
        maxLines: 1,
        overflow: shrinkLabel ? null : TextOverflow.ellipsis,
        softWrap: false,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: 14,
          fontWeight: weight,
          height: 1.0,
          color: color,
        ),
      );
}
