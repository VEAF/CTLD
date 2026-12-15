# 02 — ctld-tools: the drop order column, with readable labels and tooltips

Status: done · AFK · Blocked by: 01 · Stories: 1–4

## What to build

The troop templates table of ctld-tools gets a **drop order** column. The mission maker picks the value from a list
showing readable labels, EN + FR (e.g. "Zone, then enemy, then wander" / "Nearest zone only" / "Nearest enemy only"),
never the technical names. Tooltips explain each choice where it is made:

- each option carries the description of its value: what the group does, and what happens when nothing fits;
- the list's own tooltip is the description of the selected value;
- the column header's tooltip sums the three values up.

The schema's table fields gain per-value metadata (a label and a description per choice, EN + FR), a reusable
capability any other closed-set table field can use. A field without it keeps showing its raw values, as today.

## Acceptance criteria

- [x] Schema: per-value label and description for `dropOrder`'s three values, EN + FR; ctld-tools exposes them to the
  web app with the field's choices (pytest).
- [x] Web tests first, red for the right reason: the select shows the labels in the UI language; each option, the
  selected value and the column header carry the expected tooltip; choosing a label stores the technical value;
  a table field without per-value metadata is unchanged.
- [x] i18n parity test still passes; `ruff check` + `ruff format --check` clean; web tests and type check pass.
- [x] A screenshot of the column, taken from the web app in the built-in browser, shown to the user (the browser's
  native tooltip does not appear in a screenshot: the tooltips were read from the page).

## Deviations

- The schema's per-value metadata is a `choiceMeta:` block under the field (`label` and `description`, EN + FR, per
  value) plus a `default:` (the value an absent entry means: shown in the list, never written). The schema endpoint
  exposes them as `choiceLabels`, `choiceTips` and `default` for every table field (null when not declared).
- A list with readable labels takes the width of its longest label (it was cut at "Zone, puis ennen" even at
  1500 px); the other columns of the troop table get a little narrower.

## Result (2026-12-15)

- Web: 220 tests passed (the new ones red first), `npm run check` 0 errors. Prettier is not configured nor run in CI.
- Backend: 495 pytest passed; ruff check and ruff format --check clean.
- Built-in browser, troop table in French: heading "Ordre de dépôt" with the field's description as its tooltip; the
  16 templates show "Zone, puis ennemi, puis au hasard" (none declares a value); setting two rows showed "Zone la plus
  proche seulement" and "Ennemi le plus proche seulement", each list's tooltip being its value's description.
