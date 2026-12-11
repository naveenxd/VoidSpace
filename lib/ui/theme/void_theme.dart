import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Nothing Design System tokens (dominikmartn/nothing-design-skill).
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
  final Color success;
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
    required this.success,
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

  static const Color nothingRed = Color(0xFFD71921);

  /// Dark Mode: OLED #000000, #111111 surface, #1A1A1A raised, #222222/#333333 borders.
  static final VoidTheme dark = VoidTheme(
    bgPrimary: const Color(0xFF000000),
    bgSurface: const Color(0xFF1A1A1A),
    bgCard: const Color(0xFF111111),
    bgElevated: const Color(0xFF1A1A1A),
    accent: nothingRed,
    accentSoft: nothingRed.withValues(alpha: 0.15),
    saffron: const Color(0xFFD4A843),
    saffronSoft: const Color(0xFFD4A843).withValues(alpha: 0.15),
    danger: nothingRed,
    success: const Color(0xFF4A9E5C),
    textPrimary: const Color(0xFFFFFFFF),
    textSecondary: const Color(0xFFE8E8E8),
    textTertiary: const Color(0xFF999999),
    textMuted: const Color(0xFF666666),
    borderSubtle: const Color(0xFF222222),
    borderMedium: const Color(0xFF333333),
    brightness: Brightness.dark,
  );

  /// Light Mode: Printed technical manual (#F5F5F5 paper, #FFFFFF cards).
  static final VoidTheme light = VoidTheme(
    bgPrimary: const Color(0xFFF5F5F5),
    bgSurface: const Color(0xFFF0F0F0),
    bgCard: const Color(0xFFFFFFFF),
    bgElevated: const Color(0xFFFFFFFF),
    accent: nothingRed,
    accentSoft: nothingRed.withValues(alpha: 0.12),
    saffron: const Color(0xFFD4A843),
    saffronSoft: const Color(0xFFD4A843).withValues(alpha: 0.12),
    danger: nothingRed,
    success: const Color(0xFF4A9E5C),
    textPrimary: const Color(0xFF000000),
    textSecondary: const Color(0xFF1A1A1A),
    textTertiary: const Color(0xFF666666),
    textMuted: const Color(0xFF999999),
    borderSubtle: const Color(0xFFE8E8E8),
    borderMedium: const Color(0xFFCCCCCC),
    brightness: Brightness.light,
  );

  TextStyle displayStyle({
    double fontSize = 36,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.1,
    double letterSpacing = -0.4,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontFamily: 'monospace',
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
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.25,
    double letterSpacing = -0.2,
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
    double height = 1.5,
  }) {
    if (useSystemFonts) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textSecondary,
        height: height,
      );
    }
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textSecondary,
      height: height,
    );
  }

  TextStyle monoStyle({
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double letterSpacing = 0.8,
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
    return GoogleFonts.spaceMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textTertiary,
      letterSpacing: letterSpacing,
    );
  }
}
