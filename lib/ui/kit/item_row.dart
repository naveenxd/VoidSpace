import 'package:flutter/material.dart';

import '../../data/models/void_item.dart';
import '../theme/vs_theme.dart';
import 'kind.dart';
import 'widgets.dart';

/// Where a row sits on the time spine, if it is on one.
enum SpinePos { none, first, middle, last, only }

/// One saved thing. On Stream it hangs off the time spine; elsewhere it
/// leads with its kind glyph.
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.item,
    this.onTap,
    this.onLongPress,
    this.spine = SpinePos.none,
    this.selected = false,
    this.selecting = false,
    this.reason,
    this.reasonIsMeaning = false,
    this.trailingNote,
  });

  final VoidItem item;
  final VoidCallback? onTap, onLongPress;
  final SpinePos spine;
  final bool selected, selecting;
  final String? reason;
  final bool reasonIsMeaning;
  final String? trailingNote;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final kind = Kind.of(item);
    final host = hostOf(item);
    final gist = gistOf(item);
    final showThumb = (item.imageUrl ?? '').isNotEmpty && (kind == Kind.image || kind == Kind.link);
    final onSpine = spine != SpinePos.none;

    final source = host ?? (kind == Kind.note ? null : typeLabel(item.type));

    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (source != null) ...[
        Text(source, maxLines: 1, overflow: TextOverflow.ellipsis, style: VsType.meta(kind.color(vs))),
        const SizedBox(height: 4),
      ],
      Text(item.title.isEmpty ? 'Untitled' : item.title,
          maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.itemTitle(vs.ink)),
      if (gist != null) ...[
        const SizedBox(height: 4),
        Text(gist, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.small(vs.slate)),
      ],
      if (reason != null) ...[
        const SizedBox(height: 8),
        _Reason(reason!, meaning: reasonIsMeaning),
      ],
    ]);

    return Semantics(
      selected: selected,
      button: true,
      label: '${kind.label}: ${item.title}${onSpine ? ', saved ${clock(item.createdAt)}' : ''}',
      excludeSemantics: false,
      child: Material(
        color: selected ? vs.signalWash : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (onSpine) ...[
                SizedBox(
                  width: 58,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 17),
                    child: Text(clock(item.createdAt), textAlign: TextAlign.right, style: VsType.meta(vs.slate)),
                  ),
                ),
                SizedBox(width: 34, child: _SpineNode(pos: spine, color: kind.color(vs), selected: selected, selecting: selecting)),
              ] else
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 14, 0),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: selecting ? _Check(selected: selected) : KindGlyph(kind, size: 36),
                  ),
                ),
              Expanded(child: Padding(padding: EdgeInsets.fromLTRB(onSpine ? 4 : 0, 14, 0, 16), child: content)),
              if (showThumb)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 20, 16),
                  child: Align(alignment: Alignment.topCenter, child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(width: 64, height: 64, child: ItemPicture(item)),
                  )),
                )
              else if (trailingNote != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 17, 20, 0),
                  child: Text(trailingNote!, style: VsType.meta(vs.slate)),
                )
              else
                const SizedBox(width: 20),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason(this.text, {required this.meaning});
  final String text;
  final bool meaning;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final c = meaning ? vs.signal : vs.slate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: meaning ? vs.signalWash : vs.sunk,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(meaning ? Icons.blur_on_rounded : Icons.text_fields_rounded, size: 14, color: c),
        const SizedBox(width: 6),
        Text(text, style: VsType.meta(c)),
      ]),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.selected});
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? vs.signal : Colors.transparent,
        border: Border.all(color: selected ? vs.signal : vs.rule, width: 2),
      ),
      child: selected ? Icon(Icons.check_rounded, size: 20, color: vs.onSignal) : null,
    );
  }
}

class _SpineNode extends StatelessWidget {
  const _SpineNode({required this.pos, required this.color, required this.selected, required this.selecting});
  final SpinePos pos;
  final Color color;
  final bool selected, selecting;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    const nodeTop = 20.0;
    final lineAbove = pos == SpinePos.middle || pos == SpinePos.last;
    final lineBelow = pos == SpinePos.middle || pos == SpinePos.first;
    final size = selecting ? 22.0 : 12.0;
    return Stack(alignment: Alignment.topCenter, children: [
      if (lineAbove) Positioned(top: 0, height: nodeTop, child: Container(width: 2, color: vs.rule)),
      if (lineBelow) Positioned(top: nodeTop, bottom: 0, child: Container(width: 2, color: vs.rule)),
      Positioned(
        top: nodeTop + 1 - size / 2 + 2,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? vs.signal : (selecting ? vs.ground : color),
            border: Border.all(color: selected ? vs.signal : (selecting ? vs.slate : vs.ground), width: selecting ? 2 : 3),
          ),
          child: selected ? Icon(Icons.check_rounded, size: 14, color: vs.onSignal) : null,
        ),
      ),
    ]);
  }
}
