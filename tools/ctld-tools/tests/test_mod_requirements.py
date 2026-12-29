"""A mission that uses a mod type without requiring its mod (FEAT-CTLD-TOOLS-MOD-REQUIREMENT).

The Mission Editor works out `requiredModules` from the objects placed in a mission, so an object a script creates
adds nothing. ctld-tools warns when the configuration, or a script the mission loads, uses a mod type the mission
neither places nor lists. It never blocks and never writes the list.
"""

import os
import zipfile
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from ctld_tools import resources
from ctld_tools.catalog import Catalog
from ctld_tools.i18n import language
from ctld_tools.install import MAP_RESOURCE, install
from ctld_tools.mission_mods import scan_mission
from ctld_tools.miz import read_mission, write_miz
from ctld_tools.schema import Schema
from ctld_tools.validate import WARNING, has_errors, validate
from ctld_tools.vendor import luadata
from ctld_tools.web.app import app
from ctld_tools.web.state import session

MIZ = Path(__file__).resolve().parent / "data" / "mission_fixture.miz"  # frozen copy: see conftest.py
PAD = "FG_small_Helipad"
PAD_UC = "FG_small_Helipad_Under_Construction"
client = TestClient(app, base_url="http://127.0.0.1")


@pytest.fixture(autouse=True)
def _reset():
    session.reset()
    with language("en"):  # the messages are asserted on; the default follows the machine's locale
        yield
    session.reset()


def _build_miz(
    dest: Path,
    *,
    placed: tuple[str, ...] = (),
    required: tuple[str, ...] = (),
    inline_scripts: tuple[str, ...] = (),
    file_scripts: dict[str, str] | None = None,
) -> Path:
    """The frozen mission with the given objects placed, mods required and scripts loaded."""
    mission = read_mission(MIZ)
    mission["requiredModules"] = {name: name for name in required}
    if placed:
        units = {i: {"type": name} for i, name in enumerate(placed, start=1)}
        mission["coalition"]["blue"]["country"] = {1: {"id": 2, "static": {"group": {1: {"units": units}}}}}
    resources_added: dict[str, str] = {}
    actions = [{"predicate": "a_do_script", "text": text} for text in inline_scripts]
    for index, name in enumerate(file_scripts or {}):
        resources_added[f"ResKey_Test_{index}"] = name
        actions.append({"predicate": "a_do_script_file", "file": f"ResKey_Test_{index}"})
    if actions:
        rules = mission["trigrules"]
        number = max(int(k) for k in rules) + 1
        rules[number] = {
            "comment": "load plugins",
            "predicate": "triggerStart",
            "actions": dict(enumerate(actions, start=1)),
        }
    staged = dest.with_name("_staged_" + dest.name)
    write_miz(mission, MIZ, staged)
    with zipfile.ZipFile(staged) as zin, zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            data = zin.read(item.filename)
            if item.filename == MAP_RESOURCE:
                resmap = luadata.unserialize(data.decode("utf-8")) or {}
                resmap.update(resources_added)
                data = ("mapResource = \n" + luadata.serialize(resmap, indent="\t")).encode("utf-8")
            zout.writestr(item, data)
        for name, text in (file_scripts or {}).items():
            zout.writestr(f"l10n/DEFAULT/{name}", text.encode("utf-8"))
    return dest


def _config(*, mod_types: tuple[str, ...] = (PAD,), used: tuple[str, ...] = (PAD,)) -> Catalog:
    cat = Catalog.load(resources.default_catalog_path())
    cat.set("modTypes", list(mod_types))
    cat.set("logisticUnitTypes", [*cat.get("logisticUnitTypes"), *used])
    return cat


def _mod_findings(cat: Catalog, miz: Path | None):
    schema = Schema.load(resources.schema_path())
    findings = validate(cat, schema, mission=None if miz is None else scan_mission(miz))
    return [f for f in findings if f.key.startswith("validate.mod.")]


# ── the configuration's mod types ───────────────────────────────


