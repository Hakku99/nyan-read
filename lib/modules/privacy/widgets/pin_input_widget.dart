import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/core/theme/nyan_shadows.dart';
import 'package:nyan_read/core/theme/nyan_spacing.dart';
import 'package:nyan_read/core/theme/nyan_typography.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/core/ui/nyan_theme_context.dart';

const double _kKeySize = 74;
const double _kKeyColGap = 20; // gap between keys in a row
const double _kKeyRowGap = 15; // gap between rows
const double _kDotSize = 13;
const double _kDotGap = 17; // gap between dots in the row

/// Minimalist 4-digit PIN input — dot row + numeric keypad.
class PinInputWidget extends StatefulWidget {
  final Function(String pin) onPinComplete;

  final bool isError;

  /// Controls PIN keys independently of biometric unlock.
  final bool pinEnabled;

  /// Show the fingerprint biometric key in the bottom-left cell (verify mode).
  final bool showBiometric;

  /// Called when the biometric key is tapped. Null hides the button entirely.
  final VoidCallback? onBiometricTap;

  final VoidCallback? onError;

  const PinInputWidget({
    super.key,
    required this.onPinComplete,
    this.isError = false,
    this.pinEnabled = true,
    this.showBiometric = false,
    this.onBiometricTap,
    this.onError,
  });

  @override
  State<PinInputWidget> createState() => _PinInputWidgetState();
}

class _PinInputWidgetState extends State<PinInputWidget>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  static const double _kShakeAmplitude = 8;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 320),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PinInputWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isError && !oldWidget.isError) {
      _triggerError();
    }
  }

  void _triggerError() {
    HapticFeedback.lightImpact();
    _shakeController.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() => _pin = '');
      widget.onError?.call();
    });
  }

  void _onNumberPressed(int number) {
    if (_pin.length < 4) {
      setState(() => _pin += number.toString());
      HapticFeedback.selectionClick();
      if (_pin.length == 4) widget.onPinComplete(_pin);
    }
  }

  void _onDeletePressed() {
    if (_pin.isNotEmpty) {
      setState(() => _pin = _pin.substring(0, _pin.length - 1));
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shakeAnimation,
          builder: (context, child) {
            final t = _shakeAnimation.value;
            final dx = _kShakeAmplitude * (1 - t) * math.sin(t * 4 * math.pi);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: _buildPinDots(),
        ),
        const SizedBox(height: NyanSpacing.space32),
        _buildKeypad(),
      ],
    );
  }

  Widget _buildPinDots() {
    final nyan = context.nyanTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: _kDotGap,
      children: List.generate(4, (i) {
        final isFilled = i < _pin.length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: _kDotSize,
          height: _kDotSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: !isFilled
                ? nyan.switchOff
                : widget.isError
                    ? nyan.errorPrimaryTextColor
                    : nyan.primary,
          ),
        );
      }),
    );
  }

  Widget _buildKeypad() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow([1, 2, 3]),
        SizedBox(height: _kKeyRowGap),
        _buildRow([4, 5, 6]),
        SizedBox(height: _kKeyRowGap),
        _buildRow([7, 8, 9]),
        SizedBox(height: _kKeyRowGap),
        _buildRow([null, 0, -1]),
      ],
    );
  }

  Widget _buildRow(List<int?> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: keys.map((k) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: _kKeyColGap / 2),
          child: _buildKey(k),
        );
      }).toList(),
    );
  }

  Widget _buildKey(int? key) {
    final nyan = context.nyanTheme;
    // Locked keys look it.
    final ink = widget.pinEnabled
        ? nyan.textPrimary
        : nyan.textSecondary.withValues(alpha: 0.45);
    if (key == null) {
      // Empty cell or biometric
      return SizedBox(
        width: _kKeySize,
        height: _kKeySize,
        child: widget.showBiometric
            ? _ghostButton(
                icon: NyanIcons.fingerprint,
                size: 24,
                color: nyan.primary,
                onTap: widget.onBiometricTap ?? () {},
                semanticLabel: AppLocalizations.of(context)!.pinUnlockBiometrics,
              )
            : null,
      );
    }

    if (key == -1) {
      return _ghostButton(
        icon: NyanIcons.backspace,
        size: 24,
        color: ink,
        onTap: widget.pinEnabled ? _onDeletePressed : null,
        semanticLabel: AppLocalizations.of(context)!.delete,
        width: _kKeySize,
        height: _kKeySize,
      );
    }

    return SizedBox(
      width: _kKeySize,
      height: _kKeySize,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: nyan.surface,
          boxShadow: NyanShadows.onPage(nyan),
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.pinEnabled ? () => _onNumberPressed(key) : null,
            customBorder: const CircleBorder(),
            splashColor: ink.withValues(alpha: 0.08),
            highlightColor: ink.withValues(alpha: 0.04),
            child: Center(
              child: Text(
                key.toString(),
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.title,
                  fontWeight: FontWeight.w500,
                  color: ink,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ghostButton({
    required IconData icon,
    required double size,
    required Color color,
    required VoidCallback? onTap,
    required String semanticLabel,
    double width = _kKeySize,
    double height = _kKeySize,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          splashColor: color.withValues(alpha: 0.10),
          highlightColor: color.withValues(alpha: 0.05),
          child: Semantics(
            label: semanticLabel,
            child: Center(
              child: Icon(icon, size: size, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
