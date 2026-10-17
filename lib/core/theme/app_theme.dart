import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  // Shape sizes from the design
  static const double radiusCard = 16;
  static const double radiusInput = 12;

  // Shadows from the design
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> fabShadow = [
    BoxShadow(
      color: Color(0x40065F46),
      blurRadius: 25,
      spreadRadius: -5,
      offset: Offset(0, 10),
    ),
  ];

  // Builds one text style in Plus Jakarta Sans. Flutter wants line height
  // as a multiplier, so we divide the design's line height by the font size.
  static TextStyle _style(
    double size,
    FontWeight weight,
    double lineHeight, {
    Color color = AppColors.ink,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      height: lineHeight / size,
      color: color,
    );
  }

  /// Big numbers on metric cards (bird count, feed kg, mortality total).
  static TextStyle get statMetric => _style(22, FontWeight.w700, 26);

  // We build the TextTheme by hand so it never clashes with google_fonts.
  static TextTheme get _textTheme {
    return TextTheme(
      displayLarge: _style(40, FontWeight.w700, 48),
      displayMedium: _style(34, FontWeight.w700, 42),
      displaySmall: _style(28, FontWeight.w700, 34),
      headlineLarge: _style(32, FontWeight.w700, 38),
      headlineMedium: _style(24, FontWeight.w700, 30),
      headlineSmall: _style(18, FontWeight.w600, 24),
      titleLarge: _style(20, FontWeight.w600, 26),
      titleMedium: _style(16, FontWeight.w600, 22),
      titleSmall: _style(14, FontWeight.w600, 20),
      bodyLarge: _style(16, FontWeight.w400, 24),
      bodyMedium: _style(14, FontWeight.w400, 20),
      bodySmall: _style(12, FontWeight.w400, 16, color: AppColors.mutedText),
      labelLarge: _style(14, FontWeight.w600, 20),
      labelMedium: _style(13, FontWeight.w500, 18),
      labelSmall: _style(11, FontWeight.w600, 14),
    );
  }

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.amber,
      onSecondary: Colors.white,
      tertiary: AppColors.emerald,
      error: AppColors.red,
      surface: AppColors.canvas,
      onSurface: AppColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas,
      textTheme: _textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _style(18, FontWeight.w600, 24),
      ),

      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: AppColors.border),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusInput),
          ),
          textStyle: _style(16, FontWeight.w600, 22, color: Colors.white),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusInput),
          ),
          textStyle: _style(16, FontWeight.w600, 22, color: AppColors.primary),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: _style(14, FontWeight.w400, 20, color: AppColors.mutedText),
        hintStyle: _style(14, FontWeight.w400, 20, color: AppColors.mutedText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: AppColors.red),
        ),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: CircleBorder(),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle:
            _style(14, FontWeight.w500, 20, color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusInput),
        ),
      ),
    );
  }
}