import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../../../app/feature_flags.dart';
import '../../../data/models/void_item.dart';
import '../../../services/rag_service.dart';
import '../../detail/item_detail_screen.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';
import '../../widgets/spatial_backdrop.dart';
import '../../widgets/tactile_pressable.dart';
import '../controllers/home_controller.dart';
import 'vault_item_card.dart';

class SearchStudioView extends StatelessWidget {
  final HomeController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;

  const SearchStudioView({
    super.key,
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final isSemanticReady = isAiEnabled && RagService.isInitialized;
    final hasQuery =
        controller.currentQuery.isNotEmpty || controller.selectedTags.isNotEmpty;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Search',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.displayStyle(fontSize: 30),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isSemanticReady
                              ? theme.accentSoft
                              : theme.bgCard,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSemanticReady
                                ? theme.accent.withValues(alpha: 0.4)
                                : theme.borderSubtle,
                          ),
                        ),
                        child: Text(
                          isSemanticReady ? 'Semantic search' : 'Keyword search',
                          style: theme.monoStyle(
                            fontSize: 10.5,
                            color: isSemanticReady
                                ? theme.accent
                                : theme.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: searchController,
                    focusNode: searchFocusNode,
                    style: theme.bodyStyle(
                      fontSize: 15,
                      color: theme.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by meaning, title, or domain...',
                      hintStyle: theme.bodyStyle(
                        fontSize: 14.5,
                        color: theme.textTertiary,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: theme.accent,
                      ),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                searchController.clear();
                                controller.applyFilters('');
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: theme.textTertiary,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: theme.bgCard,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: theme.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: theme.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: theme.accent, width: 1.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!hasQuery) ...[
            if (controller.availableTags.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Topics',
                        style: theme.headingStyle(
                          fontSize: 14,
                          color: theme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: controller.availableTags.map((tag) {
                          final selected =
                              controller.selectedTags.contains(tag);
                          return GestureDetector(
                            onTap: () => controller.toggleTag(tag),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? theme.accentSoft
                                    : theme.bgCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? theme.accent
                                      : theme.borderSubtle,
                                ),
                              ),
                              child: Text(
                                '#$tag',
                                style: theme.monoStyle(
                                  fontSize: 11.5,
                                  color: selected
                                      ? theme.accent
                                      : theme.textSecondary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
                child: _BentoFormats(
                  theme: theme,
                  counts: controller.typeCounts,
                  onSelectType: controller.setSelectedType,
                ),
              ),
            ),
          ] else if (controller.filteredItems.isEmpty) ...[
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 110),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'No matching items',
                        style: theme.headingStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Try a broader concept or clear active tags.',
                        textAlign: TextAlign.center,
                        style: theme.bodyStyle(fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                child: Row(
                  children: [
                    Text(
                      '${controller.filteredItems.length} ${controller.filteredItems.length == 1 ? 'match' : 'matches'}',
                      style: theme.monoStyle(
                        fontSize: 11,
                        color: theme.textTertiary,
                      ),
                    ),
                    const Spacer(),
                    if (controller.selectedTags.isNotEmpty)
                      GestureDetector(
                        onTap: controller.clearTagFilters,
                        child: Text(
                          'Clear tags',
                          style: theme.bodyStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: theme.accent,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
              sliver: SliverMasonryGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childCount: controller.filteredItems.length,
                itemBuilder: (context, index) {
                  final VoidItem item = controller.filteredItems[index];
                  return VaultItemCard(
                    item: item,
                    isSelected: false,
                    isSelectionMode: false,
                    onLongPress: () {},
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ItemDetailScreen(item: item),
                        ),
                      );
                      controller.refresh();
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BentoFormats extends StatelessWidget {
  final VoidTheme theme;
  final Map<String, int> counts;
  final ValueChanged<String> onSelectType;

  const _BentoFormats({
    required this.theme,
    required this.counts,
    required this.onSelectType,
  });

  @override
  Widget build(BuildContext context) {
    final entries = [
      ('link', 'Links', Icons.link_rounded),
      ('note', 'Notes', Icons.edit_note_rounded),
      ('image', 'Images', Icons.image_outlined),
      ('file', 'Files', Icons.description_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Browse by format',
          style: theme.headingStyle(fontSize: 14, color: theme.textSecondary),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: entries.map((e) {
            final color = VoidDesign.getTypeColor(
              e.$1,
              brightness: theme.brightness,
            );
            final count = counts[e.$1] ?? 0;
            return TactilePressable(
              onTap: () => onSelectType(e.$1),
              child: SpatialBentoSurface(
                padding: const EdgeInsets.all(14),
                glowColor: color,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(e.$3, size: 16, color: color),
                        ),
                        const Spacer(),
                        Text(
                          '$count',
                          style: theme.displayStyle(fontSize: 20),
                        ),
                      ],
                    ),
                    Text(e.$2, style: theme.headingStyle(fontSize: 14.5)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
