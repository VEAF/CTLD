import { describe, expect, it } from 'vitest'
import type { SchemaInfo, SchemaKey, Snapshot, ZoneField } from './api'
import {
  classify,
  coerce,
  editorType,
  isChanged,
  namedToZone,
  OTHER_FAMILY,
  settingKeys,
  zoneToNamed,
  type EditorType,
} from './model'

const schema: SchemaInfo = {
  families: ['aa', 'troops', 'jtac'],
  familyMeta: {},
  keys: {
    numberOfTroops: { group: 'troops', standard: true, choices: null, editor: null, hidden: false, label: null, unit: null, description: null },
    aaRearmDistance: { group: 'aa', standard: false, choices: null, editor: null, hidden: false, label: null, unit: null, description: null },
    radioSoundOriginalName: { group: 'general', standard: false, choices: null, editor: null, hidden: true, label: null, unit: null, description: null },
    // hoverTime has no schema entry and no prefix rule → OTHER_FAMILY
  },
  tableFields: {},
  zoneFields: {},
}

const snap: Snapshot = {
  path: null,
  keys: ['numberOfTroops', 'aaRearmDistance', 'hoverTime', 'radioSoundOriginalName', 'spawnableCrates', 'transportPilotNames'],
  values: {
    numberOfTroops: 10,
    aaRearmDistance: 300,
    hoverTime: 10,
    radioSoundOriginalName: 'Ma Balise Été.ogg',
    spawnableCrates: { Support: [] },
    transportPilotNames: ['Pilot #1'],
  },
}

const familyNamed = (name: string) => classify(snap, schema).find((f) => f.key === name)

describe('classify', () => {
  it('groups settings and their tables into one family each', () => {
    // `spawnableCrates` lands in `crates`, not in a separate Data screen.
    expect(familyNamed('crates')).toMatchObject({ data: ['spawnableCrates'] })
    expect(familyNamed('aircraft')).toMatchObject({ data: ['transportPilotNames'] })
    expect(familyNamed('troops')).toMatchObject({ standard: ['numberOfTroops'] })
  })

  it('splits a family by the schema standard flag', () => {
    expect(familyNamed('aa')).toMatchObject({ standard: [], advanced: ['aaRearmDistance'] })
  })

  it('returns families in domain order', () => {
    expect(classify(snap, schema).map((f) => f.key)).toEqual(['aircraft', 'crates', 'troops', 'aa', OTHER_FAMILY])
  })

  it('never drops a key — every catalogue key lands in exactly one family', () => {
    const placed = classify(snap, schema)
      .flatMap((f) => [...f.standard, ...f.advanced, ...f.data])
      .sort()
    // Totality still holds, over the settings: the only exclusion is a key the schema marks
    // `hidden`, i.e. one the tool writes beside another setting rather than one the MM edits.
    const editable = snap.keys.filter((k) => !schema.keys[k]?.hidden).sort()
    expect(placed).toEqual(editable)
  })

  it('puts an unplaceable setting in `other` rather than dropping it', () => {
    expect(familyNamed(OTHER_FAMILY)).toMatchObject({ advanced: ['hoverTime'] })
  })
})

describe('settingKeys', () => {
  it('lists the scalar keys only — what search covers', () => {
    expect(settingKeys(snap, schema)).toEqual(['numberOfTroops', 'aaRearmDistance', 'hoverTime'])
  })

  it('leaves out the tool-written labels, so search cannot offer one to edit', () => {
    expect(settingKeys(snap, schema)).not.toContain('radioSoundOriginalName')
  })
})

describe('hidden keys', () => {
  it('never land in a family — they are labels, not settings (ADR 0012)', () => {
    const everywhere = classify(snap, schema).flatMap((f) => [...f.standard, ...f.advanced, ...f.data])
    expect(everywhere).not.toContain('radioSoundOriginalName')
    // …and the setting they describe is still listed as usual
    expect(snap.keys).toContain('radioSoundOriginalName')
  })
})

