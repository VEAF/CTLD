import { fireEvent, render, screen, waitFor } from '@testing-library/svelte'
import { beforeEach, expect, test, vi } from 'vitest'
import App from './App.svelte'

const SCHEMA = {
  families: ['aa', 'troops', 'zones'],
  keys: {
    numberOfTroops: { group: 'troops', standard: true, choices: null, label: null, unit: null, description: 'Default troop group size' },
    aaRearmDistance: { group: 'aa', standard: false, choices: null, label: null, unit: null, description: 'Rearm range (metres)' },
    aiZones: { group: 'zones', standard: true, choices: null, label: null, unit: null, description: 'AI transport pickup/dropoff zones' },
  },
  familyMeta: {
    aa: { label: 'AA system', unit: null, description: 'Anti-air systems assembled from crates.', order: 100 },
    troops: { label: 'Troops', unit: null, description: 'Loading, deploying and extracting infantry.', order: 40 },
    crates: { label: 'Crates', unit: null, description: 'Spawning and unpacking supply crates.', order: 30 },
    aircraft: { label: 'Aircraft', unit: null, description: 'Which airframes carry what.', order: 20 },
    zones: { label: 'Zones', unit: null, description: 'Trigger zones CTLD reacts to.', order: 10 },
  },
  tableFields: {
    spawnableCrates: {
      desc: { tip: 'Display name' },
      unit: { tip: 'DCS type' },
      weight_kg: { tip: 'mass' },
    },
    aiZones: {},
  },
  zoneFields: {},
}

const SNAP = {
  path: null,
  keys: ['numberOfTroops', 'aaRearmDistance', 'spawnableCrates', 'transportPilotNames', 'aiZones'],
  values: {
    configVersion: '2.0.0',
    numberOfTroops: 10,
    aaRearmDistance: 300,
    spawnableCrates: { Support: [] },
    transportPilotNames: ['Pilot #1'],
    aiZones: [],
  },
}

const DEFAULTS = { values: { numberOfTroops: 10, aaRearmDistance: 300 } }

let findings: unknown[] = []
let modWarnings: string[] = []
// The engine loaders the picked mission carries (FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK); none by default.
let engineLoaders: unknown[] = []
// The tracked mission's simulated mtime — 200 stands in for "the .miz changed on disk since the
// last scan" and also carries a new AIZ_ zone, so the ticket 04 auto-rescan test can observe both
// the mtime-triggered re-fetch and its downstream silent-add reconciliation in one assertion.
let missionMtime = 100
const zonesForMtime = (mtime: number) => (mtime >= 200 ? ['Custom_Zone_1', 'AIZ_new_R_D_G'] : ['Custom_Zone_1'])

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
}

