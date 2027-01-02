import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../core/models/highlight.dart';
import '../../core/theme/nyan_colors.dart';
import '../../core/ui/components/components.dart';
import '../../core/utils/export_file_sheet.dart';
import '../../core/utils/snackbar_utils.dart';
import '../reader/widgets/highlight_note_dialog.dart';
import '../reader/widgets/text_selection_menu.dart'
    show highlightColorLabel, parseHighlightColor;
import 'annotations_page.dart';
import 'book_annotations_provider.dart';
import 'notes_export.dart';
import 'undoable_removal.dart';

/// Page to view all highlights and notes for a book
class NotesListPage extends ConsumerStatefulWidget {
  final String bookId;
  final String bookTitle;
  final Function(int paragraphIndex)? onJumpToHighlight;

  const NotesListPage({
    super.key,
    required this.bookId,
    required this.bookTitle,
    this.onJumpToHighlight,
    this.isPdf = false,
  });

  /// PDF highlights are addressed by page, not by paragraph.
  final bool isPdf;

  @override
  ConsumerState<NotesListPage> createState() => _NotesListPageState();
}

class _NotesListPageState extends ConsumerState<NotesListPage>
    with UndoableRemoval<Highlight, NotesListPage> {
  List<Highlight> _highlights = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  AppLocalizations get _loc => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _loadHighlights();
  }

  Future<void> _loadHighlights() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final highlights =
          await ref.read(bookAnnotationsRpProvider).loadHighlights(widget.bookId);
      if (!mounted) {
        return;
      }

      setState(() {
        _highlights = highlights;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[NotesListPage] Failed to load highlights: ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  @override
  List<Highlight> get removableItems => _highlights;

  @override
  String idOf(Highlight item) => item.id;

  @override
  Future<void> deleteItem(Highlight item) =>
      ref.read(bookAnnotationsRpProvider).deleteHighlight(item.id);

  @override
  Future<void> restoreItem(Highlight item) =>
      ref.read(bookAnnotationsRpProvider).restoreHighlight(item);

  @override
  String removedMessage(int count) => _loc.highlightsRemoved(count);

  @override
  String get deleteFailedMessage => _loc.failedToDeleteHighlight;

  Future<void> _editNote(Highlight highlight) async {
    await showHighlightNoteDialog(
      context,
      highlight: highlight,
      onSave: (note, colorCode) async {
        // The dialog does not await onSave, so a throw here would be an
        // unhandled async error and the user would never learn the save failed.
        try {
          await ref.read(bookAnnotationsRpProvider).updateHighlight(
                highlight.id,
                note: note,
                colorCode: colorCode,
              );
        } catch (e) {
          debugPrint('[NotesListPage] Failed to save note: ${e.runtimeType}');
          if (mounted) {
            SnackBarUtils.show(
              context,
              _loc.failedToSaveNote,
              tone: NyanSnackTone.error,
            );
          }
          return;
        }
        if (mounted) await _loadHighlights();
      },
      // The dialog has asked already.
      onDelete: () => removeItem(highlight, undoable: false),
    );
  }

  String _placeOf(Highlight highlight) {
    final place = highlight.paragraphIndex + 1;
    return widget.isPdf ? _loc.pdfPageStart(place) : _loc.paragraphIndex(place);
  }

  Future<void> _export() async {
    final loc = _loc;
    final format = await showNyanOptionSheet<NotesFormat>(
      context: context,
      title: loc.exportNotes,
      subtitle: loc.exportNotesSubtitle,
      options: [
        NyanOptionItem(
          value: NotesFormat.markdown,
          label: loc.exportNotesMarkdown,
          hint: loc.exportNotesMarkdownHint,
          icon: NyanIcons.editNote,
        ),
        NyanOptionItem(
          value: NotesFormat.text,
          label: loc.exportNotesText,
          hint: loc.exportNotesTextHint,
          icon: NyanIcons.file,
        ),
      ],
    );
    if (format == null || !mounted) return;
    try {
      final path = await ref.read(bookAnnotationsRpProvider).writeExport(
            notesFileName(widget.bookTitle, format),
            formatNotes(
              bookTitle: widget.bookTitle,
              highlights: _highlights,
              format: format,
              noteLabel: loc.exportNoteLabel,
              placeOf: _placeOf,
            ),
          );
      if (!mounted) return;
      await showExportFileSheet(
        context,
        path: path,
        mimeType: format.mimeType,
        title: loc.exportNotes,
        subtitle: loc.exportNotesDestination,
      );
    } catch (e) {
      debugPrint('[NotesListPage] Export failed: ${e.runtimeType}');
      if (!mounted) return;
      SnackBarUtils.show(context, loc.exportFailed,
          tone: NyanSnackTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = _loc;
    final canJump = widget.onJumpToHighlight != null;
    return PopScope<Object?>(
      onPopInvokedWithResult: onPagePopped,
      child: AnnotationsPage<Highlight>(
        title: loc.highlightsAndNotes,
        countLabel: loc.highlightsCount(_highlights.length),
        bookTitle: widget.bookTitle,
        items: _highlights,
        isLoading: _isLoading,
        errorTitle: _loadFailed ? loc.failedToLoadHighlights : null,
        onRetry: _loadHighlights,
        emptyIcon: NyanIcons.highlighterCircle,
        emptyTitle: loc.notesEmptyTitle,
        emptyDescription: loc.notesEmptyDescription,
        emptyHint: loc.notesEmptyHint,
        hint: canJump
            ? loc.notesContextDescription
            : loc.notesContextDescriptionEdit,
        idOf: idOf,
        createdAtOf: (highlight) => highlight.createdAt,
        onDelete: removeItem,
        cardOf: (highlight) => NyanExcerptCard(
          label: _placeOf(highlight),
          excerpt: highlight.selectedText,
          penColor: _penOnCard(highlight.colorCode),
          penLabel: highlightColorLabel(loc, highlight.colorCode),
          note: highlight.note,
          noteLabel: loc.noteTagLabel,
          // Opened from the book's details there is no text to go back to.
          onTap: canJump
              ? () => Navigator.pop(context, highlight)
              : () => _editNote(highlight),
          onEdit: () => _editNote(highlight),
          editLabel: loc.editNote,
        ),
        action: NyanSquareActionButton(
          onPressed: _export,
          icon: NyanIcons.exportData,
          tooltip: loc.exportNotes,
        ),
      ),
    );
  }

  /// Yellow is too light to be seen as a thin bar on paper.
  Color _penOnCard(String colorCode) => colorCode == HighlightColors.yellow
      ? NyanColors.highlightInkYellow
      : parseHighlightColor(colorCode);
}
