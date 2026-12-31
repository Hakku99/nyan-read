import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_search_field.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';
import '../../privacy/private_content_scope.dart';
import '../controllers/reader_controller.dart';
import '../reader_engine/text_search.dart';
import 'reader_chapter_summary.dart';

/// Searches the open book; pops with the tapped [ReaderSearchHit].
class ReaderSearchPage extends StatefulWidget {
  const ReaderSearchPage({
    super.key,
    required this.controller,
    required this.isPrivate,
    this.initialQuery = '',
    this.onQueryChanged,
  });

  final ReaderController controller;
  final bool isPrivate;
  final String initialQuery;
  final ValueChanged<String>? onQueryChanged;

  @override
  State<ReaderSearchPage> createState() => _ReaderSearchPageState();
}

class _ReaderSearchPageState extends State<ReaderSearchPage> {
  late final _input = TextEditingController(text: widget.initialQuery);
  final _focus = FocusNode();
  Timer? _debounce;
  StreamSubscription<List<ReaderSearchHit>>? _search;
  String _query = '';
  final _hits = <ReaderSearchHit>[];
  // Resolved as hits arrive, not per built row.
  final _chapters = <int?>[];
  bool _running = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _input.addListener(_onInput);
    if (widget.initialQuery.isEmpty) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _focus.requestFocus());
    } else {
      _start(widget.initialQuery.trim());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    unawaited(_search?.cancel());
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onInput() {
    final query = _input.text.trim();
    if (query == _query) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _start(query));
  }

  void _start(String query) {
    unawaited(_search?.cancel());
    _debounce?.cancel();
    widget.onQueryChanged?.call(query);
    setState(() {
      _query = query;
      _hits.clear();
      _chapters.clear();
      _failed = false;
      _running = query.isNotEmpty;
    });
    if (query.isEmpty) return;
    _search = widget.controller.search(query).listen(
      (batch) {
        if (batch.isEmpty) return;
        setState(() {
          _hits.addAll(batch);
          _chapters.addAll(batch.map((hit) => widget.controller.metaManager
              .chapterIndexFor(hit.position)));
        });
      },
      onError: (Object error) {
        // Never log the query: it is what the user reads (§2.2.4).
        debugPrint('Book search failed (${error.runtimeType})');
        setState(() {
          _running = false;
          _failed = true;
        });
      },
      onDone: () => setState(() => _running = false),
      cancelOnError: true,
    );
  }

  @override
  Widget build(BuildContext context) => PrivateContentScope(
        isPrivate: widget.isPrivate,
        child: Builder(builder: _buildPage),
      );

  Widget _buildPage(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(NyanSpacing.space8,
                  NyanSpacing.space12, NyanSpacing.space16, NyanSpacing.space8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    icon: Icon(NyanIcons.arrowLeft, color: nyan.textPrimary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: NyanSearchField(
                      controller: _input,
                      focusNode: _focus,
                      hint: loc.readerSearchHint,
                      onSubmitted: (text) => _start(text.trim()),
                    ),
                  ),
                ],
              ),
            ),
            if (_query.isNotEmpty) _buildStatus(loc),
            Expanded(
              child: ListView.builder(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: NyanSpacing.space24),
                itemCount: _hits.length,
                itemBuilder: (context, i) => _HitRow(
                  hit: _hits[i],
                  place: _place(loc, i),
                  onTap: () => Navigator.of(context).pop(_hits[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatus(AppLocalizations loc) {
    final nyan = context.nyanTheme;
    final empty = _hits.isEmpty && !_running;
    final text = _failed
        ? loc.readerSearchFailed
        : _hits.length >= kMaxSearchHits
            ? loc.readerSearchTooMany(kMaxSearchHits)
            : !empty
                ? loc.readerSearchCount(_hits.length)
                : widget.controller.book.format == 'pdf'
                    // A scanned book is pictures of text.
                    ? loc.readerSearchNonePdf
                    : loc.readerSearchNone;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: NyanSpacing.space20, vertical: NyanSpacing.space8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.label,
                color: nyan.textSecondary,
              ),
            ),
          ),
          if (_running)
            SizedBox.square(
              dimension: NyanSpacing.space16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(nyan.primary),
              ),
            ),
        ],
      ),
    );
  }

  String _place(AppLocalizations loc, int i) {
    final page = _hits[i].position.pageNumber;
    final chapter = _chapters[i];
    final chapters = widget.controller.chapters;
    final title = chapter == null ||
            chapter >= chapters.length ||
            chapters[chapter].isSynthetic
        ? null
        : readerChapterTitle(chapters[chapter], chapter, loc).trim();
    return [
      if (page != null) loc.pdfPageStart(page),
      if (title != null) title,
    ].join(' · ');
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow({required this.hit, required this.place, required this.onTap});

  final ReaderSearchHit hit;
  final String place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: NyanSpacing.space20, vertical: NyanSpacing.space12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: hit.before),
                  TextSpan(
                    text: hit.match,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: nyan.textPrimary,
                    ),
                  ),
                  TextSpan(text: hit.after),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.body,
                height: 1.5,
                // Quieter than the match, which would need more than weight.
                color: nyan.textSecondary,
              ),
            ),
            if (place.isNotEmpty) ...[
              const SizedBox(height: NyanSpacing.space4),
              Text(
                place,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.small,
                  color: nyan.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
