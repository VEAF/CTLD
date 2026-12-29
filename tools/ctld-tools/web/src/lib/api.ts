// Thin client over the FastAPI backend (ctld_tools/web/app.py).

// The launcher opens this page at `/#token=...` and the backend expects that value on `/api/` calls.
// Kept in `sessionStorage` to survive a reload; absent in the dev loop and the tests.
const TOKEN_KEY = 'ctld-tools.token'
let apiToken: string | null = null
if (typeof window !== 'undefined') {
  const match = /(?:^|&)token=([^&]*)/.exec(window.location.hash.slice(1))
  if (match) {
    apiToken = decodeURIComponent(match[1])
    window.sessionStorage.setItem(TOKEN_KEY, apiToken)
    window.history.replaceState(null, '', window.location.pathname + window.location.search)
  } else {
    apiToken = window.sessionStorage.getItem(TOKEN_KEY)
  }
}

/** `fetch`, with the run's token attached when the page was handed one.
 *
 * Calls `fetch` with exactly the arguments it was given when there is no token to add — several
 * existing tests assert on the exact call shape (`toHaveBeenCalledWith(url)`, one argument).
 */
function apiFetch(url: string, init?: RequestInit): Promise<Response> {
  if (!apiToken) return init === undefined ? fetch(url) : fetch(url, init)
  const headers = new Headers(init?.headers)
  headers.set('X-CTLD-Token', apiToken)
  return fetch(url, { ...init, headers })
}

export interface Snapshot {
  path: string | null
  keys: string[]
  values: Record<string, unknown>
  /** What config completion added to the configuration just opened (only present on a load). */
  completion?: CompletionAddition[]
  /** Unsaved changes, as the server knows them. */
  dirty?: boolean
  /** The open configuration is the shipped default one. */
  fromDefaults?: boolean
}

/** A scalar parameter the tool added when it opened a configuration, with the default it received. */
export interface CompletionAddition {
  key: string
  value: unknown
  section: string | null
  /** Set for a field of a list entry (`capabilitiesByType` / `Mi-8MT`); absent for a scalar parameter. */
  container?: string | null
  entry?: string | null
}

export interface SchemaKey {
  group: string | null
  standard: boolean
  choices: unknown[] | null
  /** Named control when the value type is not enough to pick one (`sound` = beacon-sound picker).
   *  Optional like the rest of the schema's metadata: an entry that declares none is normal. */
  editor?: string | null
  /** Written by the tool beside another setting — never listed as a setting of its own. */
  hidden?: boolean
  /** Authored display name in the active language; null → derive one from the key. */
  label: string | null
  /** Authored unit symbol ("m", "s", "kg", …); null → fall back to reading the description. */
  unit: string | null
  /** Declared value type ("integer"); null → a continuous number, inferred from the value. */
  type?: string | null
  description: string | null
}

export interface ZoneField {
  name: string
  pos: number
  type: string
  choices?: string[]
  optional?: boolean
  default?: number
}

export interface FamilyMeta {
  label: string | null
  description: string | null
  order: number
}

/** Help text for one field of a structured table, plus its allowed values when the set is closed. */
export interface TableField {
  tip: string | null
  /** From the schema's `choices:`; present only for a closed vocabulary (e.g. spawnAs, aiZones enums). */
  choices?: string[] | null
  /** Per value of `choices`, a readable label and a description, in the UI's language (schema `choiceMeta:`). */
  choiceLabels?: Record<string, string> | null
  choiceTips?: Record<string, string> | null
  /** The value an absent entry means (schema `default:`). */
  default?: string | null
}

export interface SchemaInfo {
  families: string[]
  /** Per-family label / description / navigation order, from the schema's `families:` section. */
  familyMeta: Record<string, FamilyMeta>
  keys: Record<string, SchemaKey>
  tableFields: Record<string, Record<string, TableField>>
  zoneFields: Record<string, ZoneField[]>
}

export interface I18nBundle {
  lang: string
  available: string[]
  strings: Record<string, string>
}

export interface Finding {
  severity: string
  where: string
  key: string
  message: string
}

export interface ValidateResult {
  hasErrors: boolean
  findings: Finding[]
}

