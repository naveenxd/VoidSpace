import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/void_item.dart';
import '../../services/haptic_service.dart';
import '../capture/capture_sheet.dart';
import '../item/item_screen.dart';
import '../kit/item_row.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';
import '../vault_model.dart';

/// Home: everything dropped, newest first, on a time spine grouped by day.
class StreamScreen extends StatelessWidget {
  const StreamScreen({super.key, this.onAsk, this.now});
  final VoidCallback? onAsk;

  /// Fixed clock for screenshots and tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    final now = this.now ?? DateTime.now();
    final top = MediaQuery.of(context).padding.top;

    final groups = <DateTime, List<VoidItem>>{};
    for (final i in vault.items) {
      groups.putIfAbsent(dayOf(i.createdAt), () => []).add(i);
    }
    final resurfaced = vault.resurfaced(now);

    return Stack(children: [
      RefreshIndicator(
        color: vs.signal,
        backgroundColor: vs.sheet,
        edgeOffset: top,
        onRefresh: () async {
          HapticService.light();
          await vault.refresh();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, top + 18, 8, 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Semantics(header: true, child: Text('Stream', style: VsType.hero(vs.ink))),
                      const SizedBox(height: 6),
                      Text(longDate(now), style: VsType.body(vs.slate)),
                    ]),
                  ),
                  if (onAsk != null) VsIconButton(icon: Icons.search_rounded, label: 'Recall', onPressed: onAsk, filled: true),
                ]),
              ),
            ),
            if (resurfaced != null && !vault.selecting)
              SliverToBoxAdapter(child: _Resurfaced(item: resurfaced, now: now)),
            if (vault.isEmpty && !vault.loading)
              const SliverToBoxAdapter(
                child: EmptyNote(
                  title: 'Nothing dropped yet',
                  message: 'Share a link or photo to VoidSpace from any app, or write something in the Drop bar below. It all lands here, newest first.',
                ),
              ),
            for (final entry in groups.entries) ...[
              SliverToBoxAdapter(child: _DayHeader(day: entry.key, count: entry.value.length, now: now)),
              SliverList.builder(
                itemCount: entry.value.length,
                itemBuilder: (context, n) {
                  final item = entry.value[n];
                  final len = entry.value.length;
                  final pos = len == 1
                      ? SpinePos.only
                      : n == 0
                          ? SpinePos.first
                          : n == len - 1
                              ? SpinePos.last
                              : SpinePos.middle;
                  return ItemRow(
                    key: ValueKey(item.id),
                    item: item,
                    spine: pos,
                    selecting: vault.selecting,
                    selected: vault.selected.contains(item.id),
                    onTap: () => vault.selecting ? vault.toggle(item.id) : openItem(context, item),
                    onLongPress: () {
                      HapticService.medium();
                      vault.toggle(item.id);
                    },
                  );
                },
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 110,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [vs.ground.withValues(alpha: 0), vs.ground.withValues(alpha: 0.92), vs.ground],
                stops: const [0, 0.55, 1],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 12,
        right: 12,
        bottom: 12,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.2), end: Offset.zero).animate(a), child: c)),
          child: vault.selecting ? const _SelectionBar(key: ValueKey('sel')) : const DropBar(key: ValueKey('drop')),
        ),
      ),
    ]);
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.count, required this.now});
  final DateTime day;
  final int count;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Expanded(child: Semantics(header: true, child: Text(dayLabel(day, now: now), style: VsType.day(vs.ink)))),
        Text(count == 1 ? '1 drop' : '$count drops', style: VsType.meta(vs.slate)),
      ]),
    );
  }
}

