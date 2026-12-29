# AA systems

An AA system (HAWK, Patriot, S-300…) is built from several crates, one per element (launcher, radars…). When a
pilot unpacks the last crate, CTLD builds the whole site **ahead of the aircraft, facing its heading**: the heading is
the site's **main defence axis**. An AI transport that delivers a system does the same with its own heading, unless
its drop-off zone gives a **defence axis** (`aaAxis`, magnetic degrees, see
[AI zones](zones.md)): the site then faces that axis, whatever way the AI landed. The deployment message gives the
axis in magnetic degrees, the pilot's compass; when DCS does not give the magnetic declination, it says "(map north)".

Each system is described by a **template** in the configuration (`aaSystemTemplates`). CTLD ships six templates:
HAWK, NASAMS, Patriot (BLUE), BUK, KUB, S-300 (RED). Five are laid out as **Propose a layout** gives them (radars
near the centre, launchers around them); the S-300 keeps the CTLD 2 ring. You can change them, add your
own, or switch some off, with the AA template editor of [ctld-tools](ctld-tools.md).

## What a template holds

| Field | Meaning |
|---|---|
| `side` | `2` = BLUE, `1` = RED. |
| `active` | `false` removes the system from the mission: no crate offered, no unpacking, no AI delivery. |
| `overCrating` | What extra crate sets add, see [Extra crate sets](#extra-crate-sets). Default `reinforce`. |
| `minSpacing` | Minimum distance (m) kept between an extra unit and every other unit. Default `10`. |
| `depthStep` | Distance (m) behind its own unit at which "Stagger in depth" places an extra unit. Default `30`. |
| `clearance` | Distance (m) kept between the aircraft and the nearest unit. Default `50`. |
| `elements` | The components of the site, below. |

Each element:

| Field | Meaning |
|---|---|
| `unit` | DCS type of the vehicle. |
| `desc` | Name of its crate in the menus and messages. |
| `crateWeight` | Weight of its crate, which is how CTLD tells crates apart. Must match a crate of `spawnableCrates`. |
| `noCrate` | `true`: no crate to carry; the element **spawns with the site** once the other crates are there (CTLD 2 `NoCrate`). It can be scenery or a working unit. |
| `launcher` / `radar` | The element's **role**. Launchers are rearmed by a launcher crate brought near the site and multiply first with extra crates; radars guide "Propose a layout". |
| `traverse` | The element's **coverage angle** (`traverse` in the file), in degrees: the sector a launcher can fire in or a radar watches, centred on its heading. `360` = all round. |
| `overCrating` | Overrides the template's option for this element. |
| `units` | One entry per vehicle: `angle` and `distance` from the site centre (angle `0` = along the main defence axis, `90` = to its right) and `heading` relative to the axis. |

The site centre is `max(100, farthest unit + clearance)` metres ahead of the aircraft, so a large site never lands
on it.

## Extra crate sets

When `AASystemCrateStacking` is on, a pilot who brings two or three complete crate sets of a system builds a bigger
site. The template's option (or the element's) says where the extra units go:

- **Reinforce the sector** (`reinforce`, default) — extra units between the drawn ones, same facing: a denser front.
  This is the CTLD 2 behaviour.
- **Cover the opposite sector** (`opposite`) — the element again, turned round: two sets back to back, three sets
  120° apart.
- **Stagger in depth** (`depth`) — each extra unit `depthStep` metres behind its own unit: two lines.

The drawn units never move. Extra units step away from the centre until they keep `minSpacing` from every other unit.

## The AA template editor

In ctld-tools, family **AA system**, section **AA system templates**.

