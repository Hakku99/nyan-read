import 'package:flutter/material.dart';

import '../../core/theme/nyan_spacing.dart';
import '../../core/ui/components/components.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../l10n/app_localizations.dart';

/// Shows assets/privacy/, the same files that are published with the source,
/// so what the app says and what the public page says cannot drift apart.
class PrivacyPolicyPage extends StatefulWidget {
  const PrivacyPolicyPage({super.key});

  static String assetFor(Locale locale) => 'assets/privacy/${switch (locale) {
        Locale(languageCode: 'zh', scriptCode: 'Hant') => 'zh_Hant',
        Locale(languageCode: 'zh') => 'zh',
        _ => 'en',
      }}.md';

  @override
  State<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends State<PrivacyPolicyPage> {
  Future<List<String>>? _lines;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lines = DefaultAssetBundle.of(context)
        .loadString(
            PrivacyPolicyPage.assetFor(Localizations.localeOf(context)))
        .then((text) => [
              // The page header already shows the title, the first line.
              for (final line in text.split('\n').skip(1))
                if (line.trim().isNotEmpty) line.trim(),
            ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Rows must not slide under the three navigation buttons.
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: NyanPageHeader(
                title: AppLocalizations.of(context)!.privacyPolicy,
                leading: NyanRecessedIconButton(
                  icon: NyanIcons.back,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<String>>(
                future: _lines,
                builder: (context, lines) => SelectionArea(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      NyanSpacing.space20,
                      0,
                      NyanSpacing.space20,
                      NyanSpacing.space32,
                    ),
                    children: [
                      for (final line in lines.data ?? const <String>[])
                        _line(context, line),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The little Markdown these files use: headings, items, bold and bare links.
  Widget _line(BuildContext context, String line) {
    final heading = line.startsWith('## ');
    final item = line.startsWith('- ');
    final nyan = context.nyanTheme;
    final base = Theme.of(context).textTheme.bodyMedium!;
    final style = heading
        ? base.copyWith(fontWeight: FontWeight.w600, color: nyan.textPrimary)
        : base.copyWith(height: 1.6, color: nyan.textSecondary);
    final text = line
        .replaceFirst(RegExp('^(## |- )'), item ? '•  ' : '')
        .replaceAll(RegExp('[<>]'), '');
    final parts = text.split('**');
    return Padding(
      padding: EdgeInsets.only(
          top: heading ? NyanSpacing.space24 : NyanSpacing.space8),
      child: Semantics(
        header: heading,
        child: Text.rich(
          TextSpan(children: [
            for (final (i, part) in parts.indexed)
              TextSpan(
                text: part,
                style: i.isOdd
                    ? const TextStyle(fontWeight: FontWeight.w600)
                    : null,
              ),
          ]),
          style: style,
        ),
      ),
    );
  }
}
