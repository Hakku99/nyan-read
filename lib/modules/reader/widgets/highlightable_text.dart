import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/text_search_launcher.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/models/highlight.dart';
import 'package:flutter/gestures.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'text_selection_menu.dart';
import 'reader_selectable_text.dart';
import 'reader_text_gestures.dart';
import '../reader_engine/inline_run.dart';
import '../reader_engine/text_layout_anchor.dart';

/// Text widget that renders highlights and supports selection
class HighlightableText extends StatefulWidget {
  final TextLayoutAnchors? layoutAnchors;
  final String text;
  final int paragraphIndex;
  final List<Highlight> highlights;
  final TextStyle style;
  final Color backgroundColor;
  final EdgeInsets padding;

  /// Drawn before [text] (first-line indent, list marker) but not part of it:
  /// highlight offsets, selections and reading anchors all address [text].
  final String prefix;

  /// Publisher formatting over ranges of [text].
  final List<InlineRun> runs;
  final TextAlign? textAlign;
  final ValueChanged<ReaderLink>? onLinkTap;

  /// Callback when text is selected and a highlight color is chosen
  /// Parameters: paragraphIndex, start, end, text, colorCode
  final Function(int paragraphIndex, int start, int end, String text,
      String colorCode)? onTextSelected;
  final Function(Highlight highlight)? onHighlightTap;
  final Function(Offset position)? onTap;

  const HighlightableText({
    super.key,
    this.layoutAnchors,
    required this.text,
    required this.paragraphIndex,
    required this.highlights,
    required this.style,
    required this.backgroundColor,
    this.padding = EdgeInsets.zero,
    this.prefix = '',
    this.runs = const [],
    this.textAlign,
    this.onLinkTap,
    this.onTextSelected,
    this.onHighlightTap,
    this.onTap,
  });

  @override
  State<HighlightableText> createState() => _HighlightableTextState();
}

class _HighlightableTextState extends State<HighlightableText> {
  TextSelection? _currentSelection;

  /// Pool of live gesture recognizers keyed by highlight id.  Each recognizer
  /// outlives rebuilds; [_buildTextSpan] rebinds its `onTap` to the freshly
  /// resolved highlight object from [widget.highlights] so the
  /// recognizer never dangles on a stale closure.
  final Map<String, TapGestureRecognizer> _recognizerPool = {};

  Timer? _tapTimer;
  final GlobalKey _listenerKey =
      GlobalKey(debugLabel: 'highlightable_listener');

  // Memoised TextSpan.  Rebuilt only when one of the following changes:
  // paragraph index, the text itself, the text style object, or the
  // structural fingerprint of the highlights that apply to this paragraph.
  TextSpan? _cachedSpan;
  int? _cachedParagraphIndex;
  String? _cachedText;
  TextStyle? _cachedStyle;
  String? _cachedPrefix;
  List<InlineRun>? _cachedRuns;
  int? _cachedHighlightsFingerprint;

  // Swipe detection
  Offset? _pointerDownPosition;
  bool _isScrolling = false;
  static const double _scrollThreshold = 10.0; // Pixels to consider it a scroll

  @override
  void initState() {
    super.initState();
    widget.layoutAnchors?.attach(widget.paragraphIndex, context, widget.text,
        prefix: widget.prefix.length);
  }

  @override
  void didUpdateWidget(HighlightableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.layoutAnchors?.detach(oldWidget.paragraphIndex, context);
    widget.layoutAnchors?.attach(widget.paragraphIndex, context, widget.text,
        prefix: widget.prefix.length);
  }

