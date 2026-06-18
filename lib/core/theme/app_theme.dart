import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

export 'app_tokens.dart';

class AppColors {
  // Brand
  static const navy = Color(0xFF1A2F6E);
  static const navyDark = Color(0xFF122052);
  static const navyLight = Color(0xFFE8EDF8);
  static const orange = Color(0xFFF07820);
  static const orangeDark = Color(0xFFC45E10);
  // Selected rows, icon backgrounds
  static const orangeLight = Color(0xFFFEF0E8);
  // Info boxes, onboarding slide 1 background
  static const orangeLighter = Color(0xFFFEF2E6);

  // Backgrounds
  static const background = Color(0xFFF7F8FA);
  static const surface = Color(0xFFFFFFFF);
  static const muted = Color(0xFFF0F2F5);
  static const inputBg = Color(0xFFF9FAFB);

  // Text
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF374151);
  static const textMuted = Color(0xFF6B7280);
  static const textHint = Color(0xFF9CA3AF);
  static const textPlaceholder = Color(0xFFC4C9D4);

  // Border
  static const border = Color(0xFFE5E7EB);
  // Progress dots inactive, timeline upcoming dots
  static const borderLight = Color(0xFFD1D5DB);

  // Semantic
  static const success = Color(0xFF10B981);
  static const successLight = Color(0xFFD1FAE5);
  static const error = Color(0xFFEF4444);
  static const errorLight = Color(0xFFFEF2F2);
  static const errorBorder = Color(0xFFFECACA);
  static const errorText = Color(0xFFDC2626);
  static const warning = Color(0xFFF59E0B);
  static const warningLight = Color(0xFFFEF3C7);

  // Status badges (bg / text / dot)
  static const statusPendingBg = Color(0xFFFEF3C7);
  static const statusPendingText = Color(0xFF92400E);
  static const statusPendingDot = Color(0xFFF59E0B);
  static const statusAssignedBg = Color(0xFFDBEAFE);
  static const statusAssignedText = Color(0xFF1E40AF);
  static const statusAssignedDot = Color(0xFF3B82F6);
  static const statusTransitBg = Color(0xFFEDE9FE);
  static const statusTransitText = Color(0xFF5B21B6);
  static const statusTransitDot = Color(0xFF7C3AED);
  static const statusDeliveredBg = Color(0xFFD1FAE5);
  static const statusDeliveredText = Color(0xFF065F46);
  static const statusDeliveredDot = Color(0xFF10B981);
  static const statusCancelledBg = Color(0xFFF3F4F6);
  static const statusCancelledText = Color(0xFF4B5563);
  static const statusCancelledDot = Color(0xFF9CA3AF);

  // Aliases for backward compat
  static const primary = navy;
  static const primaryDark = navyDark;
  static const accent = orange;
  static const divider = border;
  static const cardShadow = Color(0x0F000000);
}

class AppTheme {
  static TextTheme _buildTextTheme() {
    return GoogleFonts.dmSansTextTheme().copyWith(
      displayLarge: GoogleFonts.outfit(
          fontSize: 36, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      displayMedium: GoogleFonts.outfit(
          fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      displaySmall: GoogleFonts.outfit(
          fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineLarge: GoogleFonts.outfit(
          fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineMedium: GoogleFonts.outfit(
          fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineSmall: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      titleLarge: GoogleFonts.outfit(
          fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      titleMedium: GoogleFonts.outfit(
          fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      titleSmall: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      bodyLarge: GoogleFonts.dmSans(
          fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.textPrimary),
      bodyMedium: GoogleFonts.dmSans(
          fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textPrimary),
      bodySmall: GoogleFonts.dmSans(
          fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.textMuted),
      labelLarge: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
      labelMedium: GoogleFonts.dmSans(
          fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted),
      labelSmall: GoogleFonts.dmSans(
          fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textHint),
    );
  }

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.navy,
          brightness: Brightness.light,
          primary: AppColors.navy,
          secondary: AppColors.orange,
          surface: AppColors.surface,
          error: AppColors.error,
        ),
        scaffoldBackgroundColor: AppColors.background,
        textTheme: _buildTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          shadowColor: Colors.black12,
          centerTitle: false,
          titleTextStyle: GoogleFonts.outfit(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
          iconTheme: const IconThemeData(color: AppColors.textSecondary),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            textStyle: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            minimumSize: const Size(double.infinity, 52),
            side: const BorderSide(color: AppColors.navy, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(29),
            borderSide: const BorderSide(color: AppColors.border, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(29),
            borderSide: const BorderSide(color: AppColors.border, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(29),
            borderSide: const BorderSide(color: AppColors.orange, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(29),
            borderSide: const BorderSide(color: AppColors.error, width: 2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(29),
            borderSide: const BorderSide(color: AppColors.error, width: 2),
          ),
          hintStyle: GoogleFonts.dmSans(
              color: AppColors.textPlaceholder, fontSize: 14),
          labelStyle:
              GoogleFonts.outfit(color: AppColors.navy, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.orange,
          unselectedItemColor: AppColors.textHint,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          selectedLabelStyle:
              GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w500),
          unselectedLabelStyle:
              GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        dividerTheme: const DividerThemeData(
          color: AppColors.border,
          thickness: 1,
          space: 1,
        ),
        dialogTheme: DialogThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: AppColors.surface,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
}
