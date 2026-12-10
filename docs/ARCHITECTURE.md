# Architecture

```
lib/
  main.dart                 entry points: main (app) and shareMain (Android share/PROCESS_TEXT engine)
  app/                      MaterialApp, routes, feature flags, secrets
  data/
    models/void_item.dart   plain domain model (no persistence annotations)
    db/app_database.dart    Drift schema: items, item_tags  (+ committed app_database.g.dart)
    repositories/           ItemRepository (interface) + DriftItemRepository
    legacy/                 frozen Hive model/adapter + one-time HiveMigrator
    stores/void_store.dart  static facade the UI uses (search, embeddings, trash, purge)
    stores/preferences_store.dart  SharedPreferences wrapper
  services/                 embeddings (isolate worker), model download, AI, backup, stats, share
  services/capture_service  one save path for the index field, Add and the share sheet
  ui/                       Find or keep interface (see docs/REDESIGN.md)
    index/                  the app's one main screen: find-or-keep field, filters, list, selection
    recall/recall_engine    keyword + on-device semantic search with a reason per hit
    item/ vault/            pushed pages (item record, share; vault settings, trash, about)
    kit/                    hanging-label grid (Hang, Line), ItemRow, words, blocks, sheets
    theme/vs_theme.dart     colour roles (day/night), grid and type scale; Instrument Sans in assets/fonts
    vault_model.dart        live item list, shelves, kinds, resurfacing and selection for every screen
```

* **Storage**: SQLite via Drift. Tags live in their own table (ordered), embeddings are float32 BLOBs.
  The share handler runs in a second Flutter engine and opens the same file; WAL + `busy_timeout` make that safe.
* **Migration**: on first launch `HiveMigrator` copies any old Hive `void_items` box into SQLite and
  sets a flag. The Hive file is left untouched as a safety net.
* **Search**: keyword search in memory over active items; if the quantized MiniLM model is installed,
  cosine similarity over stored embeddings is merged in first. Each result carries a "why it matched" label.
* **Model**: not bundled. `ModelManager` downloads and SHA-256 verifies it; `EmbeddingService` loads it lazily in a
  background isolate that owns the ONNX session.
* **Backups**: `BackupService` writes/reads a zip (`vault.json` + `media/`), and still imports legacy `.json`.
* **Tests**: `flutter test` (repository on in-memory SQLite, migration, backup, model download, search).
  `test/tool/screens_test.dart` renders every screen, sheet and both themes to `build/screenshots/` (set `SHOT_DIR`).
  The committed set is in `docs/screenshots/crafted/`, with before/after pairs in its `before-after/` folder.
