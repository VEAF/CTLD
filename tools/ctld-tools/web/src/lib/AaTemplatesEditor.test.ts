import { fireEvent, render, screen } from '@testing-library/svelte'
import { expect, test, vi } from 'vitest'
import AaTemplatesEditor from './AaTemplatesEditor.svelte'
import type { Template } from './aaLayout'

// FEAT-AA-SYSTEM-TEMPLATES ticket 06: the editor agreed on the pilot.

const u = (angle: number) => ({ angle, distance: 50, heading: angle })
const TEMPLATES: Record<string, Template> = {
  'HAWK AA System': {
    active: true,
    elements: [
      { unit: 'Hawk ln', launcher: true, traverse: 360, crateWeight: 1000.1, units: [u(0), u(30)] },
      { unit: 'Hawk sr', radar: true, traverse: 360, crateWeight: 1000.2, units: [u(180)] },
    ],
  },
  'Patriot AA System': { active: true, elements: [{ unit: 'Patriot ln', launcher: true, units: [u(0)] }] },
}

function setup() {
  const onchange = vi.fn()
  render(AaTemplatesEditor, { templates: structuredClone(TEMPLATES), defaults: structuredClone(TEMPLATES), onchange })
  return onchange
}

test('lists every template and draws one icon per unit of the open one', () => {
  setup()
  expect(screen.getByText('HAWK AA System')).toBeTruthy()
  expect(screen.getByText('Patriot AA System')).toBeTruthy()
  expect(screen.getByTestId('unit-0-1')).toBeTruthy()
  expect(screen.getByTestId('unit-1-0')).toBeTruthy()
})

test('a change stays local, shows "(not applied)" and reaches the configuration only on Apply', async () => {
  const onchange = setup()
  await fireEvent.click(screen.getByLabelText('Add a unit of Hawk ln'))
  expect(screen.getByText('(not applied)')).toBeTruthy()
  expect(onchange).not.toHaveBeenCalled()
  await fireEvent.click(screen.getByText('Apply'))
  expect(onchange.mock.calls[0][0]['HAWK AA System'].elements[0].units).toHaveLength(3)
  expect(screen.queryByText('(not applied)')).toBeNull()
})

test('Discard changes goes back to the configuration', async () => {
  setup()
  await fireEvent.click(screen.getByLabelText('Add a unit of Hawk ln'))
  await fireEvent.click(screen.getByText('Discard changes'))
  expect(screen.queryByText('(not applied)')).toBeNull()
  expect(screen.queryByTestId('unit-0-2')).toBeNull()
})

test('the active tick is saved at once', async () => {
  const onchange = setup()
  await fireEvent.click(screen.getByLabelText('Active: Patriot AA System'))
  expect(onchange.mock.calls[0][0]['Patriot AA System'].active).toBe(false)
})

test('the Help button opens the guide', async () => {
  setup()
  await fireEvent.click(screen.getByText('Help'))
  expect(screen.getByRole('dialog')).toBeTruthy()
})

test('the role list is filled from the datamine and can be corrected', async () => {
  const onchange = vi.fn()
  const t = structuredClone(TEMPLATES)
  delete t['HAWK AA System'].elements[1].radar
  render(AaTemplatesEditor, {
    templates: t,
    defaults: t,
    roles: { 'Hawk sr': { launcher: false, radar: true, traverse: 360 } },
    onchange,
  })
  const sr = screen.getByLabelText('Role of Hawk sr') as HTMLSelectElement
  expect(sr.value).toBe('radar')
  await fireEvent.change(sr, { target: { value: 'other' } })
  await fireEvent.click(screen.getByText('Apply'))
  const el = onchange.mock.calls[0][0]['HAWK AA System'].elements[1]
  expect(el.radar).toBe(false)
  expect(el.launcher).toBeUndefined()
  expect(sr.value).toBe('other')
})

