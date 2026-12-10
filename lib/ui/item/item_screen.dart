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
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/shelf_picker.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';
import '../utils/safe_url.dart';
import '../vault_model.dart';
import 'share_options.dart';

/// One kept thing, set as a record: picture, title, a few labelled facts,
/// then the text. Open is the one solid action; the rest are words.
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
      toast(context, 'Needs a title.', error: true);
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
        if (mounted) toast(context, 'This link won’t open.', error: true);
      }
      return;
    }
    final path = (_item.imageUrl ?? '').replaceFirst('file://', '');
    if (path.isEmpty || !File(path).existsSync()) {
      if (mounted) toast(context, 'The file is gone from this phone.', error: true);
      return;
    }
    final r = await OpenFilex.open(path);
    if (r.type != ResultType.done && mounted) toast(context, 'No app here opens this file.', error: true);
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
      final ai = await AIService.analyze(
        _item.title,
        _item.content,
        imagePath: local ? _item.imageUrl : null,
        url: Kind.of(_item) == Kind.link ? _item.content : null,
      );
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
      if (mounted) toast(context, 'Re-read');
    } catch (_) {
      if (mounted) toast(context, 'Summary service unreachable. Check the connection, or Cloud summaries in Vault.', error: true);
    } finally {
      if (mounted) setState(() => _rereading = false);
    }
  }

  Future<void> _trash() async {
    final ok = await confirmVs(context, title: 'Trash this?', message: 'It waits in Trash, in Vault, until you empty it.', confirm: 'Trash', destructive: true);
    if (!ok) return;
    await VoidStore.delete(_item.id);
    HapticService.heavy();
    if (!mounted) return;
    context.read<VaultModel>().refresh();
    Navigator.pop(context);
    toast(context, 'In Trash');
  }

  Future<void> _addShelf() async {
    final s = await pickShelf(context, exclude: _item.tags, title: 'Shelve');
    if (s == null || _item.tags.contains(s)) return;
    await _save(_item.copyWith(tags: [..._item.tags, s]));
  }

  Future<void> _removeShelf(String s) => _save(_item.copyWith(tags: _item.tags.where((t) => t != s).toList()));

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final kind = Kind.of(_item);
    final host = hostOf(_item);
    final hasPicture = (_item.imageUrl ?? '').isNotEmpty && (kind == Kind.image || (kind == Kind.link && _item.imageUrl!.startsWith('http')));
    final tldr = _clean(_item.tldr);
    final summary = _clean(_item.summary);
    bool generated(String? s) => s != null && RegExp(r'^[A-Z]+ • ').hasMatch(s);
    final gist = tldr ?? (generated(summary) ? null : summary);
    final more = summary != null && summary != gist && !generated(summary) ? summary : null;

    return Scaffold(
      backgroundColor: vs.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TopLine(
            actions: [
              if (!_editing)
                Word(_rereading ? 'Reading…' : 'Re-read', tone: WordTone.grey, semantics: 'Re-read with cloud summaries', onTap: _rereading ? null : _reread),
              if (_editing) Word('Done', onTap: _toggleEdit) else Word('Edit', tone: WordTone.grey, onTap: _toggleEdit),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 32),
              children: [
                if (hasPicture)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(VsGrid.margin, 4, VsGrid.margin, 20),
                    child: GestureDetector(
                      onTap: kind == Kind.image ? _open : null,
                      child: AspectRatio(aspectRatio: kind == Kind.image ? 4 / 3 : 1.91, child: ItemPicture(_item)),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                  child: _editing
                      ? UnderlineField(controller: _title, hint: 'Title', autofocus: true, style: VsType.display(vs.ink).copyWith(fontSize: 26))
                      : Semantics(header: true, child: SelectableText(_item.title.isEmpty ? 'Untitled' : _item.title, style: VsType.display(vs.ink))),
                ),
                const SizedBox(height: 18),
                _fact(vs, 'Kind', typeLabel(_item.type)),
                if (host != null) _fact(vs, 'From', host),
                if (kind != Kind.link && kind != Kind.note && (_item.imageUrl ?? '').isNotEmpty) _fact(vs, 'File', (_item.imageUrl ?? '').split('/').last),
                _fact(vs, 'Kept', stamp(_item.createdAt)),
                Hang(
                  label: 'Shelves',
                  labelColor: vs.grey,
                  top: 0,
                  bottom: 0,
                  child: Transform.translate(
                    offset: const Offset(0, -11),
                    child: Wrap(
                      spacing: 16,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final t in _item.tags) _ShelfWord(name: t, onRemove: () => _removeShelf(t)),
                        Word(_item.tags.isEmpty ? 'Shelve' : 'Add', tone: WordTone.grey, semantics: 'Add to a shelf', onTap: _addShelf),
                      ],
                    ),
                  ),
                ),
                if (gist != null) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                    child: Text(gist, style: VsType.reading(vs.ink).copyWith(fontSize: 19, height: 1.45, fontWeight: FontWeight.w500)),
                  ),
                ],
                if (more != null && kind != Kind.note) ...[
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                    child: SelectableText(more, style: VsType.reading(vs.ink)),
                  ),
                ],
                if (kind == Kind.note) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                    child: _editing
                        ? TextField(
                            controller: _body,
                            maxLines: null,
                            minLines: 6,
                            cursorWidth: 2,
                            style: VsType.reading(vs.ink),
                            decoration: InputDecoration(
                              hintText: 'Text',
                              hintStyle: VsType.reading(vs.grey),
                              contentPadding: const EdgeInsets.only(bottom: 10),
                              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: vs.ink)),
                              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: vs.ink, width: 2)),
                            ),
                          )
                        : SelectableText(_item.content, style: VsType.reading(vs.ink)),
                  ),
                ],
                if (kind == Kind.link) ...[
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                    child: Text(_item.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.small(vs.grey)),
                  ),
                ],
                if (_related.isNotEmpty) ...[
                  const SectionGap('Related'),
                  for (final r in _related)
                    ItemRow(
                      item: r,
                      sub: dayLabel(r.createdAt),
                      onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ItemScreen(item: r))),
                    ),
                ],
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: vs.paper,
              border: Border(top: BorderSide(color: vs.faint.withValues(alpha: 0.6))),
            ),
            padding: EdgeInsets.fromLTRB(VsGrid.margin, 10, VsGrid.margin, MediaQuery.of(context).padding.bottom + 10),
            child: Row(
              children: [
                if (kind != Kind.note) ...[
                  Block(switch (kind) {
                    Kind.link => 'Open page',
                    Kind.image => 'Full image',
                    _ => 'Open',
                  }, onTap: _open),
                  const SizedBox(width: 20),
                ],
                Word('Share', onTap: () => showShareOptions(context, _item)),
                const SizedBox(width: 18),
                Word(
                  'Copy',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _item.content));
                    toast(context, 'Copied');
                  },
                ),
                const Spacer(),
                Word('Trash', tone: WordTone.danger, onTap: _trash),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fact(Vs vs, String label, String value) => Hang(
    label: label,
    labelColor: vs.grey,
    top: 0,
    bottom: 8,
    child: Padding(
      padding: const EdgeInsets.only(top: 1),
      child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.body(vs.ink)),
    ),
  );

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}

/// A shelf name with a small remove target after it.
class _ShelfWord extends StatelessWidget {
  const _ShelfWord({required this.name, required this.onRemove});
  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: VsType.body(vs.ink)),
        Semantics(
          button: true,
          label: 'Take off $name',
          excludeSemantics: true,
          child: InkResponse(
            onTap: onRemove,
            radius: 18,
            child: SizedBox(width: 26, height: 44, child: Icon(Icons.close, size: 14, color: vs.grey)),
          ),
        ),
      ],
    );
  }
}
