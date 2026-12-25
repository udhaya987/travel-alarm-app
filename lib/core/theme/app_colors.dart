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
      key: 'ocean',
      label: 'Ocean',
      primary: Color(0xFF005EB2),
      primaryDark: Color(0xFF003060),
      secondary: Color(0xFF2589F5),
      lightContainer: Color(0xFFDDF7FC),
      paleTint: Color(0xFFF3FAFD),
    ),
    AppThemeColorOption(
      key: 'crimson',
      label: 'Crimson',
      primary: Color(0xFFB91C1C),
      primaryDark: Color(0xFF7F1D1D),
      secondary: Color(0xFFEF4444),
      lightContainer: Color(0xFFFEE2E2),
      paleTint: Color(0xFFFEF2F2),
    ),
    AppThemeColorOption(
      key: 'violet',
      label: 'Violet',
      primary: Color(0xFF5B21B6),
      primaryDark: Color(0xFF3B0764),
      secondary: Color(0xFF8B5CF6),
      lightContainer: Color(0xFFEDE9FE),
      paleTint: Color(0xFFF5F3FF),
    ),
    AppThemeColorOption(
      key: 'sage',
      label: 'Sage',
      primary: Color(0xFF15803D),
      primaryDark: Color(0xFF14532D),
      secondary: Color(0xFF22C55E),
      lightContainer: Color(0xFFDCFCE7),
      paleTint: Color(0xFFF0FDF4),
    ),
    AppThemeColorOption(
      key: 'amber',
      label: 'Amber',
      primary: Color(0xFFB45309),
      primaryDark: Color(0xFF78350F),
      secondary: Color(0xFFF59E0B),
      lightContainer: Color(0xFFFEF3C7),
      paleTint: Color(0xFFFFFBEB),
    ),
    AppThemeColorOption(
      key: 'rose',
      label: 'Rose',
      primary: Color(0xFFBE185D),
      primaryDark: Color(0xFF831843),
      secondary: Color(0xFFEC4899),
      lightContainer: Color(0xFFFCE7F3),
      paleTint: Color(0xFFFDF2F8),
    ),
    AppThemeColorOption(
      key: 'vanilla_gold',
      label: 'Vanilla Gold',
      primary: Color(0xFF854D0E),
      primaryDark: Color(0xFF422006),
      secondary: Color(0xFFEAB308),
      lightContainer: Color(0xFFFEF9C3),
      paleTint: Color(0xFFFEFCE8),
    ),
    AppThemeColorOption(
      key: 'mono',
      label: 'Mono',
      primary: Color(0xFF1E293B),
      primaryDark: Color(0xFF0F172A),
      secondary: Color(0xFF64748B),
      lightContainer: Color(0xFFF1F5F9),
      paleTint: Color(0xFFF8FAFC),
    ),
  ];

  static AppThemeColorOption fromCustomColor(Color baseColor, {String label = 'Custom Accent'}) {
    final hsl = HSLColor.fromColor(baseColor);
    final primaryCol = hsl
        .withLightness(hsl.lightness.clamp(0.24, 0.44))
        .withSaturation(hsl.saturation.clamp(0.15, 0.95))
        .toColor();
    final darkCol = hsl
        .withLightness((hsl.lightness * 0.62).clamp(0.12, 0.28))
        .toColor();
    final secondaryCol = hsl
        .withLightness((hsl.lightness + 0.14).clamp(0.40, 0.65))
        .toColor();
    final containerCol = hsl
        .withSaturation((hsl.saturation * 0.65).clamp(0.08, 0.85))
        .withLightness(0.92)
        .toColor();
    final paleCol = hsl
        .withSaturation((hsl.saturation * 0.45).clamp(0.05, 0.7))
        .withLightness(0.97)
        .toColor();
    return AppThemeColorOption(
      key: 'custom:${baseColor.toARGB32().toRadixString(16).padLeft(8, '0')}',
      label: label,
      primary: primaryCol,
      primaryDark: darkCol,
      secondary: secondaryCol,
      lightContainer: containerCol,
      paleTint: paleCol,
    );
  }

  static AppThemeColorOption presetForKey(String key) {
    if (key.startsWith('custom:')) {
      final hex = key.substring('custom:'.length);
      final val = int.tryParse(hex, radix: 16);
      if (val != null) {
        return fromCustomColor(Color(val));
      }
    }
    const legacyAliases = {
      'cyan': 'ocean',
      'sky_blue': 'ocean',
      'aqua': 'ocean',
      'midnight_blue': 'ocean',
      'teal': 'sage',
      'emerald': 'sage',
      'forest_green': 'sage',
      'indigo': 'violet',
      'lavender': 'violet',
      'deep_purple': 'violet',
      'coral': 'amber',
      'burgundy': 'crimson',
      'rose_gold': 'rose',
      'soft_pink': 'rose',
      'slate_grey': 'mono',
    };
    final resolvedKey = legacyAliases[key] ?? key;
    return themePresets.firstWhere(
      (p) => p.key == resolvedKey,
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