beforeEach(() => {
  findings = []
  modWarnings = []
  engineLoaders = []
  missionMtime = 100
  vi.stubGlobal('confirm', vi.fn(() => true))
  global.fetch = vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
    const url = String(input)
    if (url.includes('/api/schema')) return Promise.resolve(jsonResponse(SCHEMA))
    if (url.includes('/api/i18n')) {
      const fr = url.includes('lang=fr')
      return Promise.resolve(
        jsonResponse({
          lang: fr ? 'fr' : 'en',
          available: ['en', 'fr'],
          strings: fr ? { 'web.state.clean': 'Aucune modification' } : {},
        }),
      )
    }
    if (url.endsWith('/api/defaults')) return Promise.resolve(jsonResponse(DEFAULTS))
    if (url.endsWith('/api/dcs-types'))
      return Promise.resolve(
        jsonResponse({ types: ['BMP-2', 'Ka-50', 'UH-1H'], spawnAs: { 'BMP-2': 'GROUND', 'Ka-50': 'HELICOPTER', 'UH-1H': 'HELICOPTER' } }),
      )
    if (url.endsWith('/api/catalog') && !init?.method) return Promise.resolve(jsonResponse({ detail: 'none' }, 409))
    if (url.endsWith('/api/catalog/load-default')) return Promise.resolve(jsonResponse(SNAP))
    if (url.endsWith('/api/catalog/load')) return Promise.resolve(jsonResponse(SNAP))
    if (url.endsWith('/api/catalog/save')) return Promise.resolve(jsonResponse({ saved: '/out.yaml' }))
    if (url.endsWith('/api/dialog/open')) return Promise.resolve(jsonResponse({ path: '/cfg.yaml' }))
    if (url.endsWith('/api/dialog/save')) return Promise.resolve(jsonResponse({ path: '/out.yaml' }))
    if (url.endsWith('/api/dialog/miz')) return Promise.resolve(jsonResponse({ path: '/m.miz' }))
    if (url.endsWith('/api/mission/select')) return Promise.resolve(jsonResponse({ path: '/m.miz' }))
    if (url.endsWith('/api/mission/zones')) return Promise.resolve(jsonResponse({ zones: zonesForMtime(missionMtime), mtime: missionMtime }))
    if (url.endsWith('/api/mission/mtime')) return Promise.resolve(jsonResponse({ mtime: missionMtime }))
    if (url.endsWith('/api/mission/engine-loaders')) return Promise.resolve(jsonResponse({ loaders: engineLoaders }))
    if (url.endsWith('/api/version')) return Promise.resolve(jsonResponse({ ctld: '2.0.0-rc3', docs: 'dev', catalogue: '2.1.0' }))
    if (url.endsWith('/api/inject')) {
      const configOnly = init?.body ? JSON.parse(String(init.body)).configOnly : false
      return Promise.resolve(
        jsonResponse(
          configOnly
            ? {
                injected: '/m.miz',
                mission: 'm.miz',
                engineVersion: null,
                files: ['CTLD_userConfig.lua'],
                triggers: ['configuration'],
                replacedPrevious: false,
                changedSettings: 3,
                sounds: [],
              }
            : {
                injected: '/m.miz',
                mission: 'm.miz',
                engineVersion: '2.0.0-rc3',
                files: ['CTLD.lua', 'CTLD_userConfig.lua', 'beacon.ogg', 'beaconsilent.ogg'],
                triggers: ['configuration', 'engine'],
                replacedPrevious: false,
                changedSettings: 3,
                modWarnings,
              },
        ),
      )
    }
    if (url.endsWith('/api/catalog/setting') && init?.method === 'PUT') {
      return Promise.resolve(jsonResponse(JSON.parse(String(init.body)))) // echo {key, value}
    }
    if (url.endsWith('/api/validate')) return Promise.resolve(jsonResponse({ hasErrors: false, findings }))
    if (url.endsWith('/api/version-gap'))
      return Promise.resolve(
        jsonResponse({ fromVersion: '2.0.0', toVersion: '2.0.0', isEmpty: true, added: [], removed: [], changed: [] }),
      )
    return Promise.reject(new Error(`unexpected fetch: ${url}`))
  }) as unknown as typeof fetch
})

test('boots straight onto a populated catalogue, with no user action', async () => {
  render(App)
  // The old empty state ("Load the defaults … to begin") asked a question a first-time MM
  // could not answer; the app now loads the defaults itself.
  expect(await screen.findByRole('button', { name: /Troops/ })).toBeInTheDocument()
  expect(screen.getByText('CTLD defaults')).toBeInTheDocument()
})

test('every family surfaces in the single navigation, tables included', async () => {
  render(App)
  expect(await screen.findByRole('button', { name: /Troops/ })).toBeInTheDocument()
  expect(screen.getByRole('button', { name: /AA system/ })).toBeInTheDocument()
  // spawnableCrates is a table, and lives in the Crates family rather than a Data screen.
  expect(screen.getByRole('button', { name: /Crates/ })).toBeInTheDocument()
  expect(screen.getByRole('button', { name: /Aircraft/ })).toBeInTheDocument()
})

test('the Parameters / Data vocabulary is gone', async () => {
  render(App)
  await screen.findByRole('button', { name: /Troops/ })
  expect(screen.queryByText(/how CTLD behaves/)).not.toBeInTheDocument()
  expect(screen.queryByText(/what CTLD operates on/)).not.toBeInTheDocument()
})

test('a setting shows its human label, its raw key and its unit', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /AA system/ }))
  // Advanced is collapsed but rendered, so the label is in the DOM either way.
  expect(await screen.findByText('AA rearm distance')).toBeInTheDocument()
  expect(screen.getByText('aaRearmDistance')).toBeInTheDocument()
  expect(screen.getByText('m')).toBeInTheDocument() // from "(metres)" in the description
})

