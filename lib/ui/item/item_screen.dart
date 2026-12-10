import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/ai_service.dart';
import '../../services/haptic_service.dart';
import '../../services/link_metadata_service.dart';
import '../capture/capture_sheet.dart';
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';
import '../utils/safe_url.dart';
import '../vault_model.dart';
import 'share_options.dart';

/// One saved thing: what it is, its gist, its shelves, what it relates to.
class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.item, this.loadRelated = true});
  final VoidItem item;
  final bool loadRelated;

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  late VoidItem _item = widget.item;
  bool _editing = false;
  bool _rereading = false;
  late final _title = TextEditingController(text: _item.title);
  late final _body = TextEditingController(text: _item.content);
  List<VoidItem> _related = const [];

  @override
  void initState() {
    super.initState();
    if (widget.loadRelated) _loadRelated();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _loadRelated() async {
    try {
      final r = await VoidStore.findSimilar(_item, limit: 4);
      if (mounted) setState(() => _related = r.where((i) => i.id != _item.id).toList());
    } catch (_) {}
  }

  Future<void> _save(VoidItem next) async {
    await VoidStore.update(next);
    if (!mounted) return;
    setState(() => _item = next);
    context.read<VaultModel>().refresh();
  }

  Future<void> _toggleEdit() async {
    if (!_editing) {
      setState(() => _editing = true);
      return;
    }
    final t = _title.text.trim();
    if (t.isEmpty) {
      toast(context, 'A title is needed.', error: true);
      return;
    }
    final isNote = Kind.of(_item) == Kind.note;
    await _save(_item.copyWith(title: t, content: isNote ? _body.text.trim() : _item.content));
    HapticService.success();
    if (mounted) setState(() => _editing = false);
  }

  Future<void> _open() async {
    final kind = Kind.of(_item);
    if (kind == Kind.link) {
      final uri = safeWebUri(_item.content);
      if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (mounted) toast(context, 'This link cannot be opened.', error: true);
      }
      return;
    }
    final path = (_item.imageUrl ?? '').replaceFirst('file://', '');
    if (path.isEmpty || !File(path).existsSync()) {
      if (mounted) toast(context, 'The file is no longer on this device.', error: true);
      return;
    }
    final r = await OpenFilex.open(path);
    if (r.type != ResultType.done && mounted) toast(context, 'No app here can open this file.', error: true);
  }

  Future<void> _reread() async {
    setState(() => _rereading = true);
    HapticService.medium();
    try {
      var image = _item.imageUrl;
      if (Kind.of(_item) == Kind.link) {
        try {
          image = (await LinkMetadataService.fetch(_item.content)).imageUrl ?? image;
        } catch (_) {}
      }
      final local = hasLocalFile(_item) && Kind.of(_item) == Kind.image;
      final ai = await AIService.analyze(_item.title, _item.content,
          imagePath: local ? _item.imageUrl : null, url: Kind.of(_item) == Kind.link ? _item.content : null);
      final keepsContent = Kind.of(_item) == Kind.link || Kind.of(_item) == Kind.note || Kind.of(_item) == Kind.file;
      final next = _item.copyWith(
        title: ai.title.isNotEmpty ? ai.title : _item.title,
        summary: ai.summary,
        tldr: ai.tldr,
        imageUrl: image,
        content: keepsContent || ai.summary.isEmpty ? _item.content : ai.summary,
        tags: ai.tags.isNotEmpty ? ai.tags : _item.tags,
      );
      await _save(next);
      _title.text = next.title;
      HapticService.success();
      if (mounted) toast(context, 'Gist and shelves refreshed');
    } catch (_) {
      if (mounted) toast(context, 'Could not reach the summary service. Check your connection, or turn Cloud summaries on in Vault.', error: true);
    } finally {
      if (mounted) setState(() => _rereading = false);
    }
  }

  Future<void> _trash() async {
    final ok = await confirmVs(context,
        title: 'Move to Trash?', message: 'You can restore it from Vault, Trash until you empty it.', confirm: 'Move to Trash', destructive: true);
    if (!ok) return;
    await VoidStore.delete(_item.id);
    HapticService.heavy();
    if (!mounted) return;
    context.read<VaultModel>().refresh();
    Navigator.pop(context);
    toast(context, 'Moved to Trash');
  }

  Future<void> _addShelf() async {
    final s = await pickShelf(context, exclude: _item.tags, title: 'Add to a shelf');
    if (s == null || _item.tags.contains(s)) return;
    await _save(_item.copyWith(tags: [..._item.tags, s]));
  }

  Future<void> _removeShelf(String s) => _save(_item.copyWith(tags: _item.tags.where((t) => t != s).toList()));

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final kind = Kind.of(_item);
    final host = hostOf(_item);
    final top = MediaQuery.of(context).padding.top;
    final hasPicture = (_item.imageUrl ?? '').isNotEmpty && (kind == Kind.image || (kind == Kind.link && _item.imageUrl!.startsWith('http')));
    final tldr = _clean(_item.tldr);
    final summary = _clean(_item.summary);
    final gist = tldr ?? (summary != null && !RegExp(r'^[A-Z]+ • ').hasMatch(summary) ? summary : null);
    final more = summary != null && summary != gist && !RegExp(r'^[A-Z]+ • ').hasMatch(summary) ? summary : null;

    return Scaffold(
      backgroundColor: vs.ground,
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, top + 6, 8, 0),
            child: Row(children: [
              VsIconButton(icon: Icons.arrow_back_rounded, label: 'Back', onPressed: () => Navigator.maybePop(context)),
              const Spacer(),
              if (_editing)
                VsButton(label: 'Done', tone: VsButtonTone.plain, icon: Icons.check_rounded, onPressed: _toggleEdit)
              else
                VsIconButton(icon: Icons.edit_outlined, label: 'Edit', onPressed: _toggleEdit),
            ]),
          ),
        ),
        if (hasPicture)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: GestureDetector(
                onTap: kind == Kind.image ? _open : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: AspectRatio(aspectRatio: kind == Kind.image ? 4 / 3.4 : 16 / 9, child: ItemPicture(_item)),
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          sliver: SliverList.list(children: [
            Row(children: [
              KindGlyph(kind, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(host ?? typeLabel(_item.type), maxLines: 1, overflow: TextOverflow.ellipsis, style: VsType.label(kind.color(vs))),
              ),
            ]),
            const SizedBox(height: 14),
            if (_editing)
              TextField(
                controller: _title,
                autofocus: true,
                maxLines: null,
                style: VsType.title(vs.ink),
                decoration: _fieldDecoration(vs, 'Title'),
              )
            else
              Semantics(header: true, child: Text(_item.title.isEmpty ? 'Untitled' : _item.title, style: VsType.title(vs.ink))),
            const SizedBox(height: 10),
            Text('Dropped ${stamp(_item.createdAt)}', style: VsType.small(vs.slate)),
            if (kind != Kind.note) ...[
              const SizedBox(height: 20),
              _OpenBlock(item: _item, onOpen: _open),
            ],
            if (gist != null) ...[
              const SizedBox(height: 28),
              _Gist(text: gist, color: kind.color(vs)),
            ],
            if (more != null && kind != Kind.note) ...[
              const SizedBox(height: 16),
              Text(more, style: VsType.reading(vs.ink)),
            ],
            if (kind == Kind.note) ...[
              const SizedBox(height: 28),
              if (_editing)
                TextField(controller: _body, maxLines: null, minLines: 6, style: VsType.reading(vs.ink), decoration: _fieldDecoration(vs, 'Text'))
              else
                SelectableText(_item.content, style: VsType.reading(vs.ink)),
            ],
            const SizedBox(height: 32),
            Text('Shelves', style: VsType.label(vs.slate)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in _item.tags) ShelfTag(t, onRemove: () => _removeShelf(t)),
              _AddShelf(onTap: _addShelf),
            ]),
          ]),
        ),
        if (_related.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 4),
              child: Text('Related in your vault', style: VsType.label(vs.slate)),
            ),
          ),
          SliverList.builder(
            itemCount: _related.length,
            itemBuilder: (c, i) => ItemRow(
              item: _related[i],
              onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ItemScreen(item: _related[i]))),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: vs.sheet, border: Border(top: BorderSide(color: vs.rule))),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: SizedBox(
          height: 66,
          child: Row(children: [
            _Tool(icon: Icons.ios_share_rounded, label: 'Share', onTap: () => showShareOptions(context, _item)),
            _Tool(
              icon: Icons.copy_rounded,
              label: 'Copy',
              onTap: () {
                Clipboard.setData(ClipboardData(text: _item.content));
                toast(context, kind == Kind.link ? 'Link copied' : 'Copied');
              },
            ),
            _Tool(icon: Icons.auto_awesome_outlined, label: _rereading ? 'Reading' : 'Re-read', busy: _rereading, onTap: _rereading ? null : _reread),
            _Tool(icon: Icons.delete_outline_rounded, label: 'Trash', onTap: _trash, danger: true),
          ]),
        ),
      ),
    );
  }

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  InputDecoration _fieldDecoration(Vs vs, String label) => InputDecoration(
        labelText: label,
        labelStyle: VsType.label(vs.slate),
        filled: true,
        fillColor: vs.sheet,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.rule)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.rule)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.signal, width: 2)),
      );
}

