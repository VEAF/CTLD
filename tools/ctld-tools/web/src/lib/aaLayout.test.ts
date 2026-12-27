import { describe, expect, it } from 'vitest'
import { centreDistance, layout, placeOnRing, propose, toPolar, toXY, type Template } from './aaLayout'

// FEAT-AA-SYSTEM-TEMPLATES ticket 06: the editor's layout rules, mirroring the engine.

const ring = (n: number, from: number, step: number, outward = true) =>
  Array.from({ length: n }, (_, i) => {
    const a = from + step * i
    return { angle: a, distance: 50, heading: outward ? a : 0 }
  })

const patriot = (): Template => ({
  overCrating: 'reinforce',
  minSpacing: 10,
  depthStep: 30,
  clearance: 50,
  elements: [
    { unit: 'Patriot ln', launcher: true, traverse: 220, units: ring(8, 0, 11.25) },
    { unit: 'Patriot str', radar: true, traverse: 110, units: ring(2, 90, 45) },
    { unit: 'Patriot ECS', traverse: 360, units: ring(1, 180, 0) },
    { unit: 'Patriot AMG', noCrate: true, traverse: 360, units: ring(1, 270, 0) },
  ],
})

const minGapWithExtras = (units: ReturnType<typeof layout>) => {
  let m = Infinity
  for (let i = 0; i < units.length; i++)
    for (let j = i + 1; j < units.length; j++) {
      if (!units[i].extra && !units[j].extra) continue
      const [x1, y1] = toXY(units[i].angle, units[i].distance)
      const [x2, y2] = toXY(units[j].angle, units[j].distance)
      m = Math.min(m, Math.hypot(x1 - x2, y1 - y2))
    }
  return m
}

describe('polar convention', () => {
  it('round-trips a position', () => {
    const [x, y] = toXY(90, 50)
    expect(toPolar(x, y)).toEqual([90, 50])
  })
})

describe('place on the ring (CTLD 2)', () => {
  it('gives each element an equal arc, units facing outward', () => {
    const t = placeOnRing(patriot())
    expect(t.elements[0].units[1]).toEqual({ angle: 11.25, distance: 50, heading: 11.25 })
    expect(t.elements[1].units.map((u) => u.angle)).toEqual([90, 135])
    expect(t.elements[3].units[0].angle).toBe(-90)
  })
})

describe('propose a layout', () => {
  it('puts the two Patriot radars back to back with four launchers each facing them', () => {
    const t = propose(patriot())
    expect(t.elements[1].units.map((u) => [u.angle, u.heading])).toEqual([
      [0, 0],
      [180, 180],
    ])
    const front = t.elements[0].units.filter((u) => u.heading === 0)
    const back = t.elements[0].units.filter((u) => u.heading === 180)
    expect(front).toHaveLength(4)
    expect(back).toHaveLength(4)
    expect(front.every((u) => Math.abs(u.angle) <= 60 && u.distance === 50)).toBe(true)
  })

  it('spreads the launchers all round, facing outward, without a sector-limited radar', () => {
    const t = propose({
      elements: [
        { unit: 'Hawk ln', launcher: true, traverse: 360, units: ring(3, 0, 10) },
        { unit: 'Hawk sr', radar: true, traverse: 360, units: ring(1, 90, 0) },
      ],
    })
    expect(t.elements[0].units.map((u) => u.angle)).toEqual([0, 120, -120])
    expect(t.elements[0].units.every((u) => u.heading === u.angle)).toBe(true)
  })

  it('leaves the template it was given untouched', () => {
    const t = patriot()
    const before = JSON.stringify(t)
    propose(t)
    expect(JSON.stringify(t)).toBe(before)
  })
})

describe('extra crate sets', () => {
  it('one set is the drawing', () => {
    expect(layout(patriot(), 1)).toHaveLength(12)
  })

  it('reinforce: the drawn units stay, the extra ones step out to the minimum spacing', () => {
    const units = layout(patriot(), 2)
    expect(units).toHaveLength(24)
    expect(units.filter((u) => !u.extra).every((u) => u.distance === 50)).toBe(true)
    expect(minGapWithExtras(units)).toBeGreaterThanOrEqual(10)
  })

  it('opposite: the second radar set back to back', () => {
    const t: Template = { elements: [{ unit: 'r', overCrating: 'opposite', units: [{ angle: 0, distance: 50, heading: 0 }] }] }
    const extra = layout(t, 2).find((u) => u.extra)!
    expect([extra.angle, extra.heading]).toEqual([180, 180])
  })

  it('depth: each extra unit behind its own, even off the ring', () => {
    const t: Template = {
      depthStep: 30,
      elements: [{ unit: 'l', overCrating: 'depth', units: [{ angle: 45, distance: 120, heading: 45 }] }],
    }
    expect(layout(t, 2).find((u) => u.extra)!.distance).toBe(150)
  })
})

describe('clearance from the aircraft', () => {
  it('keeps the centre 100 m ahead for a default site and moves it for a wider one', () => {
    expect(centreDistance(patriot())).toBe(100)
    const wide: Template = { clearance: 50, elements: [{ unit: 'l', units: [{ angle: 0, distance: 120, heading: 0 }] }] }
    expect(centreDistance(wide)).toBe(170)
  })
})

