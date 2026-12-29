"""The mission maker's personal AA system template library, and adding templates to a configuration.

FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11, reworked by FEAT-AA-TEMPLATE-LIST. The library is a folder the user
chooses, outside any mission, holding the mission maker's templates only: one YAML file per template (`<name>.yaml`), holding the template exactly as an `aaSystemTemplates` entry of the catalogue plus
a header (`name`, `formatVersion`, `defaultSet`), so it can be copied or edited by hand or by script.

A template added to a configuration (a duplicate, or an import from the library) gets its own crates: each element
keeps its crate weight when no crate of the configuration uses it, else takes the first free weight of its series
(the same integer part, .01 to .99); a full series refuses the whole addition.
"""

from __future__ import annotations

import copy
import json
import math
from pathlib import Path
from typing import Any

from ruamel.yaml import YAML, YAMLError

from ctld_tools.catalog import Catalog

_HEADER = ("name", "formatVersion", "defaultSet")
_BAD = set('<>:"/\\|?*')


def _yaml() -> YAML:
    y = YAML(typ="safe", pure=True)
    y.default_flow_style = False
    y.sort_base_mapping_type_on_output = False  # type: ignore[assignment]
    y.allow_unicode = True
    return y


class SeriesFull(ValueError):
    """No free crate weight left in a series."""


class SetInTheWay(ValueError):
    """A section change would separate the crates of a set the template does not own."""


# ── library folder ─────────────────────────────────────────────────
def default_folder() -> Path:
    return Path.home() / "Documents" / "CTLD" / "AA templates"


def settings_path() -> Path:
    return Path.home() / ".ctld-tools" / "settings.json"


