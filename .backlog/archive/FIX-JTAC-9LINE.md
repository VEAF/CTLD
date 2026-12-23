# FIX-JTAC-9LINE

**Status:** merged (PR #359). Compacted from `FIX-JTAC-9LINE/` on 2026-12-23; the ticket files live on in git history.

Reported on the VEAF Campagne server (2026-12-07): `Request 9-Line` did nothing and the JTAC frequency was not shown. Shows a sheet to the requester only, reads it on the JTAC radio via SRS, and puts the frequency back in `JTAC Status`.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-9line-sheet` | merged (PR #359) | 01 — 9-line sheet, voice and frequency |

## PRD

# FIX-JTAC-9LINE — `Request 9-Line` shows and speaks a sheet; the JTAC frequency is back

Status: merged (PR #359)

Reported by David on 2026-12-07 on the VEAF Campagne server: tuning the FM radio to the JTAC drone's frequency gave nothing, and `Request 9-Line` in the F10 menu did nothing.

## What was measured (2026-12-07)

- `Request 9-Line` only called `ctld.utils.log("INFO", "9-Line for ...")`: nothing on screen, nothing on the radio. v1 (`setJTAC9Line` → `getJTACStatus`) showed a text sheet to the coalition, never voiced; v2 never ported it.
- `JTAC Status` lost the frequency v1 displayed.
- The radio exists (computed from the laser code when not supplied: code 1688 → 40.4 FM) and the voice path exists (`notifyCoalition` → `STTS.TextToSpeech`); nothing used them for this request.

## Decisions (David)

Sheet to the requesting group only; SRS voice in the same lot, on `jtac.radio`; frequency back in `JTAC Status`.

## Scope

[01 — 9-line sheet, voice and frequency](tickets/01-9line-sheet.md).
