"""Validate a complete config catalogue (the ADR-0011 model, not a diff).

Checks the whole `Catalog`:
  - every crate `unit` is a known DCS type (datamine ∪ `modTypes`),
  - every DCS type name in a type-list setting is known, same set,
  - crate `weight`s are globally unique (the weight is the crate lookup key),
  - every AA `mixedSet` weight resolves to a crate in its section (the invariant the
    runtime injection loop used to guarantee — now static data),
  - settings with a schema `choices` enum hold an allowed value,
  - a troop template's `dropOrder` is a known drop order (or an alias CTLD still reads),
  - every *parameter* is present (ADR 0011 Addendum 1) — see `_validate_completeness`,
  - with a mission known, no mod type is used that the mission does not require — see
    `_validate_mod_requirements`.

**The known-type set is resolved once, in `validate()`, and every type-aware rule gets the same
one.** It is the datamine set (or whatever the caller injects) union the catalogue's `modTypes`,
because that setting exists for exactly this: a modded type is unknown to the datamine by
definition, and the schema promises that declaring it there stops validation rejecting it.

Narrower than the Lua lint, knowingly: `CTLDTypeCollector.collect()` excuses `modTypes` **∪ every
scene model's** `modTypes`, and this tool never sees the scene models. It does not matter, because a
scene's crates are injected at runtime by `_injectSceneCrate` and never appear in the YAML — the
shipped catalogue validates clean, which is the evidence. Should scene crates ever be authored into
a config, this is the assumption that breaks.

Produces `Finding`s (errors block export; warnings do not), each an i18n key + params.
"""

from __future__ import annotations

from collections.abc import Collection
from dataclasses import dataclass, field
from typing import Any

from ctld_tools.catalog import Catalog
from ctld_tools.datamine import known_dcs_types
from ctld_tools.i18n import t
from ctld_tools.mission_mods import MissionMods
from ctld_tools.schema import Schema

ERROR = "error"
WARNING = "warning"


@dataclass
class Finding:
    """A validation finding as an i18n key + params; `.message` is translated on access."""

    severity: str
    where: str
    key: str
    params: dict = field(default_factory=dict)
    #: The setting the web app should name and jump to, when `key` is not it; "" for none.
    setting: str | None = None

    @property
    def message(self) -> str:
        return t(self.key, **self.params)

    def __str__(self) -> str:
        return f"[{self.severity}] {self.where}: {self.message}"


def _iter_crates(catalog: Catalog):
    """Yield (section_name, entry) for every spawnableCrates entry."""
    sections = catalog.get("spawnableCrates") or {}
    for section_name, entries in sections.items():
        for entry in entries or []:
            yield section_name, entry


def duplicate_weights(catalog: Catalog) -> list[tuple[Any, str, str]]:
    """Every crate weight used twice, as (weight, first crate, second crate) (FEAT-AA-SYSTEM-TEMPLATES ticket 04).

    A crate is told from the others by its weight alone, so two crates sharing one would build the wrong thing.
    Covers the spawnable crates and the crate weights of the AA system templates (two templates naming the same
    crate). Fat Cow crates are left out: their weight is their real mass and the engine moves a taken one to a free
    slot.
    """
    seen: dict[Any, str] = {}
    dups: list[tuple[Any, str, str]] = []

    def note(weight: Any, name: str) -> None:
        if weight is None or isinstance(weight, bool):
            return
        if weight in seen:
            dups.append((weight, seen[weight], name))
        else:
            seen[weight] = name

    for section, entry in _iter_crates(catalog):
        note(entry.get("weight"), f"spawnableCrates.{section}[{entry.get('desc', entry.get('weight'))}]")
    aa_seen: dict[Any, str] = {}
    for name, tpl in (catalog.get("aaSystemTemplates") or {}).items():
        for el in (tpl or {}).get("elements") or []:
            w = el.get("crateWeight")
            where = f"aaSystemTemplates.{name}[{el.get('desc', el.get('unit'))}]"
            if w is None:
                continue
            if w in aa_seen:
                dups.append((w, aa_seen[w], where))
            else:
                aa_seen[w] = where
    return dups


