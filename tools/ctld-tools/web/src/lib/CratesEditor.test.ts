import { fireEvent, render, screen } from '@testing-library/svelte'
import { expect, test, vi } from 'vitest'
import CratesEditor from './CratesEditor.svelte'
import { reloadFolds } from './fold.svelte'

function setup() {
  const onchange = vi.fn()
  const crates = {
    Support: [{ desc: 'Ammo', unit: 'Ural-375', weight: 1001.01, cratesRequired: 1 }],
  }
  render(CratesEditor, { crates, fields: { desc: { tip: 'Display name' } }, onchange })
  return { onchange }
}

function lastValue(onchange: ReturnType<typeof vi.fn>) {
  return onchange.mock.calls.at(-1)![0] as Record<string, Record<string, unknown>[]>
}

test('renders the crate entries', () => {
  setup()
  expect(screen.getByDisplayValue('Ammo')).toBeInTheDocument()
  expect(screen.getByDisplayValue('Ural-375')).toBeInTheDocument()
})

test('editing a field emits the whole structure', async () => {
  const { onchange } = setup()
  await fireEvent.change(screen.getByDisplayValue('Ammo'), { target: { value: 'Ammo box' } })
  expect(lastValue(onchange).Support[0].desc).toBe('Ammo box')
})

test('adding a crate emits a new entry', async () => {
  const { onchange } = setup()
  await fireEvent.click(screen.getByText('+ Add crate'))
  expect(lastValue(onchange).Support).toHaveLength(2)
})

test('removing a crate emits the shorter list', async () => {
  const { onchange } = setup()
  // The control names what it removes, so a row of ✕ buttons stays unambiguous.
  await fireEvent.click(screen.getByTitle('Remove Ammo'))
  expect(lastValue(onchange).Support).toHaveLength(0)
})

test('a mixedSet crate renders the same RED/BLUE side dropdown as an ordinary crate', () => {
  const onchange = vi.fn()
  const crates = {
    'All crates': [{ desc: 'All crates', side: 2, mixedSet: [1001.01, 1002.01] }],
  }
  render(CratesEditor, { crates, fields: {}, onchange })
  const select = screen.getByLabelText('Coalition') as HTMLSelectElement
  expect(select.tagName).toBe('SELECT')
  expect([...select.options].map((o) => o.value)).toEqual(['', '1', '2'])
  expect(select.value).toBe('2')
})

test('changing a mixedSet crate side emits the new coalition, not a free-typed number', async () => {
  const onchange = vi.fn()
  const crates = {
    'All crates': [{ desc: 'All crates', side: 2, mixedSet: [1001.01] }],
  }
  render(CratesEditor, { crates, fields: {}, onchange })
  await fireEvent.change(screen.getByLabelText('Coalition'), { target: { value: '1' } })
  expect(lastValue(onchange)['All crates'][0].side).toBe(1)
})

test('cratesRequired is a whole-number field and rounds a typed decimal', async () => {
  const { onchange } = setup()
  const input = screen.getByDisplayValue('1')
  expect(input).toHaveAttribute('step', '1')
  await fireEvent.change(input, { target: { value: '2.6' } })
  expect(lastValue(onchange).Support[0].cratesRequired).toBe(3)
})

test('weight stays a continuous field, unaffected by the integer type', () => {
  setup()
  expect(screen.getByDisplayValue('1001.01')).toHaveAttribute('step', '0.01')
})

test('the DCS unit field is a combo backed by the shared type list', () => {
  setup()
  const unitField = screen.getByDisplayValue('Ural-375')
  // Free text plus a picker: a mod's type will not be in the datamine list.
  expect(unitField).toHaveAttribute('list', 'dcs-types')
  expect(unitField).toHaveClass('combo')
})

test('labels the crate fields in words, not schema keys', () => {
  setup()
  expect(screen.getByText('Display name')).toBeInTheDocument()
  expect(screen.getByText('DCS unit type')).toBeInTheDocument()
  expect(screen.getByText('Weight (kg)')).toBeInTheDocument()
  expect(screen.getByText('Coalition')).toBeInTheDocument()
})

