# VoidSpace — From-Scratch Redesign (`revival`)

## 1. Product Concept
VoidSpace is an **offline-first personal knowledge vault** for researchers, builders, and collectors who save links, notes, images, PDFs, and files—and want to **find them by meaning** without cloud lock-in.

- **Core Loop:** **Capture** (1-tap multi-modal sheet or OS share intent) → **Distill** (on-device ONNX embeddings + AI title/TL;DR/tags) → **Find & Revisit** (semantic search, "Rediscover" archive strip, and "Related in Vault" connections).
- **Design Direction ("Archival Index & Quiet Studio"):** Replaces the generic drawer + dark masonry grid with an editorial, high-craft studio interface. Warm alabaster paper (`#F6F4EF`) in light mode, obsidian ink (`#0B0D10`) in dark mode, paired with **Deep Teal** (`#0F5C58` / `#2DD4BF`) and **Burnished Saffron** (`#D9822B` / `#F59E0B`), `DM Serif Display` headings, `Plus Jakarta Sans` UI copy, and `JetBrains Mono` metadata.

## 2. Information Architecture & Navigation
Instead of a hidden `Drawer` + bottom search bar, VoidSpace uses a **3-Tab Floating Studio Dock** with a **Center Quick-Capture (+)**:

1. **Vault (Home)** — Editorial greeting, "Rediscover" horizontal archive strip, type filter rail (`All`, `Links`, `Notes`, `Images`, `Files`), tag filter sheet, view-mode toggle (Stream vs. Grid), and long-press multi-select batch actions.
2. **Search (Discover)** — Dedicated semantic + keyword search studio. Shows live `Semantic + Keyword` engine badge, topic tag cloud, and type shortcuts when empty; ranked results when querying.
3. **Capture (+)** — Center elevated action opening a multi-modal capture sheet: Quick Note, Save Link (with auto-paste & metadata fetch), Pick Image, and Import File/PDF.
4. **Studio (Settings & Identity)** — Replaces the old drawer and buried profile. Houses user identity, vault composition bar, on-device neural index status & rebuild trigger, biometric lock, theme toggle, JSON export/import, Trash Bin access, and About.

## 3. Screen-by-Screen Intent
- **Splash (`splash_screen.dart`):** Architectural emblem reveal, Hive/Preferences/ONNX initialization progress, biometric lock gate, and retry fallback.
- **Onboarding (`onboarding_screen.dart`):** 4-step interactive flow (Capture Anything, Offline-First Privacy, Semantic Discovery, Personalize Vault with name/avatar).
- **Home / Studio Shell (`home_screen.dart`):** Hosts the 3-tab dock (`Vault`, `Search`, `Studio`), center `+` capture trigger, and contextual multi-select bar.
- **Capture Sheet (`manual_entry_overlay.dart`):** Multi-modal capture for notes, links, images, and files with duplicate detection and AI/metadata enrichment.
- **Item Detail (`item_detail_screen.dart`):** Type-aware hero header, AI TL;DR & summary card, inline tag management, edit mode, "Related in Vault" semantic recommendations, external open, and multi-format Share sheet (PDF, Markdown, Text, Original File, Link).
- **Trash (`trash_screen.dart`):** Soft-deleted items with one-tap restore, multi-select permanent delete, and empty trash confirmation.
- **Profile / Studio (`profile_screen.dart`) & About (`about_screen.dart`):** Vault analytics, neural index rebuild, biometric lock, theme, backup/restore, and colophon.
- **Share Loader (`share_loader_screen.dart`):** Fast, calm capture overlay for Android `PROCESS_TEXT` and `ACTION_SEND` intents.
