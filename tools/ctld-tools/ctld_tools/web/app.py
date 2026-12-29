"""FastAPI app — thin endpoints wrapping the ctld-tools core.

Load / read / edit / save a complete catalogue, validate it, and diff its version against the
current default. No business logic: each route delegates to the lot-2 library.
"""

from __future__ import annotations

import zipfile
from pathlib import Path
from typing import Any

from fastapi import FastAPI, HTTPException
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.middleware.trustedhost import TrustedHostMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse

from ctld_tools import resources
from ctld_tools.catalog import Catalog
from ctld_tools.mission_mods import MissionMods, scan_mission
from ctld_tools.validate import duplicate_weights, has_errors, validate
from ctld_tools.versiongap import version_gap
from ctld_tools.web.state import session

# The API's version is CTLD's — one source of truth (ctld.VERSION), never a literal here.
app = FastAPI(title="ctld-tools", version=resources.ctld_version())

app.add_middleware(TrustedHostMiddleware, allowed_hosts=["127.0.0.1", "localhost"])


class _RunHeader(BaseHTTPMiddleware):
    """Checks the run's header on `/api/` calls, when the launcher has set one."""

    async def dispatch(self, request: Request, call_next):
        token = getattr(request.app.state, "api_token", None)
        path = request.url.path
        if token is not None and path.startswith("/api/") and path != "/api/health":
            if request.headers.get("X-CTLD-Token") != token:
                return JSONResponse({"detail": "missing or wrong X-CTLD-Token"}, status_code=403)
        return await call_next(request)


app.add_middleware(_RunHeader)

# The calls that change the open configuration: the server remembers it is unsaved, so a reloaded page still knows.
_EDIT_ROUTES = ("/api/catalog/setting", "/api/catalog/entry-field", "/api/sounds/", "/api/aa/")


