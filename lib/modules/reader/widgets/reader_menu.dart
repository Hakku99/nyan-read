import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/segmented_tab_control.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../controllers/brightness_controller.dart';
import '../controllers/reader_controller.dart';
import '../reader_engine/reader_engine.dart';
import 'reader_settings/reader_settings_display_panel.dart';
import 'reader_settings/reader_settings_text_panel.dart';
import 'reader_settings/reader_settings_theme_panel.dart';

enum _ReaderMenuSection { display, text, theme }

class ReaderMenu extends StatefulWidget {
  const ReaderMenu({
    super.key,
    required this.controller,
    required this.brightnessController,
    this.onPickTxtEncoding,
  });

  final ReaderController controller;
  final BrightnessController brightnessController;

  /// Set for TXT books only.
  final VoidCallback? onPickTxtEncoding;

  @override
  State<ReaderMenu> createState() => _ReaderMenuState();
}

class _ReaderMenuState extends State<ReaderMenu> {
  _ReaderMenuSection _selectedSection = _ReaderMenuSection.display;

  String _resetLabelForSection(
    AppLocalizations loc,
    _ReaderMenuSection section,
  ) {
    final sectionLabel = switch (section) {
      _ReaderMenuSection.display => loc.readerMenuDisplay,
      _ReaderMenuSection.text => loc.readerMenuText,
      _ReaderMenuSection.theme => loc.readerMenuTheme,
    };
    // Uses the l10n template so both EN ("Reset Display") and ZH ("重置显示")
    // are produced from the ARB without locale sniffing in widget code.
    return loc.readerResetSection(sectionLabel);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final capabilities = controller.capabilities;
    final loc = AppLocalizations.of(context)!;
    final sections = _buildSections(capabilities);
    if (!sections.contains(_selectedSection)) {
      _selectedSection = sections.first;
    }

    // The tabs stay in reach however far the options scroll.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sections.length > 1) ...[
          SegmentedTabControl(
            tabs: [
              for (final section in sections)
                SegmentedTab(label: _sectionLabel(loc, section)),
            ],
            selectedIndex: sections.indexOf(_selectedSection),
            onTabChanged: (index) =>
                setState(() => _selectedSection = sections[index]),
            labelLineHeight: 1.15,
          ),
          const SizedBox(height: NyanSpacing.space8),
        ],
        // Takes the content's height, and scrolls only past the limit.
        Flexible(
          child: SingleChildScrollView(
            // A tab starts at its top, not where the last one was left.
            key: ValueKey(_selectedSection),
            padding: const EdgeInsets.only(bottom: NyanSpacing.space8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) => _buildSelectedPanel(
                      context, controller, capabilities, loc),
                ),
                const SizedBox(height: NyanSpacing.space8),
                _ReaderSettingsResetSection(
                  label: _resetLabelForSection(loc, _selectedSection),
                  onResetCurrentTab: () async {
                    HapticFeedback.lightImpact();
                    switch (_selectedSection) {
                      case _ReaderMenuSection.display:
                        await controller.resetReaderDisplayDefaults();
                      case _ReaderMenuSection.text:
                        controller.resetReaderTextDefaults();
                      case _ReaderMenuSection.theme:
                        controller.resetReaderThemeDefaults();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<_ReaderMenuSection> _buildSections(ReaderCapabilities capabilities) {
    final sections = <_ReaderMenuSection>[_ReaderMenuSection.display];
    if (capabilities.supportsTypography) {
      sections.add(_ReaderMenuSection.text);
    }
    if (capabilities.supportsTheme) {
      sections.add(_ReaderMenuSection.theme);
    }
    return sections;
  }

  String _sectionLabel(AppLocalizations loc, _ReaderMenuSection section) {
    return switch (section) {
      _ReaderMenuSection.display => loc.readerMenuDisplay,
      _ReaderMenuSection.text => loc.readerMenuText,
      _ReaderMenuSection.theme => loc.readerMenuTheme,
    };
  }

  Widget _buildSelectedPanel(BuildContext context, ReaderController controller,
      ReaderCapabilities capabilities, AppLocalizations loc) {
    switch (_selectedSection) {
      case _ReaderMenuSection.display:
        return ReaderSettingsDisplayPanel(
          brightnessController: widget.brightnessController,
          loc: loc,
          onWarmthChanged: controller.setWarmth,
          pageTurnMode: controller.settingsManager.preferences.pageTurnMode,
          onSetPageTurnMode: controller.setPageTurnMode,
        );
      case _ReaderMenuSection.text:
        return ReaderSettingsTextPanel(
          fontSize: controller.fontSize,
          lineHeight: controller.lineHeight,
          onSetFontSize: controller.setFontSize,
          onSetLineHeight: controller.setLineHeight,
          preferences: controller.settingsManager.preferences,
          bookId: controller.book.id,
          onPickTxtEncoding: widget.onPickTxtEncoding,
          loc: loc,
        );
      case _ReaderMenuSection.theme:
        return ReaderSettingsThemePanel(
          currentBackground: controller.backgroundColor,
          onSelectBackground: controller.setBackground,
          followsAppTheme: controller.backgroundFollowsTheme,
          onToggleFollowsAppTheme: controller.setBackgroundFollowsTheme,
          loc: loc,
        );
    }
  }
}

class _ReaderSettingsResetSection extends StatelessWidget {
  const _ReaderSettingsResetSection({
    required this.label,
    required this.onResetCurrentTab,
  });

  final String label;
  final Future<void> Function() onResetCurrentTab;

  @override
  Widget build(BuildContext context) {
    final color = context.nyanTheme.textSecondary;
    return Center(
      child: TextButton.icon(
        onPressed: onResetCurrentTab,
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(0, NyanSpacing.minTapTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NyanRadius.paperControl),
          ),
        ),
        icon: Icon(NyanIcons.refresh, size: 18, color: color),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.label,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
