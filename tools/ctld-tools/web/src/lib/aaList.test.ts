import { expect, test } from 'vitest'
import type { Template } from './aaLayout'
import { forMission, rows, same } from './aaList'

// FEAT-AA-TEMPLATE-LIST: the one list of my templates and CTLD's.

const tpl = (unit: string, extra: Partial<Template> = {}): Template => ({
  elements: [{ unit, crateWeight: 1000.1, units: [{ angle: 0, distance: 50, heading: 0 }] }],
  ...extra,
})
const CTLD = { HAWK: tpl('Hawk ln'), KUB: tpl('Kub ln') }

test('the tick, the crate weight and a setting only one side carries do not make a template different', () => {
  expect(same(tpl('Hawk ln'), { ...tpl('Hawk ln'), active: false, section: 'SAM' })).toBe(true)
  expect(same(tpl('Hawk ln'), tpl('Hawk sr'))).toBe(false)
})

test('every system of the mission is listed and ticked as the mission holds it', () => {
  const out = rows({ HAWK: tpl('Hawk ln'), KUB: tpl('Kub ln', { active: false }), Extra: tpl('x') }, {}, CTLD)
  expect(out.map((r) => [r.group, r.name, r.ticked, r.mark])).toEqual([
    ['mine', 'Extra', true, 'mission_only'],
    ['ctld', 'HAWK', true, ''],
    ['ctld', 'KUB', false, ''],
  ])
})

test('a shared name is listed twice, one row holding the mission', () => {
  const out = rows({ HAWK: tpl('Hawk sr') }, { HAWK: tpl('Hawk sr') }, { HAWK: tpl('Hawk ln') })
  expect(out.map((r) => [r.group, r.ticked, r.mark])).toEqual([
    ['mine', true, ''],
    ['ctld', false, 'unused'],
  ])
})

test('a version that is neither mine nor CTLD\'s is marked, and mine stays listed', () => {
  const out = rows({ HAWK: tpl('other') }, { HAWK: tpl('Hawk sr') }, { HAWK: tpl('Hawk ln') })
  expect(out.map((r) => [r.group, r.ticked, r.mark])).toEqual([
    ['mine', false, 'unused'],
    ['ctld', true, 'mission_version'],
  ])
})

test('a crate weight that is another unit\'s is left out of a template entering the mission', () => {
  const crates = { SAM: [{ weight: 1000.1, unit: 'Kub ln' }] }
  expect(forMission(tpl('Hawk ln', { active: false }), crates)).toMatchObject({ active: true })
  expect(forMission(tpl('Hawk ln'), crates).elements[0].crateWeight).toBeUndefined()
  expect(forMission(tpl('Kub ln'), crates).elements[0].crateWeight).toBe(1000.1)
})
