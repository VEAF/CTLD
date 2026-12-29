<script lang="ts">
  // Editor for aaSystemTemplates (FEAT-AA-SYSTEM-TEMPLATES ticket 06), as agreed on the pilot: the template list
  // (FEAT-AA-TEMPLATE-LIST: mine and CTLD's, with their "in this mission" tick and their star) on the left, a top view in the middle (helicopter, main defence axis, ring, clearance,
  // each unit with its traverse sector), the template and element settings on the right. Changes stay local until
  // "Apply" hands them to the configuration; "Discard changes" goes back to it.
  import { t } from './i18n.svelte'
  import { deleteFromAaLibrary, getAaLibrary, saveAaLibrary, setAaFavouritesOnly, setAaLibraryDefault, setAaLibraryFolder, type AaLibrary, type AaRole } from './api'
  import { forMission, rows, type Group, type Row } from './aaList'
  import {
    centreDistance,
    layout,
    norm,
    OVER_CRATING,
    placeOnRing,
    propose,
    RING,
    toPolar,
    toXY,
    type Element,
    type OverCrating,
    type Template,
  } from './aaLayout'
  import { handChanged, hydrate, strip, type Crates } from './aaCrates'

  const NEW_SECTION = '\u0000new'

  type Map = Record<string, Template>
  type Result = { names: string[]; templates: Map; crates?: Crates }

  let {
    templates,
    defaults,
    roles = {},
    dcsTypes = [],
    displayNames = {},
    crates = {},
    defaultCrates,
    initial = '',
    onadd,
    ondelete,
    onapply,
    onchange,
  }: {
    templates: Map
    defaults: Map
    roles?: Record<string, AaRole>
    dcsTypes?: string[]
    displayNames?: Record<string, string>
    crates?: Crates
    defaultCrates?: Crates
    initial?: string
    onadd?: (t: Map) => Promise<Result>
    onapply?: (name: string, t: Template) => Promise<Result>
    ondelete?: (name: string) => Promise<Result>
    onchange: (v: Map) => void
  } = $props()

  const clone = <T,>(v: T): T => JSON.parse(JSON.stringify(v)) as T
  const hydrateAll = (m: Map, c: Crates): Map => Object.fromEntries(Object.entries(m).map(([n, x]) => [n, hydrate(x, n, c)]))
  // The crates as the configuration holds them: every change returns them with the templates.
  // svelte-ignore state_referenced_locally
  let held = $state<Crates>(clone(crates))
  // svelte-ignore state_referenced_locally
  let applied = $state<Map>(hydrateAll(templates ?? {}, crates))
  // svelte-ignore state_referenced_locally
  let work = $state<Map>(hydrateAll(templates ?? {}, crates))
  // svelte-ignore state_referenced_locally
  let cur = $state<string>(initial && templates?.[initial] ? initial : (Object.keys(templates ?? {}).sort()[0] ?? ''))
  let selEl = $state(0)
  let previewSets = $state(1)
  let showHelp = $state(false)

  const tpl = $derived(work[cur] as Template | undefined)
  const changed = (k: string) => JSON.stringify(work[k]) !== JSON.stringify(applied[k])

  const S = 1.2 // pixels per metre
  const COLORS = ['#d9534f', '#3a6ee8', '#2e9e5b', '#e09b1a', '#8a4fd8', '#1aa3b3']
  const sx = (a: number, d: number) => toXY(a, d)[0] * S
  const sy = (a: number, d: number) => -toXY(a, d)[1] * S

  // Apply goes through the server when it can: a new template or a new element gets its crates there.
  function take(r: Result, name: string, chosen?: Template) {
    if (r.crates) held = clone(r.crates)
    applied[name] = hydrate(r.templates[name], name, held)
    // Without a crate the configuration holds neither choice: keep them until an element brings one.
    if (chosen && !applied[name].elements.some((e) => !e.noCrate)) {
      applied[name].section = chosen.section
      applied[name].allCrates = chosen.allCrates
    }
    work[name] = clone(applied[name])
  }
  async function apply() {
    const holding = list.find((r) => r.name === cur && r.holds)
    if (holding) chosen[cur] = holding.group
    if (onapply) {
      const sent = clone(work[cur])
      const before = applied[cur]
      // Only a changed section moves the crates.
      if (before && sent.section === before.section) delete sent.section
      // A hand-changed "All crates" entry is replaced, or removed: ask first.
      if (before && handChanged(before, cur, held) && !confirm(t('web.aa.all_crates_confirm', { name: cur }))) return
      try {
        const chosen = clone(work[cur])
        take(await onapply(cur, sent), cur, chosen)
        ownSection = false
        message = null
      } catch (e) {
        message = String(e)
      }
      return
    }
    applied[cur] = clone(work[cur])
    onchange(strip(applied))
  }

  const sections = $derived(Object.keys(held))
  let ownSection = $state(false)
  $effect(() => {
    void cur
    ownSection = false
  })
  function pickSection(v: string) {
    ownSection = v === NEW_SECTION
    setTpl('section', ownSection ? '' : v)
  }
  // Only a template the Mission Maker created can be deleted; a shipped one is switched off.
  const deletable = (name: string) => !!ondelete && !defaults?.[name]
  async function removeTemplate(name: string) {
    if (!confirm(t('web.aa.delete_confirm', { name }))) return
    try {
      if (applied[name]) {
        const r = await ondelete!(name)
        if (r.crates) held = clone(r.crates)
        delete applied[name]
      }
      delete work[name]
      if (cur === name) cur = Object.keys(work).sort()[0] ?? ''
      selEl = 0
      message = null
    } catch (e) {
      message = String(e)
    }
  }

  // A template from scratch, and elements added or removed.
  let newName = $state('')
  let newSide = $state(2)
  let showNew = $state(false)
  function createTemplate() {
    const name = newName.trim()
    if (!name || work[name]) return
    work[name] = { side: newSide, active: true, overCrating: 'reinforce', minSpacing: 10, depthStep: 30, clearance: 50, allCrates: true, section: sections.find((s) => s.includes('SAM')) ?? sections[0] ?? 'SAM', elements: [] }
    ownSection = false
    cur = name
    selEl = 0
    newName = ''
    showNew = false
  }
  let newType = $state('')
  const aaFirst = $derived([...Object.keys(roles).sort(), ...dcsTypes.filter((x) => !roles[x])])
  function addElement() {
    const unit = newType.trim()
    if (!unit) return
    const r = roles[unit]
    const els = work[cur].elements
    // The engine keys a template's parts by DCS type: a type appears once per template.
    if (els.some((e) => e.unit === unit)) {
      alert(t('web.aa.duplicate_unit', { unit }))
      return
    }
    const a = norm(Math.round((360 * els.length) / (els.length + 1)))
    const el: Element = { unit, desc: displayNames[unit] ?? unit, traverse: r?.traverse ?? 360, cratesPerSet: 1, units: [{ angle: a, distance: RING, heading: a }] }
    if (r?.launcher) el.launcher = true
    if (r?.radar) el.radar = true
    els.push(el)
    selEl = els.length - 1
    newType = ''
  }
  function removeElement(ei: number) {
    const e = work[cur].elements[ei]
    if (!confirm(t('web.aa.remove_element_confirm', { name: e.desc ?? e.unit, template: cur }))) return
    work[cur].elements.splice(ei, 1)
    selEl = Math.max(0, Math.min(selEl, work[cur].elements.length - 1))
  }
  function discard() {
    if (applied[cur]) work[cur] = clone(applied[cur])
  }
  function resetToDefault() {
    if (!defaults?.[cur]) return
    const d = clone(defaults[cur])
    work[cur] = { ...d, elements: d.elements.map((e) => ({ ...e, cratesPerSet: e.noCrate ? 0 : 1 })), section: work[cur].section, allCrates: true }
  }
  function setActive(name: string, on: boolean) {
    work[name].active = on
    applied[name] = { ...clone(applied[name] ?? work[name]), active: on }
    onchange(strip(applied))
  }
  function setTpl(field: keyof Template, value: unknown) {
    ;(work[cur] as Record<string, unknown>)[field] = value
  }
  function setEl(ei: number, field: keyof Element, value: unknown) {
    const e = work[cur].elements[ei] as Record<string, unknown>
    if (value === '' || value === undefined) delete e[field]
    else e[field] = value
  }
  function setCrates(ei: number, value: string) {
    const n = Math.max(0, Math.round(Number(value) || 0))
    setEl(ei, 'cratesPerSet', n)
    setEl(ei, 'noCrate', n === 0 || undefined)
  }
  function addUnit(ei: number) {
    const e = work[cur].elements[ei]
    const l = e.units[e.units.length - 1] ?? { angle: 0, distance: RING, heading: 0 }
    const a = norm(l.angle + 10)
    e.units.push({ angle: a, distance: l.distance, heading: l.heading === l.angle ? a : l.heading })
  }
  function removeUnit(ei: number) {
    const e = work[cur].elements[ei]
    if (e.units.length > 1) e.units.pop()
  }

  // Dragging a unit moves it anywhere (on the ring or not); the wheel turns it by 15 degrees.
  let svgEl: SVGSVGElement | undefined = $state()
  let drag: { ei: number; ui: number; outward: boolean } | null = null
  function svgPoint(ev: MouseEvent): [number, number] {
    const p = svgEl!.createSVGPoint()
    p.x = ev.clientX
    p.y = ev.clientY
    const q = p.matrixTransform(svgEl!.getScreenCTM()!.inverse())
    return [q.x / S, -q.y / S]
  }
  function startDrag(ev: MouseEvent, ei: number, ui: number) {
    ev.preventDefault()
    selEl = ei
    const u = work[cur].elements[ei].units[ui]
    drag = { ei, ui, outward: u.heading === u.angle }
  }
  function moveDrag(ev: MouseEvent) {
    if (!drag || !svgEl) return
    const [x, y] = svgPoint(ev)
    const [a, d] = toPolar(x, y)
    const u = work[cur].elements[drag.ei].units[drag.ui]
    u.angle = a
    u.distance = d
    if (drag.outward) u.heading = a
  }
  function turn(ev: WheelEvent, ei: number, ui: number) {
    ev.preventDefault()
    const u = work[cur].elements[ei].units[ui]
    u.heading = norm(u.heading + (ev.deltaY > 0 ? 15 : -15))
  }

  const cd = $derived(tpl ? centreDistance(tpl, previewSets) : 100)
  const extras = $derived(tpl && previewSets > 1 ? layout(tpl, previewSets).filter((u) => u.extra) : [])
  const far = $derived(tpl ? layout(tpl, previewSets).reduce((m, u) => Math.max(m, u.distance), RING) : RING)
  const viewBox = $derived(`${-(far + 40) * S} ${-(far + 50) * S} ${(far + 40) * 2 * S} ${(far + 50 + cd + (tpl?.clearance ?? 50) + 10) * S}`)

  function sector(trav: number, heading: number, r: number): string {
    const a1 = ((heading - trav / 2) * Math.PI) / 180
    const a2 = ((heading + trav / 2) * Math.PI) / 180
    const p1 = [r * Math.sin(a1), -r * Math.cos(a1)]
    const p2 = [r * Math.sin(a2), -r * Math.cos(a2)]
    return `M0 0 L${p1[0]} ${p1[1]} A${r} ${r} 0 ${trav > 180 ? 1 : 0} 1 ${p2[0]} ${p2[1]} Z`
  }
  const optLabel = (o: OverCrating) => t(`web.aa.over.${o}`)

  // Role of an element: written in the template, else what the datamine says of its DCS type; editable, so a
  // wrong or missing datamine entry can be put right (maintainer, 2026-12-26).
  type Role = 'launcher' | 'radar' | 'both' | 'other'
  const ROLES: Role[] = ['launcher', 'radar', 'both', 'other']
  function roleOf(e: Element): Role {
    const known = e.launcher !== undefined || e.radar !== undefined
    const l = known ? e.launcher === true : roles[e.unit]?.launcher === true
    const r = known ? e.radar === true : roles[e.unit]?.radar === true
    return l && r ? 'both' : l ? 'launcher' : r ? 'radar' : 'other'
  }
  function setRole(ei: number, role: Role) {
    // A role the datamine would give back is written as false, so the choice holds.
    const d = roles[work[cur].elements[ei].unit]
    const l = role === 'launcher' || role === 'both'
    const r = role === 'radar' || role === 'both'
    setEl(ei, 'launcher', l ? true : d?.launcher ? false : undefined)
    setEl(ei, 'radar', r ? true : d?.radar ? false : undefined)
  }
  const datamineRole = (e: Element) => {
    const d = roles[e.unit]
    if (!d) return t('web.aa.role.unknown')
    return t(`web.aa.role.${d.launcher && d.radar ? 'both' : d.launcher ? 'launcher' : 'radar'}`)
  }

  // Duplicate, and the personal library.
  let message = $state<string | null>(null)
  async function added(r: Result) {
    for (const n of r.names) take(r, n)
    cur = r.names[r.names.length - 1] ?? cur
  }
  async function duplicate() {
    if (!onadd) return
    try {
      await added(await onadd({ [cur]: clone(work[cur]) }))
      message = null
    } catch (e) {
      message = String(e)
    }
  }
  // My templates and CTLD's, in one list (FEAT-AA-TEMPLATE-LIST).
  let library = $state<AaLibrary | null>(null)
  $effect(() => {
    getAaLibrary()
      .then((l) => (library = l))
      .catch(() => {})
  })
  const mine = $derived(
    Object.fromEntries(Object.entries(library?.templates ?? {}).map(([n, e]) => [n, e.template as Template])),
  )
  const ctld = $derived(defaultCrates ? hydrateAll(defaults ?? {}, defaultCrates) : (defaults ?? {}))
  // What the mission holds: an edit not yet applied does not change the marks of the list.
  const mission = $derived(
    Object.fromEntries(Object.keys(work).map((n) => [n, { ...(applied[n] ?? work[n]), active: work[n].active }])),
  )
  // Where the tick was, kept while the editor is open: a template then edited stays in its group.
  let chosen = $state<Record<string, Group>>({})
  const list = $derived(rows(mission, mine, ctld, chosen))
  const starred = (r: Row) =>
    r.group === 'mine' ? library?.templates[r.name]?.defaultSet === true : library?.shippedStars?.includes(r.name) === true

  let favouritesOnly = $derived(library?.favouritesOnly === true)
  async function filterBy(favourites: boolean) {
    favouritesOnly = favourites
    try {
      library = await setAaFavouritesOnly(favourites)
    } catch (e) {
      message = String(e)
    }
  }
  // An active template is always shown, and with no favourite at all so is everything.
  const shown = $derived(
    favouritesOnly && list.some(starred) ? list.filter((r) => r.ticked || starred(r)) : list,
  )

  function pick(r: Row) {
    if (r.holds) {
      cur = r.name
      selEl = 0
      message = null
    } else message = t('web.aa.tick_to_edit', { name: r.name })
  }

  // Ticking a row makes it the template of its name in the mission; the other one of that name is unticked with it.
  async function tick(r: Row, on: boolean) {
    if (!on) return setActive(r.name, false)
    if (r.holds) return setActive(r.name, true)
    const source = (r.group === 'mine' ? mine : ctld)[r.name]
    const before = list.find((x) => x.name === r.name && x.holds)
    const there = work[r.name]
    try {
      if (!there) {
        if (onadd) await added(await onadd({ [r.name]: forMission(source) }))
        else {
          work[r.name] = forMission(source)
          setActive(r.name, true)
        }
      } else {
        const lost = changed(r.name) || (!!before?.mark && before.mark !== 'unused')
        // Redrawn as it was when the answer is no.
        if (lost && !confirm(t('web.aa.replace_confirm', { name: r.name }))) return (redraw += 1), undefined
        if (applied[r.name] && handChanged(applied[r.name], r.name, held) && !confirm(t('web.aa.all_crates_confirm', { name: r.name })))
          return (redraw += 1), undefined
        const next = forMission(source)
        if (onapply) take(await onapply(r.name, next), r.name, next)
        else {
          applied[r.name] = next
          work[r.name] = clone(next)
          onchange(strip(applied))
        }
        cur = r.name
      }
      chosen[r.name] = r.group
      selEl = 0
      message = null
    } catch (e) {
      redraw += 1
      message = String(e)
    }
  }
  let redraw = $state(0)

  // My template goes, file included. Where CTLD has one of that name, it takes the place in the mission.
  async function deleteMine(r: Row) {
    if (!confirm(t('web.aa.delete_mine_confirm', { name: r.name }))) return
    try {
      if (r.holds && ctld[r.name]) {
        if (applied[r.name] && handChanged(applied[r.name], r.name, held) && !confirm(t('web.aa.all_crates_confirm', { name: r.name }))) return
        const next = { ...clone(ctld[r.name]), active: r.ticked }
        if (onapply) take(await onapply(r.name, next), r.name, next)
        else {
          applied[r.name] = next
          work[r.name] = clone(next)
          onchange(strip(applied))
        }
        chosen[r.name] = 'ctld'
      } else if (r.holds) {
        // One created here and never applied is in the editor only.
        if (ondelete && applied[r.name]) {
          const result = await ondelete(r.name)
          if (result.crates) held = clone(result.crates)
        }
        delete applied[r.name]
        delete work[r.name]
        if (cur === r.name) cur = Object.keys(work).sort()[0] ?? ''
        selEl = 0
      }
      library = await deleteFromAaLibrary(r.name)
      message = null
    } catch (e) {
      message = String(e)
    }
  }

  // Saving never changes a file without asking.
  async function write(templates: Map): Promise<boolean> {
    let r = await saveAaLibrary(templates, false)
    if (r.conflicts.length) {
      if (!confirm(t('web.aa.save_confirm', { names: r.conflicts.join(', ') }))) return false
      r = await saveAaLibrary(templates, true)
    }
    library = r
    return true
  }
  async function saveMine() {
    const own = list.filter((r) => r.holds && (r.group === 'mine' || r.mark !== ''))
    if (!own.length) {
      message = t('web.aa.nothing_to_save')
      return
    }
    try {
      if (await write(Object.fromEntries(own.map((r) => [r.name, clone(applied[r.name] ?? work[r.name])]))))
        message = t('web.aa.saved', { folder: library!.folder })
    } catch (e) {
      message = String(e)
    }
  }
  async function star(r: Row) {
    const on = !starred(r)
    try {
      if (r.group === 'mine' && !library?.templates[r.name] && !(await write({ [r.name]: clone(applied[r.name] ?? work[r.name]) })))
        return
      library = await setAaLibraryDefault(r.name, on, r.group === 'ctld')
    } catch (e) {
      message = String(e)
    }
  }

  let showLoad = $state(false)
  let newFolder = $state('')
  function openLoad() {
    newFolder = library?.folder ?? ''
    showLoad = !showLoad
  }
  async function loadFolder() {
    try {
      library = await setAaLibraryFolder(newFolder.trim())
      showLoad = false
      message = null
    } catch (e) {
      message = String(e)
    }
  }
