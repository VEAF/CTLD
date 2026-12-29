"""Guard of the CTLD AA templates as they have been delivered.

ctld-tools 2.4.0 copied the CTLD templates into the mission maker's folder. Such a copy is told apart from the
mission maker's own template only because it equals the CTLD one. Changing a CTLD template without teaching
ctld-tools the previous version would turn every old copy into "my template", which always wins over CTLD's.
"""

from __future__ import annotations

import json
from pathlib import Path

import pytest

from ctld_tools import aa_library
from ctld_tools.catalog import Catalog

REPO = Path(__file__).resolve().parents[3]
DELIVERED = Path(__file__).parent / "data" / "aa_shipped_templates.json"


def shipped_templates() -> dict[str, dict]:
    catalog = Catalog.load(REPO / "src" / "CTLD_config.yaml")
    templates = json.loads(json.dumps(catalog.get("aaSystemTemplates")))
    crates = json.loads(json.dumps(catalog.get("spawnableCrates")))
    return aa_library.with_crate_settings(templates, crates)


def delivered_versions() -> list[tuple[str, dict]]:
    delivered = json.loads(DELIVERED.read_text(encoding="utf-8"))
    return [(name, tpl) for name, versions in delivered.items() for tpl in versions]


def as_seeded(template: dict) -> dict:
    """The template without the crate settings: the form ctld-tools 2.4.0 first wrote into the folder."""
    raw = {k: v for k, v in template.items() if k not in ("section", "allCrates")}
    raw["elements"] = [{k: v for k, v in e.items() if k != "cratesPerSet"} for e in raw["elements"]]
    return raw


def test_the_current_ctld_aa_templates_are_recorded():
    delivered = json.loads(DELIVERED.read_text(encoding="utf-8"))
    missing = [
        name
        for name, tpl in shipped_templates().items()
        if not any(aa_library.same(tpl, old) for old in delivered.get(name, []))
    ]
    assert missing == [], f"New or changed CTLD AA template: ADD it to {DELIVERED.name}, never replace a version."


@pytest.mark.parametrize("form", [as_seeded, dict], ids=["seeded", "saved"])
def test_a_copy_of_any_delivered_version_is_not_the_mission_makers(tmp_path, form):
    current = shipped_templates()
    mine = []
    for i, (name, template) in enumerate(delivered_versions()):
        folder = tmp_path / str(i)
        folder.mkdir()
        aa_library._write(folder, name, form(template), "2.4.0", True)
        mine += aa_library.my_entries(folder, current)
        # Its default-set tick still makes the CTLD template a favourite.
        if name not in aa_library.shipped_stars(tmp_path / "settings.json", folder, current):
            mine.append(name)
    assert mine == [], (
        "Copies of a delivered CTLD AA template may sit in mission makers' folders and would now win over CTLD's: "
        "make aa_library.my_entries and shipped_stars recognise the previous version."
    )