  @override
  void dispose() {
    widget.layoutAnchors?.detach(widget.paragraphIndex, context);
    _tapTimer?.cancel();
    for (final recognizer in _recognizerPool.values) {
      recognizer.dispose();
    }
    _recognizerPool.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routing = ReaderTextGestures.of(context);
    final horizontal = routing?.horizontal == true;
    return Container(
      color: widget.backgroundColor,
      padding: widget.padding,
      child: Listener(
        key: _listenerKey,
        onPointerDown: (event) {
          routing?.selections?.beginInput();
          // Interrupt presentation immediately; opening controls still waits for
          // double-tap disambiguation in the selection builder.
          if (horizontal &&
              routing?.isTurnZone?.call(event.position) == false) {
            routing?.onCenterInteraction?.call();
          }
          _pointerDownPosition = event.position;
          _isScrolling = false;
        },
        onPointerMove: (event) {
          // Detect if user is scrolling based on movement distance
          if (_pointerDownPosition != null) {
            final distance = (event.position - _pointerDownPosition!).distance;
            if (distance > _scrollThreshold) {
              _isScrolling = true;
            }
          }
        },
        onPointerUp: (event) {
          // Horizontal mode dispatches from the winning selection recognizer,
          // so links/highlights and multi-taps cannot race a raw-pointer timer.
          if (horizontal) return;
          // Only trigger tap if not scrolling and no text selected
          if (_isScrolling) {
            _isScrolling = false;
            _pointerDownPosition = null;
            return;
          }

          // If text is selected (or being selected), ignore the tap for page turning logic
          if (_currentSelection != null && !_currentSelection!.isCollapsed) {
            _pointerDownPosition = null;
            return;
          }

          // Short delay so [TapGestureRecognizer] on highlights can run first and
          // cancel this timer; global offset matches outer tap zone math.
          _tapTimer?.cancel();
          final listenerBox =
              _listenerKey.currentContext?.findRenderObject() as RenderBox?;
          final global = listenerBox != null
              ? listenerBox.localToGlobal(event.localPosition)
              : event.localPosition;
          _tapTimer = Timer(const Duration(milliseconds: 50), () {
            widget.onTap?.call(global);
          });

          _pointerDownPosition = null;
        },
        onPointerCancel: (event) {
          _isScrolling = false;
          _pointerDownPosition = null;
        },
        child: _withRuby(ReaderSelectableText(
          span: _buildTextSpan(),
          onTap: widget.onTap,
          textAlign: widget.textAlign,
          style: widget.style,
          onSelectionChanged: (selection, cause) {
            _currentSelection = selection;
          },
          contextMenuBuilder: (context, editableTextState) {
            return _buildContextMenu(context, editableTextState);
          },
        )),
      ),
    );
  }

  Widget _withRuby(Widget text) =>
      widget.runs.any((run) => run.ruby != null)
          ? CustomPaint(
              foregroundPainter: _RubyPainter(
                origin: _listenerKey,
                runs: widget.runs,
                prefix: widget.prefix.length,
                style: widget.style,
                scaler: MediaQuery.textScalerOf(context),
              ),
              child: text,
            )
          : text;

  /// Structural fingerprint of the highlights that will contribute spans for
  /// this paragraph.  Used for cache invalidation — paragraph-local, cheap
  /// to recompute (O(highlights)), independent of object identity.
  ///
  /// XOR-combined so the result is list-order independent WITHOUT the
  /// filter + toList + sort this used to do on every build (§3.4 forbids
  /// build-time sorts; during fast scrolling this ran per visible paragraph
  /// per frame). Highlight ids are unique, so two distinct rows cannot
  /// XOR-cancel each other.
  int _fingerprintHighlights(List<Highlight> highlights) {
    var combined = 0;
    var count = 0;
    for (final h in highlights) {
      if (h.paragraphIndex != widget.paragraphIndex) continue;
      count++;
      combined ^= Object.hash(h.id, h.startOffset, h.endOffset, h.colorCode);
    }
    if (count == 0) return 0;
    // Mix in the count so a paragraph whose hashes happen to XOR to 0 still
    // differs from "no highlights".
    return Object.hash(count, combined);
  }