</script>

<svelte:window onmousemove={moveDrag} onmouseup={() => (drag = null)} />

<div class="aa">
  <div class="list">
    <div class="filter">
      <button class:on={favouritesOnly} aria-pressed={favouritesOnly} onclick={() => filterBy(true)}>{t('web.aa.filter.favourites')}</button>
      <button class:on={!favouritesOnly} aria-pressed={!favouritesOnly} onclick={() => filterBy(false)}>{t('web.aa.filter.all')}</button>
    </div>
    <div class="tpl head">
      <span title={t('web.aa.legend.active')}>{t('web.aa.column.mission')}</span>
      <span title={t('web.aa.legend.star')}>&#9733;</span>
    </div>
    {#each ['mine', 'ctld'] as group (group)}
      <div role="group" aria-label={t(`web.aa.group.${group}`)}>
        <h5>{t(`web.aa.group.${group}`)}</h5>
        {#each shown.filter((r) => r.group === group) as r (r.name)}
          <div class="tpl" class:sel={r.holds && r.name === cur}>
            {#key redraw}
              <input
                type="checkbox"
                title={t('web.aa.active_tip')}
                aria-label={t('web.aa.active', { name: r.name })}
                checked={r.ticked}
                onchange={(e) => tick(r, e.currentTarget.checked)}
              />
            {/key}
            <button
              class="star"
              class:on={starred(r)}
              title={t('web.aa.library.star_tip')}
              aria-label={t('web.aa.library.star', { name: r.name })}
              onclick={() => star(r)}>{starred(r) ? '\u2605' : '\u2606'}</button>
            <button class="name" onclick={() => pick(r)}>{r.name}</button>
            {#if r.holds && changed(r.name)}<span class="pending">{t('web.aa.not_applied')}</span>{/if}
            {#if r.mark}<span class="mark">{t(`web.aa.mark.${r.mark}`)}</span>{/if}
            {#if r.group === 'mine' && library?.templates[r.name]}
              <button class="trash" title={t('web.aa.delete', { name: r.name })} aria-label={t('web.aa.delete', { name: r.name })} onclick={() => deleteMine(r)}
              ><svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"
                ><path fill="currentColor" d="M6 1h4l1 1h3v2H2V2h3zM3 5h10l-1 10H4zm3 2v6h1V7zm3 0v6h1V7z" /></svg
              ></button>
            {:else if r.holds && deletable(r.name)}
              <button class="trash" title={t('web.aa.delete', { name: r.name })} aria-label={t('web.aa.delete', { name: r.name })} onclick={() => removeTemplate(r.name)}
              ><svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"
                ><path fill="currentColor" d="M6 1h4l1 1h3v2H2V2h3zM3 5h10l-1 10H4zm3 2v6h1V7zm3 0v6h1V7z" /></svg
              ></button>
            {/if}
          </div>
        {/each}
      </div>
    {/each}
    <div class="files">
      <button onclick={openLoad}>{t('web.aa.load_mine')}</button>
      <button onclick={saveMine}>{t('web.aa.save_mine')}</button>
      {#if showLoad}
        <label class="folder">
          {t('web.aa.library.folder')}
          <input bind:value={newFolder} />
        </label>
        <button onclick={loadFolder} disabled={!newFolder.trim()}>{t('web.aa.library.use')}</button>
      {/if}
      {#if !tpl && message}<div class="message">{message}</div>{/if}
    </div>
  </div>

  {#if tpl}
    <div class="main">
      <div class="toolbar">
        <button onclick={apply} disabled={!changed(cur)}>{t('web.aa.apply')}</button>
        <button onclick={discard} disabled={!changed(cur)}>{t('web.aa.discard')}</button>
        <button onclick={resetToDefault} disabled={!defaults?.[cur]}>{t('web.aa.reset')}</button>
        <button onclick={() => (work[cur] = propose(work[cur]))}>{t('web.aa.propose')}</button>
        <button onclick={() => (work[cur] = placeOnRing(work[cur]))}>{t('web.aa.place_on_ring')}</button>
        <button onclick={() => (showNew = !showNew)}>{t('web.aa.new')}</button>
        <button onclick={duplicate} disabled={!onadd}>{t('web.aa.duplicate')}</button>
        <button onclick={() => (showHelp = !showHelp)}>{t('web.aa.help')}</button>
      </div>
      {#if showNew}
        <div class="newtpl">
          <input placeholder={t('web.aa.new_name')} aria-label={t('web.aa.new_name')} bind:value={newName} />
          <select aria-label={t('web.aa.new_side')} bind:value={newSide}>
            <option value={2}>{t('web.aa.side.blue')}</option>
            <option value={1}>{t('web.aa.side.red')}</option>
          </select>
          <button onclick={createTemplate} disabled={!newName.trim() || !!work[newName.trim()]}>{t('web.aa.create')}</button>
        </div>
      {/if}
      {#if message}<div class="message">{message}</div>{/if}

      <svg class="view" bind:this={svgEl} viewBox={viewBox} role="img" aria-label={t('web.aa.view', { name: cur })}>
        <defs>
          <marker id="aa-arrow" markerWidth="8" markerHeight="8" refX="4" refY="4" orient="auto">
            <path d="M0,0 L8,4 L0,8 z" fill="#555" />
          </marker>
        </defs>
        <line x1="0" y1={cd * S} x2="0" y2={-(far + 30) * S} stroke="#555" stroke-width="1.5" marker-end="url(#aa-arrow)" />
        <text x="6" y={-(far + 24) * S} font-size="9">{t('web.aa.axis')}</text>
        <circle r={RING * S} fill="none" stroke="#666" stroke-dasharray="5 4" />
        <circle cx="0" cy={cd * S} r={(tpl.clearance ?? 50) * S} fill="none" stroke="#c88" stroke-dasharray="2 3" />
        <g transform={`translate(0,${cd * S})`} class="heli">
          <ellipse rx="5" ry="11" fill="#445" />
          <rect x="-1.5" y="8" width="3" height="16" fill="#445" />
          <line x1="-16" y1="-2" x2="16" y2="-2" stroke="#445" stroke-width="1.5" />
        </g>
        <text x="22" y={cd * S + 4} font-size="7">{t('web.aa.centre_distance', { d: cd, c: tpl.clearance ?? 50 })}</text>
        {#each extras as u, k (k)}
          <g opacity="0.45" transform={`translate(${sx(u.angle, u.distance)},${sy(u.angle, u.distance)})`}>
            <circle r="4.5" fill={COLORS[u.element % COLORS.length]} stroke="#fff" stroke-dasharray="1.5 1" />
          </g>
        {/each}
        {#each tpl.elements as e, ei (ei)}
          {#each e.units as u, ui (ui)}
            <!-- svelte-ignore a11y_no_static_element_interactions -->
            <g
              class="unit"
              data-testid={`unit-${ei}-${ui}`}
              transform={`translate(${sx(u.angle, u.distance)},${sy(u.angle, u.distance)})`}
              onmousedown={(ev) => startDrag(ev, ei, ui)}
              onwheel={(ev) => turn(ev, ei, ui)}
            >
              {#if (e.traverse ?? 360) < 360}
                <path d={sector(e.traverse ?? 360, u.heading, 14)} fill={COLORS[ei % COLORS.length]} opacity="0.18" />
              {:else}
                <circle r="14" fill={COLORS[ei % COLORS.length]} opacity="0.08" />
              {/if}
              <line
                x1="0"
                y1="0"
                x2={9 * Math.sin((u.heading * Math.PI) / 180)}
                y2={-9 * Math.cos((u.heading * Math.PI) / 180)}
                stroke={COLORS[ei % COLORS.length]}
                stroke-width="2"
              />
              <circle r="4.5" fill={COLORS[ei % COLORS.length]} stroke={ei === selEl ? '#000' : '#fff'} stroke-width="1.2" />
            </g>
          {/each}
        {/each}
        <circle r="2" fill="#333" />
      </svg>
      <div class="caption">{t('web.aa.caption')}</div>
    </div>

    <div class="side">
      <label>
        {t('web.aa.section')}
        <select value={ownSection ? NEW_SECTION : (tpl.section ?? '')} onchange={(e) => pickSection(e.currentTarget.value)}>
          {#each sections as s (s)}<option value={s}>{s}</option>{/each}
          {#if !ownSection && tpl.section && !sections.includes(tpl.section)}<option value={tpl.section}>{tpl.section}</option>{/if}
          <option value={NEW_SECTION}>{t('web.aa.section_new')}</option>
        </select>
      </label>
      {#if ownSection}
        <label>{t('web.aa.section_name')} <input value={tpl.section ?? ''} onchange={(e) => setTpl('section', e.currentTarget.value.trim())} /></label>
      {/if}
      <label title={t('web.aa.all_crates_tip')}>
        {t('web.aa.all_crates')}
        <input type="checkbox" checked={tpl.allCrates === true} onchange={(e) => setTpl('allCrates', e.currentTarget.checked)} />
      </label>
      <label>
        {t('web.aa.over_default')}
        <select value={tpl.overCrating ?? 'reinforce'} onchange={(e) => setTpl('overCrating', e.currentTarget.value)}>
          {#each OVER_CRATING as o (o)}<option value={o}>{optLabel(o)}</option>{/each}
        </select>
      </label>
      <label>{t('web.aa.min_spacing')} <input type="number" value={tpl.minSpacing ?? 10} onchange={(e) => setTpl('minSpacing', +e.currentTarget.value)} /></label>
      <label>{t('web.aa.depth_step')} <input type="number" value={tpl.depthStep ?? 30} onchange={(e) => setTpl('depthStep', +e.currentTarget.value)} /></label>
      <label>{t('web.aa.clearance')} <input type="number" value={tpl.clearance ?? 50} onchange={(e) => setTpl('clearance', +e.currentTarget.value)} /></label>
      <label>{t('web.aa.preview_sets')} <input type="number" min="1" max="4" bind:value={previewSets} /></label>

      <fieldset class="components">
        <legend>{t('web.aa.components', { name: cur })}</legend>
        <datalist id="aa-types">
          {#each aaFirst as x (x)}<option value={x} label={`${displayNames[x] ?? x} \u00b7 ${roles[x] ? t('web.aa.kind.aa') : t('web.aa.kind.other')}`}></option>{/each}
        </datalist>
        <div class="addel">
          {#if newType.trim()}
            <span
              class="kind"
              class:other={!roles[newType.trim()]}
              data-testid="type-kind"
              title={roles[newType.trim()] ? t('web.aa.kind.aa_tip') : t('web.aa.kind.other_tip')}
              >{roles[newType.trim()] ? '\u{1F4E1}' : '\u26A0'}</span
            >
          {/if}
          <input list="aa-types" placeholder={t('web.aa.add_element_placeholder')} aria-label={t('web.aa.add_element_placeholder')} bind:value={newType} />
          <button onclick={addElement} disabled={!newType.trim()}>{t('web.aa.add_element')}</button>
        </div>
        {#if displayNames[newType.trim()]}<div class="meta" data-testid="type-display">{displayNames[newType.trim()]}</div>{/if}
        {#each tpl.elements as e, ei (ei)}
          <fieldset class="el" class:sel={ei === selEl}>
            <legend style={`color:${COLORS[ei % COLORS.length]}`}>
              {e.desc ?? e.unit}
              <button class="trash" title={t('web.aa.remove_element', { name: e.desc ?? e.unit })} aria-label={t('web.aa.remove_element', { name: e.desc ?? e.unit })} onclick={() => removeElement(ei)}
              ><svg viewBox="0 0 16 16" width="15" height="15" aria-hidden="true"
                ><path fill="currentColor" d="M6 1h4l1 1h3v2H2V2h3zM3 5h10l-1 10H4zm3 2v6h1V7zm3 0v6h1V7z" /></svg
              ></button>
            </legend>
            <label title={t('web.aa.crates_per_set_tip')}>
              {t('web.aa.crates_per_set')}
              <input type="number" min="0" step="1" aria-label={t('web.aa.crates_per_set_of', { name: e.unit })} value={e.cratesPerSet ?? 1} onchange={(ev) => setCrates(ei, ev.currentTarget.value)} />
            </label>
            <div class="meta">{e.unit} · {e.noCrate ? t('web.aa.no_crate') : t('web.aa.crate', { w: e.crateWeight ?? '' })}</div>
            <label title={t('web.aa.role_tip', { datamine: datamineRole(e) })}>
              {t('web.aa.role')}
              <select aria-label={t('web.aa.role_of', { name: e.unit })} value={roleOf(e)} onchange={(ev) => setRole(ei, ev.currentTarget.value as Role)}>
                {#each ROLES as r (r)}<option value={r}>{t(`web.aa.role.${r}`)}</option>{/each}
              </select>
            </label>
            <label>{t('web.aa.traverse')} <input type="number" value={e.traverse ?? 360} onchange={(ev) => setEl(ei, 'traverse', +ev.currentTarget.value)} /></label>
            <label>
              {t('web.aa.over_element')}
              <select value={e.overCrating ?? ''} onchange={(ev) => setEl(ei, 'overCrating', ev.currentTarget.value)}>
                <option value="">{t('web.aa.over_template_default')}</option>
                {#each OVER_CRATING as o (o)}<option value={o}>{optLabel(o)}</option>{/each}
              </select>
            </label>
            <div class="units">
              <button aria-label={t('web.aa.add_unit', { name: e.unit })} onclick={() => addUnit(ei)}>+</button>
              <button aria-label={t('web.aa.remove_unit', { name: e.unit })} onclick={() => removeUnit(ei)}>−</button>
            <span class="qty" data-testid={`qty-${ei}`}>{t('web.aa.units', { n: e.units.length })}</span>
            </div>
          </fieldset>
        {/each}
      </fieldset>
    </div>
  {/if}
</div>

{#if showHelp}
  <div class="help" role="dialog" aria-label={t('web.aa.help')}>
    <button class="close" onclick={() => (showHelp = false)}>{t('web.aa.close')}</button>
    <p>{t('web.aa.help.apply')}</p>
    <p>{t('web.aa.help.list')}</p>
    <p>{t('web.aa.help.view')}</p>
    <p>{t('web.aa.help.components')}</p>
    <p>{t('web.aa.help.buttons')}</p>
    <p>{t('web.aa.help.settings')}</p>
    <p>{t('web.aa.help.extra')}</p>
    <p>{t('web.aa.help.library')}</p>
  </div>
{/if}

<style>
  .aa { display: grid; grid-template-columns: 220px 1fr 280px; gap: 10px; min-height: 480px; }
  .list .tpl { display: flex; align-items: center; gap: 6px; padding: 3px; border-radius: 4px; }
  .list .tpl.sel { background: var(--accent-soft, #e3ecff); }
  .list .name { background: none; border: none; text-align: left; cursor: pointer; padding: 0; color: inherit; }
  .list .tpl.head { font-size: 11px; opacity: 0.7; gap: 4px; }
  .list h5 { margin: 8px 0 2px; font-size: 12px; text-transform: uppercase; opacity: 0.7; }
  .folder { display: flex; flex-direction: column; font-size: 12px; }
  .filter { display: flex; gap: 4px; margin-bottom: 4px; }
  .filter button.on { font-weight: bold; }
  .mark { font-size: 11px; opacity: 0.7; font-style: italic; }
  .files { display: flex; flex-direction: column; gap: 4px; margin-top: 10px; }
  .pending { font-size: 11px; color: #c60; font-style: italic; }
  .main { display: flex; flex-direction: column; gap: 6px; }
  .toolbar { display: flex; flex-wrap: wrap; gap: 6px; }
  svg.view { width: 100%; height: 520px; background: #e9efe4; border-radius: 4px; }
  svg.view text { fill: #333; }
  .unit { cursor: grab; }
  .side label { display: flex; justify-content: space-between; gap: 6px; margin: 4px 0; font-size: 13px; }
  .side input[type='number'] { width: 64px; }
  .components { border: 2px solid #3a6ee8aa; border-radius: 6px; margin-top: 10px; padding: 6px 8px; }
  .components > legend { font-weight: 600; padding: 0 4px; }
  .el { border: 1px solid #ddd; border-radius: 4px; margin: 6px 0; padding: 4px 8px; }
  .el.sel { border-color: #3a6ee8; }
  .meta { font-size: 11px; color: #777; }
  .help { position: fixed; top: 60px; right: 40px; width: 460px; max-height: 80vh; overflow: auto; background: #fff;
    color: #222; border: 1px solid #999; border-radius: 6px; padding: 12px 16px; box-shadow: 0 4px 18px rgba(0, 0, 0, 0.25);
    z-index: 20; font-size: 13px; }
  .help .close { float: right; }
  .message { font-size: 12px; color: #c60; }
  .newtpl, .addel { display: flex; gap: 6px; margin: 4px 0; flex-wrap: wrap; }
  .addel input { flex-basis: 100%; }
  .addel input, .newtpl input { flex: 1; min-width: 0; }
  .kind { font-size: 16px; line-height: 1.6; }
  .kind.other { color: #c60; }
  .units { display: flex; align-items: center; gap: 6px; }
  .qty { font-weight: 600; }
  .trash { background: none; border: none; cursor: pointer; padding: 0 2px; color: #d9302c; vertical-align: middle; }
  .trash:hover { color: #ff4d47; }
  .list .trash { margin-left: auto; }
  .caption { font-size: 12px; opacity: 0.85; }
  .star { background: none; border: none; cursor: pointer; font-size: 22px; line-height: 1; color: #999; padding: 0; }
  .star.on { color: #e0a800; }
</style>
