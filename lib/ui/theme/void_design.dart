import 'package:flutter/material.dart';

/// 8-point grid spacing, radii, and Nothing OS monochrome type helpers.
class VoidDesign {
  VoidDesign._();

  static const double spaceXS = 4.0;
  static const double spaceSM = 8.0;
  static const double spaceMD = 12.0;
  static const double spaceLG = 16.0;
  static const double spaceXL = 24.0;
  static const double space2XL = 32.0;
  static const double space3XL = 48.0;

  static const double pageHorizontal = 16.0;
  static const double cardPadding = 14.0;
  static const double sectionPadding = 16.0;

  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusCard = 18.0;
  static const double radiusPill = 32.0;

  static const Duration animFast = Duration(milliseconds: 140);
  static const Duration animNormal = Duration(milliseconds: 220);
  static const Duration animSlow = Duration(milliseconds: 360);
  static const Duration animPage = Duration(milliseconds: 440);

  /// Monochrome-first type accents (Nothing Red reserved for PDFs/alerts).
  static Color getTypeColor(String type, {Brightness brightness = Brightness.dark}) {
    final isDark = brightness == Brightness.dark;
    switch (type.toLowerCase()) {
      case 'pdf':
        return const Color(0xFFD71921);
      case 'link':
      case 'note':
      case 'image':
      case 'document':
      case 'file':
      case 'video':
      default:
        return isDark ? const Color(0xFFA0A0A0) : const Color(0xFF555555);
    }
  }

  static IconData getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'link':
        return Icons.north_east_rounded;
      case 'note':
        return Icons.notes_rounded;
      case 'image':
        return Icons.image_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'document':
      case 'file':
        return Icons.insert_drive_file_outlined;
      case 'video':
        return Icons.play_arrow_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  static String getTypeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'link':
        return 'LINK';
      case 'note':
        return 'NOTE';
      case 'image':
        return 'IMG';
      case 'pdf':
        return 'PDF';
      case 'document':
      case 'file':
        return 'FILE';
      case 'video':
        return 'VID';
      default:
        return type.toUpperCase();
    }
  }
}
