import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../l10n/app_localizations.dart';
import '../ui/components/nyan_option_sheet.dart';
import '../ui/nyan_icons.dart';
import 'snackbar_utils.dart';

/// Asks where the exported file at [path] should go: a place on the device or
/// another app. [path] is a temporary file; what is not deleted here goes with
/// the next launch's cache cleanup.
Future<void> showExportFileSheet(
  BuildContext context, {
  required String path,
  required String mimeType,
  required String title,
  required String subtitle,
  String? fileName,
}) {
  final loc = AppLocalizations.of(context)!;
  return showNyanOptionSheet<String>(
    context: context,
    title: title,
    subtitle: subtitle,
    isActionSheet: true,
    options: [
      NyanOptionItem(
        value: 'save',
        label: loc.saveToDevice,
        hint: loc.saveToDeviceSubtitle,
        icon: NyanIcons.download,
        action: () => unawaited(_run(context, () async {
          if (!await _save(path, fileName ?? p.basename(path), loc)) return;
          if (!context.mounted) return;
          SnackBarUtils.show(context, loc.exportSaved,
              tone: NyanSnackTone.success);
        })),
      ),
      NyanOptionItem(
        value: 'share',
        label: loc.shareVia,
        hint: loc.shareViaSubtitle,
        icon: NyanIcons.share,
        action: () => unawaited(_run(
          context,
          () => SharePlus.instance.share(ShareParams(
            files: [XFile(path, mimeType: mimeType)],
            subject: title,
          )),
        )),
      ),
    ],
  );
}

Future<void> _run(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    debugPrint('Export failed (${e.runtimeType})');
    if (!context.mounted) return;
    SnackBarUtils.show(
        context, AppLocalizations.of(context)!.exportFailed(e.toString()),
        tone: NyanSnackTone.error);
  }
}

/// False when the user cancelled.
Future<bool> _save(String path, String fileName, AppLocalizations loc) async {
  final file = File(path);
  try {
    return await FilePicker.platform.saveFile(
          dialogTitle: loc.saveToDevice,
          fileName: fileName,
          bytes: await file.readAsBytes(),
        ) !=
        null;
  } finally {
    // The saved copy is independent; don't leave plaintext notes in cache.
    try {
      await file.delete();
    } catch (e) {
      debugPrint('Export temp cleanup failed: ${e.runtimeType}');
    }
  }
}
