import 'dart:convert';
import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database/void_database.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/preferences_store.dart';
import '../../data/stores/void_store.dart';
import '../../services/embedding_service.dart';
import '../../services/haptic_service.dart';
import '../../services/security_service.dart';
import '../theme/theme_provider.dart';
import '../theme/void_design.dart';
import '../theme/void_theme.dart';
import '../trash/trash_screen.dart';
import '../widgets/nothing_widgets.dart';
import '../widgets/void_dialog.dart';
import '../widgets/void_snackbar.dart';
import 'about_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onVaultChanged;

  const ProfileScreen({
    super.key,
    this.embedded = false,
    this.onVaultChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLockEnabled = false;
  bool _isRebuildingIndex = false;
  int _itemCount = 0;
  int _trashCount = 0;
  int _linkCount = 0;
  int _noteCount = 0;
  int _imageCount = 0;
  int _fileCount = 0;
  int _embeddedCount = 0;

  String _displayName = PreferencesStore.userName;
  String _systemId = PreferencesStore.userSystemId;
  String? _profilePicPath = PreferencesStore.userProfilePicture;
  bool _isEditingName = false;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final enabled = await SecurityService.isLockEnabled();
    final items = await VoidStore.all();
    final trash = await VoidStore.getTrash();

    int links = 0, notes = 0, images = 0, files = 0, embedded = 0;
    for (final item in items) {
      switch (item.type.toLowerCase()) {
        case 'link':
          links++;
          break;
        case 'note':
          notes++;
          break;
        case 'image':
          images++;
          break;
        default:
          files++;
      }
      if (item.embedding != null && item.embedding!.isNotEmpty) {
        embedded++;
      }
    }

    if (!mounted) return;
    setState(() {
      _isLockEnabled = enabled;
      _itemCount = items.length;
      _trashCount = trash.length;
      _linkCount = links;
      _noteCount = notes;
      _imageCount = images;
      _fileCount = files;
      _embeddedCount = embedded;
      _displayName = PreferencesStore.userName;
      _profilePicPath = PreferencesStore.userProfilePicture;
      _systemId = PreferencesStore.userSystemId;
      _nameController.text = _displayName;
    });
  }

  Future<void> _saveName(String val) async {
    final name = val.trim();
    if (name.isNotEmpty) {
      await PreferencesStore.setUserName(name);
      if (mounted) {
        setState(() {
          _displayName = name;
          _isEditingName = false;
        });
      }
    } else if (mounted) {
      setState(() => _isEditingName = false);
    }
  }

  Future<void> _pickAvatar() async {
    HapticService.light();
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        await PreferencesStore.setUserProfilePicture(picked.path);
        if (mounted) {
          setState(() => _profilePicPath = picked.path);
        }
      }
    } catch (_) {}
  }

  Future<void> _toggleLock(bool value) async {
    HapticService.selection();
    if (value) {
      final ok = await SecurityService.authenticate();
      if (!ok) {
        if (mounted) {
          VoidSnackBar.show(
            context,
            message: 'Authentication failed',
            isError: true,
          );
        }
        return;
      }
    }
    await SecurityService.setLockEnabled(value);
    if (mounted) {
      setState(() => _isLockEnabled = value);
      VoidSnackBar.show(
        context,
        message: value ? 'Vault lock enabled' : 'Vault lock disabled',
      );
    }
  }

  Future<void> _rebuildIndex() async {
    if (_isRebuildingIndex) return;
    setState(() => _isRebuildingIndex = true);
    HapticService.medium();

    try {
      await VoidStore.rebuildRagIndex();
      await _loadData();
      if (mounted) {
        VoidSnackBar.show(
          context,
          message: EmbeddingService.isInitialized
              ? 'Neural index is up to date'
              : 'Embedding model unavailable on this device',
          isError: !EmbeddingService.isInitialized,
        );
      }
    } finally {
      if (mounted) setState(() => _isRebuildingIndex = false);
    }
  }

  Future<void> _exportData() async {
    HapticService.light();
    try {
      final items = await VoidStore.all(includeDeleted: true);
      final payload = {
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
      };
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/voidspace_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'VoidSpace Vault Backup',
        ),
      );
    } catch (e) {
      if (mounted) {
        VoidSnackBar.show(
          context,
          message: 'Export failed: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _importData() async {
    HapticService.light();
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (file == null) return;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      final List<dynamic> list = decoded is Map
          ? (decoded['items'] as List? ?? [])
          : (decoded as List? ?? []);
      final items = list
          .whereType<Map<String, dynamic>>()
          .map(VoidItem.fromJson)
          .toList();

      if (!mounted) return;
      final confirm = await VoidDialog.show(
        context: context,
        title: 'Import ${items.length} Items?',
        message:
            'Merge ${items.length} items from this backup into your existing vault?',
        confirmText: 'Import',
        icon: Icons.download_rounded,
        isDestructive: false,
      );

      if (confirm == true) {
        int added = 0;
        for (final item in items) {
          if (!await VoidDatabase.isDuplicate(item)) {
            await VoidDatabase.insertItem(item);
            added++;
          }
        }
        await _loadData();
        widget.onVaultChanged?.call();
        if (mounted) {
          VoidSnackBar.show(
            context,
            message: 'Imported $added items',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        VoidSnackBar.show(
          context,
          message: 'Import failed: $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);

    final body = ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        widget.embedded ? 16 : 12,
        20,
        widget.embedded ? 120 : 32,
      ),
      children: [
        if (widget.embedded) ...[
          Text('Studio', style: theme.displayStyle(fontSize: 32)),
          const SizedBox(height: 16),
        ],

        // Identity Card
        NothingCard(
          showDotGrid: true,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              GestureDetector(
                onTap: _pickAvatar,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: theme.accentSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.accent, width: 1.5),
                    image: _profilePicPath != null &&
                            File(_profilePicPath!).existsSync()
                        ? DecorationImage(
                            image: FileImage(File(_profilePicPath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _profilePicPath == null
                      ? Center(
                          child: Text(
                            _displayName.isNotEmpty
                                ? _displayName[0].toUpperCase()
                                : 'V',
                            style: theme.displayStyle(
                              fontSize: 26,
                              color: theme.accent,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isEditingName)
                      TextField(
                        controller: _nameController,
                        autofocus: true,
                        onSubmitted: _saveName,
                        style: theme.headingStyle(fontSize: 17),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 6,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(Icons.check_rounded, color: theme.accent),
                            onPressed: () => _saveName(_nameController.text),
                          ),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: () => setState(() => _isEditingName = true),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                _displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.headingStyle(fontSize: 18),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: theme.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      _systemId,
                      style: theme.monoStyle(
                        fontSize: 11,
                        color: theme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Vault Breakdown Card
        NothingCard(
          showDotGrid: true,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Storage',
                    style: theme.headingStyle(
                      fontSize: 14,
                      color: theme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$_itemCount items',
                    style: theme.bodyStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: theme.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 8,
                  child: _itemCount == 0
                      ? Container(color: theme.bgSurface)
                      : Row(
                          children: [
                            if (_linkCount > 0)
                              Expanded(
                                flex: _linkCount,
                                child: Container(
                                  color: VoidDesign.getTypeColor(
                                    'link',
                                    brightness: theme.brightness,
                                  ),
                                ),
                              ),
                            if (_noteCount > 0)
                              Expanded(
                                flex: _noteCount,
                                child: Container(
                                  color: VoidDesign.getTypeColor(
                                    'note',
                                    brightness: theme.brightness,
                                  ),
                                ),
                              ),
                            if (_imageCount > 0)
                              Expanded(
                                flex: _imageCount,
                                child: Container(
                                  color: VoidDesign.getTypeColor(
                                    'image',
                                    brightness: theme.brightness,
                                  ),
                                ),
                              ),
                            if (_fileCount > 0)
                              Expanded(
                                flex: _fileCount,
                                child: Container(
                                  color: VoidDesign.getTypeColor(
                                    'file',
                                    brightness: theme.brightness,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _StatDot(
                    label: 'Links',
                    count: _linkCount,
                    color: VoidDesign.getTypeColor(
                      'link',
                      brightness: theme.brightness,
                    ),
                    theme: theme,
                  ),
                  _StatDot(
                    label: 'Notes',
                    count: _noteCount,
                    color: VoidDesign.getTypeColor(
                      'note',
                      brightness: theme.brightness,
                    ),
                    theme: theme,
                  ),
                  _StatDot(
                    label: 'Images',
                    count: _imageCount,
                    color: VoidDesign.getTypeColor(
                      'image',
                      brightness: theme.brightness,
                    ),
                    theme: theme,
                  ),
                  _StatDot(
                    label: 'Files',
                    count: _fileCount,
                    color: VoidDesign.getTypeColor(
                      'file',
                      brightness: theme.brightness,
                    ),
                    theme: theme,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Neural Index
        _SectionLabel(label: 'Security & search', theme: theme),
        const SizedBox(height: 8),
        _ActionGroup(
          theme: theme,
          children: [
            _SettingRow(
              theme: theme,
              icon: Icons.auto_awesome_rounded,
              iconColor: theme.accent,
              title: 'Neural Search Index',
              subtitle: '$_embeddedCount of $_itemCount items indexed',
              trailing: _isRebuildingIndex
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.accent,
                      ),
                    )
                  : TextButton(
                      onPressed: _rebuildIndex,
                      child: Text(
                        'Rebuild',
                        style: theme.bodyStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.accent,
                        ),
                      ),
                    ),
            ),
            Divider(height: 1, color: theme.borderSubtle),
            _SettingRow(
              theme: theme,
              icon: Icons.fingerprint_rounded,
              iconColor: theme.saffron,
              title: 'Biometric Vault Lock',
              subtitle: 'Require device unlock on launch',
              trailing: Switch(
                value: _isLockEnabled,
                activeThumbColor: theme.accent,
                onChanged: _toggleLock,
              ),
            ),
            Divider(height: 1, color: theme.borderSubtle),
            _SettingRow(
              theme: theme,
              icon: themeProvider.isDarkMode
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
              iconColor: theme.textPrimary,
              title: 'Appearance',
              subtitle: themeProvider.isDarkMode
                  ? 'Obsidian Studio (Dark)'
                  : 'Warm Paper (Light)',
              trailing: Switch(
                value: themeProvider.isDarkMode,
                activeThumbColor: theme.accent,
                onChanged: (_) {
                  HapticService.selection();
                  themeProvider.toggleTheme();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        _SectionLabel(label: 'Archive', theme: theme),
        const SizedBox(height: 8),
        _ActionGroup(
          theme: theme,
          children: [
            _SettingRow(
              theme: theme,
              icon: Icons.delete_outline_rounded,
              iconColor: theme.danger,
              title: 'Trash Bin',
              subtitle: _trashCount == 0
                  ? 'Empty'
                  : '$_trashCount recoverable ${_trashCount == 1 ? 'item' : 'items'}',
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TrashScreen()),
                );
                await _loadData();
                widget.onVaultChanged?.call();
              },
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: theme.textTertiary,
              ),
            ),
            Divider(height: 1, color: theme.borderSubtle),
            _SettingRow(
              theme: theme,
              icon: Icons.upload_file_outlined,
              iconColor: theme.accent,
              title: 'Export Backup (JSON)',
              subtitle: 'Share or archive your entire vault',
              onTap: _exportData,
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: theme.textTertiary,
              ),
            ),
            Divider(height: 1, color: theme.borderSubtle),
            _SettingRow(
              theme: theme,
              icon: Icons.download_outlined,
              iconColor: theme.saffron,
              title: 'Import Backup (JSON)',
              subtitle: 'Restore items from a VoidSpace export',
              onTap: _importData,
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: theme.textTertiary,
              ),
            ),
            Divider(height: 1, color: theme.borderSubtle),
            _SettingRow(
              theme: theme,
              icon: Icons.info_outline_rounded,
              iconColor: theme.textSecondary,
              title: 'About VoidSpace',
              subtitle: 'Architecture & version colophon',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: theme.textTertiary,
              ),
            ),
          ],
        ),
      ],
    );

    if (widget.embedded) {
      return SafeArea(bottom: false, child: body);
    }

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            if (!widget.embedded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    NothingCircleButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 14),
                    NothingDotMatrixText(
                      'STUDIO',
                      dotSize: 2.2,
                      dotSpacing: 0.8,
                      charSpacing: 3.5,
                      color: theme.textPrimary,
                    ),
                  ],
                ),
              ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _StatDot extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final VoidTheme theme;

  const _StatDot({
    required this.label,
    required this.count,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ($count)',
          style: theme.bodyStyle(fontSize: 12.5, color: theme.textSecondary),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final VoidTheme theme;

  const _SectionLabel({required this.label, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: theme.headingStyle(
          fontSize: 14,
          color: theme.textSecondary,
        ),
      ),
    );
  }
}

class _ActionGroup extends StatelessWidget {
  final VoidTheme theme;
  final List<Widget> children;

  const _ActionGroup({required this.theme, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.borderSubtle),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final VoidTheme theme;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _SettingRow({
    required this.theme,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.headingStyle(fontSize: 14.5)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.bodyStyle(
                      fontSize: 12.5,
                      color: theme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}
