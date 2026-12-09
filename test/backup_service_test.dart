import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/services/backup_service.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('backup_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  VoidItem note(String id) => VoidItem(
      id: id, type: 'note', content: 'hello $id', title: 'T$id', createdAt: DateTime(2026, 1, 2), tags: ['a', 'b'], embedding: [0.1, 0.2]);

  test('round-trips items and attachments', () async {
    final img = File('${tmp.path}/pic.png')..writeAsBytesSync([1, 2, 3, 4]);
    final items = [
      note('1'),
      note('2').copyWith(type: 'image', imageUrl: img.path),
      note('3').copyWith(type: 'link', imageUrl: 'https://example.com/x.png'),
    ];
    final bytes = BackupService.encode(items);
    final out = Directory('${tmp.path}/restored');
    final restored = await BackupService.decode(bytes, out);

    expect(restored.map((e) => e.id), ['1', '2', '3']);
    expect(restored[0].tags, ['a', 'b']);
    expect(restored[0].embedding, [0.1, 0.2]);
    expect(restored[1].imageUrl, isNot(img.path));
    expect(File(restored[1].imageUrl!).readAsBytesSync(), [1, 2, 3, 4]);
    expect(restored[2].imageUrl, 'https://example.com/x.png');
  });

  test('still imports legacy JSON backups', () async {
    final legacy = utf8.encode(jsonEncode([note('9').toJson()]));
    final restored = await BackupService.decode(legacy, Directory('${tmp.path}/m'));
    expect(restored.single.id, '9');
  });

  test('rejects arbitrary data', () async {
    expect(() => BackupService.decode([0, 1, 2, 3], Directory('${tmp.path}/m')), throwsA(anything));
  });
}
