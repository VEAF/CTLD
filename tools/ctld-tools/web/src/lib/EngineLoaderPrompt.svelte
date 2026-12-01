<script lang="ts">
  // FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK: shown after the Mission Maker picks a mission and before anything is written,
  // when the "Configuration only" box disagrees with how the mission loads CTLD. The safe answer has the focus:
  // configuration only when the mission loads its own engine (`double`), the full install when it loads none (`none`).
  import { onMount } from 'svelte'
  import type { EngineLoader } from './api'
  import { t } from './i18n.svelte'

  let {
    kind,
    loaders,
    onchoose,
  }: {
    kind: 'double' | 'none'
    loaders: EngineLoader[]
    /** `true` = configuration only, `false` = full install, `null` = cancel (nothing written). */
    onchoose: (configOnly: boolean | null) => void
  } = $props()

  let safe: HTMLButtonElement | undefined = $state()
  onMount(() => safe?.focus())
</script>

<div class="overlay" role="dialog" aria-modal="true" aria-labelledby="loader-title">
  <div class="modal">
    {#if kind === 'double'}
      <h2 id="loader-title">{t('web.loader.double.title')}</h2>
      <p class="body">{t('web.loader.double.body')}</p>
      <ul>
        {#each loaders as lo (lo.trigger)}
          <li>{t(lo.kind === 'file' ? 'web.loader.file' : 'web.loader.script', { trigger: lo.trigger, name: lo.name })}</li>
        {/each}
      </ul>
      <div class="actions">
        <button onclick={() => onchoose(null)}>{t('web.loader.cancel')}</button>
        <button onclick={() => onchoose(false)}>{t('web.loader.install_anyway')}</button>
        <button class="primary" bind:this={safe} onclick={() => onchoose(true)}>{t('web.loader.config_only')}</button>
      </div>
    {:else}
      <h2 id="loader-title">{t('web.loader.none.title')}</h2>
      <p class="body">{t('web.loader.none.body')}</p>
      <div class="actions">
        <button onclick={() => onchoose(null)}>{t('web.loader.cancel')}</button>
        <button onclick={() => onchoose(true)}>{t('web.loader.config_only_anyway')}</button>
        <button class="primary" bind:this={safe} onclick={() => onchoose(false)}>{t('web.loader.full_install')}</button>
      </div>
    {/if}
  </div>
</div>

<style>
  .overlay {
    position: fixed;
    inset: 0;
    background: rgba(8, 12, 14, 0.72);
    display: flex;
    align-items: center;
    justify-content: center;
    z-index: 10;
    padding: 1rem;
  }
  .modal {
    background: var(--panel);
    border: 1px solid var(--hair);
    border-top: 2px solid var(--accent);
    border-radius: var(--radius);
    padding: 1.25rem 1.5rem;
    max-width: 42rem;
    max-height: 80vh;
    overflow: auto;
    box-shadow: 0 12px 40px rgba(0, 0, 0, 0.45);
  }
  h2 {
    font-family: var(--font-display);
    font-size: var(--fs-lg);
    letter-spacing: 0.4px;
    margin: 0 0 0.5rem;
  }
  .body {
    margin: 0 0 0.75rem;
    color: var(--ink-dim);
    max-width: 62ch;
  }
  ul {
    margin: 0;
    padding-left: 1.1rem;
    font-size: var(--fs-sm);
    color: var(--ink-dim);
  }
  .actions {
    margin-top: 1.25rem;
    display: flex;
    justify-content: flex-end;
    gap: 0.5rem;
  }
</style>
