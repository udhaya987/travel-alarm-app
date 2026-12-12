import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Bright Cyan-Blue & White Official Theme Palette
  static const Color background = Color(0xFFFAFCFD);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color lavenderContainer = Color(0xFFEAF8FC);
  static const Color paleBlue = Color(0xFFF3FAFC);
  static const Color lavenderBorder = Color(0xFFE6EEF2);

  static const Color primary = Color(0xFF29B6D8);
  static const Color primaryDark = Color(0xFF1A94B3);
  static const Color secondary = Color(0xFF55C5E3);
  static const Color pastelPink = Color(0xFFEAF8FC);

  static const Color textPrimary = Color(0xFF20232B);
  static const Color textSecondary = Color(0xFF858B96);
  static const Color textMuted = Color(0xFF9BA2AC);

  static const Color gpsGood = Color(0xFF10B981);
  static const Color gpsFair = Color(0xFFF59E0B);
  static const Color gpsLost = Color(0xFFEF4444);

  static const Color cardShadow = Color(0x1020232B);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
