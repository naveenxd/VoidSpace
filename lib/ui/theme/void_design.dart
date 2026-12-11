import 'package:flutter/material.dart';

/// 8-point grid spacing, radii, and type metadata helpers.
class VoidDesign {
  VoidDesign._();

  // Spacing
  static const double spaceXS = 4.0;
  static const double spaceSM = 8.0;
  static const double spaceMD = 12.0;
  static const double spaceLG = 16.0;
  static const double spaceXL = 24.0;
  static const double space2XL = 32.0;
  static const double space3XL = 48.0;

  // Page & card padding
  static const double pageHorizontal = 20.0;
  static const double cardPadding = 16.0;
  static const double sectionPadding = 16.0;

  // Border radii
  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusCard = 20.0;
  static const double radiusPill = 32.0;

  // Animation durations
  static const Duration animFast = Duration(milliseconds: 150);
  static const Duration animNormal = Duration(milliseconds: 250);
  static const Duration animSlow = Duration(milliseconds: 400);
  static const Duration animPage = Duration(milliseconds: 500);

  static List<BoxShadow> softShadow(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
    }
    return [
      BoxShadow(
        color: const Color(0xFF16181D).withValues(alpha: 0.05),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ];
  }

  static Color getTypeColor(String type, {Brightness brightness = Brightness.dark}) {
    final isDark = brightness == Brightness.dark;
    switch (type.toLowerCase()) {
      case 'link':
        return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      case 'note':
        return isDark ? const Color(0xFFF59E0B) : const Color(0xFFD9822B);
      case 'image':
        return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F5C58);
      case 'pdf':
        return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      case 'document':
      case 'file':
        return isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
      case 'video':
        return isDark ? const Color(0xFFF472B6) : const Color(0xFFDB2777);
      default:
        return isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    }
  }

  static IconData getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'link':
        return Icons.link_rounded;
      case 'note':
        return Icons.edit_note_rounded;
      case 'image':
        return Icons.image_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'document':
      case 'file':
        return Icons.description_outlined;
      case 'video':
        return Icons.play_circle_outline_rounded;
      default:
        return Icons.inventory_2_outlined;
    }
  }

  static String getTypeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'link':
        return 'LINK';
      case 'note':
        return 'NOTE';
      case 'image':
        return 'IMAGE';
      case 'pdf':
        return 'PDF';
      case 'document':
      case 'file':
        return 'FILE';
      case 'video':
        return 'VIDEO';
      default:
        return type.toUpperCase();
    }
  }
}
