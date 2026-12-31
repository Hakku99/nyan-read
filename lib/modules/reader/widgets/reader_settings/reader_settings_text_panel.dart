import 'package:flutter/material.dart';

import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../../../core/services/reader_preferences_service.dart';
import '../../../../core/theme/nyan_radius.dart';
import '../../../../core/theme/nyan_spacing.dart';
import '../../../../core/theme/nyan_typography.dart';
import '../../../../core/ui/components/nyan_pill_button.dart';
import '../../../../core/ui/components/nyan_switch.dart';
import '../../../../core/ui/nyan_theme_context.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../reader_engine/reader_engine.dart';
import 'reader_settings_common.dart';

String txtEncodingLabel(TxtEncoding encoding, AppLocalizations loc) =>
    encoding == TxtEncoding.auto ? loc.txtEncodingAuto : encoding.label;

/// Typography controls (Text tab).
///
/// Layout per spec `reader.jsx` `TextPanel`:
///   Font Size Knob   (slider + − / + step buttons + monospace pt label)
///   Line Height Knob (Compact / Standard / Comfortable pills)
///   Font Family Knob (Sans / Serif / own font pills + live preview)
/// plus Margins, Paragraph Spacing and Paragraph Style in the same pill idiom.
class ReaderSettingsTextPanel extends StatelessWidget {
  const ReaderSettingsTextPanel({
    super.key,
    required this.fontSize,
    required this.lineHeight,
    required this.textColor,
    required this.backgroundColor,
    required this.onSetFontSize,
    required this.onSetLineHeight,
    required this.preferences,
    required this.loc,
    this.bookId = '',
    this.onPickTxtEncoding,
    this.denseLayout = false,
  });

  final double fontSize;
  final double lineHeight;
  final Color textColor;
  final Color backgroundColor;
  final ValueChanged<double> onSetFontSize;
  final ValueChanged<double> onSetLineHeight;

  /// Font and paragraph options. Not listened to here: the reader menu
  /// rebuilds this panel when a layout option changes.
  final ReaderPreferencesService preferences;
  final AppLocalizations loc;
  final String bookId;

  /// Set for TXT books only.
  final VoidCallback? onPickTxtEncoding;
  final bool denseLayout;

  // Spec line-height presets (reader.jsx TextPanel): 1.45 / 1.75 / 2.05.
  static const _lhPresets = [1.45, 1.75, 2.05];
  // Around each format's standard margin (24 TXT, 16 EPUB).
  static const _marginPresets = [-8.0, 0.0, 12.0];
  static const _spacingPresets = [
    0.2,
    ReaderConfig.defaultParagraphSpacing,
    1.2,
  ];

  Future<void> _importFont(BuildContext context) async {
    try {
      await preferences.importCustomFont();
    } catch (e) {
      debugPrint('Reader font import failed (${e.runtimeType})');
      if (context.mounted) {
        SnackBarUtils.show(context, loc.readerFontImportFailed,
            tone: NyanSnackTone.error);
      }
    }
  }

