import 'package:flutter/material.dart';

/// Kevin brand colour palette.
abstract final class KevinColors {
  // ── Primary ──────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1A73E8); // Deep Blue
  static const Color primaryLight = Color(0xFF4D9EFF);
  static const Color primaryDark = Color(0xFF0D47A1);

  // ── Accent / Secondary ──────────────────────────────────────────────────
  static const Color accent = Color(0xFF00BFA5); // Teal
  static const Color accentLight = Color(0xFF5DF2D6);
  static const Color accentDark = Color(0xFF008E76);

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFF9A825);
  static const Color info = Color(0xFF1976D2);

  // ── Neutrals ─────────────────────────────────────────────────────────────
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color onSurfaceDark = Color(0xFFE0E0E0);
}

/// Kevin brand text styles.
///
/// Uses the *Poppins* family (declared in pubspec.yaml under the `Kevin`
/// font family). Falls back to the platform default if font files are
/// missing during early development.
abstract final class KevinTextStyles {
  static const String _fontFamily = 'Kevin'; // maps to Poppins assets

  static const TextStyle displayLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.25,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle labelLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );
}

/// Kevin application theme data.
abstract final class KevinTheme {
  // ═══════════════════════════════════════════════════════════════════════════
  // LIGHT THEME
  // ═══════════════════════════════════════════════════════════════════════════
  static final ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: KevinColors.primary,
      primary: KevinColors.primary,
      secondary: KevinColors.accent,
      error: KevinColors.error,
      surface: KevinColors.surfaceLight,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: KevinColors.backgroundLight,

    // ── AppBar ──────────────────────────────────────────────────────────
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: false,
      backgroundColor: KevinColors.primary,
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
        fontFamily: 'Kevin',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),

    // ── Cards ───────────────────────────────────────────────────────────
    cardTheme: CardTheme(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      color: KevinColors.surfaceLight,
    ),

    // ── Buttons ─────────────────────────────────────────────────────────
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: KevinColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: KevinTextStyles.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: KevinColors.primary,
        side: const BorderSide(color: KevinColors.primary),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: KevinTextStyles.labelLarge,
      ),
    ),

    // ── FAB ─────────────────────────────────────────────────────────────
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: KevinColors.accent,
      foregroundColor: Colors.white,
      elevation: 4,
    ),

    // ── Input Decoration ────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KevinColors.primary, width: 2),
      ),
    ),

    // ── Text Theme ──────────────────────────────────────────────────────
    textTheme: const TextTheme(
      displayLarge: KevinTextStyles.displayLarge,
      displayMedium: KevinTextStyles.displayMedium,
      headlineLarge: KevinTextStyles.headlineLarge,
      headlineMedium: KevinTextStyles.headlineMedium,
      titleLarge: KevinTextStyles.titleLarge,
      titleMedium: KevinTextStyles.titleMedium,
      bodyLarge: KevinTextStyles.bodyLarge,
      bodyMedium: KevinTextStyles.bodyMedium,
      bodySmall: KevinTextStyles.bodySmall,
      labelLarge: KevinTextStyles.labelLarge,
      labelSmall: KevinTextStyles.labelSmall,
    ),

    // ── Bottom Navigation ───────────────────────────────────────────────
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: KevinColors.primary,
      unselectedItemColor: Colors.grey,
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
    ),

    // ── Divider ─────────────────────────────────────────────────────────
    dividerTheme: DividerThemeData(
      color: Colors.grey.shade200,
      thickness: 1,
      space: 1,
    ),
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // DARK THEME
  // ═══════════════════════════════════════════════════════════════════════════
  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: KevinColors.primary,
      primary: KevinColors.primaryLight,
      secondary: KevinColors.accentLight,
      error: KevinColors.error,
      surface: KevinColors.surfaceDark,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: KevinColors.backgroundDark,

    // ── AppBar ──────────────────────────────────────────────────────────
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: false,
      backgroundColor: KevinColors.surfaceDark,
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
        fontFamily: 'Kevin',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),

    // ── Cards ───────────────────────────────────────────────────────────
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      color: KevinColors.surfaceDark,
    ),

    // ── Buttons ─────────────────────────────────────────────────────────
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: KevinColors.primaryLight,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: KevinTextStyles.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: KevinColors.primaryLight,
        side: const BorderSide(color: KevinColors.primaryLight),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: KevinTextStyles.labelLarge,
      ),
    ),

    // ── FAB ─────────────────────────────────────────────────────────────
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: KevinColors.accentLight,
      foregroundColor: Colors.black,
      elevation: 4,
    ),

    // ── Input Decoration ────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade900,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KevinColors.primaryLight, width: 2),
      ),
    ),

    // ── Text Theme ──────────────────────────────────────────────────────
    textTheme: TextTheme(
      displayLarge: KevinTextStyles.displayLarge.copyWith(color: KevinColors.onSurfaceDark),
      displayMedium: KevinTextStyles.displayMedium.copyWith(color: KevinColors.onSurfaceDark),
      headlineLarge: KevinTextStyles.headlineLarge.copyWith(color: KevinColors.onSurfaceDark),
      headlineMedium: KevinTextStyles.headlineMedium.copyWith(color: KevinColors.onSurfaceDark),
      titleLarge: KevinTextStyles.titleLarge.copyWith(color: KevinColors.onSurfaceDark),
      titleMedium: KevinTextStyles.titleMedium.copyWith(color: KevinColors.onSurfaceDark),
      bodyLarge: KevinTextStyles.bodyLarge.copyWith(color: KevinColors.onSurfaceDark),
      bodyMedium: KevinTextStyles.bodyMedium.copyWith(color: KevinColors.onSurfaceDark),
      bodySmall: KevinTextStyles.bodySmall.copyWith(color: Colors.grey.shade400),
      labelLarge: KevinTextStyles.labelLarge.copyWith(color: KevinColors.onSurfaceDark),
      labelSmall: KevinTextStyles.labelSmall.copyWith(color: Colors.grey.shade400),
    ),

    // ── Bottom Navigation ───────────────────────────────────────────────
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      selectedItemColor: KevinColors.primaryLight,
      unselectedItemColor: Colors.grey.shade600,
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
      backgroundColor: KevinColors.surfaceDark,
    ),

    // ── Divider ─────────────────────────────────────────────────────────
    dividerTheme: DividerThemeData(
      color: Colors.grey.shade800,
      thickness: 1,
      space: 1,
    ),
  );
}
