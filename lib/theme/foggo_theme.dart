import 'package:flutter/material.dart';

/// Design tokens and Material 3 theme for FOGGO's atmospheric imaging studio.
class FoggoColors {
  const FoggoColors._();

  static const Color canvas = Color(0xFF0B1117);
  static const Color surface = Color(0xFF111923);
  static const Color surfaceElevated = Color(0xFF172230);
  static const Color surfaceHighest = Color(0xFF203042);
  static const Color border = Color(0xFF26384B);
  static const Color borderSubtle = Color(0xFF1B2938);

  static const Color primary = Color(0xFF38BDF8);
  static const Color primaryMuted = Color(0xFF0EA5E9);
  static const Color onPrimary = Color(0xFF061520);

  static const Color textPrimary = Color(0xFFE6EEF6);
  static const Color textSecondary = Color(0xFF9FB1C5);
  static const Color textMuted = Color(0xFF70859C);

  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFFB7185);
}

class FoggoTheme {
  const FoggoTheme._();

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: FoggoColors.primary,
      onPrimary: FoggoColors.onPrimary,
      primaryContainer: Color(0xFF0D3349),
      onPrimaryContainer: Color(0xFFBAE6FD),
      secondary: Color(0xFF7DD3FC),
      onSecondary: FoggoColors.onPrimary,
      secondaryContainer: Color(0xFF193245),
      onSecondaryContainer: Color(0xFFD8F3FF),
      tertiary: FoggoColors.warning,
      onTertiary: Color(0xFF231600),
      tertiaryContainer: Color(0xFF3B2806),
      onTertiaryContainer: Color(0xFFFDE68A),
      error: FoggoColors.danger,
      onError: Color(0xFF2B070E),
      errorContainer: Color(0xFF47121E),
      onErrorContainer: Color(0xFFFFD6DE),
      surface: FoggoColors.surface,
      onSurface: FoggoColors.textPrimary,
      surfaceContainerLowest: FoggoColors.canvas,
      surfaceContainerLow: FoggoColors.surface,
      surfaceContainer: FoggoColors.surfaceElevated,
      surfaceContainerHigh: FoggoColors.surfaceHighest,
      surfaceContainerHighest: Color(0xFF283B50),
      onSurfaceVariant: FoggoColors.textSecondary,
      outline: FoggoColors.border,
      outlineVariant: FoggoColors.borderSubtle,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: FoggoColors.textPrimary,
      onInverseSurface: FoggoColors.canvas,
      inversePrimary: FoggoColors.primaryMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FoggoColors.canvas,
      dividerColor: FoggoColors.borderSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: FoggoColors.surface,
        foregroundColor: FoggoColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FoggoColors.primary,
          foregroundColor: FoggoColors.onPrimary,
          disabledBackgroundColor: FoggoColors.surfaceHighest,
          disabledForegroundColor: FoggoColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
          foregroundColor: FoggoColors.textPrimary,
          side: const BorderSide(color: FoggoColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: FoggoColors.primary,
        inactiveTrackColor: FoggoColors.surfaceHighest,
        thumbColor: FoggoColors.textPrimary,
        overlayColor: FoggoColors.primary.withAlpha(46),
        valueIndicatorColor: FoggoColors.surfaceHighest,
        valueIndicatorTextStyle: const TextStyle(
          color: FoggoColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FoggoColors.primary.withAlpha(38);
            }
            return FoggoColors.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FoggoColors.primary;
            }
            return FoggoColors.textSecondary;
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: FoggoColors.border),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FoggoColors.surfaceHighest,
        contentTextStyle: const TextStyle(color: FoggoColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: FoggoColors.border),
        ),
      ),
    );
  }
}

/// Elevated darkroom panel with consistent border and corner radius.
class FoggoSurface extends StatelessWidget {
  const FoggoSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor = FoggoColors.surface,
    this.borderColor = FoggoColors.borderSubtle,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      padding: padding,
      child: child,
    );
  }
}
