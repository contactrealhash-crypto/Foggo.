import 'package:flutter/material.dart';

/// Atmospheric dark-studio color palette for FOGGO visibility restoration.
abstract final class FoggoColors {
  static const Color canvas = Color(0xFF0B1117);
  static const Color surface = Color(0xFF121B24);
  static const Color surfaceElevated = Color(0xFF182430);
  static const Color border = Color(0xFF263646);
  static const Color borderActive = Color(0xFF38BDF8);

  static const Color accent = Color(0xFF38BDF8);
  static const Color accentMuted = Color(0x2638BDF8);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Color success = Color(0xFF10B981);
  static const Color successBg = Color(0x2210B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0x22F59E0B);
  static const Color error = Color(0xFFF43F5E);
  static const Color errorBg = Color(0x22F43F5E);
}

/// Shared panel decorations and Material 3 theme definition.
abstract final class FoggoTheme {
  static BoxDecoration panelDecoration({bool highlighted = false}) {
    return BoxDecoration(
      color: FoggoColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: highlighted ? FoggoColors.borderActive : FoggoColors.border,
        width: highlighted ? 1.5 : 1,
      ),
    );
  }

  static ThemeData build() {
    const colorScheme = ColorScheme.dark(
      primary: FoggoColors.accent,
      onPrimary: Color(0xFF04131E),
      secondary: Color(0xFF7DD3FC),
      onSecondary: Color(0xFF04131E),
      surface: FoggoColors.surface,
      onSurface: FoggoColors.textPrimary,
      surfaceContainerHighest: FoggoColors.surfaceElevated,
      outline: FoggoColors.border,
      error: FoggoColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FoggoColors.canvas,
      dividerColor: FoggoColors.border,
      appBarTheme: const AppBarTheme(
        backgroundColor: FoggoColors.surface,
        foregroundColor: FoggoColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: FoggoColors.accent,
        inactiveTrackColor: FoggoColors.border,
        thumbColor: FoggoColors.accent,
        overlayColor: FoggoColors.accentMuted,
        trackHeight: 4,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FoggoColors.accent,
          foregroundColor: const Color(0xFF04131E),
          disabledBackgroundColor: FoggoColors.surfaceElevated,
          disabledForegroundColor: FoggoColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FoggoColors.textPrimary,
          side: const BorderSide(color: FoggoColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FoggoColors.accentMuted;
            }
            return FoggoColors.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FoggoColors.accent;
            }
            return FoggoColors.textSecondary;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: FoggoColors.border),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: FoggoColors.textPrimary,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: FoggoColors.textPrimary,
        ),
        titleSmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: FoggoColors.textSecondary,
          letterSpacing: 0.4,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          color: FoggoColors.textPrimary,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: FoggoColors.textSecondary,
          height: 1.4,
        ),
      ),
    );
  }
}
