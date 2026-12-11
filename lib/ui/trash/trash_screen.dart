import 'package:flutter/material.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/haptic_service.dart';
import '../theme/void_design.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';
import '../widgets/tactile_pressable.dart';
import '../widgets/void_dialog.dart';
import '../widgets/void_snackbar.dart';

/// Trash Bin following nothing-design-skill Section 4 (1px divider rows + destructive outline pill).
class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  List<VoidItem> _items = [];
  bool _loading = true;
  final Set<String> _selectedIds = {};

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadTrash();
  }

  Future<void> _loadTrash() async {
    final items = await VoidStore.getTrash();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
      _selectedIds.clear();
    });
  }

  Future<void> _restore(VoidItem item) async {
    HapticService.light();
    await VoidStore.restore(item.id);
    await _loadTrash();
    if (mounted) {
      VoidSnackBar.show(context, message: 'Restored to vault');
    }
  }

  Future<void> _deleteForever(VoidItem item) async {
    final confirm = await VoidDialog.show(
      context: context,
      title: 'DELETE FOREVER?',
      message: 'This item will be permanently removed and cannot be recovered.',
      confirmText: 'DELETE',
    );
    if (confirm == true) {
      await VoidStore.permanentlyDelete(item.id);
      HapticService.medium();
      await _loadTrash();
    }
  }

  Future<void> _deleteSelected() async {
    final confirm = await VoidDialog.show(
      context: context,
      title: 'DELETE ${_selectedIds.length} FOREVER?',
      message: 'Selected items will be permanently removed.',
      confirmText: 'DELETE ALL',
    );
    if (confirm == true) {
      await VoidStore.permanentlyDeleteMany(_selectedIds);
      HapticService.medium();
      await _loadTrash();
    }
  }

  Future<void> _emptyTrash() async {
    if (_items.isEmpty) return;
    final confirm = await VoidDialog.show(
      context: context,
      title: 'EMPTY TRASH?',
      message: 'Permanently delete all ${_items.length} items in Trash?',
      confirmText: 'EMPTY',
    );
    if (confirm == true) {
      await VoidStore.permanentlyDeleteMany(_items.map((e) => e.id).toSet());
      HapticService.heavy();
      await _loadTrash();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  NothingCircleButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  NothingDotMatrixText(
                    _isSelectionMode
                        ? '${_selectedIds.length} SELECTED'
                        : 'TRASH',
                    dotSize: 2.2,
                    dotSpacing: 0.8,
                    charSpacing: 3.5,
                    color: theme.textPrimary,
                  ),
                  const Spacer(),
                  if (_isSelectionMode) ...[
                    TextButton(
                      onPressed: () => setState(() => _selectedIds.clear()),
                      child: Text(
                        'CANCEL',
                        style: theme.monoStyle(
                          fontSize: 10.5,
                          color: theme.textTertiary,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _deleteSelected,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: theme.accent),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        'DELETE',
                        style: theme.monoStyle(
                          fontSize: 10.5,
                          color: theme.accent,
                        ),
                      ),
                    ),
                  ] else if (_items.isNotEmpty)
                    OutlinedButton(
                      onPressed: _emptyTrash,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: theme.accent),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        'EMPTY',
                        style: theme.monoStyle(
                          fontSize: 10.5,
                          color: theme.accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(
                      child: Text(
                        '[LOADING...]',
                        style: theme.monoStyle(
                          fontSize: 12,
                          color: theme.textTertiary,
                        ),
                      ),
                    )
                  : _items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NothingDotMatrixText(
                                'EMPTY',
                                dotSize: 2.8,
                                dotSpacing: 1.0,
                                charSpacing: 4.5,
                                color: theme.textTertiary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Deleted items appear here before removal.',
                                style: theme.bodyStyle(
                                  fontSize: 13.5,
                                  color: theme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: theme.borderSubtle,
                          ),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            final selected = _selectedIds.contains(item.id);

                            return TactilePressable(
                              onLongPress: () => setState(() {
                                if (selected) {
                                  _selectedIds.remove(item.id);
                                } else {
                                  _selectedIds.add(item.id);
                                }
                              }),
                              onTap: _isSelectionMode
                                  ? () => setState(() {
                                        if (selected) {
                                          _selectedIds.remove(item.id);
                                        } else {
                                          _selectedIds.add(item.id);
                                        }
                                      })
                                  : null,
                              child: Container(
                                color: selected
                                    ? theme.bgSurface
                                    : Colors.transparent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title.isNotEmpty
                                                ? item.title
                                                : item.content,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.headingStyle(
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            VoidDesign.getTypeLabel(item.type),
                                            style: theme.monoStyle(
                                              fontSize: 10,
                                              color: theme.textTertiary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!_isSelectionMode) ...[
                                      GestureDetector(
                                        onTap: () => _restore(item),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          child: Text(
                                            'RESTORE',
                                            style: theme.monoStyle(
                                              fontSize: 10.5,
                                              color: theme.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => _deleteForever(item),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                          child: Text(
                                            'DELETE',
                                            style: theme.monoStyle(
                                              fontSize: 10.5,
                                              color: theme.accent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
