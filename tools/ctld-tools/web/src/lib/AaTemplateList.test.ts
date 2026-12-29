import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/svelte'
import { afterEach, beforeEach, expect, test, vi } from 'vitest'
import AaTemplatesEditor from './AaTemplatesEditor.svelte'
import type { Template } from './aaLayout'
import * as api from './api'

// FEAT-AA-TEMPLATE-LIST: ticks, stars, filter, load and save.

vi.mock('./api', () => ({
  getAaLibrary: vi.fn(),
  saveAaLibrary: vi.fn(),
  setAaLibraryDefault: vi.fn(),
  setAaLibraryFolder: vi.fn(),
  setAaFavouritesOnly: vi.fn(),
  deleteFromAaLibrary: vi.fn(),
}))

const tpl = (unit: string): Template => ({
  active: true,
  elements: [{ unit, units: [{ angle: 0, distance: 50, heading: 0 }] }],
})
const CTLD = { HAWK: tpl('Hawk ln'), KUB: tpl('Kub ln') }
const library = (over: Partial<api.AaLibrary> = {}): api.AaLibrary => ({
  folder: 'C:/mine',
  templates: { HAWK: { defaultSet: false, template: tpl('Hawk sr') } },
  shippedStars: [],
  ...over,
})

beforeEach(() => {
  vi.mocked(api.getAaLibrary).mockResolvedValue(library())
  vi.mocked(api.saveAaLibrary).mockResolvedValue({ ...library(), conflicts: [] })
  vi.mocked(api.setAaLibraryDefault).mockResolvedValue(library({ shippedStars: ['KUB'] }))
  vi.mocked(api.setAaFavouritesOnly).mockResolvedValue(library({ shippedStars: ['KUB'], favouritesOnly: true }))
})
afterEach(() => {
  cleanup()
  vi.clearAllMocks()
  vi.restoreAllMocks()
})

async function open(templates: Record<string, Template>, onchange = vi.fn()) {
  render(AaTemplatesEditor, { templates, defaults: structuredClone(CTLD), onchange })
  await waitFor(() => expect(screen.getByRole('group', { name: 'My templates' }).textContent).toContain('HAWK'))
  return onchange
}
const mine = () => within(screen.getByRole('group', { name: 'My templates' }))
const ctld = () => within(screen.getByRole('group', { name: 'CTLD templates' }))
const box = (group: ReturnType<typeof mine>, name: string) => group.getByLabelText(`Active: ${name}`) as HTMLInputElement

test('ticking my template takes the place of the CTLD one of the same name', async () => {
  const onchange = await open(structuredClone(CTLD))
  expect(box(ctld(), 'HAWK').checked).toBe(true)
  await fireEvent.click(box(mine(), 'HAWK'))
  await waitFor(() => expect(box(mine(), 'HAWK').checked).toBe(true))
  expect(box(ctld(), 'HAWK').checked).toBe(false)
  expect(onchange.mock.calls.at(-1)![0].HAWK.elements[0].unit).toBe('Hawk sr')
})

test('my modified template is replaced only after a confirmation', async () => {
  const confirm = vi.spyOn(window, 'confirm').mockReturnValue(false)
  const onchange = await open({ ...structuredClone(CTLD), HAWK: tpl('other') })
  expect(mine().getByText('modified')).toBeTruthy()
  await fireEvent.click(box(ctld(), 'HAWK'))
  expect(confirm).toHaveBeenCalled()
  expect(box(ctld(), 'HAWK').checked).toBe(false)
  expect(onchange).not.toHaveBeenCalled()
})

test('a star is recorded on click and the favourites filter keeps what is ticked', async () => {
  await open({ ...structuredClone(CTLD), KUB: { ...tpl('Kub ln'), active: false } })
  await fireEvent.click(ctld().getByLabelText('Favourite: KUB'))
  expect(api.setAaLibraryDefault).toHaveBeenCalledWith('KUB', true, true)
  await fireEvent.click(screen.getByText('Favourites'))
  expect(ctld().getByText('KUB')).toBeTruthy()
  expect(ctld().getByText('HAWK')).toBeTruthy()
  expect(mine().queryByText('HAWK')).toBeNull()
  expect(api.setAaFavouritesOnly).toHaveBeenCalledWith(true)
})

test('Save my templates writes what is mine and asks before changing a file', async () => {
  vi.mocked(api.saveAaLibrary).mockResolvedValueOnce({ ...library(), conflicts: ['Extra'] })
  const confirm = vi.spyOn(window, 'confirm').mockReturnValue(true)
  await open({ ...structuredClone(CTLD), Extra: tpl('x') })
  await fireEvent.click(screen.getByText('Save my templates'))
  await waitFor(() => expect(api.saveAaLibrary).toHaveBeenCalledTimes(2))
  expect(Object.keys(vi.mocked(api.saveAaLibrary).mock.calls[0][0])).toEqual(['Extra'])
  expect(confirm.mock.calls[0][0]).toContain('Extra')
  expect(vi.mocked(api.saveAaLibrary).mock.calls[1][1]).toBe(true)
})

test('the trash of my template removes its file, and the CTLD one takes its place', async () => {
  vi.mocked(api.deleteFromAaLibrary).mockResolvedValue(library({ templates: {} }))
  const confirm = vi.spyOn(window, 'confirm').mockReturnValueOnce(false).mockReturnValueOnce(true)
  const onchange = await open({ ...structuredClone(CTLD), HAWK: tpl('Hawk sr') })
  await fireEvent.click(mine().getByLabelText('Delete HAWK'))
  expect(api.deleteFromAaLibrary).not.toHaveBeenCalled()
  await fireEvent.click(mine().getByLabelText('Delete HAWK'))
  await waitFor(() => expect(mine().queryByText('HAWK')).toBeNull())
  expect(confirm).toHaveBeenCalledTimes(2)
  expect(box(ctld(), 'HAWK').checked).toBe(true)
  expect(onchange.mock.calls.at(-1)![0].HAWK.elements[0].unit).toBe('Hawk ln')
})

test('Load my templates reads another folder', async () => {
  vi.mocked(api.setAaLibraryFolder).mockResolvedValue(library({ folder: 'D:/other', templates: {} }))
  await open(structuredClone(CTLD))
  await fireEvent.click(screen.getByText('Load my templates'))
  await fireEvent.input(screen.getByLabelText('Folder'), { target: { value: 'D:/other' } })
  await fireEvent.click(screen.getByText('Use this folder'))
  await waitFor(() => expect(mine().queryByText('HAWK')).toBeNull())
  expect(api.setAaLibraryFolder).toHaveBeenCalledWith('D:/other')
})
