"""FEAT-AA-SYSTEM-TEMPLATES tickets 07 and 11: the personal template library and adding templates with their crates."""

from __future__ import annotations

import pytest
from ruamel.yaml import YAML

from ctld_tools import aa_library as lib
from ctld_tools.catalog import Catalog


def _tpl(unit: str, w: float, side: int = 2) -> dict:
    return {
        "side": side,
        "active": True,
        "elements": [
            {
                "unit": unit,
                "desc": f"{unit} crate",
                "crateWeight": w,
                "units": [{"angle": 0, "distance": 50, "heading": 0}],
            }
        ],
    }


DEFAULTS = {"HAWK AA System": _tpl("Hawk ln", 1004.01), "KUB AA System": _tpl("Kub 2P25 ln", 1004.21)}


def test_a_new_library_holds_the_defaults_in_the_default_set(tmp_path):
    folder = tmp_path / "lib"
    lib.ensure(folder, DEFAULTS, "2.9.0")
    entries = lib.entries(folder)
    assert set(entries) == set(DEFAULTS)
    assert all(e["defaultSet"] for e in entries.values())
    data = YAML(typ="safe").load((folder / "HAWK AA System.yaml").read_text(encoding="utf-8"))
    assert data["name"] == "HAWK AA System" and data["formatVersion"] == "2.9.0" and data["defaultSet"] is True
    assert data["elements"][0]["crateWeight"] == 1004.01


def test_an_existing_library_is_never_reseeded(tmp_path):
    folder = tmp_path / "lib"
    lib.ensure(folder, DEFAULTS, "2.9.0")
    (folder / "KUB AA System.yaml").unlink()
    lib.ensure(folder, DEFAULTS, "2.9.0")
    assert set(lib.entries(folder)) == {"HAWK AA System"}


def test_add_and_mark_default(tmp_path):
    folder = tmp_path / "lib"
    lib.ensure(folder, DEFAULTS, "2.9.0")
    lib.add(folder, "My HAWK", _tpl("Hawk ln", 1004.01), "2.9.0")
    assert lib.entries(folder)["My HAWK"]["defaultSet"] is False
    lib.set_default(folder, "My HAWK", True)
    lib.set_default(folder, "KUB AA System", False)
    assert set(lib.default_set(folder)) == {"HAWK AA System", "My HAWK"}


def test_a_name_that_is_not_a_file_name_is_refused(tmp_path):
    with pytest.raises(ValueError):
        lib.add(tmp_path, "a/b", _tpl("x", 1.0), "2.9.0")


def test_moving_the_library(tmp_path):
    old, new = tmp_path / "old", tmp_path / "other disk" / "lib"
    lib.ensure(old, DEFAULTS, "2.9.0")
    lib.move(old, new)
    assert set(lib.entries(new)) == set(DEFAULTS)
    assert not list(old.glob("*.yaml"))


def test_the_chosen_folder_is_remembered(tmp_path):
    settings = tmp_path / "settings.json"
    assert lib.folder(settings, default=tmp_path / "d") == tmp_path / "d"
    lib.set_folder(settings, tmp_path / "x")
    assert lib.folder(settings, default=tmp_path / "d") == tmp_path / "x"


CATALOG = """\
mm_facing:
  aaSystemTemplates:
    HAWK AA System:
      side: 2
      elements:
      - unit: Hawk ln
        desc: HAWK Launcher
        crateWeight: 1004.01
        units:
        - angle: 0
          distance: 50
          heading: 0
  spawnableCrates:
    SAM mid range:
    - unit: Hawk ln
      desc: HAWK Launcher
      weight: 1004.01
      cratesRequired: 1
      side: 2
    - unit: Hawk sr
      desc: HAWK Search Radar
      weight: 1004.02
      cratesRequired: 1
      side: 2
    - desc: HAWK Repair
      weight: 1004.06
      cratesRequired: 1
      side: 2
      _repairFor: HAWK AA System
"""


def _cat() -> Catalog:
    return Catalog.loads(CATALOG)


def _crates(cat: Catalog) -> list[dict]:
    return list(cat.get("spawnableCrates")["SAM mid range"])


def test_adding_a_copy_gives_it_its_own_crates_in_the_series(tmp_path):
    cat = _cat()
    names = lib.add_to_catalog(cat, {"HAWK AA System (copy)": _tpl("Hawk ln", 1004.01)})
    assert names == ["HAWK AA System (copy)"]
    tpl = cat.get("aaSystemTemplates")["HAWK AA System (copy)"]
    assert tpl["elements"][0]["crateWeight"] == 1004.03
    crate = [c for c in _crates(cat) if c.get("weight") == 1004.03][0]
    assert crate["unit"] == "Hawk ln" and crate["cratesRequired"] == 1 and crate["side"] == 2
    assert "HAWK AA System (copy)" in crate["desc"]
    repair = [c for c in _crates(cat) if c.get("_repairFor") == "HAWK AA System (copy)"]
    assert repair and repair[0]["weight"] == 1004.04


def test_a_free_weight_is_kept_and_a_taken_name_gets_a_number(tmp_path):
    cat = _cat()
    names = lib.add_to_catalog(cat, {"HAWK AA System": _tpl("Hawk ln", 1004.5)})
    assert names == ["HAWK AA System (2)"]
    assert cat.get("aaSystemTemplates")["HAWK AA System (2)"]["elements"][0]["crateWeight"] == 1004.5


