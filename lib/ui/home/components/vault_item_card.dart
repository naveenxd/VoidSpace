import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../data/models/void_item.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';
import '../../widgets/spatial_backdrop.dart';
import '../../widgets/tactile_pressable.dart';

/// Spatial Bento tile used in the asymmetric masonry canvas.
class VaultItemCard extends StatelessWidget {
  final VoidItem item;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool featured;

  const VaultItemCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
    this.featured = false,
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

    // Pure full-bleed spatial frame for image items
    if (lowerType == 'image') {
      return TactilePressable(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          height: featured ? 220 : 185,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected ? theme.accent : theme.borderSubtle,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _MediaBox(
                  item: item,
                  lowerType: lowerType,
                  theme: theme,
                  typeColor: typeColor,
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Text(
                    item.title.isNotEmpty ? item.title : 'Captured Image',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.headingStyle(
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (isSelectionMode)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: _SelectionDot(selected: isSelected, theme: theme),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return TactilePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SpatialBentoSurface(
        borderRadius: 22,
        selected: isSelected,
        glowColor: featured ? typeColor : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasImage)
                SizedBox(
                  height: featured ? 148 : 108,
                  width: double.infinity,
                  child: _MediaBox(
                    item: item,
                    lowerType: lowerType,
                    theme: theme,
                    typeColor: typeColor,
                  ),
                ),
              Padding(
                padding: EdgeInsets.all(featured ? 18 : 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  VoidDesign.getTypeIcon(item.type),
                                  size: 12,
                                  color: typeColor,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    _domainOrType(lowerType),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.monoStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: typeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (isSelectionMode)
                          _SelectionDot(selected: isSelected, theme: theme)
                        else
                          Text(
                            _formatDate(item.createdAt),
                            style: theme.monoStyle(
                              fontSize: 10,
                              color: theme.textTertiary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      item.title.isNotEmpty ? item.title : item.content,
                      maxLines: featured ? 2 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.headingStyle(
                        fontSize: featured ? 18 : 15,
                      ),
                    ),
                    if (_bodyPreview.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        _bodyPreview,
                        maxLines: featured ? 2 : 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyStyle(
                          fontSize: 13,
                          color: theme.textSecondary,
                        ),
                      ),
                    ],
                    if (item.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: item.tags.take(2).map((tag) {
                          return Text(
                            '#$tag',
                            style: theme.monoStyle(
                              fontSize: 10.5,
                              color: theme.accent,
                            ),
                          );
                        }).toList(),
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

  String _domainOrType(String lowerType) {
    if (lowerType == 'link') {
      final uri = Uri.tryParse(item.content);
      if (uri != null && uri.host.isNotEmpty) {
        return uri.host.replaceFirst('www.', '');
      }
    }
    return VoidDesign.getTypeLabel(item.type);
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

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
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
  final Color typeColor;

  const _MediaBox({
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
    return isRemote
        ? CachedNetworkImage(
            imageUrl: pathOrUrl,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(color: theme.bgSurface),
            errorWidget: (_, _, _) => Container(
              color: theme.bgSurface,
              child: Icon(
                VoidDesign.getTypeIcon(item.type),
                size: 24,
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
                  size: 24,
                  color: theme.textMuted,
                ),
              ));
  }
}
