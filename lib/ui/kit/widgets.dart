import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/models/void_item.dart';
import '../../services/haptic_service.dart';
import '../theme/vs_theme.dart';
import 'kind.dart';

/// The one layout device: a label hanging in the left column, content to its
/// right. [label] and [sub] line up with the first and second line of [child].
class Hang extends StatelessWidget {
  const Hang({super.key, this.label, this.sub, this.labelColor, required this.child, this.top = 0, this.bottom = 0});
  final String? label, sub;
  final Color? labelColor;
  final Widget child;
  final double top, bottom;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(VsGrid.margin, top, VsGrid.margin, bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: VsGrid.label,
            child: Padding(
              // Optical: 12.5 px label against a 17 px title shares a baseline.
              padding: const EdgeInsets.only(top: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label != null)
                    Text(label!, maxLines: 1, overflow: TextOverflow.visible, softWrap: false, style: VsType.smallStrong(labelColor ?? vs.ink)),
                  if (sub != null) ...[
                    if (label == null) const SizedBox(height: 17),
                    const SizedBox(height: 4),
                    Text(sub!, maxLines: 1, style: VsType.small(vs.grey)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: VsGrid.gap),
          Expanded(child: child),
        ],
      ),
    );
  }
}

enum WordTone { ink, grey, danger }

/// A tappable word. The only button style apart from [Block].
class Word extends StatelessWidget {
  const Word(this.text, {super.key, required this.onTap, this.tone = WordTone.ink, this.semantics});
  final String text;
  final VoidCallback? onTap;
  final WordTone tone;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final c = onTap == null
        ? vs.faint
        : switch (tone) {
            WordTone.ink => vs.ink,
            WordTone.grey => vs.grey,
            WordTone.danger => vs.danger,
          };
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semantics ?? text,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticService.light();
                onTap!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 32),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Center(widthFactor: 1, child: Text(text, style: VsType.word(c))),
          ),
        ),
      ),
    );
  }
}

/// The primary action on a screen: a solid ink block. One per view.
class Block extends StatelessWidget {
  const Block(this.text, {super.key, required this.onTap, this.busy = false, this.expand = false, this.danger = false});
  final String text;
  final VoidCallback? onTap;
  final bool busy, expand, danger;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final enabled = onTap != null && !busy;
    final bg = !enabled && !busy ? vs.faint : (danger ? vs.danger : vs.ink);
    return Semantics(
      button: true,
      enabled: enabled,
      label: text,
      excludeSemantics: true,
      child: Material(
        color: bg,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticService.medium();
                  onTap!();
                }
              : null,
          child: Container(
            height: 48,
            width: expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: busy
                  ? SizedBox(
                      key: const ValueKey('busy'),
                      width: 40,
                      child: LinearProgressIndicator(minHeight: 2, color: vs.paper, backgroundColor: vs.paper.withValues(alpha: 0.25)),
                    )
                  : Text(text, key: ValueKey(text), style: VsType.word(vs.paper)),
            ),
          ),
        ),
      ),
    );
  }
}

/// On/off as a word. The word itself changes; no pill.
class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.value, required this.onChanged, required this.semantics});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Semantics(
      toggled: value,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        onTap: onChanged == null
            ? null
            : () {
                HapticService.selection();
                onChanged!(!value);
              },
        child: SizedBox(
          height: 44,
          width: 40,
          child: Align(
            alignment: Alignment.centerRight,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 140),
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(a),
                  child: c,
                ),
              ),
              child: Text(value ? 'On' : 'Off', key: ValueKey(value), style: VsType.word(value ? vs.ink : vs.grey)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A settings line. [label] hangs in the left column and names the group,
/// so only a group's first line carries it. Title, a grey note, and a
/// control at the right edge.
class Line extends StatelessWidget {
  const Line({super.key, this.label, required this.title, this.note, this.trailing, this.onTap, this.danger = false, this.below});
  final String? label;
  final String title;
  final String? note;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final body = Hang(
      label: label,
      top: 7,
      bottom: 7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: VsType.body(danger ? vs.danger : vs.ink).copyWith(fontWeight: FontWeight.w500, height: 1.3)),
                      if (note != null) ...[const SizedBox(height: 2), Text(note!, style: VsType.small(vs.grey))],
                    ],
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), Transform.translate(offset: const Offset(0, -11), child: trailing!)],
            ],
          ),
          ?below,
        ],
      ),
    );
    if (onTap == null) return body;
    return InkWell(onTap: onTap, child: body);
  }
}

