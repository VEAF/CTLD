import { fireEvent, render, screen } from '@testing-library/svelte'
import { expect, test, vi } from 'vitest'
import RecordListEditor from './RecordListEditor.svelte'
import type { Field } from './tables'

const FIELDS: Field[] = [
  { name: 'name', type: 'string' },
  { name: 'inf', type: 'integer' },
  { name: 'jtac', type: 'boolean' },
]

function setup() {
  const onchange = vi.fn()
  render(RecordListEditor, {
    records: [{ name: 'Standard Group', inf: 6, jtac: false }],
    fields: FIELDS,
    blank: () => ({ name: '' }),
    onchange,
  })
  return { onchange }
}

const last = (m: ReturnType<typeof vi.fn>) => m.mock.calls.at(-1)![0] as Record<string, unknown>[]

test('renders records with typed editors under readable headings', () => {
  setup()
  expect(screen.getByDisplayValue('Standard Group')).toBeInTheDocument()
  expect(screen.getByDisplayValue('6')).toBeInTheDocument()
  // `inf` is documented as "Number of infantry soldiers" — the heading says so.
  expect(screen.getByText('Infantry')).toBeInTheDocument()
  expect(screen.getByText('Display name')).toBeInTheDocument()
})

test('editing a numeric field coerces and emits', async () => {
  const { onchange } = setup()
  await fireEvent.change(screen.getByDisplayValue('6'), { target: { value: '9' } })
  expect(last(onchange)[0].inf).toBe(9)
})

test('an integer field renders a whole-number step and rounds a typed decimal', async () => {
  const { onchange } = setup()
  const input = screen.getByDisplayValue('6')
  expect(input).toHaveAttribute('step', '1')
  await fireEvent.change(input, { target: { value: '6.01' } })
  expect(last(onchange)[0].inf).toBe(6)
})

test('a plain number field keeps its 0.01 step, unaffected by the integer type', () => {
  render(RecordListEditor, {
    records: [{ name: 'x', weight: 5.5 }],
    fields: [{ name: 'weight', type: 'number' }],
    blank: () => ({}),
    onchange: vi.fn(),
  })
  expect(screen.getByDisplayValue('5.5')).toHaveAttribute('step', '0.01')
})

test('add and remove emit the new list', async () => {
  const { onchange } = setup()
  await fireEvent.click(screen.getByText('+ Add row'))
  expect(last(onchange)).toHaveLength(2)
  await fireEvent.click(screen.getAllByTitle('Remove this row')[0])
  expect(last(onchange)).toHaveLength(1)
})

// FEAT-TROOP-DROP-ORDER: a closed set whose values carry a readable label and a description.
const DROP_ORDER: Field = {
  name: 'dropOrder',
  type: 'string',
  tip: 'What the group does once dropped: three values.',
  choices: ['zoneThenEnemyThenWander', 'zoneOnly', 'enemyOnly'],
  choiceLabels: { zoneThenEnemyThenWander: 'Zone, then enemy, then wander', zoneOnly: 'Nearest zone only', enemyOnly: 'Nearest enemy only' },
  choiceTips: { zoneThenEnemyThenWander: 'The default sequence.', zoneOnly: 'The nearest zone.', enemyOnly: 'The nearest enemy.' },
  default: 'zoneThenEnemyThenWander',
}

function dropOrderSetup(value?: string) {
  const onchange = vi.fn()
  render(RecordListEditor, {
    records: [value === undefined ? { name: 'G' } : { name: 'G', dropOrder: value }],
    fields: [{ name: 'name', type: 'string' }, DROP_ORDER],
    blank: () => ({ name: '' }),
    onchange,
  })
  return { onchange, select: screen.getByRole('combobox') as HTMLSelectElement }
}

test('a closed set shows readable labels, never the technical names', () => {
  dropOrderSetup('zoneOnly')
  const options = screen.getAllByRole('option').map((o) => o.textContent)
  expect(options).toEqual(['Zone, then enemy, then wander', 'Nearest zone only', 'Nearest enemy only'])
})

test('each option carries the description of its value', () => {
  dropOrderSetup('zoneOnly')
  expect(screen.getByRole('option', { name: 'Nearest enemy only' })).toHaveAttribute('title', 'The nearest enemy.')
})

test('the list tells what the selected value does', () => {
  const { select } = dropOrderSetup('zoneOnly')
  expect(select).toHaveAttribute('title', 'The nearest zone.')
})

test('the column header sums the values up', () => {
  dropOrderSetup('zoneOnly')
  expect(screen.getByRole('columnheader', { name: 'Mission order after landing' })).toHaveAttribute('title', DROP_ORDER.tip)
})

test('an absent value shows the default, without writing it', () => {
  const { select, onchange } = dropOrderSetup()
  expect(select.value).toBe('zoneThenEnemyThenWander')
  expect(select).toHaveAttribute('title', 'The default sequence.')
  expect(onchange).not.toHaveBeenCalled()
})

test('choosing a label stores the technical value', async () => {
  const { select, onchange } = dropOrderSetup('zoneOnly')
  await fireEvent.change(select, { target: { value: 'enemyOnly' } })
  expect(last(onchange)[0].dropOrder).toBe('enemyOnly')
})

test('a closed set without per-value metadata keeps showing its raw values', () => {
  render(RecordListEditor, {
    records: [{ spawnAs: 'AIR' }],
    fields: [{ name: 'spawnAs', type: 'string', choices: ['GROUND', 'AIR'] }],
    blank: () => ({}),
    onchange: vi.fn(),
  })
  expect(screen.getAllByRole('option').map((o) => o.textContent)).toEqual(['GROUND', 'AIR'])
  expect(screen.getByRole('combobox')).not.toHaveAttribute('title')
})
