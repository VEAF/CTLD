// The ctld-tools-only partial AIZ_ naming convention (FEAT-CTLD-TOOLS-AIZ-SYNC ticket 03) — see
// CONTEXT.md's "Tool-only naming convention" glossary entry and ADR 0017. The CTLD engine never
// parses this; it is purely an authoring shortcut this app uses to pre-fill `aiZones` entries.
//
// Format: AIZ_<name>_<coalition:R|B|N>_<P|D>_<cargoType-or-aiDropMode>[_<trailing...>]
// On a drop-off zone a fifth field that is a whole number from 0 to 360 is the AA defence axis (`aaAxis`, magnetic
// degrees, FEAT-AA-SYSTEM-TEMPLATES): `AIZ_front_B_D_G_270`. On a pickup zone the fifth field stays ignored.
// Parsed strictly left-to-right and positionally (not right-anchored like EXZ_'s `<name>`,
// ADR 0016): `name` is exactly the second `_`-delimited segment, because — unlike EXZ_'s fixed
// two-field tail — anything after the 4th field here is an arbitrary-length trailing suffix
// (e.g. a legacy stock-number like the `_10` in `AIZ_depot_B_P_V_10`), so there is no fixed end
// to anchor on. This constrains `name` to a single token; see ADR 0017.

type Zone = Record<string, unknown>

export type Coalition = 'RED' | 'BLUE' | 'NEUTRAL'

export interface AizParsed {
  dcsZoneName: string
  coalition: Coalition
  isPickup: boolean
  isDropoff: boolean
  cargoType?: string
  aiDropMode?: string
  aaAxis?: number
}

const COALITION_CODES: Record<string, Coalition> = { R: 'RED', B: 'BLUE', N: 'NEUTRAL' }
const CARGO_TYPES = new Set(['T', 'V', 'TV'])
const DROP_MODES = new Set(['G', 'P', 'GP'])

/**
 * The safe `troopStock` a newly created pickup zone needs when its cargo includes troops — absent
 * `troopStock` does not mean "unlimited", it means the engine never offers troops there at all
 * (`CTLD_core.lua`: "troopStock=nil → pickup disabled for this zone", no fallback). `vehicleStock`
 * gets no equivalent default: its absence is a legitimate mode (the engine falls back to whatever
 * is physically placed in the zone), so leaving it unset is a real Mission Maker choice, not a gap.
 * Shared by every zone-creation path (the naming-convention reconciliation below, and
 * `AiZonesEditor`'s own "+ AI zone" button) so neither ever behaves differently from the other.
 */
export function defaultTroopStock(cargoType: string | undefined): Record<string, number> | undefined {
  return cargoType?.includes('T') ? { All: -1 } : undefined
}

/** Parses one DCS zone name against the AIZ_ convention, or returns null when it doesn't match. */
export function parseAizZoneName(dcsZoneName: string): AizParsed | null {
  const parts = dcsZoneName.split('_')
  if (parts.length < 5 || parts[0] !== 'AIZ') return null

  const coalition = COALITION_CODES[parts[2]]
  if (!coalition) return null

  const pOrD = parts[3]
  if (pOrD !== 'P' && pOrD !== 'D') return null
  const isPickup = pOrD === 'P'

  const fourth = parts[4]
  if (isPickup ? !CARGO_TYPES.has(fourth) : !DROP_MODES.has(fourth)) return null

  const fifth = parts[5]
  const axis = !isPickup && fifth !== undefined && /^\d+$/.test(fifth) ? Number(fifth) : NaN
  return {
    dcsZoneName,
    coalition,
    isPickup,
    isDropoff: !isPickup,
    ...(isPickup ? { cargoType: fourth } : { aiDropMode: fourth }),
    ...(axis >= 0 && axis <= 360 ? { aaAxis: axis } : {}),
  }
}

/**
 * Every AIZ_-convention zone in `missionZoneNames` with no existing `aiZones` entry for that exact
 * `dcsZoneName` gets a new one, its 4 parseable fields filled in. `troopStock` gets the safe
 * `defaultTroopStock` above when the cargo includes troops — absent `troopStock` isn't a "still
 * needs attention" placeholder, it silently disables troop pickup entirely. `vehicleStock` stays
 * genuinely absent either way (see `defaultTroopStock`'s own doc for why the two differ).
 *
 * Additions only: an existing entry is never overwritten, and a zone name that doesn't match the
 * convention is never touched, whatever happens to it in the mission — see ticket 04 for the
 * (confirmation-gated) removal half of this reconciliation.
 *
 * Returns the same array reference when nothing changed, so a caller can cheaply tell whether an
 * update actually happened.
 */
export function addMissingAizZones(missionZoneNames: string[], existingZones: Zone[]): Zone[] {
  const known = new Set(existingZones.map((z) => String(z.dcsZoneName ?? '')))
  const additions: Zone[] = []
  for (const name of missionZoneNames) {
    if (known.has(name)) continue
    const parsed = parseAizZoneName(name)
    if (!parsed) continue
    const troopStock = defaultTroopStock(parsed.cargoType)
    additions.push((troopStock ? { ...parsed, troopStock } : parsed) as unknown as Zone)
  }
  return additions.length ? [...existingZones, ...additions] : existingZones
}

/**
 * Every `aiZones` entry that is a **removal candidate**: its `dcsZoneName` matches the AIZ_
 * convention, and that exact zone is no longer in `missionZoneNames`. Never includes an entry
 * whose name doesn't match the convention, whatever happened to its zone — that stays outside
 * this reconciliation's scope entirely (`ctld-tools validate`'s job, not this one's).
 *
 * A caller must confirm before actually removing these (ticket 04) — this only identifies them.
 */
export function findOrphanedAizZones(missionZoneNames: string[], existingZones: Zone[]): Zone[] {
  const present = new Set(missionZoneNames)
  return existingZones.filter((z) => {
    const name = String(z.dcsZoneName ?? '')
    return parseAizZoneName(name) !== null && !present.has(name)
  })
}
