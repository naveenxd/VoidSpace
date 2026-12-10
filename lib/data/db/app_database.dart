import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Float32 little-endian BLOB <-> List<double> (1.5 KB per 384-d vector
/// instead of ~7 KB of JSON text).
class EmbeddingConverter extends TypeConverter<List<double>, Uint8List> {
  const EmbeddingConverter();

  @override
  List<double> fromSql(Uint8List fromDb) =>
      fromDb.buffer.asFloat32List(fromDb.offsetInBytes, fromDb.lengthInBytes ~/ 4).toList();

  @override
  Uint8List toSql(List<double> value) => Float32List.fromList(value).buffer.asUint8List();
}

@TableIndex(name: 'items_created_idx', columns: {#createdAt})
@TableIndex(name: 'items_deleted_idx', columns: {#isDeleted})
class Items extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get content => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get summary => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get tldr => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  BlobColumn get embedding => blob().map(const EmbeddingConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'item_tags_tag_idx', columns: {#tag})
class ItemTags extends Table {
  TextColumn get itemId => text().references(Items, #id, onDelete: KeyAction.cascade)();
  TextColumn get tag => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {itemId, tag};
}

@DriftDatabase(tables: [Items, ItemTags])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static QueryExecutor _open() => driftDatabase(
        name: 'void_space',
        native: DriftNativeOptions(
          setup: (db) {
            // The share handler runs in a second Flutter engine and opens the
            // same file: WAL + busy timeout keep both writers happy.
            db.execute('PRAGMA journal_mode=WAL;');
            db.execute('PRAGMA busy_timeout=5000;');
          },
        ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
