# 01 — Translate the roadmap and the lot index into English

Status: done · AFK · Blocked by: none · Stories: 1-8

## What to build

- Translate into English all the French text of the roadmap: the introduction, every entry, and the HTML comments that
  point to archived lots. Faithful: same facts, figures, names, dates, code spans and links; no rewording beyond what
  the language needs; no reordering, merging or pruning.
- Translate the French descriptions of the lot index (BUILD-DICT-AI-TRANSLATE, BUILD-DICT-AUTOSYNC, FIX-I18N-HARDCODED,
  STARTUP-REPORT-INFO-LEVEL, and, found while implementing, TUI-EDIT-MODE-UX and UX-FASTROPE-INFLIGHT), and the quoted
  French roadmap titles in its English descriptions; the rest of each line unchanged. A person's quoted words stay.
- Leave the changelog's French paragraph (a published release) as it is.

## Acceptance criteria

- [x] No common French word left in the roadmap or the lot index, except the kept quote of a person.
- [x] Roadmap headings: same count and order before and after.
- [x] Link targets of both files identical before and after.
- [x] No CHANGELOG entry (no `src/` change).

## Result (2026-12-17)

- Roadmap: introduction, 16 French entries and 7 HTML comments translated; the 4 English entries untouched.
  Headings 20 → 20 in the same order, comments 7 → 7, link and file references 16 → 16 identical. Line endings kept
  (CRLF).
- Lot index: 6 French descriptions translated, and 10 quoted French roadmap titles in 8 descriptions ("Zones
  dynamiques" is quoted twice). The quote of the roadmap entry translated in this lot reads its new title, "Generic
  zone ↔ reference object link". Kept as is: Zip's words in FIX-PRELOAD-AND-INSTALL-DOCS. Links 229 → 229 identical.
- TUI-EDIT-MODE-UX's description was cut off in the middle of a word ("la liste effec"); translated as "the effective
  list".
- Check: a search for common French words and accented letters finds only the kept quote.
