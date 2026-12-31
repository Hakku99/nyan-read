import 'dart:convert';
import 'inline_run.dart';
import 'page_turn_request.dart';
import 'text_search.dart';

import 'package:flutter/material.dart';

import '../../../core/models/highlight.dart';
import '../../../core/services/reader_preferences_service.dart';
import '../../../core/theme/nyan_typography.dart';

class ReadingPosition {
  final int? paragraphIndex;
  final double? paragraphLeadingEdge;
  final double? paragraphTrailingEdge;

  /// UTF-16 offset in the exact rendered paragraph; version 1 anchors a line.
  final int? textOffset;
  final double? textViewportOffset;
  final String? layoutIdentity;
  final int? anchorVersion;
  final int? pageNumber;
  final String? cfi;
  final int? chapterIndex;

  /// EPUB content-enumeration version the anchor was measured against
  /// (kEpubEnumerationVersion). Null for TXT/PDF and for EPUB payloads
  /// written before the 2026-07 spine-primary switch — a forensic marker,
  /// never consulted on restore today.
  final int? enumVersion;

  const ReadingPosition({
    this.paragraphIndex,
    this.paragraphLeadingEdge,
    this.paragraphTrailingEdge,
    this.textOffset,
    this.textViewportOffset,
    this.layoutIdentity,
    this.anchorVersion,
    this.pageNumber,
    this.cfi,
    this.chapterIndex,
    this.enumVersion,
  });

  factory ReadingPosition.fromJson(String type, String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return ReadingPosition(
      paragraphIndex: type == 'txt'
          ? (map['paragraphIndex'] as int? ?? 0)
          : map['paragraphIndex'] as int?,
      paragraphLeadingEdge: (map['paragraphLeadingEdge'] as num?)?.toDouble(),
      paragraphTrailingEdge: (map['paragraphTrailingEdge'] as num?)?.toDouble(),
      textOffset: map['textOffset'] is int && (map['textOffset'] as int) >= 0
          ? map['textOffset'] as int
          : null,
      textViewportOffset: map['textViewportOffset'] is num &&
              (map['textViewportOffset'] as num).isFinite &&
              (map['textViewportOffset'] as num) >= 0 &&
              (map['textViewportOffset'] as num) < 1
          ? (map['textViewportOffset'] as num).toDouble()
          : null,
      layoutIdentity: map['layoutIdentity'] is String
          ? map['layoutIdentity'] as String
          : null,
      anchorVersion: map['anchorVersion'] == 1 ? 1 : null,
      pageNumber: type == 'pdf'
          ? (map['pageNumber'] as int? ?? 1)
          : map['pageNumber'] as int?,
      cfi: map['cfi'] as String?,
      chapterIndex: map['chapterIndex'] as int?,
      enumVersion: map['enumVersion'] as int?,
    );
  }

  bool get hasLocation =>
      paragraphIndex != null ||
      pageNumber != null ||
      (cfi != null && cfi!.isNotEmpty);

  String toJson() {
    final map = <String, dynamic>{};
    if (paragraphIndex != null) {
      map['paragraphIndex'] = paragraphIndex;
    }
    if (paragraphLeadingEdge != null) {
      map['paragraphLeadingEdge'] = paragraphLeadingEdge;
    }
    if (paragraphTrailingEdge != null) {
      map['paragraphTrailingEdge'] = paragraphTrailingEdge;
    }
    if (textOffset != null) map['textOffset'] = textOffset;
    if (textViewportOffset != null) {
      map['textViewportOffset'] = textViewportOffset;
    }
    if (layoutIdentity != null) map['layoutIdentity'] = layoutIdentity;
    if (anchorVersion != null) map['anchorVersion'] = anchorVersion;
    if (pageNumber != null) {
      map['pageNumber'] = pageNumber;
    }
    if (cfi != null) {
      map['cfi'] = cfi;
    }
    if (chapterIndex != null) {
      map['chapterIndex'] = chapterIndex;
    }
    if (enumVersion != null) {
      map['enumVersion'] = enumVersion;
    }
    return jsonEncode(map);
  }
}

typedef ReaderTextHighlightCallback = void Function(
  int paragraphIndex,
  int start,
  int end,
  String text,
  String colorCode,
);

typedef ReaderHighlightTapCallback = void Function(Highlight highlight);

/// Global position in logical pixels (same as [PointerEvent.globalPosition]).
typedef ReaderContentTapCallback = void Function(Offset globalPosition);
typedef ReaderLinkTapCallback = void Function(ReaderLink link);

class ChapterLocator {
  final int? chapterIndex;
  final int? pageNumber;
  final int? contentIndex;

