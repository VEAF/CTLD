import { beforeEach, expect, test } from 'vitest'
import { FOLD_STORAGE_KEY, isFolded, reloadFolds, toggleFolded } from './fold.svelte'

// FEAT-CRATE-SECTION-VISIBILITY ticket 03: folding is editing comfort. The browser remembers it,
// per panel key or section name; nothing is folded until the user folds it.

beforeEach(() => {
  localStorage.clear()
  reloadFolds()
})

test('nothing is folded by default', () => {
  expect(isFolded('panel:spawnableCrates')).toBe(false)
})

test('toggling folds, toggling again unfolds', () => {
  toggleFolded('crates:Drone')
  expect(isFolded('crates:Drone')).toBe(true)
  expect(isFolded('crates:Support')).toBe(false)
  toggleFolded('crates:Drone')
  expect(isFolded('crates:Drone')).toBe(false)
})

test('the fold state survives a reload of the page', () => {
  toggleFolded('panel:troopZones')
  reloadFolds()
  expect(isFolded('panel:troopZones')).toBe(true)
})

test('a damaged stored value folds nothing rather than failing', () => {
  localStorage.setItem(FOLD_STORAGE_KEY, '{not json')
  reloadFolds()
  expect(isFolded('panel:troopZones')).toBe(false)
})