def _validate_aa_units(catalog: Catalog, out: list[Finding]) -> None:
    """An AA template holds each DCS type once: the engine keys a template's parts by type."""
    for name, tpl in (catalog.get("aaSystemTemplates") or {}).items():
        seen: set[Any] = set()
        for el in (tpl or {}).get("elements") or []:
            unit = el.get("unit")
            if unit in seen:
                out.append(Finding(ERROR, f"aaSystemTemplates.{name}", "validate.aa.duplicate_unit", {"unit": unit}))
            seen.add(unit)
        elements = (tpl or {}).get("elements") or []
        if elements and all(el.get("noCrate") for el in elements):
            out.append(Finding(ERROR, f"aaSystemTemplates.{name}", "validate.aa.no_crate_at_all", {"name": name}))


def _validate_crates(catalog: Catalog, types: set[str], out: list[Finding]) -> None:
    weights: dict[Any, str] = {}  # weight -> first crate holding it (uniqueness)
    section_weights: dict[str, set] = {}  # section -> {weights present}

    for section, entry in _iter_crates(catalog):
        section_weights.setdefault(section, set())
        weight = entry.get("weight")
        unit = entry.get("unit")
        where = f"spawnableCrates.{section}[{entry.get('desc', weight)}]"

        # A weighted crate: known unit + unique weight.
        if weight is not None:
            if weight in weights:
                params = {"weight": weight, "other": weights[weight]}
                out.append(Finding(ERROR, where, "validate.crate.weight_collision", params))
            weights[weight] = where
            section_weights[section].add(weight)
            # Repair crates (_repairFor) and mixedSets have no unit; only real crates do.
            if unit is not None and unit not in types:
                out.append(Finding(ERROR, where, "validate.crate.unknown_unit", {"unit": unit}))

    # mixedSet consistency: every referenced weight exists in the same section.
    for section, entry in _iter_crates(catalog):
        mixed = entry.get("mixedSet")
        if not mixed:
            continue
        where = f"spawnableCrates.{section}[{entry.get('desc', 'mixedSet')}]"
        for w in mixed:
            if w not in section_weights.get(section, set()):
                out.append(Finding(ERROR, where, "validate.mixedset.dangling_weight", {"weight": w}))


# Settings holding a plain list of DCS type names, checked against the datamine. Unlike a
# crate `unit`, a name here is never spawned — it is matched against `getTypeName()` at init,
# so a typo produces no error at all, just a zone that never appears. This check is the only
# thing that catches it (the busted type lint is lenient by design and does not fail).
_TYPE_LIST_SETTINGS = ("logisticUnitTypes", "troopZoneShipTypes")


def _validate_type_lists(catalog: Catalog, types: set[str], out: list[Finding]) -> None:
    for key in _TYPE_LIST_SETTINGS:
        for name in catalog.get(key) or []:
            if name not in types:
                out.append(
                    Finding(ERROR, f"settings.{key}", "validate.type_list.unknown_type", {"name": key, "type": name})
                )


def _iter_config_types(catalog: Catalog):
    """Yield (setting path, type name) for the DCS types a configuration names outside the crates.

    REFACTOR-REMOVE-ASSET-CHECK-COMPANION: the same places the engine's `CTLDTypeCollector` reads
    from a mission's configuration — troop templates' custom roles, the AI zones' vehicle types,
    each aircraft's loadable vehicles. (AA system parts and the object registry are fixed in the
    engine, not in a configuration: the CI type lint checks them.)
    """
    for tmpl in catalog.get("loadableGroups") or []:
        if not isinstance(tmpl, dict) or not isinstance(tmpl.get("componentTypes"), dict):
            continue
        for role, by_coalition in tmpl["componentTypes"].items():
            if isinstance(by_coalition, dict):  # { 1: red type, 2: blue type }
                names = list(by_coalition.values())
            elif isinstance(by_coalition, list):  # [red type, blue type]
                names = by_coalition
            else:
                names = [by_coalition]
            for name in names:
                if isinstance(name, str):
                    yield f"loadableGroups[{tmpl.get('name')}].componentTypes.{role}", name
    for zone in _iter_ai_zones(catalog):
        if isinstance(zone, dict):
            for name in zone.get("vehicleTypes") or []:
                if isinstance(name, str):
                    yield f"aiZones[{zone.get('dcsZoneName')}].vehicleTypes", name
    for type_name, caps in (catalog.get("capabilitiesByType") or {}).items():
        if isinstance(caps, dict):
            for field_name in ("loadableVehiclesRED", "loadableVehiclesBLUE"):
                for name in caps.get(field_name) or []:
                    if isinstance(name, str):
                        yield f"capabilitiesByType[{type_name}].{field_name}", name


