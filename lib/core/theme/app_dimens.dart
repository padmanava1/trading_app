import 'package:flutter/widgets.dart';

/// 4-pt spacing scale.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const EdgeInsets screenH = EdgeInsets.symmetric(horizontal: lg);
}

abstract final class AppRadius {
  static const double sm = 6;
  static const double md = 10;
  static const double lg = 14;
  static const double pill = 999;
}

/// Fixed sizes. Rows use fixed extents so lists can skip layout measuring.
abstract final class AppSizes {
  static const double quoteRowExtent = 64;
  static const double holdingRowExtent = 92;
  static const double orderRowExtent = 68;
  static const double buttonHeight = 52;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double emptyStateIcon = 56;
  static const double liveDot = 6;
  static const double maxContentWidth = 640;
}

abstract final class AppDurations {
  static const Duration flash = Duration(milliseconds: 650);
  static const Duration short = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration snackbar = Duration(seconds: 3);
}