test('editing a scalar PUTs the coerced value', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /AA system/ }))
  const field = await screen.findByLabelText('AA rearm distance')
  await fireEvent.change(field, { target: { value: '350' } })
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/catalog/setting',
    expect.objectContaining({ method: 'PUT', body: JSON.stringify({ key: 'aaRearmDistance', value: 350 }) }),
  )
})

test('a changed setting can be reset to the CTLD default', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /AA system/ }))
  const field = await screen.findByLabelText('AA rearm distance')
  await fireEvent.change(field, { target: { value: '350' } })

  const reset = await screen.findByRole('button', { name: /Reset to default: AA rearm distance/ })
  await fireEvent.click(reset)
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/catalog/setting',
    expect.objectContaining({ method: 'PUT', body: JSON.stringify({ key: 'aaRearmDistance', value: 300 }) }),
  )
  // Back at the default → nothing left to reset.
  await waitFor(() =>
    expect(screen.queryByRole('button', { name: /Reset to default: AA rearm distance/ })).not.toBeInTheDocument(),
  )
})

test('the header tracks whether work is saved', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Troops/ }))
  expect(screen.getByText('No changes')).toBeInTheDocument()

  const field = await screen.findByLabelText('Number of troops')
  await fireEvent.change(field, { target: { value: '12' } })
  expect(await screen.findByText('Unsaved changes')).toBeInTheDocument()

  await fireEvent.click(screen.getByRole('button', { name: 'Save as…' }))
  expect(await screen.findByText('Saved')).toBeInTheDocument()
})

test('a family with no common settings opens its advanced list, not an empty panel', async () => {
  render(App)
  // `aa` holds only aaRearmDistance, flagged advanced — the panel must not look empty.
  await fireEvent.click(await screen.findByRole('button', { name: /AA system/ }))
  const disclosure = document.querySelector('details.advanced') as HTMLDetailsElement
  expect(disclosure.open).toBe(true)
})

test('search finds a setting from a family that is not selected', async () => {
  render(App)
  await screen.findByRole('button', { name: /Troops/ }) // Troops family is selected first
  await fireEvent.input(screen.getByPlaceholderText(/Search all settings/), { target: { value: 'rearm' } })
  expect(await screen.findByText('AA rearm distance')).toBeInTheDocument()
  expect(screen.getByText('1 setting found')).toBeInTheDocument()
  expect(screen.getByText(/in AA system/)).toBeInTheDocument()
})

test('a validation finding names the setting and jumps to its family', async () => {
  findings = [{ severity: 'error', where: 'settings', key: 'aaRearmDistance', message: 'must be positive' }]
  render(App)
  const finding = await screen.findByRole('button', { name: /AA rearm distance.*must be positive/ })
  expect(screen.getByText(/1 problem to fix before injecting/)).toBeInTheDocument()
  await fireEvent.click(finding)
  // Navigated to the owning family and revealed the setting.
  expect(await screen.findByLabelText('AA rearm distance')).toBeInTheDocument()
})

test('injection is blocked while the config has errors', async () => {
  findings = [{ severity: 'error', where: 'settings', key: 'aaRearmDistance', message: 'must be positive' }]
  render(App)
  await screen.findByText(/1 problem to fix before injecting/)
  expect(screen.getByRole('button', { name: /Install into mission/ })).toBeDisabled()
})

test('installing reports what landed in the mission', async () => {
  // The report is the whole point: an install that only says "done" sends the Mission Maker
  // checking in the Mission Editor, which is the journey this replaced.
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Install into mission/ }))
  expect(await screen.findByText(/Installed into m\.miz/)).toBeInTheDocument()
  expect(screen.getByText(/CTLD 2\.0\.0-rc3/)).toBeInTheDocument()
  expect(screen.getByText(/3 setting\(s\) changed/)).toBeInTheDocument()
  expect(screen.getByText(/configuration, then engine/)).toBeInTheDocument()
})

test('the configuration-only checkbox is unchecked by default and does not change the request', async () => {
  render(App)
  const checkbox = await screen.findByRole('checkbox', { name: /Configuration only/ })
  expect(checkbox).not.toBeChecked()

  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  expect(await screen.findByText(/Installed into m\.miz/)).toBeInTheDocument()
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/inject',
    expect.objectContaining({ body: JSON.stringify({ miz: '/m.miz', configOnly: false }) }),
  )
})

