# 12 — Active and inactive templates

Status: done (tick UI in 06) · AFK · Blocked by: 02 · Stories: added 2026-12-26 (maintainer)

## What to build

- Each AA system template gets an "active" field (default true; the six default templates are active).
- An inactive template is gone from the mission: its crates are not offered in Request Equipment, a crate of it
  already on the ground does not unpack (message to the pilot), its AI delivery is refused (log line).
- ctld-tools: the tick in the template list; a warning when an AI zone or a stock still names an inactive template.

## Acceptance criteria

- [x] busted first: no Request Equipment entry, no unpack (message), AI delivery refused, for an inactive template;
      an active one unchanged.
- [ ] pytest / vitest first: the tick saved; the warning for a zone or stock naming an inactive template.
- [x] luacheck, ruff check and ruff format --check clean.

## Notes (2026-12-26)

- Engine done: active field (default true), crates hidden from Request Equipment (still known, so a crate on the
  ground gets the message), mixed sets naming one hidden, AI stock never picks it, AI delivery refused with a log.
- ctld-tools: the warning for an AI zone stock naming an inactive template is done; the tick itself comes with the
  template list of the editor (ticket 06). AI zones name AA systems only through vehicleStock.
