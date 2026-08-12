import 'package:flutter/material.dart';

/// Copei Coffee brand palette — derived from the physical menu board
/// (yellow/amber background, black checkered trim, bold black type, red
/// call-to-action banner) and extended into a full expressive system:
/// gradient stops, a roasted-brown ink family for illustration accents,
/// and warm neutral surfaces so the app reads like a coffee shop, not a
/// generic Material template.
abstract final class AppColors {
  // Core brand
  static const Color amber = Color(0xFFF5A623);
  static const Color amberDark = Color(0xFFE08A00);
  static const Color amberLight = Color(0xFFFFD27A);
  static const Color amberPale = Color(0xFFFFE9C2);

  static const Color ink = Color(0xFF1B1A17);
  static const Color inkSoft = Color(0xFF3A342C);

  static const Color cream = Color(0xFFFFF6E5);
  static const Color creamLight = Color(0xFFFFFBF3);
  static const Color creamDeep = Color(0xFFF7E7C6);

  static const Color red = Color(0xFFE23B2E);
  static const Color redDark = Color(0xFFB82A20);

  // Roasted-brown family — coffee bean/latte accents for illustrations
  // and icon avatars, distinct from pure ink so decorative art doesn't
  // compete with body text.
  static const Color espresso = Color(0xFF4A2C17);
  static const Color roast = Color(0xFF6F4518);
  static const Color latte = Color(0xFFC98A4B);
  static const Color milkFoam = Color(0xFFFFF1DC);

  // Status
  static const Color success = Color(0xFF2E7D32);
  static const Color successBg = Color(0xFFE3F2E3);
  static const Color warning = Color(0xFFB26A00);
  static const Color warningBg = Color(0xFFFCEACC);
  static const Color error = Color(0xFFC62828);
  static const Color errorBg = Color(0xFFFBE3E1);

  static const Color outline = Color(0xFFE3D6BC);
  static const Color shadow = Color(0x1F1B1A17);

  /// Warm "sunrise" gradient — the app's signature hero backdrop (home
  /// header, sign-in, splash-like moments).
  static const List<Color> heroGradient = [amberLight, amber, amberDark];

  /// Subtler version for cards/badges that shouldn't shout as loud as a
  /// full hero header.
  static const List<Color> softGradient = [amberPale, cream];

  /// Roasted gradient for dark accents (progress rails, stamp card).
  static const List<Color> roastGradient = [roast, espresso];
}