test('Duplicate adds the copy the server returns and opens it', async () => {
  const copy = structuredClone(TEMPLATES['HAWK AA System'])
  copy.elements[0].crateWeight = 1000.3
  const onadd = vi.fn().mockResolvedValue({
    names: ['HAWK AA System (2)'],
    templates: { ...TEMPLATES, 'HAWK AA System (2)': copy },
  })
  render(AaTemplatesEditor, { templates: structuredClone(TEMPLATES), defaults: TEMPLATES, onadd, onchange: vi.fn() })
  await fireEvent.click(screen.getByText('Duplicate'))
  expect(onadd.mock.calls[0][0]).toHaveProperty(['HAWK AA System'])
  expect(await screen.findByText('HAWK AA System (2)')).toBeTruthy()
  expect(screen.queryByText('(not applied)')).toBeNull()
})

test('a new template, an element added above the stack, then removed after confirmation', async () => {
  render(AaTemplatesEditor, {
    templates: structuredClone(TEMPLATES),
    defaults: TEMPLATES,
    roles: { 'Patriot str': { launcher: false, radar: true, traverse: 110 } },
    onchange: vi.fn(),
  })
  await fireEvent.click(screen.getByText('New empty template'))
  await fireEvent.input(screen.getByLabelText('Name of the new template'), { target: { value: 'Mine' } })
  await fireEvent.click(screen.getByText('Create'))
  expect(screen.getByText('Mine')).toBeTruthy()
  await fireEvent.input(screen.getByLabelText('DCS type (air defence types first)'), { target: { value: 'Patriot str' } })
  await fireEvent.click(screen.getByText('Add an element'))
  expect((screen.getByLabelText('Role of Patriot str') as HTMLSelectElement).value).toBe('radar')
  expect(screen.getByTestId('unit-0-0')).toBeTruthy()
  const confirm = vi.spyOn(window, 'confirm').mockReturnValueOnce(false).mockReturnValueOnce(true)
  await fireEvent.click(screen.getByLabelText('Remove Patriot str from the template'))
  expect(screen.getByTestId('unit-0-0')).toBeTruthy()
  await fireEvent.click(screen.getByLabelText('Remove Patriot str from the template'))
  expect(confirm.mock.calls[1][0]).toContain('Mine')
  expect(screen.queryByTestId('unit-0-0')).toBeNull()
})

test('the type picker shows whether the chosen type is air defence', async () => {
  render(AaTemplatesEditor, {
    templates: structuredClone(TEMPLATES),
    defaults: TEMPLATES,
    roles: { 'Patriot str': { launcher: false, radar: true, traverse: 110 } },
    dcsTypes: ['Patriot str', 'Ural-375'],
    onchange: vi.fn(),
  })
  const input = screen.getByLabelText('DCS type (air defence types first)')
  await fireEvent.input(input, { target: { value: 'Patriot str' } })
  expect(screen.getByTestId('type-kind').classList.contains('other')).toBe(false)
  await fireEvent.input(input, { target: { value: 'Ural-375' } })
  expect(screen.getByTestId('type-kind').classList.contains('other')).toBe(true)
})

test('the type picker shows the display name and gives it to the new element', async () => {
  render(AaTemplatesEditor, {
    templates: structuredClone(TEMPLATES),
    defaults: TEMPLATES,
    dcsTypes: ['Ural-375'],
    displayNames: { 'Ural-375': 'Truck Ural-4320' },
    onchange: vi.fn(),
  })
  await fireEvent.input(screen.getByLabelText('DCS type (air defence types first)'), { target: { value: 'Ural-375' } })
  expect(screen.getByTestId('type-display').textContent).toBe('Truck Ural-4320')
  await fireEvent.click(screen.getByText('Add an element'))
  expect(screen.getAllByText('Truck Ural-4320').length).toBeGreaterThan(0)
})

test('the unit count next to + and - follows the clicks', async () => {
  setup()
  expect(screen.getByTestId('qty-0').textContent).toBe('2 unit(s)')
  await fireEvent.click(screen.getByLabelText('Add a unit of Hawk ln'))
  expect(screen.getByTestId('qty-0').textContent).toBe('3 unit(s)')
  await fireEvent.click(screen.getByLabelText('Remove a unit of Hawk ln'))
  expect(screen.getByTestId('qty-0').textContent).toBe('2 unit(s)')
})

