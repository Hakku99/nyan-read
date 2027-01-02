import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nyan_colors.dart';
import 'nyan_radius.dart';
import 'nyan_spacing.dart';
import 'nyan_typography.dart';

enum ThemePreset {
  creamLight,
  sumiDark,
  /// Follows the device's light/dark mode setting via [ThemeMode.system].
  matchSystem,
}

@immutable
class NyanTheme extends ThemeExtension<NyanTheme> {
  final ThemePreset preset;
  final String name;
  final Color primary;
  final Color primaryDeep;
  final Color surface;
  final Color surfaceMuted;

  /// Highest elevation tier — dialogs, bottom sheets, popovers, menus.
  /// In Sumi Dark this is one ladder step lighter than [surface] (`#2E342B`);
  /// in Cream Light it reuses [surface] (the elevation ladder is dark-only —
  /// light lift is carried by the soft `lightCard` shadow instead).
  final Color surfaceRaised;

  /// A field / tray / inner card NESTED inside a floating overlay (e.g. a
  /// reader-settings `Knob` inside the dock-sheet). In Sumi Dark it steps one
  /// rung ABOVE [surfaceRaised] (`#3A3A3A`) so inputs never sink into a
  /// near-black hole; in Cream Light it reuses [surfaceMuted] (the recessed
  /// muted fill — Sumi is the only theme that has to lift it).
  final Color overlayField;
  final Color background;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color divider;
  final Color borderColor;
  final Brightness brightness;
  final Color primaryButtonBackground;
  final Color primaryButtonForeground;
  final Color successColor;
  final Color warningColor;
  final Color infoColor;
  final Color errorBackgroundColor;
  final Color errorPrimaryTextColor;
  final Color errorSecondaryTextColor;
  final Color errorAccentColor;
  final Color fabBackground;
  final Color fabForeground;

  /// True on the look of AGENTS.md §4. Shared components draw both looks while
  /// pages move over one by one; remove this once all of them have.
  final bool paper;

  static const Color creamRecess = NyanColors.creamSurfaceMuted;

  const NyanTheme({
    required this.preset,
    required this.name,
    required this.primary,
    required this.primaryDeep,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceRaised,
    required this.overlayField,
    required this.background,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.divider,
    required this.borderColor,
    required this.brightness,
    required this.primaryButtonBackground,
    required this.primaryButtonForeground,
    required this.successColor,
    required this.warningColor,
    required this.infoColor,
    required this.errorBackgroundColor,
    required this.errorPrimaryTextColor,
    required this.errorSecondaryTextColor,
    required this.errorAccentColor,
    required this.fabBackground,
    required this.fabForeground,
    this.paper = false,
  });

  Color get onPrimary => paper
      ? primaryButtonForeground
      : brightness == Brightness.dark
      ? NyanColors.inkNightOnPrimary
      : NyanColors.white;
  Color get onSecondary => NyanColors.white;
  // Cream-on-fill in BOTH themes — destructive fills are always dark-clay.
  Color get onError => NyanColors.onErrorFill;
  Color get inverseBorder => brightness == Brightness.dark
      ? NyanColors.white.withValues(alpha: 0.08)
      : divider;

  /// Edge of what floats over the page (dialogs, sheets, popovers): soft, as
  /// the raised paper and its shadow already tell the layers apart.
  Color get floatingEdge =>
      paper ? Color.lerp(surface, textPrimary, 0.09)! : divider;

  /// Track of a switch that is off. Faint on purpose: off asks for no
  /// attention, and the side the thumb is on shows the state.
  Color get switchOff => paper
      ? Color.lerp(surface, borderColor, 0.45)!
      : Color.lerp(
          divider,
          brightness == Brightness.dark
              ? NyanColors.paperDarkBorder
              : NyanColors.paperLightBorder,
          0.3,
        )!;

  /// Dims the page below a dialog or a sheet.
  Color get scrim => brightness == Brightness.dark
      ? NyanColors.readerScrim
      : NyanColors.sheetScrim;

