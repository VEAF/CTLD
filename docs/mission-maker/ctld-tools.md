# Configuring CTLD with `ctld-tools`

`ctld-tools` lets you configure CTLD **without writing Lua**. It is a small **local web app**: you
double-click it, it opens in your browser, and you edit CTLD's complete configuration through forms —
every setting and every catalogue entry (crates, troop groups, aircraft, zones). Your changes are
validated at your desk, with clear errors, and injected straight into your mission.

You never look up crate weights or edit Lua by hand, and mistakes are caught before DCS.

## Get the tool

Download **`ctld-tools.exe`** from the [GitHub Releases](https://github.com/VEAF/CTLD/releases) page
— it is attached to each release. **No Python, no Node, no CTLD `src/` folder needed**: everything
(the default configuration, the DCS unit-type list, the web interface) is embedded in the single
file.

!!! warning "Unblock the .exe first (Windows)"
    Windows may block `.exe` files downloaded from the internet. If the tool doesn't start,
    right-click `ctld-tools.exe` → **Properties** → **General** tab → check **Unblock** at the bottom
    → **OK**.

### The tool carries its own CTLD

The exe **embeds the `CTLD.lua` it installs**, built from the commit its release was tagged on. It
downloads nothing and never updates itself: it works with no network, and the same exe always
installs the same engine.

A new CTLD therefore reaches your missions only when a **release is published** — day-to-day work
merged into the repository changes nothing for you. To move to it, download `ctld-tools.exe` again
from the [Releases](https://github.com/VEAF/CTLD/releases) page and re-inject into your mission;
re-injecting replaces what the tool wrote before instead of duplicating it.

!!! note "Take the *Latest* release"
    The release marked *Latest* is the last stable one. An entry marked *Pre-release* is a release
    candidate of the next version: take it only to try that version out.

You may also be handed a **dev build** — a `ctld-tools.exe` built from the day's work rather than
from a release, recognisable by the commit in its version (`2.0.0-rc6-a1b2c3d`). Only take one if
someone asks you to try something specific: it has no release notes and no documentation of its own.

## Open it

**Double-click `ctld-tools.exe`.** A small console window opens — that is the local server; leave it
open, closing it quits the tool — and your **browser** opens on the app. No command to type.

The app **starts on CTLD's default configuration**, so there is nothing to load before you begin.

(From a terminal you can also run `ctld-tools serve` to open it. The same file is a command-line tool
too — used by the CTLD build — but as a Mission Maker you won't need that.)

## Finding your way around

A strip across the top shows the three steps: **Load → Adjust → Inject into your mission**, with the
current one highlighted. The header always tells you which configuration is open, how many settings
you have changed, and whether your work is saved.

!!! tip "English or French"
    The interface follows your Windows language, and a **Language** picker in the header switches
    between English and French at any time — including the settings' own help texts. Your choice is
    remembered.

!!! tip "Built-in help"
    The **Help** button in the header opens a walkthrough of the editor in your language: the three
    steps, how to read a setting, what the validation lamp means, and the complete-snapshot rule. It
    also lists **your** configuration — every family with what it covers, and every mission-data table
    with how many entries it currently holds. It is generated from the configuration you have open, so
    it always describes what is actually in front of you.

The left column lists CTLD's **functional families** — General, Aircraft, Crates, Troops, Zones,
Boarding, FOB / FARP, JTAC, Recon, AA system, Beacons, Smoke, Mines, Parachute, Soldier weights. Pick
a family and you get **everything** about that part of CTLD in one place: its settings *and* its
catalogue entries, with a line under the title telling you what the family covers. Crates, for
instance, holds the crate settings *and* the list of crates you can spawn.

Within a family, settings are split into **Common settings** and an **Advanced settings** section
that stays folded until you need it (it opens by itself if it contains something you have changed).

**Don't know where a setting lives?** Use the **search box** — it looks through every family at once,
by name or by description, and tells you which family each result belongs to.

## Editing your configuration

Each setting shows a **plain-language name**, its unit where CTLD documents one (metres, kilograms,
seconds), a short description, and the right editor for its type — a switch for on/off, a dropdown
for fixed choices, a number or text box otherwise. A whole-number field (a soldier count, a quota,
a limit, a laser code) rounds or rejects a typed decimal; a continuous one (a weight, a distance,
a duration) does not. The **raw config name** (the one used in the CTLD documentation and on the
forums) is shown next to it in small type.

Catalogue entries — **crates**, **troop groups**, **aircraft capabilities** (pick an aircraft type
from the DCS list), **zones**, transport pilot names, vehicle weights — are edited as tables, at the
bottom of the family they belong to.

- **Folding.** The arrow on the title of each table, and of each section of the crate catalogue, folds
  it to that title line; click it again to unfold. The browser remembers what you folded; it is never
  written to your configuration.
- **Crate sections.** Next to each section title of the crate catalogue, **Hide on F10 menu** leaves
  that section out of the pilots' Request Equipment menu, and the red cross removes every crate of
  the section after one confirmation (the section stays, empty) — see
  [Hiding a section](crates-catalogue.md#hiding-a-section).
- **Aircraft types.** The list offered when you add an aircraft type holds the planes and helicopters
  of the DCS version the tool knows. Fields that take a vehicle or object type (crates, whole vehicles,
  AI zone stocks) offer every DCS type.
- **A mod aircraft** is not in the list. Declare its exact DCS type name in the **mod types** list
  (`modTypes`) so the validation accepts it, then type that same name in the add-an-aircraft-type field
  and click **+ Add aircraft**. Place one of these aircraft in the mission too, so that DCS loads the
  mod — see [Validating your config](asset-validation.md).

### Beacon sounds

The two beacon sounds — the audible one and the silent one FC3 aircraft use — are the one place
where a setting is a **file**, so they get a picker rather than a text box: **Default** uses the
sound the tool carries, **Custom** opens a file browser for your own `.ogg`.

A file you choose is read **immediately** and travels inside the mission. That matters more than it
sounds: reopening that `.miz` later brings the sound back with it, so you can reconfigure and
reinstall the mission **on another machine, months later, even if you have deleted the file you
originally picked**.

Two details worth knowing:

- **Inside the mission the file is renamed** to `CTLD_beacon_custom.ogg` (or
  `CTLD_beaconsilent_custom.ogg`). Your own file is untouched, and the tool keeps its name to show
  you — the reserved name is what lets it tell your sound apart from the bundled one, even when
  yours happens to be called `beacon.ogg` too.
- **A saved `.yaml` cannot carry the sound**, only its name. Reopen such a configuration and the
  tool will say the file is missing and refuse to install until you pick it again — better than a
  mission whose beacons are silent for reasons nobody can see. If the mission you are installing
  into already holds the file, there is nothing to do.

!!! tip "Adding the sound yourself"
    Typing a file name still works, for a sound you added through the Mission Editor: CTLD plays
    whatever `l10n/DEFAULT/<name>` you point it at. The picker is the supported path; the text
    field remains for a mission wired by hand.

### Undoing a change

Any setting you change is marked **changed**, and the family gets a counter in the left column, so
you can always see what you have touched. A **reset arrow** appears next to a changed setting and
puts CTLD's default value back.

Prefer to start over? **Start from CTLD defaults**. To pick up an earlier config, use
**Open a config file…** (a native file dialog). Either one warns you first if you have unsaved
changes.

### Validation

**Live validation** runs as you edit. A lamp in the header reads **VALID** or **CHECK**, and a panel
above the settings lists any problem in plain words — unknown DCS unit types, duplicate crate
weights, a whole-number field holding a decimal (from a hand-edited YAML, or a configuration saved
before this check existed), and so on. Click a problem and the app jumps straight to the setting it
concerns.

## Saving and using it

- **Save as…** writes your configuration to a file (a native save dialog) so you can reopen it later.
- **Inject into mission…** picks a mission and inserts your configuration into it as a MISSION START
  trigger, ready to play. The button stays **disabled while any validation error remains**.

Injection is **idempotent** — re-injecting updates the same trigger instead of duplicating it — and
places the trigger **first**, so it runs before CTLD.

**Configuration only.** By default the install writes the CTLD engine, the beacon sounds and your configuration.
Tick **Configuration only** next to the button for a mission that already loads CTLD its own way (a script of
yours, a server loader): only your configuration is written, and an engine trigger left by an earlier full install
is removed.

After you pick the mission, and before anything is written, the tool looks at how the mission loads CTLD: a
trigger that runs a script mentioning `CTLD.lua`, or that includes a file named `CTLD.lua` (the tool's own triggers
do not count). When the box and the mission disagree, it asks:

- **The box is unticked and the mission already loads CTLD**: a full install would load the engine twice. The
  window names the triggers it found and offers **Configuration only** (the default), **Install anyway** (for
  example to replace an old engine added by hand) or **Cancel**.
- **The box is ticked and the mission loads no CTLD engine**: CTLD would not start. The window offers **Full
  install** (the default), **Configuration only anyway** (when the engine loads in a way the tool cannot see) or
  **Cancel**.

Nothing is written before you answer, and the box then shows the mode that was written. An engine renamed by hand
(not `CTLD.lua`) is not recognised.

!!! warning "Back up your mission and test it in DCS"
    Injection edits the mission directly. Keep a backup, and open the result in DCS once to confirm
    it loads and CTLD picks up your config. The tool validates the structure, but only DCS confirms
    the mission runs.

## The complete-snapshot model

Your configuration is a **complete snapshot**, not a list of changes: it **fully replaces** CTLD's
defaults. Anything you remove from a list is absent at runtime — not silently defaulted. (A *setting* is
different: it cannot be removed, so CTLD falls back to its default and says so at mission start.) That is why you always
**start from the defaults** (or an existing config): so nothing is lost by accident.

### When CTLD is updated

CTLD stamps a **catalogue version** on its configuration (`2.3.0` today). It changes only when CTLD gains a
setting or a field, not at every release. The tool's header shows two versions: **Config version**, the one
your opened configuration was written against, and **Tool catalogue**, the one this copy of the tool carries,
highlighted when they differ.

When you open a configuration or a mission, **the tool brings it up to date and tells you what it added**:

- every **setting** the configuration lacks is added with its default value;
- for a configuration written against an *older* version, the **fields** the catalogue gave to the entries you
  already have are added too: the crate spawn sector and distance of each aircraft type, the size of a crate
  model. An aircraft type or a crate you added yourself is left alone, and a list or an entry you removed is not
  re-created.

**Nothing you entered is ever changed.** If a default changed since you wrote your configuration, the tool lists
it for information and keeps your value.

A summary lists everything that was added, the fields grouped by aircraft type or crate model, with an **Undo**
button on each line; you can keep working while it is shown. The configuration counts as unsaved until you save
it, and saving writes the current catalogue version: a field you remove afterwards stays removed the next time
you open it.

!!! note "Hand-written configurations"
    A configuration that never goes through the tool still works. For a missing setting CTLD uses its default
    and shows a notice at mission start that gives the configuration's version and the catalogue version.
    `ctld-tools validate` prints both versions when they differ.

## Loading it by hand (alternative to inject)

If you would rather add the trigger yourself, load the configuration exactly like the hand-written
template:

1. **MISSION START → DO SCRIPT FILE** → your `CTLD_userConfig.lua`
2. **MISSION START → DO SCRIPT FILE** → `CTLD.lua`

The configuration trigger must come **before** the CTLD trigger. See
[Configuration](configuration.md) for the hand-written Lua path — fully supported for power users;
`ctld-tools` is the recommended path for most missions.
