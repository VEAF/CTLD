<script lang="ts">
  // The arrow that folds a Mission data panel or a crate section to its title line
  // (FEAT-CRATE-SECTION-VISIBILITY). The parent hides its body when `isFolded(id)`.
  import { isFolded, toggleFolded } from './fold.svelte'
  import { t } from './i18n.svelte'

  let { id, name }: { id: string; name: string } = $props()

  const folded = $derived(isFolded(id))
  const label = $derived(t(folded ? 'web.fold.unfold' : 'web.fold.fold', { name }))
</script>

<button type="button" class="fold" class:folded aria-expanded={!folded} aria-label={label} title={label} onclick={() => toggleFolded(id)}>
  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
    <path d="M6 9l6 6 6-6" />
  </svg>
</button>

<style>
  .fold {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    align-self: center;
    width: 1.4rem;
    height: 1.4rem;
    padding: 0;
    border: none;
    background: none;
    color: var(--ink-dim);
    cursor: pointer;
  }
  .fold:hover {
    color: var(--accent);
  }
  .fold svg {
    width: 1rem;
    height: 1rem;
    transition: transform 0.15s ease;
  }
  .fold.folded svg {
    transform: rotate(-90deg);
  }
</style>
