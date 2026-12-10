// lib/ui/profile/profile_screen.dart
// Main profile screen with extracted component imports

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

// import 'about_screen.dart';
import '../../data/stores/void_store.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/security_service.dart';
import '../../services/backup_service.dart';
import '../../services/haptic_service.dart';
import '../../app/feature_flags.dart';
import '../theme/void_design.dart';
import '../theme/void_theme.dart';
import '../theme/theme_provider.dart';

// Extracted components
import 'components/profile_tiles.dart';
import 'components/model_tile.dart';
import 'components/import_sheet.dart';
import 'components/vault_stats_section.dart';
import '../../services/vault_stats.dart';
import '../widgets/glass_card.dart';
import '../painters/custom_painters.dart';
import '../widgets/void_snackbar.dart';
import '../widgets/void_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  bool _isLockEnabled = false;
  VaultStats _stats = VaultStats.empty;
  
  String _displayName = PreferencesStore.userName;
  String _systemId = PreferencesStore.userSystemId;
  String? _profilePicPath = PreferencesStore.userProfilePicture;
  bool _isEditingName = false;
  final TextEditingController _nameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  late AnimationController _dataStreamController;
  late AnimationController _statsAnimController;

  @override
  void initState() {
    super.initState();
    _dataStreamController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _statsAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _loadData();
  }

  @override
  void dispose() {
    _dataStreamController.dispose();
    _statsAnimController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName(String val) async {
    final name = val.trim();
    if (name.isNotEmpty) {
      await PreferencesStore.setUserName(name);
      setState(() {
        _displayName = name;
        _isEditingName = false;
      });
    } else {
      setState(() => _isEditingName = false);
    }
  }

  Future<void> _loadData() async {
    final enabled = await SecurityService.isLockEnabled();
    final items = await VoidStore.all();
    final stats = await VaultStats.compute(items);

    if (!mounted) return;
    setState(() {
      _isLockEnabled = enabled;
      _stats = stats;
      _displayName = PreferencesStore.userName;
      _profilePicPath = PreferencesStore.userProfilePicture;
      _systemId = PreferencesStore.userSystemId;
      _nameController.text = _displayName;
    });

    _statsAnimController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    final theme = VoidTheme.of(context);
    return Scaffold(
      backgroundColor: theme.bgPrimary,
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _dataStreamController,
            builder: (context, child) {
              return CustomPaint(
                painter: DataStreamPainter(_dataStreamController.value),
                size: Size.infinite,
              );
            },
          ),

          // 2. Main Content with scroll
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  VoidDesign.pageHorizontal,
                  statusBarHeight + VoidDesign.spaceMD,
                  VoidDesign.pageHorizontal,
                  VoidDesign.space3XL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, theme),
                  const SizedBox(height: 24),
                  _buildSectionTitle("ACCOUNT", theme),
                  const SizedBox(height: 12),
                  _buildAccountSection(theme),
                  const SizedBox(height: 32),
                  _buildSectionTitle("VAULT METRICS", theme),
                  const SizedBox(height: 12),
                  VaultStatsSection(stats: _stats, dataStream: _dataStreamController, statsAnim: _statsAnimController),
                  const SizedBox(height: 32),
                  _buildSectionTitle("SECURITY", theme),
                  const SizedBox(height: 12),
                  _buildSecuritySection(theme),
                  if (isAiEnabled) ...[
                    const SizedBox(height: 28),
                    _buildSectionTitle("AI SETTINGS", theme),
                    const SizedBox(height: 12),
                    _buildAISettingsSection(theme),
                  ],
                  const SizedBox(height: 28),
                  _buildSectionTitle("DATA", theme),
                  const SizedBox(height: 12),
                  _buildDataSection(theme),
                  const SizedBox(height: 28),
                  _buildSectionTitle("DANGER ZONE", theme),
                  const SizedBox(height: 12),
                  _buildDangerSection(theme),
                  /*
                  const SizedBox(height: 32),
                  _buildSectionTitle("SYSTEM", theme),
                  const SizedBox(height: 12),
                  _buildAboutSection(theme),
                  */
                  const SizedBox(height: 48),
                  _buildVersionFooter(theme),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, VoidTheme theme) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.textPrimary.withValues(alpha: 0.05),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 16,
          color: theme.textSecondary,
        ),
      ),
    );
  }

  Widget _buildAccountSection(VoidTheme theme) {
    return GlassCard(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Hero(
                  tag: 'profile_icon_hero',
                  child: GestureDetector(
                    onTap: () async {
                      HapticService.light();
                      final image = await _picker.pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        await PreferencesStore.setUserProfilePicture(image.path);
                        setState(() => _profilePicPath = image.path);
                      }
                    },
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.textPrimary.withValues(alpha: 0.1),
                        border: Border.all(color: theme.textPrimary.withValues(alpha: 0.1)),
                        image: (_profilePicPath != null && File(_profilePicPath!).existsSync())
                            ? DecorationImage(
                                image: FileImage(File(_profilePicPath!)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: (_profilePicPath == null || !File(_profilePicPath!).existsSync()) 
                          ? Icon(Icons.person_rounded, size: 32, color: theme.textSecondary) 
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (_isEditingName) ... [
                            Expanded(
                              child: TextField(
                                controller: _nameController,
                                autofocus: true,
                                style: GoogleFonts.ibmPlexSans(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: theme.textPrimary,
                                ),
                                onSubmitted: _saveName,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.check, size: 18, color: theme.textPrimary),
                              onPressed: () => _saveName(_nameController.text),
                            ),
                          ] else 
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isEditingName = true),
                                child: Text(
                                  _displayName,
                                  style: GoogleFonts.ibmPlexSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (!_isEditingName) ...[
                        const SizedBox(height: 4),
                        Text(
                          _systemId,
                          style: GoogleFonts.ibmPlexMono(
                            fontSize: 10,
                            color: theme.textTertiary,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: theme.textPrimary.withValues(alpha: 0.05), height: 1),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return ToggleTile(
                icon: themeProvider.isDarkMode 
                    ? Icons.dark_mode_rounded 
                    : Icons.light_mode_rounded,
                iconColor: themeProvider.isDarkMode ? Colors.purpleAccent : Colors.orangeAccent,
                title: 'Dark Mode',
                value: themeProvider.isDarkMode,
                onChanged: (val) {
                  HapticService.selection();
                  themeProvider.toggleTheme();
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSecuritySection(VoidTheme theme) {
    return GlassCard(
      child: ToggleTile(
        icon: Icons.lock_outline_rounded,
        iconColor: Colors.cyanAccent,
        title: 'Vault Lock',
        value: _isLockEnabled,
        onChanged: (val) async {
          HapticService.selection();
          final auth = await SecurityService.authenticate();
          if (!auth) return;
          if (val) {
            await SecurityService.setLockEnabled(true);
          } else {
            await SecurityService.setLockEnabled(false);
          }
          setState(() => _isLockEnabled = val);
        },
      ),
    );
  }

  Widget _buildAISettingsSection(VoidTheme theme) {
    return GlassCard(
      child: Column(
        children: [
          ToggleTile(
            icon: Icons.auto_awesome,
            title: 'AI tags & summaries',
            subtitle: 'Sends saved content to Cloudflare Workers AI. Off = fully offline.',
            value: PreferencesStore.aiAnalysisEnabled,
            onChanged: (val) async {
              HapticService.selection();
              await PreferencesStore.setAiAnalysisEnabled(val);
              if (mounted) setState(() {});
            },
          ),
          Divider(color: theme.textPrimary.withValues(alpha: 0.05), height: 1),
          const ModelTile(),
        ],
      ),
    );
  }

  Widget _buildDataSection(VoidTheme theme) {
    return GlassCard(
      child: Column(
        children: [
          ActionTile(
            icon: Icons.upload_rounded,
            title: 'Export Vault',
            subtitle: 'Save fragments to file',
            onTap: _exportData,
          ),
          Divider(color: theme.textPrimary.withValues(alpha: 0.05), height: 1),
          ActionTile(
            icon: Icons.download_rounded,
            title: 'Import Vault',
            subtitle: 'Restore from backup',
            onTap: _importData,
          ),
        ],
      ),
    );
  }

  Future<void> _exportData() async {
    HapticService.light();
    try {
      final allItems = await VoidStore.all(includeDeleted: true);

      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        final file = await BackupService.createBackupFile(allItems, await getTemporaryDirectory());
        final xFile = XFile(file.path, mimeType: 'application/zip');
        final result = await SharePlus.instance.share(ShareParams(files: [xFile], text: 'VoidSpace Vault Backup'));

        if (result.status == ShareResultStatus.success && mounted) {
          VoidSnackBar.show(
            context,
            message: 'Vault exported (${allItems.length} items, attachments included)',
            icon: Icons.check_circle_outline,
          );
        }
      } else {
        final now = DateTime.now();
        final nameStr = 'voidspace_backup_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.zip';
        final location = await getSaveLocation(suggestedName: nameStr);
        if (location != null) {
          await File(location.path).writeAsBytes(BackupService.encode(allItems));
          if (mounted) {
            VoidSnackBar.show(
              context,
              message: 'Vault exported to ${location.path.split('/').last}',
              icon: Icons.check_circle_outline,
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        VoidSnackBar.show(
          context,
          message: 'Failed to export vault: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _importData() async {
    HapticService.light();
    const XTypeGroup backupTypeGroup = XTypeGroup(
      label: 'VoidSpace backup',
      extensions: ['zip', 'json'],
    );
    try {
      final file = await openFile(acceptedTypeGroups: [backupTypeGroup]);
      if (file != null) {
        final mediaDir = Directory('${(await getApplicationDocumentsDirectory()).path}/imported_media');
        final importedItems = await BackupService.decode(await file.readAsBytes(), mediaDir);

        if (mounted) {
          ImportSheet.show(context, importedItems, onChanged: _loadData);
        }
      }
    } catch (e) {
      if (mounted) {
        VoidSnackBar.show(
          context,
          message: 'Invalid backup file',
          isError: true,
        );
      }
    }
  }

  Future<void> _purgeVault() async {
    HapticService.heavy();
    final confirm = await VoidDialog.show(
      context: context,
      title: 'PURGE VAULT?',
      message: 'This permanently deletes every item and its attachments. '
          'Export a backup first if you might want them back. This cannot be undone.',
      confirmText: 'ERASE EVERYTHING',
      icon: Icons.delete_forever_rounded,
    );
    if (confirm != true) return;
    final removed = await VoidStore.purgeAll();
    if (!mounted) return;
    VoidSnackBar.show(context, message: 'Vault purged ($removed items erased).', icon: Icons.delete_forever_rounded);
    _loadData();
  }

  Widget _buildDangerSection(VoidTheme theme) {
    return GlassCard(
      borderColor: Colors.redAccent.withValues(alpha: 0.2),
      child: ActionTile(
        icon: Icons.delete_forever_rounded,
        iconColor: Colors.redAccent,
        title: 'Purge Vault',
        subtitle: 'Permanently erase all data',
        onTap: _purgeVault,
      ),
    );
  }

/*
  Widget _buildAboutSection(VoidTheme theme) {
    return GlassCard(
      child: ActionTile(
        icon: Icons.info_outline_rounded,
        title: 'About Void',
        subtitle: 'System info and developer',
        onTap: () {
          HapticService.light();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AboutScreen()),
          );
        },
      ),
    );
  }
*/

  Widget _buildSectionTitle(String title, VoidTheme theme) {
    return Padding(
      padding: const EdgeInsets.only(left: VoidDesign.spaceXS),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: theme.textTertiary,
              borderRadius: BorderRadius.circular(VoidDesign.spaceXS),
            ),
          ),
          const SizedBox(width: VoidDesign.spaceMD),
          Text(
            title,
            style: GoogleFonts.ibmPlexMono(
              fontSize: 11,
              letterSpacing: 3,
              color: theme.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVersionFooter(VoidTheme theme) {
    return Center(
      child: Text(
        'void v1.0.0',
        style: GoogleFonts.ibmPlexMono(
          fontSize: 10,
          color: theme.textPrimary.withValues(alpha: 0.1),
          letterSpacing: 2,
        ),
      ),
    );
  }
}