describe('default templates', () => {
  it('are what Propose a layout gives, the S-300 the ring (maintainer, 2026-12-26)', async () => {
    const fs = await import('node:fs')
    const path = await import('node:path')
    const file = path.resolve(process.cwd(), '../../../tests/ci/data/config_defaults.json')
    const data = JSON.parse(fs.readFileSync(file, 'utf8'))
    const find = (o: any): any => {
      if (o && typeof o === 'object') {
        if (o.aaSystemTemplates) return o.aaSystemTemplates
        for (const k in o) { const r = find(o[k]); if (r) return r }
      }
    }
    const templates = find(data)
    expect(Object.keys(templates).length).toBe(6)
    // The S-300 keeps the CTLD 2 ring (maintainer, 2026-12-26): its radars all turn all round.
    for (const [name, tpl] of Object.entries<any>(templates))
      if (name === 'S-300 AA System') expect(placeOnRing(tpl), name).toEqual(tpl)
      else expect(propose(tpl), name).toEqual(tpl)
  })
})

describe('spacing across elements', () => {
  it('an extra unit keeps the minimum spacing from the units of the other elements too', () => {
    const t: Template = {
      side: 2, minSpacing: 10, overCrating: 'reinforce',
      elements: [
        { unit: 'R', units: [{ angle: 0, distance: 22, heading: 0 }, { angle: 180, distance: 22, heading: 180 }] },
        { unit: 'C', units: [{ angle: 90, distance: 22, heading: 90 }] },
      ],
    } as Template
    const out = layout(t, 2)
    let m = Infinity
    for (let i = 0; i < out.length; i++)
      for (let j = i + 1; j < out.length; j++)
        if (out[i].extra || out[j].extra) {
          const [x1, z1] = toXY(out[i].angle, out[i].distance)
          const [x2, z2] = toXY(out[j].angle, out[j].distance)
          m = Math.min(m, Math.hypot(x1 - x2, z1 - z2))
        }
    expect(m).toBeGreaterThanOrEqual(10 - 1e-6)
  })
})

describe('propose a layout: the other units at the centre (maintainer, 2026-12-27)', () => {
  const site = (others: number): Template =>
    ({
      side: 2, minSpacing: 10,
      elements: [
        { unit: 'L', launcher: true, units: [{ angle: 0, distance: 50, heading: 0 }, { angle: 120, distance: 50, heading: 120 }, { angle: 240, distance: 50, heading: 240 }] },
        { unit: 'R', radar: true, traverse: 360, units: Array.from({ length: others }, () => ({ angle: 0, distance: 50, heading: 0 })) },
      ],
    }) as Template
  it('one unit that is not a launcher goes to the centre', () => {
    const r = propose(site(1)).elements[1].units[0]
    expect(r.distance).toBe(0)
  })
  it('two keep their places on either side, 22 m out', () => {
    const us = propose(site(2)).elements[1].units
    expect(us.map((u) => [u.angle, u.distance])).toEqual([[90, 22], [-90, 22]])
  })
  it('three or more share a small circle round the centre, at least the minimum spacing apart, facing outward', () => {
    const us = propose(site(7)).elements[1].units
    expect(new Set(us.map((u) => u.distance)).size).toBe(1)
    for (const u of us) expect(u.heading).toBe(u.angle)
    let m = Infinity
    for (let i = 0; i < us.length; i++)
      for (let j = i + 1; j < us.length; j++) {
        const [x1, z1] = toXY(us[i].angle, us[i].distance)
        const [x2, z2] = toXY(us[j].angle, us[j].distance)
        m = Math.min(m, Math.hypot(x1 - x2, z1 - z2))
      }
    expect(m).toBeGreaterThanOrEqual(10)
  })
})

describe('propose a layout: the small circle and the directional radars (review, 2026-12-27)', () => {
  it('keeps the minimum spacing from radars of limited coverage', () => {
    const t = propose({
      side: 2, minSpacing: 10,
      elements: [
        { unit: 'L', launcher: true, units: [{ angle: 0, distance: 50, heading: 0 }, { angle: 180, distance: 50, heading: 180 }] },
        { unit: 'R', radar: true, traverse: 120, units: [{ angle: 0, distance: 50, heading: 0 }, { angle: 0, distance: 50, heading: 0 }] },
        { unit: 'C', units: Array.from({ length: 4 }, () => ({ angle: 0, distance: 50, heading: 0 })) },
      ],
    } as Template)
    const all = t.elements.flatMap((e) => e.units)
    let m = Infinity
    for (let i = 0; i < all.length; i++)
      for (let j = i + 1; j < all.length; j++) {
        const [x1, z1] = toXY(all[i].angle, all[i].distance)
        const [x2, z2] = toXY(all[j].angle, all[j].distance)
        m = Math.min(m, Math.hypot(x1 - x2, z1 - z2))
      }
    expect(m).toBeGreaterThanOrEqual(10)
  })
})
