// Small text helpers shared by lists.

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
