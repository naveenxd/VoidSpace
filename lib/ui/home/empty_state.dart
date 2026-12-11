import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';
import '../widgets/tactile_pressable.dart';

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
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.accent,
              ),
            ),
            const SizedBox(height: 20),
            NothingDotMatrixText(
              'MIND EMPTY',
              dotSize: 2.8,
              dotSpacing: 1.0,
              charSpacing: 4.5,
              color: theme.textPrimary,
            ),
            const SizedBox(height: 10),
            Text(
              'Save links, notes, images, or PDFs. Everything stays private and searchable on your device.',
              textAlign: TextAlign.center,
              style: theme.bodyStyle(
                fontSize: 13.5,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            const NothingDotDivider(),
            const SizedBox(height: 24),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _QuickPill(
                  icon: Icons.notes_rounded,
                  label: 'NOTE',
                  theme: theme,
                  onTap: onAddNote,
                ),
                _QuickPill(
                  icon: Icons.north_east_rounded,
                  label: 'LINK',
                  theme: theme,
                  onTap: onAddLink,
                ),
                _QuickPill(
                  icon: Icons.attach_file_rounded,
                  label: 'FILE',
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
  final VoidTheme theme;
  final VoidCallback onTap;

  const _QuickPill({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TactilePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: theme.bgCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: theme.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: theme.textPrimary),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.monoStyle(
                fontSize: 11,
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