  Widget _pills(List<({String label, bool selected, VoidCallback onPressed})>
          options) =>
      Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: NyanSpacing.space8),
            Expanded(
              child: NyanPillButton(
                label: options[i].label,
                selected: options[i].selected,
                onPressed: options[i].onPressed,
                horizontalPadding: 6.0,
              ),
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final useSerif = preferences.useSerif;
    final customFamily = preferences.customFontFamily;
    final customName = preferences.customFontName;
    final gap = denseLayout ? NyanSpacing.space8 : NyanSpacing.space12;
    final fs = fontSize.clamp(kReaderFontSizeMin, kReaderFontSizeMax);
    final lh = lineHeight.clamp(kReaderLineHeightMin, kReaderLineHeightMax);

    final lhLabels = [
      loc.readerTypographyCompact,
      loc.readerTypographyStandard,
      loc.readerTypographyComfortable,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Font Size ─────────────────────────────────────────────────────
        ReaderSettingsKnob(
          label: loc.fontSize,
          hint: loc.readerFontSizeHint,
          child: Row(
            children: [
              _StepButton(
                icon: NyanIcons.remove,
                label: loc.decreaseFontSize,
                // round(): sizes saved by the old continuous slider (18.37)
                // would otherwise stay fractional under the stepper.
                onTap: () => onSetFontSize(
                  (fs.roundToDouble() - 1)
                      .clamp(kReaderFontSizeMin, kReaderFontSizeMax),
                ),
              ),
              const SizedBox(width: NyanSpacing.space12),
              Expanded(
                child: ReaderSettingsSlider(
                  value: fs,
                  min: kReaderFontSizeMin,
                  max: kReaderFontSizeMax,
                  // Whole-point steps: a continuous slider re-flows the whole
                  // book on every drag frame and persists values like 18.37.
                  divisions: (kReaderFontSizeMax - kReaderFontSizeMin).round(),
                  onChanged: onSetFontSize,
                  activeColor: nyan.primaryDeep,
                  // Default textPrimary@12% track (divider@24% was too faint
                  // on the surfaceMuted Knob background).
                  edgeToEdgeTrack: true,
                ),
              ),
              const SizedBox(width: NyanSpacing.space12),
              _StepButton(
                icon: NyanIcons.add,
                label: loc.increaseFontSize,
                onTap: () => onSetFontSize(
                  (fs.roundToDouble() + 1)
                      .clamp(kReaderFontSizeMin, kReaderFontSizeMax),
                ),
              ),
              const SizedBox(width: NyanSpacing.space8),
              // Monospace pt value label — always visible beside the + button.
              SizedBox(
                width: 34,
                child: Text(
                  '${fs.round()}pt',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: NyanTypography.monoFontFamily,
                    fontSize: NyanTypography.meta,
                    fontWeight: FontWeight.w500,
                    height: 1.0,
                    color: nyan.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: gap),
        // ── Line Height ───────────────────────────────────────────────────
        ReaderSettingsKnob(
          label: loc.lineHeight,
          hint: loc.readerLineHeightHint,
          child: Row(
            children: [
              for (var i = 0; i < _lhPresets.length; i++) ...[
                if (i > 0) const SizedBox(width: NyanSpacing.space8),
                Expanded(
                  child: NyanPillButton(
                    label: lhLabels[i],
                    selected: (lh - _lhPresets[i]).abs() < 0.06,
                    onPressed: () => onSetLineHeight(_lhPresets[i]),
                    // Spec TextPanel: 3 pills share a narrow row, override to
                    // "9px 6px" so "Comfortable" fits without truncation.
                    horizontalPadding: 6.0,
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: gap),
        // ── Font Family ───────────────────────────────────────────────────
        ReaderSettingsKnob(
          label: loc.readerFontFamily,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pills([
                (
                  label: loc.readerFontFamilySans,
                  selected: !useSerif && customFamily == null,
                  onPressed: () => preferences.setUseSerif(false),
                ),
                (
                  label: loc.readerFontFamilySerif,
                  selected: useSerif && customFamily == null,
                  onPressed: () => preferences.setUseSerif(true),
                ),
                (
                  // Tapping the selected font again picks another file.
                  label: customName ?? loc.readerFontImport,
                  selected: customFamily != null,
                  onPressed: () => customName == null || customFamily != null
                      ? _importFont(context)
                      : preferences.selectCustomFont(),
                ),
              ]),
              const SizedBox(height: NyanSpacing.space12),
              _FontPreviewTile(
                fontFamily: customFamily ??
                    (useSerif
                        ? NyanTypography.readingSerifFontFamily
                        : NyanTypography.uiFontFamily),
                textColor: textColor,
                backgroundColor: backgroundColor,
                fontSize: fs,
                lineHeight: lh,
              ),
            ],
          ),
        ),
        SizedBox(height: gap),
        ReaderSettingsKnob(
          label: loc.readerMargins,
          child: _pills([
            for (final (i, label) in [
              loc.readerMarginsNarrow,
              loc.readerTypographyStandard,
              loc.readerMarginsWide,
            ].indexed)
              (
                label: label,
                selected: preferences.marginOffset == _marginPresets[i],
                onPressed: () => preferences.setMarginOffset(_marginPresets[i]),
              ),
          ]),
        ),
        SizedBox(height: gap),
        ReaderSettingsKnob(
          label: loc.readerParagraphSpacing,
          child: _pills([
            for (final (i, label) in lhLabels.indexed)
              (
                label: label,
                selected: preferences.paragraphSpacing == _spacingPresets[i],
                onPressed: () =>
                    preferences.setParagraphSpacing(_spacingPresets[i]),
              ),
          ]),
        ),
        SizedBox(height: gap),
        ReaderSettingsKnob(
          label: loc.readerParagraphStyle,
          // Switches, not pills: these two are independent of each other.
          child: Column(
            children: [
              _SwitchRow(
                label: loc.readerFirstLineIndent,
                value: preferences.firstLineIndent,
                onChanged: preferences.setFirstLineIndent,
              ),
              _SwitchRow(
                label: loc.readerJustify,
                value: preferences.justify,
                onChanged: preferences.setJustify,
              ),
            ],
          ),
        ),
        if (onPickTxtEncoding case final onPick?) ...[
          SizedBox(height: gap),
          ReaderSettingsKnob(
            label: loc.txtEncoding,
            hint: loc.txtEncodingHint,
            child: _pills([
              (
                label: txtEncodingLabel(preferences.txtEncodingFor(bookId), loc),
                selected: false,
                onPressed: onPick,
              ),
            ]),
          ),
        ],
      ],
    );
  }
}

/// Step button for the font-size row: 34×34pt, [NyanRadius.chip] (12pt) corners,
/// 1px [divider] border, [surface] background.
///
/// Source: `reader.jsx` `stepBtn` style.
class _StepButton extends StatelessWidget {
  const _StepButton(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: nyan.surface,
          borderRadius: BorderRadius.circular(NyanRadius.chip),
          border: Border.all(color: nyan.divider, width: 1),
        ),
        alignment: Alignment.center,
        child: Icon(icon,
            size: 17, color: nyan.textPrimary, semanticLabel: label),
      ),
    );
  }
}

/// Live preview tile — shows sample text at the active reader font and colors.
/// Placed inside the Font Family Knob per spec `reader.jsx` `TextPanel`.
class _FontPreviewTile extends StatelessWidget {
  const _FontPreviewTile({
    required this.fontFamily,
    required this.textColor,
    required this.backgroundColor,
    required this.fontSize,
    required this.lineHeight,
  });

  final String fontFamily;
  final Color textColor;
  final Color backgroundColor;
  final double fontSize;
  final double lineHeight;

  // Bilingual sample that exercises both Latin and CJK glyphs so the
  // difference between Sans and Serif is immediately perceptible.
  static const _sample = 'Aa — Reading preview. 永远若水，致虚守静。';

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(
        horizontal: NyanSpacing.space12,
        vertical: NyanSpacing.space12,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(NyanRadius.chip),
      ),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        // Spec TextPanel: preview renders at the live fontSize and lineHeight
        // so dragging the slider immediately shows the reading impact.
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w400,
          height: lineHeight,
          color: textColor,
        ),
        child: const Text(_sample),
      ),
    );
  }
}

/// Label and switch; the whole row toggles, for a full-height tap target.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: NyanSpacing.minTapTarget),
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
                    fontSize: NyanTypography.meta,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                    color: context.nyanTheme.textSecondary,
                  ),
                ),
              ),
              NyanSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
