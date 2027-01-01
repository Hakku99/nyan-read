import 'package:flutter/material.dart';

class NyanColors {
  const NyanColors._();

  static const Color creamBackground = Color(0xFFF6F3EA);
  static const Color creamSurface = Color(0xFFFFFDF8);
  static const Color creamSurfaceMuted = Color(0xFFF1ECDD);
  static const Color creamPrimary = Color(0xFF6E7A55);
  static const Color creamPrimaryDeep = Color(0xFF5A6644);
  static const Color creamTextMain = Color(0xFF3F3A34);
  static const Color creamTextSecondary = Color(0xFF5F5950);
  // Darkened from #706A5A to ensure ≥5:1 WCAG AA margin on creamBackground/creamSurface.
  static const Color creamTextMuted = Color(0xFF6B6559);
  static const Color creamDivider = Color(0xFFE5DED2);
  static const Color creamSuccess = Color(0xFF4F6B1E);

  // ── Sumi Dark — v6 MONO ladder (design-system handoff 2026-06) ───────────
  // Ground-up redesign OFF the matcha/olive family: surfaces are a TRUE-NEUTRAL
  // grey ladder (zero brown, zero green), and the accent is MONO — an off-white.
  // Matcha is a Cream-Light-only brand color; the dark theme has no chromatic
  // brand accent at all. Depth is carried by TONE (steps ~1.5:1) + a neutral
  // hairline ring; no pure black/white.
  //   bg #121212 (page void) < surfaceMuted #181818 (recessed track) <
  //   surface #1E1E1E (flat cards/bars) < surfaceRaised #303030 (FLOATING:
  //   dialogs/sheets/popovers/docks/bars — clears the void AND the #242424
  //   reading canvas) < overlayField #3A3A3A (field/tray/inner card NESTED
  //   inside a floating overlay — steps UP, never a dark hole).
  // Source: colors_and_type.css [data-theme="sumi"]; HANDOFF-flutter.md §2.
  static const Color inkNightBackground = Color(0xFF121212);
  static const Color inkNightSurface = Color(0xFF1E1E1E);
  static const Color inkNightSurfaceMuted = Color(0xFF181818);
  static const Color inkNightSurfaceRaised = Color(0xFF303030);
  static const Color inkNightOverlayField = Color(0xFF3A3A3A);
  // Accent — MONO / off-white. "Color" is light-on-dark; hierarchy is
  // fill / outline / weight, not hue.
  static const Color inkNightPrimary = Color(0xFFE2E2E2);
  static const Color inkNightPrimaryDeep = Color(0xFFF4F4F4);
  // Solid button background carries a DARK ink label (inverse of Cream Light).
  static const Color inkNightPrimaryFill = Color(0xFFECECEC);
  static const Color inkNightOnPrimary = Color(0xFF1A1A1A);
  // Selection check + cover ring — off-white in the dark.
  static const Color inkNightSelectFill = Color(0xFFECECEC);
  static const Color inkNightTextMain = Color(0xFFECECEC);
  static const Color inkNightTextSecondary = Color(0xFFABABAB);
  // #8A8A8A clears WCAG AA (~4.5:1) on the neutral surface ladder.
  static const Color inkNightTextMuted = Color(0xFF8A8A8A);
  static const Color inkNightDivider = Color(0xFF333333);
  // Explicit card edge / raised hairline ring — crisp against the void.
  static const Color inkNightBorder = Color(0xFF474747);
  // Semantic success stays green (not a brand accent).
  static const Color inkNightSuccess = Color(0xFF8FBF8F);

  static const Color highlightYellow = Color(0xFFF2E58A);
  static const Color highlightGreen = Color(0xFFA8D18D);
  static const Color highlightBlue = Color(0xFF9EC5E8);
  static const Color highlightPink = Color(0xFFE8A0BF);
  static const Color highlightOrange = Color(0xFFF2BE7E);
  static const Color readerInfoBlue = Color(0xFF7FABAC);