// ── isJTAC + spawnAs (FEAT-EDITOR-COVERAGE ticket 03) ─────────────────────────
// The engine lases any isJTAC descriptor regardless of spawnAs, and the catalogue already ships
// two ground JTACs — only the editor was short. The two ship together because they determine each
// other: flagging an aircraft type as a JTAC without being able to set spawnAs gives a broken
// ground spawn with no message.

const JTAC_FIELDS = {
  desc: { tip: 'Display name' },
  spawnAs: { tip: 'Unpacks as', choices: ['GROUND', 'AIR'] },
  isJTAC: { tip: 'Mark as JTAC' },
}
const SPAWN_AS_BY_TYPE = {
  'MQ-9 Reaper': 'AIRPLANE',
  'UH-1H': 'HELICOPTER',
  Hummer: 'GROUND',
}

function renderJtacCrates(crate: Record<string, unknown>) {
  const onchange = vi.fn()
  render(CratesEditor, {
    crates: { Support: [{ desc: 'C', unit: crate.unit ?? 'Hummer', weight: 1, ...crate }] },
    fields: JTAC_FIELDS,
    spawnAsByType: SPAWN_AS_BY_TYPE,
    onchange,
  })
  return onchange
}

test('the spawnAs select offers exactly the schema choices, not a literal', () => {
  renderJtacCrates({})
  const select = screen.getByLabelText(/Unpacks as/i) as HTMLSelectElement
  expect([...select.options].map((o) => o.value)).toEqual(['GROUND', 'AIR'])
})

test('AIR resolves to HELICOPTER or AIRPLANE from the unit type', async () => {
  const onchange = renderJtacCrates({ unit: 'UH-1H' })
  await fireEvent.change(screen.getByLabelText(/Unpacks as/i), { target: { value: 'AIR' } })
  expect(onchange.mock.lastCall![0].Support[0].spawnAs).toBe('HELICOPTER')

  const onchange2 = renderJtacCrates({ unit: 'MQ-9 Reaper' })
  await fireEvent.change(screen.getAllByLabelText(/Unpacks as/i)[1], { target: { value: 'AIR' } })
  expect(onchange2.mock.lastCall![0].Support[0].spawnAs).toBe('AIRPLANE')
})

test('a stored AIRPLANE reads back as AIR, so a round-trip does not drift', () => {
  renderJtacCrates({ unit: 'MQ-9 Reaper', spawnAs: 'AIRPLANE' })
  expect((screen.getByLabelText(/Unpacks as/i) as HTMLSelectElement).value).toBe('AIR')
})

test('GROUND is written as an absent key, matching how the catalogue ships', async () => {
  const onchange = renderJtacCrates({ unit: 'MQ-9 Reaper', spawnAs: 'AIRPLANE' })
  await fireEvent.change(screen.getByLabelText(/Unpacks as/i), { target: { value: 'GROUND' } })
  expect(onchange.mock.lastCall![0].Support[0].spawnAs).toBeUndefined()
})

test('isJTAC toggles on any crate, ground included', async () => {
  const onchange = renderJtacCrates({ unit: 'Hummer' })
  await fireEvent.click(screen.getByLabelText(/JTAC/i))
  expect(onchange.mock.lastCall![0].Support[0].isJTAC).toBe(true)
})

test('unticking isJTAC removes the key rather than writing false', async () => {
  const onchange = renderJtacCrates({ unit: 'Hummer', isJTAC: true })
  await fireEvent.click(screen.getByLabelText(/JTAC/i))
  expect(onchange.mock.lastCall![0].Support[0].isJTAC).toBeUndefined()
})

// -- Hide on F10 menu + empty the section (FEAT-CRATE-SECTION-VISIBILITY ticket 02) --
// A section stays in the catalogue either way: hiding only leaves it out of the pilots' Request
// Equipment menu (hiddenCrateSections), emptying removes its crates and keeps the section.

function renderSections(hidden: string[] = []) {
  const onchange = vi.fn()
  const onhiddenchange = vi.fn()
  const crates = {
    Support: [
      { desc: 'Ammo', unit: 'Ural-375', weight: 1001.01, cratesRequired: 1 },
      { desc: 'Fuel', unit: 'M978 HEMTT Tanker', weight: 1001.02, cratesRequired: 1 },
    ],
    Drone: [{ desc: 'Predator', unit: 'RQ-1A Predator', weight: 1002.01, cratesRequired: 1 }],
  }
  render(CratesEditor, { crates, fields: {}, hidden, onchange, onhiddenchange })
  return { onchange, onhiddenchange }
}

