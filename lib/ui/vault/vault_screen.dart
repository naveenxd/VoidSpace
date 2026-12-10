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
import '../kit/widgets.dart';
import '../theme/theme_provider.dart';
import '../theme/vs_theme.dart';
import '../vault_model.dart';
import 'about_screen.dart';
import 'trash_screen.dart';

/// The library itself: what it holds, how it searches, how it is kept safe.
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
      title: 'Your name',
      builder: (ctx) {
        final vs = Vs.of(ctx);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (s) => Navigator.pop(ctx, s),
              style: VsType.body(vs.ink),
              decoration: InputDecoration(
                filled: true,
                fillColor: vs.ground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: vs.rule),
                ),
              ),
            ),
            const SizedBox(height: 16),
            VsButton(label: 'Save name', expand: true, onPressed: () => Navigator.pop(ctx, ctrl.text)),
          ],
        );
      },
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
      if (mounted) toast(context, 'Lock not changed: the check did not pass.', error: true);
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
        if (r.status == ShareResultStatus.success && mounted) toast(context, 'Backup made: ${all.length} items with their files');
      } else {
        final n = DateTime.now();
        final loc = await getSaveLocation(suggestedName: 'voidspace_${n.year}-${n.month}-${n.day}.zip');
        if (loc == null) return;
        await File(loc.path).writeAsBytes(BackupService.encode(all));
        if (mounted) toast(context, 'Backup saved');
      }
    } catch (_) {
      if (mounted) toast(context, 'Could not make the backup. Check free space and try again.', error: true);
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
      if (mounted) toast(context, 'That file is not a VoidSpace backup.', error: true);
    }
  }

  Future<void> _chooseImport(List<VoidItem> items) async {
    final choice = await showVsSheet<String>(
      context,
      title: 'Restore ${items.length} items',
      builder: (ctx) {
        final vs = Vs.of(ctx);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Choose how the backup joins your vault.', style: VsType.body(vs.slate)),
            const SizedBox(height: 16),
            VsGroup(
              children: [
                VsRow(
                  icon: Icons.call_merge_rounded,
                  title: 'Add what is new',
                  subtitle: 'Keeps everything you have; skips items already here',
                  onTap: () => Navigator.pop(ctx, 'merge'),
                ),
                VsRow(
                  icon: Icons.swap_horiz_rounded,
                  title: 'Replace my vault',
                  subtitle: 'Erases what is here now, then restores the backup',
                  color: vs.danger,
                  onTap: () => Navigator.pop(ctx, 'replace'),
                ),
              ],
            ),
          ],
        );
      },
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
        title: 'Replace your vault?',
        message: 'Everything here now is erased and the backup takes its place.',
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
      message: 'Every item, its files and the Trash are deleted from this phone. Make a backup first if you might want them. This cannot be undone.',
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
    final top = MediaQuery.of(context).padding.top;
    if (_seen != vault.items.length) {
      _seen = vault.items.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }

    return Material(
      type: MaterialType.transparency,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, top + 18, 16, 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    button: true,
                    label: "$_name's vault. Change name",
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: _rename,
                      borderRadius: BorderRadius.circular(12),
                      child: Text("$_name's vault", style: VsType.hero(vs.ink).copyWith(fontSize: 34)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _Avatar(name: _name, picture: _picture, onTap: _pickPicture),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _Holdings(counts: vault.kindCounts, total: vault.items.length, bytes: _bytes),
          const SizedBox(height: 28),
          VsGroup(
            title: 'Search',
            children: [
              const _ModelRow(),
              VsRow(
                icon: Icons.cloud_outlined,
                title: 'Cloud summaries',
                subtitle: PreferencesStore.aiAnalysisEnabled
                    ? 'On. New drops are sent to a Cloudflare worker for a title, gist and shelves.'
                    : 'Off. Nothing leaves this phone; you add titles and shelves yourself.',
                trailing: Switch(
                  value: PreferencesStore.aiAnalysisEnabled,
                  onChanged: (v) async {
                    await PreferencesStore.setAiAnalysisEnabled(v);
                    setState(() {});
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          VsGroup(
            title: 'Privacy',
            children: [
              VsRow(
                icon: Icons.fingerprint_rounded,
                title: 'Lock VoidSpace',
                subtitle: 'Ask for your fingerprint or screen lock when it opens',
                trailing: Switch(value: _locked, onChanged: _toggleLock),
              ),
            ],
          ),
          const SizedBox(height: 24),
          VsGroup(
            title: 'Backup',
            note: 'A backup is one .zip with every item and its files. Keep it somewhere other than this phone.',
            children: [
              VsRow(icon: Icons.archive_outlined, title: 'Make a backup', subtitle: 'Share or save the .zip', onTap: _export),
              VsRow(icon: Icons.unarchive_outlined, title: 'Restore from a backup', subtitle: 'Add to this vault or replace it', onTap: _import),
            ],
          ),
          const SizedBox(height: 24),
          VsGroup(
            title: 'Look',
            children: [
              Consumer<ThemeProvider>(
                builder: (context, tp, _) => VsRow(
                  icon: tp.isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  title: 'Appearance',
                  trailing: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: vs.signalWash,
                      selectedForegroundColor: vs.signal,
                      foregroundColor: vs.slate,
                      side: BorderSide(color: vs.rule),
                      textStyle: VsType.label(vs.ink),
                    ),
                    segments: const [
                      ButtonSegment(value: false, label: Text('Mist')),
                      ButtonSegment(value: true, label: Text('Night')),
                    ],
                    selected: {tp.isDarkMode},
                    onSelectionChanged: (s) {
                      if (s.first != tp.isDarkMode) tp.toggleTheme();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          VsGroup(
            children: [
              VsRow(
                icon: Icons.delete_outline_rounded,
                title: 'Trash',
                subtitle: _trash == 0 ? 'Empty' : '$_trash ${_trash == 1 ? 'item' : 'items'} waiting',
                trailing: Icon(Icons.chevron_right_rounded, color: vs.slate),
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrashScreen()));
                  _load();
                },
              ),
              VsRow(
                icon: Icons.info_outline_rounded,
                title: 'About VoidSpace',
                trailing: Icon(Icons.chevron_right_rounded, color: vs.slate),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
              ),
            ],
          ),
          const SizedBox(height: 24),
          VsGroup(
            children: [
              VsRow(
                icon: Icons.delete_forever_outlined,
                title: 'Erase everything',
                subtitle: 'Items, files and Trash',
                color: vs.danger,
                onTap: _erase,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.picture, required this.onTap});
  final String name;
  final String? picture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final has = picture != null && File(picture!).existsSync();
    return Semantics(
      button: true,
      label: 'Change picture',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: vs.signalWash,
            image: has ? DecorationImage(image: FileImage(File(picture!)), fit: BoxFit.cover) : null,
          ),
          child: has ? null : Center(child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: VsType.day(vs.signal))),
        ),
      ),
    );
  }
}

/// Composition of the vault as one bar, with counts and size on disk.
class _Holdings extends StatelessWidget {
  const _Holdings({required this.counts, required this.total, required this.bytes});
  final Map<Kind, int> counts;
  final int total, bytes;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: vs.sheet,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: vs.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$total', style: VsType.hero(vs.ink).copyWith(fontSize: 48)),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${total == 1 ? 'thing' : 'things'} kept on this phone${bytes > 0 ? ', ${VaultStats.formatBytes(bytes)} of files' : ''}',
                    style: VsType.body(vs.slate),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: total == 0
                  ? Container(color: vs.sunk)
                  : Row(
                      children: [
                        for (final k in Kind.values)
                          if ((counts[k] ?? 0) > 0)
                            Expanded(
                              flex: counts[k]!,
                              child: Container(color: k.color(vs), margin: const EdgeInsets.only(right: 2)),
                            ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              for (final k in Kind.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: k.color(vs), borderRadius: BorderRadius.circular(3)),
                    ),
                    const SizedBox(width: 7),
                    Text('${k.plural} ${counts[k] ?? 0}', style: VsType.meta(vs.slate).copyWith(fontSize: 13)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow();

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final mm = ModelManager.instance;
    return ListenableBuilder(
      listenable: mm,
      builder: (context, _) {
        final (String sub, Widget trailing) = switch (mm.state) {
          ModelState.ready => ('Installed. Recall finds things by meaning, offline.', Icon(Icons.check_circle_rounded, color: vs.signal)),
          ModelState.downloading => (
            'Downloading, ${(mm.progress * 100).round()}%',
            VsButton(label: 'Stop', tone: VsButtonTone.plain, onPressed: mm.cancel),
          ),
          ModelState.error => (
            'Download failed: ${mm.error ?? 'unknown error'}',
            VsButton(label: 'Retry', tone: VsButtonTone.plain, onPressed: mm.download),
          ),
          ModelState.notInstalled => (
            'Not installed. Recall matches words only. 23 MB, one time.',
            VsButton(label: 'Get', tone: VsButtonTone.plain, onPressed: mm.download),
          ),
        };
        return VsRow(
          icon: Icons.blur_on_rounded,
          title: 'Smart search',
          subtitle: sub,
          trailing: trailing,
          onTap: mm.isReady ? () => _manage(context, mm) : null,
          below: mm.isDownloading
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(value: mm.progress > 0 ? mm.progress : null, minHeight: 3),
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
      builder: (ctx) {
        return VsGroup(
          children: [
            VsRow(
              icon: Icons.refresh_rounded,
              title: 'Download again',
              subtitle: 'If search by meaning seems off',
              onTap: () => Navigator.pop(ctx, 'again'),
            ),
            VsRow(
              icon: Icons.delete_outline_rounded,
              title: 'Remove the model',
              subtitle: 'Frees 23 MB; Recall matches words only',
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        );
      },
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
