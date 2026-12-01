# 02 — Live check: a FARP redeployed with a stock

**Status:** ✅ done · **Type:** HITL (the mission reloaded on the new build)

## Parent

[PRD — FIX-FARP-PACK-DURING-LAYOUT](../PRD.md). Story 11.

## What to build

An automatic scenario over the HTTP runner (never the MCP tool), modelled on the existing FARP pack scenario: a mock transport several kilometres from the user's aircraft goes through the real F10 Pack command. A Countryside FARP is redeployed with a warehouse stock; a pack at about +10 s is refused with the time left while the layout goes on; a pack after the layout is accepted and its crates carry the stock. Everything is cleaned up. The result is recorded in this ticket.

## Acceptance criteria

- [x] The refusal (message and time left, the scene still laying out, no crate) and the accepted pack (crates carrying the stock, the scene gone) recorded with their log lines.
- [x] Nothing the test created is left in the mission afterwards.

## Result — 2026-12-01, PASS 10/10

`tests/dcs/noPlayer/scenario_farp_pack_during_layout.lua` (tier auto-slow) over the HTTP runner, on Test_CTLDNEXT_01.miz reloaded with the new build; mock transport 5 km from the user's aircraft; a Countryside FARP redeployed with 5000 kg of jet fuel.

```
[PackCallback] 'Countryside FARP#1' still laying out (16 s left): pack refused (unit=FPL_mock_transport)
[FPL] refusal: 'The FARP is still being laid out: try again in 16 s.'
[FPL] PASS 2.2 the pack is refused with the time left
[FPL] PASS 2.3 no crate created
[FPL] PASS 2.4 the FARP goes on laying out
[FPL] PASS 3.1 the laid-out FARP holds the stock
[FPL] PASS 3.2 the pack goes through
[FPL] PASS 3.3 every crate carries the stock
[FPL] PASS 3.4 the scene is gone
[FPL] PASS 10/10 (cleanup done)
```

The existing FARP pack scenario (`scenario_create_before_destroy_farp.lua`, CBD2) packed its FARP as soon as it appeared, i.e. during the layout; it now waits for the layout to complete, and passes 12/12 on the same build.

## Blocked by

- [01 — Refuse the pack of a FARP still being laid out](01-refuse-the-pack-during-layout.md)