def test_a_configuration_mod_type_the_mission_does_not_require_is_a_warning(tmp_path):
    findings = _mod_findings(_config(), _build_miz(tmp_path / "m.miz"))
    assert [(f.severity, f.params["type"]) for f in findings] == [(WARNING, PAD)]
    assert PAD in findings[0].message
    assert "Mission Editor" in findings[0].message
    assert not has_errors(findings)


@pytest.mark.parametrize("mission_has", [{"placed": (PAD,)}, {"required": (PAD,)}])
def test_a_placed_object_or_a_listed_mod_covers_the_type(tmp_path, mission_has):
    assert _mod_findings(_config(), _build_miz(tmp_path / "m.miz", **mission_has)) == []


def test_only_the_uncovered_types_are_reported(tmp_path):
    cat = _config(mod_types=(PAD, PAD_UC), used=(PAD, PAD_UC))
    findings = _mod_findings(cat, _build_miz(tmp_path / "m.miz", placed=(PAD,)))
    assert [f.params["type"] for f in findings] == [PAD_UC]


def test_a_mod_type_declared_but_not_used_is_not_reported(tmp_path):
    cat = _config(mod_types=(PAD,), used=())
    assert _mod_findings(cat, _build_miz(tmp_path / "m.miz")) == []


@pytest.mark.parametrize(
    "setting,value",
    [
        ("spawnableCrates", {"Test": [{"desc": "pad", "unit": PAD, "weight": 4242.01}]}),
        ("loadableGroups", [{"name": "T", "componentTypes": {"inf": {1: PAD, 2: "Soldier M4"}}}]),
        ("aiZones", [{"dcsZoneName": "Z", "vehicleTypes": [PAD]}]),
        ("aiZones", [{"dcsZoneName": "Z", "vehicleStock": {PAD: 2}}]),
    ],
)
def test_every_place_a_configuration_names_a_type_is_checked(tmp_path, setting, value):
    cat = _config(used=())
    if cat.has(setting):
        cat.set(setting, value)
    else:
        cat.add_setting(setting, value)
    findings = _mod_findings(cat, _build_miz(tmp_path / "m.miz"))
    assert [f.params["type"] for f in findings] == [PAD]


def test_the_shipped_catalogue_raises_nothing(tmp_path):
    cat = Catalog.load(resources.default_catalog_path())
    assert _mod_findings(cat, _build_miz(tmp_path / "m.miz")) == []


def test_without_a_mission_nothing_is_checked():
    assert _mod_findings(_config(), None) == []


def test_a_mission_that_cannot_be_read_raises_nothing(tmp_path):
    broken = tmp_path / "broken.miz"
    broken.write_bytes(b"not a zip")
    assert scan_mission(broken) is None
    assert scan_mission(tmp_path / "nowhere.miz") is None


def test_the_message_is_translated(tmp_path):
    finding = _mod_findings(_config(), _build_miz(tmp_path / "m.miz"))[0]
    with language("fr"):
        assert "éditeur de mission" in finding.message


def test_a_mission_is_read_again_only_when_its_file_changed(tmp_path, monkeypatch):
    from ctld_tools import mission_mods

    miz = _build_miz(tmp_path / "m.miz")
    reads = []
    real = mission_mods.read_mission
    monkeypatch.setattr(mission_mods, "read_mission", lambda path: reads.append(path) or real(path))
    scan_mission(miz)
    scan_mission(miz)
    assert len(reads) == 1
    _build_miz(miz, placed=(PAD,))
    stat = miz.stat()
    os.utime(miz, ns=(stat.st_atime_ns, stat.st_mtime_ns + 1_000_000))
    assert PAD in scan_mission(miz).placed
    assert len(reads) == 2


# ── the mod types of the scripts the mission loads ──────────────

PLUGIN = f"""
local scene = {{}}
-- scene.modTypes = {{ "Commented_Out" }}
--[[ scene.modTypes = {{ "Commented_Block" }} ]]
scene.modTypes     = {{ "{PAD}", '{PAD_UC}', "Soldier M4" }} -- trailing comment
"""


