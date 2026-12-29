"""Guard of the CTLD AA templates as they have been delivered.

ctld-tools 2.4.0 copied the CTLD templates into the mission maker's folder. Such a copy is told apart from the
mission maker's own template only because it equals the CTLD one. Changing a CTLD template without teaching
ctld-tools the previous version would turn every old copy into "my template", which always wins over CTLD's.
"""

from __future__ import annotations

import json
from pathlib import Path

from ctld_tools import aa_library
from ctld_tools.catalog import Catalog

REPO = Path(__file__).resolve().parents[3]
DELIVERED = Path(__file__).parent / "data" / "aa_shipped_templates.json"

HOW_TO = (
    "A CTLD AA template changed. Copies of the previous version may sit in mission makers' folders: make "
    "aa_library.my_entries and shipped_stars recognise the previous version as a CTLD copy, then update {file}."
)


def shipped_templates() -> dict[str, dict]:
    catalog = Catalog.load(REPO / "src" / "CTLD_config.yaml")
    templates = json.loads(json.dumps(catalog.get("aaSystemTemplates")))
    crates = json.loads(json.dumps(catalog.get("spawnableCrates")))
    return aa_library.with_crate_settings(templates, crates)


def test_the_ctld_aa_templates_are_those_already_delivered():
    delivered = json.loads(DELIVERED.read_text(encoding="utf-8"))
    current = shipped_templates()
    message = HOW_TO.format(file=DELIVERED.name)
    assert sorted(current) == sorted(delivered), message
    assert [n for n in current if not aa_library.same(current[n], delivered[n])] == [], message