test('checking configuration-only sends configOnly and reports the config-only outcome', async () => {
  engineLoaders = [{ trigger: 3, name: 'Load the dev engine', kind: 'script' }] // the mission loads its engine itself
  render(App)
  const checkbox = await screen.findByRole('checkbox', { name: /Configuration only/ })
  await fireEvent.click(checkbox)
  expect(checkbox).toBeChecked()

  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  expect(await screen.findByText(/Installed your configuration into m\.miz/)).toBeInTheDocument()
  expect(screen.getByText(/engine and beacon sounds were left untouched/)).toBeInTheDocument()
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/inject',
    expect.objectContaining({ body: JSON.stringify({ miz: '/m.miz', configOnly: true }) }),
  )
})

// ── FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK: the mission is looked at before anything is written ──
const DEV_LOADER = { trigger: 3, name: 'Load the dev engine', kind: 'script' }
const injectCalls = () => vi.mocked(global.fetch).mock.calls.filter(([url]) => String(url).endsWith('/api/inject'))

test('a mission that loads its own engine: asks before a full install, configuration only by default', async () => {
  engineLoaders = [DEV_LOADER]
  render(App)
  const checkbox = await screen.findByRole('checkbox', { name: /Configuration only/ })
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))

  const dialog = await screen.findByRole('dialog', { name: /already loads CTLD/ })
  expect(dialog).toHaveTextContent(/Trigger 3/)
  expect(dialog).toHaveTextContent(/Load the dev engine/)
  expect(injectCalls()).toHaveLength(0) // nothing written before the answer
  const safe = screen.getByRole('button', { name: 'Configuration only' })
  expect(safe).toHaveFocus() // the default answer

  await fireEvent.click(safe)
  expect(await screen.findByText(/Installed your configuration into m\.miz/)).toBeInTheDocument()
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/inject',
    expect.objectContaining({ body: JSON.stringify({ miz: '/m.miz', configOnly: true }) }),
  )
  expect(checkbox).toBeChecked() // the box follows the answer
  expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
})

test('a mission that loads its own engine: "Install anyway" writes the full install', async () => {
  engineLoaders = [{ trigger: 7, name: 'Old engine', kind: 'file' }]
  render(App)
  const checkbox = await screen.findByRole('checkbox', { name: /Configuration only/ })
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  const dialog = await screen.findByRole('dialog', { name: /already loads CTLD/ })
  expect(dialog).toHaveTextContent(/Trigger 7/)

  await fireEvent.click(screen.getByRole('button', { name: /Install anyway/ }))
  expect(await screen.findByText(/Installed into m\.miz/)).toBeInTheDocument()
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/inject',
    expect.objectContaining({ body: JSON.stringify({ miz: '/m.miz', configOnly: false }) }),
  )
  expect(checkbox).not.toBeChecked()
})

test('a mission that loads its own engine: "Cancel" writes nothing', async () => {
  engineLoaders = [DEV_LOADER]
  render(App)
  await screen.findByRole('checkbox', { name: /Configuration only/ })
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  await screen.findByRole('dialog', { name: /already loads CTLD/ })

  await fireEvent.click(screen.getByRole('button', { name: /Cancel/ }))
  await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
  expect(injectCalls()).toHaveLength(0)
  expect(screen.queryByText(/Installed/)).not.toBeInTheDocument()
})

test('box ticked and a mission that loads its own engine: no question, configuration only', async () => {
  engineLoaders = [DEV_LOADER]
  render(App)
  await fireEvent.click(await screen.findByRole('checkbox', { name: /Configuration only/ }))
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  expect(await screen.findByText(/Installed your configuration into m\.miz/)).toBeInTheDocument()
  expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
})

test('box ticked and a mission that loads no engine: asks before a configuration-only install, full install by default', async () => {
  render(App)
  const checkbox = await screen.findByRole('checkbox', { name: /Configuration only/ })
  await fireEvent.click(checkbox)
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))

  await screen.findByRole('dialog', { name: /No CTLD engine will be loaded/ })
  expect(injectCalls()).toHaveLength(0) // nothing written before the answer
  const safe = screen.getByRole('button', { name: 'Full install' })
  expect(safe).toHaveFocus() // the default answer

  await fireEvent.click(safe)
  expect(await screen.findByText(/Installed into m\.miz/)).toBeInTheDocument()
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/inject',
    expect.objectContaining({ body: JSON.stringify({ miz: '/m.miz', configOnly: false }) }),
  )
  expect(checkbox).not.toBeChecked() // the box follows the answer
})

