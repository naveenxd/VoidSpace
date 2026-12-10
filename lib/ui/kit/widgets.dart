import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/models/void_item.dart';
import '../../services/haptic_service.dart';
import '../theme/vs_theme.dart';
import 'kind.dart';

enum VsButtonTone { signal, tonal, plain, danger }

/// Text button with an optional leading icon. Minimum 48 dp tall.
class VsButton extends StatelessWidget {
  const VsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = VsButtonTone.signal,
    this.expand = false,
    this.busy = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final VsButtonTone tone;
  final bool expand, busy;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final enabled = onPressed != null && !busy;
    final (bg, fg, border) = switch (tone) {
      VsButtonTone.signal => (vs.signal, vs.onSignal, Colors.transparent),
      VsButtonTone.tonal => (vs.sheet, vs.ink, vs.rule),
      VsButtonTone.plain => (Colors.transparent, vs.signal, Colors.transparent),
      VsButtonTone.danger => (Colors.transparent, vs.danger, vs.danger.withValues(alpha: 0.4)),
    };
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else if (icon != null)
          Icon(icon, size: 20, color: fg),
        if (busy || icon != null) const SizedBox(width: 10),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: VsType.label(fg).copyWith(fontSize: 15))),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled || busy ? 1 : 0.45,
        child: Material(
          color: bg,
          shape: StadiumBorder(side: BorderSide(color: border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled
                ? () {
                    HapticService.light();
                    onPressed!();
                  }
                : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: Center(widthFactor: 1, child: child)),
            ),
          ),
        ),
      ),
    );
  }
}

/// 48 dp icon target with a tooltip (also its accessible label).
class VsIconButton extends StatelessWidget {
  const VsIconButton({super.key, required this.icon, required this.label, required this.onPressed, this.color, this.filled = false});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Tooltip(
      message: label,
      child: Material(
        color: filled ? vs.sheet : Colors.transparent,
        shape: CircleBorder(side: filled ? BorderSide(color: vs.rule) : BorderSide.none),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  HapticService.light();
                  onPressed!();
                },
          child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 22, color: color ?? vs.ink)),
        ),
      ),
    );
  }
}

/// Small rounded square with the kind's icon.
class KindGlyph extends StatelessWidget {
  const KindGlyph(this.kind, {super.key, this.size = 32});
  final Kind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final c = kind.color(vs);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.withValues(alpha: vs.isDark ? 0.18 : 0.12), borderRadius: BorderRadius.circular(size * 0.3)),
      child: Icon(kind.icon, size: size * 0.56, color: c),
    );
  }
}

/// A shelf (tag) label. Tappable when [onTap] is set; removable with [onRemove].
class ShelfTag extends StatelessWidget {
  const ShelfTag(this.name, {super.key, this.count, this.onTap, this.onRemove, this.selected = false});
  final String name;
  final int? count;
  final VoidCallback? onTap, onRemove;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final fg = selected ? vs.onSignal : vs.ink;
    return Material(
      color: selected ? vs.signal : vs.sheet,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: selected ? vs.signal : vs.rule)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 9, onRemove != null ? 4 : 12, 9),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(name, style: VsType.label(fg)),
            if (count != null) ...[
              const SizedBox(width: 8),
              Text('$count', style: VsType.meta(selected ? vs.onSignal : vs.slate)),
            ],
            if (onRemove != null)
              Semantics(
                button: true,
                label: 'Remove $name',
                child: InkWell(
                  onTap: onRemove,
                  customBorder: const CircleBorder(),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.close_rounded, size: 16, color: vs.slate)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Image for an item: local file or web URL, with a calm fallback.
class ItemPicture extends StatelessWidget {
  const ItemPicture(this.item, {super.key, this.fit = BoxFit.cover});
  final VoidItem item;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final p = item.imageUrl ?? '';
    Widget fallback() => Container(color: vs.sunk, child: Center(child: Icon(Kind.of(item).icon, color: vs.faint)));
    if (p.isEmpty) return fallback();
    if (p.startsWith('http')) {
      return CachedNetworkImage(imageUrl: p, fit: fit, errorWidget: (_, _, _) => fallback(), placeholder: (_, _) => fallback());
    }
    if (Kind.of(item) != Kind.image) return fallback();
    return Image.file(File(p.replaceFirst('file://', '')), fit: fit, errorBuilder: (_, _, _) => fallback(), cacheWidth: 600);
  }
}

