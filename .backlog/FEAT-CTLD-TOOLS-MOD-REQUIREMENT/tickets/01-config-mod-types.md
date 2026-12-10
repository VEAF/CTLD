# 01 — Warn for the configuration's mod types

Status: done

## What to build

With a mission known, the validation panel warns for each mod type the configuration spawns or matches that the mission does not require, and says to place one object of it in the Mission Editor and save. Warning only; `requiredModules` is never written.

## Acceptance criteria

- [x] Warned: a `modTypes` type used by the configuration, mission without a placed object of it and without a `requiredModules` entry of that name.
- [x] Silent: an object of the type placed, the mod listed, stock types only, an unused `modTypes` entry, the shipped catalogue, no mission, an unreadable mission.
- [x] Message in English and French.
- [x] A mission is read again only when its file has changed.

## Blocked by

None - can start immediately
