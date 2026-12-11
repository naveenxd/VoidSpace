import 'package:flutter/material.dart';
import '../../../app/feature_flags.dart';
import '../../../data/models/void_item.dart';
import '../../../services/rag_service.dart';
import '../../detail/item_detail_screen.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';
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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Discover',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.displayStyle(fontSize: 32),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isSemanticReady
                              ? theme.accentSoft
                              : theme.bgSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSemanticReady
                                ? theme.accent.withValues(alpha: 0.4)
                                : theme.borderSubtle,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSemanticReady
                                  ? Icons.auto_awesome_rounded
                                  : Icons.text_fields_rounded,
                              size: 13,
                              color: isSemanticReady
                                  ? theme.accent
                                  : theme.textTertiary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isSemanticReady ? 'SEMANTIC + TEXT' : 'KEYWORD',
                              style: theme.monoStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isSemanticReady
                                    ? theme.accent
                                    : theme.textTertiary,
                              ),
                            ),
                          ],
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
                      hintText: 'Ask by meaning, keyword, or domain...',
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
                        borderSide: BorderSide(color: theme.accent, width: 1.5),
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
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOPICS IN VAULT',
                        style: theme.monoStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: theme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 12),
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
                                  fontSize: 12,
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
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                child: _TypeShortcuts(
                  theme: theme,
                  counts: controller.typeCounts,
                  onSelectType: (type) {
                    controller.setSelectedType(type);
                  },
                ),
              ),
            ),
          ] else if (controller.filteredItems.isEmpty) ...[
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 100),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 42,
                        color: theme.textMuted,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'No matching items',
                        style: theme.headingStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Try a broader concept, keyword, or clear active tag filters.',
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
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: Row(
                  children: [
                    Text(
                      '${controller.filteredItems.length} MATCHES',
                      style: theme.monoStyle(
                        fontSize: 10.5,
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              sliver: SliverList.separated(
                itemCount: controller.filteredItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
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

class _TypeShortcuts extends StatelessWidget {
  final VoidTheme theme;
  final Map<String, int> counts;
  final ValueChanged<String> onSelectType;

  const _TypeShortcuts({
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
      ('file', 'Files & PDFs', Icons.description_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BROWSE BY FORMAT',
          style: theme.monoStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: theme.textTertiary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: entries.map((e) {
            final color = VoidDesign.getTypeColor(
              e.$1,
              brightness: theme.brightness,
            );
            final count = counts[e.$1] ?? 0;
            return InkWell(
              onTap: () => onSelectType(e.$1),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(e.$3, size: 18, color: color),
                        const Spacer(),
                        Text(
                          '$count',
                          style: theme.monoStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      e.$2,
                      style: theme.headingStyle(fontSize: 14),
                    ),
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
