// lib/ui/utils/type_helpers.dart
// Shared utility functions for content type handling

import 'package:flutter/material.dart';

/// Checks if a path is a local file path
bool isLocalPath(String path) {
  return path.startsWith('/') || path.startsWith('file://');
}

/// Checks if the type represents a file-based content
bool isFileType(String type) {
  return type == 'image' ||
      type == 'pdf' ||
      type == 'document' ||
      type == 'file' ||
      type == 'video';
}

/// Returns appropriate icon for content type
IconData getIconForType(String type) {
  switch (type) {
    case 'link':
      return Icons.link;
    case 'image':
      return Icons.image_rounded;
    case 'pdf':
      return Icons.picture_as_pdf_rounded;
    case 'document':
      return Icons.description_rounded;
    case 'file':
      return Icons.insert_drive_file_rounded;
    case 'video':
      return Icons.video_file_rounded;
    case 'social':
      return Icons.share_rounded;
    default:
      return Icons.notes_rounded;
  }
}

/// Returns accent color for content type
Color getColorForType(String type) {
  switch (type) {
    case 'link':
      return const Color(0xFF4D88FF); // Bio-Digital Blue
    case 'image':
      return const Color(0xFF00F2AD); // Neural Teal
    case 'pdf':
      return const Color(0xFFFF4D4D); // Error Red
    case 'document':
      return const Color(0xFFFFB34D); // Data Amber
    case 'video':
      return const Color(0xFFB34DFF); // Logic Purple
    case 'social':
      return const Color(0xFFFF4D94); // Network Pink
    case 'note':
    case 'text':
      return const Color(0xFF00D2D2); // Neural Cyan
    default:
      return const Color(0xFF888888); // Neutral Data
  }
}

/// Formats a date into a human-readable relative string
String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inDays == 0) return 'Today';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${date.day}/${date.month}';
}

/// Returns time ago string for a date
String getTimeAgo(DateTime date) {
  final duration = DateTime.now().difference(date);
  if (duration.inMinutes < 1) return 'Just now';
  if (duration.inMinutes < 60) return '${duration.inMinutes}m ago';
  if (duration.inHours < 24) return '${duration.inHours}h ago';
  if (duration.inDays < 7) return '${duration.inDays}d ago';
  return '${date.day}/${date.month}/${date.year}';
}

/// Advanced "Living" date formatter for professional tech UI
String formatLivingDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);
  
  // Format helpers
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final timeStr = '${twoDigits(date.hour)}:${twoDigits(date.minute)}';
  final dateStr = '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year.toString().substring(2)}';
  
  if (diff.inMinutes < 1) return 'JUST NOW';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  
  if (diff.inDays < 7) {
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekday = dayNames[date.weekday - 1];
    return '${diff.inDays}d ago | $weekday $timeStr';
  }
  
  final weeks = (diff.inDays / 7).floor();
  if (weeks < 4) {
    return '${weeks}w ago | $dateStr $timeStr';
  }
  
  return '$dateStr | $timeStr';
}

/// Short, calm timestamp for cards: now, 5m, 3h, 2d, 3w, "12 Dec", "12 Dec 2025".
String formatCompactDate(DateTime date, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(date);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  if (diff.inDays < 28) return '${diff.inDays ~/ 7}w';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final base = '${date.day} ${months[date.month - 1]}';
  return date.year == n.year ? base : '$base ${date.year}';
}

/// Text shown under a card title: the AI one-liner, else the summary, else (for
/// notes) the body when it adds something beyond the title.
String? cardSnippet(String type, String title, String content, String? tldr, String? summary) {
  String? clean(String? s) {
    final t = s?.replaceAll(RegExp(r'\s+'), ' ').trim();
    return (t == null || t.isEmpty) ? null : t;
  }
  final one = clean(tldr) ?? clean(summary);
  if (one != null) return one;
  if (type == 'note') {
    final body = clean(content);
    if (body != null && body != clean(title)) return body;
  }
  return null;
}
