import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme_tokens.dart';

abstract final class AppTheme {
  static ThemeData light() => _buildTheme(
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: PairlyPalette.lightPrimary,
      onPrimary: PairlyPalette.lightOnPrimary,
      primaryContainer: PairlyPalette.lightPrimaryContainer,
      onPrimaryContainer: PairlyPalette.lightOnPrimaryContainer,
      secondary: PairlyPalette.lightPrimary,
      onSecondary: PairlyPalette.lightOnPrimary,
      secondaryContainer: PairlyPalette.lightSurfaceContainerHigh,
      onSecondaryContainer: PairlyPalette.lightOnSurface,
      error: PairlyPalette.lightError,
      onError: PairlyPalette.lightOnError,
      errorContainer: PairlyPalette.lightErrorContainer,
      onErrorContainer: PairlyPalette.lightOnErrorContainer,
      surface: PairlyPalette.lightSurface,
      onSurface: PairlyPalette.lightOnSurface,
      surfaceContainerLowest: PairlyPalette.lightSurface,
      surfaceContainerLow: PairlyPalette.lightSurfaceContainerLow,
      surfaceContainer: PairlyPalette.lightSurfaceContainer,
      surfaceContainerHigh: PairlyPalette.lightSurfaceContainerHigh,
      surfaceContainerHighest: PairlyPalette.lightSurfaceContainerHigh,
      onSurfaceVariant: PairlyPalette.lightOnSurfaceVariant,
      outline: PairlyPalette.lightOutline,
      outlineVariant: PairlyPalette.lightOutlineVariant,
      shadow: Color(0x0A241C23),
      scrim: Color(0x59241C23),
    ),
    semanticColors: PairlySemanticColors.light,
  );

  static ThemeData dark() => _buildTheme(
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: PairlyPalette.darkPrimary,
      onPrimary: PairlyPalette.darkOnPrimary,
      primaryContainer: PairlyPalette.darkPrimaryContainer,
      onPrimaryContainer: PairlyPalette.darkOnPrimaryContainer,
      secondary: PairlyPalette.darkPrimary,
      onSecondary: PairlyPalette.darkOnPrimary,
      secondaryContainer: PairlyPalette.darkSurfaceContainerHigh,
      onSecondaryContainer: PairlyPalette.darkOnSurface,
      error: PairlyPalette.darkError,
      onError: PairlyPalette.darkOnError,
      errorContainer: PairlyPalette.darkErrorContainer,
      onErrorContainer: PairlyPalette.darkOnErrorContainer,
      surface: PairlyPalette.darkSurface,
      onSurface: PairlyPalette.darkOnSurface,
      surfaceContainerLowest: PairlyPalette.darkBackground,
      surfaceContainerLow: PairlyPalette.darkSurfaceContainerLow,
      surfaceContainer: PairlyPalette.darkSurfaceContainer,
      surfaceContainerHigh: PairlyPalette.darkSurfaceContainerHigh,
      surfaceContainerHighest: PairlyPalette.darkSurfaceContainerHigh,
      onSurfaceVariant: PairlyPalette.darkOnSurfaceVariant,
      outline: PairlyPalette.darkOutline,
      outlineVariant: PairlyPalette.darkOutlineVariant,
      shadow: Color(0x33000000),
      scrim: Color(0x80000000),
    ),
    semanticColors: PairlySemanticColors.dark,
  );

  /// Constructs a complete ThemeData sharing typography, shapes, and input styles.
  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required PairlySemanticColors semanticColors,
  }) {
    final textTheme = _buildTextTheme(colorScheme);
    final isDark = colorScheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: semanticColors.canvasBackground,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[semanticColors],
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: semanticColors.canvasBackground,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.headlineMedium,
        toolbarHeight: 60,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: isDark ? 0 : 1,
        shadowColor: colorScheme.shadow,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: PairlyRadius.xlAll,
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: PairlySpacing.md,
          vertical: 13,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: PairlyRadius.standardAll,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: PairlyRadius.standardAll,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: PairlyRadius.standardAll,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: PairlyRadius.standardAll,
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: PairlyRadius.standardAll,
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: PairlyRadius.standardAll,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(PairlyRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: PairlyRadius.xlAll,
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  static TextTheme _buildTextTheme(ColorScheme colorScheme) {
    final baseTextTheme = GoogleFonts.manropeTextTheme();
    final primaryText = colorScheme.onSurface;
    final secondaryText = colorScheme.onSurfaceVariant;

    return baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 38 / 32,
        letterSpacing: -0.5,
        color: primaryText,
      ),
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 32 / 26,
        letterSpacing: -0.3,
        color: primaryText,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.2,
        color: primaryText,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: -0.1,
        color: primaryText,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
        color: primaryText,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        letterSpacing: 0,
        color: primaryText,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        letterSpacing: 0,
        color: secondaryText,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 20 / 15,
        letterSpacing: 0.1,
        color: primaryText,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 18 / 13,
        letterSpacing: 0.15,
        color: primaryText,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: secondaryText,
      ),
    );
  }
}