  const ChapterLocator({
    this.chapterIndex,
    this.pageNumber,
    this.contentIndex,
  });
}

class ReaderChapter {
  final String title;
  final ChapterLocator locator;
  final int? index;
  final bool isSynthetic;

  const ReaderChapter({
    required this.title,
    required this.locator,
    this.index,
    this.isSynthetic = false,
  });
}

enum ReaderChapterNavigation {
  none,
  semantic,
  synthetic,
}

enum CapabilityLevel {
  none,
  limited,
  full,
}

class ReaderConfig {
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final double lineHeight;
  final PageTurnMode pageTurnMode;
  final PageAnimation pageAnimation;

  /// When true, engines render reading body text in Noto Serif SC
  /// rather than Noto Sans SC.  Engines that do not control body font
  /// (e.g. PDF) may ignore this field.
  final bool useSerif;

  /// Registered family of the user's own font file; wins over [useSerif].
  final String? customFontFamily;

  /// Added to each engine's standard side margin (logical px, may be negative).
  final double marginOffset;

  /// Gap below a paragraph, as a multiple of [fontSize].
  final double paragraphSpacing;

  /// Indents body paragraphs by two characters.
  final bool firstLineIndent;
  final bool justify;

  static const double defaultParagraphSpacing = 0.6;

  /// Two ideographic spaces: exactly 2em in any CJK font.
  static const String indentPrefix = '\u3000\u3000';

  const ReaderConfig({
    required this.backgroundColor,
    required this.textColor,
    required this.fontSize,
    required this.lineHeight,
    this.pageTurnMode = PageTurnMode.swipe,
    this.pageAnimation = PageAnimation.fade,
    this.useSerif = false,
    this.customFontFamily,
    this.marginOffset = 0,
    this.paragraphSpacing = defaultParagraphSpacing,
    this.firstLineIndent = false,
    this.justify = false,
  });

  String get fontFamily =>
      customFontFamily ??
      (useSerif
          ? NyanTypography.readingSerifFontFamily
          : NyanTypography.uiFontFamily);

  /// Many books already type their indent; a second one would double it.
  bool wantsIndent(String text) =>
      firstLineIndent && text.isNotEmpty && text.trimLeft() == text;

  double get paragraphGap => fontSize * paragraphSpacing;

  (String?, double, double, bool, bool) get _typography => (
        customFontFamily,
        marginOffset,
        paragraphSpacing,
        firstLineIndent,
        justify
      );

  /// Whether text laid out for [other] still fits: everything that moves
  /// lines, i.e. not colours or page turning.
  bool sameTextLayout(ReaderConfig other) =>
      other.fontSize == fontSize &&
      other.lineHeight == lineHeight &&
      other.useSerif == useSerif &&
      other._typography == _typography;

  /// Extra entries for an engine's layout identity. Empty at the defaults, so
  /// positions saved before these options existed still match exactly.
  List<Object?> get typographyIdentity =>
      _typography == (null, 0.0, defaultParagraphSpacing, false, false)
          ? const []
          : [
              customFontFamily,
              marginOffset,
              paragraphSpacing,
              firstLineIndent,
              justify,
            ];

  // Value equality lets ReaderSettingsManager skip no-op config pushes, which
  // otherwise rebuild the whole body list (e.g. on every warmth slider frame).
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReaderConfig &&
          other.backgroundColor == backgroundColor &&
          other.textColor == textColor &&
          other.fontSize == fontSize &&
          other.lineHeight == lineHeight &&
          other.pageTurnMode == pageTurnMode &&
          other.pageAnimation == pageAnimation &&
          other.useSerif == useSerif &&
          other._typography == _typography;

  @override
  int get hashCode => Object.hash(backgroundColor, textColor, fontSize,
      lineHeight, pageTurnMode, pageAnimation, useSerif, _typography);
}

class ReaderCapabilities {
  final CapabilityLevel typography;
  final CapabilityLevel theme;
  final CapabilityLevel highlights;
  final CapabilityLevel annotations;
  final CapabilityLevel pageAnimation;
  final ReaderChapterNavigation chapterNavigation;

  const ReaderCapabilities({
    required this.typography,
    required this.theme,
    required this.highlights,
    required this.annotations,
    required this.pageAnimation,
    required this.chapterNavigation,
  });

  bool get supportsTypography => typography != CapabilityLevel.none;
  bool get supportsTheme => theme != CapabilityLevel.none;
  bool get supportsHighlights => highlights != CapabilityLevel.none;
  bool get supportsAnnotations => annotations != CapabilityLevel.none;
  bool get supportsPageAnimation => pageAnimation != CapabilityLevel.none;