def _validate_config_types(catalog: Catalog, types: set[str], out: list[Finding]) -> None:
    for setting, name in _iter_config_types(catalog):
        if name not in types:
            out.append(
                Finding(
                    ERROR, f"settings.{setting}", "validate.config_type.unknown", {"setting": setting, "type": name}
                )
            )


def _validate_vehicle_stock_keys(catalog: Catalog, types: set[str], out: list[Finding]) -> None:
    """A `vehicleStock` key names a DCS type, an AA system (the `_repairFor` of its repair crates) or a scene.

    ctld-tools does not know the scenes (they live in the engine and its plugins), so a key it cannot
    place is a warning — likely a typo, possibly a scene — never a blocking error.
    """
    aa_systems = {
        e["_repairFor"]
        for _, e in _iter_crates(catalog)
        if isinstance(e, dict) and isinstance(e.get("_repairFor"), str)
    }
    # FEAT-AA-SYSTEM-TEMPLATES ticket 12: an inactive AA template is gone from the mission.
    inactive = {
        name
        for name, tpl in (catalog.get("aaSystemTemplates") or {}).items()
        if isinstance(tpl, dict) and tpl.get("active") is False
    }
    for zone in _iter_ai_zones(catalog):
        if not isinstance(zone, dict) or not isinstance(zone.get("vehicleStock"), dict):
            continue
        for key in zone["vehicleStock"]:
            if key in inactive:
                where = f"aiZones[{zone.get('dcsZoneName')}].vehicleStock"
                params = {"name": zone.get("dcsZoneName"), "key": key}
                out.append(Finding(WARNING, where, "validate.aizone.vehicle_stock_inactive", params))
                continue
            if key == "All" or key in types or key in aa_systems:
                continue
            where = f"aiZones[{zone.get('dcsZoneName')}].vehicleStock"
            out.append(
                Finding(
                    WARNING,
                    where,
                    "validate.aizone.vehicle_stock_unknown",
                    {"name": zone.get("dcsZoneName"), "key": key},
                )
            )


def _validate_choices(catalog: Catalog, schema: Schema, out: list[Finding]) -> None:
    for key in catalog.keys():
        choices = schema.choices(key)
        if not choices:
            continue
        value = catalog.get(key)
        if value is not None and value not in choices:
            out.append(
                Finding(
                    ERROR,
                    f"settings.{key}",
                    "validate.setting.bad_choice",
                    {"name": key, "value": value, "choices": ", ".join(map(str, choices))},
                )
            )


# FEAT-TROOP-DROP-ORDER: a troop template's drop order. The old template task names are aliases CTLD still reads.
_DROP_ORDERS = ("zoneThenEnemyThenWander", "zoneOnly", "enemyOnly")
_DROP_ORDER_ALIASES = ("gotoNearestWPZ", "AttackNearestEnemyOnLos")


def _validate_drop_orders(catalog: Catalog, out: list[Finding]) -> None:
    """An unknown `dropOrder` on a troop template: CTLD warns and applies the default, so a `WARNING`."""
    for entry in catalog.get("loadableGroups") or []:
        if not isinstance(entry, dict):
            continue
        value = entry.get("dropOrder")
        if value is None or value in _DROP_ORDERS or value in _DROP_ORDER_ALIASES:
            continue
        out.append(
            Finding(
                WARNING,
                f"loadableGroups[{entry.get('name', '?')}]",
                "validate.field.bad_drop_order",
                {"value": value, "choices": ", ".join(_DROP_ORDERS)},
            )
        )