class _TrackEdits(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        response = await call_next(request)
        edit = request.method != "GET" and request.url.path.startswith(_EDIT_ROUTES)
        if edit and response.status_code < 300:
            session.dirty = True
        return response


app.add_middleware(_TrackEdits)

# The web UI's slice of the i18n catalog (`tui.*` belongs to the retired TUI).
_WEB_PREFIX = "web."


# ── request bodies ─────────────────────────────────────────────────
class DeleteTemplateRequest(BaseModel):
    name: str


class LoadRequest(BaseModel):
    path: str | None = None
    text: str | None = None


class SettingRequest(BaseModel):
    key: str
    value: Any = None
    section: str = "advanced"


class SaveRequest(BaseModel):
    path: str


class LibraryFolderRequest(BaseModel):
    path: str


class LibraryDeleteRequest(BaseModel):
    name: str


class LibraryFilterRequest(BaseModel):
    favouritesOnly: bool


class LibrarySaveRequest(BaseModel):
    templates: dict[str, dict[str, Any]]
    overwrite: bool = False


class LibraryDefaultRequest(BaseModel):
    name: str
    on: bool
    shipped: bool = False


class ApplyTemplateRequest(BaseModel):
    name: str
    template: dict[str, Any]


class AddTemplatesRequest(BaseModel):
    templates: dict[str, dict[str, Any]]


class InjectRequest(BaseModel):
    miz: str
    #: Write just the configuration, skipping the engine and beacon sounds — for a mission whose
    #: engine already loads some other way (see `install.install`'s own `configuration_only`).
    configOnly: bool = False


# ── helpers ────────────────────────────────────────────────────────
def _plain(v: Any) -> Any:
    """Coerce ruamel round-trip types (dict/list/scalar subclasses) to plain JSON types."""
    if isinstance(v, dict):
        return {k: _plain(x) for k, x in v.items()}
    if isinstance(v, (list, tuple)):
        return [_plain(x) for x in v]
    if isinstance(v, bool):
        return v
    if isinstance(v, str):
        return str(v)
    if isinstance(v, int):
        return int(v)
    if isinstance(v, float):
        return float(v)
    return v


def _settable_but_uncatalogued() -> dict[str, Any]:
    """Settings the schema declares with a default that the **engine catalogue** does not carry.

    Exactly one today, `i18n_lang`: the engine reads it through `ctld.gs("i18n_lang")` with a
    fallback, so setting it works — but it is deliberately absent from the catalogue, and the app
    lists *catalogue* keys. The TUI listed schema keys and offered it; the web app lost it in the
    move. Surfaced here rather than added to the catalogue, which would make it a **parameter**
    under ADR 0011 Addendum 1: the completeness rule would then demand it of every snapshot, and
    every configuration written for rc1–rc3 would report a missing setting at mission start.

    Keyed off the **default** catalogue, never the open one, for two reasons: it is a property of the
    engine rather than of the document being edited, and `/api/defaults` must answer before anything
    is loaded — the UI fetches it while booting.
    """
    reference = session.default_catalog()
    schema = session.schema
    out: dict[str, Any] = {}
    for key in schema.keys():
        if reference.has(key):
            continue
        default = schema.default(key)
        if default is not None:
            out[key] = default
    return out


def _stamp_version(cat: Catalog) -> None:
    """Write the tool's catalogue version into `cat`, so the next opening knows what it is current with."""
    version = session.default_catalog().get("configVersion")
    if version is not None:
        cat.stamp_version(str(version))


def _snapshot() -> dict[str, Any]:
    cat = session.catalog
    # Offer the uncatalogued settings the open document has not set yet; once the Mission Maker sets
    # one it lives in their catalogue, and adding it here again would list it twice.
    extra = {k: v for k, v in _settable_but_uncatalogued().items() if not cat.has(k)}
    values = {k: _plain(cat.get(k)) for k in cat.keys()}
    values.update(extra)
    return {
        "path": str(session.path) if session.path else None,
        "keys": [*cat.keys(), *extra],
        "values": values,
        "dirty": session.dirty,
        "fromDefaults": session.path == resources.default_catalog_path(),
    }


# ── routes ─────────────────────────────────────────────────────────
@app.get("/api/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/api/version")
def get_version() -> dict[str, str]:
    """The CTLD version this build belongs to, the catalogue version it carries, and the documentation version.

    `docs` is resolved here rather than in the frontend so the rule — a pre-release points at `dev`,
    a stable at itself — exists once, next to the version it derives from.
    """
    catalogue = session.default_catalog().get("configVersion")
    return {
        "ctld": resources.ctld_version(),
        "docs": resources.docs_version(),
        "catalogue": "" if catalogue is None else str(catalogue),
    }


@app.get("/api/i18n")
def get_i18n(lang: str | None = None) -> dict[str, Any]:
    """The web UI's translated strings (the `web.*` catalog keys) for `lang`.

    The frontend owns the active language (the user can switch it); this returns the catalog for
    whichever one it asks for, defaulting to the language resolved from the OS locale.
    """
    from ctld_tools import i18n

    requested = (lang or i18n.current_language()).strip().lower()[:2]
    with i18n.language(requested):
        strings = {key: i18n.t(key) for key in i18n.catalog_keys(prefix=_WEB_PREFIX)}
    return {"lang": requested, "available": i18n.available_languages(), "strings": strings}


@app.get("/api/schema")
def get_schema(lang: str | None = None) -> dict[str, Any]:
    """Authoring metadata for the frontend: families + per-key group/standard/choices/description.

    Descriptions, family labels and field headings follow `lang` (the schema stores them bilingually),
    so switching language in the UI translates the settings themselves, not just the chrome.
    """
    from ctld_tools import i18n

    language = (lang or i18n.current_language()).strip().lower()[:2]
    schema = session.schema
    keys = {
        k: {
            "group": schema.group(k),
            "standard": schema.standard(k),
            "choices": schema.choices(k),
            "editor": schema.editor(k),
            "hidden": schema.hidden(k),
            "label": schema.label(k, language),
            "unit": schema.unit(k),
            "type": schema.value_type(k),
            "description": schema.description(k, language) or schema.description(k),
        }
        for k in schema.keys()
    }

    # A table field carries its help text and, when the value set is closed, its `choices`.
    # The vocabulary lives in the schema so a Mission Maker editing the YAML by hand reads the
    # same list the app offers — a literal in a Svelte component would help neither them nor a
    # reviewer checking the UI against the engine.
    # A value of a closed set can also carry its own label and description (`choiceMeta`), and the field the
    # value an absent entry means (`default`) — FEAT-TROOP-DROP-ORDER.
    def _per_choice(meta: dict | None, part: str) -> dict | None:
        per = (meta or {}).get("choiceMeta")
        if not isinstance(per, dict):
            return None
        return {
            choice: (m.get(part) or {}).get(language) or (m.get(part) or {}).get("en")
            for choice, m in per.items()
            if isinstance(m, dict)
        }

    tables = {
        table: {
            field: {
                "tip": (meta or {}).get(language) or (meta or {}).get("en"),
                "choices": (meta or {}).get("choices"),
                "choiceLabels": _per_choice(meta, "label"),
                "choiceTips": _per_choice(meta, "description"),
                "default": (meta or {}).get("default"),
            }
            for field, meta in fields.items()
        }
        for table, fields in schema.table_fields().items()
    }
    families = {
        family: {
            "label": schema.family_label(family, language),
            "description": schema.family_description(family, language),
            "order": schema.family_order(family),
        }
        for family in schema.family_meta()
    }
    from ctld_tools.web.zones import ZONE_FIELD_SCHEMAS

    return {
        "families": schema.families(),
        "familyMeta": families,
        "keys": keys,
        "tableFields": tables,
        "zoneFields": ZONE_FIELD_SCHEMAS,
    }


@app.get("/api/defaults")
def get_defaults() -> dict[str, Any]:
    """The CTLD default values, flat.

    Lets the UI mark a setting as changed from the default and offer a one-click reset — editing is
    otherwise a one-way door, which makes a non-technical MM afraid to touch anything.

    Includes the schema-declared defaults of settings the catalogue does not carry (see
    `_settable_but_uncatalogued`): without them the UI compares a value against nothing and marks the
    setting permanently modified.
    """
    cat = session.default_catalog()
    values = {k: _plain(cat.get(k)) for k in cat.keys()}
    values.update(_settable_but_uncatalogued())
    return {"values": values}


@app.get("/api/dcs-types")
def dcs_types() -> dict[str, Any]:
    """The datamine DCS type-name set, plus how each type must be spawned.

    `spawnAs` resolves the authoring convenience `AIR` to the `AIRPLANE` or `HELICOPTER` the
    engine hands DCS. It is computed here rather than in the frontend so the datamine-category
    mapping exists once, in Python, next to the data it reads.
    """
    from ctld_tools.datamine import aa_roles, display_names, known_dcs_types, spawn_category

    types = sorted(known_dcs_types())
    return {
        "types": types,
        "spawnAs": {name: spawn_category(name) for name in types},
        "aaRoles": aa_roles(),
        "displayNames": display_names(),
    }


@app.post("/api/catalog/load")
def load_catalog(req: LoadRequest) -> dict[str, Any]:
    if req.text is not None:
        try:
            session.load_text(req.text)
        except Exception as exc:  # malformed YAML
            raise HTTPException(status_code=422, detail=f"malformed YAML: {exc}") from exc
    elif req.path is not None:
        try:
            session.load_path(req.path)
        except FileNotFoundError as exc:
            raise HTTPException(status_code=404, detail=f"file not found: {req.path}") from exc
        except Exception as exc:
            raise HTTPException(status_code=422, detail=f"could not load: {exc}") from exc
    else:
        raise HTTPException(status_code=400, detail="provide 'path' or 'text'")
    # What config completion added to the configuration just opened, so the UI can say so (and offer to undo).
    added = [
        {"key": a.key, "value": _plain(a.value), "section": a.section, "container": a.container, "entry": a.entry}
        for a in session.completion
    ]
    return {**_snapshot(), "completion": added}


@app.post("/api/catalog/load-default")
def load_default() -> dict[str, Any]:
    session.load_default()
    return _snapshot()


@app.get("/api/catalog")
def get_catalog() -> dict[str, Any]:
    try:
        return _snapshot()
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc


@app.get("/api/catalog/yaml")
def get_catalog_yaml() -> dict[str, str]:
    try:
        return {"yaml": session.catalog.dumps()}
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc


@app.put("/api/catalog/setting")
def put_setting(req: SettingRequest) -> dict[str, Any]:
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    if cat.has(req.key):
        cat.set(req.key, req.value)
    else:
        # A setting the schema marks `standard:` is Mission-Maker-facing, so it belongs in
        # mm_facing — the sections are a readability split, and putting `i18n_lang` under
        # `advanced` would file the interface language with the internals.
        section = req.section
        if section == "advanced" and session.schema.standard(req.key):
            section = "mm_facing"
        try:
            cat.add_setting(req.key, req.value, section=section)
        except ValueError as exc:  # bad section
            raise HTTPException(status_code=400, detail=str(exc)) from exc
    return {"key": req.key, "value": _plain(cat.get(req.key))}


@app.delete("/api/catalog/setting/{key}")
def delete_setting(key: str) -> dict[str, Any]:
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    try:
        cat.remove(key)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"unknown key: {key}") from exc
    return {"removed": key}