/// Picture of an item: a local file (photos, page images) or a cached
/// network image. Square corners; the picture is the content.
class ItemPicture extends StatelessWidget {
  const ItemPicture(this.item, {super.key, this.fit = BoxFit.cover});
  final VoidItem item;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final url = item.imageUrl ?? '';
    final fallback = ColoredBox(color: vs.faint.withValues(alpha: 0.3));
    if (url.isEmpty) return fallback;
    if (hasLocalFile(item)) {
      return Image.file(File(url.replaceFirst('file://', '')), fit: fit, cacheWidth: 900, errorBuilder: (_, _, _) => fallback);
    }
    return CachedNetworkImage(imageUrl: url, fit: fit, placeholder: (_, _) => fallback, errorWidget: (_, _, _) => fallback);
  }
}

/// [text] with every case-insensitive occurrence of [query] highlighted.
class Marked extends StatelessWidget {
  const Marked(this.text, {super.key, required this.query, required this.style, this.maxLines});
  final String text, query;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return Text(text, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style);
    final lower = text.toLowerCase();
    final spans = <TextSpan>[];
    var at = 0;
    while (true) {
      final i = lower.indexOf(q, at);
      if (i < 0) break;
      if (i > at) spans.add(TextSpan(text: text.substring(at, i)));
      spans.add(
        TextSpan(
          text: text.substring(i, i + q.length),
          style: TextStyle(backgroundColor: vs.mark, color: vs.markInk),
        ),
      );
      at = i + q.length;
    }
    spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A sheet over the current screen: square, flat, a 2 px ink edge on top.
Future<T?> showVsSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (ctx) => VsSheetFrame(title: title, child: builder(ctx)),
  );
}

class VsSheetFrame extends StatelessWidget {
  const VsSheetFrame({super.key, required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: vs.paper,
        border: Border(top: BorderSide(color: vs.ink, width: 2)),
      ),
      padding: EdgeInsets.only(bottom: inset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                child: Semantics(
                  header: true,
                  child: Text(title, style: VsType.title(vs.ink).copyWith(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// A row in a sheet: a word-sized action with a one-line explanation.
class SheetChoice extends StatelessWidget {
  const SheetChoice({super.key, required this.title, this.note, required this.onTap, this.danger = false});
  final String title;
  final String? note;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: VsType.word(danger ? vs.danger : vs.ink).copyWith(fontSize: 16)),
            if (note != null) ...[const SizedBox(height: 3), Text(note!, style: VsType.small(vs.grey))],
          ],
        ),
      ),
    );
  }
}

/// Ask before something that cannot be taken back easily.
Future<bool> confirmVs(BuildContext context, {required String title, required String message, required String confirm, bool destructive = false}) async {
  final r = await showVsSheet<bool>(
    context,
    title: title,
    builder: (ctx) {
      final vs = Vs.of(ctx);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: VsType.body(vs.grey)),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Block(confirm, danger: destructive, onTap: () => Navigator.pop(ctx, true)),
                ),
                const SizedBox(width: 20),
                Word('Cancel', onTap: () => Navigator.pop(ctx, false)),
              ],
            ),
          ],
        ),
      );
    },
  );
  return r ?? false;
}

void toast(BuildContext context, String message, {bool error = false}) {
  final m = ScaffoldMessenger.maybeOf(context);
  if (m == null) return;
  final vs = Vs.of(context);
  m
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: Duration(milliseconds: error ? 4000 : 2200),
        backgroundColor: error ? vs.danger : vs.ink,
        content: Text(message, style: VsType.body(vs.paper)),
      ),
    );
}

/// What a list says when it has nothing in it.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, this.message, this.label});
  final String title;
  final String? message, label;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Hang(
      label: label,
      labelColor: vs.grey,
      top: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: VsType.title(vs.ink)),
          if (message != null) ...[const SizedBox(height: 4), Text(message!, style: VsType.body(vs.grey))],
        ],
      ),
    );
  }
}

/// Top line of a pushed screen: back on the left, words on the right.
class TopLine extends StatelessWidget {
  const TopLine({super.key, this.title, this.actions = const []});
  final String? title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(VsGrid.margin - 12, MediaQuery.of(context).padding.top + 4, VsGrid.margin, 0),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Back',
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => Navigator.maybePop(context),
                radius: 22,
                child: SizedBox(width: 44, height: 44, child: Icon(Icons.arrow_back, size: 22, color: vs.ink)),
              ),
            ),
            if (title != null) ...[const SizedBox(width: 4), Semantics(header: true, child: Text(title!, style: VsType.word(vs.ink)))],
            const Spacer(),
            for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(width: 18), actions[i]],
          ],
        ),
      ),
    );
  }
}

/// Section heading in the hanging column, used on Vault and About.
class SectionGap extends StatelessWidget {
  const SectionGap(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(VsGrid.margin, 28, VsGrid.margin, 4),
      child: Semantics(
        header: true,
        child: Text(label, style: VsType.title(vs.ink).copyWith(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
