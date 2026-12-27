// The crates of an AA system template (FEAT-AA-TEMPLATE-CRATES). The editor shows three settings that live in
// spawnableCrates, not in aaSystemTemplates: crates per set of each element (0 = no crate), the section of the
// template and whether it is offered as "All crates". `hydrate` reads them, `strip` removes them.
import type { Template } from './aaLayout'

export type Crate = Record<string, unknown>
export type Crates = Record<string, Crate[]>

const key = (w: unknown) => (typeof w === 'number' ? Math.round(w * 100) : undefined)
const all = (crates: Crates) => Object.values(crates).flat()

/** Weight keys of a template's crates: those its elements name, and its repair crate. */
function own(t: Template, name: string, crates: Crates): Set<number> {
  const out = new Set<number>()
  for (const e of t?.elements ?? []) {
    const k = key(e.crateWeight)
    if (!e.noCrate && k !== undefined) out.add(k)
  }
  for (const c of all(crates)) {
    const k = key(c.weight)
    if (c._repairFor === name && k !== undefined) out.add(k)
  }
  return out
}

function isSetOf(c: Crate, weights: Set<number>): boolean {
  const m = c.mixedSet
  return Array.isArray(m) && m.length > 0 && m.every((w) => weights.has(key(w)!))
}

const crateOf = (crates: Crates, w: unknown) => all(crates).find((c) => key(c.weight) === key(w) && key(w) !== undefined)

export function sectionOf(t: Template, crates: Crates): string {
  for (const e of t?.elements ?? []) {
    if (e.noCrate) continue
    const found = Object.keys(crates).find((s) => crates[s].some((c) => key(c.weight) === key(e.crateWeight)))
    if (found) return found
  }
  return Object.keys(crates).find((s) => s.includes('SAM')) ?? ''
}

export function hydrate(t: Template, name: string, crates: Crates): Template {
  const weights = own(t, name, crates)
  return {
    ...structuredCopy(t),
    elements: (t?.elements ?? []).map((e) => ({
      ...structuredCopy(e),
      cratesPerSet: e.noCrate ? 0 : Number(crateOf(crates, e.crateWeight)?.cratesRequired ?? 1),
    })),
    section: sectionOf(t, crates),
    // Nothing to read yet: offered, as a new template is.
    allCrates: !weights.size || all(crates).some((c) => isSetOf(c, weights)),
  }
}

/** True when an "All crates" entry of the template is not exactly one complete set. */
export function handChanged(t: Template, name: string, crates: Crates): boolean {
  const weights = own(t, name, crates)
  const entries = all(crates).filter((c) => isSetOf(c, weights))
  if (!entries.length) return false
  if (entries.length > 1) return true
  const standard: number[] = []
  for (const e of t.elements) {
    if (e.noCrate || key(e.crateWeight) === undefined) continue
    const n = Number(crateOf(crates, e.crateWeight)?.cratesRequired ?? 1)
    for (let i = 0; i < n; i++) standard.push(key(e.crateWeight)!)
  }
  const members = (entries[0].mixedSet as unknown[]).map((w) => key(w)!)
  return JSON.stringify(members.sort()) !== JSON.stringify(standard.sort())
}

/** Which template manages a crate entry, if any. */
export function ownerOf(templates: Record<string, Template>, crates: Crates): (c: Crate) => string | undefined {
  const owned = Object.entries(templates).map(([name, t]) => [name, own(t, name, crates)] as const)
  // Two crates of one weight are a collision: both stay editable, so it can be fixed.
  const seen = all(crates).map((c) => key(c.weight))
  const shared = new Set(seen.filter((k, i) => k !== undefined && seen.indexOf(k) !== i))
  return (c) => {
    if (shared.has(key(c.weight))) return undefined
    return owned.find(([, w]) => (c.mixedSet ? isSetOf(c, w) : w.has(key(c.weight)!)))?.[0]
  }
}

export function strip(templates: Record<string, Template>): Record<string, Template> {
  const out: Record<string, Template> = {}
  for (const [name, t] of Object.entries(templates)) {
    const { section: _s, allCrates: _a, ...rest } = structuredCopy(t)
    out[name] = { ...rest, elements: (rest.elements ?? []).map(({ cratesPerSet: _n, ...e }) => e) }
  }
  return out
}

function structuredCopy<T>(v: T): T {
  return JSON.parse(JSON.stringify(v)) as T
}
