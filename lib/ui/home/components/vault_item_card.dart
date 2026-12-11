import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../data/models/void_item.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';
import '../../widgets/tactile_pressable.dart';

/// Editorial hairline-separated row for the main Vault stream.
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
    final typeColor = VoidDesign.getTypeColor(
      item.type,
      brightness: theme.brightness,
    );
    final hasImage = lowerType == 'image' ||
        (lowerType == 'link' &&
            item.imageUrl != null &&
            item.imageUrl!.isNotEmpty);

    return TactilePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.accent.withValues(alpha: 0.08)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: theme.borderSubtle, width: 1),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 12, top: 2),
                child: Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: isSelected ? theme.accent : theme.textMuted,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title.isNotEmpty ? item.title : item.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.headingStyle(fontSize: 15.5),
                  ),
                  if (_bodyPreview.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      _bodyPreview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyStyle(
                        fontSize: 13.5,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        VoidDesign.getTypeIcon(item.type),
                        size: 13,
                        color: typeColor,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _metaLine(lowerType),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyStyle(
                            fontSize: 12,
                            color: theme.textTertiary,
                          ),
                        ),
                      ),
                      if (item.tags.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Text(
                          item.tags.take(2).map((t) => '#$t').join('  '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: theme.accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (hasImage) ...[
              const SizedBox(width: 14),
              _Thumbnail(
                item: item,
                lowerType: lowerType,
                theme: theme,
                typeColor: typeColor,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String get _bodyPreview {
    if (item.tldr != null && item.tldr!.trim().isNotEmpty) {
      return item.tldr!.trim();
    }
    if (item.summary != null && item.summary!.trim().isNotEmpty) {
      return item.summary!.trim();
    }
    if (item.type.toLowerCase() == 'note') {
      final lines = item.content.trim().split('\n');
      if (lines.length > 1) return lines.skip(1).join(' ').trim();
      return item.content.trim() == item.title.trim() ? '' : item.content.trim();
    }
    return '';
  }

  String _metaLine(String lowerType) {
    final date = _formatDate(item.createdAt);
    if (lowerType == 'link') {
      final uri = Uri.tryParse(item.content);
      if (uri != null && uri.host.isNotEmpty) {
        return '${uri.host.replaceFirst('www.', '')} · $date';
      }
    }
    return date;
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }
}

class _Thumbnail extends StatelessWidget {
  final VoidItem item;
  final String lowerType;
  final VoidTheme theme;
  final Color typeColor;

  const _Thumbnail({
    required this.item,
    required this.lowerType,
    required this.theme,
    required this.typeColor,
  });

  @override
  Widget build(BuildContext context) {
    final pathOrUrl =
        lowerType == 'image' ? item.content : (item.imageUrl ?? '');
    if (pathOrUrl.isEmpty) return const SizedBox.shrink();

    final isRemote = pathOrUrl.startsWith('http');
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 64,
        height: 64,
        child: isRemote
            ? CachedNetworkImage(
                imageUrl: pathOrUrl,
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(color: theme.bgSurface),
                errorWidget: (_, _, _) => Container(
                  color: theme.bgSurface,
                  child: Icon(
                    VoidDesign.getTypeIcon(item.type),
                    size: 20,
                    color: typeColor.withValues(alpha: 0.5),
                  ),
                ),
              )
            : (File(pathOrUrl).existsSync()
                ? Image.file(File(pathOrUrl), fit: BoxFit.cover)
                : Container(
                    color: theme.bgSurface,
                    child: Icon(
                      Icons.image_outlined,
                      size: 20,
                      color: theme.textMuted,
                    ),
                  )),
      ),
    );
  }
}

/// Compact 2-column gallery tile for Grid mode.
class VaultCompactCard extends StatelessWidget {
  final VoidItem item;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const VaultCompactCard({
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
    final typeColor = VoidDesign.getTypeColor(
      item.type,
      brightness: theme.brightness,
    );

    return TactilePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.accent.withValues(alpha: 0.08)
              : theme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? theme.accent : theme.borderSubtle,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  VoidDesign.getTypeIcon(item.type),
                  size: 16,
                  color: typeColor,
                ),
                const Spacer(),
                if (isSelectionMode)
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: isSelected ? theme.accent : theme.textMuted,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.title.isNotEmpty ? item.title : item.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.headingStyle(fontSize: 14.5),
            ),
            const Spacer(),
            Text(
              item.tags.isNotEmpty
                  ? '#${item.tags.first}'
                  : VoidDesign.getTypeLabel(item.type).toLowerCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.bodyStyle(
                fontSize: 12,
                color: item.tags.isNotEmpty ? theme.accent : theme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
