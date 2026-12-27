"""FEAT-AA-TEMPLATE-CRATES: the template editor's crate settings reach the configuration."""

from __future__ import annotations

import pytest

from ctld_tools import aa_library as lib
from ctld_tools.catalog import Catalog

YAML_ = """\
mm_facing:
  aaSystemTemplates:
    HAWK:
      side: 2
      elements:
      - {unit: Hawk ln, desc: Launcher, crateWeight: 1004.01}
      - {unit: Hawk sr, desc: Radar, crateWeight: 1004.02}
      - {unit: Hawk pcp, desc: PCP, noCrate: true}
  spawnableCrates:
    SAM mid range:
    - {unit: Hawk ln, desc: HAWK Launcher, weight: 1004.01, cratesRequired: 1, side: 2}
    - {unit: Hawk sr, desc: HAWK Radar, weight: 1004.02, cratesRequired: 1, side: 2}
    - {desc: HAWK - All crates, side: 2, mixedSet: [1004.01, 1004.02]}
    - {desc: HAWK Repair, weight: 1004.06, cratesRequired: 1, side: 2, _repairFor: HAWK}
    Support:
    - {unit: Ural-375, desc: Ammo, weight: 1001.01, cratesRequired: 1}
    - {desc: My mix, mixedSet: [1001.01, 1004.01]}
"""


def _cat() -> Catalog:
    return Catalog.loads(YAML_)


def _tpl(cat: Catalog, name: str = "HAWK") -> dict:
    return lib._plain(cat.get("aaSystemTemplates")[name])


def _crates(cat: Catalog) -> dict:
    return lib._plain(cat.get("spawnableCrates"))


def _by_weight(cat: Catalog, w: float) -> dict:
    return next(c for es in _crates(cat).values() for c in es if c.get("weight") == w)


def _sets(cat: Catalog) -> list[dict]:
    return [c for es in _crates(cat).values() for c in es if c.get("mixedSet") and c["desc"] != "My mix"]


def test_crates_per_set_is_written_to_the_crate_and_not_to_the_template():
    cat = _cat()
    tpl = _tpl(cat)
    tpl["elements"][1]["cratesPerSet"] = 2
    lib.apply_template(cat, "HAWK", tpl)
    assert _by_weight(cat, 1004.02)["cratesRequired"] == 2
    assert "cratesPerSet" not in _tpl(cat)["elements"][1]


def test_zero_crates_removes_the_crate_and_flags_the_element():
    cat = _cat()
    tpl = _tpl(cat)
    tpl["elements"][1]["cratesPerSet"] = 0
    lib.apply_template(cat, "HAWK", tpl)
    assert _tpl(cat)["elements"][1]["noCrate"] is True
    assert not any(c.get("weight") == 1004.02 for es in _crates(cat).values() for c in es)


def test_back_from_zero_creates_a_crate_with_the_count():
    cat = _cat()
    tpl = _tpl(cat)
    tpl["elements"][2]["cratesPerSet"] = 3
    lib.apply_template(cat, "HAWK", tpl)
    pcp = _tpl(cat)["elements"][2]
    assert "noCrate" not in pcp
    assert _by_weight(cat, pcp["crateWeight"])["cratesRequired"] == 3


def test_the_section_moves_every_crate_of_the_template_and_can_be_new():
    cat = _cat()
    tpl = _tpl(cat)
    tpl["section"] = "My SAM"
    lib.apply_template(cat, "HAWK", tpl)
    moved = _crates(cat)["My SAM"]
    assert {c.get("weight") for c in moved} >= {1004.01, 1004.02, 1004.06}
    assert any(c.get("mixedSet") for c in moved)
    assert [c["desc"] for c in _crates(cat)["SAM mid range"]] == []
    assert "section" not in _tpl(cat)


def test_without_the_settings_nothing_changes():
    cat = _cat()
    before = _crates(cat)
    lib.apply_template(cat, "HAWK", _tpl(cat))
    assert _crates(cat) == before


@pytest.mark.parametrize("counts,expected", [((1, 2), [1004.01, 1004.02, 1004.02])])
def test_all_crates_holds_one_complete_set_and_keeps_its_name(counts, expected):
    cat = _cat()
    tpl = _tpl(cat)
    tpl["elements"][0]["cratesPerSet"], tpl["elements"][1]["cratesPerSet"] = counts
    tpl["allCrates"] = True
    lib.apply_template(cat, "HAWK", tpl)
    (entry,) = _sets(cat)
    assert entry["desc"] == "HAWK - All crates"
    assert entry["mixedSet"] == expected


