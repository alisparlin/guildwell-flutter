import 'package:flutter/material.dart';

/// Mirrors the CSS custom properties in the webclient's theme.css
class AppColors {
  AppColors._();

  static const bg = Color(0xFF0D1117);
  static const card = Color(0xFF161B27);
  static const input = Color(0xFF1C2535);
  static const border = Color(0x12FFFFFF); // rgba(255,255,255,0.07)
  static const text = Color(0xFFE2E8F0);
  static const textMuted = Color(0xFF6B7280);
  static const accent = Color(0xFF16DBBE);
  static const accentStrong = Color(0xFF00C896);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const success = Color(0xFF22C55E);
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    const base = TextTheme(
      displayLarge: TextStyle(color: AppColors.text),
      displayMedium: TextStyle(color: AppColors.text),
      headlineLarge: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 22),
      headlineMedium: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 18),
      headlineSmall: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 15),
      titleLarge: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 16),
      titleMedium: TextStyle(fontWeight: FontWeight.w500, color: AppColors.text, fontSize: 14),
      bodyLarge: TextStyle(color: AppColors.text, fontSize: 15),
      bodyMedium: TextStyle(color: AppColors.text, fontSize: 13.5),
      bodySmall: TextStyle(color: AppColors.textMuted, fontSize: 12),
      labelLarge: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 14),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        onPrimary: AppColors.bg,
        secondary: AppColors.accentStrong,
        surface: AppColors.card,
        onSurface: AppColors.text,
        error: AppColors.error,
      ),
      textTheme: base,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.text,
          fontSize: 17,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.input,
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.bg,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 0),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.card,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.accent.withOpacity(0.15),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.accent);
          }
          return const IconThemeData(color: AppColors.textMuted);
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.card,
        contentTextStyle: const TextStyle(color: AppColors.text),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
