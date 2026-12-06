# FIX-FARP-PACK-DURING-LAYOUT

**Status:** merged (PR #351). Compacted from `FIX-FARP-PACK-DURING-LAYOUT/` on 2026-12-06; the ticket files live on in git history.

A Countryside FARP was packable during its ~30 s layout: a redeployed FARP packed too early lost its stock (restored only at the last step), with a success message. The pack is now refused with the time left; the entry stays.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-refuse-the-pack-during-layout` | ✅ done (PR #351) | 01 — Refuse the pack of a FARP still being laid out, with the time left |
| `02-live-check` | ✅ done (PR #351) | 02 — Live check: a FARP redeployed with a stock |

## PRD

## FIX-FARP-PACK-DURING-LAYOUT — a FARP still being laid out cannot be packed

**Status:** ✅ merged (PR #351) — decisions taken in the grill of 2026-12-01 (below); live check PASS 10/10.

No GitHub issue: formalizes the `dev/roadmap.md` entry "Scènes — le bouton « Pack » est offert avant la fin de la pose de la FARP". Follows `FIX-SCENE-PACK-WHILE-LAYING-OUT` (PR #304), which made a pack during the layout stop the scene, and deliberately left the menu entry as it was.

### Problem Statement

A Countryside FARP takes about thirty seconds to lay itself out (heliport and markers at once, trucks, tent, ammunition, guards, lights, windsock and marker, then at the end the warehouse filled or restored and the troop pickup zone registered). From its first second it is offered in the pilot's **Pack Equipt** menu, and a pack during that half-minute is carried out:

1. **Stock lost in silence.** The pack reads the FARP's warehouse to give its crates the stock. A FARP redeployed from crates gets its stock back only at the last step of its layout, so a pack a few seconds after the deployment reads an empty warehouse: the crates carry nothing, and the next deployment starts from zero; the fuel and weapons are lost (deduced from the order of the steps, not yet measured).
2. **A message that misleads.** The pilot reads that the FARP was packed successfully, for a FARP that never finished laying out.
3. **Inconsistent with the Fat Cow**, whose own FARP is protected while it lays out.
4. **No explanation**: nothing tells the pilot it is better to wait.

### Solution

A pilot who asks to pack a FARP that is still being laid out is refused, with the time left: "The FARP is still being laid out: try again in N s." Nothing is packed, the FARP goes on laying out, and once it is complete the pack works as before, its stock included. The menu entry stays where it is.

### User Stories

1. As a pilot, I want a pack asked during the layout of a FARP to be refused, so that its stock is not lost.
2. As a pilot, I want to be told why the pack is refused, so that I do not think the menu is broken.
3. As a pilot, I want to be told how many seconds are left, so that I know when to try again.
4. As a pilot, I want the FARP to go on laying out after a refused pack, so that nothing is left half-built.
5. As a pilot, I want the pack of a completed FARP to work as before, stock included, so that redeploying a FARP keeps its fuel and weapons.
6. As a pilot, I want the Pack entry to stay where it is in the menu, so that I find it as usual.
7. As a pilot playing in French, Spanish or Korean, I want the refusal in my language, so that I understand it.
8. As a mission maker, I want a scene that stopped by itself (not laying out) to stay packable, so that a broken FARP can still be cleared.
9. As a Fat Cow crew, I want the cow's own FARP handled as before, so that opening and closing the cow does not change.
10. As a server operator, I want a log line when a pack is refused, so that I can follow it.
11. As the project owner, I want the stock loss measured in game before and after, so that the fix is proven on the real warehouse.

### Implementation Decisions

- **The refusal lives in the pilot's Pack command** for a FARP scene, next to the two refusals it already has (aircraft in flight, FARP no longer deployed): when the scene is neither complete nor stopped by itself, the pack is refused before anything is read or created. A scene stopped by itself stays packable, as today. The Fat Cow's own FARP, packed by the cow through another path, is not concerned.
- **The time left** is computed from the scene itself: the time of its next step plus the delays of the steps after it, minus now; rounded up to the second, never less than 1 s.
- **The message**: "The FARP is still being laid out: try again in N s." (English in the code, translated in the French, Spanish and Korean dictionaries), shown to the pilot's group like the other refusals; an INFO log line names the scene and the time left.
- **The menu entry is unchanged**: it is still offered from the scene's first second (hiding it would need a menu rebuild at the end of every layout).
- **Documentation**: the pilot guide's section on packing a FARP (EN + FR) says the pack is refused while the FARP is being laid out, with the time left.
- **CHANGELOG**: *Fixed* — a FARP packed too early no longer loses its stock; the pack is refused with the time left.
- **Roadmap**: the entry becomes a pointer to this lot.

### Testing Decisions

- **A good test** checks what the pilot sees and what the pack does: the message and its time, no crate created and the scene untouched on a refusal, the crates and the warehouse snapshot on an accepted pack.
- **busted, tests first** (red for the right reason): a pack during the layout is refused with the right time left and creates nothing; a completed scene is packed as before; a scene stopped by itself is packed; the time is rounded up and never below 1 s. Prior art: the specs of the FARP pack and of `FIX-SCENE-PACK-WHILE-LAYING-OUT`.
- **Live, automatic** (HTTP runner, never the MCP tool), modelled on the existing FARP pack scenario (a mock transport through the real F10 Pack command, several kilometres from the user's aircraft): a Countryside FARP redeployed with a stock, a pack at about +10 s refused with the time left and the layout going on, then a pack after the layout accepted with the stock in its crates; everything cleaned up. The user reloads the mission on the new build; the result is recorded in the ticket.

### Out of Scope

- Hiding the Pack entry during the layout.
- Any change to the Fat Cow's FARP or to the layout itself.
- Other scenes (FOB, minefield, FARP Alpha), which cannot be packed from the menu.

### Further Notes

- Lot ID `FIX-FARP-PACK-DURING-LAYOUT`, branch `fix/FIX-FARP-PACK-DURING-LAYOUT`.
- Only the Countryside FARP is packable from the menu today (the only scene model with a repack handler).
