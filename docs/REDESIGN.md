# VoidSpace: Find or keep

VoidSpace keeps the links, notes, photos and files you send it, on the phone, and finds them again.
This document is the design spec. It replaces "Drop & Recall" (commit 07fd711).

## Why the last version went

"Drop & Recall" read as generated. Concretely:

- Indigo primary, soft rounded cards, pill buttons, icons in tinted squares, four kind hues.
- Chatty copy: "You dropped this 8 days ago", "2 drops", "Ask your vault".
- Big friendly headings on every screen, and the same padding everywhere.
- Three tabs (Stream, Recall, Vault) for what is one job. Recall was a second list of the
  same things with a search box on top, and Stream had a capture sheet of its own.

Stream / Recall / Vault did not survive review. Finding and keeping start the same way, with
something typed, so they share one field.

## Structure

```
Index (the app)
├── top line      count ("7 kept", "2 of 7, by words", "2 selected")       Vault
├── the field     Find or keep ......................................... Add | Keep
├── under it      filters: All, Links, Notes, Images, Files, Shelves
│                 or, while typing, what Keep would save ("Keep saves a link to sqlite.org")
└── list          no text: Revisit row, then everything by day
                  text: matches, each with why it matched (Title, Shelf, Gist, Text, Meaning)
Item              record: title, facts (Kind, From, File, Kept, Shelves), gist, text, Related
Vault             holdings sentence, then settings groups: You, Search, Privacy, Backup, Display, More
Trash, About      same grid
Onboarding        one page: two sentences, name, smart search, cloud summaries, Start
Splash / lock     the field's rule draws across, then the index takes its place
Share strip       a bottom strip over the sending app: Keeping, Kept, Already, Failed
```

Typing filters the list as you type. Keep saves the text as a link or a note. Add brings in a
photo or a file, or pastes. Long-press selects; the top line changes to Shelve, Trash, Done.

## Visual language

**Point of view.** A plain index. Black and white do all the work. One device sets out every
screen: a label hanging in a fixed left column, content to its right. A highlighter marks what
you are looking at, and nothing else gets colour.

**Colour roles**

| Role | Day | Night | Used for |
|------|-----|-------|----------|
| paper | `#FFFFFF` | `#000000` | ground; there are no surfaces on top of it |
| ink | `#000000` | `#FFFFFF` | text, the field rule, the one solid button per view |
| grey | `#6F6F6F` | `#8F8F8F` | secondary text, inactive words |
| faint | `#BDBDBD` | `#474747` | disabled, counts on inactive filters |
| mark | `#FFE94D` | `#FFE14D` | search matches in text (black text on it in both themes) |
| wash | `#FFF4A8` | `#3B3510` | selected rows; a just-kept row starts on it and fades |
| danger | `#C8102E` | `#FF6B6B` | Trash, Erase, failure |

No kind colours and no tinted backgrounds. Pure black and white, not tinted near-blacks.

**Type.** One family, Instrument Sans, three weights (400, 500, 600). Five sizes: 12.5 (labels,
metadata), 15 (body, words), 17 (titles, reading), 22 (the field), 30 (an item's title). Times,
counts and dates use tabular figures. Sentence case everywhere. No all-caps, no monospace, no
tracked eyebrows.

**Grid.** 20 margin, 60 label column, 14 gap: content starts at 94. Labels sit on the first line
of what they label. A day label appears once, on the first row of that day. A group label appears
once, on the first line of its group. Spacing varies on purpose: 2 between title and meta, 18
between rows, 18 more between days and groups.

**Edges.** No cards, no shadows, no radius. There are two lines: the field's 2 px ink rule, and
the 2 px ink top edge of a sheet. The item toolbar has a faint 1 px rule.

**Controls.** Actions are words (15/600). Primary actions are in ink, secondary ones in grey,
destructive ones in danger. Each view has at most one solid block: Keep, Open, Start, Unlock, or
the confirm in a sheet. Toggles are the words On and Off, with no switch track.

**Icons.** One: the back arrow. Everything else is a word. Pictures of items are square and
show as 40 px thumbnails in lists.

**Motion.** It answers an action and shows what changed:
- Splash: the field rule draws left to right (700 ms) and the index takes its place in that spot.
- Keep: the new row lands at the top on the wash, which fades over 1.8 s.
- Selection: the row's wash comes in at 120 ms, and the field dims while you select.
- Toggle: the word slides up 30% as it swaps (140 ms).
- Pages fade in with a 1.5% rise (easeOutCubic). There is no idle motion.

**Copy.** Short and literal. "7 kept". "2 of 7, by words". "Nothing has "zebra"". "Already
kept". "Trash 3?". "Keep saves a link to sqlite.org". It describes what happens and avoids
mascot voice.

## States covered

Empty vault, empty filter, no matches (with or without smart search), typing a link, typing a
note, recent searches when the field is focused, selection, locked, failed to open, share:
keeping, kept, already kept, failed. Trash: empty or not. Smart search: off, downloading with
progress, failed, ready. All of these exist in day and night.

Screens: `docs/screenshots/crafted/`. Before and after against the previous pass:
`docs/screenshots/crafted/before-after/`.
