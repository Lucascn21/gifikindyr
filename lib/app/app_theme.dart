import 'package:flutter/material.dart';

/// Concept B tokens: Warm Film Darkroom / Video NLE, calibrated to M3 Foundations
/// and WCAG 2.1 contrast thresholds (4.5:1 text, 3:1 interactive boundaries).
abstract final class AppTokens {
  static const Color bgStage = Color(0xFF111110); // surfaceContainerLowest
  static const Color bgInput = Color(0xFF141413); // surfaceContainerLow
  static const Color bgBase = Color(0xFF181817); // surface
  static const Color bgPanel = Color(0xFF201F1D); // surfaceContainer
  static const Color bgHover = Color(0xFF2A2825); // surfaceContainerHigh

  /// Decorative hairline divider (M3 outlineVariant).
  static const Color border = Color(0xFF33312D);

  /// Interactive control border (M3 outline, >= 3.16:1 across all surfaces).
  static const Color outline = Color(0xFF78746C);

  static const Color textPrimary = Color(0xFFECEAE3);
  static const Color textMuted = Color(0xFF98938A); // onSurfaceVariant

  static const Color accent = Color(0xFFE2A53B);
  static const Color accentFg = Color(0xFF181510); // 8.39:1 on accent
  static const Color ok = Color(0xFF58B86A);
  static const Color warn = Color(0xFFE58E4E);

  /// Raised red for >= 5.26:1 on every dark surface and 6.52:1 with accentFg.
  static const Color danger = Color(0xFFEA7A71);

  static const double radiusSm = 4;
  static const double radiusMd = 8;

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static ThemeData buildTheme() {
    const scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: accentFg,
      secondary: accent,
      onSecondary: accentFg,
      tertiary: ok,
      surface: bgBase,
      onSurface: textPrimary,
      onSurfaceVariant: textMuted,
      surfaceContainerLowest: bgStage,
      surfaceContainerLow: bgInput,
      surfaceContainer: bgPanel,
      surfaceContainerHigh: bgInput,
      surfaceContainerHighest: bgHover,
      outline: outline,
      outlineVariant: border,
      error: danger,
      onError: accentFg,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgBase,
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 16,
          height: 1.35,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(fontSize: 13, height: 1.4, color: textPrimary),
        bodySmall: TextStyle(fontSize: 12, height: 1.4, color: textMuted),
        labelSmall: TextStyle(fontSize: 11, height: 1.33, color: textMuted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: bgInput,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
        hintStyle: const TextStyle(fontSize: 12, color: textMuted),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 4,
        activeTrackColor: accent,
        inactiveTrackColor: border,
        thumbColor: textPrimary,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? accentFg : textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? accent : bgInput;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? accent : outline;
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: accentFg,
          disabledBackgroundColor: bgHover,
          disabledForegroundColor: textMuted,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: outline),
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: border,
        linearMinHeight: 4,
        borderRadius: BorderRadius.all(Radius.circular(4)),
        trackGap: 4,
        stopIndicatorColor: accent,
        stopIndicatorRadius: 2,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textMuted,
          minimumSize: const Size(0, 32),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
