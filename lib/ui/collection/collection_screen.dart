import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/void_item.dart';
import '../capture/capture_sheet.dart';
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../stream/stream_screen.dart';
import '../theme/vs_theme.dart';
import '../utils/type_helpers.dart';
import '../vault_model.dart';

void openCollection(BuildContext context, {Kind? kind, String? shelf}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => CollectionScreen(kind: kind, shelf: shelf)));
}

/// Everything of one kind, or on one shelf. Shelves can be renamed or dissolved.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, this.kind, this.shelf}) : assert(kind != null || shelf != null);
  final Kind? kind;
  final String? shelf;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late String? _shelf = widget.shelf;

  Future<void> _rename(VaultModel vault) async {
    final to = await pickShelf(context, title: 'Rename “$_shelf”', exclude: [_shelf!]);
    if (to == null || to == _shelf) return;
    await vault.renameShelf(_shelf!, to);
    if (!mounted) return;
    setState(() => _shelf = to);
    toast(context, 'Renamed to $to');
  }

  Future<void> _dissolve(VaultModel vault, int n) async {
    final ok = await confirmVs(context,
        title: 'Dissolve “$_shelf”?',
        message: 'The shelf goes away. The $n ${n == 1 ? 'item on it stays' : 'items on it stay'} in your vault.',
        confirm: 'Dissolve shelf',
        destructive: true);
    if (!ok) return;
    await vault.dissolveShelf(_shelf!);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, 'Shelf dissolved');
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    final List<VoidItem> items = _shelf != null ? vault.onShelf(_shelf!) : vault.ofKind(widget.kind!);
    final title = _shelf ?? widget.kind!.plural;
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: vs.ground,
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, top + 6, 8, 0),
            child: Row(children: [
              VsIconButton(icon: Icons.arrow_back_rounded, label: 'Back', onPressed: () => Navigator.maybePop(context)),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (widget.kind != null) ...[KindGlyph(widget.kind!, size: 36), const SizedBox(width: 14)],
                if (_shelf != null) ...[
                  Icon(Icons.bookmarks_outlined, color: vs.signal, size: 28),
                  const SizedBox(width: 12),
                ],
                Expanded(child: Semantics(header: true, child: Text(title, style: VsType.title(vs.ink)))),
              ]),
              const SizedBox(height: 8),
              Text(
                _shelf != null
                    ? '${items.length} ${items.length == 1 ? 'thing' : 'things'} on this shelf'
                    : '${items.length} ${items.length == 1 ? widget.kind!.label.toLowerCase() : widget.kind!.plural.toLowerCase()} in your vault',
                style: VsType.body(vs.slate),
              ),
              if (_shelf != null) ...[
                const SizedBox(height: 14),
                Row(children: [
                  VsButton(label: 'Rename', icon: Icons.edit_outlined, tone: VsButtonTone.tonal, onPressed: () => _rename(vault)),
                  const SizedBox(width: 8),
                  VsButton(label: 'Dissolve', tone: VsButtonTone.plain, onPressed: () => _dissolve(vault, items.length)),
                ]),
              ],
            ]),
          ),
        ),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: EmptyNote(
              title: 'None yet',
              message: widget.kind == Kind.image
                  ? 'Drop a photo from the Drop bar on Stream, or share one to VoidSpace.'
                  : widget.kind == Kind.file
                      ? 'Drop a PDF or any file from the Drop bar on Stream, or share one to VoidSpace.'
                      : 'Things you drop show up here.',
            ),
          ),
        SliverList.builder(
          itemCount: items.length,
          itemBuilder: (c, i) => ItemRow(
            key: ValueKey(items[i].id),
            item: items[i],
            trailingNote: formatCompactDate(items[i].createdAt),
            onTap: () => openItem(context, items[i]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ]),
    );
  }
}
