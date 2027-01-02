import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_shadows.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import 'nyan_primary_button.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';
import 'nyan_floating.dart';

class NyanSecureFieldConfig {
  const NyanSecureFieldConfig({
    required this.label,
    required this.controller,
    this.autofocus = false,
    this.textInputAction,
  });

  final String label;
  final TextEditingController controller;
  final bool autofocus;
  final TextInputAction? textInputAction;
}

Future<bool?> showNyanSecureEntryDialog(
  BuildContext context, {
  required String title,
  String? description,
  required List<NyanSecureFieldConfig> fields,
  required String confirmLabel,
  required String cancelLabel,
  required Future<String?> Function(List<String> values) onConfirm,
  IconData icon = NyanIcons.lock,
  bool barrierDismissible = true,
}) {
  return showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: barrierDismissible,
    builder: (_) => NyanFloating(
      builder: (_) => NyanSecureEntryDialog(
        title: title,
        description: description,
        fields: fields,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        onConfirm: onConfirm,
        icon: icon,
      ),
    ),
  );
}

class NyanSecureEntryDialog extends StatefulWidget {
  const NyanSecureEntryDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    this.description,
    this.icon = NyanIcons.lock,
  });

  final String title;
  final String? description;
  final List<NyanSecureFieldConfig> fields;
  final String confirmLabel;
  final String cancelLabel;
  final Future<String?> Function(List<String> values) onConfirm;
  final IconData icon;

  @override
  State<NyanSecureEntryDialog> createState() => _NyanSecureEntryDialogState();
}

class _NyanSecureEntryDialogState extends State<NyanSecureEntryDialog> {
  late final List<TextEditingController> _controllers;
  bool _isSubmitting = false;
  bool _obscureText = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controllers = [
      for (final field in widget.fields)
        TextEditingController(text: field.controller.text),
    ];
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _handleConfirm() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final values = [for (final controller in _controllers) controller.text.trim()];
    final result = await widget.onConfirm(values);

    if (!mounted) return;

    if (result == null) {
      Navigator.of(context, rootNavigator: true).pop(true);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorText = result;
    });
  }

  void _handleCancel() {
    FocusScope.of(context).unfocus();
    Navigator.of(context, rootNavigator: true).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(NyanSpacing.space20),
            decoration: BoxDecoration(
              color: nyan.surface,
              borderRadius: BorderRadius.circular(NyanRadius.paperDialog),
              border: Border.all(color: nyan.floatingEdge),
              boxShadow: NyanShadows.lightCard(nyan),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: nyan.surfaceMuted,
                        borderRadius:
                            BorderRadius.circular(NyanRadius.paperControl),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 22,
                        color: nyan.textPrimary,
                      ),
                    ),
                    const SizedBox(width: NyanSpacing.space12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: NyanSpacing.space4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: TextStyle(
                                fontFamily: NyanTypography.uiFontFamily,
                                fontSize: NyanTypography.heading,
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                                color: nyan.textPrimary,
                              ),
                            ),
                            if (widget.description != null) ...[
                              const SizedBox(height: NyanSpacing.space8),
                              Text(
                                widget.description!,
                                style: TextStyle(
                                  fontFamily: NyanTypography.uiFontFamily,
                                  fontSize: NyanTypography.label,
                                  height: 1.5,
                                  color: nyan.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: NyanSpacing.space16),
                for (var index = 0; index < widget.fields.length; index++) ...[
                  _SecureTextField(
                    label: widget.fields[index].label,
                    controller: _controllers[index],
                    autofocus: widget.fields[index].autofocus,
                    obscureText: _obscureText,
                    textInputAction: widget.fields[index].textInputAction ??
                        (index == widget.fields.length - 1
                            ? TextInputAction.done
                            : TextInputAction.next),
                    onSubmitted: index == widget.fields.length - 1
                        ? (_) => _handleConfirm()
                        : null,
                    onToggleVisibility: () {
                      setState(() {
                        _obscureText = !_obscureText;
                      });
                    },
                  ),
                  if (index != widget.fields.length - 1)
                    const SizedBox(height: NyanSpacing.space12),
                ],
                if (_errorText != null) ...[
                  const SizedBox(height: NyanSpacing.space12),
                  Text(
                    _errorText!,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.label,
                      height: 1.3,
                      color: nyan.errorPrimaryTextColor,
                    ),
                  ),
                ],
                const SizedBox(height: NyanSpacing.space20),
                Row(
                  children: [
                    Expanded(
                      child: NyanPrimaryButton(
                        label: widget.cancelLabel,
                        variant: NyanPrimaryButtonVariant.ghost,
                        expanded: true,
                        onPressed: _isSubmitting ? null : _handleCancel,
                      ),
                    ),
                    const SizedBox(width: NyanSpacing.space12),
                    Expanded(
                      child: NyanPrimaryButton(
                        label: widget.confirmLabel,
                        expanded: true,
                        onPressed: _isSubmitting ? null : _handleConfirm,
                        icon: _isSubmitting
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: nyan.onPrimary,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecureTextField extends StatelessWidget {
  const _SecureTextField({
    required this.label,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final bool obscureText;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    // Colours, edges and corners come from the theme's field decoration.
    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          onPressed: onToggleVisibility,
          icon: Icon(
            obscureText ? NyanIcons.visibilityOff : NyanIcons.visibility,
            size: 20,
          ),
          color: context.nyanTheme.textSecondary,
        ),
      ),
    );
  }
}
