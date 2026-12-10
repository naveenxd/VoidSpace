import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/stores/preferences_store.dart';
import '../../services/model_manager.dart';
import '../collection/collection_screen.dart';
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../stream/stream_screen.dart';
import '../theme/vs_theme.dart';
import '../vault_model.dart';
import 'recall_engine.dart';

/// Ask the vault. Empty: ways in (kinds, shelves, recent). Typing: answers.
class RecallScreen extends StatefulWidget {
  const RecallScreen({super.key, this.initialQuery});
  final String? initialQuery;

  @override
  State<RecallScreen> createState() => _RecallScreenState();
}

class _RecallScreenState extends State<RecallScreen> {
  late final _ctrl = TextEditingController(text: widget.initialQuery ?? '');
  final _focus = FocusNode();
  Timer? _debounce;
  List<RecallHit> _hits = const [];
  bool _searching = false;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onChanged);
    if (_ctrl.text.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), _search);
  }

  Future<void> _search() async {
    final q = _ctrl.text;
    final run = ++_run;
    if (q.trim().isEmpty) {
      setState(() => _hits = const []);
      return;
    }
    setState(() => _searching = true);
    final hits = await RecallEngine.run(context.read<VaultModel>().items, q);
    if (!mounted || run != _run) return;
    setState(() {
      _hits = hits;
      _searching = false;
    });
  }

  void _ask(String q) {
    _ctrl.text = q;
    _ctrl.selection = TextSelection.collapsed(offset: q.length);
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    final top = MediaQuery.of(context).padding.top;
    final hasQuery = _ctrl.text.trim().isNotEmpty;

    return GestureDetector(
      onTap: () => _focus.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, top + 18, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: Text('Recall', style: VsType.hero(vs.ink))),
                const SizedBox(height: 18),
                _QueryField(controller: _ctrl, focus: _focus, onSubmit: (q) => PreferencesStore.addRecentQuery(q)),
                const SizedBox(height: 12),
                const _HowItSearches(),
              ]),
            ),
          ),
          if (!hasQuery) ...[
            _section(vs, 'Kinds'),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.75,
                children: [
                  for (final k in Kind.values) _KindTile(kind: k, count: vault.kindCounts[k] ?? 0),
                ],
              ),
            ),
            if (vault.shelves.isNotEmpty) ...[
              _section(vs, 'Shelves'),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in vault.shelves.take(24))
                      ShelfTag(s.key, count: s.value, onTap: () => openCollection(context, shelf: s.key)),
                  ]),
                ),
              ),
            ],
            if (PreferencesStore.recentQueries.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 30, 8, 4),
                  child: Row(children: [
                    Expanded(child: Text('Recent questions', style: VsType.label(vs.slate))),
                    VsButton(
                      label: 'Clear',
                      tone: VsButtonTone.plain,
                      onPressed: () async {
                        await PreferencesStore.clearRecentQueries();
                        setState(() {});
                      },
                    ),
                  ]),
                ),
              ),
              SliverList.list(children: [
                for (final q in PreferencesStore.recentQueries)
                  InkWell(
                    onTap: () => _ask(q),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 13, 20, 13),
                      child: Row(children: [
                        Icon(Icons.history_rounded, size: 20, color: vs.slate),
                        const SizedBox(width: 16),
                        Expanded(child: Text(q, style: VsType.body(vs.ink))),
                        Icon(Icons.north_west_rounded, size: 18, color: vs.slate),
                      ]),
                    ),
                  ),
              ]),
            ],
          ] else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
                child: Text(
                  _searching && _hits.isEmpty
                      ? 'Looking…'
                      : _hits.isEmpty
                          ? ''
                          : _hits.length == 1
                              ? '1 thing came back'
                              : '${_hits.length} things came back',
                  style: VsType.label(vs.slate),
                ),
              ),
            ),
            if (_hits.isEmpty && !_searching)
              SliverToBoxAdapter(
                child: EmptyNote(
                  title: 'Nothing came back',
                  message: RecallEngine.meaningAvailable
                      ? 'Try fewer words, or describe what it was about.'
                      : 'Try fewer words, or a word from the title. With smart search on, you can also describe what it was about.',
                ),
              ),
            SliverList.builder(
              itemCount: _hits.length,
              itemBuilder: (c, i) => ItemRow(
                key: ValueKey(_hits[i].item.id),
                item: _hits[i].item,
                reason: _hits[i].reason,
                reasonIsMeaning: _hits[i].byMeaning,
                onTap: () {
                  PreferencesStore.addRecentQuery(_ctrl.text);
                  openItem(context, _hits[i].item);
                },
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _section(Vs vs, String t) => SliverToBoxAdapter(
        child: Padding(padding: const EdgeInsets.fromLTRB(20, 30, 20, 12), child: Text(t, style: VsType.label(vs.slate))),
      );
}

class _QueryField extends StatelessWidget {
  const _QueryField({required this.controller, required this.focus, required this.onSubmit});
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      decoration: BoxDecoration(color: vs.sheet, borderRadius: BorderRadius.circular(18), border: Border.all(color: vs.rule)),
      child: Row(children: [
        Padding(padding: const EdgeInsets.only(left: 16, right: 10), child: Icon(Icons.search_rounded, color: vs.signal, size: 24)),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            textInputAction: TextInputAction.search,
            onSubmitted: onSubmit,
            style: VsType.body(vs.ink).copyWith(fontSize: 17),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Ask your vault',
              hintStyle: VsType.body(vs.slate).copyWith(fontSize: 17),
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          VsIconButton(icon: Icons.close_rounded, label: 'Clear', color: vs.slate, onPressed: controller.clear)
        else
          const SizedBox(width: 8),
      ]),
    );
  }
}

