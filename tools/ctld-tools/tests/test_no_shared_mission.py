"""No ctld-tools test opens the developer's mission folder (FIX-TEST-SHARED-STATE).

`missions/Test_CTLDNEXT_01.miz` is the developer's live-test mission: he opens it in DCS and re-exports it with
ctld-tools, which installs the engine and the sounds. A test that reads it passes in CI (the committed file) and fails
on his machine (the re-exported one). The tests use their own frozen copy, `tests/data/mission_fixture.miz`; this
guard keeps them there.
"""

import re
from pathlib import Path

TESTS = Path(__file__).resolve().parent
_SHARED_MISSION = re.compile(r"""["']missions["']|missions/""")


def find_references(tests_dir: Path = TESTS) -> list[str]:
    """`file:line: text` for every line of a test file that refers to the developer's mission folder."""
    found: list[str] = []
    for path in sorted(tests_dir.glob("*.py")):
        if path.name == Path(__file__).name:
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
            if _SHARED_MISSION.search(line):
                found.append(f"{path.name}:{number}: {line.strip()}")
    return found


def test_no_test_refers_to_the_developers_mission_folder():
    assert find_references() == []


def test_the_guard_names_the_file_and_the_line(tmp_path):
    (tmp_path / "test_example.py").write_text('MIZ = REPO / "missions" / "X.miz"\n', encoding="utf-8")
    assert find_references(tmp_path) == ['test_example.py:1: MIZ = REPO / "missions" / "X.miz"']