def _settings_data(settings: Path) -> dict[str, Any]:
    try:
        data = json.loads(settings.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def _save_settings(settings: Path, data: dict) -> None:
    settings.parent.mkdir(parents=True, exist_ok=True)
    settings.write_text(json.dumps(data, indent=2), encoding="utf-8")


def folder(settings: Path, default: Path) -> Path:
    chosen = _settings_data(settings).get("aaLibrary")
    return Path(chosen) if chosen else default


def favourites_only(settings: Path) -> bool:
    return _settings_data(settings).get("aaFavouritesOnly") is True


def set_favourites_only(settings: Path, on: bool) -> None:
    _save_settings(settings, {**_settings_data(settings), "aaFavouritesOnly": on})


def set_folder(settings: Path, path: Path) -> None:
    _save_settings(settings, {**_settings_data(settings), "aaLibrary": str(path)})


# ── templates in the library ───────────────────────────────────────
def _file(lib: Path, name: str) -> Path:
    if not name.strip() or any(c in _BAD for c in name):
        raise ValueError(f"not usable as a file name: {name!r}")
    return lib / f"{name}.yaml"


def _write(lib: Path, name: str, template: dict, version: str, default_set: bool, file: Path | None = None) -> None:
    body = {k: v for k, v in copy.deepcopy(template).items() if k not in _HEADER}
    doc = {"name": name, "formatVersion": version, "defaultSet": default_set, **body}
    lib.mkdir(parents=True, exist_ok=True)
    with (file or _file(lib, name)).open("w", encoding="utf-8") as fh:
        _yaml().dump(doc, fh)


def entries(lib: Path) -> dict[str, dict[str, Any]]:
    """name -> {"template": ..., "defaultSet": bool, "formatVersion": ...} for every readable file."""
    out: dict[str, dict[str, Any]] = {}
    for f in sorted(lib.glob("*.yaml")):
        try:
            doc = _yaml().load(f.read_text(encoding="utf-8"))
        except (OSError, YAMLError):
            continue
        if not isinstance(doc, dict) or not isinstance(doc.get("elements"), list):
            continue
        name = str(doc.get("name") or f.stem)
        out[name] = {
            "template": {k: v for k, v in doc.items() if k not in _HEADER},
            "defaultSet": doc.get("defaultSet") is True,
            "formatVersion": doc.get("formatVersion"),
            "file": f,
        }
    return out


def set_default(lib: Path, name: str, on: bool) -> None:
    entry = entries(lib).get(name)
    if entry is None:
        raise KeyError(name)
    _write(lib, name, entry["template"], str(entry["formatVersion"] or ""), on, entry["file"])


def delete(lib: Path, name: str) -> None:
    """Remove the file of one of the mission maker's templates."""
    entry = entries(lib).get(name)
    if entry is None:
        raise KeyError(name)
    entry["file"].unlink()


# ── CTLD templates and mine ────────────────────────────────────────
def same(a: dict, b: dict) -> bool:
    """Whether two templates are one and the same system.

    The tick and the crate weights belong to the mission, not to the template. A crate setting of the editor is
    compared only when both sides carry it.
    """
    a, b = _plain(a), _plain(b)
    for t in (a, b):
        t.pop("active", None)
        for el in t.get("elements") or []:
            el.pop("crateWeight", None)
    for x, y, keys in [(a, b, ("section", "allCrates"))] + [
        (x, y, ("cratesPerSet",)) for x, y in zip(a.get("elements") or [], b.get("elements") or [], strict=False)
    ]:
        for key in keys:
            if key not in x or key not in y:
                x.pop(key, None)
                y.pop(key, None)
    return bool(a == b)


def with_crate_settings(templates: dict, crates: dict) -> dict[str, dict]:
    """The templates with the three crate settings their crates give them, as the editor shows them."""
    out = _plain(templates)
    for name, tpl in out.items():
        own = _own_weights(crates, name, tpl)
        for el in tpl.get("elements") or []:
            w = _weight(el.get("crateWeight"))
            crate = next(
                (c for es in crates.values() for c in es if w is not None and _weight(c.get("weight")) == w), None
            )
            el["cratesPerSet"] = 0 if el.get("noCrate") else int((crate or {}).get("cratesRequired") or 1)
        weights = _element_weights(tpl)
        tpl["section"] = next((s for w in weights if (s := _section_in(crates, w))), "")
        tpl["allCrates"] = not own or any(_is_set_of(c, own) for es in crates.values() for c in es)
    return out


def my_entries(lib: Path, shipped: dict[str, dict]) -> dict[str, dict[str, Any]]:
    """The entries of the folder that are the mission maker's: a plain copy of a CTLD template is not."""
    return {n: e for n, e in entries(lib).items() if n not in shipped or not same(e["template"], shipped[n])}


def shipped_stars(settings: Path, lib: Path, shipped: dict[str, dict]) -> set[str]:
    """The favourite CTLD templates. Until the mission maker clicks a star, a copy left in the folder by an earlier
    version says whether the template was in their default set."""
    chosen = _settings_data(settings).get("aaStars") or {}
    found = entries(lib)
    out = set()
    for name, tpl in shipped.items():
        copy_ = found.get(name)
        was = bool(copy_ and copy_["defaultSet"] and same(copy_["template"], tpl))
        if chosen.get(name, was):
            out.add(name)
    return out


def set_shipped_star(settings: Path, name: str, on: bool) -> None:
    data = _settings_data(settings)
    data["aaStars"] = {**(data.get("aaStars") or {}), name: on}
    _save_settings(settings, data)


def _settings_missing(file: dict, template: dict) -> bool:
    """Whether `template` carries a crate setting the file does not: `same` cannot tell whether it changed."""
    pairs: list[tuple[dict, dict, tuple[str, ...]]] = [(file, template, ("section", "allCrates"))]
    pairs += [
        (a, b, ("cratesPerSet",))
        for a, b in zip(file.get("elements") or [], template.get("elements") or [], strict=False)
    ]
    return any(k in new and k not in old for old, new, keys in pairs for k in keys)


def save(lib: Path, templates: dict[str, dict], shipped: dict[str, dict], version: str, overwrite: bool) -> list[str]:
    """Write the mission maker's templates. Without `overwrite`, a file that would change stops the whole save:
    the names concerned are returned and nothing is written."""
    found = entries(lib)
    mine = {n: t for n, t in templates.items() if n not in shipped or not same(t, shipped[n])}
    folded = [n.casefold() for n in mine]
    if clash := sorted(n for n in mine if folded.count(n.casefold()) > 1):
        raise ValueError(f"names that differ only by their capitals share one file: {', '.join(clash)}")
    writes: list[tuple[str, Path]] = []
    conflicts = []
    for name, tpl in sorted(mine.items()):
        entry = found.get(name)
        target = entry["file"] if entry else _file(lib, name)
        if entry and same(entry["template"], tpl) and not _settings_missing(entry["template"], tpl):
            continue
        # A file that is there but is not read as this template (another name inside, unreadable, another case of
        # letters) is in the way just the same.
        if target.exists():
            conflicts.append(name)
        writes.append((name, target))
    if conflicts and not overwrite:
        return conflicts
    for name, target in writes:
        body = {k: v for k, v in mine[name].items() if k != "active"}
        _write(lib, name, body, version, found.get(name, {}).get("defaultSet", False), target)
    return []


# ── adding templates to a configuration ────────────────────────────
def _plain(v: Any) -> Any:
    return json.loads(json.dumps(v, default=str))


def _taken(cat: Catalog) -> set[float]:
    taken: set[float] = set()
    for entries_ in (cat.get("spawnableCrates") or {}).values():
        for c in entries_ or []:
            if isinstance(c.get("weight"), (int, float)) and not isinstance(c.get("weight"), bool):
                taken.add(round(float(c["weight"]), 2))
    for tpl in (cat.get("aaSystemTemplates") or {}).values():
        for el in (tpl or {}).get("elements") or []:
            if isinstance(el.get("crateWeight"), (int, float)):
                taken.add(round(float(el["crateWeight"]), 2))
    return taken


def _free(series: float, taken: set[float]) -> float:
    base = math.floor(series)
    for k in range(1, 100):
        w = round(base + k / 100, 2)
        if w not in taken:
            return w
    raise SeriesFull(f"no free crate weight left between {base}.01 and {base}.99")


def _section_for(cat: Catalog, unit: str, weight: float | None) -> str:
    sections = cat.get("spawnableCrates") or {}
    for key in ("weight", "unit"):
        for name, entries_ in sections.items():
            for c in entries_ or []:
                if (key == "weight" and weight is not None and c.get("weight") == weight) or (
                    key == "unit" and c.get("unit") == unit
                ):
                    return name
    return next((n for n in sections if "SAM" in n), next(iter(sections), "SAM"))


def _section_in(crates: Any, weight: float) -> str | None:
    for name, entries_ in (crates or {}).items():
        for c in entries_ or []:
            w = c.get("weight")
            if isinstance(w, (int, float)) and round(float(w), 2) == weight:
                return name
    return None


def _crate_weights(cat: Catalog) -> set[float]:
    return _weights_of_crates(cat.get("spawnableCrates") or {})


def _weights_of_crates(crates: Any) -> set[float]:
    out: set[float] = set()
    for entries_ in (crates or {}).values():
        for c in entries_ or []:
            if isinstance(c.get("weight"), (int, float)) and not isinstance(c.get("weight"), bool):
                out.add(round(float(c["weight"]), 2))
    return out


def _new_series(taken: set[float]) -> float:
    """A whole series no crate uses yet: the first integer above the AA series of the configuration."""
    top = max((math.floor(w) for w in taken if w >= 1000), default=1003)
    return float(top + 1)


# ── crate settings of the editor (FEAT-AA-TEMPLATE-CRATES) ─────────
# A template handed to `apply_template` or `add_to_catalog` may carry three settings that are written to the crates,
# never to `aaSystemTemplates`: `cratesPerSet` per element (0 = no crate), `section` and `allCrates` per template.
def _settings(tpl: dict) -> tuple[str | None, bool | None, dict[int, int]]:
    """Take the settings off `tpl`; a count of 0 becomes the element's no-crate flag."""
    section = str(tpl.pop("section", "") or "").strip() or None
    all_crates = tpl.pop("allCrates", None)
    counts: dict[int, int] = {}
    for i, el in enumerate(tpl.get("elements") or []):
        n = el.pop("cratesPerSet", None)
        if n is None:
            continue
        counts[i] = max(0, int(n))
        if counts[i] == 0:
            el["noCrate"] = True
        else:
            el.pop("noCrate", None)
    return section, all_crates, counts


def _weight(v: Any) -> float | None:
    return round(float(v), 2) if isinstance(v, (int, float)) and not isinstance(v, bool) else None


def _element_weights(tpl: dict) -> list[float]:
    out = []
    for el in (tpl or {}).get("elements") or []:
        w = _weight(el.get("crateWeight"))
        if w is not None and not el.get("noCrate"):
            out.append(w)
    return out


def _own_weights(crates: dict, name: str, tpl: dict) -> set[float]:
    """The crates of a template: those its elements name, and its repair crate."""
    out = set(_element_weights(tpl))
    for entries_ in crates.values():
        for c in entries_ or []:
            w = _weight(c.get("weight"))
            if c.get("_repairFor") == name and w is not None:
                out.add(w)
    return out


def _is_set_of(c: dict, own: set[float]) -> bool:
    """A set entry made only of these crates."""
    members = c.get("mixedSet")
    return isinstance(members, list) and bool(members) and all(_weight(m) in own for m in members)


def _set_counts(crates: dict, tpl: dict, counts: dict[int, int]) -> None:
    for i, el in enumerate(tpl.get("elements") or []):
        if not counts.get(i):
            continue
        for entries_ in crates.values():
            for c in entries_:
                if _weight(c.get("weight")) == _weight(el.get("crateWeight")):
                    c["cratesRequired"] = counts[i]


def _move(crates: dict, name: str, tpl: dict, section: str) -> None:
    own = _own_weights(crates, name, tpl)
    # A set only works in the section of its crates: one that mixes these with others would break.
    for other, entries_ in crates.items():
        if other == section:
            continue
        here = own & {_weight(c.get("weight")) for c in entries_}
        for c in entries_:
            members = c.get("mixedSet")
            if isinstance(members, list) and not _is_set_of(c, own):
                if any(_weight(m) in here for m in members):
                    raise SetInTheWay(
                        f'the set "{c.get("desc")}" mixes crates of {name} with others: change or remove it first'
                    )
    target = crates.setdefault(section, [])
    for other, entries_ in crates.items():
        if other == section:
            continue
        mine = [c for c in entries_ if _weight(c.get("weight")) in own or _is_set_of(c, own)]
        target.extend(mine)
        crates[other] = [c for c in entries_ if c not in mine]


def _offer_all(crates: dict, name: str, tpl: dict, offered: bool, section: str) -> None:
    """Keep one entry holding one complete set of the template, or none."""
    own = _own_weights(crates, name, tpl)
    per_set = {_weight(c.get("weight")): int(c.get("cratesRequired") or 1) for es in crates.values() for c in es}
    standard = [w for w in _element_weights(tpl) for _ in range(per_set.get(w, 1))]
    kept = None
    for key, entries_ in crates.items():
        out = []
        for c in entries_:
            if _is_set_of(c, own):
                if not offered or not standard or kept is not None:
                    continue
                c["mixedSet"] = list(standard)
                kept = c
            out.append(c)
        crates[key] = out
    if offered and standard and kept is None:
        entry: dict[str, Any] = {"desc": f"{name} - All crates"}
        if tpl.get("side") is not None:
            entry["side"] = tpl["side"]
        entry["mixedSet"] = list(standard)
        crates.setdefault(section, []).append(entry)


def _optional_crate(templates: dict, entries_: list, name: str, el: dict, side: Any) -> dict | None:
    """The crate of the element's unit that no template names, for the first template that has that unit at 0."""
    unit = el.get("unit")
    having = [n for n, t in templates.items() if any(x.get("unit") == unit for x in (t or {}).get("elements") or [])]
    if not having or having[0] != name:
        return None
    if not any(x.get("unit") == unit and x.get("noCrate") for x in templates[name]["elements"]):
        return None
    claimed = {w for t in templates.values() for w in _element_weights(t)}
    return next(
        (
            c
            for c in entries_
            if c.get("unit") == unit and c.get("side") == side and _weight(c.get("weight")) not in claimed | {None}
        ),
        None,
    )


def _shipped_optional(shipped: Catalog | None) -> dict[float | None, int]:
    """weight -> cratesRequired of the shipped crates that no shipped template element names (e.g. the HAWK PCP)."""
    if shipped is None:
        return {}
    templates = _plain(shipped.get("aaSystemTemplates") or {})
    named = {w for t in templates.values() for w in _element_weights(t)}
    return {
        _weight(c["weight"]): int(c.get("cratesRequired") or 1)
        for es in _plain(shipped.get("spawnableCrates") or {}).values()
        for c in es
        if c.get("unit") and _weight(c.get("weight")) not in named | {None}
    }


def delete_template(cat: Catalog, name: str) -> None:
    """Remove a template with its crates, its repair crate and the set entries that held them."""
    templates = _plain(cat.get("aaSystemTemplates") or {})
    crates = _plain(cat.get("spawnableCrates") or {})
    tpl = templates.pop(name)
    others = {w for t in templates.values() for w in _element_weights(t)}
    gone = _own_weights(crates, name, tpl) - others
    for section, entries_ in list(crates.items()):
        kept = []
        for c in entries_:
            if _weight(c.get("weight")) in gone:
                continue
            if isinstance(c.get("mixedSet"), list):
                c["mixedSet"] = [m for m in c["mixedSet"] if _weight(m) not in gone]
                if not c["mixedSet"]:
                    continue
            kept.append(c)
        crates[section] = kept
    cat.set("aaSystemTemplates", templates)
    cat.set("spawnableCrates", crates)


def _drop_foreign_weights(tpl: dict, before: dict, crates: dict) -> None:
    """A template from a file or another mission may name a weight that is something else's crate here: leave it out,
    so that the element gets its own. What the configuration's template already held stays."""
    held = {(el.get("unit"), _weight(el.get("crateWeight"))) for el in before.get("elements") or []}
    all_crates = [c for es in crates.values() for c in es]
    for el in tpl.get("elements") or []:
        w = _weight(el.get("crateWeight"))
        there = [c for c in all_crates if w is not None and _weight(c.get("weight")) == w]
        if there and (el.get("unit"), w) not in held and not any(c.get("unit") == el.get("unit") for c in there):
            del el["crateWeight"]


def apply_template(cat: Catalog, name: str, template: dict, shipped: Catalog | None = None) -> None:
    """Put `template` into the configuration under `name`, creating the crates its elements still lack.

    An element without `noCrate` whose crate weight is missing, or names no crate of the configuration, gets the
    first free weight of the template's series (a new series for a template that has none) and a crate; a template
    with crates and no repair crate gets one. The crates go to the section of the template's other crates, else to
    the first "SAM" section. The crate of an element removed from the template goes too when no other template uses
    it (out of the mixed sets as well), and so does the repair crate of a template left with no crate.
    """
    tpl = _plain(template)
    wanted_section, all_crates, counts = _settings(tpl)
    templates = _plain(cat.get("aaSystemTemplates") or {})
    crates = _plain(cat.get("spawnableCrates") or {})
    _drop_foreign_weights(tpl, templates.get(name) or {}, crates)

    def weights_of(t: dict) -> set[float]:
        return {
            round(float(el["crateWeight"]), 2)
            for el in (t or {}).get("elements") or []
            if isinstance(el.get("crateWeight"), (int, float)) and not el.get("noCrate")
        }

    others = set().union(*(weights_of(t) for n, t in templates.items() if n != name)) if templates else set()
    gone = weights_of(templates.get(name) or {}) - weights_of(tpl) - others
    # A shipped optional crate an element had taken is given back, not deleted: it only leaves the template's sets.
    optional = _shipped_optional(shipped)
    given_back = gone & set(optional)
    gone -= given_back
    if given_back:
        own = _own_weights(crates, name, templates[name])
        for entries_ in crates.values():
            for c in entries_:
                if _is_set_of(c, own):
                    c["mixedSet"] = [m for m in c["mixedSet"] if _weight(m) not in given_back]
                if _weight(c.get("weight")) in given_back:
                    c["cratesRequired"] = optional[_weight(c.get("weight"))]
        for el in tpl.get("elements") or []:
            if el.get("noCrate") and _weight(el.get("crateWeight")) in given_back:
                del el["crateWeight"]
    if gone:
        for section, entries_ in list(crates.items()):
            kept = []
            for c in entries_:
                w = c.get("weight")
                if isinstance(w, (int, float)) and round(float(w), 2) in gone:
                    continue
                if isinstance(c.get("mixedSet"), list):
                    c["mixedSet"] = [m for m in c["mixedSet"] if round(float(m), 2) not in gone]
                    if not c["mixedSet"]:
                        continue
                kept.append(c)
            crates[section] = kept
        for el in tpl.get("elements") or []:
            if el.get("noCrate") and _weight(el.get("crateWeight")) in gone:
                del el["crateWeight"]
    # Read from the local copies: the configuration changes only at the end, once nothing can fail (review).
    existing = _weights_of_crates(crates)
    taken = (
        existing | set().union(*(weights_of(t) for n, t in templates.items() if n != name)) if templates else existing
    )
    taken = set(taken)
    side = tpl.get("side")
    elements = tpl.get("elements") or []
    known = [
        round(float(el["crateWeight"]), 2)
        for el in elements
        if isinstance(el.get("crateWeight"), (int, float)) and round(float(el["crateWeight"]), 2) in existing
    ]
    series = known[0] if known else None
    section = _section_in(crates, series) if series is not None else None
    if section is None or series is None:
        section = next((n for n in crates if "SAM" in n), next(iter(crates), "SAM"))
    for i, el in enumerate(elements):
        if el.get("noCrate"):
            continue
        w = el.get("crateWeight")
        if isinstance(w, (int, float)) and round(float(w), 2) in existing:
            continue
        # A shipped element going from 0 to n takes its optional crate (e.g. the HAWK PCP) when there is one.
        free = (
            _optional_crate(templates, [c for es in crates.values() for c in es], name, el, side)
            if counts.get(i)
            else None
        )
        if free is not None:
            el["crateWeight"] = free["weight"]
            continue
        if series is None:
            series = _new_series(taken)
        w = _free(series, taken)
        taken.add(w)
        el["crateWeight"] = w
        crate = {"unit": el.get("unit"), "desc": el.get("desc") or el.get("unit"), "weight": w, "cratesRequired": 1}
        if side is not None:
            crate["side"] = side
        crates.setdefault(section, []).append(crate)
    if series is None and not any(not el.get("noCrate") for el in elements):
        for section in crates:
            crates[section] = [c for c in crates[section] if c.get("_repairFor") != name]
    has_repair = any(c.get("_repairFor") == name for entries_ in crates.values() for c in entries_)
    if series is not None and not has_repair:
        w = _free(series, taken)
        repair = {"desc": f"{name} Repair", "weight": w, "cratesRequired": 1}
        if side is not None:
            repair["side"] = side
        repair["_repairFor"] = name
        crates.setdefault(section, []).append(repair)
    _set_counts(crates, tpl, counts)
    if wanted_section:
        _move(crates, name, tpl, wanted_section)
    if all_crates is not None:
        _offer_all(crates, name, tpl, bool(all_crates), wanted_section or section)
    templates[name] = tpl
    cat.set("aaSystemTemplates", templates)
    cat.set("spawnableCrates", crates)


def add_to_catalog(cat: Catalog, incoming: dict[str, dict]) -> list[str]:
    """Add each template with its own crates; return the names given. All or nothing: a full series changes nothing."""
    templates = _plain(cat.get("aaSystemTemplates") or {})
    crates = _plain(cat.get("spawnableCrates") or {})
    taken = _taken(cat)
    given: list[str] = []
    for wanted, tpl in incoming.items():
        tpl = _plain(tpl)
        wanted_section, all_crates, counts = _settings(tpl)
        name, n = wanted, 2
        while name in templates:
            name, n = f"{wanted} ({n})", n + 1
        side = tpl.get("side")
        series = None
        source_repair = None
        section = wanted_section
        for i, el in enumerate(tpl.get("elements") or []):
            old = _weight(el.get("crateWeight"))
            if el.get("noCrate") or (old is None and not counts.get(i)):
                continue
            if section is None:
                section = _section_for(cat, el.get("unit"), old)
            if old is None:
                old = _free(series or _new_series(taken), taken)
            series = series or old
            w = old if old not in taken else _free(old, taken)
            taken.add(w)
            el["crateWeight"] = w
            crate = {"unit": el.get("unit"), "desc": f"{name} - {el.get('desc') or el.get('unit')}", "weight": w}
            crate["cratesRequired"] = counts.get(i) or 1
            if side is not None:
                crate["side"] = side
            crates.setdefault(section, []).append(crate)
        if series is not None:
            for entries_ in crates.values():
                for c in entries_:
                    if c.get("_repairFor") == wanted:
                        source_repair = c
            w = _free(series, taken)
            taken.add(w)
            repair = {"desc": f"{name} Repair", "weight": w, "cratesRequired": 1}
            if side is not None:
                repair["side"] = side
            repair["_repairFor"] = name
            repair_section = wanted_section or _section_for(
                cat, "", source_repair.get("weight") if source_repair else series
            )
            crates.setdefault(repair_section, []).append(repair)
            _offer_all(crates, name, tpl, all_crates is not False, section or repair_section)
        templates[name] = tpl
        given.append(name)
    cat.set("aaSystemTemplates", templates)
    cat.set("spawnableCrates", crates)
    return given