/// One older item brought back each day.
class _Resurfaced extends StatelessWidget {
  const _Resurfaced({required this.item, required this.now});
  final VoidItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final kind = Kind.of(item);
    final gist = gistOf(item);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: vs.sheet,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: vs.rule),
        ),
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.history_rounded, size: 18, color: vs.signal),
            const SizedBox(width: 8),
            Expanded(child: Text('You dropped this ${agoPhrase(item.createdAt, now: now)}', style: VsType.label(vs.signal))),
          ]),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: VsType.day(vs.ink).copyWith(fontSize: 21)),
                if (gist != null) ...[
                  const SizedBox(height: 6),
                  Text(gist, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.small(vs.slate)),
                ],
              ]),
            ),
            const SizedBox(width: 12),
            Padding(padding: const EdgeInsets.only(right: 8), child: KindGlyph(kind, size: 40)),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            VsButton(label: 'Revisit', onPressed: () => openItem(context, item)),
            const SizedBox(width: 4),
            VsButton(label: 'Not today', tone: VsButtonTone.plain, onPressed: () => context.read<VaultModel>().hideResurfacedToday()),
          ]),
        ]),
      ),
    );
  }
}

/// Pinned composer: tap to write, or drop a photo or file directly.
class DropBar extends StatelessWidget {
  const DropBar({super.key});

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      decoration: BoxDecoration(
        color: vs.sheet,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: vs.isDark ? vs.rule : vs.slate.withValues(alpha: 0.35)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Drop something: write or paste',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(22)),
                onTap: () {
                  HapticService.light();
                  openCapture(context);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 8, 18),
                  child: Row(children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: vs.signal, shape: BoxShape.circle),
                      child: Icon(Icons.south_rounded, size: 18, color: vs.onSignal),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Drop a link or a thought', maxLines: 1, overflow: TextOverflow.ellipsis, style: VsType.body(vs.slate))),
                  ]),
                ),
              ),
            ),
          ),
          VsIconButton(
            icon: Icons.photo_outlined,
            label: 'Drop a photo',
            color: vs.slate,
            onPressed: () async {
              final r = await pickAndDrop(context, photo: true);
              if (context.mounted) reportCapture(context, r);
            },
          ),
          VsIconButton(
            icon: Icons.attach_file_rounded,
            label: 'Drop a file',
            color: vs.slate,
            onPressed: () async {
              final r = await pickAndDrop(context, photo: false);
              if (context.mounted) reportCapture(context, r);
            },
          ),
          const SizedBox(width: 6),
        ]),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    final n = vault.selected.length;
    return Container(
      decoration: BoxDecoration(color: vs.ink, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
      child: Material(type: MaterialType.transparency, child: Row(children: [
        VsIconButton(icon: Icons.close_rounded, label: 'Cancel selection', color: vs.ground, onPressed: vault.clearSelection),
        Expanded(child: Text('$n selected', style: VsType.label(vs.ground).copyWith(fontSize: 16))),
        _BarAction(
          icon: Icons.bookmark_add_outlined,
          label: 'Shelve',
          onTap: () async {
            final s = await pickShelf(context);
            if (s == null || !context.mounted) return;
            final k = await vault.shelveSelected(s);
            if (context.mounted) toast(context, '$k put on $s');
          },
        ),
        _BarAction(
          icon: Icons.delete_outline_rounded,
          label: 'Trash',
          onTap: () async {
            final ok = await confirmVs(context,
                title: n == 1 ? 'Move 1 item to Trash?' : 'Move $n items to Trash?',
                message: 'You can restore them from Vault, Trash until you empty it.',
                confirm: 'Move to Trash',
                destructive: true);
            if (!ok) return;
            final k = await vault.trashSelected();
            if (context.mounted) toast(context, k == 1 ? 'Moved to Trash' : '$k moved to Trash');
          },
        ),
      ])),
    );
  }
}

class _BarAction extends StatelessWidget {
  const _BarAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: vs.ground, size: 22),
            const SizedBox(height: 2),
            Text(label, style: VsType.meta(vs.ground)),
          ]),
        ),
      ),
    );
  }
}

/// Open an item's page.
void openItem(BuildContext context, VoidItem item) {
  HapticService.light();
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ItemScreen(item: item)));
}
