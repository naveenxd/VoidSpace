import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/haptic_service.dart';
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
    final t = await VoidStore.getTrash();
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
    if (mounted) toast(context, 'Restored to Stream');
  }

  Future<void> _delete(VoidItem i) async {
    final ok = await confirmVs(context,
        title: 'Delete for good?', message: '“${i.title}” and its file are removed from this phone.', confirm: 'Delete', destructive: true);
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
    final ok = await confirmVs(context,
        title: 'Empty the Trash?', message: '$n ${n == 1 ? 'item is' : 'items are'} removed from this phone for good.', confirm: 'Empty Trash', destructive: true);
    if (!ok) return;
    await VoidStore.permanentlyDeleteMany(_items.map((e) => e.id).toSet());
    await _changed();
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: vs.ground,
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, top + 6, 8, 0),
            child: Row(children: [VsIconButton(icon: Icons.arrow_back_rounded, label: 'Back', onPressed: () => Navigator.maybePop(context))]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text('Trash', style: VsType.title(vs.ink))),
              const SizedBox(height: 8),
              Text(
                _items.isEmpty ? 'Nothing here.' : 'Items stay here until you restore them or empty the Trash.',
                style: VsType.body(vs.slate),
              ),
              if (_items.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(children: [
                  VsButton(label: 'Restore all', icon: Icons.restore_rounded, tone: VsButtonTone.tonal, onPressed: _restoreAll),
                  const SizedBox(width: 8),
                  VsButton(label: 'Empty Trash', tone: VsButtonTone.danger, onPressed: _empty),
                ]),
              ],
              const SizedBox(height: 12),
            ]),
          ),
        ),
        if (!_loading && _items.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyNote(title: 'The Trash is empty', message: 'Things you move to Trash wait here, so a slip of the thumb is never final.'),
          ),
        SliverList.separated(
          itemCount: _items.length,
          separatorBuilder: (_, _) => Divider(height: 1, indent: 76, color: vs.rule),
          itemBuilder: (c, n) {
            final i = _items[n];
            final kind = Kind.of(i);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
              child: Row(children: [
                Opacity(opacity: 0.7, child: KindGlyph(kind, size: 36)),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.itemTitle(vs.slate)),
                    const SizedBox(height: 3),
                    Text('${kind.label}, dropped ${agoPhrase(i.createdAt)}', style: VsType.meta(vs.slate)),
                  ]),
                ),
                VsIconButton(icon: Icons.restore_rounded, label: 'Restore', color: vs.signal, onPressed: () => _restore(i)),
                VsIconButton(icon: Icons.delete_forever_outlined, label: 'Delete for good', color: vs.slate, onPressed: () => _delete(i)),
              ]),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ]),
    );
  }
}
