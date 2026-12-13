import 'package:material_ui/material_ui.dart';

class AppColors {
  static const cream = Color(0xFFFAF8F3);
  static const paper = Color(0xFFFFFFFF);
  static const gold = Color(0xFFD8A927);
  static const goldDark = Color(0xFFC99712);
  static const ink = Color(0xFF222631);
  static const muted = Color(0xFF70798A);
  static const border = Color(0xFFE9E2D7);
  static const track = Color(0xFFF0EBE1);
  static const success = Color(0xFF19855C);
  static const danger = Color(0xFFDF443B);
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.gold,
        surface: AppColors.cream,
        primary: AppColors.gold,
        onPrimary: AppColors.ink,
        onSurface: AppColors.ink,
        error: AppColors.danger,
      ),
      fontFamily: 'sans-serif',
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: const TextStyle(
          color: AppColors.ink,
          fontFamily: 'serif',
          fontSize: 32,
          fontWeight: FontWeight.w600,
          height: 1.15,
        ),
        headlineMedium: const TextStyle(
          color: AppColors.ink,
          fontFamily: 'serif',
          fontSize: 25,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
        titleLarge: const TextStyle(
          color: AppColors.ink,
          fontFamily: 'serif',
          fontSize: 23,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: const TextStyle(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: const TextStyle(color: AppColors.ink, fontSize: 16),
        bodyMedium: const TextStyle(color: AppColors.ink, fontSize: 14),
        bodySmall: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.cream,
        selectedItemColor: AppColors.goldDark,
        unselectedItemColor: AppColors.muted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontSize: 12),
        unselectedLabelStyle: TextStyle(fontSize: 12),
      ),
      dividerColor: AppColors.border,
    );
  }
}
