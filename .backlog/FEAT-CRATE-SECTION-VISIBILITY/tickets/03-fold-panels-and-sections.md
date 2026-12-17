# 03 — Fold the Mission data panels and the crate sections

Status: done · AFK · Blocked by: none (touches the same crates editor as 02: do them one after the other) ·
Stories: 13–18

## What to build

An arrow on the title of every "Mission data" panel (the shared panel frame, so every such panel and any later one)
and on the title of every crate section folds the panel or section to its title line, and unfolds it again. A folded
panel keeps its label, raw key and "changed" badge; a folded section keeps its title and its controls.

The fold state is stored by the browser per panel key and per section name; everything is unfolded by default. It is
never written to the configuration and is independent of Hide on F10 menu.

## Acceptance criteria

- [x] Web tests first: a panel and a section fold and unfold; the state is restored from browser storage; default is
  unfolded; the configuration sent on save is unchanged by folding.
- [x] Accessible control (button with an aria label / expanded state), labels EN + FR.
- [x] CHANGELOG `[Unreleased]` **Added**: folding in ctld-tools.
- [x] Web build refreshed in the packaged static assets; `npm test`, type check and lint clean.

## Result (2026-12-17)

- Web: 230 tests passed (the new fold module, section and panel tests red first); svelte-check 0 errors, 0 warnings.
- A folded body is hidden, not unmounted, so an editor keeps what it holds.
- Browser check on the dev server: the ground vehicle weights panel and the Combat Vehicles section fold to their title
  line, the state is stored under `ctld-tools.folded`; cleared afterwards.
