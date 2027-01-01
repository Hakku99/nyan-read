import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Hides the status and navigation bars while [hidden].
///
/// Hiding them must not move the text: the page is laid out for one viewport,
/// and a different one would re-paginate the book on every tap that shows the
/// chrome. [bodyInsetsOf] therefore stays what it was before the bars were
/// first shown or hidden at the current screen size.
///
/// In [immersive] reading the text also gets the room of the navigation bar,
/// which is only there while the chrome covers that place anyway.
class ReaderSystemBars extends StatefulWidget {
  const ReaderSystemBars(
      {super.key,
      required this.hidden,
      required this.immersive,
      required this.child});

  final bool hidden;

  /// The user's choice; unlike [hidden] it does not change with the chrome.
  final bool immersive;
  final Widget child;

  /// Kept free below the text in immersive reading, for rounded corners.
  static const double immersiveBottom = 12;

  /// Insets of the text area: constant for a screen size.
  static EdgeInsets bodyInsetsOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_BodyInsets>()
          ?.insets ??
      MediaQuery.paddingOf(context);

  @override
  State<ReaderSystemBars> createState() => _ReaderSystemBarsState();
}

class _ReaderSystemBarsState extends State<ReaderSystemBars> {
  final _body = <Size, EdgeInsets>{};

  /// Sizes whose insets no longer follow the system.
  final _settled = <Size>{};
  Size? _size;
  bool _hidden = false;

  /// Who hid the bars last. A book opened from another app lies over the one
  /// being read, which must not bring them back after the new one hid them.
  static _ReaderSystemBarsState? _owner;

  @override
  void initState() {
    super.initState();
    // With the bars already hidden their room cannot be measured, and the same
    // book would be laid out differently from when it is opened on its own.
    if (_owner case final below?) {
      _body.addAll(below._body);
      _settled.addAll(below._settled);
    }
    _apply(widget.hidden);
  }

  @override
  void didUpdateWidget(ReaderSystemBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _apply(widget.hidden);
  }

  @override
  void dispose() {
    _apply(false);
    super.dispose();
  }

  void _apply(bool hidden) {
    if (hidden == _hidden) return;
    _hidden = hidden;
    if (_size != null) _settled.add(_size!);
    if (!hidden && _owner != this) return;
    _owner = hidden ? this : null;
    // Fire-and-forget: cosmetic, and there is nothing to do if it fails.
    unawaited(SystemChrome.setEnabledSystemUIMode(
        hidden ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final now = media.viewPadding;
    final size = media.size;
    if (!_settled.contains(size)) {
      // After a rotation the insets may arrive later than the size.
      _body[size] = now;
      // The page opens with settled insets, and with the bars already on
      // their way out: what the next frames report is not the text's margin.
      if (_size == null) _settled.add(size);
    }
    _size = size;
    final body = _body[size]!;
    // The chrome slides in together with the bars. Giving it the larger inset
    // from the start keeps it from jumping once the bars have arrived.
    final chrome = EdgeInsets.fromLTRB(
      math.max(body.left, now.left),
      math.max(body.top, now.top),
      math.max(body.right, now.right),
      math.max(body.bottom, now.bottom),
    );
    return _BodyInsets(
      insets: widget.immersive
          ? body.copyWith(
              bottom: math.min(body.bottom, ReaderSystemBars.immersiveBottom))
          : body,
      child: MediaQuery(
        data: media.copyWith(padding: chrome, viewPadding: chrome),
        child: widget.child,
      ),
    );
  }
}

class _BodyInsets extends InheritedWidget {
  const _BodyInsets({required this.insets, required super.child});

  final EdgeInsets insets;

  @override
  bool updateShouldNotify(_BodyInsets old) => old.insets != insets;
}
