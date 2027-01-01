import 'package:flutter/material.dart';

import '../../core/utils/snackbar_utils.dart';
import '../../l10n/app_localizations.dart';

/// Takes items off a list page at once and offers the way back (§4.1.7).
///
/// Removals made while the message is still showing share one undo; a second
/// swipe would otherwise replace the message and lose the first item for good.
mixin UndoableRemoval<T, W extends StatefulWidget> on State<W> {
  /// The list on screen; changed in place.
  List<T> get removableItems;
  String idOf(T item);
  Future<void> deleteItem(T item);
  Future<void> restoreItem(T item);
  String removedMessage(int count);
  String get deleteFailedMessage;

  /// What one tap on Undo brings back, oldest removal first.
  final List<({int index, T item})> _removed = [];
  bool _left = false;

  /// For the page's PopScope. The reader reloads its marks as this page
  /// closes, so an undo after that would not show on the page.
  void onPagePopped(bool didPop, Object? result) {
    if (!didPop) return;
    _left = true;
    if (_removed.isNotEmpty) SnackBarUtils.dismiss();
  }

  /// [undoable] is false where the user has already confirmed.
  Future<void> removeItem(T item, {bool undoable = true}) async {
    final index = removableItems.indexWhere((i) => idOf(i) == idOf(item));
    if (index == -1) return;
    final removed = (index: index, item: removableItems[index]);
    setState(() => removableItems.removeAt(index));

    try {
      await deleteItem(removed.item);
    } catch (e) {
      debugPrint('[UndoableRemoval] Delete failed: ${e.runtimeType}');
      // The swiped card must leave the tree first, or it comes back swiped.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _putBack([removed]);
      SnackBarUtils.show(context, deleteFailedMessage,
          tone: NyanSnackTone.error);
      return;
    }
    if (!undoable || !mounted || _left) return;
    if (!SnackBarUtils.isShowing) _removed.clear();
    _removed.add(removed);
    SnackBarUtils.show(
      context,
      removedMessage(_removed.length),
      actionLabel: AppLocalizations.of(context)!.undo,
      onActionTap: _undo,
    );
  }

  Future<void> _undo() async {
    // The button stays tappable while the message fades out.
    if (!mounted || _left || _removed.isEmpty) return;
    final batch = [..._removed];
    _removed.clear();
    try {
      // Writing a row twice is harmless, so a retry can repeat the batch.
      for (final removed in batch) {
        await restoreItem(removed.item);
      }
    } catch (e) {
      debugPrint('[UndoableRemoval] Undo failed: ${e.runtimeType}');
      if (!mounted || _left) return;
      _removed.insertAll(0, batch);
      final loc = AppLocalizations.of(context)!;
      SnackBarUtils.show(
        context,
        loc.undoFailed,
        tone: NyanSnackTone.error,
        actionLabel: loc.undo,
        onActionTap: _undo,
      );
      return;
    }
    if (mounted) _putBack(batch);
  }

  /// Newest first, so that each index fits the list it was taken from.
  void _putBack(List<({int index, T item})> batch) => setState(() {
        for (final (:index, :item) in batch.reversed) {
          removableItems.insert(index.clamp(0, removableItems.length), item);
        }
      });
}
