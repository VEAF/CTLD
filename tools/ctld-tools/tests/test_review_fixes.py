"""Regression tests for issues #431, #432 and #433."""

from fastapi.testclient import TestClient

from ctld_tools import aa_library
from ctld_tools.miz import _rewrite_indices
from ctld_tools.web.app import app
from ctld_tools.web.state import session

client = TestClient(app, base_url="http://127.0.0.1")


def test_renumbering_only_touches_the_trigger_tables():
    once = "a_do_script('x = t[1]'); mission.trig.func[1]=nil;"
    out = _rewrite_indices({"actions": once, "conditions": "return(c[1])"}, 1, 4)
    assert out["actions"] == "a_do_script('x = t[1]'); mission.trig.func[4]=nil;"
    assert out["conditions"] == "return(c[1])"


def test_moving_the_library_never_replaces_a_file(tmp_path):
    old, new = tmp_path / "old", tmp_path / "new"
    old.mkdir()
    new.mkdir()
    (old / "HAWK.yaml").write_text("shipped", encoding="utf-8")
    (old / "Patriot.yaml").write_text("moved", encoding="utf-8")
    (new / "HAWK.yaml").write_text("customised", encoding="utf-8")

    aa_library.move(old, new)

    assert (new / "HAWK.yaml").read_text(encoding="utf-8") == "customised"
    assert (new / "Patriot.yaml").read_text(encoding="utf-8") == "moved"
    assert (old / "HAWK.yaml").exists()


def test_a_folder_says_how_many_templates_it_holds(tmp_path):
    (tmp_path / "HAWK.yaml").write_text("x", encoding="utf-8")
    assert client.get("/api/aa-library/folder", params={"path": str(tmp_path)}).json() == {"templates": 1}
    empty = tmp_path / "none"
    assert client.get("/api/aa-library/folder", params={"path": str(empty)}).json() == {"templates": 0}


def test_the_server_remembers_unsaved_edits(tmp_path):
    client.post("/api/catalog/load-default")
    assert client.get("/api/catalog").json()["dirty"] is False
    assert client.get("/api/catalog").json()["fromDefaults"] is True

    key, value = next((k, v) for k, v in client.get("/api/catalog").json()["values"].items() if isinstance(v, bool))
    client.put("/api/catalog/setting", json={"key": key, "value": not value})
    assert client.get("/api/catalog").json()["dirty"] is True

    client.post("/api/catalog/save", json={"path": str(tmp_path / "c.yaml")})
    assert client.get("/api/catalog").json()["dirty"] is False
    assert session.dirty is False


def test_an_unusable_library_folder_is_refused_and_not_remembered(tmp_path):
    before = aa_library.folder(aa_library.settings_path(), tmp_path / "default")
    a_file = tmp_path / "file.txt"
    a_file.write_text("x", encoding="utf-8")

    for path in (a_file, a_file / "below"):
        reply = client.put("/api/aa-library/folder", json={"path": str(path), "move": False})
        assert reply.status_code == 422

    assert aa_library.folder(aa_library.settings_path(), tmp_path / "default") == before