@app.delete("/api/catalog/entry-field")
def delete_entry_field(container: str, entry: str, field: str) -> dict[str, Any]:
    """Remove one field of one list entry (undo of a completed field)."""
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    try:
        cat.remove_entry_field(container, entry, field)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"no such entry field: {container}/{entry}/{field}") from exc
    return {"removed": {"container": container, "entry": entry, "field": field}}


@app.post("/api/catalog/save")
def save_catalog(req: SaveRequest) -> dict[str, str]:
    try:
        # Two crates sharing a weight would build the wrong thing: refuse, naming both (FEAT-AA-SYSTEM-TEMPLATES).
        dups = duplicate_weights(session.catalog)
        if dups:
            detail = "; ".join(f"crate weight {w} is used by {a} and by {b}" for w, a, b in dups)
            raise HTTPException(status_code=422, detail=f"not saved: {detail}")
        _stamp_version(session.catalog)
        session.catalog.save(req.path)
        session.dirty = False
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    return {"saved": req.path}


@app.get("/api/validate")
def run_validate() -> dict[str, Any]:
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    findings = validate(
        cat,
        session.schema,
        default=session.default_catalog(),
        sounds_available=_sounds_available(session.mission_path),
        mission=_mission_mods(session.mission_path),
    )
    return {
        "hasErrors": has_errors(findings),
        "findings": [
            {
                "severity": f.severity,
                "where": f.where,
                "key": f.key if f.setting is None else f.setting,
                "message": f.message,
            }
            for f in findings
        ],
    }


