import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/models/highlight.dart';
import '../../../../core/theme/theme_presets.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../l10n/app_localizations.dart';
import '../../widgets/reader_text_gestures.dart';
import '../../widgets/text_selection_menu.dart';
import '../reader_engine.dart';
import 'pdf_text_source.dart';

/// Text selection and highlights on top of a drawn PDF page. It lives inside
/// the zoomed page, so everything it draws moves and scales with the picture.
class PdfPageOverlay extends StatefulWidget {
  const PdfPageOverlay({
    super.key,
    required this.page,
    required this.loadText,
    required this.highlights,
    required this.markBlendMode,
    required this.onTextHighlighted,
    required this.onHighlightTapped,
    required this.child,
  });

  /// Zero-based; also the `paragraphIndex` of the page's highlights.
  final int page;
  final Future<PdfTextPage?> Function(int page) loadText;
  final ValueListenable<List<Highlight>> highlights;

  /// How marks mix with the page: they lie over the text, not under it.
  final BlendMode markBlendMode;
  final ReaderTextHighlightCallback onTextHighlighted;
  final ReaderHighlightTapCallback onHighlightTapped;
  final Widget child;

  @override
  State<PdfPageOverlay> createState() => _PdfPageOverlayState();
}

class _PdfPageOverlayState extends State<PdfPageOverlay> {
  // Finger-sized targets around the 14pt dots at the ends of a selection.
  static const _handleTarget = 44.0;
  static const _handleDot = 14.0;

  // How far from a character a long press may land, as a share of the page.
  static const _pressReach = 0.04;

  PdfTextPage? _text;
  (int, int)? _word;
  (int, int)? _selection;
  int _press = 0;

  /// Page units per screen pixel: the page is drawn large and scaled down.
  double _unit = 1;

