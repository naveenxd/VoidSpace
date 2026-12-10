import '../models/void_item.dart';

/// Storage-agnostic access to saved items. The app talks to this interface
/// (through `VoidStore`), never to a database directly.
abstract class ItemRepository {
  Future<List<VoidItem>> all({bool includeDeleted = false});
  Future<List<VoidItem>> trash();
  Future<VoidItem?> byId(String id);
  Future<Set<String>> ids();
  Future<int> count();

  /// Insert or replace by id.
  Future<void> upsert(VoidItem item);
  Future<void> upsertMany(Iterable<VoidItem> items);

  Future<void> setDeleted(Set<String> ids, bool deleted);
  Future<void> deletePermanently(Set<String> ids);
  Future<void> clear();

  /// True if an equivalent active item already exists.
  Future<bool> isDuplicate(VoidItem item);

  /// Active items, newest first. Emits again after every change made through
  /// this repository instance.
  Stream<List<VoidItem>> watchActive();
}
