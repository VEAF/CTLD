"""The single-user, in-memory editing session.

Holds the currently-open catalogue plus lazily-loaded default catalogue + schema. One
process = one MM = one session (ADR 0011: no DB, ephemeral).
"""

from __future__ import annotations

import json
import logging
from pathlib import Path

from ctld_tools import resources
from ctld_tools.catalog import Catalog
from ctld_tools.completion import Addition, complete
from ctld_tools.schema import Schema


class Session:
    def __init__(self) -> None:
        self._catalog: Catalog | None = None
        self._path: Path | None = None
        self._schema: Schema | None = None
        self._default: Catalog | None = None
        # Set when the open configuration came out of a mission, so an install can go back to it.
        self._mission_path: Path | None = None
        # "file" (this tool's install, or a .yaml) or "inline" (a mission installed by rc1–rc3).
        self._config_shape: str = "file"
        # The bytes of each customised beacon sound, keyed by setting name. Filled either from the
        # disk (the MM just picked a file) or from the archive (they just opened a mission that
        # carries one) — one notion, two sources. Keeping a *path* instead would rot: the file
        # moves, the drive is unplugged, the configuration is reopened on another machine; and a
        # mission has no path to offer at all.
        self._sounds: dict[str, bytes] = {}
        # What the last `load_path` added to the configuration it opened (config completion).
        self._completion: list[Addition] = []
        # True while the open configuration holds changes that no file has.
        self.dirty = False

    # ── loaded catalogue ───────────────────────────────────────────
    @property
    def catalog(self) -> Catalog:
        if self._catalog is None:
            raise LookupError("no catalogue loaded")
        return self._catalog

    @property
    def path(self) -> Path | None:
        return self._path

    @property
    def mission_path(self) -> Path | None:
        """The `.miz` the open configuration was read from, if any."""
        return self._mission_path

    @property
    def completion(self) -> list[Addition]:
        """The scalar parameters the last opened configuration lacked, now added with their defaults."""
        return list(self._completion)

    @property
    def config_shape(self) -> str:
        """How the open configuration was stored: `"file"` or `"inline"`."""
        return self._config_shape

    def load_path(self, path: str | Path) -> None:
        """Open a configuration — a `.yaml`, or the one inside a `.miz`.

        A mission is where a Mission Maker's configuration actually lives once installed, so opening
        one has to work: otherwise last month's mission can only be reconfigured from scratch. Both
        storage shapes are read (see `install.read_config`), and `mission_path` remembers which
        mission it came from so the next install defaults to it.

        A mission also carries its **sounds**, so a customised one is recovered here — that is what
        makes an installed mission reconfigurable months later, on another machine, with the
        original file long gone. A `.yaml` cannot carry one (a binary has no place in the
        configuration document), so opening one leaves the sounds empty and validation asks for the
        file before the next install.
        """
        path = Path(path)
        self._sounds = {}
        if path.suffix.lower() == ".miz":
            from ctld_tools.install import read_config, read_sounds_from_miz

            found = read_config(path)
            if found is None:
                raise ValueError(f"no CTLD configuration in {path.name}")
            self._catalog = Catalog.loads(found.yaml)
            self._completion = complete(self._catalog, self.default_catalog(), resources.list_since())
            self._path = None
            self._mission_path = path
            self._config_shape = found.shape
            self._sounds = read_sounds_from_miz(path, self._catalog)
            self.dirty = bool(self._completion)
            return
        self._catalog = Catalog.load(path)
        self._completion = complete(self._catalog, self.default_catalog(), resources.list_since())
        self._path = path
        self._mission_path = None
        self._config_shape = "file"
        self.dirty = bool(self._completion)

    def set_mission_path(self, path: str | Path) -> None:
        """Track `path` as the mission to scan for zones, loading no configuration from it.

        A second way to set `mission_path` (see `load_path`), for a mission that has never had a
        CTLD configuration installed — `load_path` rejects exactly that case, since it also has to
        find a configuration to open. `mission_path` keeps its single meaning either way.
        """
        self._mission_path = Path(path)

    def load_text(self, text: str) -> None:
        self._catalog = Catalog.loads(text)
        self._completion = []
        self._path = None
        self._sounds = {}
        self.dirty = False

    def load_default(self) -> None:
        path = resources.default_catalog_path()
        self._catalog = Catalog.load(path)
        self._completion = []
        self._path = path
        self._sounds = {}
        self._apply_aa_default_set()
        self.dirty = False

    def _apply_aa_default_set(self) -> None:
        """A new configuration with the mission maker's AA templates (FEAT-AA-TEMPLATE-LIST).

        Mine always wins: one of my templates named like a CTLD one takes its place, favourite or not. The favourites
        decide what is ticked: with none, the CTLD systems stay ticked and my other templates are not added; otherwise
        a system that is no favourite is made inactive (gone from the mission, its crates kept for a later change of
        mind), and my favourites under their own name are added with their crates.
        """
        from ctld_tools import aa_library

        lib = aa_library.folder(aa_library.settings_path(), aa_library.default_folder())
        cat = self.catalog
        templates = json.loads(json.dumps(cat.get("aaSystemTemplates") or {}))
        shipped = aa_library.with_crate_settings(templates, json.loads(json.dumps(cat.get("spawnableCrates") or {})))
        entries = aa_library.my_entries(lib, shipped)
        favourites = {n for n, e in entries.items() if e["defaultSet"]}
        ticked = favourites | aa_library.shipped_stars(aa_library.settings_path(), lib, shipped)

        def active(name: str) -> bool:
            return not ticked or name in ticked

        for name in templates:
            if not active(name):
                templates[name]["active"] = False
        cat.set("aaSystemTemplates", templates)
        # Mine replacing a CTLD one gets the crates it lacks (review, 2026-12-27).
        for name in templates:
            if name in entries:
                # A file that cannot be applied (edited by hand) leaves the CTLD template: it must not stop the tool.
                try:
                    aa_library.apply_template(cat, name, {**entries[name]["template"], "active": active(name)})
                except (ValueError, TypeError, KeyError, AttributeError):
                    logging.getLogger(__name__).warning("AA template %s of the folder could not be applied", name)
        for name in sorted(favourites - set(templates)):
            try:
                aa_library.add_to_catalog(cat, {name: {**entries[name]["template"], "active": True}})
            except (ValueError, TypeError, KeyError, AttributeError):
                logging.getLogger(__name__).warning("AA template %s of the folder could not be added", name)

    # ── custom beacon sounds ───────────────────────────────────────
    def set_sound(self, setting: str, data: bytes) -> None:
        """Hold the bytes of a customised sound for `setting`."""
        self._sounds[setting] = data

    def sound(self, setting: str) -> bytes | None:
        """The bytes held for `setting`, or None when it uses the bundled sound."""
        return self._sounds.get(setting)

    def drop_sound(self, setting: str) -> None:
        self._sounds.pop(setting, None)

    def sounds(self) -> dict[str, bytes]:
        """Every customised sound currently held, keyed by setting name."""
        return dict(self._sounds)

    # ── reference data (lazy, cached) ──────────────────────────────
    @property
    def schema(self) -> Schema:
        if self._schema is None:
            self._schema = Schema.load(resources.schema_path())
        return self._schema

    def default_catalog(self) -> Catalog:
        if self._default is None:
            self._default = Catalog.load(resources.default_catalog_path())
        return self._default

    def reset(self) -> None:
        """Drop all state (used between tests)."""
        self._catalog = None
        self._path = None
        self._schema = None
        self._default = None
        self._mission_path = None
        self._config_shape = "file"
        self._sounds = {}
        self._completion = []


session = Session()