def _mission_mods(path: str | Path | None) -> MissionMods | None:
    """What the mission says about mods, or None without a readable mission."""
    return None if path is None else scan_mission(path)


def _sounds_available(target: str | Path | None = None) -> set[str]:
    """Which beacon sounds an install could actually write right now.

    A customised sound is writable when the session holds its bytes — picked from disk, or read out
    of the mission that was opened — **or** when the target mission already carries a file of that
    name. The second case is the Mission Maker reinstalling over the same mission, or one who put
    the file there through the Mission Editor: nothing is missing, so nothing should be reported.
    """
    from ctld_tools.install import L10N, custom_sound_name

    cat = session.catalog
    out = set(session.sounds())
    if target is None:
        return out
    path = Path(target)
    if not path.is_file():
        return out
    try:
        with zipfile.ZipFile(path) as z:
            members = set(z.namelist())
    except (zipfile.BadZipFile, OSError):
        return out
    for setting in resources.SOUND_SETTINGS:
        name = custom_sound_name(cat, setting)
        if name and f"{L10N}/{name}" in members:
            out.add(setting)
    return out


def _target_sounds(target: str | Path, catalog: Any) -> dict[str, bytes]:
    """Customised sounds the target mission already carries, so a reinstall can rewrite them."""
    from ctld_tools.install import read_sounds_from_miz

    path = Path(target)
    if not path.is_file():
        return {}
    try:
        return read_sounds_from_miz(path, catalog)
    except (zipfile.BadZipFile, OSError):
        return {}


def _sound_state() -> list[dict[str, Any]]:
    """What the UI needs to render the two pickers: source, name, size, availability."""
    cat = session.catalog
    state: list[dict[str, Any]] = []
    for setting, spec in resources.SOUND_SETTINGS.items():
        value = cat.get(setting)
        custom = value == spec["custom"]
        held = session.sound(setting)
        state.append(
            {
                "setting": setting,
                "custom": custom,
                "file": value,
                "originalName": cat.get(spec["label"]) if custom else None,
                "size": len(held) if held is not None else None,
                "available": (not custom) or setting in _sounds_available(session.mission_path),
            }
        )
    return state


@app.get("/api/sounds")
def get_sounds() -> dict[str, Any]:
    try:
        session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    return {"sounds": _sound_state()}


