import 'package:flutter/material.dart';

/// Type scale built on the bundled Inter font (no runtime font fetching).
///
/// Numeric styles enable tabular figures so that digits are equal width and
/// prices don't jitter horizontally as they tick.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color primary, Color secondary) {
    return TextTheme(
      headlineMedium: _style(26, FontWeight.w600, primary, height: 1.2),
      headlineSmall: _style(22, FontWeight.w600, primary, height: 1.25),
      titleLarge: _style(18, FontWeight.w600, primary, height: 1.3),
      titleMedium: _style(15, FontWeight.w600, primary, height: 1.35),
      titleSmall: _style(13, FontWeight.w600, primary, height: 1.35),
      bodyLarge: _style(15, FontWeight.w400, primary, height: 1.45),
      bodyMedium: _style(14, FontWeight.w400, primary, height: 1.4),
      bodySmall: _style(12, FontWeight.w400, secondary, height: 1.35),
      labelLarge: _style(14, FontWeight.w600, primary, height: 1.2),
      labelMedium: _style(12, FontWeight.w500, secondary, height: 1.2),
      labelSmall: _style(
        11,
        FontWeight.w500,
        secondary,
        height: 1.2,
        letterSpacing: 0.4,
      ),
    );
  }

  static TextStyle _style(
    double size,
    FontWeight weight,
    Color color, {
    required double height,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

/// Convenience accessors for the app's numeric variants.
extension NumericTextStyle on TextStyle {
  /// Same style with tabular (fixed-width) digits.
  TextStyle get tabular => copyWith(fontFeatures: AppTypography._tabular);
}
