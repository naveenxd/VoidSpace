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
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                    NothingCircleButton(
                      icon: Icons.delete_forever_rounded,
                      tooltip: 'Delete selected',
                      onTap: _deleteSelected,
                    ),
                  ] else if (_items.isNotEmpty)
                    TactilePressable(
                      onTap: _emptyTrash,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: theme.accentSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.accent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'EMPTY',
                          style: theme.monoStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: theme.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NothingDotMatrixText(
                                'EMPTY',
                                dotSize: 2.6,
                                dotSpacing: 0.9,
                                charSpacing: 4.0,
                                color: theme.textTertiary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Deleted items appear here before removal.',
                                style: theme.bodyStyle(fontSize: 13.5),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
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
                              child: NothingCard(
                                selected: selected,
                                padding: const EdgeInsets.all(14),
                                borderRadius: 18,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: theme.bgSurface,
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: theme.borderSubtle,
                                        ),
                                      ),
                                      child: Icon(
                                        VoidDesign.getTypeIcon(item.type),
                                        size: 17,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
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
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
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
                                      NothingCircleButton(
                                        icon: Icons.restore_rounded,
                                        tooltip: 'Restore',
                                        size: 36,
                                        onTap: () => _restore(item),
                                      ),
                                      const SizedBox(width: 8),
                                      NothingCircleButton(
                                        icon: Icons.delete_forever_outlined,
                                        tooltip: 'Delete forever',
                                        size: 36,
                                        onTap: () => _deleteForever(item),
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
