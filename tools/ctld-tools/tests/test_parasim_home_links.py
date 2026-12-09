"""Every link to the animated troop parachute's mod leads to ParaSimNative's own page in the showcase.

ParaSimNative left its old repository: its home is its page in the showcase, with the installation steps, the direct
download of the latest release and the integration contract. A link to the old repository sends a reader to a place
that receives no more versions (DOC-PARASIM-HOME). This guard reads the README and the documentation, in English and in
French, as a reader's files: it fails, naming the file and the line, when the old address comes back or when a page
that must send a reader to the mod loses the new one. The CHANGELOG, the archive and the decision records are history
and are not read.
"""

import re
from pathlib import Path

import pytest

from ctld_tools.schema import Schema

REPO = Path(__file__).resolve().parents[3]

OLD_REPOSITORY = re.compile(r"github\.com/FullGas1/ParaSim\b")
MOD_PAGE = "https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative"

#: Every page that sends a reader to the mod, in both languages.
PAGES_WITH_THE_LINK = [
    "README.md",
    "docs/pilot/parachute.md",
    "docs/pilot/parachute.fr.md",
    "docs/pilot/troop-transport.md",
    "docs/pilot/troop-transport.fr.md",
    "docs/mission-maker/configuration.md",
    "docs/mission-maker/configuration.fr.md",
    "docs/developer/subsystems/troops-jtac.md",
    "docs/developer/subsystems/troops-jtac.fr.md",
]


def documents() -> list[Path]:
    """The files a reader opens: the README and every page of the documentation."""
    return [REPO / "README.md", *sorted((REPO / "docs").rglob("*.md"))]


def old_links(text: str) -> list[int]:
    """Numbers of the lines that send a reader to the old repository."""
    return [number for number, line in enumerate(text.splitlines(), start=1) if OLD_REPOSITORY.search(line)]


def link_texts_to_the_page(text: str) -> list[str]:
    """The words of every link that leads to the mod's page."""
    return re.findall(r"\[([^\]]*)\]\(" + re.escape(MOD_PAGE) + r"\)", text)


def test_no_document_sends_a_reader_to_the_old_repository():
    found = [
        f"{path.relative_to(REPO).as_posix()}:{number}"
        for path in documents()
        for number in old_links(path.read_text(encoding="utf-8"))
    ]
    assert not found, "link to the old ParaSim repository, use " + MOD_PAGE + " : " + ", ".join(found)


@pytest.mark.parametrize("page", PAGES_WITH_THE_LINK)
def test_each_page_that_mentions_the_mod_sends_a_reader_to_its_page(page):
    text = (REPO / page).read_text(encoding="utf-8")
    assert MOD_PAGE in text, f"{page} does not link to {MOD_PAGE}"


@pytest.mark.parametrize("page", PAGES_WITH_THE_LINK)
def test_a_link_to_the_mod_calls_it_by_its_real_name(page):
    text = (REPO / page).read_text(encoding="utf-8")
    old_name = [words for words in link_texts_to_the_page(text) if re.search(r"\bParaSim\b(?!Native)", words)]
    assert not old_name, f"{page}: the link text names the mod ParaSim, not ParaSimNative: {old_name}"


def test_no_setting_description_sends_a_reader_to_the_old_repository():
    """The descriptions of the settings, shown in ctld-tools in both languages, are read by the same guard."""
    path = REPO / "src" / "CTLD_config_schema.yaml"
    found = [f"{path.relative_to(REPO).as_posix()}:{number}" for number in old_links(path.read_text(encoding="utf-8"))]
    assert not found, "link to the old ParaSim repository, use " + MOD_PAGE + " : " + ", ".join(found)


def test_the_parachute_setting_is_described_with_the_mod_page_in_both_languages():
    schema = Schema.load(REPO / "src" / "CTLD_config_schema.yaml")
    for language in ("en", "fr"):
        description = schema.description("parachuteDescentRateTroops", language) or ""
        assert MOD_PAGE in description, f"parachuteDescentRateTroops.{language} does not carry {MOD_PAGE}"


def test_the_guard_sees_an_old_link_and_a_lost_one():
    """The checks above are not vacuous: they react to the cases they exist for."""
    assert old_links("a\nsee https://github.com/FullGas1/ParaSim/releases\nb") == [2]
    assert old_links(f"see [ParaSimNative mod]({MOD_PAGE})") == []
    assert link_texts_to_the_page(f"[mod ParaSim]({MOD_PAGE}) and [here]({MOD_PAGE})") == ["mod ParaSim", "here"]
    assert MOD_PAGE not in "no link at all"
