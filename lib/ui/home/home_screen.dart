import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../../services/rag_service.dart';
import '../detail/item_detail_screen.dart';
import '../profile/profile_screen.dart';
import '../theme/theme_provider.dart';
import '../theme/void_theme.dart';
import '../widgets/spatial_backdrop.dart';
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
      backgroundColor: theme.bgElevated,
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
                        Text('Filter by tag', style: theme.headingStyle(fontSize: 18)),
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
              body: SpatialBackdrop(
                child: Stack(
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

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: theme.accent,
        onRefresh: controller.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Top Utility Row
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _tabIndex = 2),
                      child: Container(
                        width: 36,
                        height: 36,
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
                                  style: theme.headingStyle(
                                    fontSize: 15,
                                    color: theme.accent,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'VoidSpace',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.displayStyle(fontSize: 25),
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
              // Asymmetric Top Bento Hero Row (Vault Pulse + Revisit Tile)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 6,
                          child: SpatialBentoSurface(
                            padding: const EdgeInsets.all(16),
                            glowColor: theme.accent,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: RagService.isInitialized
                                            ? theme.accent
                                            : theme.saffron,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        RagService.isInitialized
                                            ? 'Neural ready'
                                            : 'Local vault',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.monoStyle(
                                          fontSize: 10.5,
                                          color: theme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  '${controller.totalCount}',
                                  style: theme.displayStyle(fontSize: 34),
                                ),
                                Text(
                                  controller.totalCount == 1
                                      ? 'saved item'
                                      : 'saved items',
                                  style: theme.bodyStyle(
                                    fontSize: 12.5,
                                    color: theme.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (rediscover.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 5,
                            child: TactilePressable(
                              onTap: () => _openDetail(rediscover.first),
                              child: SpatialBentoSurface(
                                padding: const EdgeInsets.all(16),
                                glowColor: theme.accentSecondary,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.history_rounded,
                                          size: 14,
                                          color: theme.accentSecondary,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'Revisit',
                                          style: theme.monoStyle(
                                            fontSize: 10.5,
                                            color: theme.accentSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      rediscover.first.title.isNotEmpty
                                          ? rediscover.first.title
                                          : rediscover.first.content,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.headingStyle(fontSize: 13.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Spatial Filter Pills
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 36,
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

              const SliverToBoxAdapter(child: SizedBox(height: 14)),

              if (controller.filteredItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 0, 32, 110),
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
              else ...[
                // Featured wide bento item when there are multiple items
                if (controller.filteredItems.length > 1)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: VaultItemCard(
                        item: controller.filteredItems.first,
                        featured: true,
                        isSelected: controller.selectedIds
                            .contains(controller.filteredItems.first.id),
                        isSelectionMode: controller.isSelectionMode,
                        onTap: () => controller.isSelectionMode
                            ? controller.toggleSelection(
                                controller.filteredItems.first.id)
                            : _openDetail(controller.filteredItems.first),
                        onLongPress: () => controller.toggleSelection(
                            controller.filteredItems.first.id),
                      ),
                    ),
                  ),

                // Asymmetric 2-Column Bento Masonry Grid
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                  sliver: SliverMasonryGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childCount: controller.filteredItems.length > 1
                        ? controller.filteredItems.length - 1
                        : controller.filteredItems.length,
                    itemBuilder: (context, index) {
                      final itemIndex = controller.filteredItems.length > 1
                          ? index + 1
                          : index;
                      final item = controller.filteredItems[itemIndex];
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
          color: selected ? theme.accent : theme.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? theme.accent : theme.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: theme.bodyStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? (theme.isDark ? Colors.black : Colors.white)
                    : theme.textSecondary,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Text(
                '$count',
                style: theme.monoStyle(
                  fontSize: 10.5,
                  color: selected
                      ? (theme.isDark
                          ? Colors.black.withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.85))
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
