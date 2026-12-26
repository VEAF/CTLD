# DCS data — vendored type-name set

`gen_dcs_types.py` produces `tests/data/dcs_types.lua`: the set of known stock DCS
type names (units + statics + heliports), extracted from
[`Quaggles/dcs-lua-datamine`](https://github.com/Quaggles/dcs-lua-datamine) pinned at
`DATAMINE_REF` — currently `583a4df` (2026-12-09, DCS 2.9.33.31054, 1175 types). The same run writes
`tools/ctld-tools/ctld_tools/data/dcs_types.json`, each type mapped to its datamine category; ctld-tools
uses it to validate a configuration, to resolve `spawnAs: AIR`, and to offer only planes and helicopters
when an aircraft type is added.
It also writes `tools/ctld-tools/ctld_tools/data/aa_roles.json`: each air defence type with its role (a launcher
carries the "SAM LL" attribute, a radar "SAM SR" or "SAM TR") and the yaw span of its first mount, which the AA
system template editor uses to fill the role and traverse of an element.

And `tools/ctld-tools/ctld_tools/data/dcs_display_names.json`: the Mission Editor display name of each type, shown
next to the DCS type in the AA template editor.

- **Not shipped**: `tests/data/dcs_types.lua` is used only by the offline config linter
  (`tests/ci/unit/config_types_lint_spec.lua`); it is never added to
  `tools/build/listToMerge.txt`, so `CTLD.lua` stays lean.
- **Extraction**: in the datamine dump each unit is `_G/db/Units/<Category>/<Type>/<TypeName>.lua`
  and the basename equals the DCS spawn `type` id — so the set is just those basenames
  (purely-numeric helper files excluded).

## Refresh (manual, needs network — CI does not run this)

```bash
python tools/dcs-data/gen_dcs_types.py   # from repo root
```

To pick up a newer DCS dump: bump `DATAMINE_REF` in `gen_dcs_types.py`, re-run, commit both
regenerated files. If a type the shipped catalogue uses disappears or changes category, fix the
catalogue in the same change. The clone needs `git sparse-checkout` (git 2.25 or later).

## Crate spawn distances (`derive_crate_spawn.py`)

Recomputes the `crateSpawnDistance` declared for each native-cargo aircraft (ADR 0024): the static hull
pieces of the model's collision shell are cut at crate height above the ground, the largest distance from
the aircraft centre inside the type's sector is the hull radius, and the declared distance is that radius
plus 1.5 m. Run it after a DCS update to see whether a value moved.

```bash
export EDM_PARSER_DIR=/path/to/Blender_EDM_reverse/io_edm_importer   # holds edm_parser.py
export DCS_ROOT="/path/to/Eagle Dynamics/DCS World OpenBeta"
python tools/dcs-data/derive_crate_spawn.py
```

It prints, per type, the sector, the radius, the distance to declare and the collision shell the value
comes from. Neither the parser nor the shells are part of this repository; a type whose file is missing
is reported as skipped.