test('box ticked and a mission that loads no engine: "Configuration only anyway" keeps the mode', async () => {
  render(App)
  const checkbox = await screen.findByRole('checkbox', { name: /Configuration only/ })
  await fireEvent.click(checkbox)
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  await screen.findByRole('dialog', { name: /No CTLD engine will be loaded/ })

  await fireEvent.click(screen.getByRole('button', { name: /Configuration only anyway/ }))
  expect(await screen.findByText(/Installed your configuration into m\.miz/)).toBeInTheDocument()
  expect(global.fetch).toHaveBeenCalledWith(
    '/api/inject',
    expect.objectContaining({ body: JSON.stringify({ miz: '/m.miz', configOnly: true }) }),
  )
  expect(checkbox).toBeChecked()
})

test('box ticked and a mission that loads no engine: "Cancel" writes nothing', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('checkbox', { name: /Configuration only/ }))
  await fireEvent.click(screen.getByRole('button', { name: /Install into mission/ }))
  await screen.findByRole('dialog', { name: /No CTLD engine will be loaded/ })

  await fireEvent.click(screen.getByRole('button', { name: /Cancel/ }))
  await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
  expect(injectCalls()).toHaveLength(0)
})

test('switching language translates the chrome and re-fetches the schema', async () => {
  render(App)
  await screen.findByRole('button', { name: /Troops/ })
  expect(screen.getByText('No changes')).toBeInTheDocument()

  await fireEvent.change(screen.getByRole('combobox', { name: /Language/ }), { target: { value: 'fr' } })

  // The chrome now comes from the backend catalog…
  expect(await screen.findByText('Aucune modification')).toBeInTheDocument()
  // …and the schema is re-requested for the new language, since descriptions live in it.
  expect(global.fetch).toHaveBeenCalledWith('/api/schema?lang=fr')
})

test('help opens, and is written from the schema and the catalogue', async () => {
  render(App)
  // Wait for the boot fetch: the help button exists from the first paint, and clicking it earlier
  // would render the panel before there is a catalogue to describe.
  await screen.findByRole('button', { name: /Troops/ })
  await fireEvent.click(screen.getByRole('button', { name: /Help/ }))
  const dialog = await screen.findByRole('dialog')
  expect(dialog).toBeInTheDocument()

  // Counts come from the live catalogue: 2 scalar settings across the families it produces.
  expect(screen.getByText(/2 settings across \d+ families/)).toBeInTheDocument()
  // Family descriptions are the schema's, not a hand-written copy.
  expect(screen.getByText('Anti-air systems assembled from crates.')).toBeInTheDocument()
  // The data inventory lists the real tables with their real sizes.
  expect(screen.getByText('spawnableCrates')).toBeInTheDocument()
  expect(screen.getByText('1 sections')).toBeInTheDocument() // { Support: [] }
  expect(screen.getByText('1 entries')).toBeInTheDocument() // transportPilotNames
})

test('help closes on Escape', async () => {
  render(App)
  await screen.findByRole('button', { name: /Troops/ })
  await fireEvent.click(screen.getByRole('button', { name: /Help/ }))
  await screen.findByRole('dialog')
  await fireEvent.keyDown(window, { key: 'Escape' })
  await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
})

test('opening a file warns before discarding unsaved changes', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Troops/ }))
  const field = await screen.findByLabelText('Number of troops')
  await fireEvent.change(field, { target: { value: '12' } })
  await screen.findByText('Unsaved changes')

  await fireEvent.click(screen.getByRole('button', { name: 'Open config or mission…' }))
  expect(confirm).toHaveBeenCalled()
})

test('the header shows the configuration version and the tool catalogue version, and flags a difference', async () => {
  render(App)
  expect(await screen.findByText('2.0.0')).toBeInTheDocument()
  const catalogue = await screen.findByText('2.1.0')
  expect(catalogue.closest('.readout')).toHaveAttribute('data-differs', 'true')
})

