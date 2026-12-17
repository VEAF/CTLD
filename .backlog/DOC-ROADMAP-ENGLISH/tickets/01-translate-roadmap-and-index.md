# 01 — Translate the roadmap and the four index lines into English

Status: ready · AFK · Blocked by: none · Stories: 1-8

## What to build

- Translate into English all the French text of the roadmap: the introduction, every entry, and the HTML comments that
  point to archived lots. Faithful: same facts, figures, names, dates, code spans and links; no rewording beyond what
  the language needs; no reordering, merging or pruning.
- Translate the French descriptions of four lines of the lot index (BUILD-DICT-AI-TRANSLATE, BUILD-DICT-AUTOSYNC,
  FIX-I18N-HARDCODED, STARTUP-REPORT-INFO-LEVEL); the rest of each line unchanged.
- Leave the changelog's French paragraph (a published release) as it is.

## Acceptance criteria

- [ ] No common French word left in the roadmap or the lot index.
- [ ] Roadmap headings: same count and order before and after.
- [ ] Link targets of both files identical before and after.
- [ ] No CHANGELOG entry (no `src/` change).
