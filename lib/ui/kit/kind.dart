import 'package:flutter/material.dart';

import '../../data/models/void_item.dart';
import '../theme/vs_theme.dart';

/// The four kinds people think in. Stored types (pdf, document, video...)
/// fold into them.
enum Kind {
  link('Link', 'Links', Icons.link_rounded),
  note('Note', 'Notes', Icons.short_text_rounded),
  image('Image', 'Images', Icons.crop_original_rounded),
  file('File', 'Files', Icons.description_outlined);

  const Kind(this.label, this.plural, this.icon);
  final String label, plural;
  final IconData icon;

  static Kind ofType(String type) => switch (type) {
        'link' || 'social' => Kind.link,
        'note' || 'text' => Kind.note,
        'image' => Kind.image,
        _ => Kind.file,
      };

  static Kind of(VoidItem item) => ofType(item.type);

  Color color(Vs vs) => switch (this) {
        Kind.link => vs.link,
        Kind.note => vs.note,
        Kind.image => vs.image,
        Kind.file => vs.file,
      };
}

/// Human name for a stored type, used in item view ("PDF", "Video").
String typeLabel(String type) => switch (type) {
      'pdf' => 'PDF',
      'document' => 'Document',
      'video' => 'Video',
      'social' => 'Post',
      _ => Kind.ofType(type).label,
    };

/// Host without "www." for a link item, else null.
String? hostOf(VoidItem item) {
  if (Kind.of(item) != Kind.link) return null;
  final h = Uri.tryParse(item.content.trim())?.host ?? '';
  return h.isEmpty ? null : h.replaceFirst(RegExp(r'^www\.'), '');
}

/// One readable line about the item: AI gist, then summary, then note body.
String? gistOf(VoidItem item) {
  String? clean(String? s) {
    final t = s?.replaceAll(RegExp(r'\s+'), ' ').trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  final g = clean(item.tldr) ?? clean(item.summary);
  if (g != null && !RegExp(r'^[A-Z]+ • ').hasMatch(g)) return g;
  if (Kind.of(item) == Kind.note) {
    final body = clean(item.content);
    if (body != null && body != clean(item.title)) return body;
  }
  return null;
}

bool hasLocalFile(VoidItem item) {
  final p = item.imageUrl ?? '';
  return p.startsWith('/') || p.startsWith('file://');
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String clock(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Today", "Yesterday", "Tuesday" (this week), "4 December", "4 December 2025".
String dayLabel(DateTime d, {DateTime? now}) {
  final n = dayOf(now ?? DateTime.now());
  final diff = n.difference(dayOf(d)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff > 1 && diff < 7) return _weekdays[d.weekday - 1];
  final base = '${d.day} ${_longMonths[d.month - 1]}';
  return d.year == n.year ? base : '$base ${d.year}';
}

const _longMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

/// "Thursday, 10 December"
String longDate(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_longMonths[d.month - 1]}';

/// "9 Dec 2026, 02:50"
String stamp(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}, ${clock(d)}';

/// "3 weeks ago", "2 months ago"
String agoPhrase(DateTime d, {DateTime? now}) {
  final days = (now ?? DateTime.now()).difference(d).inDays;
  if (days < 1) return 'today';
  if (days == 1) return 'yesterday';
  if (days < 14) return '$days days ago';
  if (days < 60) return '${days ~/ 7} weeks ago';
  if (days < 730) return '${days ~/ 30} months ago';
  return '${days ~/ 365} years ago';
}
