import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.amber,
      brightness: Brightness.light,
      primary: AppColors.amber,
      onPrimary: AppColors.ink,
      secondary: AppColors.red,
      onSecondary: Colors.white,
      surface: AppColors.creamLight,
      error: AppColors.error,
      outline: AppColors.outline,
    );

    // Matches the physical menu board's "COPEI COFFEE" wordmark — a bold,
    // blocky, hand-stenciled display face. Used sparingly for big
    // headlines/titles only (Bungee has no weight variants and gets hard
    // to read at small/dense sizes); everything else stays in Roboto.
    const displayStyle = TextStyle(
      fontFamily: 'Bungee',
      fontWeight: FontWeight.w400,
      color: AppColors.ink,
      letterSpacing: 0,
      height: 1.15,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Explicit, rather than left as Material's implicit default, which
      // fetches Roboto from Google Fonts' CDN at runtime on web — see the
      // comment in pubspec.yaml's fonts: section for why that's fragile.
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: AppColors.cream,
      splashColor: AppColors.amber.withValues(alpha: 0.18),
      highlightColor: AppColors.amber.withValues(alpha: 0.08),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.amber,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Bungee',
          fontWeight: FontWeight.w400,
          fontSize: 18,
          color: AppColors.ink,
          letterSpacing: 0,
        ),
        iconTheme: IconThemeData(color: AppColors.ink),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.creamLight,
          disabledBackgroundColor: AppColors.ink.withValues(alpha: 0.35),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            letterSpacing: 0.2,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.cream,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.ink, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.roast,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink),
      ),
      // One "selected" look across the app (chips, segments, add-ons,
      // radios): amber fill, ink border and an ink check. See DESIGN.md.
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.amber,
        disabledColor: AppColors.outline.withValues(alpha: 0.4),
        checkmarkColor: AppColors.ink,
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const BorderSide(color: AppColors.ink, width: 1.5)
              : const BorderSide(color: AppColors.outline),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.outline),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: 1,
        space: 32,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.ink, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        labelStyle: const TextStyle(color: AppColors.inkSoft),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.roast,
        textColor: AppColors.ink,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.creamLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: 'Bungee',
          fontWeight: FontWeight.w400,
          fontSize: 19,
          color: AppColors.ink,
        ),
        contentTextStyle: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: AppColors.creamLight),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.amberDark,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.ink)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return AppColors.amber;
            return Colors.white;
          }),
          foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
          iconColor: const WidgetStatePropertyAll(AppColors.ink),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.inkSoft.withValues(alpha: 0.38);
          }
          return AppColors.ink;
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.amberDark;
          return AppColors.outline;
        }),
      ),
      textTheme: const TextTheme(
        displayLarge: displayStyle,
        displayMedium: displayStyle,
        headlineLarge: TextStyle(
          fontFamily: 'Bungee',
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
          letterSpacing: 0,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Bungee',
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
          letterSpacing: 0,
          height: 1.2,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Bungee',
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
          fontSize: 19,
        ),
        titleMedium: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
        bodyLarge: TextStyle(color: AppColors.ink),
        bodyMedium: TextStyle(color: AppColors.inkSoft),
        labelLarge: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
      ),
    );
  }
}
