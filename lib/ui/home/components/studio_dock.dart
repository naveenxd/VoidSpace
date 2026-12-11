import 'package:flutter/material.dart';
import '../../theme/void_theme.dart';
import '../../widgets/tactile_pressable.dart';

/// MyMind-style bottom search capsule + single Nothing Red (#D71921) capture button.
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
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: theme.bgCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: searchFocusNode.hasFocus
                        ? theme.textPrimary
                        : theme.borderMedium,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: theme.textTertiary,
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
                          hintText: isSemanticReady
                              ? 'Search your mind...'
                              : 'Search vault...',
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
                      const SizedBox(width: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Single Nothing Red interrupt element on Home
            TactilePressable(
              onTap: onCaptureTap,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.accent,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 24,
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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: theme.bgCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: theme.borderMedium),
          ),
          child: Row(
            children: [
              Text(
                '$count SELECTED',
                style: theme.monoStyle(
                  fontSize: 11.5,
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
                    color: theme.textTertiary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Destructive pill: transparent + 1px solid #D71921 per components.md
              OutlinedButton(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.accent,
                  side: BorderSide(color: theme.accent),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'TRASH',
                  style: theme.monoStyle(
                    fontSize: 11,
                    color: theme.accent,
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
