// The one list of the AA template editor (FEAT-AA-TEMPLATE-LIST): my templates first, then CTLD's. The mission holds
// one template per name; a row says whether it is the one the mission holds.
import type { Template } from './aaLayout'

export type Group = 'mine' | 'ctld'
export type Mark = '' | 'mission_only' | 'mission_version' | 'modified' | 'unused'
export type Row = { name: string; group: Group; holds: boolean; ticked: boolean; mark: Mark }

type Templates = Record<string, Template>
type Loose = Record<string, unknown>

const copy = <T,>(v: T): T => JSON.parse(JSON.stringify(v)) as T

// Keys are compared in any order: a template read back from a file or the server may list them differently.
const canonical = (v: unknown): string =>
  JSON.stringify(v, (_k, x) => (x && typeof x === 'object' && !Array.isArray(x) ? Object.fromEntries(Object.entries(x).sort()) : x))

function both(a: Loose, b: Loose, key: string) {
  if (!(key in a) || !(key in b)) {
    delete a[key]
    delete b[key]
  }
}

/**
 * Whether two templates are one and the same system. The tick and the crate weights belong to the mission; a crate
 * setting of the editor is compared only when both sides carry it. Same rule as `aa_library.same` on the server.
 */
export function same(a: Template, b: Template): boolean {
  const x = copy(a) as unknown as Loose
  const y = copy(b) as unknown as Loose
  for (const t of [x, y]) {
    delete t.active
    for (const e of (t.elements ?? []) as Loose[]) delete e.crateWeight
  }
  both(x, y, 'section')
  both(x, y, 'allCrates')
  const xs = (x.elements ?? []) as Loose[]
  const ys = (y.elements ?? []) as Loose[]
  for (let i = 0; i < Math.min(xs.length, ys.length); i++) both(xs[i], ys[i], 'cratesPerSet')
  return canonical(x) === canonical(y)
}

/** `chosen` is the group last known to hold each name: a version that matches neither side stays there. */
export function rows(mission: Templates, mine: Templates, ctld: Templates, chosen: Record<string, Group> = {}): Row[] {
  const names = [...new Set([...Object.keys(mission), ...Object.keys(mine), ...Object.keys(ctld)])].sort()
  const out: Row[] = []
  for (const name of names) {
    const x = mission[name]
    const m = mine[name]
    const c = ctld[name]
    let holder: Group | null = null
    let version: Mark = ''
    if (x) {
      if (m && same(x, m)) holder = 'mine'
      else if (c && same(x, c)) holder = 'ctld'
      else {
        // Neither matches: it stays where it was ticked, else it is mine when I have a template of that name.
        holder = c && (!m || chosen[name] === 'ctld') ? 'ctld' : 'mine'
        version = holder === 'ctld' ? 'mission_version' : m ? 'modified' : 'mission_only'
      }
    }
    const active = x?.active !== false
    const row = (group: Group): Row => {
      const holds = holder === group
      return { name, group, holds, ticked: holds && active, mark: holds ? version : holder && active ? 'unused' : '' }
    }
    if (m || holder === 'mine') out.push(row('mine'))
    if (c) out.push(row('ctld'))
  }
  return [...out.filter((r) => r.group === 'mine'), ...out.filter((r) => r.group === 'ctld')]
}

/** A template ready to take a name in the mission: ticked. The server gives it crates of its own where needed. */
export function forMission(source: Template): Template {
  return { ...copy(source), active: true }
}
