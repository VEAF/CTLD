# 02 — ctld-tools: the drop order column, with readable labels and tooltips

Status: ready · AFK · Blocked by: 01 · Stories: 1–4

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

- [ ] Schema: per-value label and description for `dropOrder`'s three values, EN + FR; ctld-tools exposes them to the
  web app with the field's choices (pytest).
- [ ] Web tests first, red for the right reason: the select shows the labels in the UI language; each option, the
  selected value and the column header carry the expected tooltip; choosing a label stores the technical value;
  a table field without per-value metadata is unchanged.
- [ ] i18n parity test still passes; `ruff check` + `ruff format --check` clean; web tests and type check pass.
- [ ] A screenshot of the column and a tooltip, taken from the web app in the built-in browser, shown to the user.
