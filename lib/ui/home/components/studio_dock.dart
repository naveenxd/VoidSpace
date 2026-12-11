import 'dart:ui';
import 'package:flutter/material.dart';
import '../../theme/void_theme.dart';
import '../../widgets/tactile_pressable.dart';

/// Floating frosted pill dock + glowing Quick-Capture Orb.
class StudioDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCaptureTap;

  const StudioDock({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onCaptureTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Row(
          children: [
            // Floating Glass Pill
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: theme.bgElevated.withValues(
                        alpha: theme.isDark ? 0.82 : 0.90,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: theme.borderMedium),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _DockTab(
                          key: const Key('dock_tab_0'),
                          icon: Icons.grid_view_outlined,
                          activeIcon: Icons.grid_view_rounded,
                          label: 'Vault',
                          active: currentIndex == 0,
                          theme: theme,
                          onTap: () => onTabSelected(0),
                        ),
                        _DockTab(
                          key: const Key('dock_tab_1'),
                          icon: Icons.search_rounded,
                          activeIcon: Icons.search_rounded,
                          label: 'Search',
                          active: currentIndex == 1,
                          theme: theme,
                          onTap: () => onTabSelected(1),
                        ),
                        _DockTab(
                          key: const Key('dock_tab_2'),
                          icon: Icons.tune_rounded,
                          activeIcon: Icons.tune_rounded,
                          label: 'Studio',
                          active: currentIndex == 2,
                          theme: theme,
                          onTap: () => onTabSelected(2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Glowing Quick-Capture Orb
            TactilePressable(
              onTap: onCaptureTap,
              pressedScale: 0.92,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [theme.accent, theme.accentSecondary],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.accent.withValues(alpha: 0.38),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockTab extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _DockTab({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TactilePressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? theme.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active ? activeIcon : icon,
              size: 20,
              color: active ? theme.accent : theme.textTertiary,
            ),
            if (active) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.headingStyle(
                  fontSize: 13,
                  color: theme.accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SelectionActionBar extends StatelessWidget {
  final int count;
  final VoidCallback onDelete;
  final VoidCallback onCancel;

  const SelectionActionBar({
    super.key,
    required this.count,
    required this.onDelete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: theme.bgElevated,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: theme.accent.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Text('$count selected', style: theme.headingStyle(fontSize: 15)),
              const Spacer(),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  'Cancel',
                  style: theme.bodyStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: onDelete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.danger,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Trash'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
