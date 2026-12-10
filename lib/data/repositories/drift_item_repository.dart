import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../models/void_item.dart';
import 'item_repository.dart';

class DriftItemRepository implements ItemRepository {
  DriftItemRepository(this._db);
  final AppDatabase _db;

  static const _fileLike = {'file', 'image', 'video', 'pdf', 'document'};

  // ---- reads -----------------------------------------------------------

  Future<List<VoidItem>> _load(Expression<bool> Function($ItemsTable t)? where) async {
    final q = _db.select(_db.items)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    if (where != null) q.where(where);
    final rows = await q.get();
    if (rows.isEmpty) return const [];

    final tagRows = await (_db.select(_db.itemTags)
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    final tagsById = <String, List<String>>{};
    for (final t in tagRows) {
      (tagsById[t.itemId] ??= []).add(t.tag);
    }
    return rows.map((r) => _toModel(r, tagsById[r.id] ?? const [])).toList();
  }

  VoidItem _toModel(Item r, List<String> tags) => VoidItem(
        id: r.id,
        type: r.type,
        content: r.content,
        title: r.title,
        summary: r.summary,
        imageUrl: r.imageUrl,
        tldr: r.tldr,
        createdAt: r.createdAt,
        tags: List<String>.unmodifiable(tags),
        embedding: r.embedding,
        isDeleted: r.isDeleted,
      );

  @override
  Future<List<VoidItem>> all({bool includeDeleted = false}) =>
      _load(includeDeleted ? null : (t) => t.isDeleted.equals(false));

  @override
  Future<List<VoidItem>> trash() => _load((t) => t.isDeleted.equals(true));

  @override
  Future<VoidItem?> byId(String id) async {
    final list = await _load((t) => t.id.equals(id));
    return list.isEmpty ? null : list.first;
  }

  @override
  Future<Set<String>> ids() async =>
      (await (_db.selectOnly(_db.items)..addColumns([_db.items.id])).map((r) => r.read(_db.items.id)!).get()).toSet();

  @override
  Future<int> count() async {
    final c = _db.items.id.count();
    final row = await (_db.selectOnly(_db.items)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }

  @override
  Stream<List<VoidItem>> watchActive() {
    // Re-query whenever either table changes.
    return _db
        .customSelect('SELECT 1', readsFrom: {_db.items, _db.itemTags})
        .watch()
        .asyncMap((_) => all());
  }

  // ---- writes ----------------------------------------------------------

  ItemsCompanion _companion(VoidItem i) => ItemsCompanion(
        id: Value(i.id),
        type: Value(i.type),
        content: Value(i.content),
        title: Value(i.title),
        summary: Value(i.summary),
        imageUrl: Value(i.imageUrl),
        tldr: Value(i.tldr),
        createdAt: Value(i.createdAt),
        isDeleted: Value(i.isDeleted),
        embedding: Value(i.embedding != null && i.embedding!.isNotEmpty ? i.embedding : null),
      );

  Future<void> _write(Iterable<VoidItem> items) async {
    await _db.batch((b) {
      for (final i in items) {
        b.insert(_db.items, _companion(i), mode: InsertMode.insertOrReplace);
        b.deleteWhere(_db.itemTags, (t) => t.itemId.equals(i.id));
        var pos = 0;
        for (final tag in i.tags.toSet()) {
          b.insert(
            _db.itemTags,
            ItemTagsCompanion.insert(itemId: i.id, tag: tag, position: Value(pos++)),
            mode: InsertMode.insertOrReplace,
          );
        }
      }
    });
  }

  @override
  Future<void> upsert(VoidItem item) => _write([item]);

  @override
  Future<void> upsertMany(Iterable<VoidItem> items) => _write(items);

  @override
  Future<void> setDeleted(Set<String> ids, bool deleted) async {
    if (ids.isEmpty) return;
    await (_db.update(_db.items)..where((t) => t.id.isIn(ids)))
        .write(ItemsCompanion(isDeleted: Value(deleted)));
  }

  @override
  Future<void> deletePermanently(Set<String> ids) async {
    if (ids.isEmpty) return;
    await _db.transaction(() async {
      await (_db.delete(_db.itemTags)..where((t) => t.itemId.isIn(ids))).go();
      await (_db.delete(_db.items)..where((t) => t.id.isIn(ids))).go();
    });
  }

  @override
  Future<void> clear() => _db.transaction(() async {
        await _db.delete(_db.itemTags).go();
        await _db.delete(_db.items).go();
      });

  @override
  Future<bool> isDuplicate(VoidItem item) async {
    final q = _db.select(_db.items)
      ..where((t) => t.isDeleted.equals(false) & t.type.equals(item.type))
      ..limit(1);
    if (item.type == 'link' || item.type == 'note') {
      final needle = item.content.trim();
      final rows = await (_db.select(_db.items)
            ..where((t) => t.isDeleted.equals(false) & t.type.equals(item.type)))
          .get();
      return rows.any((r) => r.content.trim() == needle);
    }
    if (_fileLike.contains(item.type)) {
      q.where((t) => t.title.equals(item.title) & t.content.equals(item.content));
      return (await q.get()).isNotEmpty;
    }
    return false;
  }
}
