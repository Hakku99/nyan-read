import 'package:flutter/material.dart';
import 'package:nyan_read/core/theme/nyan_radius.dart';
import 'package:nyan_read/core/theme/nyan_shadows.dart';
import 'package:nyan_read/core/theme/nyan_spacing.dart';
import 'package:nyan_read/core/theme/nyan_typography.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/core/ui/nyan_theme_context.dart';
import 'package:nyan_read/core/utils/chapter_heading_display.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../core/ui/components/nyan_primary_button.dart';
import '../../../core/ui/components/segmented_tab_control.dart';
import '../reader_engine/reader_engine.dart';
import 'reader_chapter_summary.dart';

enum _TocSortOrder { asc, desc }

/// The dock's handle and title, plus the sort bar and the gaps.
const double _kTocSheetChromeHeight = 150;

class ChapterListWidget extends StatefulWidget {
  final List<ReaderChapter> chapters;
  final int? currentChapterIndex;

  /// Room for the whole sheet, the host's title included.
  final double maxSheetHeight;

  final void Function(int index, ChapterLocator locator) onChapterTap;

  const ChapterListWidget({
    super.key,
    required this.chapters,
    this.currentChapterIndex,
    required this.maxSheetHeight,
    required this.onChapterTap,
  });

  @override
  State<ChapterListWidget> createState() => _ChapterListWidgetState();
}

class _ChapterListWidgetState extends State<ChapterListWidget> {
  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  _TocSortOrder _sortOrder = _TocSortOrder.asc;
  bool _showJumpToCurrent = false;

  List<_ChapterEntry> get _visibleEntries {
    final loc = AppLocalizations.of(context)!;
    final entries = <_ChapterEntry>[];
    for (int i = 0; i < widget.chapters.length; i++) {
      final chapter = widget.chapters[i];
      final chapterIndex = chapter.index ?? i;
      final rawTitle = readerChapterTitle(chapter, i, loc);
      final candidate = _ChapterEntry(
        sourceIndex: i,
        chapterIndex: chapterIndex,
        chapter: chapter,
        title: normalizeChapterHeadingForDisplay(rawTitle),
        isCurrent: widget.currentChapterIndex == chapterIndex,
      );

      if (entries.isNotEmpty &&
          _isLikelyDuplicateChapter(entries.last.title, candidate.title)) {
        final preferred = _pickRicherTitle(entries.last, candidate);
        entries[entries.length - 1] = preferred;
      } else {
        entries.add(candidate);
      }
    }
    if (_sortOrder == _TocSortOrder.desc) {
      return entries.reversed.toList(growable: false);
    }
    return entries;
  }

  bool _isLikelyDuplicateChapter(String a, String b) {
    final aNo = extractChapterOrdinalFromHeading(a);
    final bNo = extractChapterOrdinalFromHeading(b);
    if (aNo == null || bNo == null || aNo != bNo) {
      return false;
    }
    return isGenericNumericChapterTitle(a) || isGenericNumericChapterTitle(b);
  }

  _ChapterEntry _pickRicherTitle(_ChapterEntry a, _ChapterEntry b) {
    final aGeneric = isGenericNumericChapterTitle(a.title);
    final bGeneric = isGenericNumericChapterTitle(b.title);
    if (aGeneric != bGeneric) {
      return aGeneric ? b : a;
    }
    return a.title.length >= b.title.length ? a : b;
  }

