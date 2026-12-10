<p align="center">
  <h1 align="center">Void Space</h1>
  <p align="center">
    A minimal, offline-first knowledge space — built for clarity, calm, and focus.
    <br />
    <em>No noise. No gimmicks. Just your thoughts.</em>
  </p>
</p>

---

## Philosophy

Void Space isn't another productivity tool. It's a quiet digital room for your links, notes, and references — designed to stay out of your way.

- **Minimal & calm** — A distraction-free interface that reduces cognitive load.
- **No productivity theater** — Let ideas exist without forcing artificial structure.
- **Privacy-first** — Your data lives on your device. No accounts, no cloud, no tracking.

## Features

### 🧠 Semantic Search
Find your thoughts naturally. Void Space runs a local [all-MiniLM-L6-v2](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2) ONNX model on-device to generate 384-dimensional embeddings, powering cosine-similarity search with automatic keyword fallback.

### ⚡ Frictionless Capture
Share links, text, photos and files to VoidSpace from any app: a strip along the bottom confirms it over the sending app and closes itself. Inside the app, the one field at the top takes a link or a line of text (Keep), and Add brings in a photo or a file.

### 🤖 AI-Powered Analysis
Content is automatically analyzed using Cloudflare Workers AI (Llama 3.2) to extract:
- Smart, contextual **tags**
- A concise **TL;DR** (single sentence)
- A longer **summary** (3–5 sentences)
- Cleaned-up **titles**

Falls back to keyword-based heuristics when AI is unavailable.

### 🔗 Rich Link Metadata
When you save a URL, Void Space scrapes Open Graph metadata (title, description, image) and auto-classifies the link type — `video`, `social`, or generic `link` — based on the domain.

### 🔐 Biometric Lock
Optional biometric/PIN authentication via the `local_auth` package. If the check fails, VoidSpace waits on a lock screen with an Unlock button.

### 🧭 Find or keep interface
One screen and one field (spec in [docs/REDESIGN.md](docs/REDESIGN.md)):
- **Index**: type to find, press Keep to save what you typed; filters for kinds and shelves; everything listed by day, with one older item to revisit
- Search results say why they matched (title, shelf, gist, text, meaning) and highlight the match
- **Item** pages set out as a record: facts, gist, text, editable shelves, related items
- **Vault**: holdings, smart search model, cloud summaries, lock, backup, day/night, Trash
- Black and white, one typeface (Instrument Sans), a highlighter for matches and selection

Screenshots: [docs/screenshots/crafted](docs/screenshots/crafted).

### 📦 Data Portability
Back up and restore your entire vault (items and their files) as one .zip — keep full ownership of your data.


## Tech Stack

| Layer | Technology |
|-------|-----------|
| **Framework** | [Flutter](https://flutter.dev/) 3.10+ / Dart 3.10+ |
| **Local Storage** | [Drift](https://drift.simonbinder.eu) (SQLite, WAL) behind an `ItemRepository`; old Hive vaults are imported once on first launch |
| **State Management** | [Provider](https://pub.dev/packages/provider) |
| **On-Device AI** | [ONNX Runtime](https://pub.dev/packages/onnxruntime) — all-MiniLM-L6-v2 |
| **Cloud AI** | Cloudflare Workers AI — Llama 3.2 |
| **Metadata** | Open Graph scraping via `http` + `html` |
| **Auth** | [local_auth](https://pub.dev/packages/local_auth) — biometric/PIN |
| **UI** | Google Fonts, Staggered Grid, Shimmer, Custom Painters |

## Getting Started

### Prerequisites

- Flutter SDK `3.50.2` (pinned in `.fvmrc`; with FVM run `fvm install && fvm flutter pub get`)
- Dart SDK (bundled with Flutter)
- Android Studio for Android builds (primary platform)

### Installation

```bash
# Clone the repository
git clone https://github.com/naveenxd/VoidSpace.git
cd VoidSpace

# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run
```

### One-time local steps

- Accept Android SDK licenses once: `flutter doctor --android-licenses`.
- Toolchain verified in CI-like conditions: Flutter 3.50.2, AGP 9.3.1, Kotlin 2.4.20, Gradle 9.5.0 (debug and release `--split-per-abi` APKs build). Use a JDK 17+.
- Generated Drift code (`lib/data/db/app_database.g.dart`) is committed; run `dart run build_runner build` only if you change the schema in `lib/data/db/app_database.dart` (and bump `schemaVersion` with a migration).
- `lib/app/secrets.dart` holds the share-service token (see `scripts/gen_secrets.py`); the release keystore password is also committed in `android/app/build.gradle.kts`. Rotate both.
- `flutter analyze` reports ~23 info-level hints (mostly the `material.dart` deprecation), no errors/warnings. Use `--no-fatal-infos` for a zero exit code.
- Not yet checked on a real device: the isolate-based model loading, R8 behaviour at runtime and the launcher shortcut.

### Backup

Profile > Data > Export writes a `.zip` (`vault.json` + all attachments). Import accepts that zip or an old plain `.json` backup.

### ONNX Model (downloaded on demand)

The semantic-search model is **no longer bundled** (the APK dropped by ~87 MB). Only `assets/models/tokenizer.json` ships in the app.

- On first launch the app offers to download the int8-quantized all-MiniLM-L6-v2 (~23 MB, Hugging Face `Xenova/all-MiniLM-L6-v2`). You can skip; search then uses keywords.
- Profile > AI settings: download, re-download or delete the model.
- The download is SHA-256 verified. The expected hash is pinned in `lib/services/model_manager.dart` (`ModelSource.sha256Hex`). (Pinned: `afdb6f1a…`, 22,972,370 bytes; re-run the script if you switch models.)
- The model loads lazily in a background isolate on the first search/save.

### Release builds

```bash
flutter build apk --release --split-per-abi   # or: flutter build appbundle
```

R8 shrinking is on. If `/home/naveenxd/JKSKEYS/...` is missing, release builds fall back to debug signing.

## License

TBD
