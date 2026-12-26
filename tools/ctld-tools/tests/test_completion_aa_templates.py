"""FEAT-AA-SYSTEM-TEMPLATES ticket 02: opening a configuration older than catalogue 2.9.0.

It has no aaSystemTemplates and may set aaLaunchers. Completion adds the default templates, with the launcher
count of its aaLaunchers for the systems that setting used to size, and drops aaLaunchers (decision c).
"""

from __future__ import annotations

from pathlib import Path

from ctld_tools.catalog import Catalog
from ctld_tools.completion import complete

REPO = Path(__file__).resolve().parents[3]
DEFAULT_YAML = REPO / "src" / "CTLD_config.yaml"
SINCE = {"aaSystemTemplates": "2.9.0"}


def _old(launchers: int | None) -> Catalog:
    cat = Catalog.load(DEFAULT_YAML)
    cat.remove("aaSystemTemplates")
    cat.set("configVersion", "2.8.0")
    if launchers is not None:
        cat.add_setting("aaLaunchers", launchers, section="advanced")
    return cat


def _launchers(cat: Catalog, name: str) -> int:
    for el in cat.get("aaSystemTemplates")[name]["elements"]:
        if el.get("launcher"):
            return len(el["units"])
    raise AssertionError(name)


def test_an_older_configuration_gets_the_default_templates():
    cat = _old(None)
    complete(cat, Catalog.load(DEFAULT_YAML), SINCE)
    assert len(cat.get("aaSystemTemplates")) == 6
    assert _launchers(cat, "HAWK AA System") == 3


def test_its_aa_launchers_sizes_the_four_systems_and_is_dropped():
    cat = _old(5)
    complete(cat, Catalog.load(DEFAULT_YAML), SINCE)
    for name in ("HAWK AA System", "NASAMS AA System", "BUK AA System", "KUB AA System"):
        assert _launchers(cat, name) == 5, name
    assert _launchers(cat, "Patriot AA System") == 8
    assert _launchers(cat, "S-300 AA System") == 1
    assert not cat.has("aaLaunchers")


def test_a_current_configuration_keeps_its_templates_untouched():
    cat = Catalog.load(DEFAULT_YAML)
    before = _launchers(cat, "HAWK AA System")
    complete(cat, Catalog.load(DEFAULT_YAML), SINCE)
    assert _launchers(cat, "HAWK AA System") == before