const hideBox = (section: string) => screen.getByRole('checkbox', { name: `Hide ${section} on F10 menu` }) as HTMLInputElement

test('each section offers a Hide on F10 menu box reflecting the loaded list', () => {
  renderSections(['Drone'])
  expect(hideBox('Drone').checked).toBe(true)
  expect(hideBox('Support').checked).toBe(false)
})

test('ticking the box adds the section to the hidden list, unticking removes it', async () => {
  const { onhiddenchange, onchange } = renderSections(['Drone'])
  await fireEvent.click(hideBox('Support'))
  expect(onhiddenchange.mock.lastCall![0]).toEqual(['Drone', 'Support'])
  await fireEvent.click(hideBox('Drone'))
  expect(onhiddenchange.mock.lastCall![0]).toEqual(['Support'])
  // Hiding never touches the crates themselves.
  expect(onchange).not.toHaveBeenCalled()
})

test('emptying a section asks once, naming it and its crate count, then keeps it empty', async () => {
  const confirmSpy = vi.fn((_message?: string) => true)
  vi.stubGlobal('confirm', confirmSpy)
  const { onchange } = renderSections()
  await fireEvent.click(screen.getByRole('button', { name: 'Remove every crate of Support' }))
  expect(confirmSpy).toHaveBeenCalledTimes(1)
  expect(confirmSpy.mock.calls[0][0]).toBe('The 2 crates of section Support will be removed. The section stays, empty.')
  const value = onchange.mock.lastCall![0] as Record<string, unknown[]>
  expect(value.Support).toEqual([])
  expect(value.Drone).toHaveLength(1)
  // The section is still there, with its add button and without an empty-section control.
  expect(screen.getByText('Support')).toBeInTheDocument()
  expect(screen.getAllByText('+ Add crate')).toHaveLength(2)
  expect(screen.queryByRole('button', { name: 'Remove every crate of Support' })).toBeNull()
  vi.unstubAllGlobals()
})

test('cancelling the confirmation keeps every crate', async () => {
  vi.stubGlobal('confirm', vi.fn(() => false))
  const { onchange } = renderSections()
  await fireEvent.click(screen.getByRole('button', { name: 'Remove every crate of Drone' }))
  expect(onchange).not.toHaveBeenCalled()
  expect(screen.getByDisplayValue('Predator')).toBeInTheDocument()
  vi.unstubAllGlobals()
})

// -- Folding a crate section (FEAT-CRATE-SECTION-VISIBILITY ticket 03) --

test('a section folds to its title line and unfolds again, its controls still on the title', async () => {
  localStorage.clear()
  reloadFolds()
  const { onchange } = renderSections()
  const fold = screen.getByRole('button', { name: 'Fold Support' })
  expect(fold).toHaveAttribute('aria-expanded', 'true')
  await fireEvent.click(fold)
  expect(screen.getByDisplayValue('Ammo')).not.toBeVisible()
  expect(screen.getByDisplayValue('Predator')).toBeVisible()
  // The title keeps its controls while folded.
  expect(hideBox('Support')).toBeVisible()
  const unfold = screen.getByRole('button', { name: 'Unfold Support' })
  expect(unfold).toHaveAttribute('aria-expanded', 'false')
  await fireEvent.click(unfold)
  expect(screen.getByDisplayValue('Ammo')).toBeVisible()
  // Folding is not an edit.
  expect(onchange).not.toHaveBeenCalled()
})

test('the crates of an AA template are read-only, with a link to it', async () => {
  const onopentemplate = vi.fn()
  const onchange = vi.fn()
  render(CratesEditor, {
    crates: { SAM: [{ desc: 'Launcher', unit: 'Hawk ln', weight: 1004.01 }] },
    fields: {},
    templates: { HAWK: { elements: [{ unit: 'Hawk ln', crateWeight: 1004.01, units: [] }] } },
    onopentemplate,
    onchange,
  })
  expect(screen.queryByDisplayValue('Launcher')).toBeNull()
  expect(screen.queryByTitle('Remove Launcher')).toBeNull()
  await fireEvent.click(screen.getByText('Managed by HAWK'))
  expect(onopentemplate).toHaveBeenCalledWith('HAWK')
})