@app.post("/api/sounds/{setting}/custom")
def choose_sound(setting: str) -> dict[str, Any]:
    """Pick a beacon sound from disk: read it now, keep the bytes, point the setting at them.

    The bytes are read **here**, not at install time, so the choice survives the file being moved,
    the drive being unplugged, or the configuration being carried to another machine — the whole
    point of ADR 0012's model.
    """
    spec = resources.SOUND_SETTINGS.get(setting)
    if spec is None:
        raise HTTPException(status_code=404, detail=f"not a beacon sound setting: {setting}")
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc

    from ctld_tools.web import dialogs

    chosen = dialogs.pick_sound()
    if not chosen:
        return {"cancelled": True}
    path = Path(chosen)
    data = path.read_bytes()
    if not resources.is_ogg(data):
        raise HTTPException(
            status_code=422,
            detail=f"{path.name} is not an Ogg file (no OggS signature) — DCS would play nothing",
        )

    session.set_sound(setting, data)
    cat.set(setting, spec["custom"])
    if cat.has(spec["label"]):
        cat.set(spec["label"], path.name)
    else:
        cat.add_setting(spec["label"], path.name)
    return {"setting": setting, "file": spec["custom"], "originalName": path.name, "size": len(data)}


@app.post("/api/sounds/{setting}/default")
def reset_sound(setting: str) -> dict[str, Any]:
    """Go back to the bundled sound: drop the bytes, the reserved name and the label."""
    spec = resources.SOUND_SETTINGS.get(setting)
    if spec is None:
        raise HTTPException(status_code=404, detail=f"not a beacon sound setting: {setting}")
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc

    session.drop_sound(setting)
    cat.set(setting, spec["default"])
    if cat.has(spec["label"]):
        cat.remove(spec["label"])
    return {"setting": setting, "file": spec["default"]}


@app.get("/api/dialog/{kind}")
def dialog(kind: str) -> dict[str, str | None]:
    """Open a native OS file dialog (open / save / miz) and return the chosen path (or null)."""
    from ctld_tools.web import dialogs

    picker = {"open": dialogs.open_config, "save": dialogs.save_config, "miz": dialogs.pick_miz}.get(kind)
    if picker is None:
        raise HTTPException(status_code=404, detail=f"unknown dialog: {kind}")
    return {"path": picker()}


@app.post("/api/mission/select")
def select_mission() -> dict[str, str | None]:
    """Open the native `.miz` picker and track the choice for zone scanning.

    A second entry point for `session.mission_path` (see `Session.set_mission_path`), distinct from
    `load_path`'s use of the same field: it never requires the target to already carry a CTLD
    configuration, since the point here is to scan a mission — even a dev mission that has never
    been through `ctld-tools install` — for its real zone names.
    """
    from ctld_tools.web import dialogs

    chosen = dialogs.pick_miz()
    if not chosen:
        return {"path": None}
    session.set_mission_path(chosen)
    return {"path": chosen}


@app.get("/api/mission/zones")
def mission_zones() -> dict[str, Any]:
    """Every trigger-zone name in the tracked mission, or an empty list if none is tracked yet.

    Also reports the mtime read at scan time, so a caller can later tell whether the mission
    changed since this scan without re-parsing it — see `/api/mission/mtime`.
    """
    from ctld_tools import miz

    path = session.mission_path
    if path is None or not path.is_file():
        return {"zones": [], "mtime": None}
    try:
        mission = miz.read_mission(path)
    except (zipfile.BadZipFile, OSError, ValueError):
        return {"zones": [], "mtime": None}
    return {"zones": miz.zone_names(mission), "mtime": path.stat().st_mtime}


@app.get("/api/mission/mtime")
def mission_mtime() -> dict[str, float | None]:
    """The tracked mission's current file modification time, or null when none is tracked.

    Deliberately cheap (a stat, no zip parsing) — the AI-zones editor calls this on every tab
    activation to decide whether a full re-scan is worth doing at all.
    """
    path = session.mission_path
    if path is None or not path.is_file():
        return {"mtime": None}
    return {"mtime": path.stat().st_mtime}


class MissionPathRequest(BaseModel):
    miz: str


@app.post("/api/mission/engine-loaders")
def mission_engine_loaders(req: MissionPathRequest) -> dict[str, Any]:
    """The triggers of a mission that already load a CTLD engine, read before an install writes anything.

    The web app compares them with the "Configuration only" box and asks the Mission Maker when they disagree
    (FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK). Reads only.
    """
    from ctld_tools.install import engine_loaders

    path = Path(req.miz)
    if not path.is_file():
        raise HTTPException(status_code=404, detail=f"file not found: {req.miz}")
    return {"loaders": [{"trigger": lo.trigger, "name": lo.name, "kind": lo.kind} for lo in engine_loaders(path)]}