class _Gist extends StatelessWidget {
  const _Gist({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      padding: const EdgeInsets.only(left: 18),
      decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Gist', style: VsType.label(vs.slate)),
        const SizedBox(height: 8),
        Text(text, style: VsType.day(vs.ink).copyWith(fontSize: 20, height: 1.35, fontWeight: FontWeight.w500, letterSpacing: -0.2)),
      ]),
    );
  }
}

class _OpenBlock extends StatelessWidget {
  const _OpenBlock({required this.item, required this.onOpen});
  final VoidItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final kind = Kind.of(item);
    final (title, detail, icon) = switch (kind) {
      Kind.link => ('Open page', item.content, Icons.north_east_rounded),
      Kind.image => ('Open full image', item.title, Icons.open_in_full_rounded),
      _ => ('Open ${typeLabel(item.type)}', item.title, Icons.north_east_rounded),
    };
    return Material(
      color: vs.sheet,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: vs.rule)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: VsType.label(vs.signal).copyWith(fontSize: 15.5)),
                const SizedBox(height: 3),
                Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: VsType.small(vs.slate)),
              ]),
            ),
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: vs.signal, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: vs.onSignal),
            ),
          ]),
        ),
      ),
    );
  }
}

class _AddShelf extends StatelessWidget {
  const _AddShelf({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: vs.signal.withValues(alpha: 0.5))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.add_rounded, size: 18, color: vs.signal),
            const SizedBox(width: 4),
            Text('Add', style: VsType.label(vs.signal)),
          ]),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, required this.onTap, this.danger = false, this.busy = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger, busy;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final c = danger ? vs.danger : vs.ink;
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticService.light();
                  onTap!();
                },
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            busy
                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: vs.signal))
                : Icon(icon, size: 22, color: c),
            const SizedBox(height: 4),
            Text(label, style: VsType.meta(danger ? vs.danger : vs.slate)),
          ]),
        ),
      ),
    );
  }
}
