import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import '../../app/feature_flags.dart';
import '../../data/models/void_item.dart';
import '../../services/haptic_service.dart';
import '../../services/rag_service.dart';
import '../detail/item_detail_screen.dart';
import '../profile/profile_screen.dart';
import '../theme/theme_provider.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = HomeController();
    _searchCtrl.addListener(() {
      _controller.applyFilters(_searchCtrl.text);
      if (mounted) setState(() {});
    });
    _searchFocusNode.addListener(() {
      if (mounted) setState(() {});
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'TAGS',
                          style: theme.monoStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (_controller.selectedTags.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              _controller.clearTagFilters();
                              setSheetState(() {});
                            },
                            child: Text(
                              'CLEAR',
                              style: theme.monoStyle(
                                fontSize: 11,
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
                          'No tags saved yet.',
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
                            selectedColor: theme.textPrimary,
                            checkmarkColor: theme.bgPrimary,
                            labelStyle: theme.monoStyle(
                              fontSize: 11.5,
                              color: active
                                  ? theme.bgPrimary
                                  : theme.textSecondary,
                            ),
                            backgroundColor: theme.bgSurface,
                            side: BorderSide(
                              color: active
                                  ? theme.textPrimary
                                  : theme.borderSubtle,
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
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isSemanticReady = isAiEnabled && RagService.isInitialized;

    return ChangeNotifierProvider.value(
      value: _controller,
      child: Consumer<HomeController>(
        builder: (context, controller, _) {
          final counts = controller.typeCounts;

          return PopScope(
            canPop: !controller.isSelectionMode && _searchCtrl.text.isEmpty,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (controller.isSelectionMode) {
                controller.clearSelection();
              } else if (_searchCtrl.text.isNotEmpty) {
                _searchCtrl.clear();
                _searchFocusNode.unfocus();
              }
            },
            child: Scaffold(
              backgroundColor: theme.bgPrimary,
              resizeToAvoidBottomInset: false,
              body: Stack(
                children: [
                  SafeArea(
                    bottom: false,
                    child: RefreshIndicator(
                      color: theme.accent,
                      onRefresh: controller.refresh,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          // Minimalist Nothing OS Header
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: theme.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: NothingDotMatrixText(
                                        'VOIDSPACE',
                                        dotSize: 2.2,
                                        dotSpacing: 0.8,
                                        charSpacing: 3.5,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  NothingCircleButton(
                                    icon: themeProvider.isDarkMode
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                    tooltip: 'Toggle theme',
                                    onTap: () {
                                      HapticService.selection();
                                      themeProvider.toggleTheme();
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  NothingCircleButton(
                                    icon: Icons.tune_rounded,
                                    tooltip: 'Studio',
                                    onTap: () async {
                                      HapticService.light();
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const ProfileScreen(),
                                        ),
                                      );
                                      controller.refresh();
                                    },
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
                                onAddNote: () =>
                                    _openCaptureSheet(CaptureMode.note),
                                onAddLink: () =>
                                    _openCaptureSheet(CaptureMode.link),
                                onAddMedia: () =>
                                    _openCaptureSheet(CaptureMode.media),
                              ),
                            )
                          else ...[
                            // Nothing OS Essential Widget Strip (Dot-Grid + Dot-Matrix Counter + Revisit)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: NothingCard(
                                          showDotGrid: true,
                                          padding: const EdgeInsets.all(14),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    width: 6,
                                                    height: 6,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: isSemanticReady
                                                          ? theme.accent
                                                          : theme.textTertiary,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    isSemanticReady
                                                        ? 'NEURAL'
                                                        : 'LOCAL',
                                                    style: theme.monoStyle(
                                                      fontSize: 9.5,
                                                      color: theme.textTertiary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 10),
                                              NothingDotMatrixText(
                                                controller.totalCount
                                                    .toString()
                                                    .padLeft(2, '0'),
                                                dotSize: 3.0,
                                                dotSpacing: 1.0,
                                                charSpacing: 4.0,
                                                color: theme.textPrimary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (controller.rediscoverItems.isNotEmpty) ...[
                                        const SizedBox(width: 10),
                                        Expanded(
                                          flex: 7,
                                          child: GestureDetector(
                                            onTap: () => _openDetail(
                                              controller.rediscoverItems.first,
                                            ),
                                            child: NothingCard(
                                              showDotGrid: true,
                                              padding: const EdgeInsets.all(14),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Icon(
                                                        Icons.history_rounded,
                                                        size: 13,
                                                        color: theme.accent,
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Text(
                                                        'REVISIT',
                                                        style: theme.monoStyle(
                                                          fontSize: 9.5,
                                                          color: theme.accent,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    controller.rediscoverItems
                                                            .first
                                                            .title
                                                            .isNotEmpty
                                                        ? controller
                                                            .rediscoverItems
                                                            .first
                                                            .title
                                                        : controller
                                                            .rediscoverItems
                                                            .first
                                                            .content,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme.headingStyle(
                                                      fontSize: 13.5,
                                                    ),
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

                            // Nothing OS Pill Filter Rail
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: 34,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  children: [
                                    _NothingFilterPill(
                                      label: 'ALL',
                                      count: counts['all'] ?? 0,
                                      selected: controller.selectedType == 'all',
                                      theme: theme,
                                      onTap: () =>
                                          controller.setSelectedType('all'),
                                    ),
                                    _NothingFilterPill(
                                      label: 'LINKS',
                                      count: counts['link'] ?? 0,
                                      selected:
                                          controller.selectedType == 'link',
                                      theme: theme,
                                      onTap: () =>
                                          controller.setSelectedType('link'),
                                    ),
                                    _NothingFilterPill(
                                      label: 'NOTES',
                                      count: counts['note'] ?? 0,
                                      selected:
                                          controller.selectedType == 'note',
                                      theme: theme,
                                      onTap: () =>
                                          controller.setSelectedType('note'),
                                    ),
                                    _NothingFilterPill(
                                      label: 'IMAGES',
                                      count: counts['image'] ?? 0,
                                      selected:
                                          controller.selectedType == 'image',
                                      theme: theme,
                                      onTap: () =>
                                          controller.setSelectedType('image'),
                                    ),
                                    _NothingFilterPill(
                                      label: 'FILES',
                                      count: counts['file'] ?? 0,
                                      selected:
                                          controller.selectedType == 'file',
                                      theme: theme,
                                      onTap: () =>
                                          controller.setSelectedType('file'),
                                    ),
                                    GestureDetector(
                                      onTap: () => _openTagFilterSheet(theme),
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: controller
                                                  .selectedTags.isNotEmpty
                                              ? theme.accentSoft
                                              : theme.bgCard,
                                          borderRadius:
                                              BorderRadius.circular(17),
                                          border: Border.all(
                                            color: controller
                                                    .selectedTags.isNotEmpty
                                                ? theme.accent
                                                : theme.borderSubtle,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            controller.selectedTags.isEmpty
                                                ? '#TAGS'
                                                : '#TAGS (${controller.selectedTags.length})',
                                            style: theme.monoStyle(
                                              fontSize: 10.5,
                                              color: controller
                                                      .selectedTags.isNotEmpty
                                                  ? theme.accent
                                                  : theme.textSecondary,
                                            ),
                                          ),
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
                                    padding: const EdgeInsets.fromLTRB(
                                      32,
                                      0,
                                      32,
                                      100,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'NO MATCHES',
                                          style: theme.monoStyle(
                                            fontSize: 12,
                                            color: theme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextButton(
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            controller.setSelectedType('all');
                                            controller.clearTagFilters();
                                          },
                                          child: Text(
                                            'RESET',
                                            style: theme.monoStyle(
                                              fontSize: 11,
                                              color: theme.accent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              SliverPadding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 100),
                                sliver: SliverMasonryGrid.count(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 10,
                                  childCount: controller.filteredItems.length,
                                  itemBuilder: (context, index) {
                                    final item =
                                        controller.filteredItems[index];
                                    final selected = controller.selectedIds
                                        .contains(item.id);
                                    return VaultItemCard(
                                      item: item,
                                      isSelected: selected,
                                      isSelectionMode:
                                          controller.isSelectionMode,
                                      onTap: () => controller.isSelectionMode
                                          ? controller.toggleSelection(item.id)
                                          : _openDetail(item),
                                      onLongPress: () =>
                                          controller.toggleSelection(item.id),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Bottom MyMind x Nothing OS Command Bar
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
                        : NothingCommandBar(
                            searchController: _searchCtrl,
                            searchFocusNode: _searchFocusNode,
                            onCaptureTap: () => _openCaptureSheet(),
                            onClearSearch: () {
                              _searchCtrl.clear();
                              _searchFocusNode.unfocus();
                            },
                            isSemanticReady: isSemanticReady,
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

  Future<void> _openDetail(VoidItem item) async {
    HapticService.light();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
    );
    _controller.refresh();
  }
}

class _NothingFilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _NothingFilterPill({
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
        duration: const Duration(milliseconds: 140),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? theme.textPrimary : theme.bgCard,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? theme.textPrimary : theme.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            if (selected) ...[
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.accent,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              count > 0 ? '$label $count' : label,
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? theme.bgPrimary : theme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