describe('editorType', () => {
  const enumMeta: SchemaKey = { group: null, standard: false, choices: ['a', 'b'], editor: null, hidden: false, label: null, unit: null, description: null }
  const integerMeta: SchemaKey = { group: null, standard: false, choices: null, editor: null, hidden: false, label: null, unit: null, type: 'integer', description: null }

  it('resolves each scalar type', () => {
    expect(editorType(enumMeta, 'a')).toBe('enum')
    expect(editorType(undefined, true)).toBe('boolean')
    expect(editorType(undefined, 42)).toBe('number')
    expect(editorType(undefined, 'text')).toBe('string')
  })

  it('resolves an integer-typed setting, even when its value looks like a plain number', () => {
    expect(editorType(integerMeta, 10)).toBe('integer')
  })

  it('a schema without type: integer resolves the same setting as a plain number', () => {
    expect(editorType(undefined, 10)).toBe('number')
  })

  it('is total — every key renders an editor (generic fallback, coverage gate)', () => {
    const valid: EditorType[] = ['boolean', 'enum', 'integer', 'number', 'string']
    const metas: (SchemaKey | undefined)[] = [undefined, enumMeta, integerMeta]
    const values: unknown[] = [true, 0, 3.14, 'x', null, undefined, ['a'], { k: 1 }]
    for (const meta of metas) for (const v of values) expect(valid).toContain(editorType(meta, v))
  })
})

describe('coerce', () => {
  it('coerces per editor type', () => {
    expect(coerce('25', 'number')).toBe(25)
    expect(coerce('not-a-number', 'number')).toBe('not-a-number')
    expect(coerce(true, 'boolean')).toBe(true)
    expect(coerce('hello', 'string')).toBe('hello')
  })

  it('rounds an integer field to the nearest whole number', () => {
    expect(coerce('6.01', 'integer')).toBe(6)
    expect(coerce('6.5', 'integer')).toBe(7)
    expect(coerce('10', 'integer')).toBe(10)
  })

  it('leaves an unparseable integer input as the raw string, like number', () => {
    expect(coerce('not-a-number', 'integer')).toBe('not-a-number')
  })

  it('keeps the previous value when a number/integer field is emptied, instead of 0', () => {
    expect(coerce('', 'integer', 7)).toBe(7)
    expect(coerce('', 'number', 3.5)).toBe(3.5)
    expect(coerce('', 'integer')).not.toBe(0)
  })

  it('an emptied string field still becomes an empty string, not the previous value', () => {
    expect(coerce('', 'string', 'was something')).toBe('')
  })
})

describe('isChanged', () => {
  it('detects a real edit', () => {
    expect(isChanged(15, 10)).toBe(true)
    expect(isChanged(false, true)).toBe(true)
    expect(isChanged('beacon2.ogg', 'beacon.ogg')).toBe(true)
  })

  it('ignores an identical value', () => {
    expect(isChanged(10, 10)).toBe(false)
    expect(isChanged('a', 'a')).toBe(false)
    expect(isChanged(true, true)).toBe(false)
  })

  it('does not flag a value that only round-tripped through a text field', () => {
    // A number editor hands back "10" where the default is 10 — not an edit.
    expect(isChanged('10', 10)).toBe(false)
    expect(isChanged(10, '10')).toBe(false)
  })

  it('compares structured values by content', () => {
    expect(isChanged({ a: [1, 2] }, { a: [1, 2] })).toBe(false)
    expect(isChanged({ a: [1, 2] }, { a: [1, 3] })).toBe(true)
    expect(isChanged(['x'], ['x', 'y'])).toBe(true)
  })

  it('claims no change when no default is known', () => {
    expect(isChanged('anything', undefined)).toBe(false)
  })
})

describe('zone conversion', () => {
  const fields: ZoneField[] = [
    { name: 'zoneName', pos: 0, type: 'str' },
    { name: 'colour', pos: 1, type: 'str', choices: ['blue', 'red'] },
    { name: 'troopLimit', pos: 2, type: 'int' },
    { name: 'iconId', pos: 3, type: 'int', optional: true },
  ]

  it('maps positional → named by position', () => {
    expect(zoneToNamed(['pickzone1', 'blue', -1], fields)).toEqual({
      zoneName: 'pickzone1',
      colour: 'blue',
      troopLimit: -1,
      iconId: undefined,
    })
  })

  it('rebuilds positional, dropping an absent trailing optional', () => {
    const named = { zoneName: 'z', colour: 'red', troopLimit: 5 }
    expect(namedToZone(named, fields)).toEqual(['z', 'red', 5])
  })

  it('writes the default of a field left empty', () => {
    const limit = [fields[0], fields[1], { name: 'troopLimit', pos: 2, type: 'int', default: -1 }]
    expect(namedToZone({ zoneName: 'z', colour: 'red', troopLimit: '' }, limit)).toEqual(['z', 'red', -1])
  })

  it('includes the optional when present and coerces ints', () => {
    const named = { zoneName: 'z', colour: 'red', troopLimit: '5', iconId: '7' }
    expect(namedToZone(named, fields)).toEqual(['z', 'red', 5, 7])
  })

  it('round-trips', () => {
    const arr = ['pickzone1', 'blue', 10]
    expect(namedToZone(zoneToNamed(arr, fields), fields)).toEqual(arr)
  })
})
