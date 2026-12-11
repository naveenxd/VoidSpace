import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Dark-Tech Spatial Bento design tokens for VoidSpace.
class VoidTheme {
  /// Set to true in offline/headless tests to avoid google_fonts asset errors.
  static bool useSystemFonts = false;

  final Color bgPrimary;
  final Color bgSurface;
  final Color bgCard;
  final Color bgElevated;
  final Color accent;
  final Color accentSecondary;
  final Color accentSoft;
  final Color saffron;
  final Color saffronSoft;
  final Color danger;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textMuted;
  final Color borderSubtle;
  final Color borderMedium;
  final Brightness brightness;

  const VoidTheme({
    required this.bgPrimary,
    required this.bgSurface,
    required this.bgCard,
    required this.bgElevated,
    required this.accent,
    required this.accentSecondary,
    required this.accentSoft,
    required this.saffron,
    required this.saffronSoft,
    required this.danger,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textMuted,
    required this.borderSubtle,
    required this.borderMedium,
    required this.brightness,
  });

  bool get isDark => brightness == Brightness.dark;

  static VoidTheme of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.dark ? dark : light;
  }

  /// Dark-Tech Spatial Obsidian: #050608 void + cyan/indigo spatial depth.
  static final VoidTheme dark = VoidTheme(
    bgPrimary: const Color(0xFF050608),
    bgSurface: const Color(0xFF0C0F15),
    bgCard: const Color(0xFF10141D),
    bgElevated: const Color(0xFF161B26),
    accent: const Color(0xFF22D3EE),
    accentSecondary: const Color(0xFF818CF8),
    accentSoft: const Color(0xFF22D3EE).withValues(alpha: 0.14),
    saffron: const Color(0xFFF59E0B),
    saffronSoft: const Color(0xFFF59E0B).withValues(alpha: 0.14),
    danger: const Color(0xFFF43F5E),
    textPrimary: const Color(0xFFF8FAFC),
    textSecondary: const Color(0xFF94A3B8),
    textTertiary: const Color(0xFF64748B),
    textMuted: const Color(0xFF475569),
    borderSubtle: Colors.white.withValues(alpha: 0.08),
    borderMedium: Colors.white.withValues(alpha: 0.15),
    brightness: Brightness.dark,
  );

  /// Frosted Cool Alabaster for Light Mode.
  static final VoidTheme light = VoidTheme(
    bgPrimary: const Color(0xFFF2F5FA),
    bgSurface: const Color(0xFFE7ECF5),
    bgCard: const Color(0xFFFFFFFF),
    bgElevated: const Color(0xFFFFFFFF),
    accent: const Color(0xFF0891B2),
    accentSecondary: const Color(0xFF4F46E5),
    accentSoft: const Color(0xFF0891B2).withValues(alpha: 0.11),
    saffron: const Color(0xFFD97706),
    saffronSoft: const Color(0xFFD97706).withValues(alpha: 0.12),
    danger: const Color(0xFFE11D48),
    textPrimary: const Color(0xFF0F172A),
    textSecondary: const Color(0xFF475569),
    textTertiary: const Color(0xFF64748B),
    textMuted: const Color(0xFF94A3B8),
    borderSubtle: const Color(0xFFE2E8F0),
    borderMedium: const Color(0xFFCBD5E1),
    brightness: Brightness.light,
  );

  TextStyle displayStyle({
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.1,
    double letterSpacing = -0.8,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textPrimary,
        height: height,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  TextStyle headingStyle({
    double fontSize = 16.5,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double height = 1.25,
    double letterSpacing = -0.3,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textPrimary,
        height: height,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  TextStyle bodyStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.45,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textSecondary,
        height: height,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textSecondary,
      height: height,
    );
  }

  TextStyle monoStyle({
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0.3,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontFamily: 'monospace',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textTertiary,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textTertiary,
      letterSpacing: letterSpacing,
    );
  }
}