test('opening a configuration shows what completion added, and an addition can be undone', async () => {
  const base = global.fetch as typeof fetch
  const deleted: string[] = []
  global.fetch = vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
    const url = String(input)
    if (url.endsWith('/api/catalog/load')) {
      return Promise.resolve(jsonResponse({ ...SNAP, completion: [{ key: 'aaRearmDistance', value: 300, section: 'advanced' }] }))
    }
    if (url.includes('/api/catalog/setting/') && init?.method === 'DELETE') {
      deleted.push(url)
      return Promise.resolve(jsonResponse({ removed: 'aaRearmDistance' }))
    }
    if (url.endsWith('/api/catalog')) return Promise.resolve(jsonResponse(SNAP))
    return base(input, init)
  }) as typeof fetch

  render(App)
  await screen.findByRole('button', { name: /Troops/ })
  await fireEvent.click(screen.getByRole('button', { name: 'Open config or mission…' }))
  expect(await screen.findByText('1 setting added from the catalogue')).toBeInTheDocument()

  await fireEvent.click(screen.getByRole('button', { name: 'Undo' }))
  await waitFor(() => expect(screen.queryByText('1 setting added from the catalogue')).not.toBeInTheDocument())
  expect(deleted[0]).toContain('/api/catalog/setting/aaRearmDistance')
})

test('choosing a mission for AI-zone scanning tracks it and shows its name', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Zones/ }))
  expect(screen.getByText('No mission tracked yet')).toBeInTheDocument()

  await fireEvent.click(screen.getByRole('button', { name: 'Choose mission to scan…' }))
  expect(await screen.findByText('Tracking m.miz for zones')).toBeInTheDocument()
})

test('choosing a mission also feeds its real zone names into the dcsZoneName autocomplete', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Zones/ }))
  await fireEvent.click(screen.getByRole('button', { name: 'Choose mission to scan…' }))
  await screen.findByText('Tracking m.miz for zones')

  await fireEvent.click(screen.getByText('+ AI zone'))
  const input = screen.getByLabelText(/DCS trigger zone/i) as HTMLInputElement
  // The mission path and its zone list land from two separate awaited fetches (ticket 01, then
  // ticket 02's own /api/mission/zones call) — waitFor rather than asserting right away, so the
  // second one is never a race against the "Tracking…" text from the first.
  await waitFor(() => {
    const options = [...document.querySelectorAll(`#${input.getAttribute('list')} option`)].map((o) => (o as HTMLOptionElement).value)
    expect(options).toEqual(['Custom_Zone_1'])
  })
})

test('activating the Zones tab after the mission file changed triggers an automatic re-scan and reconciliation', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Zones/ }))
  await fireEvent.click(screen.getByRole('button', { name: 'Choose mission to scan…' }))
  await screen.findByText('Tracking m.miz for zones')
  await fireEvent.click(screen.getByText('+ AI zone')) // one manual row; Custom_Zone_1 doesn't match AIZ_
  await waitFor(() => expect(screen.getAllByLabelText(/DCS trigger zone/i)).toHaveLength(1))

  // The .miz changes on disk: same mission, later mtime, and it now carries a new AIZ_ zone.
  missionMtime = 200
  await fireEvent.click(screen.getByRole('button', { name: /Troops/ }))
  await fireEvent.click(screen.getByRole('button', { name: /Zones/ }))

  await waitFor(() => expect(screen.getAllByLabelText(/DCS trigger zone/i)).toHaveLength(2))
  const values = screen.getAllByLabelText(/DCS trigger zone/i).map((el) => (el as HTMLInputElement).value)
  expect(values).toContain('AIZ_new_R_D_G')
})

test('activating the Zones tab with no mtime change does not trigger a re-scan', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Zones/ }))
  await fireEvent.click(screen.getByRole('button', { name: 'Choose mission to scan…' }))
  await screen.findByText('Tracking m.miz for zones')
  await fireEvent.click(screen.getByText('+ AI zone'))
  await waitFor(() => expect(screen.getAllByLabelText(/DCS trigger zone/i)).toHaveLength(1))

  await fireEvent.click(screen.getByRole('button', { name: /Troops/ }))
  await fireEvent.click(screen.getByRole('button', { name: /Zones/ })) // mtime unchanged (still 100)

  await new Promise((r) => setTimeout(r, 0)) // let any stray async work settle
  expect(screen.getAllByLabelText(/DCS trigger zone/i)).toHaveLength(1)
})

