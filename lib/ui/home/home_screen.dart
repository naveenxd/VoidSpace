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
import '../widgets/tactile_pressable.dart';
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                        Text('Filter by tag', style: theme.headingStyle(fontSize: 17)),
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
                    const SizedBox(height: 12),
                    if (_controller.availableTags.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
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
                            labelStyle: theme.bodyStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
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
            // Clean Editorial Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VoidSpace',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.displayStyle(fontSize: 30),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${controller.totalCount} ${controller.totalCount == 1 ? 'entry' : 'entries'}',
                            style: theme.bodyStyle(
                              fontSize: 12.5,
                              color: theme.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: controller.isGridMode
                          ? 'List view'
                          : 'Grid view',
                      onPressed: controller.toggleViewMode,
                      icon: Icon(
                        controller.isGridMode
                            ? Icons.view_agenda_outlined
                            : Icons.grid_view_rounded,
                        color: theme.textSecondary,
                        size: 20,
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
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => setState(() => _tabIndex = 2),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.borderMedium),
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
                                  style: theme.headingStyle(
                                    fontSize: 14,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              )
                            : null,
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
              // Subtle Revisit Shelf (no uppercase eyebrow)
              if (showRediscover)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                        child: Text(
                          'Revisit',
                          style: theme.headingStyle(
                            fontSize: 14,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 88,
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
                            return TactilePressable(
                              onTap: () => _openDetail(item),
                              child: Container(
                                width: 196,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.bgCard,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: theme.borderSubtle),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      item.title.isNotEmpty
                                          ? item.title
                                          : item.content,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.headingStyle(fontSize: 13.5),
                                    ),
                                    Row(
                                      children: [
                                        Icon(
                                          VoidDesign.getTypeIcon(item.type),
                                          size: 12,
                                          color: typeColor,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          VoidDesign.getTypeLabel(item.type)
                                              .toLowerCase(),
                                          style: theme.bodyStyle(
                                            fontSize: 11.5,
                                            color: theme.textTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),

              // Clean Filter Rail
              SliverToBoxAdapter(
                child: Container(
                  height: 36,
                  margin: const EdgeInsets.only(bottom: 8),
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
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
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
                                size: 13,
                                color: controller.selectedTags.isNotEmpty
                                    ? theme.saffron
                                    : theme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                controller.selectedTags.isEmpty
                                    ? 'Tags'
                                    : '${controller.selectedTags.length}',
                                style: theme.bodyStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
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

              SliverToBoxAdapter(
                child: Divider(height: 1, color: theme.borderSubtle),
              ),

              if (controller.filteredItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 0, 32, 100),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'No items match these filters',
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
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.94,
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
                  padding: const EdgeInsets.only(bottom: 96),
                  sliver: SliverList.builder(
                    itemCount: controller.filteredItems.length,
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
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: selected ? theme.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? theme.textPrimary : theme.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: theme.bodyStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? theme.bgPrimary : theme.textSecondary,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Text(
                '$count',
                style: theme.bodyStyle(
                  fontSize: 11.5,
                  color: selected
                      ? theme.bgPrimary.withValues(alpha: 0.7)
                      : theme.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