def _validate_completeness(catalog: Catalog, default: Catalog, out: list[Finding]) -> None:
    """Every *parameter* must be present; a missing *list* is an intentional removal.

    ADR 0011 Addendum 1 splits the config in two tiers. A **parameter** — a key whose default
    value is a scalar — cannot be "removed": the engine needs a value to compute with, so an
    omission is an incomplete document. It survives at runtime (the engine falls back to the
    default and says so on screen) but it is not something to bless, so it blocks export. A
    **list** keeps ADR 0011 point 1: omitting it, or one of its elements, is deliberate.

    Keyed off the **default catalogue**, never the schema. `i18n_lang` is schema-declared but
    deliberately absent from the catalogue (see the comment in `CTLD_config_schema.yaml`), so a
    schema-driven rule would demand it and fail every valid config. The engine's tier rule reads
    the same document for the same reason, so the two layers cannot disagree.
    """
    for key in default.keys():
        value = default.get(key)
        if isinstance(value, (dict, list)):
            continue
        if not catalog.has(key):
            out.append(Finding(ERROR, f"settings.{key}", "validate.parameter.missing", {"name": key}))


def _validate_custom_sounds(catalog: Catalog, available: Collection[str], out: list[Finding]) -> None:
    """A customised beacon sound the install could not produce blocks the export.

    `available` is the set of settings whose bytes the caller can write — held in the session
    (chosen from disk, or recovered from the mission that was opened) or already sitting in the
    target mission under the same name. Anything else means the archive would get a configuration
    pointing at a file nobody wrote: silent beacons, discovered in flight, with nothing on screen
    to explain them. That is the failure `FIX-INSTALL-SOUND-ORPHANS` and `FEAT-ONE-CLICK-INSTALL`
    spent two lots removing, so it is an error rather than a line in the report.
    """
    from ctld_tools import resources

    for setting, spec in resources.SOUND_SETTINGS.items():
        if catalog.get(setting) != spec["custom"]:
            continue
        if setting in available:
            continue
        out.append(
            Finding(
                ERROR,
                f"settings.{setting}",
                "validate.sound.missing",
                {"name": setting, "file": spec["custom"]},
            )
        )


def _iter_ai_zones(catalog: Catalog):
    """Yield every `aiZones` entry."""
    yield from catalog.get("aiZones") or []


def _effective_cargo_type(entry: dict) -> str:
    """The `cargoType` the engine actually uses — an invalid or missing value falls back to `"T"`,
    the same way the engine's own validation does (see `docs/mission-maker/zones.md`)."""
    raw = entry.get("cargoType")
    return raw if raw in ("T", "V", "TV") else "T"


def _validate_ai_zones(catalog: Catalog, out: list[Finding]) -> None:
    """The two stock fields fail very differently when absent (`FIX-CTLD-TOOLS-AIZ-STOCK-GAP`):

    - no `troopStock` on a troop-cargo pickup zone silently disables troop pickup there entirely —
      no fallback exists (`CTLD_core.lua`: "troopStock=nil → pickup disabled for this zone"). Both
      zone-creation paths in the editor default it now, so this mostly catches a hand-edited or
      otherwise-bypassed configuration — still worth a real warning.
    - no `vehicleStock` on a vehicle-cargo pickup zone is a legitimate, working mode instead — the
      engine falls back to whatever DCS vehicle is physically placed in the zone. This finding is
      informational (explaining which mode is active), not a "something's wrong" warning, even
      though this validator has no severity below `WARNING`.
    """
    for entry in _iter_ai_zones(catalog):
        axis = entry.get("aaAxis")
        if axis is not None and not (
            isinstance(axis, (int, float)) and not isinstance(axis, bool) and 0 <= axis <= 360
        ):
            # FEAT-AA-SYSTEM-TEMPLATES: the engine ignores it and keeps the transport's heading.
            dzn = entry.get("dcsZoneName", "?")
            params = {"name": dzn, "value": axis}
            out.append(Finding(WARNING, f"aiZones[{dzn}]", "validate.aizone.aa_axis_invalid", params))
        if entry.get("isPickup") is not True:
            continue
        dzn = entry.get("dcsZoneName", "?")
        where = f"aiZones[{dzn}]"
        cargo = _effective_cargo_type(entry)
        if "T" in cargo and not entry.get("troopStock"):
            out.append(Finding(WARNING, where, "validate.aizone.troop_stock_missing", {"name": dzn}))
        if "V" in cargo and not entry.get("vehicleStock"):
            out.append(Finding(WARNING, where, "validate.aizone.vehicle_stock_absent", {"name": dzn}))


