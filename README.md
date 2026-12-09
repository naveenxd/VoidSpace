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
Save links, text, and images instantly from any app using Android's native Share Intent. A dedicated share entry point (`shareMain`) launches a lightweight floating orb UI — so saving content feels instantaneous.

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
Optional biometric/PIN authentication via the `local_auth` package. The lock screen prompt reads *"Handshake required to enter the void."*

### 🎨 Polished UI
- Staggered grid layout with shimmer loading states
- Inline editing for titles, tags, and notes
- Custom animations and pull-to-refresh
- Dark/Light mode with system detection
- Onboarding flow with profile setup
- Custom painters and glass-morphism effects

### 📦 Data Portability
Import and export your entire vault as JSON — keep full ownership of your data.


## Tech Stack

| Layer | Technology |
|-------|-----------|
| **Framework** | [Flutter](https://flutter.dev/) 3.10+ / Dart 3.10+ |
| **Local Storage** | [Hive](https://pub.dev/packages/hive) — fast, encrypted NoSQL |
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
- The Hive adapter (`lib/data/models/void_item.g.dart`) is committed, so `build_runner` is only needed if you change the models.
- `lib/app/secrets.dart` holds the share-service token (see `scripts/gen_secrets.py`); the release keystore password is also committed in `android/app/build.gradle.kts`. Rotate both.
- `flutter analyze` still reports about 48 info-level deprecation hints (`package:flutter/material.dart`); no errors or warnings. Use `flutter analyze --no-fatal-infos` for a zero exit code.
- Nothing Android-side has been build-verified (the sandbox had no Android SDK): R8/proguard, app shortcut (`MainActivity.kt`), isolate model loading. Run `flutter build apk --debug`, then a smoke test.

### ONNX Model (downloaded on demand)

The semantic-search model is **no longer bundled** (the APK dropped by ~87 MB). Only `assets/models/tokenizer.json` ships in the app.

- On first launch the app offers to download the int8-quantized all-MiniLM-L6-v2 (~23 MB, Hugging Face `Xenova/all-MiniLM-L6-v2`). You can skip; search then uses keywords.
- Profile > AI settings: download, re-download or delete the model.
- The download is SHA-256 verified. **One-time maintainer step:** run `scripts/pin_model_hash.sh` and commit the pinned hash in `lib/services/model_manager.dart` (`ModelSource.sha256Hex`). (Already pinned in this branch: `afdb6f1a…`, 22,972,370 bytes.)
- The model loads lazily in a background isolate on the first search/save.

### Release builds

```bash
flutter build apk --release --split-per-abi   # or: flutter build appbundle
```

R8 shrinking is on. If `/home/naveenxd/JKSKEYS/...` is missing, release builds fall back to debug signing.

## License

TBD
