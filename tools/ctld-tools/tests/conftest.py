"""Shared pytest fixtures for ctld_tools's test suite."""

from __future__ import annotations

import zipfile
from pathlib import Path

import pytest

from ctld_tools.install import CONFIG_FILE, CONFIG_KEY, CONFIG_MARKER, L10N, MAP_RESOURCE
from ctld_tools.miz import read_mission, rebuild_triggers, write_miz
from ctld_tools.vendor import luadata

REPO = Path(__file__).resolve().parents[3]
# The ctld-tools tests' own frozen copy of the shared dev mission as committed on 2026-12-01 (FIX-TEST-SHARED-STATE).
# The dev mission is the developer's live-test mission, re-exported at will (engine, sounds): a test that read it
# failed on his machine and passed in CI. Change this copy only through a deliberate commit, never by a re-export;
# test_no_shared_mission.py keeps the tests away from the dev mission's folder.
MIZ = Path(__file__).resolve().parent / "data" / "mission_fixture.miz"


@pytest.fixture(autouse=True)
def _private_aa_library(tmp_path_factory, monkeypatch):
    """Keep every test away from the user's own AA template library and tool settings."""
    from ctld_tools import aa_library

    home = tmp_path_factory.mktemp("home")
    monkeypatch.setattr(aa_library, "settings_path", lambda: home / "settings.json")
    monkeypatch.setattr(aa_library, "default_folder", lambda: home / "AA templates")


@pytest.fixture
def pristine_miz(tmp_path: Path) -> Path:
    """A copy of the shared dev mission with any ctld-tools install already stripped.

    The shared dev mission (and so this frozen copy of it) permanently carries a persisted `aiZones` configuration
    (FEAT-EXZ-AUTODISCOVERY ticket 01, 2026-09-24) -- a genuine, intentional change, not a
    test-fixture accident. A test asserting "before any ctld-tools install" behaviour needs an
    explicitly pristine starting point instead of relying on the shared mission being pristine,
    which by design it structurally no longer is. Only the configuration trigger/file/resource-map
    entry are stripped: the mission never carried an engine or sounds install (it loads the engine
    via its own `CTLD_DEV_ROOT` trigger), so there is nothing else of ours to remove.
    """
    mission = read_mission(MIZ)
    rebuild_triggers(mission, ours=[], markers={CONFIG_MARKER})
    staged = tmp_path / "_pristine_staged.miz"
    write_miz(mission, MIZ, staged)

    out = tmp_path / "pristine.miz"
    with zipfile.ZipFile(staged) as zin, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename == f"{L10N}/{CONFIG_FILE}":
                continue
            data = zin.read(item.filename)
            if item.filename == MAP_RESOURCE:
                resmap = luadata.unserialize(data.decode("utf-8"))
                resmap.pop(CONFIG_KEY, None)
                data = ("mapResource = \n" + luadata.serialize(resmap, indent="\t")).encode("utf-8")
            zout.writestr(item, data)
    return out