def test_no_weight_is_ever_used_twice():
    from ctld_tools.validate import duplicate_weights

    cat = _cat()
    lib.add_to_catalog(cat, {"A": _tpl("Hawk ln", 1004.01), "B": _tpl("Hawk ln", 1004.01)})
    weights = [c.get("weight") for c in _crates(cat) if c.get("weight") is not None]
    assert len(weights) == len(set(weights))
    assert duplicate_weights(cat) == []


def test_a_full_series_is_refused_and_changes_nothing():
    cat = _cat()
    crates = cat.get("spawnableCrates")["SAM mid range"]
    for k in range(3, 100):
        crates.append({"desc": f"x{k}", "weight": round(1004 + k / 100, 2), "cratesRequired": 1})
    before = cat.dumps()
    with pytest.raises(lib.SeriesFull):
        lib.add_to_catalog(cat, {"C": _tpl("Hawk ln", 1004.01)})
    assert cat.dumps() == before


def test_a_new_template_gets_a_new_series_and_its_crates():
    cat = _cat()
    tpl = {
        "side": 2,
        "elements": [
            {"unit": "Hawk ln", "units": [{"angle": 0, "distance": 50, "heading": 0}]},
            {"unit": "Hawk pcp", "noCrate": True, "units": [{"angle": 90, "distance": 50, "heading": 90}]},
        ],
    }
    lib.apply_template(cat, "Mine", tpl)
    el = cat.get("aaSystemTemplates")["Mine"]["elements"]
    assert el[0]["crateWeight"] == 1005.01
    assert "crateWeight" not in el[1]
    assert any(c.get("weight") == 1005.01 and c.get("unit") == "Hawk ln" for c in _crates(cat))
    assert any(c.get("_repairFor") == "Mine" and c.get("weight") == 1005.02 for c in _crates(cat))


def test_an_element_added_to_an_existing_template_takes_the_next_weight_of_its_series():
    cat = _cat()
    tpl = dict(cat.get("aaSystemTemplates")["HAWK AA System"])
    tpl = {
        **tpl,
        "elements": [*tpl["elements"], {"unit": "Hawk sr", "units": [{"angle": 90, "distance": 50, "heading": 90}]}],
    }
    lib.apply_template(cat, "HAWK AA System", tpl)
    el = cat.get("aaSystemTemplates")["HAWK AA System"]["elements"]
    assert el[0]["crateWeight"] == 1004.01
    assert el[1]["crateWeight"] == 1004.03
    assert len([c for c in _crates(cat) if c.get("_repairFor") == "HAWK AA System"]) == 1


def test_the_crate_of_a_removed_element_goes_when_no_other_template_uses_it():
    cat = _cat()
    hawk = cat.get("aaSystemTemplates")["HAWK AA System"]
    extra = {"unit": "Hawk sr", "crateWeight": 1004.02, "units": [{"angle": 90, "distance": 50, "heading": 90}]}
    lib.apply_template(cat, "HAWK AA System", {**hawk, "elements": [*hawk["elements"], extra]})
    cat.get("spawnableCrates")["SAM mid range"].append({"desc": "HAWK - All crates", "mixedSet": [1004.01, 1004.02]})
    lib.apply_template(cat, "HAWK AA System", {**hawk, "elements": list(hawk["elements"])})
    weights = [c.get("weight") for c in _crates(cat)]
    assert 1004.02 not in weights and 1004.01 in weights
    mixed = [c for c in _crates(cat) if "mixedSet" in c][0]
    assert mixed["mixedSet"] == [1004.01]


def test_a_crate_shared_with_another_template_stays():
    cat = _cat()
    hawk = cat.get("aaSystemTemplates")["HAWK AA System"]
    lib.apply_template(cat, "Twin", {**hawk})
    lib.apply_template(cat, "Twin", {**hawk, "elements": []})
    assert 1004.01 in [c.get("weight") for c in _crates(cat)]
    assert not [c for c in _crates(cat) if c.get("_repairFor") == "Twin"]


def test_a_refused_apply_changes_nothing():
    # Review 2026-12-27: the crate of a removed element must not go when the new elements find no free weight.
    cat = _cat()
    two = _tpl("Hawk ln", 1004.01)
    two["elements"].append(
        {"unit": "Hawk tr", "crateWeight": 1004.02, "units": [{"angle": 90, "distance": 50, "heading": 90}]}
    )
    lib.apply_template(cat, "HAWK AA System", two)
    crates = cat.get("spawnableCrates")["SAM mid range"]
    taken = {c.get("weight") for c in crates}
    for k in range(3, 100):
        w = round(1004 + k / 100, 2)
        if w not in taken:
            crates.append({"desc": f"x{k}", "weight": w, "cratesRequired": 1})
    before = cat.dumps()
    tpl = _tpl("Hawk ln", 1004.01)
    for unit in ("Hawk sr", "Hawk cwar"):
        tpl["elements"].append({"unit": unit, "units": [{"angle": 180, "distance": 50, "heading": 180}]})
    with pytest.raises(lib.SeriesFull):
        lib.apply_template(cat, "HAWK AA System", tpl)
    assert cat.dumps() == before
