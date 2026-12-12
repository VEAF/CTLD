# 03 — Warning after an install, and re-validation

Status: done

## What to build

An install into a `.miz` reports the warnings of that mission in its outcome. The web app validates again after a mission is chosen or rescanned, and when its window gets the focus back.

## Acceptance criteria

- [x] The install response and the web outcome carry the warnings; the install is never blocked by them.
- [x] The install leaves `requiredModules` as it was.
- [x] After placing the object and saving, returning to the window clears the warning.

## Blocked by

- 01
