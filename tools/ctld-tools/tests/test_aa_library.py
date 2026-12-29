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


def test_saving_writes_my_templates_only(tmp_path):
    folder = tmp_path / "lib"
    mine = _tpl("Hawk sr", 1004.02)
    assert lib.save(folder, {**DEFAULTS, "My HAWK": mine}, DEFAULTS, "2.9.0", False) == []
    assert set(lib.entries(folder)) == {"My HAWK"}
    data = YAML(typ="safe").load((folder / "My HAWK.yaml").read_text(encoding="utf-8"))
    assert data["name"] == "My HAWK" and data["formatVersion"] == "2.9.0" and data["defaultSet"] is False
    assert "active" not in data


def test_saving_does_not_change_a_file_without_asking(tmp_path):
    folder = tmp_path / "lib"
    lib.save(folder, {"My HAWK": _tpl("Hawk ln", 1004.01)}, DEFAULTS, "2.9.0", False)
    lib.set_default(folder, "My HAWK", True)
    other = {"My HAWK": _tpl("Hawk sr", 1004.01), "Second": _tpl("Kub 2P25 ln", 1004.3)}
    assert lib.save(folder, other, DEFAULTS, "2.9.0", False) == ["My HAWK"]
    assert set(lib.entries(folder)) == {"My HAWK"}
    assert lib.save(folder, other, DEFAULTS, "2.9.0", True) == []
    entry = lib.entries(folder)["My HAWK"]
    assert entry["template"]["elements"][0]["unit"] == "Hawk sr" and entry["defaultSet"] is True


def test_a_file_in_the_way_is_never_replaced_without_asking(tmp_path):
    # Review: another name inside, unreadable YAML, or another case of letters all ended in a silent overwrite.
    folder = tmp_path / "lib"
    lib._write(folder, "Other", _tpl("Hawk ln", 1004.01), "2.9.0", False, folder / "trial.yaml")
    (folder / "broken.yaml").write_text("{ not yaml", encoding="utf-8")
    before = {f.name: f.read_bytes() for f in folder.glob("*.yaml")}
    new = {"trial": _tpl("x", 1004.5), "broken": _tpl("y", 1004.6)}
    assert lib.save(folder, new, DEFAULTS, "2.9.0", False) == ["broken", "trial"]
    assert {f.name: f.read_bytes() for f in folder.glob("*.yaml")} == before


def test_two_names_that_differ_only_by_their_capitals_are_refused(tmp_path):
    with pytest.raises(ValueError):
        lib.save(tmp_path, {"Sam": _tpl("x", 1.0), "sam": _tpl("y", 2.0)}, DEFAULTS, "2.9.0", False)
    assert not list(tmp_path.glob("*.yaml"))


def test_a_template_is_written_back_to_the_file_it_came_from(tmp_path):
    folder = tmp_path / "lib"
    lib._write(folder, "Mine", _tpl("Hawk ln", 1004.01), "2.9.0", False, folder / "old name.yaml")
    lib.set_default(folder, "Mine", True)
    assert lib.save(folder, {"Mine": _tpl("Hawk sr", 1004.01)}, DEFAULTS, "2.9.0", True) == []
    assert [f.name for f in folder.glob("*.yaml")] == ["old name.yaml"]
    assert lib.entries(folder)["Mine"]["defaultSet"] is True


def test_a_crate_setting_the_file_does_not_have_is_saved(tmp_path):
    folder = tmp_path / "lib"
    lib.save(folder, {"Mine": _tpl("Hawk ln", 1004.01)}, DEFAULTS, "2.9.0", False)
    more = {**_tpl("Hawk ln", 1004.01), "section": "SAM"}
    assert lib.save(folder, {"Mine": more}, DEFAULTS, "2.9.0", False) == ["Mine"]
    assert lib.save(folder, {"Mine": more}, DEFAULTS, "2.9.0", True) == []
    assert lib.entries(folder)["Mine"]["template"]["section"] == "SAM"


def test_an_element_does_not_take_another_units_crate():
    cat = _cat()
    lib.apply_template(cat, "HAWK AA System", _tpl("Hawk ln", 1004.01))
    other = {c.get("weight") for c in _crates(cat) if c.get("unit") != "Hawk ln"} - {None}
    foreign = sorted(other)[0]
    lib.apply_template(cat, "HAWK AA System", _tpl("Some radar", foreign))
    el = cat.get("aaSystemTemplates")["HAWK AA System"]["elements"][0]
    assert el["crateWeight"] != foreign


def test_the_tick_and_the_crate_weight_do_not_make_a_template_different():
    a = _tpl("Hawk ln", 1004.01)
    b = {**_tpl("Hawk ln", 1004.55), "active": False, "section": "SAM", "allCrates": True}
    assert lib.same(a, b)
    assert not lib.same(a, _tpl("Hawk sr", 1004.01))
    two = {**a, "elements": [{**a["elements"][0], "cratesPerSet": 2}]}
    one = {**a, "elements": [{**a["elements"][0], "cratesPerSet": 1}]}
    assert not lib.same(two, one)


def test_a_copy_left_by_an_earlier_version_is_not_mine_and_passes_its_star_on(tmp_path):
    folder, settings = tmp_path / "lib", tmp_path / "settings.json"
    lib._write(folder, "HAWK AA System", DEFAULTS["HAWK AA System"], "2.9.0", True)
    lib._write(folder, "KUB AA System", _tpl("Kub 1S91 str", 1004.21), "2.9.0", True)
    before = {f.name: f.read_bytes() for f in folder.glob("*.yaml")}
    assert set(lib.my_entries(folder, DEFAULTS)) == {"KUB AA System"}
    assert lib.shipped_stars(settings, folder, DEFAULTS) == {"HAWK AA System"}
    lib.set_shipped_star(settings, "HAWK AA System", False)
    assert lib.shipped_stars(settings, folder, DEFAULTS) == set()
    assert {f.name: f.read_bytes() for f in folder.glob("*.yaml")} == before


def test_a_name_that_is_not_a_file_name_is_refused(tmp_path):
    with pytest.raises(ValueError):
        lib.save(tmp_path, {"a/b": _tpl("x", 1.0)}, DEFAULTS, "2.9.0", False)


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
