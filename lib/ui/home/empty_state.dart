import 'package:flutter/material.dart';
import '../theme/void_theme.dart';

class EmptyState extends StatelessWidget {
  final VoidCallback onAddNote;
  final VoidCallback onAddLink;
  final VoidCallback onAddMedia;

  const EmptyState({
    super.key,
    required this.onAddNote,
    required this.onAddLink,
    required this.onAddMedia,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 32, 28, 120),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: theme.accentSoft,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: theme.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Icon(
                Icons.auto_awesome_mosaic_outlined,
                size: 32,
                color: theme.accent,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Your vault is quiet.',
              textAlign: TextAlign.center,
              style: theme.displayStyle(fontSize: 28),
            ),
            const SizedBox(height: 10),
            Text(
              'Save a link, jot down a thought, or import a file. VoidSpace indexes everything locally so you can find it by meaning.',
              textAlign: TextAlign.center,
              style: theme.bodyStyle(
                fontSize: 14,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _QuickPill(
                  icon: Icons.edit_note_rounded,
                  label: 'Write a Note',
                  color: theme.saffron,
                  theme: theme,
                  onTap: onAddNote,
                ),
                _QuickPill(
                  icon: Icons.link_rounded,
                  label: 'Save a Link',
                  color: theme.accent,
                  theme: theme,
                  onTap: onAddLink,
                ),
                _QuickPill(
                  icon: Icons.attach_file_rounded,
                  label: 'Import File',
                  color: theme.textPrimary,
                  theme: theme,
                  onTap: onAddMedia,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _QuickPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: theme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.bodyStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: theme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
