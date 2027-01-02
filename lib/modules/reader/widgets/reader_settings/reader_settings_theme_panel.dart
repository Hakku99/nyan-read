import 'package:flutter/material.dart';

import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../../../core/theme/nyan_colors.dart';
import '../../../../core/theme/nyan_radius.dart';
import '../../../../core/theme/nyan_spacing.dart';
import '../../../../core/theme/nyan_typography.dart';
import '../../../../core/theme/theme_presets.dart';
import '../../../../core/ui/nyan_theme_context.dart';
import '../../controllers/reader_settings_manager.dart';
import 'reader_settings_common.dart';

/// Reading background presets (Theme tab).
class ReaderSettingsThemePanel extends StatelessWidget {
  const ReaderSettingsThemePanel({
    super.key,
    required this.currentBackground,
    required this.onSelectBackground,
    required this.followsAppTheme,
    required this.onToggleFollowsAppTheme,
    required this.loc,
  });

  final Color currentBackground;
  final ValueChanged<Color> onSelectBackground;

  /// True while the canvas tracks the app theme; picking a swatch turns it off.
  final bool followsAppTheme;
  final ValueChanged<bool> onToggleFollowsAppTheme;
  final AppLocalizations loc;

  /// Written by the Cream swatch before it shared the factory canvas colour;
  /// still shown as "Cream" for users who picked it back then.
  static const _creamLegacy = NyanColors.readerBgCream;

  List<_ReaderThemeOption> _options(AppLocalizations loc) => [
        _ReaderThemeOption(
          label: loc.themeCream,
          background: NyanColors.readerPaperDefault,
        ),
        _ReaderThemeOption(
          label: loc.themeSepia,
          background: NyanColors.readerBgSepia,
        ),
        _ReaderThemeOption(
          label: loc.themeSumi,
          background: NyanColors.readerBgSumi,
        ),
        _ReaderThemeOption(
          label: loc.themeCharcoal,
          background: NyanColors.readerBgCharcoal,
        ),
      ];

  bool _isSelected(Color controllerBg, _ReaderThemeOption option) {
    if (controllerBg == option.canvas) return true;
    if (option.label == loc.themeCream) {
      return controllerBg == _creamLegacy;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final options = _options(loc);

    return ReaderSettingsKnob(
      key: const Key('reader-menu-theme-grid'),
      label: loc.readingTheme,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            // Explicit zero padding prevents Flutter from injecting MediaQuery
            // safe-area insets into the grid's scroll viewport, which would
            // inflate the Knob height (common in sheet/overlay contexts).
            padding: EdgeInsets.zero,
            itemCount: options.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: NyanSpacing.space8,
              mainAxisSpacing: NyanSpacing.space8,
              mainAxisExtent: MediaQuery.textScalerOf(context).scale(38) + 34,
            ),
            itemBuilder: (context, index) {
              final option = options[index];
              final selected = _isSelected(currentBackground, option);
              return _ThemeCard(
                option: option,
                isSelected: selected,
                // Re-tapping the ticked swatch must not silently switch
                // "follow app theme" off: nothing visibly changes.
                onTap: () {
                  if (!selected) onSelectBackground(option.background);
                },
                semanticsLabel: '${loc.readerMenuTheme}: ${option.label}',
              );
            },
          ),
          const SizedBox(height: NyanSpacing.space4),
          ReaderSettingsSwitchRow(
            key: const Key('reader-menu-theme-follow-switch'),
            label: loc.readerBackgroundFollowsTheme,
            value: followsAppTheme,
            onChanged: onToggleFollowsAppTheme,
          ),
        ],
      ),
    );
  }
}

class _ReaderThemeOption {
  const _ReaderThemeOption({required this.label, required this.background});

  final String label;

  /// As stored; [canvas] is what it looks like.
  final Color background;

  Color get canvas => ReaderSettingsManager.paintedCanvas(background);
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.option,
    required this.isSelected,
    required this.onTap,
    required this.semanticsLabel,
  });

  final _ReaderThemeOption option;
  final bool isSelected;
  final VoidCallback onTap;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    // The card is a piece of the page it leads to.
    final ink = readerNyanTheme(option.canvas).textPrimary;
    final radius = BorderRadius.circular(NyanRadius.paperControl);

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticsLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: option.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isSelected ? nyan.primary : nyan.floatingEdge,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(NyanSpacing.space12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NyanTypography.uiFontFamily,
                          fontSize: NyanTypography.label,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          color: ink,
                        ),
                      ),
                      Text(
                        'Aa 永',
                        style: TextStyle(
                          fontFamily: NyanTypography.readingSerifFontFamily,
                          fontSize: NyanTypography.label,
                          fontWeight: FontWeight.w400,
                          height: 1.2,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: nyan.primary,
                      shape: BoxShape.circle,
                    ),
                    child:
                        Icon(NyanIcons.check, size: 12, color: nyan.onPrimary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