@pytest.mark.parametrize(
    "scripts,name",
    [
        ({"file_scripts": {"CTLD_metalFarpScene.lua": PLUGIN}}, "CTLD_metalFarpScene.lua"),
        ({"inline_scripts": (PLUGIN,)}, "load plugins"),
    ],
)
def test_a_script_mod_type_the_mission_does_not_require_is_a_warning(tmp_path, scripts, name):
    cat = Catalog.load(resources.default_catalog_path())
    findings = _mod_findings(cat, _build_miz(tmp_path / "m.miz", **scripts))
    assert len(findings) == 1
    assert findings[0].severity == WARNING
    assert findings[0].params == {"script": name, "types": f"{PAD}, {PAD_UC}"}
    assert PAD in findings[0].message and name in findings[0].message


@pytest.mark.parametrize("mission_has", [{"placed": (PAD,)}, {"required": (PAD_UC,)}])
def test_a_script_is_covered_by_any_one_of_its_mod_types(tmp_path, mission_has):
    miz = _build_miz(tmp_path / "m.miz", file_scripts={"plugin.lua": PLUGIN}, **mission_has)
    assert _mod_findings(Catalog.load(resources.default_catalog_path()), miz) == []


def test_a_script_declaring_no_mod_type_raises_nothing(tmp_path):
    script = 'templateScene.modTypes = {}\nother.modTypes = { "Soldier M4" }'
    miz = _build_miz(tmp_path / "m.miz", file_scripts={"stock.lua": script})
    assert _mod_findings(Catalog.load(resources.default_catalog_path()), miz) == []


# ── the web app ─────────────────────────────────────────────────


def _load_config(cat: Catalog) -> None:
    assert client.post("/api/catalog/load", json={"text": cat.dumps()}).status_code == 200


def test_validate_reports_the_warning_once_a_mission_is_known(tmp_path):
    _load_config(_config())
    assert not [f for f in client.get("/api/validate").json()["findings"] if "Mission Editor" in f["message"]]
    session.set_mission_path(_build_miz(tmp_path / "m.miz", file_scripts={"plugin.lua": PLUGIN}))
    body = client.get("/api/validate").json()
    mods = [f for f in body["findings"] if "Mission Editor" in f["message"]]
    # The web app names a finding after its `key` and jumps to that setting: a configuration type points at
    # `modTypes`, a script at no setting (its `where` is shown instead).
    assert [(f["severity"], f["key"], f["where"]) for f in mods] == [
        ("warning", "modTypes", "settings.modTypes"),
        ("warning", "", "plugin.lua"),
    ]
    assert body["hasErrors"] is False


def test_install_reports_the_warning_and_leaves_required_modules_alone(tmp_path):
    miz = _build_miz(tmp_path / "m.miz", required=("Some_Other_Mod",))
    _load_config(_config())
    resp = client.post("/api/inject", json={"miz": str(miz)})
    assert resp.status_code == 200, resp.text
    warnings = resp.json()["modWarnings"]
    assert len(warnings) == 1 and PAD in warnings[0]
    assert read_mission(miz)["requiredModules"] == {"Some_Other_Mod": "Some_Other_Mod"}


def test_install_into_a_mission_that_requires_the_mod_reports_nothing(tmp_path):
    miz = _build_miz(tmp_path / "m.miz", placed=(PAD,))
    _load_config(_config())
    assert client.post("/api/inject", json={"miz": str(miz)}).json()["modWarnings"] == []


def test_the_engine_ctld_tools_installs_declares_no_mod_type(tmp_path):
    """The installed CTLD.lua is itself a script the mission loads: it must never raise the warning."""
    miz = tmp_path / "installed.miz"
    install(MIZ, "ctld = ctld or {}\n", miz)
    assert scan_mission(miz).scripts == ()


def test_the_same_script_loaded_twice_is_reported_once(tmp_path):
    """Two identical findings would collide in the web app's keyed lists."""
    miz = _build_miz(tmp_path / "m.miz", inline_scripts=(PLUGIN, PLUGIN))
    assert len(_mod_findings(Catalog.load(resources.default_catalog_path()), miz)) == 1
