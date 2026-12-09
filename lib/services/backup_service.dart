import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import '../data/models/void_item.dart';

/// Full-vault backup: a zip holding `vault.json` plus every locally stored
/// attachment (images, PDFs, files) under `media/`.
///
/// Import also accepts the legacy plain-JSON backups (items only).
class BackupService {
  static const String manifestName = 'vault.json';
  static const int formatVersion = 2;

  static bool _isLocalFile(String? path) =>
      path != null &&
      path.isNotEmpty &&
      !path.startsWith('http://') &&
      !path.startsWith('https://') &&
      File(path).existsSync();

  /// Build a backup archive for [items]. Returns the zip bytes.
  static List<int> encode(List<VoidItem> items, {DateTime? now}) {
    final archive = Archive();
    final entries = <Map<String, dynamic>>[];
    for (var i = 0; i < items.length; i++) {
      final map = items[i].toJson();
      final local = items[i].imageUrl;
      if (_isLocalFile(local)) {
        final name = 'media/${i}_${p.basename(local!)}';
        final bytes = File(local).readAsBytesSync();
        archive.addFile(ArchiveFile.bytes(name, bytes));
        map['imageUrl'] = null;
        map['mediaFile'] = name;
      }
      entries.add(map);
    }
    final manifest = jsonEncode({
      'format': formatVersion,
      'createdAt': (now ?? DateTime.now()).toIso8601String(),
      'items': entries,
    });
    archive.addFile(ArchiveFile.bytes(manifestName, utf8.encode(manifest)));
    return ZipEncoder().encode(archive);
  }

  /// Write a backup file into [dir] and return it.
  static Future<File> createBackupFile(List<VoidItem> items, Directory dir, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final file = File('${dir.path}/voidspace_backup_${t.year}-${two(t.month)}-${two(t.day)}.zip');
    await file.writeAsBytes(encode(items, now: t));
    return file;
  }

  /// Parse a backup (zip or legacy JSON). Attachments are extracted into
  /// [mediaDir] and item paths rewritten to the extracted files.
  static Future<List<VoidItem>> decode(List<int> bytes, Directory mediaDir) async {
    // Legacy JSON backup: a bare list of items.
    final looksLikeJson = bytes.isNotEmpty && (bytes.first == 0x5B /* [ */ || bytes.first == 0x7B /* { */);
    if (looksLikeJson) {
      return _itemsFromJson(jsonDecode(utf8.decode(bytes)), const {});
    }

    final archive = ZipDecoder().decodeBytes(bytes);
    final manifest = archive.findFile(manifestName);
    if (manifest == null) throw const FormatException('Not a VoidSpace backup');
    if (!await mediaDir.exists()) await mediaDir.create(recursive: true);

    final extracted = <String, String>{};
    for (final f in archive) {
      if (!f.isFile || !f.name.startsWith('media/')) continue;
      // Flatten and sanitize: never let an archive entry escape mediaDir.
      final safe = p.basename(f.name);
      final out = File('${mediaDir.path}/${DateTime.now().microsecondsSinceEpoch}_$safe');
      await out.writeAsBytes(f.readBytes() ?? const []);
      extracted[f.name] = out.path;
    }
    final decoded = jsonDecode(utf8.decode(manifest.readBytes()!));
    return _itemsFromJson(decoded, extracted);
  }

  static List<VoidItem> _itemsFromJson(dynamic decoded, Map<String, String> media) {
    final List list = decoded is Map ? (decoded['items'] as List) : (decoded as List);
    return list.map((raw) {
      final map = Map<String, dynamic>.from(raw as Map);
      final mediaFile = map.remove('mediaFile') as String?;
      if (mediaFile != null && media.containsKey(mediaFile)) {
        map['imageUrl'] = media[mediaFile];
      }
      return VoidItem.fromJson(map);
    }).toList();
  }
}
