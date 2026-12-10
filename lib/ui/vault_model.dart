import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/void_item.dart';
import '../data/stores/preferences_store.dart';
import '../data/stores/void_store.dart';
import 'kit/kind.dart';

/// Live view of the vault shared by every screen: items, shelves, kinds,
/// the daily resurfaced item and multi-selection.
class VaultModel extends ChangeNotifier {
  VaultModel({bool listen = true}) {
    if (listen) _sub = VoidStore.watch().listen(_set, onError: (_) {});
    refresh();
  }

  StreamSubscription<List<VoidItem>>? _sub;
  List<VoidItem> _items = const [];
  bool _loading = true;

  List<VoidItem> get items => _items;
  bool get loading => _loading;
  bool get isEmpty => _items.isEmpty;

  void _set(List<VoidItem> items) {
    _items = [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _loading = false;
    _selected.removeWhere((id) => !_items.any((i) => i.id == id));
    notifyListeners();
  }

  /// Re-read from storage (the share handler writes from another engine).
  Future<void> refresh() async {
    try {
      _set(await VoidStore.all());
    } catch (_) {
      _loading = false;
      notifyListeners();
    }
  }

  VoidItem? byId(String id) {
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Shelf name -> item count, most used first.
  List<MapEntry<String, int>> get shelves {
    final m = <String, int>{};
    for (final i in _items) {
      for (final t in i.tags) {
        m[t] = (m[t] ?? 0) + 1;
      }
    }
    return m.entries.toList()
      ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.toLowerCase().compareTo(b.key.toLowerCase()));
  }

  Map<Kind, int> get kindCounts {
    final m = {for (final k in Kind.values) k: 0};
    for (final i in _items) {
      m[Kind.of(i)] = m[Kind.of(i)]! + 1;
    }
    return m;
  }

  List<VoidItem> ofKind(Kind k) => _items.where((i) => Kind.of(i) == k).toList();
  List<VoidItem> onShelf(String s) => _items.where((i) => i.tags.contains(s)).toList();

  // Resurfacing ------------------------------------------------------------

  static String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// One item older than a week, stable for the whole day; null when there is
  /// nothing old enough or it was dismissed today.
  VoidItem? resurfaced([DateTime? now]) {
    final n = now ?? DateTime.now();
    if (PreferencesStore.resurfaceHiddenOn == dayKey(n)) return null;
    final old = _items.where((i) => n.difference(i.createdAt).inDays >= 7).toList();
    if (old.isEmpty) return null;
    final seed = n.year * 400 + n.month * 31 + n.day;
    return old[seed % old.length];
  }

  Future<void> hideResurfacedToday() async {
    await PreferencesStore.hideResurfaceOn(dayKey(DateTime.now()));
    notifyListeners();
  }

  // Selection --------------------------------------------------------------

  final Set<String> _selected = {};
  Set<String> get selected => _selected;
  bool get selecting => _selected.isNotEmpty;

  void toggle(String id) {
    _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
    notifyListeners();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  Future<int> trashSelected() async {
    final n = _selected.length;
    await VoidStore.deleteMany({..._selected});
    _selected.clear();
    await refresh();
    return n;
  }

  Future<int> shelveSelected(String shelf) async {
    final name = shelf.trim();
    final targets = _items.where((i) => _selected.contains(i.id) && !i.tags.contains(name)).toList();
    for (final i in targets) {
      await VoidStore.update(i.copyWith(tags: [...i.tags, name]));
    }
    final n = _selected.length;
    _selected.clear();
    await refresh();
    return n;
  }

  // Shelves ----------------------------------------------------------------

  Future<void> renameShelf(String from, String to) async {
    final name = to.trim();
    if (name.isEmpty || name == from) return;
    for (final i in onShelf(from)) {
      final tags = <String>[];
      for (final t in i.tags) {
        final v = t == from ? name : t;
        if (!tags.contains(v)) tags.add(v);
      }
      await VoidStore.update(i.copyWith(tags: tags));
    }
    await refresh();
  }

  Future<void> dissolveShelf(String shelf) async {
    for (final i in onShelf(shelf)) {
      await VoidStore.update(i.copyWith(tags: i.tags.where((t) => t != shelf).toList()));
    }
    await refresh();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
