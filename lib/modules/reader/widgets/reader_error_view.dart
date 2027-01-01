import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import '../../../../core/theme/nyan_radius.dart';
import '../../../../core/theme/nyan_spacing.dart';
import '../../../../core/theme/nyan_typography.dart';
import '../../../../core/ui/components/nyan_primary_button.dart';
import '../../../../core/ui/nyan_theme_context.dart';
import '../../../../core/utils/app_version.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../reader_error.dart';

/// Per-error-type display data matching the U8 design spec.
class _ErrorMeta {
  const _ErrorMeta({
    required this.icon,
    required this.getTitle,
    required this.getBody,
    required this.showRetry,
    required this.showTechDetails,
  });

  final IconData icon;
  final String Function(AppLocalizations) getTitle;
  final String Function(AppLocalizations) getBody;
  final bool showRetry;
  final bool showTechDetails;
}

const _kIconContainerSize = 84.0;
const _kIconSize = 36.0;
const _kBodyMaxWidth = 280.0;

/// The text of a report to the developer. Never the technical message, which
/// may name the book or its file.
@visibleForTesting
Future<String> readerErrorReport(ReaderErrorState state) async => [
      'Nyan Read ${await appVersion()}',
      '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      'Error: ${state.type.name}',
      if (state.report != null) state.report!,
    ].join('\n');

class ReaderErrorView extends StatefulWidget {
  final ReaderErrorState errorState;
  final VoidCallback onBack;
  final VoidCallback? onRetry;

  const ReaderErrorView({
    super.key,
    required this.errorState,
    required this.onBack,
    this.onRetry,
    this.action,
  });

  /// What can fix this error, e.g. entering a password.
  final ({String label, IconData icon, VoidCallback onPressed})? action;

  @override
  State<ReaderErrorView> createState() => _ReaderErrorViewState();
}

class _ReaderErrorViewState extends State<ReaderErrorView> {
  bool _showDetails = false;

  _ErrorMeta _metaFor(ReaderErrorType type) {
    return switch (type) {
      ReaderErrorType.fileNotFound => _ErrorMeta(
          icon: NyanIcons.compass,
          getTitle: (l) => l.errorFileNotFoundTitle,
          getBody: (l) => l.errorFileNotFoundBody,
          showRetry: false,
          showTechDetails: false,
        ),
      ReaderErrorType.parseFailed => _ErrorMeta(
          icon: NyanIcons.error,
          getTitle: (l) => l.errorParseFailedTitle,
          getBody: (l) => l.errorParseFailedBody,
          showRetry: true,
          showTechDetails: true,
        ),
      ReaderErrorType.passwordRequired => _ErrorMeta(
          icon: NyanIcons.lock,
          getTitle: (l) => l.pdfPasswordTitle,
          getBody: (l) => l.pdfPasswordBody,
          showRetry: false,
          showTechDetails: false,
        ),
      ReaderErrorType.unsupportedFormat => _ErrorMeta(
          icon: NyanIcons.fileDashed,
          getTitle: (l) => l.errorUnsupportedFormatTitle,
          getBody: (l) => l.errorUnsupportedFormatBody,
          showRetry: false,
          showTechDetails: false,
        ),
      ReaderErrorType.unknown => _ErrorMeta(
          icon: NyanIcons.error,
          getTitle: (l) => l.errorUnknownTitle,
          getBody: (l) => l.errorUnknownBody,
          showRetry: widget.onRetry != null,
          showTechDetails: false,
        ),
    };
  }

  Future<void> _reportError(AppLocalizations loc) async {
    final body = await readerErrorReport(widget.errorState);
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'ivanlee9906@gmail.com',
      query: _encodeQueryParameters(<String, String>{
        'subject': 'Nyan Read Error Report',
        'body': body,
      }),
    );

    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          SnackBarUtils.show(context, loc.couldNotLaunchEmail,
              tone: NyanSnackTone.error);
        }
      }
    } catch (e) {
      debugPrint('Opening the email app failed: ${e.runtimeType}');
      if (mounted) {
        SnackBarUtils.show(context, loc.failedToOpenEmail,
            tone: NyanSnackTone.error);
      }
    }
  }

  String? _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    final meta = _metaFor(widget.errorState.type);

    final linkStyle = TextButton.styleFrom(
      foregroundColor: nyan.textSecondary,
      minimumSize: const Size(0, NyanSpacing.minTapTarget),
      textStyle: const TextStyle(
        fontFamily: NyanTypography.uiFontFamily,
        fontSize: NyanTypography.label,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NyanRadius.paperControl),
      ),
    );

    return Material(
      color: nyan.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(NyanSpacing.space32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: _kIconContainerSize,
                  height: _kIconContainerSize,
                  decoration: BoxDecoration(
                    color: nyan.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(meta.icon,
                      size: _kIconSize, color: nyan.errorPrimaryTextColor),
                ),
                const SizedBox(height: NyanSpacing.space16),
                Text(
                  meta.getTitle(loc),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    fontSize: NyanTypography.section,
                    fontWeight: FontWeight.w600,
                    color: nyan.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: NyanSpacing.space8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _kBodyMaxWidth),
                  child: Text(
                    meta.getBody(loc),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.label,
                      fontWeight: FontWeight.w400,
                      color: nyan.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: NyanSpacing.space24),

                // ── Action buttons ──────────────────────────────────────────────
                // Wrap, not Row: two intrinsic-width buttons overflowed by 19px on a
                // 1256px-wide phone; narrow screens now drop Retry to a second line.
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: NyanSpacing.space8,
                  runSpacing: NyanSpacing.space8,
                  children: [
                    NyanPrimaryButton(
                      label: loc.backToBookshelf,
                      onPressed: widget.onBack,
                      icon: const Icon(NyanIcons.back),
                      variant: NyanPrimaryButtonVariant.ghost,
                    ),
                    if (widget.action case final action?)
                      NyanPrimaryButton(
                        label: action.label,
                        onPressed: action.onPressed,
                        icon: Icon(action.icon),
                        variant: NyanPrimaryButtonVariant.primary,
                      )
                    else if (meta.showRetry && widget.onRetry != null)
                      NyanPrimaryButton(
                        label: loc.retry,
                        onPressed: widget.onRetry,
                        icon: const Icon(NyanIcons.refresh),
                        variant: NyanPrimaryButtonVariant.primary,
                      ),
                  ],
                ),

                const SizedBox(height: NyanSpacing.space8),
                TextButton.icon(
                  onPressed: () => _reportError(loc),
                  style: linkStyle,
                  icon: const Icon(NyanIcons.bugBeetle, size: 18),
                  label: Text(loc.reportToDeveloper),
                ),

                // ── Tech details (parseFailed only) ─────────────────────────────
                if (meta.showTechDetails &&
                    widget.errorState.technicalMessage != null) ...[
                  TextButton(
                    onPressed: () =>
                        setState(() => _showDetails = !_showDetails),
                    style: linkStyle,
                    child: Text(_showDetails
                        ? loc.hideTechnicalDetails
                        : loc.showTechnicalDetails),
                  ),
                  if (_showDetails)
                    Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      width: double.infinity,
                      padding: const EdgeInsets.all(NyanSpacing.space12),
                      decoration: BoxDecoration(
                        color: nyan.surfaceMuted,
                        borderRadius:
                            BorderRadius.circular(NyanRadius.paperControl),
                      ),
                      child: SelectableText(
                        widget.errorState.technicalMessage!,
                        style: TextStyle(
                          fontFamily: NyanTypography.monoFontFamily,
                          fontSize: NyanTypography.small,
                          fontWeight: FontWeight.w400,
                          color: nyan.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
