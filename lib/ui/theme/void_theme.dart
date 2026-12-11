import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Refined surface and typography tokens for VoidSpace.
class VoidTheme {
  /// Set to true in offline/headless tests to avoid google_fonts asset errors.
  static bool useSystemFonts = false;

  final Color bgPrimary;
  final Color bgSurface;
  final Color bgCard;
  final Color bgElevated;
  final Color accent;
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

  /// Deep obsidian canvas with crisp hairline separation.
  static final VoidTheme dark = VoidTheme(
    bgPrimary: const Color(0xFF09090B),
    bgSurface: const Color(0xFF111114),
    bgCard: const Color(0xFF141418),
    bgElevated: const Color(0xFF1B1B20),
    accent: const Color(0xFF14B8A6),
    accentSoft: const Color(0xFF14B8A6).withValues(alpha: 0.14),
    saffron: const Color(0xFFF59E0B),
    saffronSoft: const Color(0xFFF59E0B).withValues(alpha: 0.14),
    danger: const Color(0xFFEF4444),
    textPrimary: const Color(0xFFFAFAFA),
    textSecondary: const Color(0xFFA1A1AA),
    textTertiary: const Color(0xFF71717A),
    textMuted: const Color(0xFF52525B),
    borderSubtle: const Color(0xFF1F1F24),
    borderMedium: const Color(0xFF2E2E36),
    brightness: Brightness.dark,
  );

  /// Warm alabaster paper with crisp ink contrast.
  static final VoidTheme light = VoidTheme(
    bgPrimary: const Color(0xFFF8F7F4),
    bgSurface: const Color(0xFFF0EEE9),
    bgCard: const Color(0xFFFFFFFF),
    bgElevated: const Color(0xFFFFFFFF),
    accent: const Color(0xFF0D7368),
    accentSoft: const Color(0xFF0D7368).withValues(alpha: 0.10),
    saffron: const Color(0xFFC27803),
    saffronSoft: const Color(0xFFC27803).withValues(alpha: 0.10),
    danger: const Color(0xFFDC2626),
    textPrimary: const Color(0xFF111113),
    textSecondary: const Color(0xFF52525B),
    textTertiary: const Color(0xFF71717A),
    textMuted: const Color(0xFFA1A1AA),
    borderSubtle: const Color(0xFFE6E4DD),
    borderMedium: const Color(0xFFD4D1C7),
    brightness: Brightness.light,
  );

  TextStyle displayStyle({
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.12,
    double letterSpacing = -0.5,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontFamily: 'serif',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textPrimary,
        height: height,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.dmSerifDisplay(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  TextStyle headingStyle({
    double fontSize = 17,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double height = 1.25,
    double letterSpacing = -0.25,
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
    return GoogleFonts.plusJakartaSans(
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
    double height = 1.48,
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
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0.2,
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
