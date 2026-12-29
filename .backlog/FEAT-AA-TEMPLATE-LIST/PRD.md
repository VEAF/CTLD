# FEAT-AA-TEMPLATE-LIST - one list for the AA system templates in ctld-tools

Status: approved by the maintainer on 2026-12-29

## Problem Statement

A Mission Maker handles AA system templates in two places: the list of the editor, which shows the templates of the
mission, and a separate "My library" window. Their own templates only reach the list if starred or imported. The
library holds copies of the shipped templates, which then stand in for them: a system shipped later is disabled, and a
later change to a shipped template never reaches the mission maker (issue #416).

## Solution

Everything is managed in the list of the editor. It shows the mission maker's templates and the CTLD ones side by side,
with what is active in this mission and what is preferred for new ones. A filter keeps it short.

```
SHOW: [ Favourites ]  All                      Mission   Favourite
MY TEMPLATES
  HAWK AA System                                 [x]        *
  SA-6 trial   (this mission only)               [x]        -
CTLD TEMPLATES
  HAWK AA System   replaced by yours             [ ]        -
  NASAMS AA System                               [x]        *
                                                   + 4 others hidden
[ Load my templates ]   [ Save my templates ]
```

## User Stories

1. As a Mission Maker, I want the CTLD templates always listed, so that I can use them whatever I have of my own.
2. As a Mission Maker, I want my templates listed beside them without importing, so that I see all I can use.
3. As a Mission Maker, I want to tick a template to activate it in this mission.
4. As a Mission Maker, I want to star a template, so that new missions start with it ticked.
5. As a Mission Maker, I want my favourites found again each time I open ctld-tools.
6. As a Mission Maker, I want to show only my favourites, so that the list stays short, and to unfold it to change a
   star.
7. As a Mission Maker, I want an active template always visible, so that the mission holds nothing I cannot see.
8. As a Mission Maker, I want my template never changed or replaced by a CTLD release.
9. As a Mission Maker with a template named like a CTLD one, I want to choose which of the two this mission uses.
10. As a Mission Maker, I want to save my templates to my folder, and to be asked before a file is overwritten.
11. As a Mission Maker, I want to load my templates from another folder.
12. As a Mission Maker opening an existing mission, I want every AA system of its configuration listed, mine or not,
    with its ticks set as the mission saved them.
13. As a Mission Maker with a library from an earlier version, I want my stars and my own templates kept.

## Implementation Decisions

Agreed with the maintainer on 2026-12-29:

- One list, two groups: mine first, then CTLD. Two titled columns: in this mission, favourite.
- The "My library" window goes. Two buttons remain: **Load my templates** and **Save my templates**.
- A filter above the names: favourites, or all. An active template stays visible in both; the choice is remembered;
  with no favourite, everything is shown.
- No renaming for a shared name: both are listed in their group, ticking one unticks the other, and the unused one says
  so. To run both, the mission maker duplicates theirs under another name.
- The folder holds the mission maker's templates only. CTLD templates are read from the CTLD catalogue, never copied
  into it; their stars are remembered apart. A CTLD template that a release removes simply leaves the list.
- The folder last used is loaded at each opening; "Load my templates" picks another.
- Saving never overwrites a file with different content without asking. A star is recorded on click.
- Loading a mission adds to the list every template of its configuration that the folder does not hold, and sets each
  tick from the mission, whatever the favourites say. Nothing is written to the folder by loading.
- A mission template named like one of mine or a CTLD one, with different content, is the one the list shows and the
  mission keeps; it is marked "mission version", and neither the folder file nor the CTLD template changes.

- A changed version of a name both groups hold stays where it was ticked while the editor is open; after reopening, it
  is shown as mine, marked "modified" (maintainer, 2026-12-29).

- **My template always wins** (maintainer, 2026-12-29): a new configuration uses it in place of the CTLD one of the
  same name, favourite or not; the favourites only decide the ticks. The trash can of my templates deletes the file,
  and the CTLD template takes its place. This replaces "the red trash can removes a template from the mission only".

Confirmed by the maintainer on 2026-12-29:

- A new mission ticks the favourites; with no favourite, the CTLD templates are ticked and mine are not.
- A template only found in the mission is marked "this mission only". Starring it saves it to the folder.
- Ticking one of my templates adds it to the mission with its crates; unticking it leaves it there, inactive.
- The red trash can removes a template from the mission only; its file in the folder stays.
- A library from an earlier version: a copy identical to the CTLD template is ignored (its star goes to the CTLD
  template), one that differs becomes my template under the same name. No file is deleted or rewritten.

## Testing Decisions

- Test what the mission maker sees and what the mission receives, not the storage.
- Web API (pytest, seam of `test_aa_library_web.py`): new configuration ticks, shared names, earlier libraries, saving
  without overwriting.
- Editor (vitest, seam of `AaTemplatesEditor.test.ts`): groups, filter, exclusive ticks, the two buttons.

## Out of Scope

- The editing of a template (top view, elements, crates) and the CTLD engine.
- Changing the shipped templates.

## Further Notes

- Replaces the approach kept on the local branch `backup/FIX-416-first-approach`.
- Closes #416.

A copy seeded by an earlier version that no longer matches the CTLD template counts as mine, and so wins: accepted by
the maintainer, who can delete it.
