import 'dart:ui';
import 'package:flutter/material.dart';
import '../../theme/void_theme.dart';
import '../../widgets/tactile_pressable.dart';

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

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: theme.bgPrimary.withValues(alpha: 0.86),
            border: Border(
              top: BorderSide(color: theme.borderSubtle, width: 1),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 60,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _TabButton(
                      icon: Icons.layers_outlined,
                      activeIcon: Icons.layers_rounded,
                      label: 'Vault',
                      active: currentIndex == 0,
                      theme: theme,
                      onTap: () => onTabSelected(0),
                    ),
                    _TabButton(
                      icon: Icons.search_rounded,
                      activeIcon: Icons.search_rounded,
                      label: 'Search',
                      active: currentIndex == 1,
                      theme: theme,
                      onTap: () => onTabSelected(1),
                    ),
                    _TabButton(
                      icon: Icons.tune_rounded,
                      activeIcon: Icons.tune_rounded,
                      label: 'Studio',
                      active: currentIndex == 2,
                      theme: theme,
                      onTap: () => onTabSelected(2),
                    ),
                    const Spacer(),
                    TactilePressable(
                      onTap: onCaptureTap,
                      pressedScale: 0.96,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: theme.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 18,
                              color: theme.isDark ? Colors.black : Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Save',
                              style: theme.headingStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: theme.isDark ? Colors.black : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _TabButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? theme.textPrimary : theme.textTertiary;
    return TactilePressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active ? activeIcon : icon,
              color: active ? theme.accent : color,
              size: 21,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.bodyStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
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

    return Container(
      decoration: BoxDecoration(
        color: theme.bgElevated,
        border: Border(top: BorderSide(color: theme.borderMedium)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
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
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Move to Trash'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
