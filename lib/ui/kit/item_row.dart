import 'package:flutter/material.dart';

import '../../data/models/void_item.dart';
import '../theme/vs_theme.dart';
import 'kind.dart';
import 'widgets.dart';

/// One kept thing in a list. The hanging column carries the day (first row of
/// a day only) and the time, or why a search found it. Title, then one grey
/// line of source or gist, and a small square picture when there is one.
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.label,
    this.sub,
    this.labelColor,
    this.query = '',
    this.selected = false,
    this.fresh = false,
    this.trailing,
    this.meta,
  });

  final VoidItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? label, sub;
  final Color? labelColor;
  final String query;
  final bool selected, fresh;
  final Widget? trailing;

  /// Replaces the grey line, e.g. to show the shelf a search matched.
  final String? meta;

  /// The grey line: where a link is from, else the gist, else the kind.
  static String metaOf(VoidItem item) {
    final kind = Kind.of(item);
    final host = hostOf(item);
    final gist = gistOf(item);
    return switch (kind) {
      Kind.link => [host, gist].whereType<String>().join('  ').trim(),
      Kind.note => gist ?? 'Note',
      Kind.image => gist ?? 'Image',
      Kind.file => gist == null ? typeLabel(item.type) : '${typeLabel(item.type)}  $gist',
    };
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final kind = Kind.of(item);
    final showPicture = (item.imageUrl ?? '').isNotEmpty && (kind == Kind.image || (kind == Kind.link && item.imageUrl!.startsWith('http')));
    final title = item.title.trim().isEmpty ? 'Untitled' : item.title.trim();

    final row = Hang(
      label: label,
      sub: sub,
      labelColor: labelColor,
      top: 9,
      bottom: 9,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Marked(title, query: query, maxLines: 2, style: VsType.title(vs.ink)),
                const SizedBox(height: 2),
                Marked(meta ?? metaOf(item), query: query, maxLines: 1, style: VsType.small(vs.grey)),
              ],
            ),
          ),
          if (showPicture) ...[
            const SizedBox(width: 14),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: SizedBox(width: 40, height: 40, child: ItemPicture(item)),
            ),
          ],
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: '$title. ${kind.label}${label != null ? ', $label' : ''}${sub != null ? ', $sub' : ''}',
      excludeSemantics: trailing == null,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: _Wash(on: selected, fresh: fresh, child: row),
      ),
    );
  }
}

/// Selected rows sit on the highlighter wash; a just-kept row starts on it
/// and lets it fade, so you see where the new thing landed.
class _Wash extends StatelessWidget {
  const _Wash({required this.on, required this.fresh, required this.child});
  final bool on, fresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    if (fresh && !on) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: const Duration(milliseconds: 1800),
        curve: const Interval(0.35, 1, curve: Curves.easeOut),
        builder: (_, t, c) => ColoredBox(
          color: vs.wash.withValues(alpha: t),
          child: c,
        ),
        child: child,
      );
    }
    return AnimatedContainer(duration: const Duration(milliseconds: 120), color: on ? vs.wash : vs.wash.withValues(alpha: 0), child: child);
  }
}
