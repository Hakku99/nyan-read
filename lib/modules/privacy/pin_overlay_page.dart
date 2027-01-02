import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nyan_read/core/theme/nyan_spacing.dart';
import 'package:nyan_read/core/theme/nyan_typography.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/core/ui/nyan_theme_context.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/services/pin_service.dart';
import 'forgot_pin_sheet.dart';
import 'widgets/pin_input_widget.dart';

enum PinOverlayMode { setup, verify, change }

enum _PinInputError { mismatch, unavailable }

/// Full-screen PIN page: set, confirm or enter the code of the private shelf.
class PinOverlayPage extends StatefulWidget {
  final PinOverlayMode mode;
  final VoidCallback? onSuccess;
  final VoidCallback? onCancel;

  /// Injected by [PrivacyLockService] (§2.3: no service-locator lookups in
  /// widgets).
  final PinService pinService;

  /// Injected by [PrivacyLockService]. Null in setup/change modes — the
  /// fingerprint button is never shown outside of verify mode.
  final BiometricService? biometricService;

  /// Recovery flow behind "Forgot PIN?" (verify mode only). Null hides the
  /// button — better than a button that does nothing.
  final Future<ForgotPinOutcome> Function(BuildContext context)? onForgotPin;

  const PinOverlayPage({
    super.key,
    required this.mode,
    required this.pinService,
    this.onSuccess,
    this.onCancel,
    this.biometricService,
    this.onForgotPin,
  });

  @override
  State<PinOverlayPage> createState() => _PinOverlayPageState();
}

class _PinOverlayPageState extends State<PinOverlayPage> {
  late final PinService _pinService = widget.pinService;
  _PinInputError? _inputError;
  String? _firstPin;
  bool _biometricAvailable = false;
  bool _isVerifying = false;

  // True while the forgot-PIN flow (sheet → OS prompt → erase / re-setup) is
  // running: blocks a second tap from stacking another sheet and freezes the
  // keypad so nothing races the recovery.
  bool _isRecovering = false;

  // Biometric-prompt failure notice. Kept apart from [_inputError] on purpose:
  // that one paints the dots red, shakes and later wipes typed digits, none of
  // which fits "the OS prompt could not open".
  bool _biometricNotice = false;
  Timer? _biometricNoticeTimer;
  int _lockoutSeconds = 0;
  Timer? _lockoutTimer;

  // Cancelled in dispose and on every new error to prevent stale callbacks.
  Timer? _errorResetTimer;

  // Increments only on deliberate step transitions (not on error) so the
  // existing PinInputWidget instance can play its shake before being replaced.
  int _widgetGeneration = 0;

  @override
  void initState() {
    super.initState();
    if (widget.mode == PinOverlayMode.verify) {
      // The verification overlay can open during a persisted lockout.
      unawaited(_restoreLockoutHint());
    }
    if (widget.biometricService != null &&
        widget.mode == PinOverlayMode.verify) {
      widget.biometricService!.isAvailable().then((available) {
        if (mounted) setState(() => _biometricAvailable = available);
      });
    }
  }

  @override
  void dispose() {
    _errorResetTimer?.cancel();
    _lockoutTimer?.cancel();
    _biometricNoticeTimer?.cancel();
    super.dispose();
  }

  String _title(AppLocalizations loc) {
    switch (widget.mode) {
      case PinOverlayMode.setup:
      case PinOverlayMode.change:
        return _firstPin == null ? loc.pinSet : loc.pinConfirm;
      case PinOverlayMode.verify:
        return loc.pinEnter;
    }
  }

  String _subtitle(AppLocalizations loc) {
    switch (widget.mode) {
      case PinOverlayMode.setup:
      case PinOverlayMode.change:
        return _firstPin == null
            ? loc.pinSubtitleSetup
            : loc.pinSubtitleConfirm;
      case PinOverlayMode.verify:
        return loc.pinSubtitleVerify;
    }
  }

  Future<void> _handlePinComplete(String pin) async {
    if (widget.mode == PinOverlayMode.verify) {
      await _handleVerify(pin);
    } else {
      await _handleSetOrChange(pin);
    }
  }