test('the Help guide explains Apply, the list, the view, the components and the settings', async () => {
  setup()
  await fireEvent.click(screen.getByText('Help'))
  const text = screen.getByRole('dialog').textContent ?? ''
  for (const words of ['(not applied)', 'Install into mission', 'favourite', 'Coverage angle', 'Crates per set', 'trash', 'Clearance', 'Preview with crate sets', 'My templates'])
    expect(text, words).toContain(words)
})

// FEAT-AA-TEMPLATE-CRATES: the crate settings.
const CRATES = {
  'SAM mid range': [
    { weight: 1000.1, cratesRequired: 2 },
    { weight: 1000.2, cratesRequired: 1 },
    { desc: 'HAWK - All crates', mixedSet: [1000.1, 1000.2] },
  ],
}

function setupCrates() {
  const onapply = vi.fn(async (name: string, t: Template) => ({ names: [name], templates: { [name]: t } }))
  const ondelete = vi.fn(async () => ({ names: [], templates: {} }))
  const templates = { ...structuredClone(TEMPLATES), Mine: { elements: [] } }
  render(AaTemplatesEditor, { templates, defaults: TEMPLATES, crates: CRATES, onapply, ondelete, onchange: vi.fn() })
  return { onapply, ondelete }
}

test('crates per set, section and "All crates" are read from the crates and sent on Apply', async () => {
  const { onapply } = setupCrates()
  const count = screen.getByLabelText('Crates per set of Hawk ln') as HTMLInputElement
  expect(count.value).toBe('2')
  await fireEvent.change(count, { target: { value: '0' } })
  vi.spyOn(window, 'confirm').mockReturnValue(true)
  await fireEvent.click(screen.getByText('Apply'))
  const sent = onapply.mock.calls[0][1]
  expect(sent.elements[0]).toMatchObject({ cratesPerSet: 0, noCrate: true })
  expect(sent.allCrates).toBe(true)
  expect(sent.section).toBeUndefined()
})

test('a hand-changed "All crates" entry is replaced only after a confirmation', async () => {
  const { onapply } = setupCrates()
  const confirm = vi.spyOn(window, 'confirm').mockReturnValue(false)
  await fireEvent.change(screen.getByLabelText('Crates per set of Hawk sr'), { target: { value: '3' } })
  await fireEvent.click(screen.getByText('Apply'))
  expect(confirm).toHaveBeenCalled()
  expect(onapply).not.toHaveBeenCalled()
})

test('only a template that is not shipped has a delete button', async () => {
  const { ondelete } = setupCrates()
  expect(screen.queryByLabelText('Delete HAWK AA System')).toBeNull()
  vi.spyOn(window, 'confirm').mockReturnValue(true)
  await fireEvent.click(screen.getByLabelText('Delete Mine'))
  expect(ondelete).toHaveBeenCalledWith('Mine')
  expect(screen.queryByText('Mine')).toBeNull()
})

test('"New section" does not follow to another template', async () => {
  setupCrates()
  const select = screen.getByLabelText('Crate section') as HTMLSelectElement
  await fireEvent.change(select, { target: { value: '\u0000new' } })
  expect(screen.getByLabelText('Section name')).toBeTruthy()
  await fireEvent.click(screen.getByText('Patriot AA System'))
  expect(screen.queryByLabelText('Section name')).toBeNull()
})

test('an empty new template keeps its section and "All crates" through Apply', async () => {
  const { onapply } = setupCrates()
  await fireEvent.click(screen.getByText('Mine'))
  await fireEvent.change(screen.getByLabelText('Crate section'), { target: { value: '\u0000new' } })
  await fireEvent.change(screen.getByLabelText('Section name'), { target: { value: 'My SAM' } })
  await fireEvent.click(screen.getByText('Apply'))
  expect(onapply).toHaveBeenCalled()
  await vi.waitFor(() => expect((screen.getByLabelText('Crate section') as HTMLSelectElement).value).toBe('My SAM'))
})
