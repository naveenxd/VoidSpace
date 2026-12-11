import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import 'nothing_widgets.dart';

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
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, anim1, anim2) => const SizedBox(),
      transitionBuilder: (context, anim1, anim2, child) {
        final theme = VoidTheme.of(context);
        final tone = isDestructive ? theme.accent : theme.textPrimary;
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          child: FadeTransition(
            opacity: anim1,
            child: AlertDialog(
              backgroundColor: theme.bgCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: theme.borderMedium, width: 1.2),
              ),
              contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.borderMedium),
                    ),
                    child: Icon(icon, color: tone, size: 22),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.monoStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.bodyStyle(
                      fontSize: 13.5,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const NothingDotDivider(),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: theme.borderMedium),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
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
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tone,
                            foregroundColor: isDestructive
                                ? Colors.white
                                : theme.bgPrimary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            confirmText,
                            style: theme.monoStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDestructive
                                  ? Colors.white
                                  : theme.bgPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