  Future<void> _handleSetOrChange(String pin) async {
    if (_firstPin == null) {
      setState(() {
        _firstPin = pin;
        _inputError = null;
        _widgetGeneration++;
      });
    } else {
      if (_firstPin == pin) {
        _errorResetTimer?.cancel();
        await _pinService.setPin(pin);
        widget.onSuccess?.call();
        if (mounted) Navigator.of(context).pop(true);
      } else {
        _showErrorThenReset();
      }
    }
  }

  Future<void> _handleVerify(String pin) async {
    if (_isVerifying || _lockoutSeconds > 0) return;
    _isVerifying = true;
    try {
      final isValid = await _pinService.verifyPin(pin);
      if (!mounted) return;
      if (isValid) {
        _errorResetTimer?.cancel();
        widget.onSuccess?.call();
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      final until = await _pinService.activeLockoutUntil();
      if (!mounted) return;
      if (until == null || !_showLockout(until)) _showErrorThenReset();
    } catch (error) {
      debugPrint('PIN verification failed (${error.runtimeType}).');
      if (mounted) _showErrorThenReset(_PinInputError.unavailable);
    } finally {
      _isVerifying = false;
    }
  }

  Future<void> _restoreLockoutHint() async {
    try {
      final until = await _pinService.activeLockoutUntil();
      if (mounted && until != null) _showLockout(until);
    } catch (error) {
      debugPrint('PIN lockout status unavailable (${error.runtimeType}).');
      if (mounted && !_isVerifying) {
        _showErrorThenReset(_PinInputError.unavailable);
      }
    }
  }

  bool _showLockout(DateTime until) {
    // Use the stored deadline so delayed ticks or backgrounding do not extend
    // the countdown. Round up so the keypad is never enabled early.
    int secondsLeft() {
      final remaining = until.difference(DateTime.now());
      if (remaining <= Duration.zero) return 0;
      return (remaining.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
          Duration.microsecondsPerSecond;
    }

    final seconds = secondsLeft();
    if (seconds == 0) return false;
    _errorResetTimer?.cancel();
    _lockoutTimer?.cancel();
    setState(() {
      _lockoutSeconds = seconds;
      _inputError = null;
      _widgetGeneration++;
    });
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = secondsLeft();
      if (remaining == 0) timer.cancel();
      if (_lockoutSeconds != remaining) {
        setState(() => _lockoutSeconds = remaining);
      }
    });
    return true;
  }