export interface VersionGap {
  fromVersion: string | null
  toVersion: string | null
  isEmpty: boolean
  added: string[]
  removed: string[]
  changed: { key: string; old: unknown; new: unknown }[]
  /** Fields of list entries the catalogue has and the configuration's entry lacks. */
  addedFields?: { container: string; entry: string; field: string; value: unknown }[]
  /** Fields present in both whose catalogue default differs from the kept value. */
  changedFields?: { container: string; entry: string; field: string; old: unknown; new: unknown }[]
}

async function json<T>(res: Response): Promise<T> {
  if (!res.ok) {
    let detail = res.statusText
    try {
      detail = (await res.json()).detail ?? detail
    } catch {
      /* non-JSON body */
    }
    throw new Error(detail)
  }
  return res.json() as Promise<T>
}

const post = (url: string, body?: unknown) =>
  apiFetch(url, {
    method: 'POST',
    headers: body ? { 'Content-Type': 'application/json' } : {},
    body: body ? JSON.stringify(body) : undefined,
  })

const put = (url: string, body: unknown) =>
  apiFetch(url, { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) })

const langQuery = (lang?: string) => (lang ? `?lang=${encodeURIComponent(lang)}` : '')

// Descriptions and family labels are language-dependent, so the schema is re-fetched on a switch.
export const getSchema = (lang?: string) => apiFetch(`/api/schema${langQuery(lang)}`).then((r) => json<SchemaInfo>(r))
export const getI18n = (lang?: string) => apiFetch(`/api/i18n${langQuery(lang)}`).then((r) => json<I18nBundle>(r))
export const getDefaults = () => apiFetch('/api/defaults').then((r) => json<{ values: Record<string, unknown> }>(r))
export const putSetting = (key: string, value: unknown) =>
  put('/api/catalog/setting', { key, value }).then((r) => json<{ key: string; value: unknown }>(r))
export const deleteSetting = (key: string) =>
  apiFetch(`/api/catalog/setting/${encodeURIComponent(key)}`, { method: 'DELETE' }).then((r) => json<{ removed: string }>(r))
export const deleteEntryField = (container: string, entry: string, field: string) =>
  apiFetch(`/api/catalog/entry-field?${new URLSearchParams({ container, entry, field })}`, { method: 'DELETE' }).then((r) =>
    json<{ removed: unknown }>(r),
  )
export const getValidate = () => apiFetch('/api/validate').then((r) => json<ValidateResult>(r))
/** `spawnAs` maps every known type to GROUND / AIRPLANE / HELICOPTER — see /api/dcs-types. */
export const getDcsTypes = () =>
  apiFetch('/api/dcs-types').then((r) =>
    json<{
      types: string[]
      spawnAs: Record<string, string>
      aaRoles: Record<string, AaRole>
      displayNames: Record<string, string>
    }>(r),
  )

// ── AA system templates (FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11) ──
export type AaRole = { launcher: boolean; radar: boolean; traverse: number }
export type AaLibrary = {
  folder: string
  templates: Record<string, { defaultSet: boolean; template: unknown }>
  shippedStars: string[]
  favouritesOnly?: boolean
}
export const setAaFavouritesOnly = (favouritesOnly: boolean) =>
  put('/api/aa-library/filter', { favouritesOnly }).then((r) => json<AaLibrary>(r))
export const getAaLibrary = () => apiFetch('/api/aa-library').then((r) => json<AaLibrary>(r))
export const setAaLibraryFolder = (path: string) => put('/api/aa-library/folder', { path }).then((r) => json<AaLibrary>(r))
export const deleteFromAaLibrary = (name: string) => post('/api/aa-library/delete', { name }).then((r) => json<AaLibrary>(r))
export const saveAaLibrary = (templates: Record<string, unknown>, overwrite: boolean) =>
  post('/api/aa-library/save', { templates, overwrite }).then((r) => json<AaLibrary & { conflicts: string[] }>(r))
export const setAaLibraryDefault = (name: string, on: boolean, shipped: boolean) =>
  put('/api/aa-library/default', { name, on, shipped }).then((r) => json<AaLibrary>(r))
export const applyAaTemplate = (name: string, template: unknown) =>
  post('/api/aa/apply', { name, template }).then((r) =>
    json<{ names: string[]; aaSystemTemplates: Record<string, unknown>; spawnableCrates: unknown }>(r),
  )
export const addAaTemplates = (templates: Record<string, unknown>) =>
  post('/api/aa/add', { templates }).then((r) =>
    json<{ names: string[]; aaSystemTemplates: Record<string, unknown>; spawnableCrates: unknown }>(r),
  )
