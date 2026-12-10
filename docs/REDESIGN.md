# VoidSpace, from scratch: Drop & Recall

## What it is for

VoidSpace is a pocket memory. You throw in the things you mean to come back to: a link from a feed,
a thought on the bus, a screenshot, a PDF. Weeks later you ask for it by roughly what it was about,
and it comes back. Everything stays on the phone; the search model runs on the phone.

**Who**: one person, phone in hand, saving in two-second bursts from other apps and
retrieving in short, slightly impatient sessions. Not a note-taking power user and not a team.

**Core loop**: three verbs, and the app is organised around them instead of around a gallery.

| Verb | Moment | Where it lives |
|------|--------|----------------|
| **Drop** | "keep this" | Android share sheet, the Drop bar on Stream, the Quick note shortcut |
| **Recall** | "where was that thing about…" | Recall tab: one question field, results explain why they matched |
| **Revisit** | "oh, I saved that" | Resurfaced item on Stream, Related items in every item view |

The old app was a masonry wall of cards with a drawer. A wall is good for browsing a mood board,
bad for "I saved it last Tuesday" and bad for "find the one about WAL mode". The new structure
treats time and questions as the two ways in.

## Information architecture

```
Shell (bottom navigation, 3 places)
├── Stream     everything, newest first, on a time spine grouped by day
│   ├── Resurfaced: one older item a day, Revisit or Not now
│   ├── Drop bar: write/paste, Photo, File  → Capture sheet
│   └── long-press → selection: Shelve, Trash
├── Recall     ask the vault
│   ├── no query: Kinds (Links/Notes/Images/Files with counts), Shelves (tags), Recent questions
│   ├── query: results with a reason ("same idea", "in title", "on shelf #db")
│   └── Kind / Shelf → Collection screen (rename or dissolve a shelf)
└── Vault      the library itself
    ├── what's in it (composition bar, size on disk)
    ├── Smart search model, Cloud summaries, Lock, Backup, Appearance
    ├── Trash, About
    └── Erase everything
Item view (pushed from anywhere): reader + gist + shelves + related + actions
Capture sheet (modal from Drop bar / shortcut)
Onboarding (first run) → setup choices inline
Splash / lock gate
Share drop (separate engine for the Android share sheet)
```

Tags are called **shelves** in the interface: a plain word for "things kept together".
Types are called **kinds**.

## Navigation model

- A three-place bottom bar: Stream, Recall, Vault. Each keeps its scroll state (IndexedStack).
- The drawer is gone. Settings, Trash and About are inside Vault, where people look for
  "the app's own stuff".
- Item view and Collection are pushed pages with a back arrow. Capture is a sheet, because it
  is a short interruption you return from.
- Android back: closes selection first, then returns to Stream, then exits.

## Visual system

- **Type**: Bricolage Grotesque for titles and day headers (the voice), Instrument Sans for
  everything you read and tap. Both bundled, no network.
- **Colour**, light ("Mist") is the default; dark ("Night") follows the same roles.

  | Role | Mist | Night |
  |------|------|-------|
  | ground | `#EEEDF3` | `#16141F` |
  | sheet | `#FFFFFF` | `#211E2E` |
  | ink | `#1D1A2B` | `#ECEAF4` |
  | slate (secondary) | `#625E77` | `#9C98B0` |
  | rule | `#DAD7E4` | `#312D42` |
  | signal (the one action colour) | `#4A36F5` | `#9A8CFF` |

  Kind marks: link teal, note amber, image rose, file moss. Kind colour appears only on the
  spine node and kind glyph, never as a fill behind text.
- **Signature**: the time spine on Stream. Times sit in a left gutter, each item hangs off a
  node coloured by its kind, days are set large. Everything else stays quiet.
- No card wall. Rows on a spine, one Resurfaced panel, grouped settings.

## Screen by screen

**Splash / lock**: the mark and wordmark. If the vault is locked, it stays here with an Unlock
button until the fingerprint check passes, instead of bouncing.

**Onboarding**: three pages that use the real row and search components as illustrations
(Drop, Recall, Stays here), then a setup page: your name, and whether to fetch the smart search
model now. One primary button per page.

**Stream (home)**: title and today's date, Resurfaced panel (older than a week, one per day),
day groups on the time spine, Drop bar pinned above the navigation. Long-press any row to select;
the Drop bar turns into a selection bar (Shelve, Trash, Cancel). Pull to refresh.

**Capture sheet**: a big writing field that tells you what it will save as while you type
("Link from sqlite.org", "Note, 3 lines"). Paste, Photo and File are one tap each. Photos and
files are copied into the vault and analysed the same way as shared ones. Duplicate drops say
so plainly.

**Recall**: one field, "Ask your vault". Below it, a line telling you how it searches (by meaning
and keywords, or keywords only with a link to get the model). Empty: Kinds grid with counts,
Shelves with counts, Recent questions. With a query: result rows, each with the reason it
matched; meaning-matches are marked in the signal colour.

**Collection** (a kind or a shelf): name, count, rows. For shelves: Rename (rewrites the tag on
every item) and Dissolve (removes the tag, keeps the items).

**Item view**: kind and source line, large title (tap to edit), primary open action for links
and files, the gist as a pull-quote, note body as readable text with Edit, shelves inline with
Add, Related items from the embedding index, and a bottom toolbar: Share, Re-read (AI refresh),
Trash. Share opens an options sheet (text, Markdown, PDF, web page, original file).

**Vault (settings)**: "XD's vault", what it holds as a composition bar with counts and disk size,
then grouped rows: Smart search model (state, progress, get/remove), Cloud summaries (what is
sent and where), Lock, Export and Import backup, Appearance (Mist / Night), Trash with count,
About, Erase everything.

**Trash**: rows with Restore; Empty trash and Restore all at the top; confirmation before
permanent deletion.

**About**: what VoidSpace is, what stays on the device, version, the stack, the developer.

**Share drop**: a compact sheet at the bottom of the screen over the sending app: "Dropping…",
then "Dropped: <title>" or "Already in your vault", then it closes itself.
