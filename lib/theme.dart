import 'package:flutter/material.dart';

/// tailwind.config.js içindeki bg / card / accent / muted değerlerini
/// buraya birebir taşıyın; aşağıdakiler MediaCard'daki sabit renklerden
/// ve tahminlerden geliyor.
class AppColors {
  static const bg = Color(0xFF08090D);
  static const card = Color(0xFF12151E);
  static const cardAlt = Color(0xFF181C2B);
  static const border = Color(0x1AFFFFFF);
  static const accent = Color(0xFF7C3AED);
  static const muted = Color(0xFF9CA3AF);
  static const star = Color(0xFFFACC15);
  static const danger = Color(0xFFF87171);
  static const ok = Color(0xFF34D399);
  static const warn = Color(0xFFFCD34D);
  static const info = Color(0xFF38BDF8);
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accent,
      surface: AppColors.card,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.card,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    textTheme: base.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
  );
}
