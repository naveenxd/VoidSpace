import 'package:flutter/material.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';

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
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: theme.bgElevated,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: theme.borderMedium, width: 1),
            boxShadow: VoidDesign.softShadow(theme.brightness),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _DockItem(
                icon: Icons.inventory_2_outlined,
                activeIcon: Icons.inventory_2_rounded,
                label: 'Vault',
                active: currentIndex == 0,
                theme: theme,
                onTap: () => onTabSelected(0),
              ),
              _DockItem(
                icon: Icons.search_rounded,
                activeIcon: Icons.manage_search_rounded,
                label: 'Search',
                active: currentIndex == 1,
                theme: theme,
                onTap: () => onTabSelected(1),
              ),
              // Center Capture Trigger
              GestureDetector(
                onTap: onCaptureTap,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.accent,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: theme.accent.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: theme.isDark ? Colors.black : Colors.white,
                    size: 26,
                  ),
                ),
              ),
              _DockItem(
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
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _DockItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? theme.accent : theme.textTertiary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(active ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: theme.bodyStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: theme.bgElevated,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.accent.withValues(alpha: 0.45)),
            boxShadow: VoidDesign.softShadow(theme.brightness),
          ),
          child: Row(
            children: [
              Text(
                '$count selected',
                style: theme.headingStyle(fontSize: 15),
              ),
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
              ElevatedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Trash'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.danger,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
