import 'package:flutter/material.dart';
import '../theme/void_theme.dart';

/// Modal dialog per nothing-design-skill components.md Section 14.
class VoidDialog {
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmText,
    IconData icon = Icons.delete_sweep_rounded,
    bool isDestructive = true,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.8),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, anim1, anim2) => const SizedBox(),
      transitionBuilder: (context, anim1, anim2, child) {
        final theme = VoidTheme.of(context);
        return FadeTransition(
          opacity: anim1,
          child: AlertDialog(
            backgroundColor: theme.bgCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.borderMedium),
            ),
            contentPadding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.monoStyle(
                          fontSize: 12,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context, false),
                      child: Text(
                        '[ X ]',
                        style: theme.monoStyle(
                          fontSize: 11,
                          color: theme.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  message,
                  style: theme.bodyStyle(
                    fontSize: 14,
                    color: theme.textTertiary,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: theme.borderMedium),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          'CANCEL',
                          style: theme.monoStyle(
                            fontSize: 11,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: isDestructive
                          ? OutlinedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: theme.accent),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                confirmText,
                                style: theme.monoStyle(
                                  fontSize: 11,
                                  color: theme.accent,
                                ),
                              ),
                            )
                          : ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.textPrimary,
                                foregroundColor: theme.bgPrimary,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                confirmText,
                                style: theme.monoStyle(
                                  fontSize: 11,
                                  color: theme.bgPrimary,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
