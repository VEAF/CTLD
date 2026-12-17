# 01 — Board troop groups into an AI transport with a drop plan

Status: ready · AFK · Blocked by: none · Stories: 1-7, 10-12, 16, 24, 31

## What to build

- A mission-script function that boards one troop group (named by its troop template) into a transport named by its
  DCS unit name, with options: drop point name, target (DCS trigger zone name, optional). Each call appends a group.
- Boarding rule A: anywhere, no stock, within the aircraft's troop capacity; the group takes the transport's
  coalition; only types with `canParachuteDrop`.
- A refusal (unknown transport or template, type unable to paradrop, capacity) boards nothing, sends a message to the
  transport's coalition and writes a log line with the reason.
- The drop plan of each transport (group, drop point, target), kept by CTLD and readable by script; groups on board die
  with a destroyed transport.
- The final names of the functions and options, recorded here.

## Acceptance criteria

- [ ] busted first: appending several groups, each refusal, the plan read back, the plan emptied when the transport is
      destroyed.
- [ ] API names fixed and recorded in this ticket.
- [ ] luacheck clean; build OK.
