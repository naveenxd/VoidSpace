import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/data/db/app_database.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/repositories/drift_item_repository.dart';

VoidItem item(String id,
        {String type = 'note', String content = 'c', String title = 't', List<String> tags = const [], DateTime? at, List<double>? emb, bool deleted = false}) =>
    VoidItem(id: id, type: type, content: content, title: title, createdAt: at ?? DateTime(2026, 1, 1), tags: tags, embedding: emb, isDeleted: deleted);

void main() {
  late AppDatabase db;
  late DriftItemRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftItemRepository(db);
  });
  tearDown(() => db.close());

  test('stores and reads back every field, tags keep their order', () async {
    final i = item('1', tags: ['zeta', 'alpha', 'mid'], emb: [0.25, -0.5, 1.0], at: DateTime(2026, 3, 4, 5, 6, 7))
        .copyWith(summary: 'sum', tldr: 'tl', imageUrl: '/p/x.png');
    await repo.upsert(i);
    final r = (await repo.all()).single;
    expect(r.tags, ['zeta', 'alpha', 'mid']);
    expect(r.embedding, [0.25, -0.5, 1.0]);
    expect([r.summary, r.tldr, r.imageUrl, r.type, r.content, r.title], ['sum', 'tl', '/p/x.png', 'note', 'c', 't']);
    expect(r.createdAt, DateTime(2026, 3, 4, 5, 6, 7));
  });

  test('upsert replaces tags rather than accumulating them', () async {
    await repo.upsert(item('1', tags: ['a', 'b']));
    await repo.upsert(item('1', tags: ['c']));
    expect((await repo.byId('1'))!.tags, ['c']);
  });

  test('orders newest first; trash is separate; restore works', () async {
    await repo.upsertMany([
      item('old', at: DateTime(2025)),
      item('new', at: DateTime(2026)),
      item('gone', at: DateTime(2027), deleted: true),
    ]);
    expect((await repo.all()).map((e) => e.id), ['new', 'old']);
    expect((await repo.trash()).map((e) => e.id), ['gone']);
    expect((await repo.all(includeDeleted: true)).length, 3);
    await repo.setDeleted({'gone'}, false);
    expect((await repo.trash()), isEmpty);
    await repo.setDeleted({'new', 'old'}, true);
    expect((await repo.all()).map((e) => e.id), ['gone']);
  });

  test('permanent delete removes item and its tags; clear empties all', () async {
    await repo.upsertMany([item('1', tags: ['x']), item('2', tags: ['y'])]);
    await repo.deletePermanently({'1'});
    expect(await repo.ids(), {'2'});
    expect(await db.select(db.itemTags).get(), hasLength(1));
    await repo.clear();
    expect(await repo.count(), 0);
    expect(await db.select(db.itemTags).get(), isEmpty);
  });

  test('duplicate detection matches the old rules', () async {
    await repo.upsertMany([
      item('1', type: 'link', content: 'https://a.com'),
      item('2', type: 'image', title: 'p.png', content: 'IMAGE • 1MB'),
      item('3', type: 'note', content: 'gone', deleted: true),
    ]);
    expect(await repo.isDuplicate(item('x', type: 'link', content: '  https://a.com ')), isTrue);
    expect(await repo.isDuplicate(item('x', type: 'link', content: 'https://b.com')), isFalse);
    expect(await repo.isDuplicate(item('x', type: 'image', title: 'p.png', content: 'IMAGE • 1MB')), isTrue);
    expect(await repo.isDuplicate(item('x', type: 'image', title: 'q.png', content: 'IMAGE • 1MB')), isFalse);
    expect(await repo.isDuplicate(item('x', type: 'note', content: 'gone')), isFalse); // trashed doesn't count
  });

  test('watchActive re-emits after writes', () async {
    final emissions = <List<String>>[];
    final sub = repo.watchActive().listen((l) => emissions.add(l.map((e) => e.id).toList()));
    await pumpEventQueue();
    await repo.upsert(item('1'));
    await pumpEventQueue();
    await repo.upsert(item('2', at: DateTime(2027)));
    await pumpEventQueue();
    await sub.cancel();
    expect(emissions.last, ['2', '1']);
  });
}
