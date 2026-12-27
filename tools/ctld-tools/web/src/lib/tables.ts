// Field specs for the structured Data tables — the editor type per field, since the
// schema only carries descriptions (not types). Tooltips come from schema.tableFields.

import { t } from './i18n.svelte'
import { humanize } from './labels'
import type { TableField } from './api'
import type { EditorType } from './model'

export interface Field {
  name: string
  type: EditorType
  tip?: string | null
  choices?: string[]
  /** Per value of `choices`: a readable label and a description (FEAT-TROOP-DROP-ORDER). */
  choiceLabels?: Record<string, string>
  choiceTips?: Record<string, string>
  /** The value an absent entry means: shown, never written. */
  default?: string
}

// Fields with a translated heading (`web.field.<name>`); anything else falls back to a label
// derived from the field name. Each wording restates the field's own schema description
// (`tableFields` in CTLD_config_schema.yaml) — e.g. `at` is "Number of anti-tank soldiers (RPG)".
const LABELLED_FIELDS = new Set([
  'vehicleTypes',
  'vehicleStock',
  'troopTemplates',
  'troopStock',
  'isPickup',
  'isDropoff',
  'dcsZoneName',
  'coalition',
  'cargoType',
  'dropOrder',
  'aiDropMode',
  'aaAxis',
  'aa',
  'at',
  'canPickup',
  'colour',
  'cratesRequired',
  'desc',
  'groupSize',
  'iconId',
  'inf',
  'isJTAC',
  'jtac',
  'mg',
  'mortar',
  'name',
  'side',
  'spawnAs',
  'troopLimit',
  'unit',
  'weight',
  'zoneName',
])

/** A readable column heading for a table field. */
export function fieldLabel(field: string): string {
  return LABELLED_FIELDS.has(field) ? t(`web.field.${field}`) : humanize(field)
}

/**
 * The `<datalist>` of DCS type names, mounted once in App.svelte and referenced by every field that
 * takes a DCS type. Any such field is a combo — pick from the 1000+ datamine types, or type a name
 * freely (a mod's type will not be in the list).
 */
export const DCS_TYPES_LIST = 'dcs-types'

/**
 * The `<datalist>` of the aircraft types only (planes and helicopters), for the "add an aircraft
 * type" picker (FEAT-CRATE-SECTION-VISIBILITY). Mounted beside DCS_TYPES_LIST, which keeps every
 * type for the other fields; a mod aircraft is still typed freely.
 */
export const DCS_AIRCRAFT_LIST = 'dcs-aircraft'

/** The types that spawn as an aeroplane or a helicopter, from /api/dcs-types' `spawnAs`. */
export function aircraftTypes(types: string[], spawnAs: Record<string, string>): string[] {
  return types.filter((type) => spawnAs[type] === 'AIRPLANE' || spawnAs[type] === 'HELICOPTER')
}

// Every count in a troop group is a number, `jtac` included — the catalogue ships `jtac: 1` and
// `jtac: 2`. Typing it `boolean` (as this did) rendered a checkbox that was unchecked for any numeric
// value, so "JTAC Group" and "JTAC Group 2" looked identical and "Single JTAC" looked empty; worse,
// toggling it wrote `true`/`false` into the Mission Maker's YAML in place of the count.
// `'integer'` (not `'number'`): a soldier/launcher count is whole by nature (FIX-CTLD-TOOLS-INTEGER-FIELDS
// ticket 02, closing GitHub issue #157 — the reported bug was exactly a decimal in this table's `inf`).
export const TROOP_FIELDS: Omit<Field, 'tip'>[] = [
  { name: 'name', type: 'string' },
  { name: 'inf', type: 'integer' },
  { name: 'mg', type: 'integer' },
  { name: 'at', type: 'integer' },
  { name: 'aa', type: 'integer' },
  { name: 'mortar', type: 'integer' },
  { name: 'jtac', type: 'integer' },
  // FEAT-TROOP-DROP-ORDER: a closed set; its values, labels and descriptions come from the schema.
  { name: 'dropOrder', type: 'string' },
]

// Merge a field spec with the schema metadata for a table (schema.tableFields[table]): the
// tooltip, and the allowed values when the schema declares a closed set.
export function withTips(fields: Omit<Field, 'tip'>[], meta: Record<string, TableField> | undefined): Field[] {
  return fields.map((f) => ({
    ...f,
    tip: meta?.[f.name]?.tip ?? null,
    choices: f.choices ?? meta?.[f.name]?.choices ?? undefined,
    choiceLabels: f.choiceLabels ?? meta?.[f.name]?.choiceLabels ?? undefined,
    choiceTips: f.choiceTips ?? meta?.[f.name]?.choiceTips ?? undefined,
    default: f.default ?? meta?.[f.name]?.default ?? undefined,
  }))
}

// capabilitiesByType: type → record with boolean flags, numeric maxima, and two vehicle lists.
export const AIRCRAFT_BOOLS = [
  'cratesEnabled',
  'troopsEnabled',
  'canSlingload',
  'canParachuteDrop',
  'useNativeDcsCargoSystem',
  'canTransportWholeVehicle',
  'convertNativeLoadToCTLD',
]
// Onboard-capacity limits are whole counts (FIX-CTLD-TOOLS-INTEGER-FIELDS ticket 02);
// `maxVehicleWeight` is a continuous kg value and stays `'number'`.
export const AIRCRAFT_NUMS: Omit<Field, 'tip'>[] = [
  { name: 'maxCratesOnboard', type: 'integer' },
  { name: 'maxTroopsOnboard', type: 'integer' },
  { name: 'maxWholeVehiclesOnboard', type: 'integer' },
  { name: 'maxVehicleWeight', type: 'number' },
  // Where the crates requested for this aircraft spawn (FEAT-NATIVE-CRATE-SPAWN-NEAR): metres to the first
  // crate, in the sector chosen below. Empty / 0 = not declared, the default spawn rule applies.
  { name: 'crateSpawnDistance', type: 'number' },
]

// The closed set of sectors the engine accepts for `crateSpawnSector`; the schema's own `choices` win when present.
export const CRATE_SPAWN_SECTORS = ['side', 'rear', 'front']

export function blankAircraft(): Record<string, unknown> {
  const rec: Record<string, unknown> = {}
  for (const b of AIRCRAFT_BOOLS) rec[b] = false
  for (const n of AIRCRAFT_NUMS) rec[n.name] = 0
  rec.loadableVehiclesBLUE = []
  rec.loadableVehiclesRED = []
  return rec
}
