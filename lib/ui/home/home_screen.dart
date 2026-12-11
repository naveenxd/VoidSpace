import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../detail/item_detail_screen.dart';
import '../profile/profile_screen.dart';
import '../theme/theme_provider.dart';
import '../theme/void_design.dart';
import '../theme/void_theme.dart';
import 'components/search_studio_view.dart';
import 'components/studio_dock.dart';
import 'components/vault_item_card.dart';
import 'controllers/home_controller.dart';
import 'empty_state.dart';
import 'manual_entry_overlay.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late HomeController _controller;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = HomeController();
    _searchCtrl.addListener(() {
      _controller.applyFilters(_searchCtrl.text);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refresh();
      _searchFocusNode.unfocus();
    }
  }

  void _openCaptureSheet([CaptureMode mode = CaptureMode.note]) {
    HapticService.light();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ManualEntryOverlay(
        initialMode: mode,
        onSave: () => _controller.refresh(),
      ),
    );
  }

  void _openTagFilterSheet(VoidTheme theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Filter by Tag', style: theme.headingStyle(fontSize: 18)),
                        const Spacer(),
                        if (_controller.selectedTags.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              _controller.clearTagFilters();
                              setSheetState(() {});
                            },
                            child: Text(
                              'Clear',
                              style: theme.bodyStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: theme.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_controller.availableTags.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No tags in your vault yet.',
                          style: theme.bodyStyle(fontSize: 14),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _controller.availableTags.map((tag) {
                          final active =
                              _controller.selectedTags.contains(tag);
                          return FilterChip(
                            label: Text('#$tag'),
                            selected: active,
                            selectedColor: theme.accentSoft,
                            checkmarkColor: theme.accent,
                            labelStyle: theme.monoStyle(
                              fontSize: 12,
                              color: active ? theme.accent : theme.textSecondary,
                            ),
                            backgroundColor: theme.bgSurface,
                            side: BorderSide(
                              color: active ? theme.accent : theme.borderSubtle,
                            ),
                            onSelected: (_) {
                              _controller.toggleTag(tag);
                              setSheetState(() {});
                            },
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return ChangeNotifierProvider.value(
      value: _controller,
      child: Consumer<HomeController>(
        builder: (context, controller, _) {
          return PopScope(
            canPop: !controller.isSelectionMode && _tabIndex == 0,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (controller.isSelectionMode) {
                controller.clearSelection();
              } else if (_tabIndex != 0) {
                setState(() => _tabIndex = 0);
              }
            },
            child: Scaffold(
              backgroundColor: theme.bgPrimary,
              resizeToAvoidBottomInset: false,
              body: Stack(
                children: [
                  IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildVaultTab(context, theme, controller),
                      SearchStudioView(
                        controller: controller,
                        searchController: _searchCtrl,
                        searchFocusNode: _searchFocusNode,
                      ),
                      ProfileScreen(
                        embedded: true,
                        onVaultChanged: () => controller.refresh(),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: controller.isSelectionMode
                        ? SelectionActionBar(
                            count: controller.selectedCount,
                            onDelete: () => controller.deleteSelected(context),
                            onCancel: controller.clearSelection,
                          )
                        : StudioDock(
                            currentIndex: _tabIndex,
                            onTabSelected: (index) {
                              HapticService.selection();
                              setState(() => _tabIndex = index);
                            },
                            onCaptureTap: () => _openCaptureSheet(),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVaultTab(
    BuildContext context,
    VoidTheme theme,
    HomeController controller,
  ) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final userName = PreferencesStore.userName;
    final avatarPath = PreferencesStore.userProfilePicture;
    final counts = controller.typeCounts;
    final rediscover = controller.rediscoverItems;
    final showRediscover = rediscover.isNotEmpty &&
        controller.selectedType == 'all' &&
        controller.selectedTags.isEmpty &&
        controller.currentQuery.isEmpty;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: theme.accent,
        onRefresh: controller.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Editorial Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _tabIndex = 2),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: theme.accentSoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.accent.withValues(alpha: 0.45),
                          ),
                          image: avatarPath != null &&
                                  File(avatarPath).existsSync()
                              ? DecorationImage(
                                  image: FileImage(File(avatarPath)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: avatarPath == null
                            ? Center(
                                child: Text(
                                  userName.isNotEmpty
                                      ? userName[0].toUpperCase()
                                      : 'V',
                                  style: theme.displayStyle(
                                    fontSize: 20,
                                    color: theme.accent,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VoidSpace',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.displayStyle(fontSize: 26),
                          ),
                          Text(
                            '${controller.totalCount} ${controller.totalCount == 1 ? 'item' : 'items'} in vault',
                            style: theme.monoStyle(
                              fontSize: 10.5,
                              color: theme.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: controller.isGridMode
                          ? 'Stream view'
                          : 'Grid view',
                      onPressed: controller.toggleViewMode,
                      icon: Icon(
                        controller.isGridMode
                            ? Icons.view_agenda_outlined
                            : Icons.grid_view_rounded,
                        color: theme.textSecondary,
                        size: 21,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Toggle theme',
                      onPressed: () {
                        HapticService.selection();
                        themeProvider.toggleTheme();
                      },
                      icon: Icon(
                        themeProvider.isDarkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        color: theme.textSecondary,
                        size: 21,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (controller.loading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (controller.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  onAddNote: () => _openCaptureSheet(CaptureMode.note),
                  onAddLink: () => _openCaptureSheet(CaptureMode.link),
                  onAddMedia: () => _openCaptureSheet(CaptureMode.media),
                ),
              )
            else ...[
              // Rediscover Horizontal Strip
              if (showRediscover)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                        child: Row(
                          children: [
                            Icon(
                              Icons.history_edu_rounded,
                              size: 14,
                              color: theme.saffron,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'REDISCOVER FROM ARCHIVE',
                              style: theme.monoStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: theme.saffron,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 112,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: rediscover.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, idx) {
                            final item = rediscover[idx];
                            final typeColor = VoidDesign.getTypeColor(
                              item.type,
                              brightness: theme.brightness,
                            );
                            return GestureDetector(
                              onTap: () => _openDetail(item),
                              child: Container(
                                width: 210,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: theme.bgCard,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: theme.borderSubtle),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          VoidDesign.getTypeIcon(item.type),
                                          size: 13,
                                          color: typeColor,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          VoidDesign.getTypeLabel(item.type),
                                          style: theme.monoStyle(
                                            fontSize: 9.5,
                                            color: typeColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      item.title.isNotEmpty
                                          ? item.title
                                          : item.content,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.headingStyle(fontSize: 13.5),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),

              // Type Filter Rail + Tag Filter trigger
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      _FilterPill(
                        label: 'All',
                        count: counts['all'] ?? 0,
                        selected: controller.selectedType == 'all',
                        theme: theme,
                        onTap: () => controller.setSelectedType('all'),
                      ),
                      _FilterPill(
                        label: 'Links',
                        count: counts['link'] ?? 0,
                        selected: controller.selectedType == 'link',
                        theme: theme,
                        onTap: () => controller.setSelectedType('link'),
                      ),
                      _FilterPill(
                        label: 'Notes',
                        count: counts['note'] ?? 0,
                        selected: controller.selectedType == 'note',
                        theme: theme,
                        onTap: () => controller.setSelectedType('note'),
                      ),
                      _FilterPill(
                        label: 'Images',
                        count: counts['image'] ?? 0,
                        selected: controller.selectedType == 'image',
                        theme: theme,
                        onTap: () => controller.setSelectedType('image'),
                      ),
                      _FilterPill(
                        label: 'Files',
                        count: counts['file'] ?? 0,
                        selected: controller.selectedType == 'file',
                        theme: theme,
                        onTap: () => controller.setSelectedType('file'),
                      ),
                      GestureDetector(
                        onTap: () => _openTagFilterSheet(theme),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: controller.selectedTags.isNotEmpty
                                ? theme.saffronSoft
                                : theme.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: controller.selectedTags.isNotEmpty
                                  ? theme.saffron
                                  : theme.borderSubtle,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.tag_rounded,
                                size: 14,
                                color: controller.selectedTags.isNotEmpty
                                    ? theme.saffron
                                    : theme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                controller.selectedTags.isEmpty
                                    ? 'Tags'
                                    : 'Tags (${controller.selectedTags.length})',
                                style: theme.bodyStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: controller.selectedTags.isNotEmpty
                                      ? theme.saffron
                                      : theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 14)),

              if (controller.filteredItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 0, 32, 120),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.filter_list_off_rounded,
                            size: 38,
                            color: theme.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Nothing matches these filters',
                            style: theme.headingStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              controller.setSelectedType('all');
                              controller.clearTagFilters();
                            },
                            child: Text(
                              'Reset filters',
                              style: theme.bodyStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: theme.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (controller.isGridMode)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: controller.filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = controller.filteredItems[index];
                      final selected = controller.selectedIds.contains(item.id);
                      return VaultCompactCard(
                        item: item,
                        isSelected: selected,
                        isSelectionMode: controller.isSelectionMode,
                        onTap: () => controller.isSelectionMode
                            ? controller.toggleSelection(item.id)
                            : _openDetail(item),
                        onLongPress: () => controller.toggleSelection(item.id),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  sliver: SliverList.separated(
                    itemCount: controller.filteredItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = controller.filteredItems[index];
                      final selected = controller.selectedIds.contains(item.id);
                      return VaultItemCard(
                        item: item,
                        isSelected: selected,
                        isSelectionMode: controller.isSelectionMode,
                        onTap: () => controller.isSelectionMode
                            ? controller.toggleSelection(item.id)
                            : _openDetail(item),
                        onLongPress: () => controller.toggleSelection(item.id),
                      );
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openDetail(VoidItem item) async {
    HapticService.light();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
    );
    _controller.refresh();
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? theme.accent : theme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? theme.accent : theme.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: theme.bodyStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected
                    ? (theme.isDark ? Colors.black : Colors.white)
                    : theme.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? (theme.isDark
                        ? Colors.black.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.85))
                    : theme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
