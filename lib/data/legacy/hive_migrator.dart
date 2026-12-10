import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/void_item.dart';
import '../repositories/item_repository.dart';
import 'legacy_item.dart';

/// One-time import of items stored by older (Hive-based) versions.
/// The Hive box file is left on disk, so nothing is lost if this ever fails.
class HiveMigrator {
  static const _boxName = 'void_items';
  static const _doneKey = 'hive_migrated_v1';

  static Future<int> run(ItemRepository repo, {Future<void> Function()? initHive}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_doneKey) ?? false) return 0;

      await (initHive ?? Hive.initFlutter)();
      if (!await Hive.boxExists(_boxName)) {
        await prefs.setBool(_doneKey, true);
        return 0;
      }
      if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(LegacyVoidItemAdapter());
      final box = await Hive.openBox<LegacyVoidItem>(_boxName);
      final items = box.values
          .map((l) => VoidItem(
                id: l.id,
                type: l.type,
                content: l.content,
                title: l.title,
                summary: l.summary,
                imageUrl: l.imageUrl,
                tldr: l.tldr,
                createdAt: l.createdAt,
                tags: l.tags,
                embedding: l.embedding,
                isDeleted: l.isDeleted,
              ))
          .toList();
      await repo.upsertMany(items);
      await box.close();
      await prefs.setBool(_doneKey, true);
      debugPrint('HiveMigrator: imported ${items.length} items');
      return items.length;
    } catch (e, st) {
      // Never block startup; the flag stays unset so the next launch retries.
      debugPrint('HiveMigrator failed: $e\n$st');
      return 0;
    }
  }
}