test('visiting the Zones tab before any mission is tracked never calls the mtime check', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Zones/ }))
  expect(screen.getByText('No mission tracked yet')).toBeInTheDocument()
  await new Promise((r) => setTimeout(r, 0))
  expect(global.fetch).not.toHaveBeenCalledWith(expect.stringContaining('/api/mission/mtime'))
})

// FEAT-CTLD-TOOLS-MOD-REQUIREMENT: a mod type the mission does not require is only ever a warning.
const validateCalls = () =>
  vi.mocked(global.fetch).mock.calls.filter(([url]) => String(url).endsWith('/api/validate')).length

test('an install reports the mod warnings of the mission it wrote into', async () => {
  modWarnings = ["'FG_small_Helipad' comes from a mod this mission does not require"]
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Install into mission/ }))
  expect(await screen.findByText(/Installed into m\.miz/)).toBeInTheDocument()
  expect(screen.getByText(/'FG_small_Helipad' comes from a mod/)).toBeInTheDocument()
})

test('choosing a mission validates again, so its mod warnings show', async () => {
  render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Zones/ }))
  await waitFor(() => expect(validateCalls()).toBeGreaterThan(0))
  const before = validateCalls()
  await fireEvent.click(screen.getByRole('button', { name: 'Choose mission to scan…' }))
  await waitFor(() => expect(validateCalls()).toBeGreaterThan(before))
})

test('coming back to the window validates again, so a mission saved meanwhile is read', async () => {
  render(App)
  await screen.findByRole('button', { name: /Install into mission/ })
  await waitFor(() => expect(validateCalls()).toBeGreaterThan(0))
  const before = validateCalls()
  await fireEvent.focus(window)
  await waitFor(() => expect(validateCalls()).toBeGreaterThan(before))
})

test('a Mission data panel folds to its title line, keeps its label and raw key, and remembers it', async () => {
  localStorage.removeItem('ctld-tools.folded')
  const { container, unmount } = render(App)
  await fireEvent.click(await screen.findByRole('button', { name: /Crates/ }))
  const card = await waitFor(() => {
    const el = [...container.querySelectorAll('.datacard')].find((c) => c.textContent?.includes('spawnableCrates'))
    expect(el).toBeTruthy()
    return el as HTMLElement
  })
  const toggle = card.querySelector('h4 button.fold') as HTMLButtonElement
  expect(toggle).toHaveAttribute('aria-expanded', 'true')
  await fireEvent.click(toggle)
  expect(card.querySelector('.dcbody')).not.toBeVisible()
  expect(card.querySelector('h4')).toHaveTextContent('spawnableCrates')
  expect(JSON.parse(localStorage.getItem('ctld-tools.folded')!)).toContain('panel:spawnableCrates')
  // Folding is not an edit: nothing was sent to the configuration.
  const puts = (global.fetch as ReturnType<typeof vi.fn>).mock.calls.filter(([, init]) => (init as RequestInit | undefined)?.method === 'PUT')
  expect(puts).toHaveLength(0)
  unmount()
  localStorage.removeItem('ctld-tools.folded')
})

test('the aircraft type list holds aircraft only, the shared DCS type list keeps every type', async () => {
  const { container } = render(App)
  const options = (id: string) => [...container.querySelectorAll(`datalist#${id} option`)].map((o) => o.getAttribute('value'))
  await waitFor(() => expect(options('dcs-types')).toEqual(['BMP-2', 'Ka-50', 'UH-1H']))
  expect(options('dcs-aircraft')).toEqual(['Ka-50', 'UH-1H'])
})

test('a reload keeps the configuration the server holds instead of loading the defaults', async () => {
  const served = global.fetch
  global.fetch = vi.fn((input: RequestInfo | URL, init?: RequestInit) =>
    String(input).endsWith('/api/catalog') && !init?.method
      ? Promise.resolve(jsonResponse({ ...SNAP, dirty: true, fromDefaults: false }))
      : served(input, init),
  ) as typeof fetch
  render(App)
  await screen.findByRole('button', { name: /Troops/ })
  const calls = vi.mocked(global.fetch).mock.calls.map((c) => String(c[0]))
  expect(calls.some((url) => url.endsWith('/api/catalog/load-default'))).toBe(false)
  await waitFor(() => {
    const leaving = new Event('beforeunload', { cancelable: true })
    window.dispatchEvent(leaving)
    expect(leaving.defaultPrevented).toBe(true)
  })
})