@app.post("/api/inject")
def inject(req: InjectRequest) -> dict[str, Any]:
    """Install CTLD into a `.miz`: the engine, the beacon sounds, the configuration, the triggers.

    Named `/api/inject` for continuity, but it stopped being configuration-only with
    FEAT-ONE-CLICK-INSTALL — a Mission Maker now needs nothing but this tool. Returns what was
    written so the UI can say so without reopening the archive: claiming "installed" and leaving the
    user to verify in the Mission Editor is how the old five-step journey started.
    """
    from ctld_tools.embed import wrap
    from ctld_tools.install import install

    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    # Validated against the **target** mission, not the open one: a customised sound already sitting
    # in the mission being written to is not missing, wherever the configuration came from. In
    # configuration-only mode no sound file is ever written, so a stale/missing customised sound
    # must never block the install — every setting is treated as available for this call instead.
    findings = validate(
        cat,
        session.schema,
        default=session.default_catalog(),
        sounds_available=set(resources.SOUND_SETTINGS) if req.configOnly else _sounds_available(req.miz),
        mission=_mission_mods(req.miz),
    )
    if has_errors(findings):
        raise HTTPException(status_code=422, detail="fix validation errors before injecting")
    _stamp_version(cat)
    try:
        report = install(
            req.miz,
            wrap(cat.dumps(), "configUser"),
            req.miz,
            catalog=cat,
            # The session wins where it has something; the target mission fills the rest, which is
            # the "already there" case validation just allowed. Merged, not `or`-ed: one sound may
            # come from each side.
            held_sounds={**_target_sounds(req.miz, cat), **session.sounds()},
            configuration_only=req.configOnly,
        )
    except FileNotFoundError as exc:  # a checkout with no built engine, or a missing .miz
        raise HTTPException(status_code=500, detail=str(exc)) from exc

    changed = sum(1 for k in cat.keys() if cat.get(k) != session.default_catalog().get(k))
    return {
        "injected": req.miz,
        "mission": report.miz,
        "engineVersion": report.engine_version,
        "files": report.files,
        "triggers": report.triggers,
        "replacedPrevious": report.replaced_previous,
        "backup": report.backup,
        "changedSettings": changed,
        "sounds": report.sounds,
        "modWarnings": [f.message for f in findings if f.key.startswith("validate.mod.")],
    }


# ── AA system template library (FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11) ──
def _library() -> Path:
    from ctld_tools import aa_library

    return aa_library.folder(aa_library.settings_path(), aa_library.default_folder())


def _shipped_templates() -> dict[str, Any]:
    from ctld_tools import aa_library

    cat = session.default_catalog()
    return aa_library.with_crate_settings(
        _plain(cat.get("aaSystemTemplates") or {}), _plain(cat.get("spawnableCrates") or {})
    )


def _library_state() -> dict[str, Any]:
    from ctld_tools import aa_library

    lib = _library()
    shipped = _shipped_templates()
    return {
        "folder": str(lib),
        "templates": {
            n: {"defaultSet": e["defaultSet"], "template": _plain(e["template"])}
            for n, e in aa_library.my_entries(lib, shipped).items()
        },
        "shippedStars": sorted(aa_library.shipped_stars(aa_library.settings_path(), lib, shipped)),
        "favouritesOnly": aa_library.favourites_only(aa_library.settings_path()),
    }


@app.get("/api/aa-library")
def get_aa_library() -> dict[str, Any]:
    return _library_state()


@app.put("/api/aa-library/folder")
def put_aa_library_folder(req: LibraryFolderRequest) -> dict[str, Any]:
    from ctld_tools import aa_library

    new = Path(req.path)
    # The folder is prepared before it is remembered: a path that cannot be used must not replace the one that works.
    try:
        new.mkdir(parents=True, exist_ok=True)
    except OSError as exc:
        raise HTTPException(status_code=422, detail=f"cannot use this folder: {req.path} ({exc})") from exc
    aa_library.set_folder(aa_library.settings_path(), new)
    return _library_state()


@app.post("/api/aa-library/delete")
def delete_from_aa_library(req: LibraryDeleteRequest) -> dict[str, Any]:
    from ctld_tools import aa_library

    try:
        aa_library.delete(_library(), req.name)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"not in the library: {req.name}") from exc
    except OSError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return _library_state()


