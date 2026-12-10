import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/data/db/app_database.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/repositories/drift_item_repository.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/services/vault_stats.dart';

VoidItem it(String id, String type, {String? path}) =>
    VoidItem(id: id, type: type, content: 'c$id', title: 't', createdAt: DateTime(2026), imageUrl: path);

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('stats'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('counts types and measures real attachment bytes', () async {
    final f = File('${tmp.path}/a.bin')..writeAsBytesSync(List.filled(2048, 1));
    final s = await VaultStats.compute([
      it('1', 'link', path: 'https://x/y.png'),
      it('2', 'note'),
      it('3', 'image', path: f.path),
      it('4', 'pdf', path: '${tmp.path}/missing.pdf'),
    ]);
    expect([s.total, s.links, s.notes, s.images, s.files], [4, 1, 1, 1, 1]);
    expect(s.attachmentBytes, 2048);
    expect(s.storageLabel, '2.0 KB');
  });

  test('formatBytes picks sensible units', () {
    expect(VaultStats.formatBytes(12), '12 B');
    expect(VaultStats.formatBytes(5 * 1024 * 1024), '5.0 MB');
  });

  test('purgeAll removes items and their attachment files', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    VoidStore.useRepository(DriftItemRepository(db));
    final f = File('${tmp.path}/keep.bin')..writeAsBytesSync([1]);
    await VoidStore.addRaw([it('1', 'image', path: f.path), it('2', 'note')]);
    expect(await VoidStore.purgeAll(), 2);
    expect(f.existsSync(), isFalse);
    expect(await VoidStore.all(includeDeleted: true), isEmpty);
  });
}
