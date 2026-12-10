import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_space/data/db/app_database.dart';
import 'package:void_space/data/legacy/hive_migrator.dart';
import 'package:void_space/data/legacy/legacy_item.dart';
import 'package:void_space/data/repositories/drift_item_repository.dart';

void main() {
  late Directory dir;
  late AppDatabase db;
  late DriftItemRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('hive_mig');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftItemRepository(db);
  });
  tearDown(() async {
    await db.close();
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  test('imports an old Hive vault once, keeping tags, embeddings and trash state', () async {
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(LegacyVoidItemAdapter());
    final box = await Hive.openBox<LegacyVoidItem>('void_items');
    await box.put(
        'a',
        LegacyVoidItem(
            id: 'a', type: 'link', content: 'https://x.dev', title: 'X', createdAt: DateTime(2025, 5, 5), tags: ['dev', 'web'], embedding: [0.5, 0.25]));
    await box.put('b', LegacyVoidItem(id: 'b', type: 'note', content: 'n', title: 'N', createdAt: DateTime(2025, 6, 6), isDeleted: true));
    await box.close();

    final n = await HiveMigrator.run(repo, initHive: () async => Hive.init(dir.path));
    expect(n, 2);
    final a = (await repo.byId('a'))!;
    expect(a.tags, ['dev', 'web']);
    expect(a.embedding, [0.5, 0.25]);
    expect((await repo.trash()).map((e) => e.id), ['b']);

    // Second run does nothing.
    expect(await HiveMigrator.run(repo, initHive: () async => Hive.init(dir.path)), 0);
  });

  test('fresh install (no Hive box) migrates nothing and does not fail', () async {
    expect(await HiveMigrator.run(repo, initHive: () async => Hive.init(dir.path)), 0);
    expect(await repo.count(), 0);
  });
}
