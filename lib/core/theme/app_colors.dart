import 'package:flutter/material.dart';

class AppThemeColorOption {
  const AppThemeColorOption({
    required this.key,
    required this.label,
    required this.primary,
    required this.primaryDark,
    required this.secondary,
    required this.lightContainer,
    required this.paleTint,
  });

  final String key;
  final String label;
  final Color primary;
  final Color primaryDark;
  final Color secondary;
  final Color lightContainer;
  final Color paleTint;
}

class AppColors {
  AppColors._();

  static const List<AppThemeColorOption> themePresets = [
    AppThemeColorOption(
      key: 'cyan',
      label: 'Cyan Blue',
      primary: Color(0xFF29B6D8),
      primaryDark: Color(0xFF1A94B3),
      secondary: Color(0xFF55C5E3),
      lightContainer: Color(0xFFEAF8FC),
      paleTint: Color(0xFFF3FAFC),
    ),
    AppThemeColorOption(
      key: 'teal',
      label: 'Ocean Teal',
      primary: Color(0xFF0D9488),
      primaryDark: Color(0xFF0F766E),
      secondary: Color(0xFF2DD4BF),
      lightContainer: Color(0xFFE6FAF7),
      paleTint: Color(0xFFF0FDFB),
    ),
    AppThemeColorOption(
      key: 'indigo',
      label: 'Royal Indigo',
      primary: Color(0xFF4F46E5),
      primaryDark: Color(0xFF3730A3),
      secondary: Color(0xFF818CF8),
      lightContainer: Color(0xFFEEF2FF),
      paleTint: Color(0xFFF5F7FF),
    ),
    AppThemeColorOption(
      key: 'emerald',
      label: 'Emerald',
      primary: Color(0xFF10B981),
      primaryDark: Color(0xFF047857),
      secondary: Color(0xFF34D399),
      lightContainer: Color(0xFFECFDF5),
      paleTint: Color(0xFFF3FEF9),
    ),
    AppThemeColorOption(
      key: 'coral',
      label: 'Sunset Coral',
      primary: Color(0xFFF97316),
      primaryDark: Color(0xFFC2410C),
      secondary: Color(0xFFFB923C),
      lightContainer: Color(0xFFFFF7ED),
      paleTint: Color(0xFFFFFAF5),
    ),
    AppThemeColorOption(
      key: 'rose',
      label: 'Rose Pink',
      primary: Color(0xFFEC4899),
      primaryDark: Color(0xFFBE185D),
      secondary: Color(0xFFF472B6),
      lightContainer: Color(0xFFFDF2F8),
      paleTint: Color(0xFFFEF7FB),
    ),
  ];

  static AppThemeColorOption presetForKey(String key) {
    return themePresets.firstWhere(
      (p) => p.key == key,
      orElse: () => themePresets.first,
    );
  }

  static void applyThemeColor(String key) {
    final p = presetForKey(key);
    primary = p.primary;
    primaryDark = p.primaryDark;
    secondary = p.secondary;
    lavenderContainer = p.lightContainer;
    paleBlue = p.paleTint;
    pastelPink = p.lightContainer;
  }

  // Light & Minimal Palette (updated dynamically by applyThemeColor)
  static const Color background = Color(0xFFFAFCFD);
  static const Color surface = Color(0xFFFFFFFF);
  static Color lavenderContainer = const Color(0xFFEAF8FC);
  static Color paleBlue = const Color(0xFFF3FAFC);
  static const Color lavenderBorder = Color(0xFFE6EEF2);

  static Color primary = const Color(0xFF29B6D8);
  static Color primaryDark = const Color(0xFF1A94B3);
  static Color secondary = const Color(0xFF55C5E3);
  static Color pastelPink = const Color(0xFFEAF8FC);

  static const Color textPrimary = Color(0xFF20232B);
  static const Color textSecondary = Color(0xFF858B96);
  static const Color textMuted = Color(0xFF9BA2AC);

  static const Color gpsGood = Color(0xFF10B981);
  static const Color gpsFair = Color(0xFFF59E0B);
  static const Color gpsLost = Color(0xFFEF4444);

  static const Color cardShadow = Color(0x1020232B);

  static LinearGradient get primaryGradient => LinearGradient(
        colors: [primary, secondary],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );
}
