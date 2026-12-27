import 'package:flutter/material.dart';

abstract final class PairlySpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double section = 32;
  static const double minTouchTarget = 48;
}

abstract final class PairlyRadius {
  static const double sm = 8;
  static const double standard = 12;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 9999;

  static final BorderRadius smAll = BorderRadius.circular(sm);
  static final BorderRadius standardAll = BorderRadius.circular(standard);
  static final BorderRadius mdAll = BorderRadius.circular(md);
  static final BorderRadius lgAll = BorderRadius.circular(lg);
  static final BorderRadius xlAll = BorderRadius.circular(xl);
  static final BorderRadius fullAll = BorderRadius.circular(full);
}

abstract final class PairlyMotion {
  static const Duration stateChange = Duration(milliseconds: 120);
  static const Duration cardTransition = Duration(milliseconds: 220);
  static const Duration surfaceEnter = Duration(milliseconds: 260);
  static const Curve enterCurve = Cubic(0.2, 0, 0, 1);
}

/// Color constants used solely to construct the centralized light and dark ColorSchemes.
abstract final class PairlyPalette {
  // Light theme colors.
  static const Color lightPrimary = Color(0xFFB83B61);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFFFE3E7);
  static const Color lightOnPrimaryContainer = Color(0xFF66002A);
  static const Color lightBackground = Color(0xFFFAF7F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF241C23);
  static const Color lightSurfaceContainerLow = Color(0xFFFAF7F5);
  static const Color lightSurfaceContainer = Color(0xFFF5EFF2);
  static const Color lightSurfaceContainerHigh = Color(0xFFEFE7EC);
  static const Color lightOnSurfaceVariant = Color(0xFF655B62);
  static const Color lightOutline = Color(0xFF8A7175);
  static const Color lightOutlineVariant = Color(0xFFE7DFE4);
  static const Color lightSuccess = Color(0xFF237A55);
  static const Color lightOnSuccess = Color(0xFFFFFFFF);
  static const Color lightSuccessContainer = Color(0xFFDFF4EA);
  static const Color lightOnSuccessContainer = Color(0xFF0E4A31);
  static const Color lightError = Color(0xFFB42318);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFEE4E2);
  static const Color lightOnErrorContainer = Color(0xFF7A160E);

  // Dark theme colors.
  static const Color darkPrimary = Color(0xFFF18BA9);
  static const Color darkOnPrimary = Color(0xFF3F0017);
  static const Color darkPrimaryContainer = Color(0xFF89153F);
  static const Color darkOnPrimaryContainer = Color(0xFFFFE3E7);
  static const Color darkBackground = Color(0xFF151216);
  static const Color darkSurface = Color(0xFF211C22);
  static const Color darkOnSurface = Color(0xFFF8F2F6);
  static const Color darkSurfaceContainerLow = Color(0xFF1B171C);
  static const Color darkSurfaceContainer = Color(0xFF2C242D);
  static const Color darkSurfaceContainerHigh = Color(0xFF362C37);
  static const Color darkOnSurfaceVariant = Color(0xFFC3B4BE);
  static const Color darkOutline = Color(0xFF8F7F8B);
  static const Color darkOutlineVariant = Color(0xFF443842);
  static const Color darkSuccess = Color(0xFF6CE0A9);
  static const Color darkOnSuccess = Color(0xFF003822);
  static const Color darkSuccessContainer = Color(0xFF0E4A31);
  static const Color darkOnSuccessContainer = Color(0xFFDFF4EA);
  static const Color darkError = Color(0xFFF97066);
  static const Color darkOnError = Color(0xFF410002);
  static const Color darkErrorContainer = Color(0xFF7A160E);
  static const Color darkOnErrorContainer = Color(0xFFFEE4E2);
}

/// Semantic colors not covered by Material's default ColorScheme (e.g. success banners).
@immutable
class PairlySemanticColors extends ThemeExtension<PairlySemanticColors> {
  const PairlySemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.canvasBackground,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color canvasBackground;

  static const PairlySemanticColors light = PairlySemanticColors(
    success: PairlyPalette.lightSuccess,
    onSuccess: PairlyPalette.lightOnSuccess,
    successContainer: PairlyPalette.lightSuccessContainer,
    onSuccessContainer: PairlyPalette.lightOnSuccessContainer,
    canvasBackground: PairlyPalette.lightBackground,
  );

  static const PairlySemanticColors dark = PairlySemanticColors(
    success: PairlyPalette.darkSuccess,
    onSuccess: PairlyPalette.darkOnSuccess,
    successContainer: PairlyPalette.darkSuccessContainer,
    onSuccessContainer: PairlyPalette.darkOnSuccessContainer,
    canvasBackground: PairlyPalette.darkBackground,
  );

  @override
  PairlySemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? canvasBackground,
  }) {
    return PairlySemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      canvasBackground: canvasBackground ?? this.canvasBackground,
    );
  }

  /// Linearly interpolates semantic colors during theme transitions.
  @override
  PairlySemanticColors lerp(
    ThemeExtension<PairlySemanticColors>? other,
    double t,
  ) {
    if (other is! PairlySemanticColors) return this;
    return PairlySemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      canvasBackground: Color.lerp(
        canvasBackground,
        other.canvasBackground,
        t,
      )!,
    );
  }
}

/// Convenience accessor for reading PairlySemanticColors from BuildContext.
extension PairlyThemeContext on BuildContext {
  PairlySemanticColors get pairlyColors =>
      Theme.of(this).extension<PairlySemanticColors>() ??
      PairlySemanticColors.light;

  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
}
