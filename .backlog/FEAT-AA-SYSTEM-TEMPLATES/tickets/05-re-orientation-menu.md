# 05 — Re-orient a deployed site from the CTLD menu

Status: ready · AFK · Blocked by: 01, 02 · Stories: 12-19, 35

## What to build

- A template flag "re-orientable after deployment".
- For a pilot landed within `aaRearmDistance` of a site whose template is re-orientable: "Rotate 45° left",
  "Rotate 45° right", "Align on my heading". With several sites in range, a list named
  "<template name> — <bearing>° <distance> m", refreshed with the menu; with one, the entries act on it directly.
- A rotation respawns the group around its centre with rotated positions and headings, new group first (ADR 0028),
  keeping the ammunition level as decided in ticket 01; the message announces the new main defence axis.

## Acceptance criteria

- [ ] busted first: ±45° and align results; no menu out of range or for a non re-orientable template; list with two
      sites; old group removed only once the new one exists; ammunition rule of ticket 01.
- [ ] luacheck clean; build OK; i18n dictionaries in sync.
