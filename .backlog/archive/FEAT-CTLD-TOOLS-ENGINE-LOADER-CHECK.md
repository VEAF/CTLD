# FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK

**Status:** merged (PR #350). Compacted from `FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK/` on 2026-12-06; the ticket files live on in git history.

ctld-tools installed without looking at the mission: a full install doubled an engine already loaded by the mission (2026-10-01), a configuration-only one left a mission with no engine. Before writing, it now finds the mission's own `CTLD.lua` loaders and, when the "Configuration only" box disagrees, asks with the safe choice as default.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-warn-before-a-double-engine-load` | ✅ done (PR #350) | 01 — Warn before a double engine load |
| `02-warn-when-no-engine-will-load` | ✅ done (PR #350) | 02 — Warn when no engine will load, and document the mode |

## PRD

## FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK — ctld-tools checks how the mission loads CTLD before installing

**Status:** ✅ merged (PR #350) — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: formalizes the `dev/roadmap.md` entry "ctld-tools — « Configuration seule » oubliée sur une mission à moteur de dev" (observed 2026-10-01). Follows `FEAT-CTLD-TOOLS-CONFIG-ONLY-INSTALL` (PR #174), which added the "Configuration only" mode.

### Problem Statement

ctld-tools installs CTLD into a mission in one of two ways: a full install (the engine, the configuration, the beacon sounds and their triggers) or "Configuration only" (the configuration alone, for a mission whose engine already loads some other way). The choice is a checkbox ticked before the mission is picked; the tool never looks at the mission before writing.

- On 2026-10-01 an injection into the project's test mission, with the box left unticked, embedded the engine (1.2 MB), the sounds and two triggers, although that mission already loads the repository's engine through its own `CTLD_DEV_ROOT` trigger: the engine would load twice.
- The reverse mistake is as silent: with the box left ticked, an injection into a real mission with no engine loader writes a configuration nothing will ever read (the configuration-only mode even removes a previous full install's engine trigger); CTLD simply does not start in that mission.

### Solution

After the Mission Maker picks the mission, and before anything is written, ctld-tools looks for an engine loader the tool did not write. When the box and the mission disagree, a window says what it found and lets the Mission Maker choose, with the safe choice as default; nothing is written before the answer, and the checkbox then reflects what was written. When they agree, nothing changes.

### User Stories

1. As a Mission Maker, I want ctld-tools to look at the mission I picked before writing into it, so that a wrong install mode is caught before it does harm.
2. As a Mission Maker whose mission already loads CTLD some other way, I want to be warned when I am about to install the engine a second time, so that the engine does not load twice.
3. As a Mission Maker, I want the warning to name the triggers that load CTLD (number, name, and how they load it), so that I can check what the tool found.
4. As a Mission Maker, I want "Configuration only" offered as the default answer in that case, so that the safe choice is one click away.
5. As a Mission Maker replacing an old engine I added by hand, I want to install the full engine anyway, so that a legitimate case is not blocked.
6. As a Mission Maker, I want to be able to cancel, so that nothing is written when I am unsure.
7. As a Mission Maker who left "Configuration only" ticked, I want to be warned when the mission I picked loads no engine, so that I do not ship a mission where CTLD never starts.
8. As a Mission Maker, I want "Full install" offered as the default answer in that case, so that the safe choice is one click away.
9. As a Mission Maker, I want to keep "Configuration only" anyway in that case, so that a mission whose engine loads in a way the tool cannot see is not blocked.
10. As a Mission Maker, I want nothing written before I answer the warning, so that a mistake costs nothing.
11. As a Mission Maker, I want no window when the checkbox and the mission agree, so that the usual install stays one click.
12. As a Mission Maker, I want the checkbox to follow my answer, so that the screen shows what was written and the next install into the same mission does not ask again.
13. As a Mission Maker, I want the engine trigger ctld-tools itself wrote not to count as a loader of another kind, so that re-installing a full install is not flagged.
14. As a Mission Maker, I want a loader detected whatever its case (`ctld.lua`, `CTLD.LUA`), so that a spelling does not hide it.
15. As a Mission Maker, I want the warning in my interface language (English or French), so that I understand it.
16. As a Mission Maker, I want the ctld-tools page of the guide to explain "Configuration only" and the two warnings, so that I know when to use the mode.
17. As the project's developer, I want my test mission's `CTLD_DEV_ROOT` loader recognised, so that a configuration-only injection into it is never turned into a full install by mistake.

### Implementation Decisions

- **What counts as an engine loader** (a narrow rule on the name `CTLD.lua`, case ignored): in any trigger of the mission except those ctld-tools writes (recognised by their comments), a "DO SCRIPT" action whose text mentions `CTLD.lua`, or a "DO SCRIPT FILE" action whose included file (resolved through the mission's resource map) is named `CTLD.lua`. Nothing else: a renamed engine escapes the check, accepted to avoid false alarms (a wide rule on any `CTLD*` name would flag the v1 translation file or the configuration file).
- **Detection**: a read-only inspection of the mission in the ctld-tools Python package returns the loaders found (trigger number, trigger name, kind). It writes nothing.
- **Flow in the web app**: the Mission Maker picks the mission; the app asks for the loaders; the app compares with the checkbox.
  - Box unticked and a loader found: a window lists the loaders and offers "Configuration only" (default), "Install anyway", "Cancel".
  - Box ticked and no loader found: a window says no CTLD engine will be loaded by this mission and offers "Full install" (default), "Configuration only anyway", "Cancel".
  - Otherwise no window.
  - Nothing is written before the answer; "Cancel" writes nothing. The checkbox takes the chosen mode, and the outcome message describes what was written, as today.
- **Install itself is unchanged**: the full and configuration-only installs keep their current behaviour (idempotent triggers, the configuration-only mode removing a previous full install's engine and sound triggers).
- **Languages**: the window's texts go through the web app's translation files (English and French), like the rest of the interface.
- **Documentation**: the ctld-tools page of the mission maker's guide (EN + FR) explains "Configuration only" and the two warnings.
- **CHANGELOG**: an *Added* entry, as for the previous ctld-tools lots.
- **Roadmap**: the entry becomes a pointer to this lot.

### Testing Decisions

- **A good test** checks what the Mission Maker sees and what is written: the loaders the inspection reports, the window shown (or not), the mode finally sent to the install, and that nothing is sent on "Cancel".
- **Python (pytest)**: the inspection against a mission carrying the `CTLD_DEV_ROOT` loader (the tests' frozen mission copy), a "DO SCRIPT FILE" including `CTLD.lua`, ctld-tools' own engine trigger (not reported), a mission with no mention of `CTLD.lua` (nothing reported), and a loader spelled in another case; the web endpoint returning them. Prior art: the install and web-app tests.
- **Web app (vitest)**: both windows and their three buttons, the default choice, the checkbox following the answer, no install call on "Cancel", no window when box and mission agree; English/French string parity (existing parity test). Prior art: the existing configuration-only test of the app.
- **Quality**: `ruff check`, `ruff format --check`, the web app's type check and tests.
- **No live test**: nothing changes in the engine.

### Out of Scope

- Detecting an engine loaded under another file name, or by a server-side hook outside the mission.
- A command-line install (ctld-tools has none).
- Changing how either install mode writes the mission.
- Remembering a mode per mission between sessions.

### Further Notes

- Lot ID `FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK`, branch `feature/FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK`.
- The test mission's loader (trigger 3, a MISSION START "DO SCRIPT") reads `os.getenv("CTLD_DEV_ROOT")` and loads `CTLD.lua` from the repository (lot `DEV-LOCAL-MIZ`).
