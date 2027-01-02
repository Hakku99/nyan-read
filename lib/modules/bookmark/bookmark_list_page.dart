import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../core/ui/components/components.dart';
import '../notes/annotations_page.dart';
import '../notes/book_annotations_provider.dart';
import '../notes/undoable_removal.dart';

class BookmarkListPage extends ConsumerStatefulWidget {
  final String bookId;
  final String bookTitle;

  const BookmarkListPage({
    super.key,
    required this.bookId,
    required this.bookTitle,
  });

  @override
  ConsumerState<BookmarkListPage> createState() => _BookmarkListPageState();
}

class _BookmarkListPageState extends ConsumerState<BookmarkListPage>
    with UndoableRemoval<Map<String, dynamic>, BookmarkListPage> {
  List<Map<String, dynamic>> _bookmarks = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  AppLocalizations get _loc => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      // Rows come back copied, in display order, with `index` already set.
      final bookmarks =
          await ref.read(bookAnnotationsRpProvider).loadBookmarks(widget.bookId);
      if (!mounted) {
        return;
      }

      setState(() {
        _bookmarks = bookmarks;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[BookmarkListPage] Failed to load bookmarks: ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  @override
  List<Map<String, dynamic>> get removableItems => _bookmarks;

  @override
  String idOf(Map<String, dynamic> item) => item['id'] as String;

  @override
  Future<void> deleteItem(Map<String, dynamic> item) =>
      ref.read(bookAnnotationsRpProvider).deleteBookmark(idOf(item));

  @override
  Future<void> restoreItem(Map<String, dynamic> item) =>
      ref.read(bookAnnotationsRpProvider).restoreBookmark(item);

  @override
  String removedMessage(int count) => _loc.bookmarksRemoved(count);

  @override
  String get deleteFailedMessage => _loc.failedToDeleteBookmark;

  @override
  Widget build(BuildContext context) {
    final loc = _loc;
    return PopScope<Object?>(
      onPopInvokedWithResult: onPagePopped,
      child: AnnotationsPage<Map<String, dynamic>>(
        title: loc.bookmarks,
        countLabel: loc.bookmarksSavedCount(_bookmarks.length),
        bookTitle: widget.bookTitle,
        items: _bookmarks,
        isLoading: _isLoading,
        errorTitle: _loadFailed ? loc.failedToLoadBookmarks : null,
        onRetry: _loadBookmarks,
        emptyIcon: NyanIcons.bookmark,
        emptyTitle: loc.noBookmarksYet,
        emptyDescription: loc.bookmarkEmptyDescription,
        emptyHint: loc.bookmarkEmptyHint,
        hint: loc.bookmarkContextDescription,
        idOf: idOf,
        createdAtOf: (bookmark) => switch (bookmark['created_at']) {
          final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
          _ => null,
        },
        onDelete: removeItem,
        cardOf: _buildCard,
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> bookmark) {
    final label = _loc.bookmarkName(bookmark['index'] as int);
    final snippet = (bookmark['content_snippet'] ?? '').toString().trim();
    final note = (bookmark['note'] ?? '').toString().trim();
    return NyanExcerptCard(
      label: label,
      excerpt: snippet.isNotEmpty ? snippet : (note.isNotEmpty ? note : label),
      note: snippet.isNotEmpty && note != snippet ? note : null,
      noteLabel: _loc.noteTagLabel,
      onTap: () => Navigator.pop(context, bookmark),
    );
  }
}