  @override
  void initState() {
    super.initState();
    _itemPositionsListener.itemPositions
        .addListener(_handleItemPositionsChanged);
    if (widget.currentChapterIndex != null &&
        widget.currentChapterIndex! >= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _jumpToCurrentChapter(animated: false);
      });
    }
  }

  @override
  void dispose() {
    _itemPositionsListener.itemPositions
        .removeListener(_handleItemPositionsChanged);
    super.dispose();
  }

  void _handleItemPositionsChanged() {
    final currentChapterIndex = widget.currentChapterIndex;
    if (currentChapterIndex == null) return;
    final entries = _visibleEntries;
    if (entries.isEmpty) return;
    final currentVisibleIndex =
        entries.indexWhere((item) => item.chapterIndex == currentChapterIndex);
    final visiblePositions = _itemPositionsListener.itemPositions.value
        .where((item) => item.itemLeadingEdge < 1 && item.itemTrailingEdge > 0)
        .map((item) => item.index)
        .toSet();
    final shouldShow = currentVisibleIndex == -1 ||
        !visiblePositions.contains(currentVisibleIndex);
    if (_showJumpToCurrent != shouldShow) {
      setState(() {
        _showJumpToCurrent = shouldShow;
      });
    }
  }

  void _jumpToCurrentChapter({required bool animated}) {
    if (!_itemScrollController.isAttached ||
        widget.currentChapterIndex == null) {
      return;
    }
    final index = _visibleEntries.indexWhere(
      (item) => item.chapterIndex == widget.currentChapterIndex,
    );
    if (index < 0) return;
    if (animated) {
      _itemScrollController.scrollTo(
        index: index,
        alignment: 0.1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      _itemScrollController.jumpTo(index: index, alignment: 0.1);
    }
  }

  Widget _buildListStack({
    required AppLocalizations loc,
    required List<_ChapterEntry> entries,
  }) {
    if (entries.isEmpty) {
      return _EmptyChapterState(label: loc.noChaptersDetected);
    }
    return Stack(
      children: [
        ScrollablePositionedList.builder(
          itemCount: entries.length,
          itemScrollController: _itemScrollController,
          itemPositionsListener: _itemPositionsListener,
          padding: EdgeInsets.only(
            top: NyanSpacing.space4,
            bottom: NyanSpacing.space16 +
                (_showJumpToCurrent ? NyanSpacing.space32 : 0),
          ),
          itemBuilder: (context, index) {
            final item = entries[index];
            return ChapterListItem(
              title: item.title,
              indexLabel: '${item.sourceIndex + 1}',
              isCurrent: item.isCurrent,
              onTap: () =>
                  widget.onChapterTap(item.sourceIndex, item.chapter.locator),
            );
          },
        ),
        if (_showJumpToCurrent)
          Positioned(
            right: 0,
            bottom: 10,
            child: _JumpToCurrentButton(
              label: loc.jumpToCurrentChapter,
              onPressed: () => _jumpToCurrentChapter(animated: true),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    // The dock leaves the height open; the list needs one to build lazily.
    final listHeight = (widget.maxSheetHeight - _kTocSheetChromeHeight)
        .clamp(120.0, widget.maxSheetHeight);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedTabControl(
          tabs: [
            SegmentedTab(label: loc.sortOrderAsc),
            SegmentedTab(label: loc.sortOrderDesc),
          ],
          selectedIndex: _sortOrder == _TocSortOrder.asc ? 0 : 1,
          onTabChanged: (index) => setState(() =>
              _sortOrder = index == 0 ? _TocSortOrder.asc : _TocSortOrder.desc),
          labelLineHeight: 1.15,
        ),
        const SizedBox(height: NyanSpacing.space12),
        SizedBox(
          height: listHeight,
          child: _buildListStack(loc: loc, entries: _visibleEntries),
        ),
      ],
    );
  }
}

class _ChapterEntry {
  final int sourceIndex;
  final int chapterIndex;
  final ReaderChapter chapter;
  final String title;
  final bool isCurrent;

  const _ChapterEntry({
    required this.sourceIndex,
    required this.chapterIndex,
    required this.chapter,
    required this.title,
    required this.isCurrent,
  });
}

class _EmptyChapterState extends StatelessWidget {
  final String label;

  const _EmptyChapterState({required this.label});

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NyanSpacing.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              NyanIcons.book,
              size: 42,
              color: nyan.textSecondary,
            ),
            const SizedBox(height: NyanSpacing.space12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.label,
                color: nyan.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChapterListItem extends StatelessWidget {
  final String title;
  final String indexLabel;
  final bool isCurrent;
  final VoidCallback onTap;

  const ChapterListItem({
    super.key,
    required this.title,
    required this.indexLabel,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final color = isCurrent ? nyan.primaryDeep : nyan.textPrimary;
    final radius = BorderRadius.circular(NyanRadius.paperControl);

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isCurrent,
        child: Material(
          color: nyan.primary.withValues(alpha: isCurrent ? 0.12 : 0),
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(
                horizontal: NyanSpacing.space12,
                vertical: NyanSpacing.space8,
              ),
              child: Row(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 28),
                    child: Text(
                      indexLabel,
                      style: TextStyle(
                        fontFamily: NyanTypography.monoFontFamily,
                        fontSize: NyanTypography.small,
                        fontWeight: FontWeight.w500,
                        color: isCurrent ? nyan.primaryDeep : nyan.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: NyanSpacing.space8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: NyanTypography.uiFontFamily,
                        fontSize: NyanTypography.row,
                        height: 1.35,
                        fontWeight:
                            isCurrent ? FontWeight.w600 : FontWeight.w400,
                        color: color,
                      ),
                    ),
                  ),
                  if (isCurrent) ...[
                    const SizedBox(width: NyanSpacing.space8),
                    Icon(NyanIcons.playFilled, color: color, size: 16),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating "Jump to current" button at the end of the list's corner.
class _JumpToCurrentButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _JumpToCurrentButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(NyanRadius.paperControl),
        boxShadow: NyanShadows.lightCard(nyan),
      ),
      child: NyanPrimaryButton(
        label: label,
        icon: const Icon(NyanIcons.jumpToCurrent),
        onPressed: onPressed,
      ),
    );
  }
}
