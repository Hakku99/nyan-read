import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/nyan_colors.dart';
import '../utils/layout_debouncer.dart';
import 'reader_font_store.dart';

/// Page turn interaction model.
///
/// Index values are persisted to SharedPreferences as raw integers — the
/// ordering MUST NOT change (only append new values at the tail).
///   0 = swipe  (continuous vertical scroll; was `upDown`)
///   1 = tap    (horizontal page-by-page via SmoothPageReader; was `leftRight`)
///   2 = disabled (no gesture page turning — overlay controls only)
enum PageTurnMode {
  swipe,    // index 0
  tap,      // index 1
  disabled, // index 2
}

/// 翻页动画类型
enum PageAnimation {
  fade, // 淡入淡出
  paper, // 纸张效果 (极弱曲线动画)
  none, // 无动画
}

/// How to read a TXT file's bytes. Stored by name.
enum TxtEncoding {
  auto(''),
  utf8('UTF-8'),
  gbk('GBK'),
  big5('Big5'),
  utf16le('UTF-16 LE'),
  utf16be('UTF-16 BE'),
  latin1('Latin-1');

  const TxtEncoding(this.label);

  /// Technical name, the same in every language; empty for [auto].
  final String label;
}

/// Internal tagged wrapper for a pending SharedPreferences write.  Keeps the
/// original Dart type so [_flushPendingWrites] can dispatch to the right
/// `prefs.setXxx` call without losing numeric precision (e.g. not coercing a
/// `double` into `setInt`).
class _PendingPrefWrite {
  _PendingPrefWrite.value(this.value) : remove = false;
  _PendingPrefWrite.delete()
      : value = null,
        remove = true;

  final Object? value;
  final bool remove;
}

/// 阅读偏好设置服务
/// 管理翻页方式、翻页动画等阅读相关配置.
///
/// Persistence model (Phase 2 · P0-8):
///   - All continuous-input setters (slider drag: fontSize / lineHeight /
///     brightness / warmth / followSystemOffset / minPhysicalBrightness /
///     backgroundColor) update **in-memory state synchronously** and fire
///     `notifyListeners` immediately so UI reacts on the frame.
///   - The SharedPreferences disk write is coalesced through a 300 ms
///     [Debouncer] keyed by pref name.  A 10-second slider wiggle that used
///     to produce ~60 writes/s now collapses to one write at the end of the
///     gesture, respecting AGENTS.md §2.4 ("滑块类连续输入的 setter 使用
///     Debouncer(300ms) 批量落盘").
///   - [flushPendingWrites] must be called before the app backgrounds / the
///     reader pops, so no user settings are lost on a cold kill.
class ReaderPreferencesService extends ChangeNotifier {
  ReaderPreferencesService();

  SharedPreferences? _prefs;

  // How a book is set until the reader changes it: the usual Chinese page,
  // with indented, justified paragraphs.
  static const double defaultFontSize = 18.0;
  static const double defaultLineHeight = 1.75;
  static const double _defaultMarginOffset = 0;
  static const double _defaultParagraphSpacing = 0.6;
  static const bool _defaultFirstLineIndent = true;
  static const bool _defaultJustify = true;

  // 默认配置
  PageTurnMode _pageTurnMode = PageTurnMode.swipe;
  PageAnimation _pageAnimation = PageAnimation.fade;

  // Reader display settings
  double _fontSize = defaultFontSize;
  double _lineHeight = defaultLineHeight;
  Color _backgroundColor = NyanColors.readerPaperDefault;

  /// When true the reading canvas follows the app theme (cream in light, Sumi
  /// in dark) and [_backgroundColor] is only the remembered manual pick.
  bool _backgroundFollowsTheme = true;
  double? _brightness;
  double _warmth = 0.0; // 0.0 (Cool/None) to 1.0 (Max Warmth)
  double _minPhysicalBrightness = 0.10; // User preferred hardware floor
  double _followSystemOffset = 0.0; // +/- offset from system brightness

  /// When true the reading body uses Noto Serif SC; otherwise Noto Sans SC.
  bool _useSerif = false;

