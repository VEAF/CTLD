# 01 — Refuse the pack of a FARP still being laid out, with the time left

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — FIX-FARP-PACK-DURING-LAYOUT](../PRD.md). Stories 1 to 10.

## What to build

- In the pilot's Pack command for a FARP scene, next to its two existing refusals: a scene neither complete nor stopped by itself is refused before anything is read or created, with "The FARP is still being laid out: try again in N s." (N = the time of its next step plus the delays of the steps after it, minus now; rounded up; never below 1) and an INFO log line. A scene stopped by itself stays packable; the Fat Cow's own FARP path is unchanged; the menu entry is unchanged.
- The message in the French, Spanish and Korean dictionaries.
- The pilot guide's section on packing a FARP (EN + FR); CHANGELOG *Fixed*; the roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: a pack during the layout is refused with the right time left and creates no crate, the scene untouched; a completed scene is packed as before; a scene stopped by itself is packed; the time is rounded up and never below 1 s.
- [x] Full busted suite green in both orders and luacheck green; `CTLD.lua` rebuilt (i18n dictionaries synced).
- [x] Pilot guide (EN + FR), CHANGELOG and roadmap updated.

## Result

The two refusal cases red first (the pack went through), then green. `CtldScene:secondsLeftToLayOut()` gives the time left (nil when complete or stopped by itself); the Pack command refuses before reading the warehouse or creating anything. The existing pack specs' scene double is now marked laid out (`_completed = true`), the case they were written for. busted 2166/0 in both orders, luacheck 0/0, dictionaries synced (EN/FR/ES/KO 1.43).

## Blocked by

None — can start immediately.
