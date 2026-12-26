"""FEAT-AA-SYSTEM-TEMPLATES ticket 06: the datamine air defence roles agree with the shipped templates."""

from __future__ import annotations

from ctld_tools import resources
from ctld_tools.catalog import Catalog
from ctld_tools.datamine import aa_roles

# CTLD 2 parity, kept on purpose: the second S-300 TEL comes with the site (no crate) and is not rearmed as a launcher.
NOT_LAUNCHER_IN_CTLD2 = {("S-300 AA System", "S-300PS 5P85D ln")}


def test_every_launcher_and_traverse_of_the_default_templates_matches_the_datamine():
    roles = aa_roles()
    templates = Catalog.load(resources.default_catalog_path()).get("aaSystemTemplates")
    for name, tpl in templates.items():
        for el in tpl["elements"]:
            role = roles.get(el["unit"], {"launcher": False, "radar": False, "traverse": 360})
            if (name, el["unit"]) not in NOT_LAUNCHER_IN_CTLD2:
                assert bool(el.get("launcher")) == role["launcher"], (name, el["unit"])
            assert el.get("traverse", 360) == role["traverse"], (name, el["unit"])
            if el.get("radar"):
                assert role["radar"], (name, el["unit"])


def test_the_patriot_sectors():
    assert aa_roles()["Patriot str"] == {"launcher": False, "radar": True, "traverse": 110}
    assert aa_roles()["SA-11 Buk LN 9A310M1"]["radar"] is True
