"""FEAT-AA-SYSTEM-TEMPLATES ticket 04: two crates sharing a weight are refused at save and named."""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from ctld_tools.catalog import Catalog
from ctld_tools.validate import duplicate_weights
from ctld_tools.web.app import app
from ctld_tools.web.state import session

REPO = Path(__file__).resolve().parents[3]
DEFAULT_YAML = REPO / "src" / "CTLD_config.yaml"

DUP = """\
mm_facing:
  spawnableCrates:
    Support:
    - unit: Ural-375
      desc: Ural Ammo
      weight: 1001.01
    Vehicles:
    - unit: M 818
      desc: Truck
      weight: 1001.01
"""

client = TestClient(app, base_url="http://127.0.0.1")


def test_the_defaults_have_no_duplicate_weight():
    assert duplicate_weights(Catalog.load(DEFAULT_YAML)) == []


def test_a_duplicate_names_both_crates():
    dups = duplicate_weights(Catalog.loads(DUP))
    assert len(dups) == 1
    w, a, b = dups[0]
    assert w == 1001.01
    assert "Ural Ammo" in a and "Truck" in b


def test_two_templates_naming_the_same_crate_are_a_duplicate():
    cat = Catalog.load(DEFAULT_YAML)
    tpl = cat.get("aaSystemTemplates")
    tpl["KUB AA System"]["elements"][0]["crateWeight"] = 1004.31
    dups = duplicate_weights(cat)
    assert any(w == 1004.31 and "BUK" in a + b and "KUB" in a + b for w, a, b in dups)


def test_saving_a_configuration_with_a_duplicate_is_refused(tmp_path):
    session.reset()
    try:
        assert client.post("/api/catalog/load", json={"text": DUP}).status_code == 200
        out = tmp_path / "saved.yaml"
        resp = client.post("/api/catalog/save", json={"path": str(out)})
        assert resp.status_code == 422
        assert "Ural Ammo" in resp.json()["detail"] and "Truck" in resp.json()["detail"]
        assert not out.exists()
    finally:
        session.reset()
