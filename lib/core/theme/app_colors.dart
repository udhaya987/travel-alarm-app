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
      label: 'DestAlert Blue',
      primary: Color(0xFF005EB2),
      primaryDark: Color(0xFF003060),
      secondary: Color(0xFF2589F5),
      lightContainer: Color(0xFFDDF7FC),
      paleTint: Color(0xFFF8FAFC),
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

  // Stitch DestAlert Light Palette (updated dynamically by applyThemeColor)
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static Color lavenderContainer = const Color(0xFFDDF7FC);
  static Color paleBlue = const Color(0xFFF8FAFC);
  static const Color lavenderBorder = Color(0xFFECEFF2);

  static Color primary = const Color(0xFF005EB2);
  static Color primaryDark = const Color(0xFF003060);
  static Color secondary = const Color(0xFF2589F5);
  static Color pastelPink = const Color(0xFFDDF7FC);

  static const Color textPrimary = Color(0xFF252A30);
  static const Color textSecondary = Color(0xFF5A5F66);
  static const Color textMuted = Color(0xFF858B93);

  static const Color gpsGood = Color(0xFF006E2F);
  static const Color gpsFair = Color(0xFF855300);
  static const Color gpsLost = Color(0xFFBA1A1A);

  // Explicit Stitch DestAlert Design System tokens
  static const Color cyanTint = Color(0xFFDDF7FC);
  static const Color onCyanTint = Color(0xFF003060);
  static const Color brandBlue = Color(0xFF2589F5);
  static const Color secondaryCyan = Color(0xFF64D8E9);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color onSurface = Color(0xFF252A30);
  static const Color onSurfaceMuted = Color(0xFF5A5F66);
  static const Color secondaryText = Color(0xFF858B93);
  static const Color divider = Color(0xFFECEFF2);
  static const Color successContainer = Color(0xFFE8FAEE);
  static const Color onSuccessContainer = Color(0xFF005321);
  static const Color errorContainer = Color(0xFFFFEDEA);
  static const Color onErrorContainer = Color(0xFF93000A);

  static const Color cardShadow = Color(0x0A252A30);

  static LinearGradient get primaryGradient => LinearGradient(
        colors: [primary, secondary],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );
}
