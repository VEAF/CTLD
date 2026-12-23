# FEAT-CTLD-TOOLS-MOD-REQUIREMENT

**Status:** merged (PR #367). Compacted from `FEAT-CTLD-TOOLS-MOD-REQUIREMENT/` on 2026-12-23; the ticket files live on in git history.

ctld-tools warns when the configuration or a script of the mission uses a mod type the mission does not require (`requiredModules`), and says to place one object of it in the Mission Editor. Warns only, never writes the list.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-config-mod-types` | done | 01 — Warn for the configuration's mod types |
| `02-plugin-scripts` | done | 02 — Warn for the mod types of the mission's plugins |
| `03-install-and-refresh` | done | 03 — Warning after an install, and re-validation |
| `04-docs` | done | 04 — Documentation |

## PRD

# FEAT-CTLD-TOOLS-MOD-REQUIREMENT — ctld-tools warns when a mission does not require a mod it uses

Status: merged (PR #367)

## Problem Statement

A Mission Maker uses a mod type in their CTLD configuration, or loads a CTLD plugin that spawns one. The Mission Editor works out the **required mods** of a mission from the objects placed in it, so an object created by a script adds nothing: the mission never says it needs the mod. A player without it joins, and the object is simply not there. Nothing told the Mission Maker.

Measured on 2026-12-10: a unit of a free mod placed in the Mission Editor adds the mod to the mission's `requiredModules`; a script-spawned object does not; a hand-added entry is erased at the next save. Not tested: whether DCS refuses a client lacking a listed free mod.

## Solution

ctld-tools warns when the configuration or a plugin of the mission uses a **mod type** the mission does not require, and tells the Mission Maker to place one object of that type in the Mission Editor and save. It only warns: it never blocks an install and never writes `requiredModules`.

## User Stories

1. As a Mission Maker, I want to be warned when my configuration spawns a mod type the mission does not require, so that players without the mod do not discover it in flight.
2. As a Mission Maker, I want the same warning for a plugin loaded by my mission, so that a plugin's mod is not forgotten because it never appears in my configuration.
3. As a Mission Maker, I want the warning to name the type and tell me to place one object of it in the Mission Editor, so that I know what to do.
4. As a Mission Maker, I want the warning to disappear once I have placed the object and saved the mission, so that I can check my fix without restarting ctld-tools.
5. As a Mission Maker, I want no warning when the mission already requires the mod, so that the panel stays meaningful.
6. As a Mission Maker, I want no warning when my configuration uses stock types only, so that the shipped catalogue never raises it.
7. As a Mission Maker with the metal FARP plugin, I want placing one of its mod types to be enough, so that I do not have to place an under-construction pad in my mission.
8. As a Mission Maker editing a `.yaml`, I want the warning after I install into a `.miz`, so that I learn it even though no mission was open while editing.
9. As a Mission Maker, I want the warning never to block an install, so that I can place the object later.
10. As a Mission Maker, I want ctld-tools to leave my mission's required mods alone, so that nothing is written that the Mission Editor would silently erase.
11. As a French-speaking Mission Maker, I want the warning in French, so that it reads like the rest of the tool.
12. As a Mission Maker reading the documentation, I want to know why a script-spawned mod object needs a placed one, and what the check cannot see.

## Implementation Decisions

- **Which types are checked.** From the configuration: the types it spawns or matches (crate units, logistic unit types, troop-zone ship types, troop templates' custom types, AI zones' vehicle types and stock keys, loadable vehicles) that are listed in `modTypes` and absent from the stock datamine. The aircraft keys of the capabilities table are **not** checked: the shipped catalogue names four mod aircraft there, and a player slot is a placed unit, which the Mission Editor already counts.
- **Plugins.** ctld-tools does not install plugins; it reads the scripts the mission itself loads (`DO SCRIPT` and `DO SCRIPT FILE`) and takes the `modTypes` lists they declare, commented lines ignored, stock types dropped.
- **When a type is covered.** The mission has a placed object of that type, or `requiredModules` has an entry named like the type. No type-to-mod table: the identifier a mod declares may differ from its type names, and placing one object of the type — the advice given — always settles it.
- **Grain.** Configuration types are reported one by one. A plugin's types are reported together and are covered as soon as one of them is.
- **Where it shows.** In the validation panel whenever a mission is known, and in the outcome of an install into a `.miz`. The web app validates again after a mission is chosen or rescanned, and when its window gets the focus back.
- **Severity.** Warning only. `requiredModules` is never written.
- **Cost.** A mission is read again only when its file has changed.
- A mission that cannot be read raises no warning.

## Testing Decisions

Test what the Mission Maker sees, through existing seams:

- Python: the check on a mission archive built by the test (configuration + mission in, findings out), then the web API (`/api/validate`, `/api/inject`) with its test client. Prior art: the engine-loader and validation tests of ctld-tools.
- Web app: component tests on the install outcome and the re-validation. Prior art: the existing app tests.

Cases: warned for a mission that uses a mod without requiring it; silent when an object is placed, when the mod is listed, when only stock types are used, and with the shipped catalogue; plugin script in file and inline forms; a plugin covered by one of its two types; the mission's `requiredModules` unchanged by an install.

## Out of Scope

- Writing or repairing `requiredModules`.
- A type-to-mod mapping, or reading the mods installed on the Mission Maker's computer.
- The command line (`validate` takes no mission).
- Changes to the CTLD engine, the catalogue or the CTLD_plugins repository.

## Further Notes

Accepted limits, to state in the documentation: a script loaded from disk by a development trigger is not read; a plugin depending on two different mods is reported only while none of its types is covered; whether DCS refuses a client lacking a listed free mod is untested.
