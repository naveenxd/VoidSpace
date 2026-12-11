import 'package:flutter/material.dart';
import '../../theme/void_theme.dart';
import '../../widgets/tactile_pressable.dart';

/// MyMind-style bottom search capsule + Nothing Red (#D71921) capture button.
class NothingCommandBar extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback onCaptureTap;
  final VoidCallback onClearSearch;
  final bool isSemanticReady;

  const NothingCommandBar({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.onCaptureTap,
    required this.onClearSearch,
    required this.isSemanticReady,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 14 + bottomInset),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: theme.bgElevated,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: searchFocusNode.hasFocus
                        ? theme.textPrimary
                        : theme.borderMedium,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSemanticReady
                            ? theme.accent
                            : theme.textTertiary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        focusNode: searchFocusNode,
                        style: theme.bodyStyle(
                          fontSize: 14.5,
                          color: theme.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search your mind...',
                          hintStyle: theme.bodyStyle(
                            fontSize: 14,
                            color: theme.textTertiary,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (searchController.text.isNotEmpty)
                      IconButton(
                        onPressed: onClearSearch,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: theme.textSecondary,
                        ),
                      )
                    else
                      const SizedBox(width: 12),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            TactilePressable(
              onTap: onCaptureTap,
              pressedScale: 0.92,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.accent,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 26,
                ),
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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: theme.bgElevated,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: theme.borderMedium),
          ),
          child: Row(
            children: [
              Text(
                '$count SELECTED',
                style: theme.monoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  'CANCEL',
                  style: theme.monoStyle(
                    fontSize: 11,
                    color: theme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: onDelete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  'TRASH',
                  style: theme.monoStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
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