# Table fields the editor now types `'integer'` (FIX-CTLD-TOOLS-INTEGER-FIELDS ticket 02) —
# mirrored here from `web/src/lib/tables.ts`'s `TROOP_FIELDS`/`AIRCRAFT_NUMS`, since the schema
# itself has no notion of these bespoke tables' per-field types (see ticket 01's ADR: scalar
# settings are schema-declared, these are compile-time-known field lists instead).
_INTEGER_TABLE_FIELDS = {
    "loadableGroups": ("inf", "mg", "at", "aa", "mortar", "jtac"),
    "capabilitiesByType": ("maxCratesOnboard", "maxTroopsOnboard", "maxWholeVehiclesOnboard"),
}


def _has_fraction(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool) and float(value) != int(value)


def _validate_integer_fields(catalog: Catalog, schema: Schema, out: list[Finding]) -> None:
    """A whole-number-only field carrying a fractional value (FIX-CTLD-TOOLS-INTEGER-FIELDS,
    closing GitHub issue #157) — the editor itself now prevents this going forward (tickets 01/02),
    so this only fires for a value that bypassed it: a hand-edited YAML, or a catalogue/config
    predating the fix. `WARNING`, not `ERROR`: a fractional count doesn't structurally break an
    export the way a missing zone does.
    """
    for key in catalog.keys():
        if schema.value_type(key) != "integer":
            continue
        value = catalog.get(key)
        if _has_fraction(value):
            out.append(
                Finding(WARNING, f"settings.{key}", "validate.setting.not_integer", {"name": key, "value": value})
            )

    for entry in catalog.get("loadableGroups") or []:
        name = entry.get("name", "?")
        for field_name in _INTEGER_TABLE_FIELDS["loadableGroups"]:
            value = entry.get(field_name)
            if _has_fraction(value):
                out.append(
                    Finding(
                        WARNING,
                        f"loadableGroups[{name}]",
                        "validate.field.not_integer",
                        {"field": field_name, "value": value},
                    )
                )

    for type_name, entry in (catalog.get("capabilitiesByType") or {}).items():
        for field_name in _INTEGER_TABLE_FIELDS["capabilitiesByType"]:
            value = entry.get(field_name)
            if _has_fraction(value):
                out.append(
                    Finding(
                        WARNING,
                        f"capabilitiesByType[{type_name}]",
                        "validate.field.not_integer",
                        {"field": field_name, "value": value},
                    )
                )

    for section, entry in _iter_crates(catalog):
        value = entry.get("cratesRequired")
        if _has_fraction(value):
            where = f"spawnableCrates.{section}[{entry.get('desc', '?')}]"
            out.append(
                Finding(WARNING, where, "validate.field.not_integer", {"field": "cratesRequired", "value": value})
            )

    for entry in _iter_ai_zones(catalog):
        dzn = entry.get("dcsZoneName", "?")
        for stock_field in ("troopStock", "vehicleStock"):
            stock = entry.get(stock_field)
            if not isinstance(stock, dict):
                continue
            for stock_name, value in stock.items():
                if _has_fraction(value):
                    out.append(
                        Finding(
                            WARNING,
                            f"aiZones[{dzn}]",
                            "validate.field.not_integer",
                            {"field": f"{stock_field}.{stock_name}", "value": value},
                        )
                    )


_CRATE_SPAWN_SECTORS = ("side", "rear", "front")


