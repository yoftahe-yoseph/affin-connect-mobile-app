import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AffinColors {
  // Editorial Light Theme (soft alabaster/ivory + deep teal/emerald framing)
  static const Color lightCanvas = Color(0xFFF3F6F4);
  static const Color lightSurface = Color(0xFFFCFDFC);
  static const Color lightBorder = Color(0xFFD2E0DC);
  static const Color lightInk = Color(0xFF0E2421);
  static const Color lightMuted = Color(0xFF46635E);
  static const Color deepTeal = Color(0xFF0F4C44);
  static const Color emerald = Color(0xFF047857);
  static const Color lightMintTint = Color(0xFFE5F2EE);

  // Default Dark Teal/Emerald Theme
  static const Color darkCanvas = Color(0xFF031719);
  static const Color darkSurface = Color(0xFF092825);
  static const Color darkBorder = Color(0xFF14443F);
  static const Color darkInk = Color(0xFFF5FAFA);
  static const Color darkMuted = Color(0xFFA9C0BD);
  static const Color darkEmerald = Color(0xFF00D68F);
  static const Color darkCyan = Color(0xFF00C8D7);

  // Semantic accents
  static const Color amber = Color(0xFFD97706);
  static const Color amberLight = Color(0xFFF59E0B);
  static const Color crimson = Color(0xFFDC2626);
  static const Color rose = crimson;
  static const Color darkBg = darkCanvas;
}

class AffinTheme {
  static ThemeData darkTheme() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: AffinColors.darkInk,
      displayColor: AffinColors.darkInk,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AffinColors.darkCanvas,
      textTheme: baseText,
      colorScheme: const ColorScheme.dark(
        primary: AffinColors.darkEmerald,
        onPrimary: AffinColors.darkCanvas,
        secondary: AffinColors.darkCyan,
        onSecondary: AffinColors.darkCanvas,
        surface: AffinColors.darkSurface,
        onSurface: AffinColors.darkInk,
        outline: AffinColors.darkBorder,
        error: Color(0xFFF87171),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AffinColors.darkSurface,
        foregroundColor: AffinColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AffinColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AffinColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF041D1F),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AffinColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AffinColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AffinColors.darkEmerald, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData lightTheme() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.light().textTheme,
    ).apply(
      bodyColor: AffinColors.lightInk,
      displayColor: AffinColors.lightInk,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AffinColors.lightCanvas,
      textTheme: baseText,
      colorScheme: const ColorScheme.light(
        primary: AffinColors.deepTeal,
        onPrimary: AffinColors.lightSurface,
        secondary: AffinColors.emerald,
        onSecondary: AffinColors.lightSurface,
        surface: AffinColors.lightSurface,
        onSurface: AffinColors.lightInk,
        outline: AffinColors.lightBorder,
        error: AffinColors.crimson,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AffinColors.lightSurface,
        foregroundColor: AffinColors.lightInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AffinColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AffinColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AffinColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AffinColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AffinColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AffinColors.deepTeal, width: 1.5),
        ),
      ),
    );
  }
}
