"""What a mission says about mods: what it places, what it requires, what its scripts declare (read only).

FEAT-CTLD-TOOLS-MOD-REQUIREMENT. The Mission Editor works out `requiredModules` from the objects placed in the
mission, so an object created by a script never adds its mod — and an entry written by hand is erased at the next
save, which is why nothing here writes the list. `validate` compares this reading with the mod types in use.

A CTLD plugin is not installed by ctld-tools: it is a script the Mission Maker loads with a trigger, so the mod
types it needs are read out of the `modTypes = { ... }` lists of the scripts the mission itself carries.
"""

from __future__ import annotations

import re
import zipfile
from dataclasses import dataclass
from pathlib import Path

from ctld_tools.install import L10N, MAP_RESOURCE
from ctld_tools.miz import read_mission
from ctld_tools.vendor import luadata

_BLOCK_COMMENT = re.compile(r"--\[(=*)\[.*?\]\1\]", re.DOTALL)
_LINE_COMMENT = re.compile(r"--[^\n]*")
_MOD_TYPES = re.compile(r"\bmodTypes\s*=\s*\{([^{}]*)\}")
_QUOTED = re.compile(r"\"([^\"]*)\"|'([^']*)'")


@dataclass(frozen=True)
class MissionMods:
    """The mod-related content of one mission."""

    placed: frozenset[str]  #: the type of every object placed in the mission
    required: frozenset[str]  #: the entries of `requiredModules`
    scripts: tuple[tuple[str, tuple[str, ...]], ...]  #: (script name, its declared types), declaring scripts only


# Reading a mission parses its whole Lua table, and validation runs after every edit: keep the last reading of each
# file until it changes on disk.
_cache: dict[Path, tuple[tuple[int, int], MissionMods]] = {}


def scan_mission(miz_path: str | Path) -> MissionMods | None:
    """The mod-related content of `miz_path`, or None when the mission cannot be read."""
    path = Path(miz_path)
    try:
        stat = path.stat()
        stamp = (stat.st_mtime_ns, stat.st_size)
        cached = _cache.get(path)
        if cached and cached[0] == stamp:
            return cached[1]
        found = _scan(path)
    except (OSError, KeyError, ValueError, zipfile.BadZipFile):
        return None
    _cache[path] = (stamp, found)
    return found


def _values(table: object) -> list:
    """The values of a Lua table, which luadata renders as a list or a dict depending on its keys."""
    if isinstance(table, dict):
        return list(table.values())
    return table if isinstance(table, list) else []


def _placed_types(node: object) -> set[str]:
    """The `type` of every unit below `node` (coalition → country → category → group → units)."""
    found: set[str] = set()
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "units":
                found.update(
                    u["type"] for u in _values(value) if isinstance(u, dict) and isinstance(u.get("type"), str)
                )
            else:
                found |= _placed_types(value)
    elif isinstance(node, list):
        for value in node:
            found |= _placed_types(value)
    return found


def _declared_types(script: str) -> tuple[str, ...]:
    """The types listed by the `modTypes = { ... }` of a script, commented lines ignored, in order."""
    code = _LINE_COMMENT.sub("", _BLOCK_COMMENT.sub("", script))
    names: dict[str, None] = {}
    for listing in _MOD_TYPES.findall(code):
        for double, single in _QUOTED.findall(listing):
            names[double or single] = None
    return tuple(names)


def _scripts(path: Path, mission: dict) -> list[tuple[str, str]]:
    """(name, text) of every script a trigger of the mission loads: DO SCRIPT and DO SCRIPT FILE."""
    out: list[tuple[str, str]] = []
    with zipfile.ZipFile(path) as z:
        members = set(z.namelist())
        resource_map = luadata.unserialize(z.read(MAP_RESOURCE).decode("utf-8")) if MAP_RESOURCE in members else {}
        resource_map = resource_map if isinstance(resource_map, dict) else {}
        for rule in _values(mission.get("trigrules")):
            if not isinstance(rule, dict):
                continue
            for action in _values(rule.get("actions")):
                if not isinstance(action, dict):
                    continue
                if action.get("predicate") == "a_do_script":
                    out.append((str(rule.get("comment") or "DO SCRIPT"), str(action.get("text") or "")))
                elif action.get("predicate") == "a_do_script_file":
                    name = str(resource_map.get(action.get("file"), ""))
                    if f"{L10N}/{name}" in members:
                        out.append((name, z.read(f"{L10N}/{name}").decode("utf-8", errors="replace")))
    return out


def _scan(path: Path) -> MissionMods:
    mission = read_mission(path)
    required = mission.get("requiredModules")
    entries = [*required, *required.values()] if isinstance(required, dict) else _values(required)
    declaring = tuple((name, types) for name, text in _scripts(path, mission) if (types := _declared_types(text)))
    return MissionMods(
        placed=frozenset(_placed_types(mission.get("coalition"))),
        required=frozenset(str(entry) for entry in entries),
        scripts=declaring,
    )
