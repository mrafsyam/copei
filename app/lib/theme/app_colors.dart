import 'package:flutter/material.dart';

/// Copei Coffee brand palette — pixel-sampled directly from the physical
/// menu board photo (`assets/menu/copei_menu.jpg`): its amber/orange
/// gradient background, black checkered trim + type, red call-to-action
/// banner, and bright yellow spec-box accent. Extended into a full
/// expressive system (gradient stops, a roasted-brown ink family for
/// illustration accents, warm neutral surfaces) so the app reads like
/// this actual coffee shop, not a generic Material template.
abstract final class AppColors {
  // Core brand — sampled from the menu board image
  static const Color amber = Color(0xFFFAB21B); // mid-gradient background
  static const Color amberDark = Color(0xFFEC8526); // deep-gradient corner
  static const Color amberLight = Color(0xFFF9E086); // pale-gradient corner
  static const Color amberPale = Color(0xFFFCF0C3); // amberLight tinted toward white
  static const Color badgeYellow = Color(0xFFFFF100); // "Best Seller" spec-box yellow

  static const Color ink = Color(0xFF35363A); // checkered trim / board type
  static const Color inkSoft = Color(0xFF4A4B50);

  static const Color cream = Color(0xFFFFF6E5);
  static const Color creamLight = Color(0xFFFFFBF3);
  static const Color creamDeep = Color(0xFFF7E7C6);

  static const Color red = Color(0xFFEA4436); // "FOR EVENT/CATERING" banner
  static const Color redDark = Color(0xFFBB362B);

  // Roasted-brown family — coffee bean/latte accents for illustrations
  // and icon avatars, distinct from pure ink so decorative art doesn't
  // compete with body text.
  static const Color espresso = Color(0xFF4A2C17);
  static const Color roast = Color(0xFF6F4518);
  static const Color latte = Color(0xFFC98A4B);
  static const Color milkFoam = Color(0xFFFFF1DC);

  // Status — darkened a notch below the "obvious" shade so text/icons in
  // these colors clear WCAG AA's 4.5:1 contrast ratio against their *Bg
  // pair at the small (12-13px) sizes status pills actually render at;
  // the lighter originals only cleared the "large text" 3:1 bar.
  static const Color success = Color(0xFF29702D); // was 0xFF2E7D32
  /// WhatsApp-style green, darkened from the brand #25D366 so white text
  /// on it passes WCAG AA (about 5.4:1).
  static const Color whatsApp = Color(0xFF0E7A43);
  static const Color successBg = Color(0xFFE3F2E3);
  static const Color warning = Color(0xFF975A00); // was 0xFFB26A00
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