def _is_number(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _validate_crate_spawn_plans(catalog: Catalog, out: list[Finding]) -> None:
    """Where an aircraft's crates spawn (FEAT-NATIVE-CRATE-SPAWN-NEAR, ADR 0024): a known sector and a
    non-negative number, and the two together. A zero distance is what the editor writes for an empty
    number, so it counts as undeclared and is not reported on its own."""
    for type_name, entry in (catalog.get("capabilitiesByType") or {}).items():
        where = f"capabilitiesByType[{type_name}]"
        sector = entry.get("crateSpawnSector")
        distance = entry.get("crateSpawnDistance")
        usable = True
        if sector not in (None, "") and sector not in _CRATE_SPAWN_SECTORS:
            usable = False
            out.append(
                Finding(
                    ERROR,
                    where,
                    "validate.capability.bad_sector",
                    {"type": type_name, "value": sector, "choices": ", ".join(_CRATE_SPAWN_SECTORS)},
                )
            )
        if distance is not None and (not _is_number(distance) or distance < 0):
            usable = False
            out.append(
                Finding(ERROR, where, "validate.capability.bad_distance", {"type": type_name, "value": distance})
            )
        if not usable:
            continue
        has_sector = sector not in (None, "")
        has_distance = _is_number(distance) and distance > 0
        if has_sector != has_distance:
            out.append(Finding(WARNING, where, "validate.capability.spawn_pair_incomplete", {"type": type_name}))


def _iter_used_types(catalog: Catalog):
    """Yield every DCS type name the configuration spawns or matches.

    Not the keys of `capabilitiesByType`: the shipped catalogue names mod aircraft there, and a player's slot is
    a placed unit, which the Mission Editor already counts.
    """
    for _, entry in _iter_crates(catalog):
        yield entry.get("unit")
    for key in _TYPE_LIST_SETTINGS:
        yield from catalog.get(key) or []
    for _, name in _iter_config_types(catalog):
        yield name
    for zone in _iter_ai_zones(catalog):
        if isinstance(zone, dict) and isinstance(zone.get("vehicleStock"), dict):
            yield from zone["vehicleStock"]


def _validate_mod_requirements(catalog: Catalog, stock: set[str], mission: MissionMods, out: list[Finding]) -> None:
    """A mod type in use that the mission neither places nor lists (FEAT-CTLD-TOOLS-MOD-REQUIREMENT).

    Players without the mod would join and not see the object. No type-to-mod table: placing one object of the
    type makes the Mission Editor list its mod, whatever identifier it declares. A script's types are reported
    together and covered by any one of them — one plugin, one mod.
    """
    covered = mission.placed | mission.required
    declared = {name for name in catalog.get("modTypes") or [] if isinstance(name, str)} - stock
    used = {name for name in _iter_used_types(catalog) if isinstance(name, str)}
    for name in sorted((used & declared) - covered):
        out.append(
            Finding(WARNING, "settings.modTypes", "validate.mod.not_required", {"type": name}, setting="modTypes")
        )
    # A script loaded twice is one thing to fix, and the web app keys its lists on the finding's text.
    for script, types in dict.fromkeys(mission.scripts):
        mods = [name for name in types if name not in stock]
        if mods and covered.isdisjoint(mods):
            params = {"script": script, "types": ", ".join(mods)}
            out.append(Finding(WARNING, script, "validate.mod.script_not_required", params, setting=""))


def validate(
    catalog: Catalog,
    schema: Schema,
    types: Collection[str] | None = None,
    default: Catalog | None = None,
    sounds_available: Collection[str] | None = None,
    mission: MissionMods | None = None,
) -> list[Finding]:
    """Return findings for a complete catalogue against the DCS types + the schema.

    `default` is the reference catalogue the completeness check compares against; injected
    like `types` so this stays a pure function. When omitted the check is skipped.

    The known-type set is the datamine (or the injected `types`) **union the catalogue's
    `modTypes`**, resolved here so every type-aware rule judges by the same standard — see the
    module docstring for why the union belongs at this level and not inside each rule.
    """
    stock: set[str] = set(known_dcs_types()) if types is None else set(types)
    resolved = set(stock)
    resolved |= {t for t in (catalog.get("modTypes") or []) if isinstance(t, str)}
    out: list[Finding] = []
    _validate_crates(catalog, resolved, out)
    _validate_aa_units(catalog, out)
    _validate_type_lists(catalog, resolved, out)
    _validate_config_types(catalog, resolved, out)
    _validate_vehicle_stock_keys(catalog, resolved, out)
    _validate_choices(catalog, schema, out)
    _validate_drop_orders(catalog, out)
    _validate_ai_zones(catalog, out)
    _validate_integer_fields(catalog, schema, out)
    _validate_crate_spawn_plans(catalog, out)
    if default is not None:
        _validate_completeness(catalog, default, out)
    if sounds_available is not None:
        _validate_custom_sounds(catalog, sounds_available, out)
    if mission is not None:
        _validate_mod_requirements(catalog, stock, mission, out)
    return out


def has_errors(findings: list[Finding]) -> bool:
    return any(f.severity == ERROR for f in findings)
