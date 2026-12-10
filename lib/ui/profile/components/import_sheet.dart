import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../data/models/void_item.dart';
import '../../../data/stores/void_store.dart';
import '../../../services/haptic_service.dart';
import '../../widgets/void_snackbar.dart';

/// Merge-or-replace chooser shown after picking a backup file.
class ImportSheet {
  ImportSheet._();

  static void show(BuildContext context, List<VoidItem> importedItems, {required VoidCallback onChanged}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1C), // Deep premium greyish background
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 40,
                spreadRadius: 10,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag indicator pill
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Header
              Text(
                'Import Vault',
                textAlign: TextAlign.center,
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Found ${importedItems.length} items in the backup file.',
                textAlign: TextAlign.center,
                style: GoogleFonts.ibmPlexSans(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),
              
              // MERGE OPTION
              GestureDetector(
                onTap: () async {
                  HapticService.selection();
                  Navigator.pop(ctx);
                  int added = 0;
                  int skipped = 0;
                  final existingIds = await VoidStore.existingIds();
                  final fresh = importedItems.where((i) => !existingIds.contains(i.id)).toList();
                  await VoidStore.addRaw(fresh);
                  added = fresh.length;
                  skipped = importedItems.length - fresh.length;
                  if (!context.mounted) return;
                  VoidSnackBar.show(
                    context,
                    message: 'Merged. $added added, $skipped skipped.',
                    icon: Icons.merge_type,
                  );
                  onChanged();
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.call_merge_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Merge Keep Existing',
                              style: GoogleFonts.ibmPlexSans(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Safely add new items without overwriting current data.',
                              style: GoogleFonts.ibmPlexSans(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // REPLACE OPTION
              GestureDetector(
                onTap: () async {
                  HapticService.heavy();
                  Navigator.pop(ctx);
                  await VoidStore.clear();
                  await VoidStore.addRaw(importedItems);
                  if (!context.mounted) return;
                  VoidSnackBar.show(
                    context,
                    message: 'Data replaced. ${importedItems.length} loaded.',
                    icon: Icons.warning_amber_rounded,
                  );
                  onChanged();
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Erase & Replace All',
                              style: GoogleFonts.ibmPlexSans(
                                color: Colors.redAccent,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Permanently destroy current vault and load backup.',
                              style: GoogleFonts.ibmPlexSans(
                                color: Colors.redAccent.withValues(alpha: 0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              // Cancel Button
              TextButton(
                onPressed: () {
                  HapticService.light();
                  Navigator.pop(ctx);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  backgroundColor: Colors.white.withValues(alpha: 0.05),
                ),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.ibmPlexSans(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    );
  }
}