  // Warm-clay error palette (design-system handoff 2026-06): a desaturated
  // terracotta that shares the warm-paper chroma, so errors read as calm and
  // on-brand rather than clinical Material red. Source: colors_and_type.css
  // --error-* (light + sumi).
  static const Color errorBackgroundLight = Color(0xFFFBF2EC);
  static const Color errorPrimaryLight = Color(0xFF9C5C49);
  static const Color errorSecondaryLight = Color(0xFF8A6A55);
  static const Color errorAccentLight = Color(0xFFECD9CC);

  // Sumi v6: bg/accent raised in luminance so a danger tile clearly LIFTS off
  // the #121212 void; clay is the one chromatic color kept in the dark.
  static const Color errorBackgroundDark = Color(0xFF3A2420);
  static const Color errorPrimaryDark = Color(0xFFE59B85);
  static const Color errorSecondaryDark = Color(0xFFD29A83);
  static const Color errorAccentDark = Color(0xFF573730);

  // Destructive-button fill + its label. errorFill background is theme-specific
  // (light reuses errorPrimaryLight); onErrorFill is cream-on-fill in BOTH
  // themes. Source: colors_and_type.css --error-fill / --nyan-on-error.
  static const Color errorFillDark = Color(0xFFC24A38);
  static const Color onErrorFill = Color(0xFFFBF3E6);

  // ===========================================================================
  // Reader runtime defaults (出厂默认的阅读画布色；用户可在阅读设置中覆盖)
  // ===========================================================================
  static const Color readerPaperDefault = Color(0xFFFDFCF8);

  // Stored ids of the reading backgrounds, compared with what users saved: do
  // not change them. The default and Sumi are painted as [paperLight] and
  // [paperDark], see ReaderSettingsManager.paintedCanvas.
  static const Color readerBgCream = Color(0xFFF7F5EF);
  static const Color readerBgSepia = Color(0xFFEDE3C7);
  static const Color readerBgSumi = Color(0xFF242424);
  static const Color readerBgCharcoal = Color(0xFF141414);
  static const Color readerBgSepiaRaised = Color(0xFFF7F0DE);
  static const Color readerBgCharcoalRaised = Color(0xFF242321);

  // ===========================================================================
  // Palette of AGENTS.md §4.2.1. The reader uses it already, see
  // [readerNyanTheme]; the other pages follow one by one.
  // ===========================================================================
  static const Color paperLightBackground = Color(0xFFEEF0EA);
  static const Color paperLight = Color(0xFFF7F6F0);
  static const Color paperLightRaised = Color(0xFFFDFCF8);
  static const Color paperLightMuted = Color(0xFFE4E7DF);
  static const Color paperLightText = Color(0xFF23271F);
  static const Color paperLightTextSecondary = Color(0xFF5C6256);
  static const Color paperLightBorder = Color(0xFF7F8675);
  static const Color paperLightPrimary = Color(0xFF5D6D40);
  static const Color paperLightOnPrimary = Color(0xFFF7F6F0);
  static const Color paperLightError = Color(0xFF9C4A38);

  static const Color paperDarkBackground = Color(0xFF1C1A17);
  static const Color paperDark = Color(0xFF26231F);
  static const Color paperDarkRaised = Color(0xFF353029);
  static const Color paperDarkMuted = Color(0xFF302C27);
  static const Color paperDarkText = Color(0xFFDDD5C7);
  static const Color paperDarkTextSecondary = Color(0xFFA8A092);
  static const Color paperDarkBorder = Color(0xFF7D7568);
  static const Color paperDarkPrimary = Color(0xFFA9B98A);
  static const Color paperDarkOnPrimary = Color(0xFF1C1F16);
  static const Color paperDarkError = Color(0xFFE09A86);

  /// Covers of books without a picture (AGENTS.md §4.3).
  static const Color coverPaper = Color(0xFFFBF8F0);

