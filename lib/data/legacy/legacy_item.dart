// Frozen copy of the pre-Drift Hive model. Only used by HiveMigrator to read
// boxes written by older versions (typeId/field numbers must never change).
import 'package:hive/hive.dart';

class LegacyVoidItem {
  final String id;
  final String type;
  final String content;
  final String title;
  final String? summary;
  final String? imageUrl;
  final String? tldr;
  final DateTime createdAt;
  final List<String> tags;
  final List<double>? embedding;
  final bool isDeleted;

  LegacyVoidItem({
    required this.id,
    required this.type,
    required this.content,
    required this.title,
    this.summary,
    this.imageUrl,
    this.tldr,
    required this.createdAt,
    this.tags = const [],
    this.embedding,
    this.isDeleted = false,
  });
}

/// Hand-written (no codegen needed) reader/writer, wire-compatible with the
/// adapter the old build generated for `VoidItem` (typeId 0, fields 0-10).
class LegacyVoidItemAdapter extends TypeAdapter<LegacyVoidItem> {
  @override
  final int typeId = 0;

  @override
  LegacyVoidItem read(BinaryReader reader) {
    final n = reader.readByte();
    final f = <int, dynamic>{for (var i = 0; i < n; i++) reader.readByte(): reader.read()};
    return LegacyVoidItem(
      id: f[0] as String,
      type: f[1] as String,
      content: f[2] as String,
      title: f[3] as String,
      summary: f[4] as String?,
      imageUrl: f[5] as String?,
      createdAt: f[6] as DateTime,
      tags: (f[7] as List).cast<String>(),
      embedding: (f[8] as List?)?.cast<double>(),
      tldr: f[9] as String?,
      isDeleted: f[10] == null ? false : f[10] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, LegacyVoidItem obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.title)
      ..writeByte(4)
      ..write(obj.summary)
      ..writeByte(5)
      ..write(obj.imageUrl)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.tags)
      ..writeByte(8)
      ..write(obj.embedding)
      ..writeByte(9)
      ..write(obj.tldr)
      ..writeByte(10)
      ..write(obj.isDeleted);
  }
}
