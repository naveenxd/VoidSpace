import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../data/models/void_item.dart';
import '../../theme/void_design.dart';
import '../../theme/void_theme.dart';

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
    final typeColor = VoidDesign.getTypeColor(
      item.type,
      brightness: theme.brightness,
    );
    final lowerType = item.type.toLowerCase();

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: VoidDesign.animFast,
        decoration: BoxDecoration(
          color: isSelected
              ? theme.accent.withValues(alpha: 0.08)
              : theme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theme.accent : theme.borderSubtle,
            width: isSelected ? 1.6 : 1.0,
          ),
          boxShadow: VoidDesign.softShadow(theme.brightness),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type-specific visual header
              if (lowerType == 'image' ||
                  (lowerType == 'link' &&
                      item.imageUrl != null &&
                      item.imageUrl!.isNotEmpty))
                _buildMediaHeader(theme, typeColor, lowerType),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top metadata row: type pill + domain/date + selection check
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(7),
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
                              Text(
                                VoidDesign.getTypeLabel(item.type),
                                style: theme.monoStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: typeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _subtitleMeta(lowerType),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.monoStyle(
                              fontSize: 10.5,
                              color: theme.textTertiary,
                            ),
                          ),
                        ),
                        if (isSelectionMode)
                          Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 20,
                            color: isSelected ? theme.accent : theme.textMuted,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Note left-accent editorial treatment
                    if (lowerType == 'note')
                      Container(
                        padding: const EdgeInsets.only(left: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: theme.saffron.withValues(alpha: 0.7),
                              width: 2.5,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title.isNotEmpty
                                  ? item.title
                                  : 'Untitled Note',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.headingStyle(fontSize: 16),
                            ),
                            if (_bodyPreview.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                _bodyPreview,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: theme.bodyStyle(
                                  fontSize: 13.5,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else ...[
                      Text(
                        item.title.isNotEmpty ? item.title : item.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.headingStyle(fontSize: 16),
                      ),
                      if (_bodyPreview.isNotEmpty) ...[
                        const SizedBox(height: 6),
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
                    ],

                    if (item.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: item.tags.take(3).map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.bgSurface,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: theme.borderSubtle),
                            ),
                            child: Text(
                              '#$tag',
                              style: theme.monoStyle(
                                fontSize: 10.5,
                                color: theme.textSecondary,
                              ),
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

  Widget _buildMediaHeader(
    VoidTheme theme,
    Color typeColor,
    String lowerType,
  ) {
    final pathOrUrl = lowerType == 'image' ? item.content : (item.imageUrl ?? '');
    final isRemote = pathOrUrl.startsWith('http');

    if (pathOrUrl.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: lowerType == 'image' ? 168 : 132,
      width: double.infinity,
      child: isRemote
          ? CachedNetworkImage(
              imageUrl: pathOrUrl,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(color: theme.bgSurface),
              errorWidget: (_, _, _) => Container(
                color: theme.bgSurface,
                child: Icon(
                  VoidDesign.getTypeIcon(item.type),
                  color: typeColor.withValues(alpha: 0.4),
                  size: 32,
                ),
              ),
            )
          : _buildLocalImage(theme, typeColor, pathOrUrl),
    );
  }

  Widget _buildLocalImage(VoidTheme theme, Color typeColor, String path) {
    final file = File(path);
    if (!file.existsSync()) {
      return Container(
        color: theme.bgSurface,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: theme.textMuted,
            size: 28,
          ),
        ),
      );
    }
    return Image.file(
      file,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: theme.bgSurface,
        child: Icon(
          Icons.image_outlined,
          color: typeColor.withValues(alpha: 0.4),
          size: 28,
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
      if (lines.length > 1) {
        return lines.skip(1).join(' ').trim();
      }
      return item.content.trim() == item.title.trim() ? '' : item.content.trim();
    }
    return '';
  }

  String _subtitleMeta(String lowerType) {
    if (lowerType == 'link') {
      final uri = Uri.tryParse(item.content);
      if (uri != null && uri.host.isNotEmpty) {
        return '${uri.host.replaceFirst('www.', '')} · ${_formatDate(item.createdAt)}';
      }
    }
    return _formatDate(item.createdAt);
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }
}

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

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: VoidDesign.animFast,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.accent.withValues(alpha: 0.08)
              : theme.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? theme.accent : theme.borderSubtle,
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    VoidDesign.getTypeIcon(item.type),
                    size: 16,
                    color: typeColor,
                  ),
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
            const SizedBox(height: 12),
            Text(
              item.title.isNotEmpty ? item.title : item.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.headingStyle(fontSize: 14.5),
            ),
            const Spacer(),
            if (item.tags.isNotEmpty)
              Text(
                '#${item.tags.first}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.monoStyle(fontSize: 10.5, color: theme.accent),
              )
            else
              Text(
                VoidDesign.getTypeLabel(item.type),
                style: theme.monoStyle(
                  fontSize: 10,
                  color: theme.textTertiary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