  /// Their spines; the same in light and dark.
  static const List<Color> spines = [
    Color(0xFF7E8C95),
    Color(0xFFB08F80),
    Color(0xFF8E9A78),
    Color(0xFF9B8C99),
    Color(0xFF7F9C9A),
    Color(0xFF8A877C),
  ];

  /// Top edge of a bottom sheet on the old dark look.
  static const Color sheetCatchLight = Color(0x0DFFFFFF);

  /// Behind bottom sheets.
  static const Color sheetScrim = Color(0x57282420);

  /// Behind the reader's chapter list and dialogs.
  static const Color readerScrim = Color(0x73000000);

  /// Yellow is too light to read as a label on the notes page.
  static const Color highlightInkYellow = Color(0xFFD8C06B);

  // ===========================================================================
  // Inline shadow tints (用于 const BoxShadow 初始化；非 const 场景请用
  // NyanShadows.subtle / lightCard 工具)
  // ===========================================================================
  /// ~8% 纯黑 — NyanOverlayStyle.dialogShadow 外层。
  static const Color overlayShadowDialogOuter = Color(0x14000000);

  /// ~3% 纯黑 — NyanOverlayStyle.dialogShadow 内层。
  static const Color overlayShadowDialogInner = Color(0x08000000);

  /// ~6% 纯黑 — NyanOverlayStyle.loadingShadow 外层。
  static const Color overlayShadowLoadingOuter = Color(0x10000000);

  /// ~2% 纯黑 — NyanOverlayStyle.loadingShadow 内层。
  static const Color overlayShadowLoadingInner = Color(0x06000000);

  // ===========================================================================
  // Overlay micro-palette (NyanOverlayStyle + NyanConfirmDialog + NyanDialogOptionRow)
  // 这些是"顶层浮层"专属的暖米色 + 朴素褐的微调色，独立于主题 surface/divider。
  // ===========================================================================
  /// 顶层浮层的纸面基色（creamSurface 之上再加一层暖白）。
  static const Color overlayCreamSurface = Color(0xFFFCFBF7);

  /// 嵌入式凹陷层表面（选项行、展开区）。
  static const Color overlayRecessedSurface = Color(0xFFF8F6F0);

  /// 未选中项的边框/分隔线。
  static const Color overlayOptionBorder = Color(0xFFEAE5DD);

  /// 危险/破坏动作强调色 — 暗色主题用暖褐。
  static const Color destructiveWarmDark = Color(0xFFB69A8D);

  /// 危险/破坏动作强调色 — 亮色主题用深一级的暖褐。
  static const Color destructiveWarmLight = Color(0xFFA4877C);

  /// NyanConfirmDialog 的破坏按钮底色（抹茶暖一级）。
  static const Color confirmOliveFill = Color(0xFFA3AB8B);

  /// NyanConfirmDialog badge 图标色。
  static const Color confirmBadgeIcon = Color(0xFF9A8578);

  /// NyanConfirmDialog badge 薄荷描边（~42% alpha）。
  static const Color confirmBadgeBorder = Color(0x6BDCE4D3);

  // ===========================================================================
  // Privacy PIN overlay — dark takeover ink (U16 handoff)
  // The full-screen PIN overlay's DARK variant uses bespoke ink literals that
  // sit OUTSIDE both NyanTheme presets, matching the U16 mock exactly (the mock
  // hardcodes #1D211E / #E8E1D5 rather than the standard sumi tokens
  // #181B16 / #ECE6DB). Referenced directly only by the PIN overlay widgets.
  // Source: screens/bundle4.jsx `PinOverlay` (dark branch).
  // ===========================================================================
  /// Dark takeover page-void background (mock `bg`, dark branch).
  static const Color pinOverlayInkBackground = Color(0xFF1D211E);

  /// Dark takeover foreground ink — title, dots, keypad glyphs (mock `fg`).
  static const Color pinOverlayInk = Color(0xFFE8E1D5);

  static const Color white = Colors.white;
  static const Color transparent = Colors.transparent;
}
