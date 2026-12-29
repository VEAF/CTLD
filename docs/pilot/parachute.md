# Parachute

Sometimes you cannot — or do not want to — land. The zone is hot, the terrain is bad, or
you are simply moving too fast to bother setting down. The parachute drop lets you deliver
crates, troops and vehicles while still in the air: overfly the drop point, pull the right
F10 entry, and CTLD floats the cargo down for you.

## Utility

A parachute drop is a **fly-over delivery**. Anything you are carrying — CTLD crates, embarked
troops, or a loaded vehicle — leaves the aircraft the instant you trigger the drop and settles
onto the ground a few seconds later, offset ahead of and around your track. Use it to resupply
a contested position, insert infantry without exposing the helicopter to a hover, or seed
equipment across an area from altitude.

The delivery is *virtual*: for helicopters CTLD computes where the cargo lands and places it
there after a short descent, so you will not see a 3D canopy under the aircraft. (Some
fixed-wing transports use the DCS native parachute instead, with a real animated canopy — see
[How it works](#how-it-works).) Troops can be seen jumping and descending under canopy when the server has the
[ParaSimNative mod](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative) installed — see
[Animated troop parachute](#animated-troop-parachute).

## How it works

When you trigger a drop, each item is removed from the aircraft immediately and scheduled to
touch down after a simulated descent. The landing point is not straight below you:

- **Inertia** carries the cargo forward along your flight path — the faster you are flying,
  the further ahead it lands.
- **Lateral drift** scatters each item by a random distance and direction, so an 8-man squad
  lands spread around the drop zone rather than stacked on one spot.

Higher and faster means a longer, more scattered fall; low and slow drops tighter. Plan your
run so the computed footprint falls where you want it.

Two things are worth knowing before you drop:

- **Altitude gate.** Each payload type has a minimum height above ground. If you trigger a drop
  below it, the action is refused and you get an on-screen message
  (`Altitude too low for parachute drop. Minimum: <n>m AGL (current: <n>m AGL)`); the cargo
  stays onboard. Climb and try again. The exact minimums are set by the mission maker — see the
  [Mission Maker guide](../mission-maker/index.md).
- **Crates auto-assemble on landing.** When several crates of the same vehicle land close
  together, CTLD unpacks them automatically into the finished vehicle at the centre of the
  group — no ground crew and no F10 unpack step needed. Drop the full set of crates over the
  same point and the vehicle builds itself where they land. Air defence systems are the exception: their part and
  repair crates stay on the ground where they land, to be assembled from the **Unpack** menu.

For fixed-wing transports such as the C-130 and the Hercules, crates use the **DCS native
parachute** instead: load them, climb to drop altitude, and use the aircraft's own DCS
parachute function (not the CTLD menu). DCS animates a real canopy and CTLD follows the crates
down and claims them when they touch down. A whole vehicle carried by the C-130J-30 works the same way:
released in flight with the DCS parachute, it falls alive under its canopy and is ready to load again once
it has landed. Drop it from a high enough altitude (a test drop from about 700 m destroyed the vehicle at
release, one from about 1500 m landed intact). Which aircraft behave which way is a mission-maker setting.

> **DCS native cargo cannot be parachuted from the CTLD menu.** Crates loaded through the DCS
> standard cargo UI (rather than the CTLD **Load Crate** menu) are excluded from **Parachute
> Crates**. This is a DCS limitation — there is no way to free an aircraft cargo slot in
> flight. If you intend to parachute crates, load them via the CTLD F10 menu. See
> [Crates](crates.md).

## Animated troop parachute

When the server has the **ParaSim** mod installed ([download it here](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative);
ParaSimNative 0.3 or later, on the server only), the troops you parachute are no longer virtual:

- the soldiers jump from your aircraft one after the other, and you see each of them descend under canopy;
- each lands where his exit, your flight path and the wind take him, so the team lands scattered;
- once all are down, the team stands where they landed, with its real weapons (a mortar's servant beside its
  mortar), and acts like any team you drop: its JTAC lases, the team moves out;
- the announced time (`landing in ~N s`) is the real descent, about 4.3 m/s.

A stick leaves the aircraft in a few seconds. A soldier who could not jump because your aircraft was destroyed
is lost; if no soldier reaches the ground, you read `Parachute drop failed: troops lost.`.

Without the mod, the troop parachute stays virtual, as described above. Crates and vehicles are not concerned.

## Activation

Parachute entries live under the **F10 → CTLD** menu and appear only when three conditions are
met at once:

1. your aircraft type is cleared for parachute drops (a mission-maker setting),
2. you are **in flight** (they vanish on the ground), and
3. you actually have the matching cargo onboard.

When those hold, up to three entries become available:

| Menu path | Drops |
| --- | --- |
| **F10 → CTLD → Crate Commands → Parachute Crates** | All CTLD-loaded crates (crates in an active virtual sling-load are excluded) |
| **F10 → CTLD → Troop Commands → Parachute Troops** | Your embarked troops |
| **F10 → CTLD → Vehicle Commands → Parachute Vehicle** | The loaded vehicle |

**Multiple troop groups onboard.** If you are carrying more than one troop group, **Parachute
Troops** becomes a submenu:

- **Parachute All** — drops every group in one pass.
- **[1] <group>**, **[2] <group>**, … — drops one named group at a time.

Each group still lands with its own inertia and scatter.

Related cockpit operations: [Troop transport](troop-transport.md) ·
[Crates](crates.md) · [Vehicles](vehicles.md) · [Sling-load](slingload.md). For altitude gates,
descent rates, drift tuning and per-aircraft enablement, see the
[Mission Maker guide](../mission-maker/index.md).