  bool get supportsChapterNavigation =>
      chapterNavigation != ReaderChapterNavigation.none;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReaderCapabilities &&
        other.typography == typography &&
        other.theme == theme &&
        other.highlights == highlights &&
        other.annotations == annotations &&
        other.pageAnimation == pageAnimation &&
        other.chapterNavigation == chapterNavigation;
  }

  @override
  int get hashCode => Object.hash(
        typography,
        theme,
        highlights,
        annotations,
        pageAnimation,
        chapterNavigation,
      );
}

abstract class TextReaderCapability {
  void configureInteractions({
    ReaderTextHighlightCallback? onTextHighlighted,
    ReaderHighlightTapCallback? onHighlightTapped,
    ReaderContentTapCallback? onContentTap,
    ReaderLinkTapCallback? onLinkTapped,
  });

  void setHighlights(List<Highlight> highlights);

  String? getParagraphText(int paragraphIndex);
}

abstract class TextExtractionCapability {
  Future<String?> getSnippet();

  Future<String?> getTextAtPosition(ReadingPosition position);
}

abstract class PageMetricsCapability {
  int getPageCount();

  int getCurrentPageIndex();
}

/// Full-text search. Hits arrive in book order, in batches, so a long PDF can
/// show the first ones early; cancelling the subscription stops the work.
abstract class TextSearchCapability {
  Stream<List<ReaderSearchHit>> search(String query);
}

/// Optional readiness for formats whose navigation completes before painting.
/// False means presentation should reveal the normal loader without animating it.
abstract class PagePresentationCapability {
  Future<bool> waitForPagePresentation(PageTurnRequest request);
}

/// Whether an engine that draws its own footer should show it. The controls
/// cover that place, and its text would peek out between them.
class ReaderFooterVisibility extends InheritedWidget {
  const ReaderFooterVisibility(
      {super.key, required this.visible, required super.child});

  final bool visible;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ReaderFooterVisibility>()
          ?.visible ??
      true;

  @override
  bool updateShouldNotify(ReaderFooterVisibility old) => old.visible != visible;
}

/// Tells whether a saved position is on the screen right now. A read-only look
/// at the current layout: it never moves the page.
abstract class PositionVisibilityCapability {
  bool isPositionVisible(ReadingPosition position);
}

/// Tells which place a progress value stands for, without going there: the
/// progress bar names the chapter under the finger before it jumps.
abstract class ProgressLookupCapability {
  /// Null while the book is not ready.
  ReadingPosition? positionForProgress(double progress);
}

extension ReaderEngineCapabilityAccess on ReaderEngine {
  ProgressLookupCapability? get progressLookupCapability =>
      this is ProgressLookupCapability
          ? this as ProgressLookupCapability
          : null;

  PositionVisibilityCapability? get positionVisibilityCapability =>
      this is PositionVisibilityCapability
          ? this as PositionVisibilityCapability
          : null;

  TextReaderCapability? get textCapability =>
      this is TextReaderCapability ? this as TextReaderCapability : null;

  TextExtractionCapability? get textExtractionCapability =>
      this is TextExtractionCapability
          ? this as TextExtractionCapability
          : null;

  TextSearchCapability? get searchCapability =>
      this is TextSearchCapability ? this as TextSearchCapability : null;

  PageMetricsCapability? get pageMetricsCapability =>
      this is PageMetricsCapability ? this as PageMetricsCapability : null;
}

abstract class ReaderEngine {
  ReaderCapabilities get capabilities;

  /// Initializes the engine (loads file, parses content, etc).
  /// Should throw specific exceptions on failure.
  Future<void> initialize();

  /// Builds the widget that renders the book content.
  Widget buildReader(BuildContext context);

  /// Navigates to a specific position.
  Future<void> goToPosition(ReadingPosition position);

  /// Returns the current reading position.
  ReadingPosition? getCurrentPosition();

  /// Updates the reader configuration (theme, font, etc).
  void setConfig(ReaderConfig config);

  /// Returns current progress (0.0 to 1.0).
  double? getProgress();

  /// Seeks to a specific progress (0.0 to 1.0).
  Future<void> seekToProgress(double progress);

  /// Returns list of chapters/table of contents.
  /// Returns empty list if chapters cannot be extracted.
  Future<List<ReaderChapter>> getChapters();

  /// Navigates to a chapter described by a typed locator.
  Future<void> goToChapter(ChapterLocator locator);

  /// Navigates to the next page/screen.
  Future<void> nextPage();

  /// Navigates to the previous page/screen.
  Future<void> previousPage();

  /// Whether the engine provides its own bottom information bar.
  bool get hasBottomBar;

  /// Called when the reader is disposed.
  void dispose();
}
