// lib/ui/detail/components/detail_actions.dart
// Action buttons like Open File

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/ui/utils/type_helpers.dart';

class DetailActions {
  static Widget buildOpenFileButton(VoidItem item, VoidCallback onTap) {
    String label;
    switch (item.type) {
      case 'image':
        label = 'View image';
        break;
      case 'pdf':
        label = 'Open pdf';
        break;
      case 'document':
        label = 'Open document';
        break;
      case 'video':
        label = 'Play video';
        break;
      default:
        label = 'Open file';
    }

    final typeColor = getColorForType(item.type);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              typeColor.withValues(alpha: 0.15),
              typeColor.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: typeColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(getIconForType(item.type), color: typeColor, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: GoogleFonts.ibmPlexSans(
                color: typeColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
