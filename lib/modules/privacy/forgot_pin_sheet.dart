import 'package:flutter/material.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/ui/components/components.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_sheet.dart';
import '../../core/ui/nyan_theme_context.dart';

/// What the user picked on the "Forgot PIN?" sheet.
enum ForgotPinChoice { verifyDevice, eraseShelf }

/// How the forgot-PIN flow ended, from the PIN overlay's point of view.
enum ForgotPinOutcome {
  /// Backed out (or verification failed): the overlay stays open.
  cancelled,

  /// Owner proved identity and set a new PIN: treat as unlocked.
  pinReset,

  /// Private shelf erased and PIN cleared: nothing left to unlock.
  erased,
}

/// "Forgot PIN?" recovery picker. [deviceAuthAvailable] hides the keep-books
/// path on devices with no lock screen / biometrics, where the only way to
/// prove ownership does not exist.
Future<ForgotPinChoice?> showForgotPinSheet(
  BuildContext context, {
  required bool deviceAuthAvailable,
}) {
  return showNyanSheet<ForgotPinChoice>(
    context: context,
    builder: (ctx) {
      final loc = AppLocalizations.of(ctx)!;
      final nyan = ctx.nyanTheme;
      return NyanOnePaperSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(NyanSpacing.space20,
              NyanSpacing.space12, NyanSpacing.space20, NyanSpacing.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                loc.pinForgotSheetTitle,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.heading,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: nyan.textPrimary,
                ),
              ),
              const SizedBox(height: NyanSpacing.space4),
              Text(
                loc.pinForgotSheetBody,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.label,
                  height: 1.5,
                  color: nyan.textSecondary,
                ),
              ),
              const SizedBox(height: NyanSpacing.space12),
              NyanActionSheetRows(
                children: [
                  if (deviceAuthAvailable)
                    NyanActionSheetRow(
                      icon: NyanIcons.fingerprint,
                      title: loc.pinForgotVerifyTitle,
                      subtitle: loc.pinForgotVerifySubtitle,
                      onTap: () =>
                          Navigator.of(ctx).pop(ForgotPinChoice.verifyDevice),
                    ),
                  NyanActionSheetRow(
                    icon: NyanIcons.delete,
                    title: loc.pinForgotEraseTitle,
                    subtitle: loc.pinForgotEraseSubtitle,
                    danger: true,
                    onTap: () =>
                        Navigator.of(ctx).pop(ForgotPinChoice.eraseShelf),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Destructive confirmation for the erase path. Returns true only on an
/// explicit tap of the Erase button.
Future<bool> confirmEraseShelf(BuildContext context) async {
  final loc = AppLocalizations.of(context)!;
  final erase = await showNyanConfirmDialog(
    context,
    title: loc.pinEraseConfirmTitle,
    description: loc.pinEraseConfirmBody,
    confirmLabel: loc.pinEraseConfirmAction,
    cancelLabel: loc.cancel,
    tone: NyanConfirmTone.danger,
  );
  return erase ?? false;
}
