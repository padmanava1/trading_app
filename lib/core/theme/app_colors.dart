import 'package:flutter/material.dart';

/// Raw colour values. Widgets never use these directly; they read semantic
/// colours from [AppPalette] via `context.palette` so both themes work.
abstract final class AppColors {
  // Dark
  static const Color darkBackground = Color(0xFF0B0E13);
  static const Color darkSurface = Color(0xFF12161D);
  static const Color darkSurfaceRaised = Color(0xFF1A1F28);
  static const Color darkDivider = Color(0xFF222833);
  static const Color darkTextPrimary = Color(0xFFE7E9ED);
  static const Color darkTextSecondary = Color(0xFF8C94A3);
  static const Color darkTextTertiary = Color(0xFF5B6372);

  // Light
  static const Color lightBackground = Color(0xFFF6F7F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceRaised = Color(0xFFF0F2F5);
  static const Color lightDivider = Color(0xFFE3E6EB);
  static const Color lightTextPrimary = Color(0xFF12161D);
  static const Color lightTextSecondary = Color(0xFF5D6574);
  static const Color lightTextTertiary = Color(0xFF9AA1AD);

  // Brand & semantic (shared)
  static const Color brand = Color(0xFF3B82F6);
  static const Color profitDark = Color(0xFF26C281);
  static const Color lossDark = Color(0xFFF2545B);
  static const Color profitLight = Color(0xFF0E9F6E);
  static const Color lossLight = Color(0xFFDC3545);
  static const Color onAccent = Color(0xFFFFFFFF);
}
