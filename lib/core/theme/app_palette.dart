import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Semantic colours that Material's [ColorScheme] has no slot for
/// (profit / loss, flash highlights, muted text tiers).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.profit,
    required this.loss,
    required this.brand,
    required this.chartSeries,
    required this.chartOther,
  });

  static const AppPalette dark = AppPalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceRaised: AppColors.darkSurfaceRaised,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    profit: AppColors.profitDark,
    loss: AppColors.lossDark,
    brand: AppColors.brand,
    chartSeries: AppColors.chartSeriesDark,
    chartOther: AppColors.chartOtherDark,
  );

  static const AppPalette light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceRaised: AppColors.lightSurfaceRaised,
    divider: AppColors.lightDivider,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    profit: AppColors.profitLight,
    loss: AppColors.lossLight,
    brand: AppColors.brand,
    chartSeries: AppColors.chartSeriesLight,
    chartOther: AppColors.chartOtherLight,
  );

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color profit;
  final Color loss;
  final Color brand;

  /// Categorical series colours, assigned in this fixed order.
  final List<Color> chartSeries;

  /// Neutral for the folded "Other" category.
  final Color chartOther;

  /// Profit / loss / neutral colour for a signed value.
  Color forSign(int sign) => switch (sign) {
    > 0 => profit,
    < 0 => loss,
    _ => textSecondary,
  };

  Color get profitFlash => profit.withValues(alpha: 0.22);
  Color get lossFlash => loss.withValues(alpha: 0.22);

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? profit,
    Color? loss,
    Color? brand,
    List<Color>? chartSeries,
    Color? chartOther,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      profit: profit ?? this.profit,
      loss: loss ?? this.loss,
      brand: brand ?? this.brand,
      chartSeries: chartSeries ?? this.chartSeries,
      chartOther: chartOther ?? this.chartOther,
    );
  }

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      profit: Color.lerp(profit, other.profit, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      chartSeries: [
        for (var i = 0; i < chartSeries.length; i++)
          Color.lerp(chartSeries[i], other.chartSeries[i], t)!,
      ],
      chartOther: Color.lerp(chartOther, other.chartOther, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
