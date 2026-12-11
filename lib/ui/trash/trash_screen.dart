import 'package:flutter/material.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/haptic_service.dart';
import '../theme/void_design.dart';
import '../theme/void_theme.dart';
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
      title: 'Delete Forever?',
      message: 'This item will be permanently removed and cannot be recovered.',
      confirmText: 'Delete',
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
      title: 'Delete ${_selectedIds.length} Forever?',
      message: 'Selected items will be permanently removed.',
      confirmText: 'Delete All',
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
      title: 'Empty Trash?',
      message: 'Permanently delete all ${_items.length} items in Trash?',
      confirmText: 'Empty Trash',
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
      appBar: AppBar(
        backgroundColor: theme.bgPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isSelectionMode ? '${_selectedIds.length} selected' : 'Trash Bin',
          style: theme.headingStyle(fontSize: 18),
        ),
        actions: [
          if (_isSelectionMode) ...[
            TextButton(
              onPressed: () => setState(() => _selectedIds.clear()),
              child: Text('Cancel', style: theme.bodyStyle(color: theme.textSecondary)),
            ),
            IconButton(
              icon: Icon(Icons.delete_forever_rounded, color: theme.danger),
              onPressed: _deleteSelected,
            ),
          ] else if (_items.isNotEmpty)
            TextButton(
              onPressed: _emptyTrash,
              child: Text(
                'Empty',
                style: theme.bodyStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: theme.danger,
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 44,
                        color: theme.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Trash is empty',
                        style: theme.headingStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Deleted items appear here before permanent removal.',
                        style: theme.bodyStyle(fontSize: 13.5),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final selected = _selectedIds.contains(item.id);
                    final color = VoidDesign.getTypeColor(
                      item.type,
                      brightness: theme.brightness,
                    );

                    return GestureDetector(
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
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: selected
                              ? theme.danger.withValues(alpha: 0.08)
                              : theme.bgCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected ? theme.danger : theme.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                VoidDesign.getTypeIcon(item.type),
                                size: 18,
                                color: color,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title.isNotEmpty
                                        ? item.title
                                        : item.content,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.headingStyle(fontSize: 14.5),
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
                              IconButton(
                                tooltip: 'Restore',
                                icon: Icon(
                                  Icons.restore_rounded,
                                  color: theme.accent,
                                  size: 20,
                                ),
                                onPressed: () => _restore(item),
                              ),
                              IconButton(
                                tooltip: 'Delete forever',
                                icon: Icon(
                                  Icons.delete_forever_outlined,
                                  color: theme.danger,
                                  size: 20,
                                ),
                                onPressed: () => _deleteForever(item),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
