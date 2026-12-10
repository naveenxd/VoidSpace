import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/haptic_service.dart';
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';
import '../vault_model.dart';

/// Items moved out of the vault. Restore them, or delete them for good.
class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});
  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  List<VoidItem> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = [...await VoidStore.getTrash()];
    t.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (mounted) {
      setState(() {
        _items = t;
        _loading = false;
      });
    }
  }

  Future<void> _changed() async {
    await _load();
    if (mounted) context.read<VaultModel>().refresh();
  }

  Future<void> _restore(VoidItem i) async {
    HapticService.light();
    await VoidStore.restore(i.id);
    await _changed();
    if (mounted) toast(context, 'Restored');
  }

  Future<void> _delete(VoidItem i) async {
    final ok = await confirmVs(
      context,
      title: 'Delete for good?',
      message: '“${i.title}” and its file leave this phone. No undo.',
      confirm: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await VoidStore.permanentlyDelete(i.id);
    await _changed();
  }

  Future<void> _restoreAll() async {
    for (final i in _items) {
      await VoidStore.restore(i.id);
    }
    await _changed();
    if (mounted) toast(context, 'All restored');
  }

  Future<void> _empty() async {
    final n = _items.length;
    final ok = await confirmVs(
      context,
      title: 'Empty Trash?',
      message: '$n ${n == 1 ? 'item leaves' : 'items leave'} this phone for good. No undo.',
      confirm: 'Empty',
      destructive: true,
    );
    if (!ok) return;
    await VoidStore.permanentlyDeleteMany(_items.map((e) => e.id).toSet());
    await _changed();
  }

  Future<void> _choose(VoidItem i) async {
    final a = await showVsSheet<String>(
      context,
      title: i.title.isEmpty ? 'Untitled' : i.title,
      builder: (ctx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetChoice(title: 'Restore', note: 'Back where it was', onTap: () => Navigator.pop(ctx, 'restore')),
            SheetChoice(title: 'Delete for good', note: 'With its file. No undo.', danger: true, onTap: () => Navigator.pop(ctx, 'delete')),
          ],
        );
      },
    );
    if (a == 'restore') await _restore(i);
    if (a == 'delete') await _delete(i);
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Scaffold(
      backgroundColor: vs.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TopLine(
            title: 'Trash',
            actions: [
              if (_items.isNotEmpty) ...[
                Word('Restore all', onTap: _restoreAll),
                Word('Empty', tone: WordTone.danger, semantics: 'Empty Trash', onTap: _empty),
              ],
            ],
          ),
          Expanded(
            child: _loading
                ? const SizedBox.shrink()
                : ListView(
                    padding: EdgeInsets.fromLTRB(0, 12, 0, MediaQuery.of(context).padding.bottom + 32),
                    children: [
                      if (_items.isEmpty)
                        const EmptyNote(title: 'Trash is empty.', message: 'Things you trash wait here until you empty it.')
                      else ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(VsGrid.content, 0, VsGrid.margin, 8),
                          child: Text('${_items.length} waiting. Tap one to restore or delete it.', style: VsType.small(vs.grey)),
                        ),
                        for (final i in _items)
                          Opacity(
                            opacity: 0.62,
                            child: ItemRow(item: i, label: dayLabel(i.createdAt), labelColor: vs.grey, onTap: () => _choose(i)),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
