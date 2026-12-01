# 02 — Live check: a FARP redeployed with a stock

**Status:** ⬜ ready · **Type:** HITL (the mission reloaded on the new build)

## Parent

[PRD — FIX-FARP-PACK-DURING-LAYOUT](../PRD.md). Story 11.

## What to build

An automatic scenario over the HTTP runner (never the MCP tool), modelled on the existing FARP pack scenario: a mock transport several kilometres from the user's aircraft goes through the real F10 Pack command. A Countryside FARP is redeployed with a warehouse stock; a pack at about +10 s is refused with the time left while the layout goes on; a pack after the layout is accepted and its crates carry the stock. Everything is cleaned up. The result is recorded in this ticket.

## Acceptance criteria

- [ ] The refusal (message and time left, the scene still laying out, no crate) and the accepted pack (crates carrying the stock, the scene gone) recorded with their log lines.
- [ ] Nothing the test created is left in the mission afterwards.

## Blocked by

- [01 — Refuse the pack of a FARP still being laid out](01-refuse-the-pack-during-layout.md)
