import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/book.dart';
import '../../core/services/bookshelf_preferences_service.dart';
import '../../core/services/riverpod_providers.dart';
import '../../core/theme/nyan_radius.dart';
import '../../core/theme/theme_presets.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import 'widgets/book_list_row.dart';
import '../../core/ui/components/nyan_book_grid_card.dart';
import '../../core/ui/components/nyan_empty_state.dart';
import '../../core/ui/components/nyan_floating.dart';
import '../../core/ui/components/nyan_search_field.dart';
import '../../core/ui/components/nyan_square_action_button.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../l10n/app_localizations.dart';
import 'bookshelf_view_model.dart';
import 'bookshelf_view_model_provider.dart';
import '../privacy/private_content_scope.dart';

// ponytail: search is pure in-memory filter; no new DB query or provider.

class BookSearchPage extends ConsumerStatefulWidget {
  const BookSearchPage({super.key, required this.isPrivate});

  /// Which shelf the user was on — searches that shelf's books.
  final bool isPrivate;

  @override
  ConsumerState<BookSearchPage> createState() => _BookSearchPageState();
}

class _BookSearchPageState extends ConsumerState<BookSearchPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  // Local view toggle: default to the shelf's current viewMode.
  late ViewMode _resultView;
  // Live query driven by controller; no debounce (in-memory list).
  String _query = '';
  // Filtered off the build path (§3.4): recomputed when the query changes or
  // the shelf replaces its book list (reload after reading, import, delete).
  List<Book> _results = const [];
  late final BookshelfViewModel _shelf;
  List<Book>? _filteredFrom;

  @override
  void initState() {
    super.initState();
    _resultView = ref.read(bookshelfPreferencesRpProvider).viewMode;
    _shelf = ref.read(bookshelfViewModelRpProvider)..addListener(_onShelfChanged);
    _controller.addListener(() {
      final q = _controller.text;
      if (q == _query) return;
      setState(() {
        _query = q;
        _results = _filteredBooks();
      });
    });
    // Auto-focus so the keyboard appears immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  // The view model also notifies for selection mode, sorting and the like;
  // only a replaced list can change the results.
  void _onShelfChanged() {
    if (identical(_shelfBooks, _filteredFrom)) return;
    setState(() => _results = _filteredBooks());
  }

  List<Book> get _shelfBooks =>
      widget.isPrivate ? _shelf.privateBooks : _shelf.publicBooks;

  @override
  void dispose() {
    _shelf.removeListener(_onShelfChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<Book> _filteredBooks() {
    final books = _filteredFrom = _shelfBooks;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return books
        .where((b) =>
            b.title.toLowerCase().contains(q) ||
            (b.knownAuthor ?? '').toLowerCase().contains(q))
        .toList(growable: false);
  }

  Future<void> _submitSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    // The recent-searches list is global and shown on the public shelf, so a
    // private-shelf query (usually a private title) must never be stored.
    if (!widget.isPrivate) {
      await ref.read(bookshelfPreferencesRpProvider).addRecentSearch(trimmed);
    }
    setState(() {}); // Refresh recent list if user clears field after submit.
  }

  void _fillRecent(String term) {
    _controller.value = TextEditingValue(
      text: term,
      selection: TextSelection.collapsed(offset: term.length),
    );
  }

  @override
  Widget build(BuildContext context) => NyanPaperPage(
        child: PrivateContentScope(
          isPrivate: widget.isPrivate,
          child: Builder(builder: _buildPage),
        ),
      );

  Widget _buildPage(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final bottom =
        NyanSpacing.space24 + MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(NyanSpacing.space4,
                  NyanSpacing.space8, NyanSpacing.space16, NyanSpacing.space8),
              child: Row(
                spacing: NyanSpacing.space4,
                children: [
                  NyanSquareActionButton(
                    icon: NyanIcons.back,
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: NyanSearchField(
                      controller: _controller,
                      focusNode: _focusNode,
                      hint: loc.searchHint,
                      onSubmitted: _submitSearch,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _query.trim().isEmpty
                  ? ListView(
                      padding: EdgeInsets.fromLTRB(
                          NyanSpacing.space16, 0, NyanSpacing.space16, bottom),
                      children: _buildIdle(loc, nyan),
                    )
                  : _results.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            child: NyanEmptyState(
                              iconData: NyanIcons.search,
                              title: loc.searchNoMatchTitle(_query.trim()),
                              description: loc.searchNoMatchSubtitle,
                            ),
                          ),
                        )
                      : _buildResults(context, loc, nyan, bottom),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _small(NyanTheme nyan) => TextStyle(
        fontFamily: NyanTypography.uiFontFamily,
        fontSize: NyanTypography.small,
        height: 1.4,
        color: nyan.textSecondary,
      );

  /// Before anything is typed: the recent searches.
  List<Widget> _buildIdle(AppLocalizations loc, NyanTheme nyan) {
    // The recents list is the public shelf's; showing it here would imply
    // private queries are remembered and expose the public ones behind the PIN.
    if (widget.isPrivate) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: NyanSpacing.space8),
          child: Text(loc.searchPrivateNotSaved, style: _small(nyan)),
        ),
      ];
    }
    final prefs = ref.read(bookshelfPreferencesRpProvider);
    final recents = prefs.recentSearches;
    if (recents.isEmpty) return const [];
    return [
      Row(
        children: [
          Expanded(child: Text(loc.searchRecent, style: _small(nyan))),
          TextButton(
            onPressed: () async {
              await prefs.clearRecentSearches();
              if (mounted) setState(() {});
            },
            style: TextButton.styleFrom(
              foregroundColor: nyan.textPrimary,
              minimumSize: const Size.square(NyanSpacing.minTapTarget),
              textStyle: _small(nyan).copyWith(fontWeight: FontWeight.w500),
            ),
            child: Text(loc.searchClear),
          ),
        ],
      ),
      for (final term in recents)
        InkWell(
          onTap: () => _fillRecent(term),
          borderRadius: BorderRadius.circular(NyanRadius.paperControl),
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: NyanSpacing.minTapTarget),
            child: Row(
              spacing: NyanSpacing.space12,
              children: [
                Icon(NyanIcons.clockCounterClockwise,
                    size: 20, color: nyan.textSecondary),
                Expanded(
                  child: Text(
                    term,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.body,
                      height: 1.3,
                      color: nyan.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  Widget _buildResults(BuildContext context, AppLocalizations loc,
      NyanTheme nyan, double bottom) {
    final isGrid = _resultView == ViewMode.grid;
    void open(Book book) => context.push('/reader/${book.id}');

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              NyanSpacing.space16, 0, NyanSpacing.space12, NyanSpacing.space8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    loc.searchResultCount(_results.length, _query.trim()),
                    style: _small(nyan),
                  ),
                ),
                for (final (mode, icon, label) in [
                  (ViewMode.list, NyanIcons.viewRows, loc.listView),
                  (ViewMode.grid, NyanIcons.viewGrid, loc.gridView),
                ])
                  NyanSquareActionButton(
                    icon: icon,
                    tooltip: label,
                    isActive: _resultView == mode,
                    onPressed: () => setState(() => _resultView = mode),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
              NyanSpacing.space16, 0, NyanSpacing.space16, bottom),
          sliver: isGrid
              ? SliverGrid.builder(
                  gridDelegate: NyanBookGridCard.gridDelegate(context),
                  itemCount: _results.length,
                  itemBuilder: (_, index) => NyanBookGridCard(
                    book: _results[index],
                    isSourceMissing: _shelf.isSourceMissing(_results[index]),
                    missingLabel: loc.fileNotFound,
                    onTap: () => open(_results[index]),
                  ),
                )
              : DecoratedSliver(
                  decoration: bookListDecoration(context),
                  sliver: SliverList.builder(
                    itemCount: _results.length,
                    itemBuilder: (_, index) => BookListRow(
                      book: _results[index],
                      isSourceMissing: _shelf.isSourceMissing(_results[index]),
                      showDivider: index > 0,
                      onTap: () => open(_results[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
