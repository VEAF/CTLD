"""The mission maker's personal AA system template library, and adding templates to a configuration.

FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11. The library is a folder the user chooses, outside any mission: one YAML
file per template (`<name>.yaml`), holding the template exactly as an `aaSystemTemplates` entry of the catalogue plus
a header (`name`, `formatVersion`, `defaultSet`), so it can be copied or edited by hand or by script.

A template added to a configuration (a duplicate, or an import from the library) gets its own crates: each element
keeps its crate weight when no crate of the configuration uses it, else takes the first free weight of its series
(the same integer part, .01 to .99); a full series refuses the whole addition.
"""

from __future__ import annotations

import copy
import json
import math
import shutil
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


# ── library folder ─────────────────────────────────────────────────
def default_folder() -> Path:
    return Path.home() / "Documents" / "CTLD" / "AA templates"


def settings_path() -> Path:
    return Path.home() / ".ctld-tools" / "settings.json"


def folder(settings: Path, default: Path) -> Path:
    try:
        chosen = json.loads(settings.read_text(encoding="utf-8")).get("aaLibrary")
    except (OSError, ValueError):
        chosen = None
    return Path(chosen) if chosen else default


def set_folder(settings: Path, path: Path) -> None:
    try:
        data = json.loads(settings.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        data = {}
    data["aaLibrary"] = str(path)
    settings.parent.mkdir(parents=True, exist_ok=True)
    settings.write_text(json.dumps(data, indent=2), encoding="utf-8")


def move(old: Path, new: Path) -> None:
    """Move every template file of the library from `old` to `new`."""
    new.mkdir(parents=True, exist_ok=True)
    for f in sorted(old.glob("*.yaml")):
        shutil.move(str(f), str(new / f.name))


# ── templates in the library ───────────────────────────────────────
def _file(lib: Path, name: str) -> Path:
    if not name.strip() or any(c in _BAD for c in name):
        raise ValueError(f"not usable as a file name: {name!r}")
    return lib / f"{name}.yaml"


def _write(lib: Path, name: str, template: dict, version: str, default_set: bool) -> None:
    body = {k: v for k, v in copy.deepcopy(template).items() if k not in _HEADER}
    doc = {"name": name, "formatVersion": version, "defaultSet": default_set, **body}
    lib.mkdir(parents=True, exist_ok=True)
    with _file(lib, name).open("w", encoding="utf-8") as fh:
        _yaml().dump(doc, fh)


def ensure(lib: Path, defaults: dict[str, dict], version: str) -> None:
    """Create the library with the shipped templates, all in the default set, the first time only."""
    if lib.exists():
        return
    for name, tpl in defaults.items():
        _write(lib, name, tpl, version, True)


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
        }
    return out


def add(lib: Path, name: str, template: dict, version: str) -> None:
    _file(lib, name)
    _write(lib, name, template, version, False)


def set_default(lib: Path, name: str, on: bool) -> None:
    entry = entries(lib).get(name)
    if entry is None:
        raise KeyError(name)
    _write(lib, name, entry["template"], str(entry["formatVersion"] or ""), on)


def default_set(lib: Path) -> dict[str, dict]:
    return {n: e["template"] for n, e in entries(lib).items() if e["defaultSet"]}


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


def apply_template(cat: Catalog, name: str, template: dict) -> None:
    """Put `template` into the configuration under `name`, creating the crates its elements still lack.

    An element without `noCrate` whose crate weight is missing, or names no crate of the configuration, gets the
    first free weight of the template's series (a new series for a template that has none) and a crate; a template
    with crates and no repair crate gets one. The crates go to the section of the template's other crates, else to
    the first "SAM" section. The crate of an element removed from the template goes too when no other template uses
    it (out of the mixed sets as well), and so does the repair crate of a template left with no crate.
    """
    tpl = _plain(template)
    templates = _plain(cat.get("aaSystemTemplates") or {})
    crates = _plain(cat.get("spawnableCrates") or {})

    def weights_of(t: dict) -> set[float]:
        return {
            round(float(el["crateWeight"]), 2)
            for el in (t or {}).get("elements") or []
            if isinstance(el.get("crateWeight"), (int, float)) and not el.get("noCrate")
        }

    others = set().union(*(weights_of(t) for n, t in templates.items() if n != name)) if templates else set()
    gone = weights_of(templates.get(name) or {}) - weights_of(tpl) - others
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
    for el in elements:
        if el.get("noCrate"):
            continue
        w = el.get("crateWeight")
        if isinstance(w, (int, float)) and round(float(w), 2) in existing:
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
        name, n = wanted, 2
        while name in templates:
            name, n = f"{wanted} ({n})", n + 1
        side = tpl.get("side")
        series = None
        source_repair = None
        for el in tpl.get("elements") or []:
            if el.get("noCrate") or not isinstance(el.get("crateWeight"), (int, float)):
                continue
            old = round(float(el["crateWeight"]), 2)
            series = series or old
            section = _section_for(cat, el.get("unit"), old)
            w = old if old not in taken else _free(old, taken)
            taken.add(w)
            el["crateWeight"] = w
            crate = {"unit": el.get("unit"), "desc": f"{name} - {el.get('desc') or el.get('unit')}", "weight": w}
            crate["cratesRequired"] = 1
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
            section = _section_for(cat, "", source_repair.get("weight") if source_repair else series)
            crates.setdefault(section, []).append(repair)
        templates[name] = tpl
        given.append(name)
    cat.set("aaSystemTemplates", templates)
    cat.set("spawnableCrates", crates)
    return given
