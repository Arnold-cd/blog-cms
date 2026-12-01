import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

class AppTheme {
  static const List<String> fontFallbacks = ["NotoSansMeeteiMayek"];

  // Dark Palette (Warm Obsidian & Archival Gold)
  static const Color darkBg = Color(0xFF0F0F0E);
  static const Color darkSurface = Color(0xFF181816);
  static const Color darkCard = Color(0xFF181816);
  static const Color darkElevated = Color(0xFF22221F);
  static const Color darkBorder = Color(0xFF2A2A26);
  static const Color darkTextPrimary = Color(0xFFF5F2EB);
  static const Color darkTextSecondary = Color(0xFFA39E93);
  static const Color darkGold = Color(0xFFE0C278);
  static const Color darkGoldSurface = Color(0xFF2D2618);

  // Light Palette (Warm Ivory Parchment & Deep Ochre)
  static const Color lightBg = Color(0xFFF8F5EE);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFEFECE4);
  static const Color lightBorder = Color(0xFFE4DFD3);
  static const Color lightTextPrimary = Color(0xFF1C1A15);
  static const Color lightTextSecondary = Color(0xFF6F6A5E);
  static const Color lightGold = Color(0xFF78560F);
  static const Color lightGoldSurface = Color(0xFFEFE8D6);

  // Accents (kept compatible with existing references)
  static const Color cyanAccent = Color(0xFF78560F);
  static const Color emeraldAccent = Color(0xFF10B981);
  static const Color roseAccent = Color(0xFFF43F5E);

  static Color accent(bool isDark) => isDark ? darkGold : lightGold;
  static Color accentSurface(bool isDark) =>
      isDark ? darkGoldSurface : lightGoldSurface;
  static Color elevated(bool isDark) => isDark ? darkElevated : lightElevated;
  static Color border(bool isDark) => isDark ? darkBorder : lightBorder;
  static Color textPrimary(bool isDark) =>
      isDark ? darkTextPrimary : lightTextPrimary;
  static Color textSecondary(bool isDark) =>
      isDark ? darkTextSecondary : lightTextSecondary;

  static TextStyle serif({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.newsreader(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    ).copyWith(fontFamilyFallback: fontFallbacks);
  }

  static ThemeData light() {
    final baseText = GoogleFonts.interTextTheme(ThemeData.light().textTheme);
    final fallbackText = baseText
        .apply(
          fontFamilyFallback: fontFallbacks,
          bodyColor: lightTextPrimary,
          displayColor: lightTextPrimary,
        )
        .copyWith(
          headlineLarge: serif(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: lightTextPrimary,
            letterSpacing: -0.5,
          ),
          headlineMedium: serif(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: lightTextPrimary,
            letterSpacing: -0.4,
          ),
          titleLarge: serif(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: lightTextPrimary,
            letterSpacing: -0.3,
          ),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      colorScheme: const ColorScheme.light(
        surface: lightSurface,
        primary: lightGold,
        onPrimary: Colors.white,
        secondary: lightGold,
        outline: lightBorder,
      ),
      textTheme: fallbackText,
      appBarTheme: AppBarTheme(
        backgroundColor: lightBg.withValues(alpha: 0.96),
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: lightTextPrimary),
        titleTextStyle: serif(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: lightTextPrimary,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: lightBorder),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final baseText = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    final fallbackText = baseText
        .apply(
          fontFamilyFallback: fontFallbacks,
          bodyColor: darkTextPrimary,
          displayColor: darkTextPrimary,
        )
        .copyWith(
          headlineLarge: serif(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: darkTextPrimary,
            letterSpacing: -0.5,
          ),
          headlineMedium: serif(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: darkTextPrimary,
            letterSpacing: -0.4,
          ),
          titleLarge: serif(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: darkTextPrimary,
            letterSpacing: -0.3,
          ),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      colorScheme: const ColorScheme.dark(
        surface: darkSurface,
        primary: darkGold,
        onPrimary: Color(0xFF1C1A15),
        secondary: darkGold,
        outline: darkBorder,
      ),
      textTheme: fallbackText,
      appBarTheme: AppBarTheme(
        backgroundColor: darkBg.withValues(alpha: 0.96),
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: darkTextPrimary),
        titleTextStyle: serif(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: darkTextPrimary,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: darkBorder),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}
