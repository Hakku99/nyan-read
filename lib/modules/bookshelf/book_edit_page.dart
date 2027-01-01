import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/book.dart';
import '../../core/theme/nyan_radius.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/ui/components/nyan_book_cover.dart';
import '../../core/ui/components/nyan_confirm_dialog.dart';
import '../../core/ui/components/nyan_primary_button.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../core/utils/book_cover_store.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../l10n/app_localizations.dart';
import '../privacy/private_content_scope.dart';
import 'bookshelf_view_model_provider.dart';
import 'widgets/book_page_header.dart';

/// Edits a book's title, author and cover. Pops with the saved [Book].
class BookEditPage extends ConsumerStatefulWidget {
  const BookEditPage({super.key, required this.book});

  final Book book;

  @override
  ConsumerState<BookEditPage> createState() => _BookEditPageState();
}

class _BookEditPageState extends ConsumerState<BookEditPage> {
  late final _title = TextEditingController(text: widget.book.title);
  late final _author =
      TextEditingController(text: widget.book.knownAuthor ?? '');
  late String? _cover = widget.book.coverPath;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    super.dispose();
  }

  bool get _isChanged =>
      _title.text.trim() != widget.book.title ||
      _author.text.trim() != (widget.book.knownAuthor ?? '') ||
      _cover != widget.book.coverPath;

  Future<void> _confirmDiscard(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final discard = await showNyanConfirmDialog(
      context,
      title: loc.discardChangesTitle,
      description: loc.discardChangesBody,
      confirmLabel: loc.discardChanges,
      cancelLabel: loc.keepEditing,
      tone: NyanConfirmTone.danger,
      plain: true,
    );
    if (discard == true && context.mounted) Navigator.of(context).pop();
  }

  void _showError(BuildContext context, String message) =>
      SnackBarUtils.show(context, message, tone: NyanSnackTone.error);

  Future<void> _pickCover(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked =
          await FilePicker.platform.pickFiles(type: FileType.image);
      final path = picked?.files.singleOrNull?.path;
      if (path == null) return;
      // Stored right away; if the page is left without saving, the next
      // launch sweeps the unused file.
      final name = await BookCoverStore.save(widget.book.id, path);
      if (mounted) setState(() => _cover = name);
    } catch (e) {
      debugPrint('Cover import failed (${e.runtimeType})');
      if (context.mounted) {
        _showError(context, AppLocalizations.of(context)!.bookCoverFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final title = _title.text.trim();
    if (title.isEmpty) {
      _showError(context, loc.bookTitleRequired);
      return;
    }
    setState(() => _busy = true);
    final edited = widget.book.copyWith(
      title: title,
      author: _author.text.trim(),
      coverPath: () => _cover,
    );
    try {
      await ref.read(bookshelfViewModelRpProvider).updateBookDetails(edited);
      if (context.mounted) Navigator.of(context).pop(edited);
    } catch (e) {
      debugPrint('Saving book details failed (${e.runtimeType})');
      if (!context.mounted) return;
      setState(() => _busy = false);
      _showError(context, loc.bookSaveFailed);
    }
  }

  Widget _field(
    BuildContext context,
    String label,
    TextEditingController controller, {
    TextInputAction action = TextInputAction.next,
  }) {
    final nyan = context.nyanTheme;
    OutlineInputBorder edge(BorderSide side) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(NyanRadius.cardNested),
          borderSide: side,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: NyanSpacing.space8,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: NyanTypography.uiFontFamily,
              fontSize: NyanTypography.label,
              fontWeight: FontWeight.w500,
              color: nyan.textPrimary,
            ),
          ),
        ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            textInputAction: action,
            maxLength: 200,
            style: TextStyle(
              fontFamily: NyanTypography.uiFontFamily,
              fontSize: NyanTypography.body,
              color: nyan.textPrimary,
            ),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: nyan.surface,
              enabledBorder: edge(BorderSide(color: nyan.divider)),
              focusedBorder:
                  edge(BorderSide(color: nyan.primaryDeep, width: 1.5)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PrivateContentScope(
        isPrivate: widget.book.isPrivate,
        child: Builder(builder: _buildPage),
      );

  Widget _buildPage(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: Listenable.merge([_title, _author]),
      builder: (context, child) => PopScope(
        canPop: !_isChanged,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_confirmDiscard(context));
        },
        child: child!,
      ),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              BookPageHeader(title: loc.editBook),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(NyanSpacing.space16,
                      NyanSpacing.space8, NyanSpacing.space16, NyanSpacing.space24),
                  children: [
                    Center(
                      child: SizedBox(
                        width: 132,
                        child: NyanBookCover(
                          book: widget.book.copyWith(coverPath: () => _cover),
                        ),
                      ),
                    ),
                    const SizedBox(height: NyanSpacing.space12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: NyanSpacing.space8,
                      runSpacing: NyanSpacing.space8,
                      children: [
                        for (final (label, onPressed) in [
                          (
                            loc.bookCoverChange,
                            () => unawaited(_pickCover(context)),
                          ),
                          if (_cover != null)
                            (
                              loc.bookCoverReset,
                              () => setState(() => _cover = null),
                            ),
                        ])
                          IntrinsicWidth(
                            child: NyanPrimaryButton(
                              label: label,
                              variant: NyanPrimaryButtonVariant.ghost,
                              onPressed: _busy ? null : onPressed,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: NyanSpacing.space16),
                    _field(context, loc.title, _title),
                    const SizedBox(height: NyanSpacing.space16),
                    _field(context, loc.author, _author,
                        action: TextInputAction.done),
                    const SizedBox(height: NyanSpacing.space24),
                    NyanPrimaryButton(
                      label: loc.save,
                      expanded: true,
                      onPressed: _busy ? null : () => unawaited(_save(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