  ThemeData get themeData {
    final transparentSurface = surface.withValues(alpha: 0);
    final inputRadius = paper ? NyanRadius.paperControl : NyanRadius.input;
    final sheetRadius = paper ? NyanRadius.paperDialog : NyanRadius.sheet;
    final panelRadius = paper ? NyanRadius.paperDialog : NyanRadius.panel;
    final softError = brightness == Brightness.dark
        ? errorSecondaryTextColor
        : errorPrimaryTextColor;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: accent,
      onSecondary: onSecondary,
      error: softError,
      onError: onError,
      surface: surface,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: NyanTypography.uiFontFamily,
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[this],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimary),
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: NyanSpacing.space4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NyanRadius.card),
          side: BorderSide(
            color: inverseBorder,
            width: brightness == Brightness.dark ? 0.5 : 1,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: fabBackground,
        foregroundColor: fabForeground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(inputRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryButtonBackground,
          foregroundColor: primaryButtonForeground,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(inputRadius),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: NyanSpacing.space24,
            vertical: NyanSpacing.space12,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brightness == Brightness.dark
              ? primary.withValues(alpha: 0.15)
              : primary,
          foregroundColor: brightness == Brightness.dark ? primary : onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(inputRadius),
            side: brightness == Brightness.dark
                ? BorderSide(color: primary.withValues(alpha: 0.5), width: 1)
                : BorderSide.none,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: NyanSpacing.space24,
            vertical: NyanSpacing.space12,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: TextStyle(
              fontWeight: paper ? FontWeight.w600 : FontWeight.bold),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Told from the paper by its tone, not by a line.
        fillColor: paper ? surfaceMuted : surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NyanSpacing.space16,
          vertical: NyanSpacing.space12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        labelStyle: TextStyle(color: textSecondary),
        // Without an outline there is no line for a label to sit on.
        floatingLabelBehavior: paper ? FloatingLabelBehavior.never : null,
        hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.7)),
      ),
      // Dialogs and sheets sit on the highest elevation tier (surfaceRaised).
      // In Cream Light this equals surface; in Sumi Dark it steps one ladder
      // level lighter (#2E342B) so they visually float above cards.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(sheetRadius),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(panelRadius),
        ),
      ),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return transparentSurface;
          }
          return divider.withValues(
              alpha: brightness == Brightness.dark ? 0.14 : 0.18);
        }),
        overlayColor: WidgetStatePropertyAll(transparentSurface),
      ),
      textTheme: NyanTypography.textTheme(
        textMain: textPrimary,
        textSecondary: textSecondary,
        meta: paper ? NyanTypography.small : NyanTypography.meta,
      ),
      iconTheme: IconThemeData(color: textPrimary),
      // Left out, a selection keeps the colour of the app's own theme, which
      // can be a light one around a dark page.
      textSelectionTheme: paper
          ? TextSelectionThemeData(
              cursorColor: primary,
              selectionHandleColor: primary,
              selectionColor: primary.withValues(alpha: 0.3),
            )
          : null,
      shadowColor: textPrimary,
    );
  }

  @override
  NyanTheme copyWith({
    ThemePreset? preset,
    String? name,
    Color? primary,
    Color? primaryDeep,
    Color? surface,
    Color? surfaceMuted,
    Color? surfaceRaised,
    Color? overlayField,
    Color? background,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? divider,
    Color? borderColor,
    Brightness? brightness,
    Color? primaryButtonBackground,
    Color? primaryButtonForeground,
    Color? successColor,
    Color? warningColor,
    Color? infoColor,
    Color? errorBackgroundColor,
    Color? errorPrimaryTextColor,
    Color? errorSecondaryTextColor,
    Color? errorAccentColor,
    Color? fabBackground,
    Color? fabForeground,
    bool? paper,
  }) {
    return NyanTheme(
      preset: preset ?? this.preset,
      name: name ?? this.name,
      primary: primary ?? this.primary,
      primaryDeep: primaryDeep ?? this.primaryDeep,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      overlayField: overlayField ?? this.overlayField,
      background: background ?? this.background,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      divider: divider ?? this.divider,
      borderColor: borderColor ?? this.borderColor,
      brightness: brightness ?? this.brightness,
      primaryButtonBackground:
          primaryButtonBackground ?? this.primaryButtonBackground,
      primaryButtonForeground:
          primaryButtonForeground ?? this.primaryButtonForeground,
      successColor: successColor ?? this.successColor,
      warningColor: warningColor ?? this.warningColor,
      infoColor: infoColor ?? this.infoColor,
      errorBackgroundColor: errorBackgroundColor ?? this.errorBackgroundColor,
      errorPrimaryTextColor:
          errorPrimaryTextColor ?? this.errorPrimaryTextColor,
      errorSecondaryTextColor:
          errorSecondaryTextColor ?? this.errorSecondaryTextColor,
      errorAccentColor: errorAccentColor ?? this.errorAccentColor,
      fabBackground: fabBackground ?? this.fabBackground,
      fabForeground: fabForeground ?? this.fabForeground,
      paper: paper ?? this.paper,
    );
  }

  @override
  NyanTheme lerp(ThemeExtension<NyanTheme>? other, double t) {
    if (other is! NyanTheme) {
      return this;
    }

    return NyanTheme(
      preset: t < 0.5 ? preset : other.preset,
      name: t < 0.5 ? name : other.name,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDeep: Color.lerp(primaryDeep, other.primaryDeep, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      overlayField: Color.lerp(overlayField, other.overlayField, t)!,
      background: Color.lerp(background, other.background, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      brightness: t < 0.5 ? brightness : other.brightness,
      primaryButtonBackground: Color.lerp(
          primaryButtonBackground, other.primaryButtonBackground, t)!,
      primaryButtonForeground: Color.lerp(
          primaryButtonForeground, other.primaryButtonForeground, t)!,
      successColor: Color.lerp(successColor, other.successColor, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
      infoColor: Color.lerp(infoColor, other.infoColor, t)!,
      errorBackgroundColor:
          Color.lerp(errorBackgroundColor, other.errorBackgroundColor, t)!,
      errorPrimaryTextColor:
          Color.lerp(errorPrimaryTextColor, other.errorPrimaryTextColor, t)!,
      errorSecondaryTextColor: Color.lerp(
        errorSecondaryTextColor,
        other.errorSecondaryTextColor,
        t,
      )!,
      errorAccentColor:
          Color.lerp(errorAccentColor, other.errorAccentColor, t)!,
      fabBackground: Color.lerp(fabBackground, other.fabBackground, t)!,
      fabForeground: Color.lerp(fabForeground, other.fabForeground, t)!,
      paper: t < 0.5 ? paper : other.paper,
    );
  }
}

final Map<ThemePreset, NyanTheme> themePresets = {
  ThemePreset.creamLight: const NyanTheme(
    preset: ThemePreset.creamLight,
    name: 'Cream Light',
    primary: NyanColors.creamPrimary,
    overlayField: NyanColors.creamSurfaceMuted,
    primaryDeep: NyanColors.creamPrimaryDeep,
    surface: NyanColors.creamSurface,
    surfaceMuted: NyanColors.creamSurfaceMuted,
    // D1: light has no distinct raised tone — reuse surface (ladder is dark-only).
    surfaceRaised: NyanColors.creamSurface,
    background: NyanColors.creamBackground,
    textPrimary: NyanColors.creamTextMain,
    textSecondary: NyanColors.creamTextSecondary,
    textMuted: NyanColors.creamTextMuted,
    accent: NyanColors.creamPrimaryDeep,
    divider: NyanColors.creamDivider,
    borderColor: NyanColors.creamDivider,
    brightness: Brightness.light,
    // creamPrimaryDeep gives ~6.0:1 vs creamSurface foreground (AA+); creamPrimary
    // was marginal at ~4.5:1 — Fix #2B.
    primaryButtonBackground: NyanColors.creamPrimaryDeep,
    primaryButtonForeground: NyanColors.creamSurface,
    successColor: NyanColors.creamPrimary,
    warningColor: NyanColors.highlightOrange,
    infoColor: NyanColors.creamTextSecondary,
    errorBackgroundColor: NyanColors.errorBackgroundLight,
    errorPrimaryTextColor: NyanColors.errorPrimaryLight,
    errorSecondaryTextColor: NyanColors.errorSecondaryLight,
    errorAccentColor: NyanColors.errorAccentLight,
    fabBackground: NyanColors.creamPrimaryDeep,
    fabForeground: NyanColors.creamSurface,
  ),
  ThemePreset.sumiDark: const NyanTheme(
    preset: ThemePreset.sumiDark,
    name: 'Sumi Dark',
    primary: NyanColors.inkNightPrimary,
    primaryDeep: NyanColors.inkNightPrimaryDeep,
    surface: NyanColors.inkNightSurface,
    surfaceMuted: NyanColors.inkNightSurfaceMuted,
    surfaceRaised: NyanColors.inkNightSurfaceRaised,
    overlayField: NyanColors.inkNightOverlayField,
    background: NyanColors.inkNightBackground,
    textPrimary: NyanColors.inkNightTextMain,
    textSecondary: NyanColors.inkNightTextSecondary,
    textMuted: NyanColors.inkNightTextMuted,
    // v6 Mono: brand accent is off-white, not warm orange (no chromatic accent
    // in the dark). highlightOrange survives only as warmth/warning semantics.
    accent: NyanColors.inkNightPrimaryDeep,
    divider: NyanColors.inkNightDivider,
    // v6 ladder: explicit card edge is brighter than the divider hairline.
    borderColor: NyanColors.inkNightBorder,
    brightness: Brightness.dark,
    // v6 Mono inversion: off-white fill (#ECECEC) carries a DARK ink label
    // (#1A1A1A), the inverse of Cream Light's cream-on-matcha.
    primaryButtonBackground: NyanColors.inkNightPrimaryFill,
    primaryButtonForeground: NyanColors.inkNightOnPrimary,
    successColor: NyanColors.inkNightPrimary,
    warningColor: NyanColors.highlightOrange,
    infoColor: NyanColors.inkNightTextSecondary,
    errorBackgroundColor: NyanColors.errorBackgroundDark,
    errorPrimaryTextColor: NyanColors.errorPrimaryDark,
    errorSecondaryTextColor: NyanColors.errorSecondaryDark,
    errorAccentColor: NyanColors.errorAccentDark,
    // FAB is the off-white accent fill carrying a dark ink glyph.
    fabBackground: NyanColors.inkNightPrimaryDeep,
    fabForeground: NyanColors.inkNightOnPrimary,
  ),
};

/// The reader's look (AGENTS.md §4.2.1) on a page of colour [canvas]: bars,
/// panels and dialogs are the same paper as the text.
NyanTheme readerNyanTheme(Color canvas) {
  final dark = canvas.computeLuminance() < 0.5;
  final standard =
      canvas == NyanColors.paperLight || canvas == NyanColors.paperDark;
  final text = dark ? NyanColors.paperDarkText : NyanColors.paperLightText;
  final primary =
      dark ? NyanColors.paperDarkPrimary : NyanColors.paperLightPrimary;
  final onPrimary =
      dark ? NyanColors.paperDarkOnPrimary : NyanColors.paperLightOnPrimary;
  // The table's greys are made for its own two papers. On sepia they miss the
  // contrast they need, and the muted fill cannot be told from the page.
  Color grey(Color color) =>
      standard ? color : Color.lerp(color, text, 0.2)!;
  final error =
      grey(dark ? NyanColors.paperDarkError : NyanColors.paperLightError);
  final secondary = grey(dark
      ? NyanColors.paperDarkTextSecondary
      : NyanColors.paperLightTextSecondary);
  final muted = !standard
      ? Color.lerp(canvas, text, 0.08)!
      : dark
          ? NyanColors.paperDarkMuted
          : NyanColors.paperLightMuted;
  final raised = switch (canvas) {
    NyanColors.paperLight => NyanColors.paperLightRaised,
    NyanColors.paperDark => NyanColors.paperDarkRaised,
    NyanColors.readerBgSepia => NyanColors.readerBgSepiaRaised,
    NyanColors.readerBgCharcoal => NyanColors.readerBgCharcoalRaised,
    _ => dark
        ? Color.lerp(canvas, text, 0.08)!
        : Color.lerp(canvas, NyanColors.paperLightRaised, 0.6)!,
  };
  final base =
      themePresets[dark ? ThemePreset.sumiDark : ThemePreset.creamLight]!;
  return base.copyWith(
    paper: true,
    primary: primary,
    primaryDeep: dark ? primary : NyanColors.paperLightPrimaryDeep,
    accent: primary,
    surface: canvas,
    surfaceRaised: raised,
    surfaceMuted: muted,
    overlayField: muted,
    divider: muted,
    background: !standard
        ? canvas
        : dark
            ? NyanColors.paperDarkBackground
            : NyanColors.paperLightBackground,
    textPrimary: text,
    textSecondary: secondary,
    textMuted: secondary,
    borderColor:
        grey(dark ? NyanColors.paperDarkBorder : NyanColors.paperLightBorder),
    primaryButtonBackground: primary,
    primaryButtonForeground: onPrimary,
    fabBackground: primary,
    fabForeground: onPrimary,
    successColor: primary,
    warningColor: error,
    infoColor: secondary,
    errorPrimaryTextColor: error,
    errorSecondaryTextColor: error,
    errorAccentColor: error,
    errorBackgroundColor: muted,
  );
}

/// [nyan] for what lies on a raised layer.
NyanTheme floatingNyanTheme(NyanTheme nyan) {
  // Already on one: a prompt over a dialog.
  if (nyan.surface == nyan.surfaceRaised) return nyan;
  final dark = nyan.brightness == Brightness.dark;
  // Dark insets go down to the page. Going further up would leave small print
  // and edges on them with too little contrast.
  final inset = dark ? nyan.surface : nyan.surfaceMuted;
  return nyan.copyWith(
    surface: nyan.surfaceRaised,
    surfaceMuted: inset,
    overlayField: inset,
    divider: inset,
    errorBackgroundColor: inset,
    borderColor: dark
        ? Color.lerp(nyan.borderColor, nyan.textPrimary, 0.15)!
        : nyan.borderColor,
  );
}

final _floatingThemes = <Color, ThemeData>{};

/// [floatingNyanTheme] as [ThemeData], kept per paper.
ThemeData floatingThemeData(NyanTheme nyan) =>
    _floatingThemes[nyan.surface] ??= floatingNyanTheme(nyan).themeData;

final _readerThemes = <Color, ThemeData>{};

/// [readerNyanTheme] as [ThemeData]; kept, as it is asked for on every build.
ThemeData readerThemeData(Color canvas) =>
    _readerThemes[canvas] ??= readerNyanTheme(canvas).themeData;

NyanTheme resolveNyanTheme(ThemeData theme) {
  return theme.extension<NyanTheme>() ?? themePresets[ThemePreset.creamLight]!;
}

/// System bar style for a surface of the given [brightness]: transparent bars
/// with contrasting icons. Shared by the app root and the reader canvas so the
/// navigation bar never keeps the previous page's colour.
SystemUiOverlayStyle nyanSystemOverlayStyle(Brightness brightness) =>
    (brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      // Both Flutter presets ask for light navigation icons, and Android puts
      // a grey band behind the three buttons unless told not to.
      systemNavigationBarIconBrightness:
          brightness == Brightness.dark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
