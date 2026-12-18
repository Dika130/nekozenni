import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class CyberNekoColors {
  CyberNekoColors._();

  // Primary Palette: Dark Modern Futuristic — Orange, Gray, White
  static const Color background = Color(0xFF111318); // Obsidian Graphite
  static const Color surface = Color(0xFF1A1D24); // Carbon Gray
  static const Color surfaceElevated = Color(0xFF252A34); // Titanium Slate
  static const Color border = Color(0xFF323846); // Alloy Border

  static const Color orange = Color(0xFFFF7A00); // Cyber Orange
  static const Color orangeLight = Color(0xFFFFA033); // Solar Amber
  static const Color orangeGlow = Color(0x33FF7A00);

  static const Color white = Color(0xFFFFFFFF); // Pure White
  static const Color textPrimary = Color(0xFFF4F6FA);
  static const Color textSecondary = Color(0xFFA1A8B8); // Silver Ash
  static const Color textMuted = Color(0xFF6B7280); // Dim Steel

  static const Color incomeAccent = Color(0xFF34D399); // Clean Mint for positive cashflow
  static const Color danger = Color(0xFFFF453A); // Signal Red-Orange
  static const Color warning = Color(0xFFFFB020);
}

class CyberNekoTheme {
  CyberNekoTheme._();

  static ThemeData build() {
    final bodyFont = GoogleFonts.plusJakartaSans();
    final headingFont = GoogleFonts.spaceGrotesk();

    final baseText = ThemeData.dark().textTheme.apply(
          fontFamily: bodyFont.fontFamily,
          bodyColor: CyberNekoColors.textPrimary,
          displayColor: CyberNekoColors.white,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: CyberNekoColors.background,
      colorScheme: const ColorScheme.dark(
        primary: CyberNekoColors.orange,
        onPrimary: CyberNekoColors.background,
        secondary: CyberNekoColors.orangeLight,
        onSecondary: CyberNekoColors.background,
        surface: CyberNekoColors.surface,
        onSurface: CyberNekoColors.textPrimary,
        error: CyberNekoColors.danger,
        onError: CyberNekoColors.white,
        outline: CyberNekoColors.border,
      ),
      textTheme: baseText.copyWith(
        displaySmall: headingFont.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: CyberNekoColors.white,
          letterSpacing: -0.6,
        ),
        headlineMedium: headingFont.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: CyberNekoColors.white,
          letterSpacing: -0.3,
        ),
        headlineSmall: headingFont.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: CyberNekoColors.white,
        ),
        titleMedium: headingFont.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: CyberNekoColors.white,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: CyberNekoColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: headingFont.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: CyberNekoColors.white,
        ),
        iconTheme: const IconThemeData(color: CyberNekoColors.white),
      ),
      cardTheme: CardThemeData(
        color: CyberNekoColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CyberNekoColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CyberNekoColors.surfaceElevated,
        hintStyle: const TextStyle(color: CyberNekoColors.textMuted),
        labelStyle: const TextStyle(color: CyberNekoColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CyberNekoColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CyberNekoColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CyberNekoColors.orange, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CyberNekoColors.orange,
          foregroundColor: CyberNekoColors.background,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: headingFont.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CyberNekoColors.white,
          side: const BorderSide(color: CyberNekoColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: CyberNekoColors.surfaceElevated,
        selectedColor: CyberNekoColors.orange,
        labelStyle: const TextStyle(color: CyberNekoColors.textPrimary, fontSize: 12),
        secondaryLabelStyle: const TextStyle(
          color: CyberNekoColors.background,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: CyberNekoColors.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: CyberNekoColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: CyberNekoColors.white),
        actionTextColor: CyberNekoColors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: CyberNekoColors.orange, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: CyberNekoColors.border,
        thickness: 1,
      ),
    );
  }
}
