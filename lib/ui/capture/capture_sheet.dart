import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../services/capture_service.dart';
import '../../services/haptic_service.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';
import '../vault_model.dart';

/// Open the Drop sheet and report the outcome as a toast.
Future<void> openCapture(BuildContext context, {String? initialText}) async {
  final result = await showModalBottomSheet<CaptureResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => CaptureSheet(initialText: initialText),
  );
  if (context.mounted) reportCapture(context, result);
}

void reportCapture(BuildContext context, CaptureResult? r) {
  if (r == null) return;
  if (r.duplicate) {
    toast(context, 'Already in your vault');
    return;
  }
  context.read<VaultModel>().refresh();
  final t = r.item?.title ?? '';
  toast(context, t.isEmpty ? 'Dropped' : 'Dropped: $t');
}

/// Pick a photo (gallery) or any file and drop it into the vault.
Future<CaptureResult?> pickAndDrop(BuildContext context, {required bool photo}) async {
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
    if (path == null) return null;
    HapticService.medium();
    final r = await CaptureService.captureFile(path, mimeType: mime, displayName: name);
    HapticService.success();
    return r;
  } catch (e) {
    if (context.mounted) toast(context, 'Could not drop that file. Check that it still exists and try again.', error: true);
    return null;
  }
}

class CaptureSheet extends StatefulWidget {
  const CaptureSheet({super.key, this.initialText});
  final String? initialText;

  @override
  State<CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<CaptureSheet> {
  late final _ctrl = TextEditingController(text: widget.initialText ?? '');
  bool _busy = false;
  String _busyLabel = 'Dropping';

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

  String get _text => _ctrl.text.trim();

  Future<void> _paste() async {
    final data = await Clipboard.getData('text/plain');
    final t = data?.text ?? '';
    if (t.isEmpty) return;
    HapticService.light();
    _ctrl.text = _ctrl.text.isEmpty ? t : '${_ctrl.text}\n$t';
    _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
  }

  Future<void> _drop() async {
    if (_text.isEmpty || _busy) return;
    final isLink = CaptureService.looksLikeLink(_text);
    setState(() {
      _busy = true;
      _busyLabel = isLink ? 'Reading the page' : 'Dropping';
    });
    HapticService.medium();
    try {
      final r = await CaptureService.captureText(_text);
      HapticService.success();
      if (mounted) Navigator.pop(context, r);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      toast(context, 'Could not save this. Try again.', error: true);
    }
  }

  Future<void> _attach(bool photo) async {
    setState(() {
      _busy = true;
      _busyLabel = photo ? 'Keeping the photo' : 'Keeping the file';
    });
    final r = await pickAndDrop(context, photo: photo);
    if (!mounted) return;
    if (r != null) {
      Navigator.pop(context, r);
    } else {
      setState(() => _busy = false);
    }
  }

  ({Kind kind, String text}) get _preview {
    if (_text.isEmpty) return (kind: Kind.note, text: 'Paste a link, or write what you want to keep.');
    final host = CaptureService.hostOf(_text);
    if (host != null) return (kind: Kind.link, text: 'Saves as a link from $host. Title and gist are filled in for you.');
    final lines = _text.split('\n').where((l) => l.trim().isNotEmpty).length;
    final words = _text.split(RegExp(r'\s+')).length;
    return (kind: Kind.note, text: 'Saves as a note, $words ${words == 1 ? 'word' : 'words'}${lines > 1 ? ' on $lines lines' : ''}.');
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final p = _preview;
    return VsSheetFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text('Drop', style: VsType.title(vs.ink))),
          VsIconButton(icon: Icons.close_rounded, label: 'Close', onPressed: () => Navigator.pop(context)),
        ]),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: vs.ground, borderRadius: BorderRadius.circular(18), border: Border.all(color: vs.rule)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            enabled: !_busy,
            minLines: 4,
            maxLines: 10,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: VsType.reading(vs.ink).copyWith(fontSize: 18),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'A link, a thought, a quote…',
              hintStyle: VsType.reading(vs.slate).copyWith(fontSize: 18),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          KindGlyph(p.kind, size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(p.text, style: VsType.small(vs.slate))),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          _Attach(icon: Icons.content_paste_rounded, label: 'Paste', onTap: _busy ? null : _paste),
          _Attach(icon: Icons.photo_outlined, label: 'Photo', onTap: _busy ? null : () => _attach(true)),
          _Attach(icon: Icons.attach_file_rounded, label: 'File', onTap: _busy ? null : () => _attach(false)),
          const Spacer(),
          VsButton(label: _busy ? _busyLabel : 'Drop it', busy: _busy, icon: Icons.south_rounded, onPressed: _text.isEmpty ? null : _drop),
        ]),
      ]),
    );
  }
}

class _Attach extends StatelessWidget {
  const _Attach({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 58,
          height: 56,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 22, color: onTap == null ? vs.faint : vs.ink),
            const SizedBox(height: 4),
            Text(label, style: VsType.meta(vs.slate)),
          ]),
        ),
      ),
    );
  }
}

/// Ask for a shelf name, offering existing shelves. Returns the chosen name.
Future<String?> pickShelf(BuildContext context, {List<String> exclude = const [], String title = 'Put on a shelf'}) {
  final existing = context.read<VaultModel>().shelves.map((e) => e.key).where((s) => !exclude.contains(s)).toList();
  return showVsSheet<String>(context, title: title, builder: (ctx) => _ShelfPicker(existing: existing));
}

class _ShelfPicker extends StatefulWidget {
  const _ShelfPicker({required this.existing});
  final List<String> existing;
  @override
  State<_ShelfPicker> createState() => _ShelfPickerState();
}

class _ShelfPickerState extends State<_ShelfPicker> {
  final _ctrl = TextEditingController();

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
    final q = _ctrl.text.trim().toLowerCase();
    final matches = widget.existing.where((s) => s.toLowerCase().contains(q)).take(12).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _ctrl,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: _done,
        style: VsType.body(vs.ink),
        decoration: InputDecoration(
          hintText: 'Shelf name',
          hintStyle: VsType.body(vs.slate),
          filled: true,
          fillColor: vs.ground,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.rule)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.rule)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.signal, width: 2)),
        ),
      ),
      if (matches.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text('Your shelves', style: VsType.label(vs.slate)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final s in matches) ShelfTag(s, onTap: () => _done(s))]),
      ],
      const SizedBox(height: 20),
      VsButton(label: q.isEmpty ? 'Type a name' : 'Use “${_ctrl.text.trim()}”', expand: true, onPressed: q.isEmpty ? null : () => _done(_ctrl.text)),
    ]);
  }
}