export const deleteAaTemplate = (name: string) =>
  post('/api/aa/delete', { name }).then((r) =>
    json<{ names: string[]; aaSystemTemplates: Record<string, unknown>; spawnableCrates: unknown }>(r),
  )
export const openDialog = (kind: 'open' | 'save' | 'miz') =>
  apiFetch(`/api/dialog/${kind}`).then((r) => json<{ path: string | null }>(r))

/** Open the native `.miz` picker and track the choice server-side for zone scanning. */
export const selectMission = () => post('/api/mission/select').then((r) => json<{ path: string | null }>(r))
/** Every trigger-zone name in the tracked mission, plus the mtime read at scan time (both null/empty when none is tracked). */
export const getMissionZones = () => apiFetch('/api/mission/zones').then((r) => json<{ zones: string[]; mtime: number | null }>(r))
/** The tracked mission's current file mtime — cheap, no zip parsing (null when none is tracked). */
export const getMissionMtime = () => apiFetch('/api/mission/mtime').then((r) => json<{ mtime: number | null }>(r))
/** What an install wrote, so the UI can report it without reopening the archive. */
export type InstallResult = {
  injected: string
  mission: string
  engineVersion: string | null
  files: string[]
  triggers: string[]
  replacedPrevious: boolean
  /** The pre-install copy's file name (`<name>.miz.bak`), or null the first time this mission is written to. */
  backup: string | null
  changedSettings: number
  sounds: InstalledSound[]
  /** Mod types in use that the mission written into does not require (warnings, never blocking). */
  modWarnings?: string[]
}

export type InstalledSound = {
  setting: string
  file: string
  size: number
  custom: boolean
}

/** What one beacon-sound picker shows: which source, which file, and whether it can be installed. */
export type SoundState = {
  setting: string
  custom: boolean
  file: string
  /** The name the file had on the MM's disk — the reserved in-mission name would lose it. */
  originalName: string | null
  size: number | null
  available: boolean
}

export const getSounds = () => apiFetch('/api/sounds').then((r) => json<{ sounds: SoundState[] }>(r))

/** Open the native picker and adopt the chosen file; `{cancelled:true}` when the MM backs out. */
export const chooseSound = (setting: string) =>
  post(`/api/sounds/${setting}/custom`).then((r) =>
    json<{ cancelled?: boolean; setting?: string; file?: string; originalName?: string; size?: number }>(r),
  )

export const resetSound = (setting: string) =>
  post(`/api/sounds/${setting}/default`).then((r) => json<{ setting: string; file: string }>(r))

/** `configOnly` skips the engine and beacon sounds — for a mission whose engine already loads
 *  some other way (see the backend's own `install(configuration_only=...)`). */
export const injectMiz = (miz: string, configOnly = false) =>
  post('/api/inject', { miz, configOnly }).then((r) => json<InstallResult>(r))

/** A trigger of the mission, not written by ctld-tools, that loads a CTLD engine itself. */
export type EngineLoader = { trigger: number; name: string; kind: 'script' | 'file' }

/** Read before an install writes anything (FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK). */
export const getEngineLoaders = (miz: string) =>
  post('/api/mission/engine-loaders', { miz }).then((r) => json<{ loaders: EngineLoader[] }>(r))
/** The CTLD version this build belongs to, and the docs version to link to (`dev` for an rc). */
export type ToolVersion = { ctld: string; docs: string; catalogue?: string }

export const getVersion = () => apiFetch('/api/version').then((r) => json<ToolVersion>(r))
export const getVersionGap = () => apiFetch('/api/version-gap').then((r) => json<VersionGap>(r))
export const getCatalog = () => apiFetch('/api/catalog').then((r) => json<Snapshot>(r))
/** The configuration the server already holds, or `null` when none is open yet. */
export const getOpenCatalog = () => apiFetch('/api/catalog').then((r) => (r.status === 409 ? null : json<Snapshot>(r)))
export const loadDefault = () => post('/api/catalog/load-default').then((r) => json<Snapshot>(r))
export const loadPath = (path: string) => post('/api/catalog/load', { path }).then((r) => json<Snapshot>(r))
export const save = (path: string) => post('/api/catalog/save', { path }).then((r) => json<{ saved: string }>(r))