  TextSpan _buildTextSpan() {
    final fingerprint = _fingerprintHighlights(widget.highlights);
    final cached = _cachedSpan;
    if (cached != null &&
        _cachedParagraphIndex == widget.paragraphIndex &&
        _cachedText == widget.text &&
        identical(_cachedStyle, widget.style) &&
        _cachedPrefix == widget.prefix &&
        listEquals(_cachedRuns, widget.runs) &&
        _cachedHighlightsFingerprint == fingerprint) {
      // Rebind recognizer callbacks in case the parent passed a new
      // [onHighlightTap] closure.  Binding is O(spans) and does NOT
      // dispose or reallocate any recognizer.
      _rebindRecognizerCallbacks();
      return cached;
    }

    final paragraphHighlights = widget.highlights
        .where((h) => h.paragraphIndex == widget.paragraphIndex)
        .toList()
      ..sort((a, b) => a.startOffset.compareTo(b.startOffset));

    // Track which recognizers are still in use this build.  Anything left
    // behind will be disposed at the end — no recognizer leaks, no
    // per-build allocation for stable highlight sets.
    final survivingIds = <String>{};

    // Highlights and inline styles overlap freely, so cut the text at every
    // boundary and style each piece by what covers it. A recognizer belongs to
    // the highlight or link, not the piece.
    final text = widget.text;
    final placed = <Highlight>[];
    var highlightedTo = 0;
    for (final highlight in paragraphHighlights) {
      if (highlight.startOffset < highlightedTo ||
          highlight.endOffset > text.length ||
          highlight.endOffset <= highlight.startOffset) {
        continue;
      }
      placed.add(highlight);
      highlightedTo = highlight.endOffset;
    }

    TextSpan result;
    if (placed.isEmpty && widget.runs.isEmpty) {
      result = TextSpan(text: widget.prefix + text, style: widget.style);
    } else {
      final cuts = <int>{
        0,
        text.length,
        for (final h in placed) ...[h.startOffset, h.endOffset],
        for (final r in widget.runs) ...[r.start, r.end],
      }.toList()
        ..sort();
      final spans = <InlineSpan>[
        if (widget.prefix.isNotEmpty)
          TextSpan(text: widget.prefix, style: widget.style),
      ];
      for (var i = 0; i + 1 < cuts.length; i++) {
        final start = cuts[i];
        final end = cuts[i + 1];
        var style = widget.style;
        GestureRecognizer? recognizer;
        for (final run in widget.runs) {
          if (run.start > start || run.end < end) continue;
          style = run.apply(style);
          final link = run.link;
          if (link != null) {
            recognizer = _acquireRecognizer(
                'link:${run.start}', () => widget.onLinkTap?.call(link));
            survivingIds.add('link:${run.start}');
          }
        }
        for (final highlight in placed) {
          if (highlight.startOffset > start || highlight.endOffset < end) {
            continue;
          }
          style = style.copyWith(
            backgroundColor:
                _parseColor(highlight.colorCode).withValues(alpha: 0.4),
          );
          // A link inside a highlight stays a link.
          recognizer ??= _acquireRecognizer(
              highlight.id, () => widget.onHighlightTap?.call(highlight));
          survivingIds.add(highlight.id);
        }
        spans.add(TextSpan(
          text: text.substring(start, end),
          style: style,
          recognizer: recognizer,
        ));
      }
      result = TextSpan(children: spans);
    }

    // Reap any pool entries that no longer back a live span.
    final staleIds =
        _recognizerPool.keys.where((id) => !survivingIds.contains(id)).toList();
    for (final id in staleIds) {
      _recognizerPool.remove(id)?.dispose();
    }

    _cachedSpan = result;
    _cachedParagraphIndex = widget.paragraphIndex;
    _cachedText = widget.text;
    _cachedStyle = widget.style;
    _cachedPrefix = widget.prefix;
    _cachedRuns = widget.runs;
    _cachedHighlightsFingerprint = fingerprint;
    return result;
  }

  /// Fetch (or create) the recognizer pooled under [id] and bind [onTap].
  /// The recognizer itself is pooled across rebuilds; only its callback
  /// rotates.
  TapGestureRecognizer _acquireRecognizer(String id, VoidCallback onTap) =>
      _recognizerPool.putIfAbsent(id, TapGestureRecognizer.new)
        ..onTap = () {
          _tapTimer?.cancel();
          onTap();
        };

  /// Cache-hit fast path: rebind live recognizers against the current
  /// highlight list so a stale closure never fires a tap.
  void _rebindRecognizerCallbacks() {
    if (_recognizerPool.isEmpty) return;
    for (final highlight in widget.highlights) {
      if (highlight.paragraphIndex != widget.paragraphIndex) continue;
      final recognizer = _recognizerPool[highlight.id];
      if (recognizer == null) continue;
      recognizer.onTap = () {
        _tapTimer?.cancel();
        widget.onHighlightTap?.call(highlight);
      };
    }
  }

  Color _parseColor(String colorCode) {
    try {
      final hex = colorCode.replaceFirst('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return Colors.yellow;
    }
  }

  Widget _buildContextMenu(
    BuildContext context,
    EditableTextState editableTextState,
  ) {
    final selection = editableTextState.textEditingValue.selection;
    final fullText = widget.text;

    String selectedText = '';
    int selectionStart = 0;
    int selectionEnd = 0;

    if (selection.isValid && !selection.isCollapsed) {
      final prefix = widget.prefix.length;
      selectionStart = (selection.start - prefix).clamp(0, fullText.length);
      selectionEnd = (selection.end - prefix).clamp(0, fullText.length);
      if (selectionEnd > selectionStart) {
        selectedText = fullText.substring(selectionStart, selectionEnd);
      }
    }

    final anchors = editableTextState.contextMenuAnchors;
    // Place the menu above the selection (primaryAnchor) when space allows,
    // falling back to below (secondaryAnchor) at the top of the screen.
    return _PositionedSelectionMenu(
      anchors: anchors,
      child: TextSelectionMenu(
        selectedText: selectedText,
        position: anchors.primaryAnchor,
        onHighlight: (color) {
          if (selectedText.isNotEmpty) {
            widget.onTextSelected?.call(
              widget.paragraphIndex,
              selectionStart,
              selectionEnd,
              selectedText,
              color,
            );
          }
          editableTextState.hideToolbar();
        },
        onCopy: () {
          if (selectedText.isNotEmpty) {
            final loc = AppLocalizations.of(context)!;
            SnackBarUtils.show(context, loc.copiedToClipboard,
                tone: NyanSnackTone.success);
          }
          editableTextState.hideToolbar();
        },
        onSearch: () {
          if (selectedText.isNotEmpty) {
            _searchInBrowser(selectedText);
          }
          editableTextState.hideToolbar();
        },
        onDismiss: editableTextState.hideToolbar,
      ),
    );
  }

  Future<void> _searchInBrowser(String query) async {
    var opened = false;
    try {
      opened = await TextSearchLauncher.search(query);
    } catch (e) {
      // The query is book text; log only the failure type (§2.2.4).
      debugPrint('Selection search failed (${e.runtimeType})');
    }
    if (opened) return;
    // Fallback: copy the search link so the user can paste it themselves.
    await Clipboard.setData(
        ClipboardData(text: TextSearchLauncher.fallbackUrl(query).toString()));
    if (mounted) {
      final loc = AppLocalizations.of(context)!;
      SnackBarUtils.show(context, loc.couldNotOpenBrowserSearchCopied,
          tone: NyanSnackTone.error);
    }
  }
}

/// Draws readings above their characters. They are not part of the text: a
/// reading must not end up in a selection, a highlight or a search.
class _RubyPainter extends CustomPainter {
  _RubyPainter({
    required this.origin,
    required this.runs,
    required this.prefix,
    required this.style,
    required this.scaler,
  });

