# Architecture Decision Records

Structural decisions for CTLD. Format: Nygard-style (Context / Decision / Consequences).
Retroactive ADRs document decisions already made during the v2.0.0 rewrite.

| ADR | Title | Status |
|-----|-------|--------|
| [0001](0001-modular-source-tree-and-build.md) | Modular source tree with a merge build | Accepted |
| [0002](0002-oop-manager-entity.md) | OOP Manager + Entity, unified coalition handling | Accepted |
| [0003](0003-drop-mist-dependency.md) | Drop the MIST dependency for an in-house utility layer | Accepted |
| [0004](0004-legacy-compatibility-api.md) | Legacy compatibility API for v1 missions | Accepted |
| [0005](0005-rename-repack-to-pack.md) | Rename "repack" to "pack" | Accepted |
| [0006](0006-disabled-tier.md) | Quarantine failing scenarios as `disabled` rather than deleting or leaving them red | Accepted |
| [0006](0006-pluggable-scenes.md) | Pluggable scenes in a separate CTLD_plugins repo | Accepted |
| [0007](0007-design-time-asset-validation.md) | Design-time asset validation over runtime probing | Accepted |
| [0008](0008-userconfig-api-and-aa-injection-in-bootstrap.md) | userConfig API and AA injection relocated to bootstrap | Accepted |
| [0009](0009-external-yaml-authoring-ctld-tools.md) | External YAML authoring for CTLD configuration (ctld-tools) | Accepted |
| [0010](0010-startup-report-two-family-separation.md) | Startup report and two-family output separation | Accepted |
| [0011](0011-complete-yaml-config-and-webapp-tooling.md) | Complete-YAML config model and web-app tooling for ctld-tools | Accepted — supersedes 0008 and 0009 points 2 & 3 |
| [0012](0012-canonical-names-for-custom-beacon-sounds.md) | Canonical file names for custom beacon sounds | Accepted |
| [0013](0013-ci-i18n-dict-guard.md) | CI-enforced i18n dictionary guard, diff-scoped with a translation-only bypass | Accepted |
| [0014](0014-i18n-claude-code-cli-fallback.md) | i18n auto-translate: Claude Code CLI as a local fallback, not a replacement | Accepted |
| [0015](0015-safe-by-default-ambient-menu-refresh.md) | Safe-by-default delay on ambient F10 menu refreshes | Superseded by 0027 |
| [0016](0016-exz-naming-convention.md) | `EXZ_` naming-convention format for auto-discovered extraction zones | Accepted |
| [0017](0017-aiz-naming-convention-tool-only.md) | `AIZ_` partial naming convention stays `ctld-tools`-only | Accepted |
| [0018](0018-ctld-tools-integer-field-type.md) | `ctld-tools` gains a declared `integer` field type | Accepted |
| [0019](0019-parachute-drop-global-gate-inline.md) | `enableParachuteDrop` gates 5 call sites inline, not via `registerMenuSection` | Accepted |
| [0020](0020-auto-discovered-zones-full-name-key.md) | Auto-discovered zones register under their full DCS name; short-name lookup is not preserved | Accepted |
| [0021](0021-anchor-death-detection-event-vs-poll.md) | Anchor-death detection: DCS event for unit/group, poll for static | Accepted |
| [0022](0022-native-carry-detected-from-dcs-on-board-cargo-list.md) | Native carry is detected from the DCS on-board cargo list, not from geometry | Accepted |
| [0023](0023-zones-designated-by-registry-key-everywhere.md) | Zones are designated by their registry key everywhere, including in event payloads | Accepted |
| [0024](0024-native-crates-spawn-at-hull-clearance.md) | Crates requested for a native-cargo aircraft spawn just clear of its hull | Accepted |
| [0025](0025-ctld-actions-apply-to-virtual-carry-only.md) | CTLD's unload, parachute and weight apply to virtual carry only; DCS owns native carry | Accepted |
| [0026](0026-dcs-cargo-ui-loads-are-handed-over-by-fit-parachute.md) | A DCS cargo-UI load is handed over to CTLD by an explicit "Fit parachute" action | Accepted |
| [0027](0027-stable-f10-entries.md) | An F10 entry that did not change is never recreated; every freed id is parked | Accepted — supersedes 0015 |
| [0028](0028-create-the-replacement-before-destroying-the-original.md) | An action that replaces one thing by another creates the new one first, and destroys the old one only if that worked | Accepted |
| [0029](0029-dropped-groups-act-alone-and-the-unpack-guard-is-optional.md) | Dropped groups act on their own by default (v1 parity restored); the unpack guard stays optional | Accepted |
| [0030](0030-animated-troop-parachute-is-delegated-to-parasimnative.md) | The animated troop parachute is delegated to ParaSimNative, which keeps the group's identity; CTLD falls back to its virtual troops parachute | Accepted |
| [0031](0031-immobile-units-are-carried-or-stand-in-during-a-march.md) | During a march CTLD orders, an immobile unit is carried by its servant or walks under a stand-in, and the group is rebuilt where it arrives or stops | Accepted |
