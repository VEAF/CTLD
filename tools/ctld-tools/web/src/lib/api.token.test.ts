import { afterEach, describe, expect, it, vi } from 'vitest'

const sentToken = async () => {
  vi.resetModules()
  const fetchMock = vi.fn().mockResolvedValue(new Response('{}'))
  vi.stubGlobal('fetch', fetchMock)
  const { getVersion } = await import('./api')
  await getVersion()
  return new Headers(fetchMock.mock.calls[0][1]?.headers).get('X-CTLD-Token')
}

describe('the run token', () => {
  afterEach(() => {
    vi.unstubAllGlobals()
    window.sessionStorage.clear()
  })

  it('is read from the fragment, hidden, and still sent after a reload', async () => {
    window.location.hash = '#token=abc'
    expect(await sentToken()).toBe('abc')
    expect(window.location.hash).toBe('')
    expect(await sentToken()).toBe('abc')
  })

  it('is absent when the page was never handed one', async () => {
    expect(await sentToken()).toBeNull()
  })
})
