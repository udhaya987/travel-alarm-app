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
    AppThemeColorOption(
      key: 'sky_blue',
      label: 'Sky Blue',
      primary: Color(0xFF0284C7),
      primaryDark: Color(0xFF0369A1),
      secondary: Color(0xFF38BDF8),
      lightContainer: Color(0xFFE0F2FE),
      paleTint: Color(0xFFF0F9FF),
    ),
    AppThemeColorOption(
      key: 'lavender',
      label: 'Lavender',
      primary: Color(0xFF7C3AED),
      primaryDark: Color(0xFF5B21B6),
      secondary: Color(0xFFA78BFA),
      lightContainer: Color(0xFFEDE9FE),
      paleTint: Color(0xFFF5F3FF),
    ),
    AppThemeColorOption(
      key: 'midnight_blue',
      label: 'Midnight Blue',
      primary: Color(0xFF1E3A8A),
      primaryDark: Color(0xFF172554),
      secondary: Color(0xFF3B82F6),
      lightContainer: Color(0xFFDBEAFE),
      paleTint: Color(0xFFEFF6FF),
    ),
    AppThemeColorOption(
      key: 'rose_gold',
      label: 'Rose Gold',
      primary: Color(0xFFB76E79),
      primaryDark: Color(0xFF8C4A54),
      secondary: Color(0xFFE09F9E),
      lightContainer: Color(0xFFFCECEF),
      paleTint: Color(0xFFFFF7F8),
    ),
    AppThemeColorOption(
      key: 'aqua',
      label: 'Aqua',
      primary: Color(0xFF06B6D4),
      primaryDark: Color(0xFF0E7490),
      secondary: Color(0xFF67E8F9),
      lightContainer: Color(0xFFCFFAFE),
      paleTint: Color(0xFFECFEFF),
    ),
    AppThemeColorOption(
      key: 'deep_purple',
      label: 'Deep Purple',
      primary: Color(0xFF6D28D9),
      primaryDark: Color(0xFF4C1D95),
      secondary: Color(0xFF8B5CF6),
      lightContainer: Color(0xFFEDE9FE),
      paleTint: Color(0xFFF5F3FF),
    ),
    AppThemeColorOption(
      key: 'burgundy',
      label: 'Burgundy',
      primary: Color(0xFF881337),
      primaryDark: Color(0xFF4C0519),
      secondary: Color(0xFFBE123C),
      lightContainer: Color(0xFFFFE4E6),
      paleTint: Color(0xFFFFF1F2),
    ),
    AppThemeColorOption(
      key: 'slate_grey',
      label: 'Slate Grey',
      primary: Color(0xFF475569),
      primaryDark: Color(0xFF1E293B),
      secondary: Color(0xFF64748B),
      lightContainer: Color(0xFFF1F5F9),
      paleTint: Color(0xFFF8FAFC),
    ),
    AppThemeColorOption(
      key: 'soft_pink',
      label: 'Soft Pink',
      primary: Color(0xFFDB2777),
      primaryDark: Color(0xFF9D174D),
      secondary: Color(0xFFF472B6),
      lightContainer: Color(0xFFFCE7F3),
      paleTint: Color(0xFFFDF2F8),
    ),
    AppThemeColorOption(
      key: 'forest_green',
      label: 'Forest Green',
      primary: Color(0xFF15803D),
      primaryDark: Color(0xFF14532D),
      secondary: Color(0xFF22C55E),
      lightContainer: Color(0xFFDCFCE7),
      paleTint: Color(0xFFF0FDF4),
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
