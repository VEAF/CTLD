"""The engine loaders a mission carries (FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK).

Before writing, ctld-tools checks how the picked mission already loads CTLD: a full install into a mission that loads
the engine itself would load it twice; a configuration-only install into a mission that loads none leaves CTLD off.
A loader is, in any trigger ctld-tools did not write, a DO SCRIPT whose text mentions `CTLD.lua` or a DO SCRIPT FILE
including a file named `CTLD.lua` (case ignored).
"""

import zipfile
from pathlib import Path

from fastapi.testclient import TestClient

from ctld_tools.install import MAP_RESOURCE, engine_loaders, install
from ctld_tools.miz import read_mission, write_miz
from ctld_tools.vendor import luadata
from ctld_tools.web.app import app

CONFIG = "ctld = ctld or {}\nctld.configUser = [==[\nmm_facing:\n  slingLoad: true\n]==]\n"
MIZ = Path(__file__).resolve().parent / "data" / "mission_fixture.miz"  # frozen copy: see conftest.py
DEV_LOADER = 3  # the frozen mission's MISSION START trigger that loads the repository's CTLD.lua (CTLD_DEV_ROOT)


def _with_trigger_actions(src: Path, dest: Path, trigger: int, actions: dict, resources: dict | None = None) -> Path:
    """Copy `src` to `dest` with trigger `trigger`'s actions replaced, and `resources` added to the resource map."""
    mission = read_mission(src)
    mission["trigrules"][trigger]["actions"] = actions
    staged = dest.with_name("_staged_" + dest.name)
    write_miz(mission, src, staged)
    with zipfile.ZipFile(staged) as zin, zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            data = zin.read(item.filename)
            if item.filename == MAP_RESOURCE and resources:
                resmap = luadata.unserialize(data.decode("utf-8"))
                resmap.update(resources)
                data = ("mapResource = \n" + luadata.serialize(resmap, indent="\t")).encode("utf-8")
            zout.writestr(item, data)
    return dest


def test_finds_the_dev_loader_of_the_test_mission():
    loaders = engine_loaders(MIZ)
    assert [(lo.trigger, lo.kind) for lo in loaders] == [(DEV_LOADER, "script")]
    assert loaders[0].name == read_mission(MIZ)["trigrules"][DEV_LOADER]["comment"]


def test_finds_a_do_script_file_including_ctld_lua_whatever_its_case(tmp_path):
    miz = _with_trigger_actions(
        MIZ,
        tmp_path / "file.miz",
        DEV_LOADER,
        {1: {"predicate": "a_do_script_file", "file": "ResKey_Engine_By_Hand"}},
        {"ResKey_Engine_By_Hand": "ctld.LUA"},
    )
    assert [(lo.trigger, lo.kind) for lo in engine_loaders(miz)] == [(DEV_LOADER, "file")]


def test_finds_a_do_script_mentioning_ctld_lua_whatever_its_case(tmp_path):
    miz = _with_trigger_actions(
        MIZ,
        tmp_path / "script.miz",
        DEV_LOADER,
        {1: {"predicate": "a_do_script", "text": 'dofile(lfs.writedir() .. "Scripts/Ctld.Lua")'}},
    )
    assert [(lo.trigger, lo.kind) for lo in engine_loaders(miz)] == [(DEV_LOADER, "script")]


def test_reports_nothing_for_a_mission_without_ctld_lua(tmp_path):
    miz = _with_trigger_actions(
        MIZ,
        tmp_path / "none.miz",
        DEV_LOADER,
        {1: {"predicate": "a_do_script", "text": "trigger.action.outText('hi', 5)"}},
    )
    assert engine_loaders(miz) == []


def test_the_engine_ctld_tools_installs_is_not_another_loader(tmp_path):
    """A full install writes its own CTLD.lua trigger: re-installing replaces it, so it never counts."""
    bare = _with_trigger_actions(MIZ, tmp_path / "bare.miz", DEV_LOADER, {})
    out = tmp_path / "full.miz"
    install(bare, CONFIG, out)
    assert engine_loaders(out) == []


def test_the_endpoint_returns_the_loaders():
    resp = TestClient(app, base_url="http://127.0.0.1").post("/api/mission/engine-loaders", json={"miz": str(MIZ)})
    assert resp.status_code == 200
    loaders = resp.json()["loaders"]
    assert [(lo["trigger"], lo["kind"]) for lo in loaders] == [(DEV_LOADER, "script")]
    assert isinstance(loaders[0]["name"], str)


def test_the_endpoint_says_when_the_mission_is_missing(tmp_path):
    resp = TestClient(app, base_url="http://127.0.0.1").post(
        "/api/mission/engine-loaders", json={"miz": str(tmp_path / "nowhere.miz")}
    )
    assert resp.status_code == 404
