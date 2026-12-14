"""`.github/workflows/docs.yml` lets only stable tags decide what `latest` and the site root show.

A `latest` *version* (once deployed from `master`) made every later stable tag fail with "alias 'latest'
already specified as a version", and no release from 2.1.0 to 2.2.1 got its pages online
(FIX-DOCS-RELEASE-PUBLISH). The deployment itself can only be seen on GitHub; this pins what the file says.
"""

import shlex
from pathlib import Path

from ruamel.yaml import YAML

REPO = Path(__file__).resolve().parents[3]
WORKFLOW = REPO / ".github" / "workflows" / "docs.yml"


def _steps() -> list[dict]:
    workflow = YAML(typ="safe").load(WORKFLOW.read_text(encoding="utf-8"))
    return [step for job in workflow["jobs"].values() for step in job["steps"]]


def _mike_calls(step: dict, command: str) -> list[list[str]]:
    """The positional arguments of every `mike <command>` line of a step's script."""
    calls = []
    for line in step.get("run", "").splitlines():
        words = shlex.split(line, comments=True)
        if words[:2] == ["mike", command]:
            calls.append([w for w in words[2:] if not w.startswith("-")])
    return calls


def _deploying(ref_test: str) -> list[dict]:
    return [s for s in _steps() if _mike_calls(s, "deploy") and ref_test in s.get("if", "")]


def test_no_step_deploys_latest_as_a_version():
    for step in _steps():
        for args in _mike_calls(step, "deploy"):
            assert args[0] != "latest", f"{step['name']} deploys `latest` as a version"


def test_master_publishes_nothing():
    assert _deploying("refs/heads/master") == []


def test_develop_publishes_dev_without_setting_the_default():
    (step,) = _deploying("refs/heads/develop")
    assert [args[0] for args in _mike_calls(step, "deploy")] == ["dev"]
    assert _mike_calls(step, "set-default") == []


def test_only_the_tag_step_sets_the_default_and_it_is_latest():
    setting = [s for s in _steps() if _mike_calls(s, "set-default")]
    assert len(setting) == 1
    assert "refs/tags/published-v" in setting[0]["if"]
    assert _mike_calls(setting[0], "set-default") == [["latest"]]


def test_the_tag_step_publishes_an_rc_alone_and_a_stable_with_latest():
    (step,) = _deploying("refs/tags/published-v")
    assert sorted(_mike_calls(step, "deploy")) == [["$version"], ["$version", "latest"]]