/// A titled group of rows on a sheet, used by Vault and item view.
class VsGroup extends StatelessWidget {
  const VsGroup({super.key, this.title, required this.children, this.note});
  final String? title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(height: 1, thickness: 1, indent: 64, color: vs.rule));
      rows.add(children[i]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (title != null)
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 10), child: Text(title!, style: VsType.label(vs.slate))),
      Container(
        decoration: BoxDecoration(color: vs.sheet, borderRadius: BorderRadius.circular(20), border: Border.all(color: vs.rule)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      ),
      if (note != null) Padding(padding: const EdgeInsets.fromLTRB(4, 10, 4, 0), child: Text(note!, style: VsType.meta(vs.slate))),
    ]);
  }
}

/// Row inside a [VsGroup].
class VsRow extends StatelessWidget {
  const VsRow({super.key, required this.icon, required this.title, this.subtitle, this.trailing, this.onTap, this.color, this.below});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing, below;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final c = color ?? vs.ink;
    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              HapticService.light();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
        child: Column(children: [
          Row(children: [
            Icon(icon, size: 22, color: color ?? vs.slate),
            const SizedBox(width: 22),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: VsType.label(c).copyWith(fontSize: 15.5)),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: VsType.small(vs.slate).copyWith(fontSize: 13.5)),
                ],
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ]),
          if (below != null) Padding(padding: const EdgeInsets.only(left: 44, top: 12), child: below!),
        ]),
      ),
    );
  }
}

/// Bottom sheet frame: handle, optional title, content. All sheets use it.
Future<T?> showVsSheet<T>(BuildContext context, {String? title, required WidgetBuilder builder, bool scrollControlled = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: scrollControlled,
    useSafeArea: true,
    builder: (ctx) => VsSheetFrame(title: title, child: builder(ctx)),
  );
}

class VsSheetFrame extends StatelessWidget {
  const VsSheetFrame({super.key, this.title, required this.child});
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: vs.sheet,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: vs.rule)),
        ),
        padding: EdgeInsets.fromLTRB(24, 10, 24, 20 + MediaQuery.of(context).padding.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: vs.rule, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          if (title != null) ...[Text(title!, style: VsType.title(vs.ink).copyWith(fontSize: 24)), const SizedBox(height: 14)],
          child,
        ]),
      ),
    );
  }
}

/// Confirmation as a sheet with the verb on the button. Returns true on confirm.
Future<bool> confirmVs(BuildContext context, {required String title, required String message, required String confirm, bool destructive = false}) async {
  HapticService.warning();
  final ok = await showVsSheet<bool>(
    context,
    title: title,
    builder: (ctx) {
      final vs = Vs.of(ctx);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(message, style: VsType.body(vs.slate)),
        const SizedBox(height: 24),
        VsButton(
          label: confirm,
          expand: true,
          tone: destructive ? VsButtonTone.danger : VsButtonTone.signal,
          onPressed: () => Navigator.pop(ctx, true),
        ),
        const SizedBox(height: 8),
        VsButton(label: 'Cancel', expand: true, tone: VsButtonTone.plain, onPressed: () => Navigator.pop(ctx, false)),
      ]);
    },
  );
  return ok == true;
}

/// Short confirmation at the bottom of the screen.
void toast(BuildContext context, String message, {bool error = false}) {
  final vs = Vs.of(context);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? vs.danger : vs.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      content: Text(message, style: VsType.label(vs.ground)),
      duration: const Duration(seconds: 3),
    ));
}

/// Centered message for empty states: what is missing and what to do.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, required this.message, this.action});
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, textAlign: TextAlign.center, style: VsType.day(vs.ink)),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center, style: VsType.body(vs.slate)),
        if (action != null) ...[const SizedBox(height: 22), action!],
      ]),
    );
  }
}
