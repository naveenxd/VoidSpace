import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Nothing OS monochrome + Nothing Red (#D71921) design tokens.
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

  static const Color nothingRed = Color(0xFFD71921);

  /// Nothing OS Dark: True #000000 void, matte #121212 cards, #D71921 red.
  static final VoidTheme dark = VoidTheme(
    bgPrimary: const Color(0xFF000000),
    bgSurface: const Color(0xFF0C0C0C),
    bgCard: const Color(0xFF121212),
    bgElevated: const Color(0xFF1A1A1A),
    accent: nothingRed,
    accentSoft: nothingRed.withValues(alpha: 0.14),
    saffron: nothingRed,
    saffronSoft: nothingRed.withValues(alpha: 0.14),
    danger: nothingRed,
    textPrimary: const Color(0xFFFFFFFF),
    textSecondary: const Color(0xFFA0A0A0),
    textTertiary: const Color(0xFF6B6B6B),
    textMuted: const Color(0xFF424242),
    borderSubtle: const Color(0xFF222222),
    borderMedium: const Color(0xFF333333),
    brightness: Brightness.dark,
  );

  /// Nothing OS Light: Crisp #F4F4F4 paper, #FFFFFF cards, #D71921 red.
  static final VoidTheme light = VoidTheme(
    bgPrimary: const Color(0xFFF4F4F4),
    bgSurface: const Color(0xFFEAEAEA),
    bgCard: const Color(0xFFFFFFFF),
    bgElevated: const Color(0xFFFFFFFF),
    accent: nothingRed,
    accentSoft: nothingRed.withValues(alpha: 0.10),
    saffron: nothingRed,
    saffronSoft: nothingRed.withValues(alpha: 0.10),
    danger: nothingRed,
    textPrimary: const Color(0xFF0A0A0A),
    textSecondary: const Color(0xFF555555),
    textTertiary: const Color(0xFF848484),
    textMuted: const Color(0xFFB5B5B5),
    borderSubtle: const Color(0xFFE0E0E0),
    borderMedium: const Color(0xFFC6C6C6),
    brightness: Brightness.light,
  );

  TextStyle displayStyle({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double height = 1.1,
    double letterSpacing = 0.6,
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
    return GoogleFonts.spaceMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  TextStyle headingStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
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
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textTertiary,
      letterSpacing: letterSpacing,
    );
  }
}
