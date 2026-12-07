# 01 — Target selection in the per-JTAC F10 submenu

Status: merged (PR #357)

F10 → CTLD → JTAC → [group name] → **Target Selection**: `Reset TGT Selection`, `Refresh Target List`, and one entry per enemy type the JTAC sees now, with its count (`BMP-2 (2)`). A click selects the first visible unit of that type (v1 behaviour).

- The selected unit is lased as soon as the JTAC sees it, claimed by another JTAC or not. Out of sight, the JTAC works on its automatic choice and switches when it sees the unit again. Destroyed, the JTAC goes back to automatic.
- Reset gives the choice back to the JTAC.
- The list follows what the JTAC sees: rebuilt when it starts or loses a lase, kept 5 s so rebuilding every player's menu does not search the world once per player.
- Tests: `tests/ci/functional/jtac_manager_spec.lua`, "target selection from the F10 menu" (the shop drone's registration path included).
