// Which Mission data panels and crate sections the user has folded (FEAT-CRATE-SECTION-VISIBILITY).
//
// Editing comfort only: remembered by the browser, per panel key (`panel:<key>`) or crate section
// (`crates:<name>`), and never written to the configuration. Nothing is folded until the user folds
// it, so a first visit shows everything.

export const FOLD_STORAGE_KEY = 'ctld-tools.folded'

function load(): string[] {
  try {
    const stored: unknown = JSON.parse(localStorage.getItem(FOLD_STORAGE_KEY) ?? '[]')
    return Array.isArray(stored) ? stored.filter((id): id is string => typeof id === 'string') : []
  } catch {
    return [] // a damaged value folds nothing
  }
}

let folded = $state<string[]>(load())

export function isFolded(id: string): boolean {
  return folded.includes(id)
}

export function toggleFolded(id: string): void {
  folded = isFolded(id) ? folded.filter((f) => f !== id) : [...folded, id]
  try {
    localStorage.setItem(FOLD_STORAGE_KEY, JSON.stringify(folded))
  } catch {
    // storage unavailable (private mode, quota): the fold still works for this page
  }
}

/** Read the stored state again — what a page load does; used by the tests. */
export function reloadFolds(): void {
  folded = load()
}
