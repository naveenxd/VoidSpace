import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic design tokens for VoidSpace's "Archival Index & Quiet Studio" UI.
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

  /// "Obsidian Studio" — deep ink surfaces with luminous teal & warm amber.
  static final VoidTheme dark = VoidTheme(
    bgPrimary: const Color(0xFF0B0D10),
    bgSurface: const Color(0xFF11151B),
    bgCard: const Color(0xFF151921),
    bgElevated: const Color(0xFF1C222D),
    accent: const Color(0xFF2DD4BF),
    accentSoft: const Color(0xFF2DD4BF).withValues(alpha: 0.14),
    saffron: const Color(0xFFF59E0B),
    saffronSoft: const Color(0xFFF59E0B).withValues(alpha: 0.14),
    danger: const Color(0xFFF87171),
    textPrimary: const Color(0xFFF2EFE9),
    textSecondary: const Color(0xFFA8B0BD),
    textTertiary: const Color(0xFF727B8A),
    textMuted: const Color(0xFF4C5361),
    borderSubtle: const Color(0xFF232833),
    borderMedium: const Color(0xFF323947),
    brightness: Brightness.dark,
  );

  /// "Warm Paper Archive" — alabaster paper with deep teal & burnished saffron.
  static final VoidTheme light = VoidTheme(
    bgPrimary: const Color(0xFFF6F4EF),
    bgSurface: const Color(0xFFEDE9E0),
    bgCard: const Color(0xFFFFFFFF),
    bgElevated: const Color(0xFFFAF8F5),
    accent: const Color(0xFF0F5C58),
    accentSoft: const Color(0xFF0F5C58).withValues(alpha: 0.10),
    saffron: const Color(0xFFD9822B),
    saffronSoft: const Color(0xFFD9822B).withValues(alpha: 0.12),
    danger: const Color(0xFFDC2626),
    textPrimary: const Color(0xFF16181D),
    textSecondary: const Color(0xFF525866),
    textTertiary: const Color(0xFF7D8494),
    textMuted: const Color(0xFFA5ACB9),
    borderSubtle: const Color(0xFFE5E1D8),
    borderMedium: const Color(0xFFD2CCC0),
    brightness: Brightness.light,
  );

  // ──────────────────────────────────────────────────────────────────────────
  // TYPOGRAPHY HELPERS
  // ──────────────────────────────────────────────────────────────────────────

  TextStyle displayStyle({
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.15,
    double letterSpacing = -0.3,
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
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w700,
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
    double letterSpacing = 0.6,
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
