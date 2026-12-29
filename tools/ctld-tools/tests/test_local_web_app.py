"""Host and header handling of the local web app."""

import pytest
from fastapi.testclient import TestClient

from ctld_tools.web.app import app


@pytest.fixture
def client():
    return TestClient(app, base_url="http://127.0.0.1")


def test_local_host_name_is_served(client):
    assert client.get("/api/health").status_code == 200


def test_other_host_name_gets_400(client):
    other = TestClient(app, base_url="http://other.example")
    assert other.get("/api/health").status_code == 400


@pytest.fixture
def run_value(client):
    app.state.api_token = "run-value"
    yield "run-value"
    del app.state.api_token


def test_health_needs_no_header(client, run_value):
    assert client.get("/api/health").status_code == 200


def test_missing_header_gets_403(client, run_value):
    assert client.get("/api/defaults").status_code == 403


def test_other_header_value_gets_403(client, run_value):
    resp = client.get("/api/defaults", headers={"X-CTLD-Token": "other"})
    assert resp.status_code == 403


def test_run_value_is_accepted(client, run_value):
    resp = client.get("/api/defaults", headers={"X-CTLD-Token": run_value})
    assert resp.status_code == 200


def test_dev_loop_needs_no_header(client):
    assert client.get("/api/defaults").status_code == 200