- **List on the left** — see [Your templates and CTLD's](#my-library).
- **Top view** — the helicopter at the bottom, the main defence axis pointing up, the ring, the clearance circle and
  each unit with its coverage cone. Move a unit with the mouse (on the ring or anywhere); turn the mouse wheel over it
  to rotate it.
- **Components of the template** — the frame on the right. **Add an element** picks a DCS type (air defence types
  first, with their Mission Editor name); its role and coverage angle are filled from the DCS data and can be
  corrected. In each element: **Crates per set**, the role list, the coverage angle, the extra crate
  set option, **+** and **−** for the number of units, and the red trash can to remove it (after confirmation).
- **Crates of the template** — the editor manages them:
    - **Crates per set** — how many crates make one of the element; 0 means no crate (`noCrate`): the element
      appears with the site. A template with every element at 0 is an error.
    - **Crate section** — the F10 *Request Equipment* section of the template's crates, an existing one or a new one.
    - **Offer "All crates"** — one menu entry that spawns every crate needed to build the system once. If you changed
      that entry by hand, **Apply** asks before replacing it.
    - In the **Crates** editor these crates are read-only, with a link back to the template.
    - A template you created has a red trash can on its line: it removes the template and its crates from the mission
      (see below for your own files). A CTLD template is only switched off.
- **Buttons** —
    - **Apply** puts your changes into the configuration and creates the crates of new elements (a new template gets
      its own weight series, for example 1005.01, 1005.02…); the crates no template uses any more are removed.
      **Discard changes** goes back to the configuration. A template changed and not applied shows *(not applied)*.
    - **Propose a layout** — each radar with a limited coverage angle defends a direction (one radar the axis, two the
      axis and its back), its launchers spread around it, facing it; the other units go to the centre (one), on
      either side of it (two) or on a small circle round it (three or more).
    - **Place on the ring** — the CTLD 2 layout: one equal arc per element, every unit facing outward.
    - **Reset to default** — the shipped template again.
    - **New empty template**, **Duplicate** (a variant with its own crates, weights taken from the free ones of the
      series).
    - **Help** — a short guide to the editor.

The role and coverage angle come from the [Quaggles DCS datamine](https://github.com/Quaggles/dcs-lua-datamine)
shipped with ctld-tools: a unit with the "SAM LL" attribute is a launcher, one with "SAM SR" or "SAM TR" a radar.

## Your templates and CTLD's { #my-library }

The list on the left has two groups, **My templates** first, then **CTLD templates**, and two columns:

- **Mission** — the box puts the system in this mission. Loading a mission lists every AA system of its configuration,
  ticked as the mission saved them.
- **★** — a favourite. A new configuration (**Start from CTLD defaults**) ticks your favourites; when you have none,
  it ticks the CTLD templates and leaves yours out.

When one of your templates has the name of a CTLD one, both are listed and ticking one unticks the other. To run both,
duplicate yours under another name. A line can be marked:

- *this mission only* — the template is in the mission and not in your folder; its star, or **Save my templates**,
  saves it;
- *modified* — the mission holds a changed version of your template;
- *mission version* — it holds a changed version of a CTLD template.

A changed version stays in the group where you ticked it while the editor is open; after reopening a mission, a name you
also use is shown as yours. It is kept until you tick another one, which ctld-tools asks you to confirm.

The **Favourites** / **All** filter above the list hides what is neither a favourite nor ticked.

Your templates live in a folder outside any mission (by default `Documents\CTLD\AA templates`), read at each opening.
It holds your templates only.

**Your template always wins**: a new configuration uses it whenever it has the name of a CTLD one, favourite or not —
the favourites only decide what is ticked. To go back to the CTLD template, delete yours: the red trash can of **My
templates** removes its file after confirmation.

- **Load my templates** picks another folder.
- **Save my templates** writes the templates of this mission that are yours, and asks before changing a file.
  Loading a mission writes nothing.

A folder filled by an earlier version of ctld-tools keeps its files: a copy identical to a CTLD template is not listed
(its star goes to the CTLD template), one that differs is listed as yours.

Each template is one YAML file, `<name>.yaml`, that you can edit or copy by hand or by script:

```yaml
name: HAWK AA System
formatVersion: 2.9.0
defaultSet: true
side: 2
active: true
overCrating: reinforce
minSpacing: 10
depthStep: 30
clearance: 50
elements:
- unit: Hawk ln
  desc: HAWK Launcher
  crateWeight: 1004.01
  launcher: true
  traverse: 360
  units:
  - angle: 0
    distance: 50
    heading: 0
```

`name`, `formatVersion` (the catalogue version it was written for) and `defaultSet` are the header; the rest is
exactly an `aaSystemTemplates` entry.

## Settings

| Parameter | Default | Description |
|---|---|---|
| `AASystemLimitBLUE` | `20` | Max simultaneous complete AA systems for BLUE. |
| `AASystemLimitRED` | `20` | Max simultaneous complete AA systems for RED. |
| `AASystemCrateStacking` | `false` | Extra complete crate sets build a bigger site (see above). |
| `aaAssemblyDistance` | `500` | Max distance (m) between the crates and the reference point to assemble a system. |
| `aaRearmDistance` | `300` | Max distance (m) between a launcher crate and an existing system to rearm or repair it. |

Two templates must never share a crate weight: ctld-tools refuses to save such a configuration, naming both crates,
and CTLD logs a warning at start.
