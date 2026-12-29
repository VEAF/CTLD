"""The local web server's defences against a page reached from the open web.

Two independent checks, covering different gaps (see `ctld_tools/web/app.py`):
- `TrustedHostMiddleware` rejects any `Host` other than 127.0.0.1/localhost, always on;
- `_TokenGuard` additionally requires a per-run secret, but only once one is set on
  `app.state` — unset here and in every other test module, so it stays out of their way.
"""

import pytest
from fastapi.testclient import TestClient

from ctld_tools.web.app import app


@pytest.fixture
def client():
    return TestClient(app, base_url="http://127.0.0.1")


def test_trusted_host_accepts_loopback(client):
    assert client.get("/api/health").status_code == 200


def test_trusted_host_rejects_a_foreign_name(client):
    foreign = TestClient(app, base_url="http://evil.example")
    assert foreign.get("/api/health").status_code == 400


@pytest.fixture
def with_token(client):
    app.state.api_token = "the-right-token"
    yield "the-right-token"
    del app.state.api_token


def test_health_stays_open_without_the_token(client, with_token):
    assert client.get("/api/health").status_code == 200


def test_api_call_without_the_token_is_refused(client, with_token):
    assert client.get("/api/defaults").status_code == 403


def test_api_call_with_the_wrong_token_is_refused(client, with_token):
    resp = client.get("/api/defaults", headers={"X-CTLD-Token": "not-it"})
    assert resp.status_code == 403


def test_api_call_with_the_right_token_goes_through(client, with_token):
    resp = client.get("/api/defaults", headers={"X-CTLD-Token": with_token})
    assert resp.status_code == 200


def test_no_token_set_leaves_the_api_open(client):
    """The default (dev server, every other test module): unset means unenforced."""
    assert client.get("/api/defaults").status_code == 200
