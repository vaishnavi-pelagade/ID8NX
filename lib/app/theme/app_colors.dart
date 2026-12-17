import 'package:flutter/material.dart';

/// ID8NX brand palette. Widgets take colors from here or from the theme,
/// never from raw hex values.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDeep = Color(0xFF312E81);
  static const Color accent = Color(0xFF7C3AED);

  // Neutrals
  static const Color ink = Color(0xFF0F172A);
  static const Color inkSoft = Color(0xFF475569);
  static const Color inkMuted = Color(0xFF94A3B8);
  static const Color line = Color(0xFFE2E8F0);
  static const Color canvas = Color(0xFFF5F6FB);
  static const Color surface = Colors.white;

  // Semantic
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFE11D48);
  static const Color dangerSoft = Color(0xFFFFE4E6);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSoft = Color(0xFFDBEAFE);
  static const Color neutralSoft = Color(0xFFF1F5F9);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDeep, primary, accent],
    stops: [0, 0.6, 1],
  );
}