@app.put("/api/aa-library/filter")
def put_aa_library_filter(req: LibraryFilterRequest) -> dict[str, Any]:
    from ctld_tools import aa_library

    # Kept here: the app is served on a new port each run, so the browser would forget it.
    aa_library.set_favourites_only(aa_library.settings_path(), req.favouritesOnly)
    return _library_state()


@app.post("/api/aa-library/save")
def save_aa_library(req: LibrarySaveRequest) -> dict[str, Any]:
    from ctld_tools import aa_library

    version = str(session.default_catalog().get("configVersion"))
    try:
        conflicts = aa_library.save(_library(), req.templates, _shipped_templates(), version, req.overwrite)
    except (OSError, ValueError) as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return {**_library_state(), "conflicts": conflicts}


@app.put("/api/aa-library/default")
def set_aa_library_default(req: LibraryDefaultRequest) -> dict[str, Any]:
    from ctld_tools import aa_library

    if req.shipped:
        aa_library.set_shipped_star(aa_library.settings_path(), req.name, req.on)
        return _library_state()
    try:
        aa_library.set_default(_library(), req.name, req.on)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"not in the library: {req.name}") from exc
    return _library_state()


@app.post("/api/aa/apply")
def apply_aa_template(req: ApplyTemplateRequest) -> dict[str, Any]:
    """Apply one template of the editor, creating the crates of its new elements (or of a new template)."""
    from ctld_tools import aa_library

    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    try:
        aa_library.apply_template(cat, req.name, req.template, shipped=session.default_catalog())
    except (aa_library.SeriesFull, aa_library.SetInTheWay) as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return {
        "names": [req.name],
        "aaSystemTemplates": _plain(cat.get("aaSystemTemplates")),
        "spawnableCrates": _plain(cat.get("spawnableCrates")),
    }


@app.post("/api/aa/add")
def add_aa_templates(req: AddTemplatesRequest) -> dict[str, Any]:
    """Add templates to the open configuration, each with its own crates (a duplicate, or an import)."""
    from ctld_tools import aa_library

    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    try:
        names = aa_library.add_to_catalog(cat, req.templates)
    except aa_library.SeriesFull as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return {
        "names": names,
        "aaSystemTemplates": _plain(cat.get("aaSystemTemplates")),
        "spawnableCrates": _plain(cat.get("spawnableCrates")),
    }


@app.post("/api/aa/delete")
def delete_aa_template(req: DeleteTemplateRequest) -> dict[str, Any]:
    """Delete a template the mission maker created, with its crates; a shipped one can only be switched off."""
    from ctld_tools import aa_library

    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    if req.name in (session.default_catalog().get("aaSystemTemplates") or {}):
        raise HTTPException(status_code=422, detail=f"a shipped template cannot be deleted: {req.name}")
    if req.name not in (cat.get("aaSystemTemplates") or {}):
        raise HTTPException(status_code=404, detail=f"no such template: {req.name}")
    aa_library.delete_template(cat, req.name)
    return {
        "names": [],
        "aaSystemTemplates": _plain(cat.get("aaSystemTemplates")),
        "spawnableCrates": _plain(cat.get("spawnableCrates")),
    }


@app.get("/api/version-gap")
def get_version_gap() -> dict[str, Any]:
    try:
        cat = session.catalog
    except LookupError as exc:
        raise HTTPException(status_code=409, detail="no catalogue loaded") from exc
    gap = version_gap(cat, session.default_catalog())
    return {
        "fromVersion": gap.from_version,
        "toVersion": gap.to_version,
        "isEmpty": gap.is_empty,
        "added": gap.added,
        "removed": gap.removed,
        "changed": [{"key": c.key, "old": _plain(c.old), "new": _plain(c.new)} for c in gap.changed],
        "addedFields": [
            {"container": f.container, "entry": f.entry, "field": f.field, "value": _plain(f.value)}
            for f in gap.added_fields
        ],
        "changedFields": [
            {"container": c.container, "entry": c.entry, "field": c.field, "old": _plain(c.old), "new": _plain(c.new)}
            for c in gap.changed_fields
        ],
    }


# The built frontend (Vite → ctld_tools/web/static, bundled into the exe). Mounted last so
# every /api route wins; absent in a bare dev checkout (run the Vite dev server instead).
_STATIC = Path(__file__).parent / "static"
if _STATIC.is_dir():
    app.mount("/", StaticFiles(directory=str(_STATIC), html=True), name="static")