  final _focus = FocusNode(skipTraversal: true);
  final _menu = ContextMenuController();
  ReaderTextSelectionRegistry? _registry;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
    widget.highlights.addListener(_onHighlightsChanged);
    _onHighlightsChanged();
  }

  @override
  void didUpdateWidget(PdfPageOverlay old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) {
      _text = null;
      _clear();
    }
    if (old.highlights != widget.highlights) {
      old.highlights.removeListener(_onHighlightsChanged);
      widget.highlights.addListener(_onHighlightsChanged);
    }
    if (old.page != widget.page || old.highlights != widget.highlights) {
      _onHighlightsChanged();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final registry = ReaderTextGestures.of(context)?.selections;
    if (registry != _registry) {
      _registry?.update(this, false);
      _registry = registry?..update(this, _selection != null);
    }
  }

  @override
  void dispose() {
    widget.highlights.removeListener(_onHighlightsChanged);
    _registry?.update(this, false);
    _menu.remove();
    _focus.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focus.hasFocus) _clear();
  }

  void _onHighlightsChanged() {
    if (!mounted) return;
    if (_text == null &&
        widget.highlights.value.any((h) => h.paragraphIndex == widget.page)) {
      unawaited(_ensureText());
    }
    // The page may be laying out when the reader pushes its first highlights.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<PdfTextPage?> _ensureText() async {
    final page = widget.page;
    final text = _text ?? await widget.loadText(page);
    if (!mounted || page != widget.page) return null;
    if (_text == null && text != null) setState(() => _text = text);
    return text;
  }

  void _clear() {
    _press++;
    _menu.remove();
    _word = null;
    _registry?.update(this, false);
    if (_selection == null || !mounted) return;
    setState(() => _selection = null);
  }

  RenderBox get _box => context.findRenderObject()! as RenderBox;

  Offset _fraction(Offset local) =>
      Offset(local.dx / _box.size.width, local.dy / _box.size.height);

  void _select(int start, int end) {
    if (_selection == (start, end)) return;
    _registry?.update(this, true);
    setState(() => _selection = (start, end));
  }

  Future<void> _onLongPressStart(LongPressStartDetails details) async {
    _clear();
    final press = _press;
    final point = _fraction(details.localPosition);
    final scale = _box.getTransformTo(null).getMaxScaleOnAxis();
    _unit = scale > 0 ? 1 / scale : 1;
    final text = await _ensureText();
    if (text == null || !mounted || press != _press) return;
    final index = text.charAt(point, reach: _pressReach);
    if (index == null) return;
    unawaited(HapticFeedback.selectionClick());
    final word = _word = text.wordAt(index);
    _focus.requestFocus();
    _select(word.$1, word.$2);
  }

  void _onLongPressMove(LongPressMoveUpdateDetails details) {
    final word = _word;
    final index = _text?.charAt(_fraction(details.localPosition));
    if (word == null || index == null) return;
    _select(math.min(word.$1, index), math.max(word.$2, index + 1));
  }

  void _dragHandle(PointerMoveEvent event, {required bool isStart}) {
    final selection = _selection;
    if (selection == null) return;
    // The dot hangs below its line; aim at the line, not at the finger.
    final target = event.position - const Offset(0, _handleTarget / 2);
    final index = _text?.charAt(_fraction(_box.globalToLocal(target)));
    if (index == null) return;
    final (start, end) = selection;
    if (isStart) {
      _select(math.min(index, end - 1), end);
    } else {
      _select(start, math.max(index + 1, start + 1));
    }
  }

  void _showMenu() {
    final selection = _selection;
    final text = _text;
    if (selection == null || text == null || !mounted) return;
    final rects = _rects(selection);
    if (rects.isEmpty) return;
    final selected = text.text
        .substring(selection.$1, selection.$2)
        .replaceAll('\u0002', '');
    final top = rects.map((r) => r.top).reduce(math.min);
    final bottom = rects.map((r) => r.bottom).reduce(math.max);
    final x = rects.first.center.dx;
    _menu.show(
      context: context,
      contextMenuBuilder: (menuContext) => PositionedSelectionMenu(
        anchors: TextSelectionToolbarAnchors(
          primaryAnchor: _box.localToGlobal(Offset(x, top)),
          secondaryAnchor: _box.localToGlobal(Offset(x, bottom)) +
              const Offset(0, _handleTarget),
        ),
        child: TextSelectionMenu(
          selectedText: selected,
          position: Offset.zero,
          onHighlight: (color) {
            widget.onTextHighlighted(
                widget.page, selection.$1, selection.$2, selected, color);
            _clear();
          },
          onCopy: () {
            SnackBarUtils.show(
                context, AppLocalizations.of(context)!.copiedToClipboard,
                tone: NyanSnackTone.success);
            _clear();
          },
          onSearch: () {
            unawaited(searchSelectionInBrowser(context, selected));
            _clear();
          },
          onDismiss: _clear,
        ),
      ),
    );
  }

  /// Line rectangles in page units.
  List<Rect> _rects((int, int) range) {
    final size = _box.size;
    return [
      for (final r in _text?.lineRects(range.$1, range.$2) ?? const <Rect>[])
        Rect.fromLTRB(r.left * size.width, r.top * size.height,
            r.right * size.width, r.bottom * size.height),
    ];
  }

  Widget _handle(Offset at, {required bool isStart}) {
    final target = _handleTarget * _unit;
    return Positioned(
      // The count of line rectangles before the handles changes during a
      // drag; without a key the dragged end handle would turn into the start.
      key: ValueKey(isStart),
      left: at.dx - target / 2,
      top: at.dy,
      width: target,
      height: target,
      child: Listener(
        onPointerMove: (event) => _dragHandle(event, isStart: isStart),
        onPointerUp: (_) => _showMenu(),
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          // The page would otherwise turn or pan under the finger.
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                    EagerGestureRecognizer.new, (_) {}),
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: _handleDot * _unit,
              height: _handleDot * _unit,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: resolveNyanTheme(Theme.of(context)).primaryDeep,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nyan = resolveNyanTheme(Theme.of(context));
    return Focus(
      focusNode: _focus,
      child: Listener(
        // A new touch may zoom or turn the page away from under the menu.
        onPointerDown: (_) => _menu.remove(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: _onLongPressStart,
          onLongPressMoveUpdate: _onLongPressMove,
          onLongPressEnd: (_) => _showMenu(),
          onTap: _selection == null ? null : _clear,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              widget.child,
              if (_text != null)
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        _buildMarks(constraints.biggest, nyan.primary),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMarks(Size size, Color selectionColor) {
    final text = _text!;
    Rect scaled(Rect r) => Rect.fromLTRB(r.left * size.width,
        r.top * size.height, r.right * size.width, r.bottom * size.height);
    final selection = _selection;
    final selected = selection == null
        ? const <Rect>[]
        : text.lineRects(selection.$1, selection.$2).map(scaled).toList();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final highlight in widget.highlights.value)
          if (highlight.paragraphIndex == widget.page)
            for (final rect
                in text.lineRects(highlight.startOffset, highlight.endOffset))
              Positioned.fromRect(
                rect: scaled(rect),
                child: GestureDetector(
                  onTap: selection == null
                      ? () => widget.onHighlightTapped(highlight)
                      : null,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: highlightFill(highlight.colorCode,
                          onDark: widget.markBlendMode == BlendMode.screen),
                      backgroundBlendMode: widget.markBlendMode,
                    ),
                    child: widget.markBlendMode == BlendMode.screen
                        ? null
                        : Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: 0.08,
                              child: ColoredBox(
                                color: highlightLine(highlight.colorCode),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
        for (final rect in selected)
          Positioned.fromRect(
            rect: rect,
            child: IgnorePointer(
              child: ColoredBox(color: selectionColor.withValues(alpha: 0.35)),
            ),
          ),
        if (selected.isNotEmpty) ...[
          _handle(selected.first.bottomLeft, isStart: true),
          _handle(selected.last.bottomRight, isStart: false),
        ],
      ],
    );
  }
}
