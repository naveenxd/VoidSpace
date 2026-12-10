import 'dart:io';

import '../data/models/void_item.dart';

/// Counts per type plus the real size of locally stored attachments.
class VaultStats {
  const VaultStats({
    required this.total,
    required this.links,
    required this.notes,
    required this.images,
    required this.files,
    required this.attachmentBytes,
  });

  static const empty = VaultStats(total: 0, links: 0, notes: 0, images: 0, files: 0, attachmentBytes: 0);

  final int total, links, notes, images, files;
  final int attachmentBytes;

  String get storageLabel => formatBytes(attachmentBytes);

  static Future<VaultStats> compute(List<VoidItem> items) async {
    var bytes = 0;
    for (final i in items) {
      final p = i.imageUrl;
      if (p == null || p.isEmpty || p.startsWith('http')) continue;
      try {
        final f = File(p);
        if (await f.exists()) bytes += await f.length();
      } catch (_) {}
    }
    int n(bool Function(VoidItem) t) => items.where(t).length;
    return VaultStats(
      total: items.length,
      links: n((i) => i.type == 'link'),
      notes: n((i) => i.type == 'note'),
      images: n((i) => i.type == 'image'),
      files: n((i) => i.type != 'link' && i.type != 'note' && i.type != 'image'),
      attachmentBytes: bytes,
    );
  }

  static String formatBytes(int b) {
    if (b < 1024) return '$b B';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(1)} KB';
    if (b < 1024 * 1024 * 1024) return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(b / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
