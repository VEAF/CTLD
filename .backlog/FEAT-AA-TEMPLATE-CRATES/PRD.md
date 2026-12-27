# FEAT-AA-TEMPLATE-CRATES — The AA template editor manages its crates

Status: ready (formalised, implementation not started)

Grill done 2026-12-27 with the maintainer, after `FEAT-AA-SYSTEM-TEMPLATES` (PR #393).

## Problem Statement

A Mission Maker designs an AA system in the AA template editor of ctld-tools, but what the pilot has to carry is set
elsewhere. The editor creates the crates of a template's elements, then never shows them again: the number of crates
per element is only in the Crates tab, a new template goes to a section the Mission Maker did not choose, and an
element without a crate is described by a separate tick box. A wrong template cannot be removed. Worse, the
"<system> - All crates" entry is not maintained: a new element is missing from it, and a new, duplicated or imported
template has none.

## Solution

The AA template editor owns the crates of its templates. Each element has one counter, "Crates per set". Each template
chooses its crate section and whether "All crates" is offered. The Crates tab shows these crates read-only, with a link
to their template. A template created by the Mission Maker can be deleted, with its crates.

## User Stories

1. As a Mission Maker, I want to see in each element how many crates make one set, so that I know what the pilot carries.
2. As a Mission Maker, I want to change that number in the element's block, so that I design the system in one place.
3. As a Mission Maker, I want 0 to mean "delivered with the site, no crate", so that one counter says everything.
4. As a Mission Maker, I want to choose the section of a template's crates among the existing sections, so that the
   system appears where pilots look for it.
5. As a Mission Maker, I want to create a new section from that list, so that my own systems can have their menu entry.
6. As a Mission Maker, I want all crates of a template (elements, repair, All crates) to follow its section.
7. As a Mission Maker, I want the repair crate maintained for me, so that I have nothing to set for it.
8. As a Mission Maker, I want a per-template box "Offer all crates", ticked for a new template.
9. As a pilot, I want "All crates" to spawn one complete set, with every element in the right number.
10. As a Mission Maker, I want to be told before the editor replaces an "All crates" entry I changed by hand, with its
    current and new content, and to be able to cancel.
11. As a Mission Maker, I want my entries mixing other crates to be left alone.
12. As a Mission Maker, I want the Crates tab to show AA crates read-only, with the owning template and a link to it, so
    that I still see the whole menu and cannot break a system there.
13. As a Mission Maker, I want to delete a template I created, with a small red bin on its row and a confirmation saying
    its crates go too.
14. As a Mission Maker, I want the six shipped templates to have no bin, only the existing deactivation.
15. As a Mission Maker, I want duplicating a template to keep crates per set, section and the All crates box.
16. As a Mission Maker, I want the personal library to keep these three settings, creating the section when the target
    configuration lacks it.
17. As a Mission Maker with an older library file, I want its templates still imported (1 crate per set).
18. As a Mission Maker, I want an older configuration to open unchanged: the counters, section and box show what it holds.

## Implementation Decisions

- ctld-tools only. From reading the code, the engine already takes the crates per set from the crate and accepts a
  repeated weight in a set entry; this is not verified in game.
- A template's crates are those named by its elements plus its repair crate.
- "Crates per set" 0 is stored as the element's existing no-crate flag; 1 and more as the crate's `cratesRequired`.
- A template's "All crates" entry is any set entry made only of that template's crates; the box is ticked when one
  exists. On apply, the box keeps exactly one such entry holding one complete set; unticked removes them. No new
  catalogue field, so no configuration version change.
- The warning of story 10 appears only when an entry differs from the standard content.
- The repair crate stays one crate, with no setting.
- Deletable means: the template is not one of the shipped catalogue. Deleting removes its element crates, repair crate
  and set entries; the personal library is not touched.
- The library file format gains the three settings.
- Proposed during formalisation, not discussed in the grill: a template whose elements are all at 0 is refused (no
  pilot could ever unpack it).

## Testing Decisions

- Test what reaches the configuration and what the Mission Maker sees, not internal helpers.
- Highest existing seam for behaviour: applying, adding and deleting a template on a configuration (pytest, as the AA
  library tests do), including older configurations and library files.
- Editor components (vitest, as the existing AA template editor and Crates editor tests): counter, section list, box,
  warning, bin, read-only crates and link.
- Validation (pytest): the all-zero template.
- One live DCS check: "All crates" of a template with an element at 2 crates, then unpack.

## Out of Scope

- Engine changes and in-game behaviour.
- A repair crate count, or a template without repair.
- Deleting shipped templates.
- Renaming templates, and choosing crate weights by hand.

## Further Notes

- The missing "All crates" maintenance exists in the merged editor (`dev` build); this lot fixes it.
