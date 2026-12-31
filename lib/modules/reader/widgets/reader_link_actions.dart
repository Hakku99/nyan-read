import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_confirm_dialog.dart';
import '../../../core/ui/components/nyan_one_paper_sheet.dart';
import '../../../core/ui/components/nyan_primary_button.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_sheet.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../l10n/app_localizations.dart';
import '../controllers/reader_controller.dart';
import '../reader_engine/inline_run.dart';
import '../reader_engine/reader_engine.dart';

/// Follows a link tapped in the book: a note opens in place, a link inside the
/// book jumps and offers the way back, a web address asks before leaving.
Future<void> followReaderLink(
    BuildContext context, ReaderController controller, ReaderLink link) async {
  final target = link.paragraphIndex;
  if (target == null) return _openExternal(context, link.url!);
  if (link.isNote) {
    final engine = controller.engine.textCapability;
    final note = [
      for (var i = target; i < link.noteEnd!; i++)
        engine?.getParagraphText(i) ?? ''
    ].where((text) => text.isNotEmpty).join('\n');
    if (note.isNotEmpty) {
      final go = await showNyanSheet<bool>(
          context: context, builder: (_) => _NoteSheet(note: note));
      if (go != true || !context.mounted) return;
    }
  }
  await jumpWithReturn(
      context, controller, ReadingPosition(paragraphIndex: target));
}

/// Jumps to [target] and offers to return to [origin], by default where the
/// reader was.
Future<void> jumpWithReturn(BuildContext context, ReaderController controller,
    ReadingPosition target,
    {ReadingPosition? origin,
    double bottomClearance = 0,
    VoidCallback? onReturn}) async {
  origin ??= controller.currentPosition;
  await controller.jumpToPosition(target);
  final back = origin;
  if (back == null || !context.mounted) return;
  final loc = AppLocalizations.of(context)!;
  SnackBarUtils.show(
    context,
    loc.readerJumped,
    actionLabel: loc.readerJumpBack,
    bottomClearance: bottomClearance,
    onActionTap: () {
      // The toast can outlive the reader.
      if (!context.mounted) return;
      onReturn?.call();
      unawaited(controller.jumpToPosition(back));
    },
  );
}

Future<void> _openExternal(BuildContext context, String url) async {
  final loc = AppLocalizations.of(context)!;
  final open = await showNyanConfirmDialog(
    context,
    title: loc.readerOpenLinkTitle,
    // The whole address: the link text in the book can say anything.
    description: url,
    confirmLabel: loc.readerOpenLink,
    cancelLabel: loc.cancel,
  );
  if (open != true) return;
  var opened = false;
  try {
    opened =
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Opening a book link failed (${e.runtimeType})');
  }
  if (!opened && context.mounted) {
    SnackBarUtils.show(context, loc.readerOpenLinkFailed,
        tone: NyanSnackTone.error);
  }
}

class _NoteSheet extends StatelessWidget {
  const _NoteSheet({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return NyanOnePaperSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NyanSpacing.space20,
            NyanSpacing.space12, NyanSpacing.space20, NyanSpacing.space20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: SingleChildScrollView(
                child: SelectableText(
                  note,
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    fontSize: NyanTypography.body,
                    height: 1.6,
                    color: nyan.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: NyanSpacing.space16),
            NyanPrimaryButton(
              label: AppLocalizations.of(context)!.readerGoToNote,
              variant: NyanPrimaryButtonVariant.ghost,
              icon: const Icon(NyanIcons.arrowUpRight, size: 17),
              expanded: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}
