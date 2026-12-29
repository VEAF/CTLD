"""FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11 through the web API."""

from __future__ import annotations

from fastapi.testclient import TestClient

from ctld_tools import aa_library
from ctld_tools.web.app import app, session

client = TestClient(app, base_url="http://127.0.0.1")


def test_opening_the_library_creates_it_with_the_shipped_templates_in_the_default_set():
    session.load_default()
    state = client.get("/api/aa-library").json()
    assert "HAWK AA System" in state["templates"]
    assert all(t["defaultSet"] for t in state["templates"].values())


def test_without_a_library_a_new_configuration_keeps_the_shipped_templates():
    session.load_default()
    assert all(t.get("active") is not False for t in session.catalog.get("aaSystemTemplates").values())


def test_a_new_configuration_gets_the_default_set():
    session.load_default()
    client.get("/api/aa-library")
    hawk = client.get("/api/aa-library").json()["templates"]["HAWK AA System"]["template"]
    client.post("/api/aa-library/add", json={"name": "My HAWK", "template": hawk})
    client.put("/api/aa-library/default", json={"name": "My HAWK", "on": True})
    client.put("/api/aa-library/default", json={"name": "KUB AA System", "on": False})
    session.load_default()
    templates = session.catalog.get("aaSystemTemplates")
    assert templates["KUB AA System"]["active"] is False
    assert "My HAWK" in templates
    from ctld_tools.validate import duplicate_weights

    assert duplicate_weights(session.catalog) == []


def test_a_default_set_template_replacing_a_shipped_one_gets_the_crates_it_lacks():
    # Review 2026-12-27: an element added in the library had no crate in a new configuration.
    session.load_default()
    client.get("/api/aa-library")
    kub = client.get("/api/aa-library").json()["templates"]["KUB AA System"]["template"]
    kub["elements"].append(
        {"unit": "Hawk sr", "desc": "Extra radar", "units": [{"angle": 90, "distance": 30, "heading": 90}]}
    )
    client.post("/api/aa-library/add", json={"name": "KUB AA System", "template": kub})
    client.put("/api/aa-library/default", json={"name": "KUB AA System", "on": True})
    session.load_default()
    extra = session.catalog.get("aaSystemTemplates")["KUB AA System"]["elements"][-1]
    weights = [c.get("weight") for s in session.catalog.get("spawnableCrates").values() for c in s]
    assert extra.get("crateWeight") is not None and extra["crateWeight"] in weights


def test_changing_the_folder_moves_the_library(tmp_path):
    session.load_default()
    client.get("/api/aa-library")
    state = client.put("/api/aa-library/folder", json={"path": str(tmp_path / "D" / "lib"), "move": True}).json()
    assert state["folder"] == str(tmp_path / "D" / "lib")
    assert "HAWK AA System" in state["templates"]
    assert aa_library.folder(aa_library.settings_path(), aa_library.default_folder()) == tmp_path / "D" / "lib"


def test_duplicate_through_the_api_gets_free_weights():
    session.load_default()
    hawk = session.catalog.get("aaSystemTemplates")["HAWK AA System"]
    out = client.post("/api/aa/add", json={"templates": {"HAWK AA System": dict(hawk)}}).json()
    assert out["names"] == ["HAWK AA System (2)"]
    from ctld_tools.validate import duplicate_weights

    assert duplicate_weights(session.catalog) == []


def test_the_dcs_types_carry_the_air_defence_roles():
    roles = client.get("/api/dcs-types").json()["aaRoles"]
    assert roles["Patriot str"]["traverse"] == 110
    assert client.get("/api/dcs-types").json()["displayNames"]["Patriot str"] == "SAM Patriot STR"


def test_delete_through_the_api_refuses_a_shipped_template():
    session.load_default()
    hawk = session.catalog.get("aaSystemTemplates")["HAWK AA System"]
    name = client.post("/api/aa/add", json={"templates": {"HAWK AA System": dict(hawk)}}).json()["names"][0]
    assert client.post("/api/aa/delete", json={"name": "HAWK AA System"}).status_code == 422
    out = client.post("/api/aa/delete", json={"name": name}).json()
    assert name not in out["aaSystemTemplates"]
    assert client.post("/api/aa/delete", json={"name": name}).status_code == 404
