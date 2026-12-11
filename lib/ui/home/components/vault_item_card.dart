import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../data/models/void_item.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';
import '../../widgets/nothing_widgets.dart';
import '../../widgets/tactile_pressable.dart';

/// MyMind-inspired content-first card styled in Nothing OS matte monochrome.
class VaultItemCard extends StatelessWidget {
  final VoidItem item;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const VaultItemCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final lowerType = item.type.toLowerCase();

    // Pure visual frame for images (MyMind style)
    if (lowerType == 'image') {
      return TactilePressable(
        onTap: onTap,
        onLongPress: onLongPress,
        child: NothingCard(
          borderRadius: 18,
          selected: isSelected,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              children: [
                SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: _MediaBox(item: item, lowerType: lowerType, theme: theme),
                ),
                if (isSelectionMode)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _SelectionDot(selected: isSelected, theme: theme),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final hasLinkImage = lowerType == 'link' &&
        item.imageUrl != null &&
        item.imageUrl!.isNotEmpty;

    return TactilePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: NothingCard(
        borderRadius: 18,
        selected: isSelected,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasLinkImage)
                SizedBox(
                  height: 112,
                  width: double.infinity,
                  child: _MediaBox(item: item, lowerType: lowerType, theme: theme),
                ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isSelectionMode || lowerType == 'pdf' || lowerType == 'document' || lowerType == 'file')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            if (lowerType == 'pdf' || lowerType == 'document' || lowerType == 'file') ...[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: lowerType == 'pdf'
                                      ? theme.accent
                                      : theme.textTertiary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                VoidDesign.getTypeLabel(item.type),
                                style: theme.monoStyle(
                                  fontSize: 10,
                                  color: theme.textTertiary,
                                ),
                              ),
                            ],
                            const Spacer(),
                            if (isSelectionMode)
                              _SelectionDot(selected: isSelected, theme: theme),
                          ],
                        ),
                      ),
                    Text(
                      item.title.isNotEmpty ? item.title : item.content,
                      maxLines: lowerType == 'note' ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.headingStyle(fontSize: 14.5),
                    ),
                    if (_excerpt.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        _excerpt,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyStyle(
                          fontSize: 12.5,
                          color: theme.textSecondary,
                        ),
                      ),
                    ],
                    if (lowerType == 'link' && _domain.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.north_east_rounded,
                            size: 12,
                            color: theme.textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _domain,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.monoStyle(
                                fontSize: 10,
                                color: theme.textTertiary,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else if (item.tags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        item.tags.take(2).map((t) => '#$t').join(' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.monoStyle(
                          fontSize: 10,
                          color: theme.textTertiary,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _domain {
    final uri = Uri.tryParse(item.content);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host.replaceFirst('www.', '');
    }
    return '';
  }

  String get _excerpt {
    if (item.type.toLowerCase() == 'note') {
      final lines = item.content.trim().split('\n');
      if (lines.length > 1) return lines.skip(1).join(' ').trim();
      if (item.content.trim() != item.title.trim()) {
        return item.content.trim();
      }
    }
    if (item.tldr != null && item.tldr!.trim().isNotEmpty) {
      return item.tldr!.trim();
    }
    if (item.summary != null && item.summary!.trim().isNotEmpty) {
      return item.summary!.trim();
    }
    return '';
  }
}

class _SelectionDot extends StatelessWidget {
  final bool selected;
  final VoidTheme theme;

  const _SelectionDot({required this.selected, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Icon(
      selected
          ? Icons.check_circle_rounded
          : Icons.radio_button_unchecked_rounded,
      size: 20,
      color: selected ? theme.accent : theme.textMuted,
    );
  }
}

class _MediaBox extends StatelessWidget {
  final VoidItem item;
  final String lowerType;
  final VoidTheme theme;

  const _MediaBox({
    required this.item,
    required this.lowerType,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final pathOrUrl =
        lowerType == 'image' ? item.content : (item.imageUrl ?? '');
    if (pathOrUrl.isEmpty) return const SizedBox.shrink();

    final isRemote = pathOrUrl.startsWith('http');
    return isRemote
        ? CachedNetworkImage(
            imageUrl: pathOrUrl,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(color: theme.bgSurface),
            errorWidget: (_, _, _) => Container(
              color: theme.bgSurface,
              child: Icon(
                VoidDesign.getTypeIcon(item.type),
                size: 22,
                color: theme.textMuted,
              ),
            ),
          )
        : (File(pathOrUrl).existsSync()
            ? Image.file(File(pathOrUrl), fit: BoxFit.cover)
            : Container(
                color: theme.bgSurface,
                child: Icon(
                  Icons.image_outlined,
                  size: 22,
                  color: theme.textMuted,
                ),
              ));
  }
}
