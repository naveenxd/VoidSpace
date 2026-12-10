import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/void_item.dart';
import '../../data/stores/preferences_store.dart';
import '../../data/stores/void_store.dart';
import '../../services/backup_service.dart';
import '../../services/model_manager.dart';
import '../../services/security_service.dart';
import '../../services/vault_stats.dart';
import '../kit/kind.dart';
import '../kit/shelf_picker.dart';
import '../kit/widgets.dart';
import '../theme/theme_provider.dart';
import '../theme/vs_theme.dart';
import '../vault_model.dart';
import 'about_screen.dart';
import 'trash_screen.dart';

/// What the vault holds and how it is kept: search, privacy, backup,
/// display, trash. Every group hangs its name in the left column.
class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});
  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  bool _locked = false;
  int _trash = 0;
  int _bytes = 0;
  String _name = PreferencesStore.userName;
  String? _picture = PreferencesStore.userProfilePicture;
  int _seen = -1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final locked = await SecurityService.isLockEnabled();
      final trash = await VoidStore.getTrash();
      final stats = await VaultStats.compute(await VoidStore.all());
      if (!mounted) return;
      setState(() {
        _locked = locked;
        _trash = trash.length;
        _bytes = stats.attachmentBytes;
      });
    } catch (_) {}
  }

  Future<void> _rename() async {
    final ctrl = TextEditingController(text: _name);
    final v = await showVsSheet<String>(
      context,
      title: 'Name',
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UnderlineField(
              controller: ctrl,
              hint: 'Your name',
              autofocus: true,
              capitalization: TextCapitalization.words,
              onSubmitted: (s) => Navigator.pop(ctx, s),
            ),
            const SizedBox(height: 20),
            Block('Save', expand: true, onTap: () => Navigator.pop(ctx, ctrl.text)),
          ],
        ),
      ),
    );
    final n = v?.trim() ?? '';
    if (n.isEmpty) return;
    await PreferencesStore.setUserName(n);
    setState(() => _name = n);
  }

  Future<void> _pickPicture() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final f = await File(x.path).copy('${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await PreferencesStore.setUserProfilePicture(f.path);
      setState(() => _picture = f.path);
    } catch (_) {}
  }

  Future<void> _toggleLock(bool on) async {
    if (!await SecurityService.authenticate()) {
      if (mounted) toast(context, 'Lock unchanged. The check didn’t pass.', error: true);
      return;
    }
    await SecurityService.setLockEnabled(on);
    setState(() => _locked = on);
  }

  Future<void> _export() async {
    try {
      final all = await VoidStore.all(includeDeleted: true);
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        final f = await BackupService.createBackupFile(all, await getTemporaryDirectory());
        final r = await SharePlus.instance.share(
          ShareParams(
            files: [XFile(f.path, mimeType: 'application/zip')],
            text: 'VoidSpace backup',
          ),
        );
        if (r.status == ShareResultStatus.success && mounted) toast(context, 'Backup made: ${all.length} items');
      } else {
        final n = DateTime.now();
        final loc = await getSaveLocation(suggestedName: 'voidspace_${n.year}-${n.month}-${n.day}.zip');
        if (loc == null) return;
        await File(loc.path).writeAsBytes(BackupService.encode(all));
        if (mounted) toast(context, 'Backup saved');
      }
    } catch (_) {
      if (mounted) toast(context, 'No backup made. Check free space.', error: true);
    }
  }

  Future<void> _import() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'VoidSpace backup', extensions: ['zip', 'json']),
        ],
      );
      if (file == null) return;
      final media = Directory('${(await getApplicationDocumentsDirectory()).path}/imported_media');
      final items = await BackupService.decode(await file.readAsBytes(), media);
      if (!mounted) return;
      await _chooseImport(items);
    } catch (_) {
      if (mounted) toast(context, 'Not a VoidSpace backup.', error: true);
    }
  }

  Future<void> _chooseImport(List<VoidItem> items) async {
    final choice = await showVsSheet<String>(
      context,
      title: 'Restore ${items.length} items',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetChoice(title: 'Add what’s new', note: 'Keeps everything here, skips items already kept', onTap: () => Navigator.pop(ctx, 'merge')),
          SheetChoice(
            title: 'Replace this vault',
            note: 'Erases what’s here, then restores the backup',
            danger: true,
            onTap: () => Navigator.pop(ctx, 'replace'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final vault = context.read<VaultModel>();
    if (choice == 'merge') {
      final have = await VoidStore.existingIds();
      final fresh = items.where((i) => !have.contains(i.id)).toList();
      await VoidStore.addRaw(fresh);
      if (mounted) toast(context, '${fresh.length} added, ${items.length - fresh.length} already here');
    } else {
      if (!mounted) return;
      final ok = await confirmVs(
        context,
        title: 'Replace this vault?',
        message: 'Everything here is erased and the backup takes its place.',
        confirm: 'Replace',
        destructive: true,
      );
      if (!ok) return;
      await VoidStore.clear();
      await VoidStore.addRaw(items);
      if (mounted) toast(context, 'Vault replaced with ${items.length} items');
    }
    await vault.refresh();
    _load();
  }

  Future<void> _erase() async {
    final ok = await confirmVs(
      context,
      title: 'Erase everything?',
      message: 'Every item, every file and the Trash, deleted from this phone. No undo. Make a backup first if in doubt.',
      confirm: 'Erase everything',
      destructive: true,
    );
    if (!ok) return;
    final n = await VoidStore.purgeAll();
    if (!mounted) return;
    await context.read<VaultModel>().refresh();
    if (mounted) toast(context, '$n items erased');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    final tp = context.watch<ThemeProvider>();
    if (_seen != vault.items.length) {
      _seen = vault.items.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
    final c = vault.kindCounts;
    final total = vault.items.length;
    String n(Kind k) => '${c[k] ?? 0} ${(c[k] ?? 0) == 1 ? k.label.toLowerCase() : k.plural.toLowerCase()}';
    final holdings = total == 0 ? 'Nothing yet.' : '$total ${total == 1 ? 'thing' : 'things'}: ${Kind.values.map(n).join(', ')}.';
    const gap = SizedBox(height: 18);
    final hasPicture = _picture != null && File(_picture!).existsSync();

    return Scaffold(
      backgroundColor: vs.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TopLine(title: 'Vault'),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(0, 12, 0, MediaQuery.of(context).padding.bottom + 32),
              children: [
                Hang(
                  label: 'Kept',
                  top: 2,
                  bottom: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(holdings, style: VsType.title(vs.ink)),
                      if (_bytes > 0) ...[
                        const SizedBox(height: 2),
                        Text('${VaultStats.formatBytes(_bytes)} of files on this phone', style: VsType.small(vs.grey)),
                      ],
                    ],
                  ),
                ),
                gap,
                Line(
                  label: 'You',
                  title: _name,
                  trailing: Word('Change', tone: WordTone.grey, semantics: 'Change name', onTap: _rename),
                ),
                Line(
                  title: 'Picture',
                  note: hasPicture ? 'Set' : 'None',
                  trailing: Semantics(
                    button: true,
                    label: 'Change picture',
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: _pickPicture,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: hasPicture
                            ? Image.file(File(_picture!), fit: BoxFit.cover, cacheWidth: 132)
                            : Center(child: Text('Set', style: VsType.word(vs.grey))),
                      ),
                    ),
                  ),
                ),
                gap,
                const _ModelLine(),
                Line(
                  title: 'Cloud summaries',
                  note: PreferencesStore.aiAnalysisEnabled
                      ? 'New things go to a Cloudflare worker for a title, gist and shelves.'
                      : 'Nothing leaves this phone. Titles and shelves are yours to add.',
                  trailing: Toggle(
                    value: PreferencesStore.aiAnalysisEnabled,
                    semantics: 'Cloud summaries',
                    onChanged: (v) async {
                      await PreferencesStore.setAiAnalysisEnabled(v);
                      setState(() {});
                    },
                  ),
                ),
                gap,
                Line(
                  label: 'Privacy',
                  title: 'Lock on open',
                  note: 'Fingerprint or screen lock',
                  trailing: Toggle(value: _locked, semantics: 'Lock on open', onChanged: _toggleLock),
                ),
                gap,
                Line(
                  label: 'Backup',
                  title: 'Make a backup',
                  note: 'One .zip, every item and file',
                  trailing: Word('Make', semantics: 'Make a backup', onTap: _export),
                ),
                Line(
                  title: 'Restore',
                  note: 'Add to this vault or replace it',
                  trailing: Word('Choose', semantics: 'Restore from a backup', onTap: _import),
                ),
                gap,
                Line(
                  label: 'Display',
                  title: 'Theme',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Word('Day', tone: tp.isDarkMode ? WordTone.grey : WordTone.ink, onTap: tp.isDarkMode ? tp.toggleTheme : () {}),
                      const SizedBox(width: 14),
                      Word('Night', tone: tp.isDarkMode ? WordTone.ink : WordTone.grey, onTap: tp.isDarkMode ? () {} : tp.toggleTheme),
                    ],
                  ),
                ),
                gap,
                Line(
                  label: 'More',
                  title: 'Trash',
                  note: _trash == 0 ? 'Empty' : '$_trash waiting',
                  trailing: Word(
                    'Open',
                    semantics: 'Open Trash',
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrashScreen()));
                      _load();
                    },
                  ),
                ),
                Line(
                  title: 'About',
                  note: 'VoidSpace ${AboutScreen.version}',
                  trailing: Word(
                    'Open',
                    semantics: 'Open About',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
                  ),
                ),
                gap,
                Line(
                  title: 'Erase everything',
                  note: 'Items, files, Trash',
                  danger: true,
                  trailing: Word('Erase', tone: WordTone.danger, semantics: 'Erase everything', onTap: _erase),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelLine extends StatelessWidget {
  const _ModelLine();

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final mm = ModelManager.instance;
    return ListenableBuilder(
      listenable: mm,
      builder: (context, _) {
        final (String note, Widget trailing) = switch (mm.state) {
          ModelState.ready => ('Installed. Finds by meaning, offline.', Word('Manage', tone: WordTone.grey, onTap: () => _manage(context, mm))),
          ModelState.downloading => ('Getting it, ${(mm.progress * 100).round()}%', Word('Stop', tone: WordTone.grey, onTap: mm.cancel)),
          ModelState.error => ('Failed: ${mm.error ?? 'unknown error'}', Word('Retry', onTap: mm.download)),
          ModelState.notInstalled => ('Off. Words only. 23 MB to add meaning.', Word('Get', semantics: 'Get smart search', onTap: mm.download)),
        };
        return Line(
          label: 'Search',
          title: 'Smart search',
          note: note,
          trailing: trailing,
          below: mm.isDownloading
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(value: mm.progress > 0 ? mm.progress : null, minHeight: 2, color: vs.ink),
                )
              : null,
        );
      },
    );
  }

  Future<void> _manage(BuildContext context, ModelManager mm) async {
    final a = await showVsSheet<String>(
      context,
      title: 'Smart search',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetChoice(title: 'Download again', note: 'If matches by meaning seem off', onTap: () => Navigator.pop(ctx, 'again')),
          SheetChoice(title: 'Remove', note: 'Frees 23 MB. Search goes back to words only.', danger: true, onTap: () => Navigator.pop(ctx, 'remove')),
        ],
      ),
    );
    if (a == 'remove') {
      await mm.delete();
      if (context.mounted) toast(context, 'Smart search removed');
    } else if (a == 'again') {
      await mm.delete();
      mm.download();
    }
  }
}
