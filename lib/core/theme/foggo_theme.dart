import 'package:flutter/material.dart';

/// Atmospheric dark imaging-studio theme for FOGGO.
class FoggoTheme {
  FoggoTheme._();

  static const Color canvas = Color(0xFF0B1117);
  static const Color panel = Color(0xFF121A23);
  static const Color panelElevated = Color(0xFF182330);
  static const Color border = Color(0xFF263547);
  static const Color mistCyan = Color(0xFF5CE1E6);
  static const Color deepCyan = Color(0xFF0B2A30);
  static const Color stormAmber = Color(0xFFF5B041);
  static const Color signalGreen = Color(0xFF34D399);
  static const Color alertCoral = Color(0xFFF87171);
  static const Color textPrimary = Color(0xFFE6EDF3);
  static const Color textMuted = Color(0xFF94A3B8);

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: mistCyan,
      onPrimary: Color(0xFF062024),
      primaryContainer: deepCyan,
      onPrimaryContainer: Color(0xFFB5F4F6),
      secondary: stormAmber,
      onSecondary: Color(0xFF241600),
      surface: panel,
      onSurface: textPrimary,
      surfaceContainerLowest: canvas,
      surfaceContainerLow: Color(0xFF0F161E),
      surfaceContainer: panel,
      surfaceContainerHigh: panelElevated,
      surfaceContainerHighest: Color(0xFF202E3F),
      onSurfaceVariant: textMuted,
      outline: border,
      outlineVariant: Color(0xFF1B2735),
      error: alertCoral,
      onError: Color(0xFF2C0909),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0E151D),
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: mistCyan,
          foregroundColor: const Color(0xFF052024),
          disabledBackgroundColor: const Color(0xFF1D2A37),
          disabledForegroundColor: const Color(0xFF64748B),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: mistCyan,
        inactiveTrackColor: const Color(0xFF233244),
        thumbColor: mistCyan,
        overlayColor: mistCyan.withValues(alpha: 0.16),
        trackHeight: 4,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) {
              return deepCyan;
            }
            return const Color(0xFF0F1720);
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) {
              return mistCyan;
            }
            return textMuted;
          }),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: border),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          color: textPrimary,
        ),
        titleSmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          height: 1.45,
          color: textPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: textMuted,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: textMuted,
        ),
      ),
    );
  }
}
