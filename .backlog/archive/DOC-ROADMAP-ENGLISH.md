# DOC-ROADMAP-ENGLISH

**Status:** merged (PR #384). Compacted from `DOC-ROADMAP-ENGLISH/` on 2026-12-23; the ticket files live on in git history.

The roadmap and the French lines of this index translated into English, faithfully (same ideas, order, headings and links); the published changelog left as is.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-translate-roadmap-and-index` | done | 01 — Translate the roadmap and the lot index into English |

## PRD

# DOC-ROADMAP-ENGLISH — the roadmap and the lot index in English only

Status: done

Grill done 2026-12-17, after the user read the roadmap and noticed it mixes two languages.

## What was found (2026-12-17)

- The project's rule is that repository files are written in English (`CLAUDE.md`, Language); only the published
  docs are bilingual, in separate pages.
- The roadmap of future ideas mixes languages: its introduction and its older entries are in French, its latest
  entries in English. It also holds HTML comments, in French, that point to the archived lot that took over an idea.
- The lot index holds four French descriptions, all on archived lots: BUILD-DICT-AI-TRANSLATE, BUILD-DICT-AUTOSYNC,
  FIX-I18N-HARDCODED and STARTUP-REPORT-INFO-LEVEL. Found while implementing (scope widened with the user's
  agreement, 2026-12-17): two more, TUI-EDIT-MODE-UX and UX-FASTROPE-INFLIGHT; and eight English descriptions that
  quote the French title of a roadmap entry, such as "Lien générique zone ↔ objet de référence". One description
  (FIX-PRELOAD-AND-INSTALL-DOCS) quotes the French words of a person ("pour une coalition sans unité").
- The changelog holds one old French paragraph (the startup report's INFO level and an ADR 0010 amendment), in a
  release already published.
- No other internal file holds French: the other `dev/` pages, `CONTEXT.md` and the ADRs are in English.

## Problem Statement

A reader of the roadmap switches language from one entry to the next, and an English-only contributor cannot read
half of the ideas. The same holds, on a smaller scale, for four lines of the lot index. The files break the project's
own language rule.

## Solution

The roadmap and the four index lines are translated into English, faithfully: same ideas, same order, same headings,
same links. Nothing is reworded, reordered or removed. The published changelog paragraph is left as it is.

The user keeps reading these files in French: Claude translates them on the fly when the user asks for their content.

## User Stories

1. As a contributor, I want every roadmap entry in English, so that I can read all the ideas.
2. As a contributor, I want the roadmap's introduction in English, so that I know how to use the file.
3. As a contributor, I want the notes that point an idea to its archived lot in English, so that I can follow them.
4. As a contributor, I want the lot index's descriptions in English, so that the whole index reads in one language.
5. As the maintainer, I want the translation faithful, with no idea reworded, merged or dropped, so that nothing is
   lost or changed by the language pass.
6. As the maintainer, I want the entries to keep their order and headings, so that what I remember of the roadmap
   still holds.
7. As the maintainer, I want every link to keep its target, so that no reference breaks.
8. As the maintainer, I want a published release's changelog left as it was published, so that history is not
   rewritten.
9. As the user, I want Claude to show me these files in French when I ask, translated from the English source, so
   that I keep reading them in my language.

## Implementation Decisions

- Translate into English all the French text of the roadmap: the introduction, every entry, and the HTML comments
  that point to archived lots.
- A faithful translation: the same facts, figures, names, dates and code spans; no rewording beyond what the language
  needs; no reordering, merging or pruning of entries.
- Headings keep their number and order; links and code spans keep their targets and text.
- Translate the six French descriptions of the lot index; the rest of each line (lot name, status, link) unchanged.
- Translate the quoted French roadmap titles in the index into English; the quote of the translated roadmap entry
  matches its new English title.
- Keep a person's quoted words as they are (FIX-PRELOAD-AND-INSTALL-DOCS): they are verbatim and the story that follows
  depends on them.
- The changelog's French paragraph, part of a published release, is left as it is.
- No CI guard: telling languages apart reliably would give false alarms on names, code and quotes, for files that
  change rarely; the rule is already written in `CLAUDE.md`.

## Testing Decisions

- No code changes, so no unit or live test.
- A one-off check, recorded in the ticket: a search for common French words finds nothing in the two files; the
  roadmap's headings (count and order) and the link targets of both files are identical before and after.
- `mkdocs build --strict` is not concerned (the roadmap and the backlog are not published).

## Out of Scope

- Rewriting, updating, merging or pruning the roadmap's ideas.
- The changelog's history.
- The published docs (`docs/`), bilingual by design.
- A CI guard on the language of repository files.

## Further Notes

- No change under `src/`: no CHANGELOG entry needed.
- When the user asks for these files' content, Claude presents it in French, translated from the English source,
  and quotes the English original when an exact quote is needed.