  // The user's own font: stored file (also its family) and display name.
  String? _customFontFile;
  String? _customFontName;
  bool _useCustomFont = false;
  bool _customFontLoaded = false;

  double _marginOffset = _defaultMarginOffset;
  double _paragraphSpacing = _defaultParagraphSpacing;
  bool _firstLineIndent = _defaultFirstLineIndent;
  bool _justify = _defaultJustify;

  /// When false, the left-edge vertical drag gesture to adjust brightness is
  /// ignored (reduces accidental drags while still allowing sheet controls).
  bool _edgeBrightnessGestureEnabled = true;

  /// Screen stays on while reading (until idle, see ReadingWakeLock).
  bool _keepScreenOn = true;

  /// System bars are hidden while the reader's own controls are.
  bool _immersive = true;

  /// Off by default: it takes the volume keys away from music and audiobooks.
  bool _volumeKeysTurnPages = false;

  /// Encodings picked by hand, by book id. Kept here rather than on the book
  /// row because it only says how to display the file.
  Map<String, String> _txtEncodings = {};

  // Coalesced-write state.  Keyed by SharedPreferences key so that a second
  // write to the same key supersedes the first (no write amplification).
  final Map<String, _PendingPrefWrite> _pendingWrites = {};
  final Debouncer _writeDebouncer =
      Debouncer(delay: const Duration(milliseconds: 300));
  bool _disposed = false;

  // Getters
  PageTurnMode get pageTurnMode => _pageTurnMode;
  PageAnimation get pageAnimation => _pageAnimation;
  double get fontSize => _fontSize;
  double get lineHeight => _lineHeight;
  Color get backgroundColor => _backgroundColor;
  bool get backgroundFollowsTheme => _backgroundFollowsTheme;
  double? get brightness => _brightness;
  double get warmth => _warmth;
  double get minPhysicalBrightness => _minPhysicalBrightness;
  double get followSystemOffset => _followSystemOffset;

  bool get useSerif => _useSerif;
  double get marginOffset => _marginOffset;
  double get paragraphSpacing => _paragraphSpacing;
  bool get firstLineIndent => _firstLineIndent;
  bool get justify => _justify;

  /// Name of the imported font, or null when there is none to offer.
  String? get customFontName => _customFontLoaded ? _customFontName : null;

  /// Family to read in, or null for the built-in sans/serif choice.
  String? get customFontFamily =>
      _useCustomFont && _customFontLoaded ? _customFontFile : null;

  /// Everything that moves lines on the page; compare to detect a reflow.
  Object get textLayoutKey => (
        _fontSize,
        _lineHeight,
        _useSerif,
        customFontFamily,
        _marginOffset,
        _paragraphSpacing,
        _firstLineIndent,
        _justify,
      );
  bool get keepScreenOn => _keepScreenOn;
  bool get immersive => _immersive;
  bool get volumeKeysTurnPages => _volumeKeysTurnPages;

  TxtEncoding txtEncodingFor(String bookId) =>
      TxtEncoding.values.asNameMap()[_txtEncodings[bookId]] ?? TxtEncoding.auto;
  bool get edgeBrightnessGestureEnabled => _edgeBrightnessGestureEnabled;

  /// Returns the gamma-corrected brightness value (0.0 - 1.0)
  /// Input: Linear slider value (0.0 - 1.0)
  /// Output: Perceptual brightness (Power 2.2 curve)
  double getPerceptualBrightness(double sliderValue) {
    if (sliderValue <= 0) return 0.0;
    if (sliderValue >= 1) return 1.0;
    // Gamma 2.2 approximation
    return sliderValue *
        sliderValue; // Using 2.0 (quadratic) for slightly better performance/feel on mobile
  }

