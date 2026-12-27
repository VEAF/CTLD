// Layout rules of the AA system template editor (FEAT-AA-SYSTEM-TEMPLATES ticket 06).
//
// Polar convention of the catalogue and the engine: `angle` 0 is straight along the main defence axis, 90 to its
// right; `distance` in metres from the site centre; `heading` in degrees relative to the axis. `layout` mirrors
// CTLDCrateAssemblyManager.layout in src/CTLD_aasystem.lua so the preview shows what the game will build.

export type Unit = { angle: number; distance: number; heading: number }
export type Element = {
  unit: string
  desc?: string
  crateWeight?: number
  noCrate?: boolean
  /** Editor only, see aaCrates. */
  cratesPerSet?: number
  launcher?: boolean
  radar?: boolean
  traverse?: number
  overCrating?: OverCrating
  units: Unit[]
}
export type OverCrating = 'reinforce' | 'opposite' | 'depth'
export type Template = {
  side?: number
  active?: boolean
  overCrating?: OverCrating
  minSpacing?: number
  depthStep?: number
  clearance?: number
  elements: Element[]
  /** Editor only, see aaCrates. */
  section?: string
  allCrates?: boolean
}
export type Placed = Unit & { element: number; extra: boolean }

export const OVER_CRATING: OverCrating[] = ['reinforce', 'opposite', 'depth']
export const RING = 50

/** Angle in degrees folded into ]-180, 180]. */
export function norm(a: number): number {
  const r = (((a % 360) + 360) % 360)
  return r > 180 ? r - 360 : r
}

/** Map position (x right, y along the axis) of a polar unit, in metres. */
export function toXY(angle: number, distance: number): [number, number] {
  const r = (angle * Math.PI) / 180
  return [distance * Math.sin(r), distance * Math.cos(r)]
}

/** Polar position (angle, distance) of a map position, rounded to whole degrees and metres. */
export function toPolar(x: number, y: number): [number, number] {
  return [norm(Math.round((Math.atan2(x, y) * 180) / Math.PI)), Math.round(Math.hypot(x, y))]
}

function gap(a: Unit, b: Unit): number {
  const [x1, y1] = toXY(a.angle, a.distance)
  const [x2, y2] = toXY(b.angle, b.distance)
  return Math.hypot(x1 - x2, y1 - y2)
}

/**
 * Every unit of the site with `sets` complete crate sets per element (1 = as drawn), as the engine lays it out:
 * extra sets follow the element's option, else the template's; the drawn units never move and each extra unit
 * steps away from the centre until it is at least minSpacing from every other unit.
 */
export function layout(t: Template, sets = 1): Placed[] {
  const out: Placed[] = []
  const nParts = t.elements.length
  t.elements.forEach((e, ei) => {
    const s = Math.max(1, Math.floor(sets))
    const mode = e.overCrating ?? t.overCrating ?? 'reinforce'
    const units = e.units
    const n = units.length
    const outward = n > 0 && units.every((u) => u.heading === u.angle)
    const placed: Placed[] = []
    for (let j = 0; j < s; j++) {
      units.forEach((u, i) => {
        let { angle: a, distance: d, heading: h } = u
        if (j > 0) {
          if (mode === 'opposite') {
            a += (360 * j) / s
            h += (360 * j) / s
          } else if (mode === 'depth') {
            d += j * (t.depthStep ?? 30)
          } else {
            let g: number
            if (n > 1) {
              const o = i < n - 1 ? units[i + 1] : units[i - 1]
              g = Math.abs(((((o.angle - a + 180) % 360) + 360) % 360) - 180)
            } else g = nParts > 0 ? 360 / nParts : 0
            a += (g * j) / s
            if (outward) h = a
          }
        }
        placed.push({ angle: a, distance: d, heading: h, element: ei, extra: j > 0 })
      })
    }
    out.push(...placed)
  })
  // Spacing over the whole site: an extra unit also keeps clear of the other elements' units.
  const want = t.minSpacing ?? 10
  const settled = out.filter((p) => !p.extra)
  for (const p of out.filter((q) => q.extra)) {
    const limit = p.distance + 1000
    while (p.distance < limit && settled.some((o) => gap(p, o) < want)) p.distance += 1
    settled.push(p)
  }
  return out
}