  /// Shows the error for ~2 s, then resets. Does NOT bump the generation
  /// immediately so PinInputWidget can play its shake animation first.
  void _showErrorThenReset([_PinInputError error = _PinInputError.mismatch]) {
    setState(() => _inputError = error);
    _errorResetTimer?.cancel();
    _errorResetTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      setState(() {
        _inputError = null;
        _firstPin = null;
        _widgetGeneration++;
      });
    });
  }

  void _onWidgetErrorAnimationDone() {
    // Intentionally empty — error visibility is driven by _errorResetTimer.
  }

  Future<void> _handleBiometric() async {
    final loc = AppLocalizations.of(context)!;
    final result =
        await widget.biometricService!.authenticate(loc.pinBiometricReason);
    if (!mounted) return;
    switch (result) {
      case BiometricResult.success:
        widget.onSuccess?.call();
        Navigator.of(context).pop(true);
      case BiometricResult.error:
        // A failing OS prompt must not look like a dead button.
        _showBiometricNotice();
      case BiometricResult.cancelled:
        break;
    }
  }

  void _showBiometricNotice() {
    _biometricNoticeTimer?.cancel();
    setState(() => _biometricNotice = true);
    _biometricNoticeTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => _biometricNotice = false);
    });
  }

  Future<void> _handleForgotPin() async {
    if (_isRecovering) return;
    setState(() => _isRecovering = true);
    final ForgotPinOutcome outcome;
    try {
      outcome = await widget.onForgotPin!(context);
    } catch (error) {
      debugPrint('Forgot-PIN flow failed (${error.runtimeType}).');
      if (mounted) setState(() => _isRecovering = false);
      return;
    }
    if (!mounted) return;
    setState(() => _isRecovering = false);
    switch (outcome) {
      case ForgotPinOutcome.pinReset:
        widget.onSuccess?.call();
        Navigator.of(context).pop(true);
      case ForgotPinOutcome.erased:
        Navigator.of(context).pop(false);
      case ForgotPinOutcome.cancelled:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;

    final isLocked = _lockoutSeconds > 0;
    final notice = isLocked
        ? loc.pinTemporarilyLocked(_lockoutSeconds)
        : _biometricNotice
            ? loc.pinDeviceAuthUnavailable
            : switch (_inputError) {
                null => null,
                _PinInputError.unavailable => loc.pinVerificationUnavailable,
                _PinInputError.mismatch => widget.mode == PinOverlayMode.verify
                    ? loc.pinIncorrect
                    : loc.pinMismatch,
              };

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: NyanSpacing.space24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: nyan.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(NyanIcons.lock, size: 28, color: nyan.primary),
                    ),
                    const SizedBox(height: NyanSpacing.space16),
                    Text(
                      _title(loc),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: NyanTypography.uiFontFamily,
                        fontSize: NyanTypography.heading,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: nyan.textPrimary,
                      ),
                    ),
                    const SizedBox(height: NyanSpacing.space8),
                    _buildMessage(context, notice ?? _subtitle(loc),
                        isNotice: notice != null),
                    const SizedBox(height: NyanSpacing.space20),
                    PinInputWidget(
                      key: ValueKey(_widgetGeneration),
                      onPinComplete: _handlePinComplete,
                      isError: _inputError != null,
                      pinEnabled: !isLocked && !_isRecovering,
                      showBiometric: _biometricAvailable &&
                          widget.mode == PinOverlayMode.verify,
                      onBiometricTap: _handleBiometric,
                      onError: _onWidgetErrorAnimationDone,
                    ),
                    const SizedBox(height: NyanSpacing.space16),
                    _buildFooter(loc, nyan),
                  ],
                ),
              ),
            ),
            Positioned(
              top: NyanSpacing.space12,
              right: NyanSpacing.space12,
              child: IconButton(
                onPressed: _isRecovering
                    ? null
                    : () {
                        widget.onCancel?.call();
                        Navigator.of(context).pop(false);
                      },
                constraints: const BoxConstraints.tightFor(
                    width: NyanSpacing.minTapTarget,
                    height: NyanSpacing.minTapTarget),
                icon: Icon(
                  NyanIcons.close,
                  size: 20,
                  semanticLabel:
                      MaterialLocalizations.of(context).closeButtonLabel,
                ),
                color: nyan.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What to do, or what went wrong in its place. Always two lines high, so
  /// the keypad stays where it is under the finger (AGENTS.md §4.1).
  Widget _buildMessage(BuildContext context, String text,
      {required bool isNotice}) {
    final nyan = context.nyanTheme;
    final color = isNotice ? nyan.errorPrimaryTextColor : nyan.textSecondary;
    const lineHeight = 1.5;
    final line =
        MediaQuery.textScalerOf(context).scale(NyanTypography.label) *
            lineHeight;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: line * 2),
      child: Text.rich(
        TextSpan(
          children: [
            if (isNotice)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: NyanSpacing.space4),
                  child: Icon(NyanIcons.error, size: 16, color: color),
                ),
              ),
            TextSpan(text: text),
          ],
        ),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: NyanTypography.label,
          fontWeight: isNotice ? FontWeight.w500 : FontWeight.w400,
          height: lineHeight,
          color: color,
        ),
      ),
    );
  }

  Widget _buildFooter(AppLocalizations loc, NyanTheme nyan) {
    if (widget.mode == PinOverlayMode.verify && widget.onForgotPin != null) {
      return TextButton(
        onPressed: _handleForgotPin,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space12),
          minimumSize: const Size.square(NyanSpacing.minTapTarget),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          loc.pinForgot,
          style: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.label,
            fontWeight: FontWeight.w500,
            color: nyan.primaryDeep,
          ),
        ),
      );
    }

    // As high as the button, so all steps have the keypad at one height.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: NyanSpacing.minTapTarget),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: NyanSpacing.space4,
        children: [
          Icon(NyanIcons.shield, size: 16, color: nyan.textSecondary),
          Flexible(
            child: Text(
              loc.pinStoredDeviceOnly,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.small,
                color: nyan.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
