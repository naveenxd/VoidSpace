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
import '../theme/void_theme.dart';
import '../trash/trash_screen.dart';
import '../widgets/nothing_widgets.dart';
import '../widgets/tactile_pressable.dart';
import '../widgets/void_dialog.dart';
import '../widgets/void_snackbar.dart';
import 'about_screen.dart';

/// Studio screen following nothing-design-skill Section 4 (full-width 1px divider rows).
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
              ? 'Neural index updated'
              : 'Embedding model unavailable',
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
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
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
        title: 'IMPORT ${items.length} ITEMS?',
        message:
            'Merge ${items.length} items from this backup into your existing vault?',
        confirmText: 'IMPORT',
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
          VoidSnackBar.show(context, message: 'Imported $added items');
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
        16,
        widget.embedded ? 16 : 8,
        16,
        widget.embedded ? 100 : 32,
      ),
      children: [
        // Unboxed Identity Header
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: _pickAvatar,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: theme.bgCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.borderMedium, width: 1.5),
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
                              fontSize: 28,
                              color: theme.textPrimary,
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
                        style: theme.headingStyle(fontSize: 18),
                        decoration: InputDecoration(
                          isDense: true,
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: theme.borderMedium),
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: theme.textPrimary),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              Icons.check_rounded,
                              color: theme.textPrimary,
                            ),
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
                              size: 14,
                              color: theme.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      _systemId,
                      style: theme.monoStyle(
                        fontSize: 10.5,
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

        // Storage & Neural Index Readout (Unboxed hero + Segmented Bar)
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            NothingDotMatrixText(
              _itemCount.toString().padLeft(2, '0'),
              dotSize: 3.4,
              dotSpacing: 1.1,
              charSpacing: 4.5,
              color: theme.textPrimary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'INDEXED $_embeddedCount / $_itemCount',
                textAlign: TextAlign.right,
                style: theme.monoStyle(
                  fontSize: 10.5,
                  color: theme.textTertiary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        NothingSegmentedBar(
          progress: _itemCount == 0 ? 0 : (_embeddedCount / _itemCount),
          segments: 24,
          height: 8,
          fillColor: theme.textPrimary,
        ),
        const SizedBox(height: 12),
        Text(
          'LINKS $_linkCount  ·  NOTES $_noteCount  ·  IMAGES $_imageCount  ·  FILES $_fileCount',
          style: theme.monoStyle(
            fontSize: 10,
            color: theme.textMuted,
          ),
        ),

        const SizedBox(height: 32),

        // Full-width 1px Divider List Rows per components.md Section 4
        Text(
          'SYSTEM',
          style: theme.monoStyle(fontSize: 10.5, color: theme.textMuted),
        ),
        const SizedBox(height: 8),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'NEURAL INDEX',
          trailing: _isRebuildingIndex
              ? Text(
                  '[REBUILDING...]',
                  style: theme.monoStyle(
                    fontSize: 11,
                    color: theme.textTertiary,
                  ),
                )
              : GestureDetector(
                  onTap: _rebuildIndex,
                  child: Text(
                    'REBUILD',
                    style: theme.monoStyle(
                      fontSize: 11,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
        ),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'BIOMETRIC LOCK',
          trailing: _MechanicalSwitch(
            value: _isLockEnabled,
            theme: theme,
            onChanged: _toggleLock,
          ),
        ),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'DARK MODE',
          trailing: _MechanicalSwitch(
            value: themeProvider.isDarkMode,
            theme: theme,
            onChanged: (_) {
              HapticService.selection();
              themeProvider.toggleTheme();
            },
          ),
        ),
        Divider(height: 1, color: theme.borderSubtle),

        const SizedBox(height: 32),
        Text(
          'ARCHIVE',
          style: theme.monoStyle(fontSize: 10.5, color: theme.textMuted),
        ),
        const SizedBox(height: 8),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'TRASH BIN',
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrashScreen()),
            );
            await _loadData();
            widget.onVaultChanged?.call();
          },
          trailing: Text(
            '$_trashCount >',
            style: theme.monoStyle(
              fontSize: 11.5,
              color: theme.textSecondary,
            ),
          ),
        ),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'EXPORT BACKUP',
          onTap: _exportData,
          trailing: Text(
            'JSON >',
            style: theme.monoStyle(
              fontSize: 11,
              color: theme.textSecondary,
            ),
          ),
        ),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'IMPORT BACKUP',
          onTap: _importData,
          trailing: Text(
            'JSON >',
            style: theme.monoStyle(
              fontSize: 11,
              color: theme.textSecondary,
            ),
          ),
        ),
        Divider(height: 1, color: theme.borderSubtle),
        _DividerRow(
          theme: theme,
          label: 'ABOUT VOIDSPACE',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AboutScreen()),
          ),
          trailing: Text(
            'V1.1.0 >',
            style: theme.monoStyle(
              fontSize: 11,
              color: theme.textSecondary,
            ),
          ),
        ),
        Divider(height: 1, color: theme.borderSubtle),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  NothingCircleButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    size: 46,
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

class _DividerRow extends StatelessWidget {
  final VoidTheme theme;
  final String label;
  final Widget trailing;
  final VoidCallback? onTap;

  const _DividerRow({
    required this.theme,
    required this.label,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.monoStyle(
                fontSize: 11.5,
                color: theme.textTertiary,
              ),
            ),
          ),
          trailing,
        ],
      ),
    );

    return onTap != null
        ? TactilePressable(onTap: onTap, child: row)
        : row;
  }
}

/// Mechanical toggle per nothing-design-skill components.md Section 10.
class _MechanicalSwitch extends StatelessWidget {
  final bool value;
  final VoidTheme theme;
  final ValueChanged<bool> onChanged;

  const _MechanicalSwitch({
    required this.value,
    required this.theme,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 26,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: value ? theme.textPrimary : Colors.transparent,
          border: Border.all(
            color: value ? theme.textPrimary : theme.borderMedium,
            width: 1.2,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: const Cubic(0.25, 0.1, 0.25, 1.0),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? theme.bgPrimary : theme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
