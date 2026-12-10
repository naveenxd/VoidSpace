import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/models/void_item.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/capture_service.dart';
import '../../services/haptic_service.dart';
import '../item/item_screen.dart';
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/shelf_picker.dart';
import '../kit/widgets.dart';
import '../recall/recall_engine.dart';
import '../theme/vs_theme.dart';
import '../vault/vault_screen.dart';
import '../vault_model.dart';

void openItem(BuildContext context, VoidItem item) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ItemScreen(item: item)));
}

/// The whole app in one screen. One field at the top: typing finds, Keep
/// saves what you typed. Below it, everything you kept, newest first.
class IndexScreen extends StatefulWidget {
  const IndexScreen({super.key, this.initialQuery, this.initialKind, this.initialShelf, this.focusField = false});

  /// Screenshot and deep-link entry points.
  final String? initialQuery;
  final Kind? initialKind;
  final String? initialShelf;
  final bool focusField;

  @override
  State<IndexScreen> createState() => _IndexScreenState();
}

class _IndexScreenState extends State<IndexScreen> with WidgetsBindingObserver {
  static const _launch = MethodChannel('in.devh.voidx/launch');

  late final _ctrl = TextEditingController(text: widget.initialQuery ?? '');
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late Kind? _kind = widget.initialKind;
  late String? _shelf = widget.initialShelf;
  List<RecallHit> _hits = const [];
  bool _keeping = false;
  String? _fresh;
  Timer? _debounce;
  int _searchRun = 0;
  List<VoidItem>? _searchedOver;