  /// The box this painter shares its top left corner with.
  final GlobalKey origin;
  final List<InlineRun> runs;
  final int prefix;
  final TextStyle style;
  final TextScaler scaler;

  // Where CJK glyphs sit in a line box, from the shipped fonts' metrics:
  // baseline as a share of the box, glyph top (plus a hair) in ems above it.
  static const _baseline = 0.8;
  static const _glyphTop = 0.98;

  @override
  void paint(Canvas canvas, Size size) {
    final root = origin.currentContext?.findRenderObject();
    RenderEditable? editable;
    void visit(RenderObject node) {
      if (node is RenderEditable) {
        editable = node;
      } else if (editable == null) {
        node.visitChildren(visit);
      }
    }

    if (root != null) visit(root);
    final text = editable;
    if (text == null || !text.hasSize) return;
    final offset = text.localToGlobal(Offset.zero, ancestor: root);
    final em = scaler.scale(style.fontSize!);
    final painter = TextPainter(textDirection: TextDirection.ltr);
    for (final run in runs) {
      final ruby = run.ruby;
      if (ruby == null) continue;
      final boxes = text.getBoxesForSelection(TextSelection(
          baseOffset: run.start + prefix, extentOffset: run.end + prefix));
      if (boxes.isEmpty) continue;
      // A word broken across lines keeps its whole reading on the first part.
      final box = boxes.first.toRect().shift(offset);
      painter
        ..text = TextSpan(
            text: ruby,
            style: style.copyWith(fontSize: em / 2, height: 1))
        ..layout();
      final bottom = box.top + box.height * _baseline - em * _glyphTop;
      final left = (box.center.dx - painter.width / 2)
          .clamp(0.0, math.max(0.0, size.width - painter.width));
      painter.paint(canvas, Offset(left.toDouble(), bottom - painter.height));
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_RubyPainter old) =>
      !listEquals(old.runs, runs) ||
      old.style != style ||
      old.prefix != prefix ||
      old.scaler != scaler;
}

/// Positions [TextSelectionMenu] above or below the selection anchor,
/// keeping the menu within screen bounds.
class _PositionedSelectionMenu extends StatelessWidget {
  final TextSelectionToolbarAnchors anchors;
  final Widget child;

  const _PositionedSelectionMenu({
    required this.anchors,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // menuHeight is an estimate; the real height is constrained by the child.
    const double menuHeight = 56;
    const double menuMargin = 8;

    final primary = anchors.primaryAnchor;
    final secondary = anchors.secondaryAnchor;

    final screenSize = MediaQuery.sizeOf(context);

    // Prefer above the selection; fall back to below when near top edge.
    final double top;
    if (primary.dy - menuHeight - menuMargin >= 0) {
      top = primary.dy - menuHeight - menuMargin;
    } else if (secondary != null) {
      top = secondary.dy + menuMargin;
    } else {
      top = primary.dy + menuMargin;
    }

    // Clamp horizontally so the menu doesn't bleed off screen edges.
    const double menuWidth = 300; // generous upper bound
    final double left = (primary.dx - menuWidth / 2)
        .clamp(menuMargin, screenSize.width - menuWidth - menuMargin);

    return Stack(
      children: [
        Positioned(
          top: top,
          left: left,
          child: child,
        ),
      ],
    );
  }
}
