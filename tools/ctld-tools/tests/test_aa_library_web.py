"""FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11 through the web API."""

from __future__ import annotations

from fastapi.testclient import TestClient

from ctld_tools import aa_library
from ctld_tools.web.app import app, session

client = TestClient(app, base_url="http://127.0.0.1")


def _star(name: str, on: bool, shipped: bool = False):
    assert client.put("/api/aa-library/default", json={"name": name, "on": on, "shipped": shipped}).status_code == 200


def _save(name: str, template: dict):
    return client.post("/api/aa-library/save", json={"templates": {name: template}}).json()


def _shipped(name: str) -> dict:
    session.load_default()
    return dict(session.catalog.get("aaSystemTemplates")[name])


def test_a_new_library_is_empty():
    state = client.get("/api/aa-library").json()
    assert state["templates"] == {} and state["shippedStars"] == []


def test_without_a_favourite_a_new_configuration_keeps_the_ctld_templates_and_adds_none_of_mine():
    mine = _shipped("HAWK AA System")
    mine["clearance"] = 77
    _save("My HAWK", mine)
    session.load_default()
    templates = session.catalog.get("aaSystemTemplates")
    assert "My HAWK" not in templates
    assert all(t.get("active") is not False for t in templates.values())


def test_my_template_takes_the_place_of_the_ctld_one_even_without_a_star():
    mine = _shipped("HAWK AA System")
    mine["clearance"] = 77
    _save("HAWK AA System", mine)
    session.load_default()
    templates = session.catalog.get("aaSystemTemplates")
    assert templates["HAWK AA System"]["clearance"] == 77
    assert all(t.get("active") is not False for t in templates.values())


def test_a_file_that_cannot_be_applied_does_not_stop_a_new_configuration():
    mine = _shipped("HAWK AA System")
    mine["clearance"] = 77
    mine["elements"][0]["cratesPerSet"] = "two"
    _save("HAWK AA System", mine)
    session.load_default()
    assert session.catalog.get("aaSystemTemplates")["HAWK AA System"]["clearance"] != 77


def test_a_favourite_that_cannot_be_added_does_not_stop_a_new_configuration():
    mine = _shipped("HAWK AA System")
    mine["elements"][0]["cratesPerSet"] = "two"
    _save("Bad", mine)
    _star("Bad", True)
    session.load_default()
    assert "Bad" not in session.catalog.get("aaSystemTemplates")


def test_deleting_my_template_brings_the_ctld_one_back():
    mine = _shipped("HAWK AA System")
    mine["clearance"] = 77
    _save("HAWK AA System", mine)
    assert client.post("/api/aa-library/delete", json={"name": "HAWK AA System"}).json()["templates"] == {}
    assert client.post("/api/aa-library/delete", json={"name": "HAWK AA System"}).status_code == 404
    session.load_default()
    assert session.catalog.get("aaSystemTemplates")["HAWK AA System"]["clearance"] != 77


def test_a_new_configuration_ticks_the_favourites():
    mine = _shipped("HAWK AA System")
    mine["clearance"] = 77
    assert "My HAWK" in _save("My HAWK", mine)["templates"]
    _star("My HAWK", True)
    _star("HAWK AA System", True, shipped=True)
    session.load_default()
    templates = session.catalog.get("aaSystemTemplates")
    assert templates["KUB AA System"]["active"] is False
    assert templates["HAWK AA System"].get("active") is not False
    assert templates["My HAWK"]["clearance"] == 77
    from ctld_tools.validate import duplicate_weights

    assert duplicate_weights(session.catalog) == []


def test_a_saved_ctld_template_is_not_listed_as_mine():
    assert _save("HAWK AA System", _shipped("HAWK AA System"))["templates"] == {}


def test_a_favourite_replacing_a_ctld_template_gets_the_crates_it_lacks():
    # Review 2026-12-27: an element added in the library had no crate in a new configuration.
    kub = _shipped("KUB AA System")
    kub["elements"] = [
        *kub["elements"],
        {"unit": "Hawk sr", "desc": "Extra radar", "units": [{"angle": 90, "distance": 30, "heading": 90}]},
    ]
    _save("KUB AA System", kub)
    _star("KUB AA System", True)
    session.load_default()
    extra = session.catalog.get("aaSystemTemplates")["KUB AA System"]["elements"][-1]
    weights = [c.get("weight") for s in session.catalog.get("spawnableCrates").values() for c in s]
    assert extra.get("crateWeight") is not None and extra["crateWeight"] in weights


def test_another_folder_is_read_and_remembered(tmp_path):
    target = tmp_path / "D" / "lib"
    state = client.put("/api/aa-library/folder", json={"path": str(target)}).json()
    assert state["folder"] == str(target) and state["templates"] == {}
    assert aa_library.folder(aa_library.settings_path(), aa_library.default_folder()) == target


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