  String get _query => _ctrl.text.trim();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ctrl.addListener(_changed);
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_query.isNotEmpty) _search();
      if (widget.focusField) _focus.requestFocus();
      _checkLaunchAction();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<VaultModel>().refresh();
      _checkLaunchAction();
    }
  }

  /// Android "New note" shortcut puts the cursor in the field.
  Future<void> _checkLaunchAction() async {
    try {
      final action = await _launch.invokeMethod<String>('takeAction');
      if (action == 'quick_note' && mounted) _focus.requestFocus();
    } on MissingPluginException {
      // Not Android.
    } catch (_) {}
  }

  String _lastText = '';
  void _changed() {
    if (_ctrl.text == _lastText) return;
    _lastText = _ctrl.text;
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), _search);
  }

  Future<void> _search() async {
    final run = ++_searchRun;
    final q = _query;
    if (q.isEmpty) {
      if (mounted) setState(() => _hits = const []);
      return;
    }
    final items = context.read<VaultModel>().items;
    _searchedOver = items;
    final hits = await RecallEngine.run(items, q);
    if (mounted && run == _searchRun) setState(() => _hits = hits);
  }

  // Keeping ------------------------------------------------------------------

  Future<void> _keep() async {
    final text = _query;
    if (text.isEmpty || _keeping) return;
    setState(() => _keeping = true);
    try {
      final r = await CaptureService.captureText(text);
      if (!mounted) return;
      await _landed(r);
      if (!r.duplicate) _ctrl.clear();
    } catch (_) {
      if (mounted) toast(context, 'Not kept. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _keeping = false);
    }
  }

  Future<void> _landed(CaptureResult r) async {
    final vault = context.read<VaultModel>();
    if (r.duplicate) {
      HapticService.light();
      toast(context, 'Already kept${r.item != null ? ': ${r.item!.title}' : ''}');
      return;
    }
    HapticService.success();
    await vault.refresh();
    if (!mounted) return;
    _focus.unfocus();
    setState(() {
      _kind = null;
      _shelf = null;
      _fresh = r.item?.id;
    });
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
  }

  Future<void> _add() async {
    final choice = await showVsSheet<String>(
      context,
      title: 'Add',
      builder: (ctx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetChoice(title: 'Photo', note: 'From the gallery', onTap: () => Navigator.pop(ctx, 'photo')),
            SheetChoice(title: 'File', note: 'PDF, document, anything else', onTap: () => Navigator.pop(ctx, 'file')),
            SheetChoice(title: 'Paste', note: 'Clipboard text into the field', onTap: () => Navigator.pop(ctx, 'paste')),
          ],
        );
      },
    );
    if (!mounted || choice == null) return;
    if (choice == 'paste') {
      final t = (await Clipboard.getData('text/plain'))?.text ?? '';
      if (t.isEmpty) {
        if (mounted) toast(context, 'Clipboard is empty.');
        return;
      }
      _ctrl.text = t;
      _ctrl.selection = TextSelection.collapsed(offset: t.length);
      _focus.requestFocus();
      return;
    }
    await _pickAndKeep(photo: choice == 'photo');
  }

  Future<void> _pickAndKeep({required bool photo}) async {
    try {
      String? path;
      String? mime;
      String? name;
      if (photo) {
        final x = await ImagePicker().pickImage(source: ImageSource.gallery);
        path = x?.path;
        mime = x?.mimeType ?? 'image/jpeg';
        name = x?.name;
      } else {
        final x = await openFile();
        path = x?.path;
        mime = x?.mimeType;
        name = x?.name;
      }
      if (path == null || !mounted) return;
      setState(() => _keeping = true);
      final r = await CaptureService.captureFile(path, mimeType: mime, displayName: name);
      if (mounted) await _landed(r);
    } catch (_) {
      if (mounted) toast(context, 'Not kept. The file may have moved.', error: true);
    } finally {
      if (mounted) setState(() => _keeping = false);
    }
  }

  // Filters ------------------------------------------------------------------

  Future<void> _chooseShelf() async {
    final vault = context.read<VaultModel>();
    final shelves = vault.shelves;
    final s = await showVsSheet<String>(
      context,
      title: 'Shelves',
      builder: (ctx) {
        final vs = Vs.of(ctx);
        if (shelves.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
            child: Text('No shelves yet. Open something you kept and shelve it.', style: VsType.body(vs.grey)),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in shelves)
              InkWell(
                onTap: () => Navigator.pop(ctx, e.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin, vertical: 11),
                  child: Row(
                    children: [
                      Expanded(child: Text(e.key, style: VsType.title(vs.ink))),
                      Text('${e.value}', style: VsType.small(vs.grey)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
    if (s != null && mounted) {
      setState(() {
        _shelf = s;
        _kind = null;
      });
    }
  }

  Future<void> _renameShelf() async {
    final from = _shelf;
    if (from == null) return;
    final to = await pickShelf(context, title: 'Rename shelf', exclude: [from], initial: from);
    if (to == null || !mounted) return;
    await context.read<VaultModel>().renameShelf(from, to);
    if (mounted) setState(() => _shelf = to.trim());
  }

  Future<void> _removeShelf() async {
    final s = _shelf;
    if (s == null) return;
    final n = context.read<VaultModel>().onShelf(s).length;
    final ok = await confirmVs(
      context,
      title: 'Remove shelf “$s”?',
      message: 'The $n ${n == 1 ? 'thing' : 'things'} on it stay kept. Only the shelf goes.',
      confirm: 'Remove shelf',
    );
    if (!ok || !mounted) return;
    await context.read<VaultModel>().dissolveShelf(s);
    if (mounted) setState(() => _shelf = null);
  }

  // Selection ----------------------------------------------------------------

  Future<void> _shelveSelected() async {
    final vault = context.read<VaultModel>();
    final s = await pickShelf(context, title: 'Shelve ${vault.selected.length}');
    if (s == null || !mounted) return;
    final n = await vault.shelveSelected(s);
    if (mounted) toast(context, '$n on $s');
  }

  Future<void> _trashSelected() async {
    final vault = context.read<VaultModel>();
    final n = vault.selected.length;
    final ok = await confirmVs(
      context,
      title: 'Trash $n?',
      message: 'They wait in Trash, in Vault, until you empty it.',
      confirm: 'Trash $n',
      destructive: true,
    );
    if (!ok) return;
    await vault.trashSelected();
    HapticService.heavy();
    if (mounted) toast(context, '$n in Trash');
  }

  // Build --------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    final selecting = vault.selecting;
    // The vault changed under an open search: search again.
    if (_query.isNotEmpty && !identical(_searchedOver, vault.items)) {
      _searchedOver = vault.items;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
    final canPop = !selecting && _query.isEmpty && _kind == null && _shelf == null;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (selecting) {
          vault.clearSelection();
        } else if (_query.isNotEmpty) {
          _ctrl.clear();
          _focus.unfocus();
        } else {
          setState(() {
            _kind = null;
            _shelf = null;
          });
        }
      },
      child: Scaffold(
        backgroundColor: vs.paper,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top),
            _topLine(vs, vault),
            _field(vs, selecting),
            AnimatedSwitcher(duration: const Duration(milliseconds: 160), child: _query.isNotEmpty ? _hint(vs) : _filters(vs, vault)),
            Expanded(child: _list(vs, vault)),
          ],
        ),
      ),
    );
  }

  Widget _topLine(Vs vs, VaultModel vault) {
    final selecting = vault.selecting;
    final total = vault.items.length;
    final String left;
    if (selecting) {
      left = '${vault.selected.length} selected';
    } else if (_query.isNotEmpty) {
      left = '${_hits.length} of $total${RecallEngine.meaningAvailable ? '' : ', by words'}';
    } else {
      left = total == 0 ? 'VoidSpace' : '$total kept';
    }
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
        child: Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                layoutBuilder: (c, prev) => Stack(alignment: Alignment.centerLeft, children: [...prev, ?c]),
                child: Text(left, key: ValueKey(left), style: VsType.smallStrong(selecting ? vs.ink : vs.grey)),
              ),
            ),
            if (selecting) ...[
              Word('Shelve', onTap: _shelveSelected),
              const SizedBox(width: 18),
              Word('Trash', tone: WordTone.danger, onTap: _trashSelected),
              const SizedBox(width: 18),
              Word('Done', tone: WordTone.grey, onTap: vault.clearSelection),
            ] else
              Word(
                'Vault',
                tone: WordTone.grey,
                onTap: () {
                  _focus.unfocus();
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VaultScreen()));
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _field(Vs vs, bool selecting) {
    final has = _query.isNotEmpty;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: selecting ? 0.3 : 1,
      child: IgnorePointer(
        ignoring: selecting,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
          child: Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: vs.ink, width: 2)),
            ),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('field'),
                    controller: _ctrl,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 5,
                    enabled: !_keeping,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    cursorWidth: 2,
                    cursorHeight: 26,
                    style: VsType.field(vs.ink),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'Find or keep',
                      hintStyle: VsType.field(vs.grey),
                      contentPadding: const EdgeInsets.only(top: 6, bottom: 6),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 140),
                  child: has || _keeping
                      ? SizedBox(
                          key: const ValueKey('keep'),
                          height: 40,
                          child: Block('Keep', busy: _keeping, onTap: _keep),
                        )
                      : SizedBox(
                          key: const ValueKey('add'),
                          height: 40,
                          child: Word('Add', onTap: _add),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// While typing: what Keep would make of the text.
  Widget _hint(Vs vs) {
    final host = CaptureService.hostOf(_query);
    final words = _query.split(RegExp(r'\s+')).length;
    final text = host != null ? 'Keep saves a link to $host' : 'Keep saves a note of $words ${words == 1 ? 'word' : 'words'}';
    return Padding(
      key: const ValueKey('hint'),
      padding: const EdgeInsets.fromLTRB(VsGrid.margin, 10, VsGrid.margin, 10),
      child: SizedBox(
        height: 24,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text, style: VsType.small(vs.grey)),
        ),
      ),
    );
  }

  Widget _filters(Vs vs, VaultModel vault) {
    if (vault.isEmpty) return const SizedBox(key: ValueKey('nofilters'), height: 8);
    final counts = vault.kindCounts;
    Widget tab(String label, int? count, bool on, VoidCallback onTap) => Semantics(
      button: true,
      selected: on,
      label: count == null ? label : '$label, $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          HapticService.selection();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 18, 10),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: label, style: VsType.word(on ? vs.ink : vs.grey).copyWith(fontSize: 14)),
                if (count != null) TextSpan(text: ' $count', style: VsType.small(on ? vs.ink : vs.faint)),
              ],
            ),
          ),
        ),
      ),
    );

    return Column(
      key: const ValueKey('filters'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
          child: Row(
            children: [
              tab(
                'All',
                vault.items.length,
                _kind == null && _shelf == null,
                () => setState(() {
                  _kind = null;
                  _shelf = null;
                }),
              ),
              for (final k in Kind.values)
                if ((counts[k] ?? 0) > 0)
                  tab(
                    k.plural,
                    counts[k],
                    _kind == k,
                    () => setState(() {
                      _kind = _kind == k ? null : k;
                      _shelf = null;
                    }),
                  ),
              tab(_shelf ?? 'Shelves', _shelf == null ? null : vault.onShelf(_shelf!).length, _shelf != null, _chooseShelf),
            ],
          ),
        ),
        if (_shelf != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
            child: Row(
              children: [
                Word('Rename', tone: WordTone.grey, onTap: _renameShelf),
                const SizedBox(width: 18),
                Word('Remove shelf', tone: WordTone.grey, onTap: _removeShelf),
                const Spacer(),
                Word('Clear', tone: WordTone.grey, onTap: () => setState(() => _shelf = null)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _list(Vs vs, VaultModel vault) {
    final bottom = MediaQuery.of(context).padding.bottom + 32;
    if (vault.loading) return const SizedBox.shrink();

    if (vault.isEmpty) {
      return ListView(
        padding: EdgeInsets.only(top: 28, bottom: bottom),
        children: const [EmptyNote(title: 'Nothing kept yet.', message: 'Paste a link or write a line above, then Keep. Add brings in photos and files.')],
      );
    }

    void tap(VoidItem i) => vault.selecting ? vault.toggle(i.id) : openItem(context, i);
    void hold(VoidItem i) {
      HapticService.medium();
      _focus.unfocus();
      vault.toggle(i.id);
    }

    if (_query.isNotEmpty) {
      if (_hits.isEmpty) {
        return ListView(
          padding: EdgeInsets.only(top: 18, bottom: bottom),
          children: [
            EmptyNote(
              title: 'Nothing has “$_query”.',
              message: RecallEngine.meaningAvailable
                  ? 'Try fewer or other words. Keep saves it as new.'
                  : 'Searching words only. Smart search in Vault also matches by meaning.',
            ),
          ],
        );
      }
      return ListView.builder(
        controller: _scroll,
        padding: EdgeInsets.only(top: 8, bottom: bottom),
        itemCount: _hits.length,
        itemBuilder: (c, n) {
          final h = _hits[n];
          return ItemRow(
            item: h.item,
            label: _reasonWord(h),
            labelColor: h.byMeaning ? vs.ink : vs.grey,
            sub: dayLabel(h.item.createdAt),
            meta: h.reason.startsWith('on shelf') ? 'On ${h.item.tags.join(', ')}' : null,
            query: _query,
            selected: vault.selected.contains(h.item.id),
            onTap: () {
              PreferencesStore.addRecentQuery(_query);
              tap(h.item);
            },
            onLongPress: () => hold(h.item),
          );
        },
      );
    }

    final items = _shelf != null
        ? vault.onShelf(_shelf!)
        : _kind != null
        ? vault.ofKind(_kind!)
        : vault.items;
    final again = (_kind == null && _shelf == null && !vault.selecting) ? vault.resurfaced() : null;
    final recent = _focus.hasFocus ? PreferencesStore.recentQueries : const <String>[];

    final children = <Widget>[];
    if (recent.isNotEmpty) {
      children.add(
        Hang(
          label: 'Recent',
          labelColor: vs.grey,
          top: 8,
          bottom: 8,
          child: Transform.translate(
            offset: const Offset(0, -11),
            child: Wrap(
              spacing: 18,
              children: [
                for (final q in recent.take(5))
                  Word(
                    q,
                    onTap: () {
                      _ctrl.text = q;
                      _ctrl.selection = TextSelection.collapsed(offset: q.length);
                    },
                  ),
              ],
            ),
          ),
        ),
      );
    }
    if (again != null) {
      children
        ..add(
          ItemRow(
            item: again,
            label: 'Revisit',
            sub: dayLabel(again.createdAt),
            onTap: () => openItem(context, again),
            trailing: Word('Hide', tone: WordTone.grey, semantics: 'Hide for today', onTap: vault.hideResurfacedToday),
          ),
        )
        ..add(const SizedBox(height: 18));
    }
    DateTime? day;
    for (final i in items) {
      final d = dayOf(i.createdAt);
      final first = d != day;
      if (first && day != null) children.add(const SizedBox(height: 18));
      day = d;
      children.add(
        ItemRow(
          key: ValueKey(i.id),
          item: i,
          label: first ? dayLabel(i.createdAt) : null,
          sub: clock(i.createdAt),
          selected: vault.selected.contains(i.id),
          fresh: i.id == _fresh,
          onTap: () => tap(i),
          onLongPress: () => hold(i),
        ),
      );
    }
    if (items.isEmpty) {
      children.add(EmptyNote(title: _shelf != null ? 'Nothing on $_shelf.' : 'No ${_kind?.plural.toLowerCase() ?? 'items'} yet.'));
    }
    return ListView(
      controller: _scroll,
      padding: EdgeInsets.only(top: 8, bottom: bottom),
      children: children,
    );
  }

  static String _reasonWord(RecallHit h) {
    if (h.byMeaning) return 'Meaning';
    final r = h.reason;
    if (r.startsWith('on shelf')) return 'Shelf';
    return switch (r) {
      'in the title' => 'Title',
      'in the gist' => 'Gist',
      _ => 'Text',
    };
  }
}
