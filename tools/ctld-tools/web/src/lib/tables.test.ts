import { describe, expect, it } from 'vitest'
import { aircraftTypes, TROOP_FIELDS, withTips } from './tables'

describe('aircraftTypes', () => {
  // FEAT-CRATE-SECTION-VISIBILITY: the aircraft picker offers planes and helicopters only.
  it('keeps the types that spawn as an aeroplane or a helicopter, in order', () => {
    const spawnAs = { 'BMP-2': 'GROUND', 'FA-18C_hornet': 'AIRPLANE', 'UH-1H': 'HELICOPTER', Hummer: 'GROUND' }
    expect(aircraftTypes(['BMP-2', 'FA-18C_hornet', 'Hummer', 'UH-1H'], spawnAs)).toEqual(['FA-18C_hornet', 'UH-1H'])
  })

  it('leaves out a type it knows nothing about', () => {
    expect(aircraftTypes(['Mystery'], {})).toEqual([])
  })
})

describe('TROOP_FIELDS', () => {
  it('types every troop count as an integer', () => {
    // `jtac` shipped as `boolean` while the data holds counts (1, 2). The editor then rendered a
    // checkbox that never matched the value, and writing it replaced the count with true/false.
    // `'integer'`, not `'number'`: a soldier/launcher count is whole by nature
    // (FIX-CTLD-TOOLS-INTEGER-FIELDS ticket 02).
    const counts = TROOP_FIELDS.filter((f) => f.name !== 'name' && f.name !== 'dropOrder')
    expect(counts.length).toBeGreaterThan(0)
    for (const f of counts) expect(f.type, f.name).toBe('integer')
  })

  it('covers every field a troop group can use', () => {
    // Mirrors the keys asserted on the backend side (test_web_app.py); a group field with no column
    // is invisible in the editor, which is how the JTAC groups came to look identical.
    const declared = new Set(TROOP_FIELDS.map((f) => f.name))
    for (const key of ['name', 'inf', 'mg', 'at', 'aa', 'mortar', 'jtac', 'dropOrder']) {
      expect(declared, key).toContain(key)
    }
  })
})

describe('withTips', () => {
  it('carries the per-value labels, descriptions and default of a closed set (FEAT-TROOP-DROP-ORDER)', () => {
    const [f] = withTips([{ name: 'dropOrder', type: 'string' }], {
      dropOrder: {
        tip: 'Three values.',
        choices: ['a', 'b'],
        choiceLabels: { a: 'A', b: 'B' },
        choiceTips: { a: 'Does A.', b: 'Does B.' },
        default: 'a',
      },
    })
    expect(f.tip).toBe('Three values.')
    expect(f.choices).toEqual(['a', 'b'])
    expect(f.choiceLabels).toEqual({ a: 'A', b: 'B' })
    expect(f.choiceTips).toEqual({ a: 'Does A.', b: 'Does B.' })
    expect(f.default).toBe('a')
  })
})
