# 12 — Active and inactive templates

Status: ready · AFK · Blocked by: 02 · Stories: added 2026-12-26 (maintainer)

## What to build

- Each AA system template gets an "active" field (default true; the six default templates are active).
- An inactive template is gone from the mission: its crates are not offered in Request Equipment, a crate of it
  already on the ground does not unpack (message to the pilot), its AI delivery is refused (log line).
- ctld-tools: the tick in the template list; a warning when an AI zone or a stock still names an inactive template.

## Acceptance criteria

- [ ] busted first: no Request Equipment entry, no unpack (message), AI delivery refused, for an inactive template;
      an active one unchanged.
- [ ] pytest / vitest first: the tick saved; the warning for a zone or stock naming an inactive template.
- [ ] luacheck, ruff check and ruff format --check clean.