/// Says honestly how search works right now, and offers the model if missing.
class _HowItSearches extends StatelessWidget {
  const _HowItSearches();

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final mm = ModelManager.instance;
    return ListenableBuilder(
      listenable: mm,
      builder: (context, _) {
        if (RecallEngine.meaningAvailable) {
          return _line(vs, Icons.blur_on_rounded, vs.signal, 'Finds things by meaning and by words, on this phone.');
        }
        if (mm.isDownloading) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _line(vs, Icons.downloading_rounded, vs.slate, 'Getting smart search, ${(mm.progress * 100).round()}%'),
            const SizedBox(height: 8),
            ClipRRect(borderRadius: BorderRadius.circular(2), child: LinearProgressIndicator(value: mm.progress > 0 ? mm.progress : null, minHeight: 3)),
          ]);
        }
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            mm.download();
            toast(context, 'Getting smart search (about 23 MB)');
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.text_fields_rounded, size: 18, color: vs.slate),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(TextSpan(style: VsType.small(vs.slate), children: [
                  const TextSpan(text: 'Finds things by their words. '),
                  TextSpan(text: 'Get smart search', style: VsType.small(vs.signal).copyWith(fontWeight: FontWeight.w600)),
                  const TextSpan(text: ' to also find them by meaning (23 MB, runs offline).'),
                ])),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _line(Vs vs, IconData icon, Color c, String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: VsType.small(vs.slate))),
        ]),
      );
}

class _KindTile extends StatelessWidget {
  const _KindTile({required this.kind, required this.count});
  final Kind kind;
  final int count;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Semantics(
      button: true,
      label: '${kind.plural}, $count',
      excludeSemantics: true,
      child: Material(
        color: vs.sheet,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: vs.rule)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openCollection(context, kind: kind),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                KindGlyph(kind, size: 30),
                const Spacer(),
                Text('$count', style: VsType.count(count == 0 ? vs.faint : vs.ink)),
              ]),
              const Spacer(),
              Text(kind.plural, style: VsType.label(vs.ink).copyWith(fontSize: 15.5)),
            ]),
          ),
        ),
      ),
    );
  }
}
