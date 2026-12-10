import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/vs_theme.dart';
import '../vault_model.dart';
import 'widgets.dart';

/// Ask for a shelf name, offering existing shelves. Returns the chosen name.
Future<String?> pickShelf(BuildContext context, {List<String> exclude = const [], String title = 'Shelve', String? initial}) {
  final shelves = context.read<VaultModel>().shelves.where((s) => !exclude.contains(s.key)).toList();
  return showVsSheet<String>(
    context,
    title: title,
    builder: (_) => ShelfPicker(shelves: shelves, initial: initial),
  );
}

/// A text line with an underline: the small sibling of the find-or-keep field.
class UnderlineField extends StatelessWidget {
  const UnderlineField({
    super.key,
    required this.controller,
    required this.hint,
    this.onSubmitted,
    this.autofocus = false,
    this.style,
    this.capitalization = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final TextStyle? style;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final s = style ?? VsType.title(vs.ink);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.done,
      textCapitalization: capitalization,
      cursorWidth: 2,
      style: s,
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: s.copyWith(color: vs.grey),
        contentPadding: const EdgeInsets.only(top: 8, bottom: 10),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: vs.ink, width: 1)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: vs.ink, width: 2)),
        border: UnderlineInputBorder(borderSide: BorderSide(color: vs.ink, width: 1)),
      ),
    );
  }
}

class ShelfPicker extends StatefulWidget {
  const ShelfPicker({super.key, required this.shelves, this.initial});
  final List<MapEntry<String, int>> shelves;
  final String? initial;

  @override
  State<ShelfPicker> createState() => _ShelfPickerState();
}

class _ShelfPickerState extends State<ShelfPicker> {
  late final _ctrl = TextEditingController(text: widget.initial ?? '');

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _done(String v) {
    final t = v.trim().replaceAll('#', '');
    if (t.isNotEmpty) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final typed = _ctrl.text.trim();
    final q = typed.toLowerCase();
    final matches = widget.shelves.where((s) => s.key.toLowerCase().contains(q)).take(8).toList();
    final exact = widget.shelves.any((s) => s.key.toLowerCase() == q);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
          child: UnderlineField(controller: _ctrl, hint: 'Shelf name', autofocus: true, onSubmitted: _done),
        ),
        const SizedBox(height: 8),
        for (final s in matches)
          InkWell(
            onTap: () => _done(s.key),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Marked(s.key, query: typed, style: VsType.title(vs.ink), maxLines: 1),
                  ),
                  Text('${s.value}', style: VsType.small(vs.grey)),
                ],
              ),
            ),
          ),
        if (typed.isNotEmpty && !exact)
          Padding(
            padding: const EdgeInsets.fromLTRB(VsGrid.margin, 14, VsGrid.margin, 0),
            child: Block('New shelf “$typed”', expand: true, onTap: () => _done(typed)),
          ),
        if (typed.isEmpty && matches.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(VsGrid.margin, 8, VsGrid.margin, 0),
            child: Text('No shelves yet. Type a name to start one.', style: VsType.body(vs.grey)),
          ),
      ],
    );
  }
}