def test_unticked_removes_the_entry_and_leaves_the_mixes():
    cat = _cat()
    tpl = _tpl(cat)
    tpl["allCrates"] = False
    lib.apply_template(cat, "HAWK", tpl)
    assert _sets(cat) == []
    assert any(c.get("desc") == "My mix" for c in _crates(cat)["Support"])


def test_a_new_template_gets_the_entry_in_its_section():
    cat = _cat()
    tpl = {
        "side": 1,
        "section": "New",
        "allCrates": True,
        "elements": [{"unit": "Kub 2P25 ln", "desc": "Launcher", "cratesPerSet": 2}],
    }
    lib.apply_template(cat, "Mine", tpl)
    entry = next(c for c in _crates(cat)["New"] if c.get("mixedSet"))
    w = _tpl(cat, "Mine")["elements"][0]["crateWeight"]
    assert entry == {"desc": "Mine - All crates", "side": 1, "mixedSet": [w, w]}


def test_an_added_template_keeps_the_settings_and_is_offered_all_crates():
    cat = _cat()
    tpl = _tpl(cat)
    tpl["elements"][0]["cratesPerSet"] = 2
    tpl["section"] = "Dup"
    (name,) = lib.add_to_catalog(cat, {"HAWK": tpl})
    new = _tpl(cat, name)
    w0 = new["elements"][0]["crateWeight"]
    assert _by_weight(cat, w0)["cratesRequired"] == 2
    entry = next(c for c in _crates(cat)["Dup"] if c.get("mixedSet"))
    assert entry["mixedSet"].count(w0) == 2
    assert "section" not in new and "allCrates" not in new and "cratesPerSet" not in new["elements"][0]


def test_an_old_library_template_gets_one_crate_each():
    cat = _cat()
    (name,) = lib.add_to_catalog(cat, {"HAWK": _tpl(cat)})
    w0 = _tpl(cat, name)["elements"][0]["crateWeight"]
    assert _by_weight(cat, w0)["cratesRequired"] == 1


def test_delete_removes_the_template_and_its_crates_only():
    cat = _cat()
    (name,) = lib.add_to_catalog(cat, {"HAWK": _tpl(cat)})
    lib.delete_template(cat, name)
    assert name not in cat.get("aaSystemTemplates")
    assert _crates(cat) == _crates(_cat()) | {}


def test_the_optional_crate_goes_to_the_first_template_that_has_the_unit():
    cat = _cat()
    cat.set(
        "spawnableCrates",
        {**_crates(cat), "Opt": [{"unit": "Hawk pcp", "weight": 1004.04, "cratesRequired": 1, "side": 2}]},
    )
    (copy_name,) = lib.add_to_catalog(cat, {"HAWK": _tpl(cat)})
    for name in (copy_name, "HAWK"):
        tpl = _tpl(cat, name)
        tpl["elements"][2]["cratesPerSet"] = 1
        lib.apply_template(cat, name, tpl)
    assert _tpl(cat, "HAWK")["elements"][2]["crateWeight"] == 1004.04
    assert _tpl(cat, copy_name)["elements"][2]["crateWeight"] != 1004.04


def test_a_section_change_that_would_split_a_mixed_set_is_refused():
    cat = _cat()
    crates = _crates(cat)
    crates["SAM mid range"] += [
        {"unit": "Hawk pcp", "weight": 1004.04},
        {"desc": "With PCP", "mixedSet": [1004.01, 1004.04]},
    ]
    cat.set("spawnableCrates", crates)
    before = _crates(cat)
    tpl = _tpl(cat)
    tpl["section"] = "Other"
    with pytest.raises(lib.SetInTheWay, match="With PCP"):
        lib.apply_template(cat, "HAWK", tpl)
    assert _crates(cat) == before


def test_a_shipped_optional_crate_survives_a_return_to_zero():
    cat = _cat()
    crates = _crates(cat)
    crates["SAM mid range"].append({"unit": "Hawk pcp", "weight": 1004.04, "cratesRequired": 1, "side": 2})
    cat.set("spawnableCrates", crates)
    shipped = Catalog.loads(cat.dumps())
    for n in (2, 0):
        tpl = _tpl(cat)
        tpl["elements"][2]["cratesPerSet"] = n
        tpl["allCrates"] = True
        lib.apply_template(cat, "HAWK", tpl, shipped=shipped)
    assert _by_weight(cat, 1004.04)["cratesRequired"] == 1
    assert "crateWeight" not in _tpl(cat)["elements"][2]
    (entry,) = _sets(cat)
    assert entry["mixedSet"] == [1004.01, 1004.02]