/** How far ahead of the aircraft the site centre goes: at least 100 m, every unit a clearance from the aircraft. */
export function centreDistance(t: Template, sets = 1): number {
  const far = layout(t, sets).reduce((m, u) => Math.max(m, u.distance), 0)
  return Math.max(100, far + (t.clearance ?? 50))
}

/** The CTLD 2 layout: one equal arc of the ring per element, its units spread in it, facing outward. */
export function placeOnRing(t: Template): Template {
  const seg = 360 / Math.max(1, t.elements.length)
  return {
    ...t,
    elements: t.elements.map((e, k) => ({
      ...e,
      units: e.units.map((_, i) => {
        const a = norm(seg * k + (seg / e.units.length) * i)
        return { angle: a, distance: RING, heading: a }
      }),
    })),
  }
}

/**
 * The proposed layout agreed on the pilot: each sector-limited radar defends one direction (1: the axis; 2: the
 * axis and its back; N: 360/N apart), near the centre facing it; the launchers are shared among the radars and
 * spread on the ring around each radar's direction, facing it, at least minSpacing apart; the other elements near
 * the centre on the sides. Without a sector-limited radar the launchers spread on the whole ring facing outward.
 */
export function propose(t: Template): Template {
  const inner = 22
  const next: Template = { ...t, elements: t.elements.map((e) => ({ ...e, units: e.units.map((u) => ({ ...u })) })) }
  type Ref = { e: Element; i: number }
  const radars: Ref[] = []
  const launchers: Ref[] = []
  const others: Ref[] = []
  for (const e of next.elements) {
    e.units.forEach((_, i) => {
      if (e.launcher) launchers.push({ e, i })
      else if (e.radar && (e.traverse ?? 360) < 360) radars.push({ e, i })
      else others.push({ e, i })
    })
  }
  const set = (r: Ref, a: number, d: number, h: number) => {
    r.e.units[r.i] = { angle: norm(Math.round(a)), distance: Math.round(d), heading: norm(Math.round(h)) }
  }
  const dirs = radars.map((_, k) => (360 * k) / radars.length)
  radars.forEach((r, k) => set(r, dirs[k], inner, dirs[k]))
  if (dirs.length) {
    const minStep = (2 * Math.asin(Math.min(1, (t.minSpacing ?? 10) / (2 * RING))) * 180) / Math.PI
    const groups: Ref[][] = dirs.map(() => [])
    launchers.forEach((l, i) => groups[i % dirs.length].push(l))
    groups.forEach((g, k) => {
      const n = g.length
      const maxArc = Math.min(150, 360 / dirs.length - minStep)
      const step = n > 1 ? Math.max(minStep, Math.min(maxArc / (n - 1), 25)) : 0
      g.forEach((l, i) => set(l, dirs[k] + step * (i - (n - 1) / 2), RING, dirs[k]))
    })
  } else {
    launchers.forEach((l, i) => {
      const a = (360 * i) / launchers.length
      set(l, a, RING, a)
    })
  }
  // The units that are not launchers (radars all round, command posts...): one at the centre, two on either side,
  // three or more on a small circle round the centre, facing outward (maintainer, 2026-12-27).
  if (others.length === 1) set(others[0], 0, 0, 0)
  else if (others.length === 2) others.forEach((o, i) => set(o, i ? -90 : 90, inner, i ? -90 : 90))
  else {
    const n = others.length
    const r = Math.max(inner, (t.minSpacing ?? 10) / (2 * Math.sin(Math.PI / n)) + 1)
    // Turned by half a step when a unit would stand on a directional radar (review, 2026-12-27).
    const near = (a: number) => dirs.some((d) => Math.abs(norm(a - d)) < 15)
    const start = Array.from({ length: n }, (_, i) => 90 + (360 * i) / n).some(near) ? 90 + 180 / n : 90
    others.forEach((o, i) => {
      const a = start + (360 * i) / n
      set(o, a, r, a)
    })
  }
  return next
}
