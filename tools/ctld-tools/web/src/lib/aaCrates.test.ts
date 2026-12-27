import { expect, test } from 'vitest'
import type { Template } from './aaLayout'
import { handChanged, hydrate, ownerOf, sectionOf, strip } from './aaCrates'

const TPL: Template = {
  elements: [
    { unit: 'Hawk ln', crateWeight: 1004.01, units: [] },
    { unit: 'Hawk pcp', noCrate: true, units: [] },
  ],
}
const crates = (members: number[]) => ({
  'SAM mid range': [
    { weight: 1004.01, cratesRequired: 2, unit: 'Hawk ln' },
    { desc: 'HAWK - All crates', mixedSet: members },
    { weight: 1004.06, _repairFor: 'HAWK' },
  ],
  Support: [{ weight: 1001.01 }, { desc: 'mix', mixedSet: [1001.01, 1004.01] }],
})

test('the settings are read from the crates', () => {
  const t = hydrate(TPL, 'HAWK', crates([1004.01, 1004.01]))
  expect(t.elements.map((e) => e.cratesPerSet)).toEqual([2, 0])
  expect(t.section).toBe('SAM mid range')
  expect(t.allCrates).toBe(true)
  expect(sectionOf(TPL, {})).toBe('')
})

test('an entry is hand-changed when it is not exactly one complete set', () => {
  expect(handChanged(TPL, 'HAWK', crates([1004.01, 1004.01]))).toBe(false)
  expect(handChanged(TPL, 'HAWK', crates([1004.01]))).toBe(true)
})

test('owned crates name their template, mixes and optional crates do not', () => {
  const c = crates([1004.01])
  const owner = ownerOf({ HAWK: TPL }, c)
  expect(c['SAM mid range'].map(owner)).toEqual(['HAWK', 'HAWK', 'HAWK'])
  expect(c.Support.map(owner)).toEqual([undefined, undefined])
})

test('the settings never reach aaSystemTemplates', () => {
  const out = strip({ HAWK: hydrate(TPL, 'HAWK', crates([1004.01])) }).HAWK
  expect(out).toEqual(TPL)
})

test('a crate sharing its weight stays editable so the collision can be fixed', () => {
  const c = { SAM: [{ weight: 1004.01 }, { weight: 1004.01, desc: 'typo' }] }
  expect(c.SAM.map(ownerOf({ HAWK: TPL }, c))).toEqual([undefined, undefined])
})

test('a template without crates is offered as "All crates", one without elements does not throw', () => {
  expect(hydrate({ elements: [] }, 'Mine', {}).allCrates).toBe(true)
  const bare = { side: 2 } as unknown as Template
  expect(ownerOf({ Mine: bare }, { SAM: [{ weight: 1 }] })({ weight: 1 })).toBeUndefined()
})
