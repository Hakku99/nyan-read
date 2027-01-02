import 'package:flutter/material.dart';

import '../theme/nyan_spacing.dart';
import '../ui/components/components.dart';
import '../ui/nyan_app_keys.dart';

enum NyanSnackTone { info, success, error, skipped, loading }

class SnackBarUtils {
  static OverlayEntry? _currentEntry;
  // Kept alive for the full lifetime of the visible toast; nulled in onClosed.
  static NyanToastController? _activeController;

  /// Look and place of the toast; follows the latest caller.
  static final _host =
      ValueNotifier<({CapturedThemes themes, double clearance})?>(null);

  /// Prefer nearest Overlay ([Navigator.overlay]); avoid relying solely on
  /// root overlay lookups — those often resolve null under GoRouter shells,
  /// which silently swallowed notices before.
  static OverlayState? _resolveOverlay(BuildContext context) {
    OverlayState? fromNavigator(bool rootNavigator) {
      final nav = Navigator.maybeOf(context, rootNavigator: rootNavigator);
      return nav?.overlay;
    }

    return Overlay.maybeOf(context, rootOverlay: true) ??
        Overlay.maybeOf(context) ??
        fromNavigator(true) ??
        fromNavigator(false);
  }

  /// Height of the controls the visible toast stays above; 0 without one. The
  /// page fills the gap between the two, which would show cut-off text.
  static final ValueNotifier<double> clearance = ValueNotifier(0);

  /// A toast is up and not on its way out.
  static bool get isShowing => _activeController?.isDismissing == false;

  /// Triggers the exit animation on the active toast, if any.
  static void dismiss() {
    _activeController?.triggerDismiss();
  }

  static void show(
    BuildContext context,
    String message, {
    String? description,
    VoidCallback? onAction,
    String? actionLabel,
    VoidCallback? onActionTap,
    NyanSnackTone tone = NyanSnackTone.info,
    int maxLines = 2,

    /// Height of controls at the bottom that the toast must stay above.
    double bottomClearance = 0,
  }) {
    // The overlay is built under the app theme; the caller may be on a dark
    // reading canvas.
    _host.value = (
      themes: InheritedTheme.capture(from: context, to: null),
      clearance: bottomClearance,
    );
    // The button has done its work. What it runs may show a toast of its own.
    final onButton = onActionTap == null
        ? null
        : () {
            dismiss();
            onActionTap();
          };
    final NyanResponseStatus status;
    Duration duration;

    switch (tone) {
      case NyanSnackTone.success:
        status = NyanResponseStatus.success;
        duration = const Duration(milliseconds: 4000);
        break;
      case NyanSnackTone.error:
        status = NyanResponseStatus.error;
        duration = const Duration(milliseconds: 6000);
        break;
      case NyanSnackTone.skipped:
        status = NyanResponseStatus.skipped;
        duration = const Duration(milliseconds: 3500);
        break;
      case NyanSnackTone.loading:
        status = NyanResponseStatus.loading;
        // Long sentinel: replaced by the result toast when the operation ends.
        duration = const Duration(minutes: 5);
        break;
      case NyanSnackTone.info:
        status = NyanResponseStatus.info;
        duration = const Duration(milliseconds: 4000);
        break;
    }

    // Time to read the message and reach the button.
    const withAction = Duration(seconds: 6);
    if (actionLabel != null && duration < withAction) duration = withAction;

    final clippedLines = maxLines < 1 ? 1 : (maxLines > 2 ? 2 : maxLines);

    // If a toast is already visible, swap its content in-place so the card
    // container does not flash through an exit+entrance cycle.
    final active = _activeController;
    if (active != null && !active.isDismissing) {
      clearance.value = bottomClearance;
      active.replace(
        status: status,
        title: message,
        description: description,
        duration: duration,
        maxLines: clippedLines,
        actionLabel: actionLabel,
        onActionTap: onButton,
      );
      return;
    }

    // GoRouter's navigator owns the visible overlay.
    final navState = nyanRootNavigatorKey.currentState;
    final navCtx = nyanRootNavigatorKey.currentContext;
    OverlayState? overlay = navState?.overlay;
    MediaQueryData? mediaQuery =
        navCtx != null ? MediaQuery.maybeOf(navCtx) : null;
    overlay ??= _resolveOverlay(context);
    mediaQuery ??= MediaQuery.maybeOf(context);

    if (overlay != null && mediaQuery != null) {
      final controller = NyanToastController(
        status: status,
        title: message,
        description: description,
        duration: duration,
        maxLines: clippedLines,
        actionLabel: actionLabel,
        onActionTap: onButton,
      );
      _activeController = controller;
      clearance.value = bottomClearance;

      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (overlayContext) => TickerMode(
          enabled: true,
          child: ValueListenableBuilder(
            valueListenable: _host,
            builder: (context, host, _) => host!.themes.wrap(
              NyanResponseOverlay(
                controller: controller,
                // SafeArea in the overlay already covers the system insets.
                bottomOffset: NyanSpacing.space12 + host.clearance,
                onClosed: () {
                  controller.dispose();
                  if (_activeController == controller) {
                    _activeController = null;
                    clearance.value = 0;
                  }
                  if (_currentEntry == entry) _currentEntry = null;
                  if (entry.mounted) entry.remove();
                  onAction?.call();
                },
              ),
            ),
          ),
        ),
      );

      _currentEntry = entry;
      overlay.insert(entry);
      return;
    }

    final messenger = nyanScaffoldMessengerKey.currentState ??
        ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(message, maxLines: clippedLines),
          duration: duration,
          behavior: SnackBarBehavior.floating,
          action: actionLabel != null && onActionTap != null
              ? SnackBarAction(label: actionLabel, onPressed: onActionTap)
              : null,
        ),
      );
      onAction?.call();
      return;
    }

    debugPrint(
      'SnackBarUtils.show: no Overlay/MediaQuery or ScaffoldMessenger for '
      '"${message.replaceAll(RegExp(r'\s+'), ' ')}"',
    );
  }
}
