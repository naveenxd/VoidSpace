import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';
import '../widgets/tactile_pressable.dart';

/// Empty state per nothing-design-skill Section 15 (96px+ breathing room, 1 sentence, no illustrations).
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
        padding: const EdgeInsets.fromLTRB(28, 96, 28, 120),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NothingDotMatrixText(
              'MIND EMPTY',
              dotSize: 3.0,
              dotSpacing: 1.0,
              charSpacing: 4.5,
              color: theme.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'Save links, notes, images, or files locally.',
              textAlign: TextAlign.center,
              style: theme.bodyStyle(
                fontSize: 14,
                color: theme.textMuted,
              ),
            ),
            const SizedBox(height: 32),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _QuickPill(label: '+ NOTE', theme: theme, onTap: onAddNote),
                _QuickPill(label: '+ LINK', theme: theme, onTap: onAddLink),
                _QuickPill(label: '+ FILE', theme: theme, onTap: onAddMedia),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final String label;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _QuickPill({
    required this.label,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TactilePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: theme.borderMedium),
        ),
        child: Text(
          label,
          style: theme.monoStyle(
            fontSize: 11,
            color: theme.textSecondary,
          ),
        ),
      ),
    );
  }
}
