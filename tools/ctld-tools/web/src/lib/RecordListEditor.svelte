<script lang="ts">
  // Generic editor for a list of records (e.g. loadableGroups, zones). Owns a local copy
  // and emits the whole list on every change. Fields + their editor types are passed in.
  import { t } from './i18n.svelte'
  import { fieldLabel, type Field } from './tables'

  type Rec = Record<string, unknown>

  let {
    records,
    fields,
    blank,
    onchange,
  }: {
    records: Rec[]
    fields: Field[]
    blank: () => Rec
    onchange: (v: Rec[]) => void
  } = $props()

  // svelte-ignore state_referenced_locally
  let model = $state<Rec[]>($state.snapshot(records) as Rec[])

  function commit() {
    onchange($state.snapshot(model) as Rec[])
  }
  function setField(i: number, field: Field, raw: string | boolean) {
    let value: unknown = raw
    if (field.type === 'number' || field.type === 'integer') {
      value = raw === '' ? undefined : Number(raw)
      if (field.type === 'integer' && typeof value === 'number' && !Number.isNaN(value)) value = Math.round(value)
    } else if (field.type === 'boolean') value = Boolean(raw)
    model[i][field.name] = value
    commit()
  }
  function addRow() {
    model.push(blank())
    commit()
  }
  function removeRow(i: number) {
    model.splice(i, 1)
    commit()
  }
</script>

<table class="records">
  <thead>
    <tr>
      {#each fields as f (f.name)}<th title={f.tip ?? undefined}>{fieldLabel(f.name)}</th>{/each}
      <th></th>
    </tr>
  </thead>
  <tbody>
    {#each model as rec, i (i)}
      <tr>
        {#each fields as f (f.name)}
          <td>
            {#if f.choices}
              {@const current = String(rec[f.name] ?? f.default ?? '')}
              <select class:labelled={!!f.choiceLabels} value={current} title={f.choiceTips?.[current]} onchange={(e) => setField(i, f, e.currentTarget.value)}>
                {#each f.choices as c (c)}<option value={c} title={f.choiceTips?.[c]}>{f.choiceLabels?.[c] ?? c}</option>{/each}
              </select>
            {:else if f.type === 'boolean'}
              <input type="checkbox" checked={rec[f.name] === true} onchange={(e) => setField(i, f, e.currentTarget.checked)} />
            {:else if f.type === 'number' || f.type === 'integer'}
              <input type="number" step={f.type === 'integer' ? '1' : '0.01'} value={rec[f.name] as number} onchange={(e) => setField(i, f, e.currentTarget.value)} />
            {:else}
              <input type="text" value={String(rec[f.name] ?? '')} onchange={(e) => setField(i, f, e.currentTarget.value)} />
            {/if}
          </td>
        {/each}
        <td><button class="danger" title={t('web.table.remove_row')} aria-label={t('web.table.remove_row')} onclick={() => removeRow(i)}>✕</button></td>
      </tr>
    {/each}
  </tbody>
</table>
<button class="add" onclick={addRow}>{t('web.table.add_row')}</button>

<style>
  .records {
    width: 100%;
    border-collapse: collapse;
  }
  .records th {
    text-align: left;
    font-family: var(--font-display);
    font-weight: 400;
    font-size: var(--fs-xs);
    letter-spacing: 0.6px;
    text-transform: uppercase;
    color: var(--ink-faint);
    padding: 0.3rem 0.4rem;
    border-bottom: 1px solid var(--hair);
    white-space: nowrap;
  }
  .records td {
    padding: 0.25rem 0.4rem;
    border-bottom: 1px solid var(--hair-soft);
  }
  .records tr:last-child td {
    border-bottom: none;
  }
  .records input[type='text'],
  .records input[type='number'],
  .records select {
    width: 100%;
    min-width: 4.5rem;
  }
  /* Readable labels (FEAT-TROOP-DROP-ORDER) are longer than a raw value: the list takes the width of the longest. */
  .records select.labelled {
    width: auto;
  }
  .add {
    margin-top: 0.6rem;
  }
</style>