  // 初始化服务
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _loadPreferences();
    final font = _customFontFile;
    // Before the first page is laid out, or it would reflow on arrival.
    if (font != null) _customFontLoaded = await ReaderFontStore.load(font);
  }

  // 从持久化存储加载配置
  void _loadPreferences() {
    final turnModeIndex =
        _prefs?.getInt('page_turn_mode') ?? PageTurnMode.swipe.index;
    final animationIndex =
        _prefs?.getInt('page_animation') ?? PageAnimation.fade.index;

    _pageTurnMode = PageTurnMode
        .values[turnModeIndex.clamp(0, PageTurnMode.values.length - 1)];
    _pageAnimation = PageAnimation
        .values[animationIndex.clamp(0, PageAnimation.values.length - 1)];

    // Load reader display settings
    _fontSize = _prefs?.getDouble('reader_font_size') ?? defaultFontSize;
    _lineHeight =
        _prefs?.getDouble('reader_line_height') ?? defaultLineHeight;
    final bgColorInt = _prefs?.getInt('reader_background_color');
    if (bgColorInt != null) {
      _backgroundColor = Color(bgColorInt);
    }
    // Upgrade path: only the untouched factory canvas starts out following the
    // app theme. Any colour a user tapped before this flag existed counts as
    // an explicit pick and stays manual — including the old Cream swatch
    // (#F7F5EF), so their canvas does not shift on upgrade.
    _backgroundFollowsTheme =
        _prefs?.getBool('reader_background_follows_theme') ??
            (_backgroundColor == NyanColors.readerPaperDefault);
    _brightness = _prefs?.getDouble('reader_brightness');
    _warmth = _prefs?.getDouble('reader_warmth') ?? 0.0;
    _minPhysicalBrightness =
        _prefs?.getDouble('reader_min_physical_brightness') ?? 0.10;
    _followSystemOffset =
        _prefs?.getDouble('reader_follow_system_offset') ?? 0.0;
    _edgeBrightnessGestureEnabled =
        _prefs?.getBool('reader_edge_brightness_gesture_enabled') ?? true;
    _useSerif = _prefs?.getBool('reader_use_serif') ?? false;
    _customFontFile = _prefs?.getString('reader_custom_font_file');
    _customFontName = _prefs?.getString('reader_custom_font_name');
    _useCustomFont = _prefs?.getBool('reader_use_custom_font') ?? false;
    _marginOffset =
        _prefs?.getDouble('reader_margin_offset') ?? _defaultMarginOffset;
    _paragraphSpacing = _prefs?.getDouble('reader_paragraph_spacing') ??
        _defaultParagraphSpacing;
    _firstLineIndent =
        _prefs?.getBool('reader_first_line_indent') ?? _defaultFirstLineIndent;
    _justify = _prefs?.getBool('reader_justify') ?? _defaultJustify;
    _keepScreenOn = _prefs?.getBool('reader_keep_screen_on') ?? true;
    _immersive = _prefs?.getBool('reader_immersive') ?? true;
    _volumeKeysTurnPages =
        _prefs?.getBool('reader_volume_keys_turn_pages') ?? false;
    final encodings = _prefs?.getString('reader_txt_encodings');
    if (encodings != null) {
      try {
        _txtEncodings = Map<String, String>.from(jsonDecode(encodings) as Map);
      } catch (e) {
        debugPrint('Discarding malformed TXT encodings: ${e.runtimeType}');
      }
    }
  }

  /// What a backup carries: how reading looks and behaves. Brightness belongs
  /// to one screen and the user's own font is a file, so neither is in here.
  /// The checks keep a damaged backup from storing a value of another type,
  /// which would throw on every launch.
  static final Map<String, bool Function(Object?)> _portable = {
    'page_turn_mode': _index(PageTurnMode.values.length),
    'page_animation': _index(PageAnimation.values.length),
    'reader_font_size': _between(8, 64),
    'reader_line_height': _between(1, 4),
    'reader_background_color': (v) => v is int,
    'reader_background_follows_theme': _isBool,
    'reader_warmth': _between(0, 1),
    'reader_use_serif': _isBool,
    'reader_margin_offset': _between(-64, 64),
    'reader_paragraph_spacing': _between(0, 5),
    'reader_first_line_indent': _isBool,
    'reader_justify': _isBool,
    'reader_keep_screen_on': _isBool,
    'reader_immersive': _isBool,
    'reader_volume_keys_turn_pages': _isBool,
    'reader_edge_brightness_gesture_enabled': _isBool,
  };

  static bool _isBool(Object? v) => v is bool;
  static bool Function(Object?) _index(int length) =>
      (v) => v is int && v >= 0 && v < length;
  static bool Function(Object?) _between(double min, double max) =>
      (v) => v is double && v >= min && v <= max;

  /// The settings the user has changed, for a backup.
  Future<Map<String, Object>> exportSettings() async {
    await flushPendingWrites();
    return {
      for (final key in _portable.keys)
        if (_prefs?.get(key) case final Object value) key: value,
    };
  }

  /// Takes over settings from a backup, except those already chosen here.
  Future<void> importSettings(Map<String, dynamic> settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await flushPendingWrites();
    for (final MapEntry(:key, value: isValid) in _portable.entries) {
      final value = settings[key];
      if (prefs.containsKey(key) || !isValid(value)) continue;
      _pendingWrites[key] = _PendingPrefWrite.value(value as Object);
    }
    await flushPendingWrites();
    _loadPreferences();
    notifyListeners();
  }

  // 设置翻页方式
  Future<void> setPageTurnMode(PageTurnMode mode) async {
    if (_pageTurnMode == mode) return;

    _pageTurnMode = mode;
    _schedulePrefWrite('page_turn_mode', mode.index);
    notifyListeners();
  }

  // 设置翻页动画
  Future<void> setPageAnimation(PageAnimation animation) async {
    if (_pageAnimation == animation) return;

    _pageAnimation = animation;
    _schedulePrefWrite('page_animation', animation.index);
    notifyListeners();
  }

  // Set font size
  Future<void> setFontSize(double size) async {
    if (_fontSize == size) return;
    _fontSize = size;
    _schedulePrefWrite('reader_font_size', size);
    notifyListeners();
  }

  // Set line height
  Future<void> setLineHeight(double height) async {
    if (_lineHeight == height) return;
    _lineHeight = height;
    _schedulePrefWrite('reader_line_height', height);
    notifyListeners();
  }

  // Set background color
  Future<void> setBackgroundColor(Color color) async {
    // A manual pick always ends "follow app theme", even when the colour is
    // the one already stored — so only bail out when nothing would change.
    if (_backgroundColor == color && !_backgroundFollowsTheme) return;
    _backgroundColor = color;
    _backgroundFollowsTheme = false;
    // toARGB32() 返回与 Flutter 3.27 前 Color.value 相同的 32-bit int，
    // 因此不会破坏老用户已经持久化的 'reader_background_color' 字段。
    _schedulePrefWrite('reader_background_color', color.toARGB32());
    _schedulePrefWrite('reader_background_follows_theme', false);
    notifyListeners();
  }

  /// Switches the reading canvas between "follow app theme" and the stored
  /// manual colour. The manual colour itself is left untouched.
  Future<void> setBackgroundFollowsTheme(bool value) async {
    if (_backgroundFollowsTheme == value) return;
    _backgroundFollowsTheme = value;
    _schedulePrefWrite('reader_background_follows_theme', value);
    notifyListeners();
  }

  /// Back to the factory canvas: following the app theme, with the stored
  /// manual colour cleared too, so turning the switch off later does not
  /// resurrect an old pick.
  Future<void> resetBackground() async {
    if (_backgroundFollowsTheme &&
        _backgroundColor == NyanColors.readerPaperDefault) {
      return;
    }
    _backgroundColor = NyanColors.readerPaperDefault;
    _backgroundFollowsTheme = true;
    _schedulePrefWrite(
        'reader_background_color', NyanColors.readerPaperDefault.toARGB32());
    _schedulePrefWrite('reader_background_follows_theme', true);
    notifyListeners();
  }

  // Set brightness
  Future<void> setBrightness(double? b) async {
    if (_brightness == b) return;
    _brightness = b;

    if (b == null) {
      _schedulePrefRemove('reader_brightness');
    } else {
      _schedulePrefWrite('reader_brightness', b);
    }
    notifyListeners();
  }

  // Set warmth
  Future<void> setWarmth(double w) async {
    if (_warmth == w) return;
    _warmth = w;
    _schedulePrefWrite('reader_warmth', w);
    notifyListeners();
  }

  // Set min physical brightness
  Future<void> setMinPhysicalBrightness(double min) async {
    if (_minPhysicalBrightness == min) return;
    _minPhysicalBrightness = min;
    _schedulePrefWrite('reader_min_physical_brightness', min);
    notifyListeners();
  }

  // Set follow system offset
  Future<void> setFollowSystemOffset(double offset) async {
    if (_followSystemOffset == offset) return;
    _followSystemOffset = offset;
    _schedulePrefWrite('reader_follow_system_offset', offset);
    notifyListeners();
  }

  /// Enables or disables the in-reader left-edge vertical brightness gesture.
  Future<void> setEdgeBrightnessGestureEnabled(bool value) async {
    if (_edgeBrightnessGestureEnabled == value) return;
    _edgeBrightnessGestureEnabled = value;
    _schedulePrefWrite('reader_edge_brightness_gesture_enabled', value);
    notifyListeners();
  }

  Future<void> setKeepScreenOn(bool value) async {
    if (_keepScreenOn == value) return;
    _keepScreenOn = value;
    _schedulePrefWrite('reader_keep_screen_on', value);
    notifyListeners();
  }

  Future<void> setImmersive(bool value) async {
    if (_immersive == value) return;
    _immersive = value;
    _schedulePrefWrite('reader_immersive', value);
    notifyListeners();
  }

  Future<void> setVolumeKeysTurnPages(bool value) async {
    if (_volumeKeysTurnPages == value) return;
    _volumeKeysTurnPages = value;
    _schedulePrefWrite('reader_volume_keys_turn_pages', value);
    notifyListeners();
  }

  Future<void> setTxtEncoding(String bookId, TxtEncoding encoding) async {
    if (txtEncodingFor(bookId) == encoding) return;
    if (encoding == TxtEncoding.auto) {
      _txtEncodings.remove(bookId);
    } else {
      _txtEncodings[bookId] = encoding.name;
    }
    _schedulePrefWrite('reader_txt_encodings', jsonEncode(_txtEncodings));
    notifyListeners();
  }

  // Set serif mode
  Future<void> setUseSerif(bool value) async {
    if (_useSerif == value && !_useCustomFont) return;
    _useSerif = value;
    _useCustomFont = false;
    _schedulePrefWrite('reader_use_serif', value);
    _schedulePrefWrite('reader_use_custom_font', false);
    notifyListeners();
  }

  /// Reads in the imported font, if there is one.
  Future<void> selectCustomFont() async {
    if (_useCustomFont || !_customFontLoaded) return;
    _useCustomFont = true;
    _schedulePrefWrite('reader_use_custom_font', true);
    notifyListeners();
  }

  /// Lets the user pick a font file and switches to it. Throws when the file
  /// cannot be used; does nothing when they cancel.
  Future<void> importCustomFont() async {
    final font = await ReaderFontStore.import();
    if (font == null || _disposed) return;
    _customFontFile = font.file;
    _customFontName = font.name;
    _customFontLoaded = true;
    _useCustomFont = true;
    _schedulePrefWrite('reader_custom_font_file', font.file);
    _schedulePrefWrite('reader_custom_font_name', font.name);
    _schedulePrefWrite('reader_use_custom_font', true);
    notifyListeners();
  }

  Future<void> setMarginOffset(double value) async {
    if (_marginOffset == value) return;
    _marginOffset = value;
    _schedulePrefWrite('reader_margin_offset', value);
    notifyListeners();
  }

  Future<void> setParagraphSpacing(double value) async {
    if (_paragraphSpacing == value) return;
    _paragraphSpacing = value;
    _schedulePrefWrite('reader_paragraph_spacing', value);
    notifyListeners();
  }

  Future<void> setFirstLineIndent(bool value) async {
    if (_firstLineIndent == value) return;
    _firstLineIndent = value;
    _schedulePrefWrite('reader_first_line_indent', value);
    notifyListeners();
  }

  Future<void> setJustify(bool value) async {
    if (_justify == value) return;
    _justify = value;
    _schedulePrefWrite('reader_justify', value);
    notifyListeners();
  }

  static const _textKeys = [
    'reader_font_size',
    'reader_line_height',
    'reader_use_serif',
    'reader_use_custom_font',
    'reader_margin_offset',
    'reader_paragraph_spacing',
    'reader_first_line_indent',
    'reader_justify',
  ];

  void _resetTextFields() {
    _fontSize = defaultFontSize;
    _lineHeight = defaultLineHeight;
    _useSerif = false;
    _useCustomFont = false;
    _marginOffset = _defaultMarginOffset;
    _paragraphSpacing = _defaultParagraphSpacing;
    _firstLineIndent = _defaultFirstLineIndent;
    _justify = _defaultJustify;
  }

  /// Everything on the Text tab back to its default, in one step so the book
  /// is laid out once. An imported font stays available. TXT encodings are
  /// about reading a file at all, so they are left alone.
  void resetTextToDefaults() {
    _resetTextFields();
    _textKeys.forEach(_schedulePrefRemove);
    notifyListeners();
  }

  // 重置为默认配置
  Future<void> resetToDefaults() async {
    _pageTurnMode = PageTurnMode.swipe;
    _pageAnimation = PageAnimation.fade;
    _resetTextFields();
    _backgroundColor = NyanColors.readerPaperDefault;
    _backgroundFollowsTheme = true;
    _warmth = 0.0;
    _followSystemOffset = 0.0;

    // Reset is an atomic user-intent: drop any in-flight continuous-slider
    // writes so we don't resurrect them half a second later, then persist
    // the defaults straight to disk.
    _writeDebouncer.cancel();
    _pendingWrites.clear();

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setInt('page_turn_mode', PageTurnMode.swipe.index);
      await prefs.setInt('page_animation', PageAnimation.fade.index);
      await prefs.setInt('reader_background_color',
          NyanColors.readerPaperDefault.toARGB32());
      await prefs.setBool('reader_background_follows_theme', true);
      await prefs.setDouble('reader_warmth', 0.0);
      await prefs.setDouble('reader_follow_system_offset', 0.0);
      for (final key in _textKeys) {
        await prefs.remove(key);
      }
    }

    notifyListeners();
  }

  /// Flush any pending SharedPreferences writes immediately.  Call this
  /// before the app backgrounds or the reader pops so a cold kill does not
  /// eat the last 300 ms worth of settings drag.
  Future<void> flushPendingWrites() async {
    _writeDebouncer.cancel();
    await _flushPendingWrites();
  }

  // --- Internal coalescing helpers ---

  void _schedulePrefWrite(String key, Object value) {
    if (_disposed) return;
    _pendingWrites[key] = _PendingPrefWrite.value(value);
    _writeDebouncer.run(() => unawaited(_flushPendingWrites()));
  }

  void _schedulePrefRemove(String key) {
    if (_disposed) return;
    _pendingWrites[key] = _PendingPrefWrite.delete();
    _writeDebouncer.run(() => unawaited(_flushPendingWrites()));
  }

  Future<void> _flushPendingWrites() async {
    final prefs = _prefs;
    if (prefs == null || _pendingWrites.isEmpty) return;

    // Snapshot & clear first so any writer firing during disk await goes
    // into a fresh batch rather than racing with this flush.
    final snapshot = Map<String, _PendingPrefWrite>.from(_pendingWrites);
    _pendingWrites.clear();

    for (final entry in snapshot.entries) {
      final key = entry.key;
      final write = entry.value;
      try {
        if (write.remove) {
          await prefs.remove(key);
          continue;
        }
        final value = write.value;
        if (value is double) {
          await prefs.setDouble(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is String) {
          await prefs.setString(key, value);
        } else {
          debugPrint(
              'ReaderPreferencesService: unsupported pref type for "$key": ${value.runtimeType}');
        }
      } catch (e) {
        debugPrint('ReaderPreferencesService: pref write for "$key" failed: $e');
      }
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      super.dispose();
      return;
    }
    _disposed = true;
    // Best-effort final flush; fire-and-forget because dispose() is sync.
    _writeDebouncer.cancel();
    unawaited(_flushPendingWrites());
    _writeDebouncer.dispose();
    super.dispose();
  }
}
