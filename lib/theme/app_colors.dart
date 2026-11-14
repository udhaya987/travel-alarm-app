import 'package:flutter/material.dart';

class AppColors {
  // Theme Backgrounds & Surfaces (Refined Dark Minimalist)
  static const Color surface = Color(0xFF0B132B);
  static const Color surfaceDim = Color(0xFF080F23);
  static const Color surfaceBright = Color(0xFF283C6C);
  static const Color surfaceContainerLowest = Color(0xFF060A18);
  static const Color surfaceContainerLow = Color(0xFF0F1A38);
  static const Color surfaceContainer = Color(0xFF16223F);
  static const Color surfaceContainerHigh = Color(0xFF1E2D52);
  static const Color surfaceContainerHighest = Color(0xFF24355D);
  static const Color surfaceVariant = Color(0xFF1E2D52);

  // Content & Typography Colors
  static const Color onSurface = Color(0xFFF1F5F9);
  static const Color onSurfaceVariant = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color outline = Color(0xFF475E8D);
  static const Color outlineVariant = Color(0xFF2C3D66);

  // Brand Accents
  static const Color primary = Color(0xFF00F5D4); // Cosmic Cyan
  static const Color onPrimary = Color(0xFF051B17);
  static const Color primaryContainer = Color(0xFF004D40);
  static const Color onPrimaryContainer = Color(0xFF00F5D4);

  // Functional Telemetry Colors
  static const Color secondary = Color(0xFF10B981); // Emerald Green (GPS lock / Active)
  static const Color onSecondary = Color(0xFF051B17);
  static const Color secondaryContainer = Color(0xFF24355A);
  
  static const Color warning = Color(0xFFF59E0B); // Amber warning
  static const Color error = Color(0xFFFFB4AB); // Signal loss / Critical
  static const Color errorContainer = Color(0xFF93000A);
  static const Color onError = Color(0xFF690005);

  // Theme Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF00F5D4)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroSoundwaveGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF00F5D4)],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );
}
