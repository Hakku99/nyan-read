import 'dart:async';

import 'package:flutter/material.dart';

import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../../../core/services/reader_preferences_service.dart';
import '../../../../core/theme/nyan_radius.dart';
import '../../../../core/theme/nyan_spacing.dart';
import '../../../../core/theme/nyan_typography.dart';
import '../../../../core/ui/components/nyan_pill_button.dart';
import '../../../../core/ui/nyan_theme_context.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../reader_engine/reader_engine.dart';
import 'reader_settings_common.dart';

String txtEncodingLabel(TxtEncoding encoding, AppLocalizations loc) =>
    encoding == TxtEncoding.auto ? loc.txtEncodingAuto : encoding.label;

/// Typography controls (Text tab).
class ReaderSettingsTextPanel extends StatelessWidget {
  const ReaderSettingsTextPanel({
    super.key,
    required this.fontSize,
    required this.lineHeight,
    required this.onSetFontSize,
    required this.onSetLineHeight,
    required this.preferences,
    required this.loc,
    this.bookId = '',
    this.onPickTxtEncoding,
  });

  final double fontSize;
  final double lineHeight;
  final ValueChanged<double> onSetFontSize;
  final ValueChanged<double> onSetLineHeight;

  /// Font and paragraph options. Not listened to here: the reader menu
  /// rebuilds this panel when a layout option changes.
  final ReaderPreferencesService preferences;
  final AppLocalizations loc;
  final String bookId;

  /// Set for TXT books only.
  final VoidCallback? onPickTxtEncoding;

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

  Widget _pills(
          List<({String label, bool selected, VoidCallback onPressed})>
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
                horizontalPadding: NyanSpacing.space4,
                // A font's name can be any length.
                shrinkLabel: options[i].label != preferences.customFontName,
              ),
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final useSerif = preferences.useSerif;
    final customFamily = preferences.customFontFamily;
    final customName = preferences.customFontName;
    const gap = NyanSpacing.space8;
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
          child: _FontSizeRow(
            fontSize: fs,
            onSetFontSize: onSetFontSize,
            loc: loc,
          ),
        ),
        const SizedBox(height: gap),
        // ── Line Height ───────────────────────────────────────────────────
        ReaderSettingsKnob(
          label: loc.lineHeight,
          hint: loc.readerLineHeightHint,
          child: _pills([
            for (final (i, label) in lhLabels.indexed)
              (
                label: label,
                selected: (lh - _lhPresets[i]).abs() < 0.06,
                onPressed: () => onSetLineHeight(_lhPresets[i]),
              ),
          ]),
        ),
        const SizedBox(height: gap),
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
            ],
          ),
        ),
        const SizedBox(height: gap),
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
        const SizedBox(height: gap),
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
        const SizedBox(height: gap),
        ReaderSettingsKnob(
          label: loc.readerParagraphStyle,
          // Switches, not pills: these two are independent of each other.
          child: Column(
            children: [
              ReaderSettingsSwitchRow(
                label: loc.readerFirstLineIndent,
                value: preferences.firstLineIndent,
                onChanged: preferences.setFirstLineIndent,
              ),
              ReaderSettingsSwitchRow(
                label: loc.readerJustify,
                value: preferences.justify,
                onChanged: preferences.setJustify,
              ),
            ],
          ),
        ),
        if (onPickTxtEncoding case final onPick?) ...[
          const SizedBox(height: gap),
          ReaderSettingsKnob(
            label: loc.txtEncoding,
            hint: loc.txtEncodingHint,
            child: _pills([
              (
                label:
                    txtEncodingLabel(preferences.txtEncodingFor(bookId), loc),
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

/// Font size slider with step buttons.
///
/// Every new size lays the book out again, which takes a few frames. While the
/// thumb moves, sizes are passed on at a pace the page can follow; without it
/// each step would cancel the one before and the text would not change until
/// the finger lifts.
class _FontSizeRow extends StatefulWidget {
  const _FontSizeRow({
    required this.fontSize,
    required this.onSetFontSize,
    required this.loc,
  });

  final double fontSize;
  final ValueChanged<double> onSetFontSize;
  final AppLocalizations loc;

  @override
  State<_FontSizeRow> createState() => _FontSizeRowState();
}

class _FontSizeRowState extends State<_FontSizeRow> {
  static const _pace = Duration(milliseconds: 180);

  /// The size under the finger; null when nobody drags.
  double? _dragged;
  Timer? _timer;

  void _drag(double size) {
    setState(() => _dragged = size);
    if (_timer == null) _apply();
  }

  void _apply() {
    final size = _dragged;
    _timer = null;
    if (size == null || size == widget.fontSize) return;
    _timer = Timer(_pace, _apply);
    widget.onSetFontSize(size);
  }

  void _release(double size) {
    _timer?.cancel();
    _timer = null;
    setState(() => _dragged = null);
    widget.onSetFontSize(size);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final fs = _dragged ?? widget.fontSize;
    return Row(
      children: [
        _StepButton(
          icon: NyanIcons.remove,
          label: widget.loc.decreaseFontSize,
          // round(): sizes saved by the old continuous slider (18.37)
          // would otherwise stay fractional under the stepper.
          onTap: () => widget.onSetFontSize(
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
            onChanged: _drag,
            onChangeEnd: _release,
          ),
        ),
        const SizedBox(width: NyanSpacing.space12),
        _StepButton(
          icon: NyanIcons.add,
          label: widget.loc.increaseFontSize,
          onTap: () => widget.onSetFontSize(
            (fs.roundToDouble() + 1)
                .clamp(kReaderFontSizeMin, kReaderFontSizeMax),
          ),
        ),
        const SizedBox(width: NyanSpacing.space8),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Text(
            '${fs.round()}pt',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: NyanTypography.monoFontFamily,
              fontSize: NyanTypography.small,
              fontWeight: FontWeight.w500,
              height: 1.0,
              color: nyan.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Step button for the font-size row.
class _StepButton extends StatelessWidget {
  const _StepButton(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final radius = BorderRadius.circular(NyanRadius.paperControl);
    return Material(
      color: nyan.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: nyan.borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: SizedBox.square(
          dimension: NyanSpacing.minTapTarget,
          child: Icon(icon,
              size: 20, color: nyan.textPrimary, semanticLabel: label),
        ),
      ),
    );
  }
}
