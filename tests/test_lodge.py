from datetime import datetime, timezone
from pathlib import Path

import pytest
import yaml

from scripts import databases, lodge


def kustomization(name, dependencies=()):
    return {"apiVersion": "kustomize.toolkit.fluxcd.io/v1", "kind": "Kustomization",
            "metadata": {"name": name}, "spec": {"path": f"./kubernetes/{name}",
            "dependsOn": [{"name": dependency} for dependency in dependencies]}}


def test_dependency_gate_rejects_cycles_and_missing_dependencies():
    with pytest.raises(ValueError, match="cycle"):
        lodge.check_dependencies({"a": kustomization("a", ["b"]), "b": kustomization("b", ["a"])})
    with pytest.raises(ValueError, match="not in the production graph"):
        lodge.check_dependencies({"a": kustomization("a", ["missing"])})
    lodge.check_dependencies({"a": kustomization("a"), "b": kustomization("b", ["a"])})


def test_public_inventory_excludes_payloads_and_terraform_values(tmp_path, monkeypatch):
    monkeypatch.setattr(lodge, "ROOT", tmp_path)
    module = tmp_path / "terraform/example"
    module.mkdir(parents=True)
    (module / "main.tf").write_text('''
terraform { backend "local" { path = "PRIVATE_CANARY" } }
resource "example_thing" "one" { password = "PRIVATE_CANARY" }
''')
    (tmp_path / "ansible/playbooks").mkdir(parents=True)
    payload = "PRIVATE_CANARY"
    objects = [
        kustomization("apps"),
        {"kind": "Secret", "metadata": {"name": payload}, "data": {"password": payload}},
        {"kind": "ConfigMap", "metadata": {"name": payload}, "data": {"services.yaml": payload}},
        {"kind": "Deployment", "metadata": {"name": "native"}, "spec": {"replicas": 1,
            "template": {"spec": {"containers": [{"image": "example:v1", "env": [{"name": "TOKEN", "value": payload}]}]}}}},
        {"kind": "HelmRelease", "metadata": {"name": "example"}, "spec": {
            "chart": {"spec": {"chart": "example", "version": "1.0"}},
            "values": {"password": payload, "env": {"TOKEN": payload}}}},
    ]
    content = lodge.inventory({"kubernetes/apps": objects})
    assert payload not in content
    assert "example_thing (1)" in content
    assert "1.0" in content
    assert "example:v1" in content


def test_backup_age_distinguishes_missing_and_stale():
    now = datetime(2026, 12, 20, tzinfo=timezone.utc)
    assert lodge.backup_age("", now) is None
    assert lodge.backup_age("invalid", now) is None
    assert lodge.backup_age("2026-12-19T00:00:00Z", now) == 1
    assert lodge.backup_age("2026-12-01T00:00:00Z", now) == 19


def declaration(tmp_path: Path, name="example", resource="example", db_name="example"):
    path = tmp_path / f"{name}.yaml"
    path.write_text(yaml.safe_dump({"role": {"name": name, "login": True,
                    "passwordSecret": {"name": f"{name}-db-secret"}},
                    "databases": [{"metadataName": resource, "name": db_name}]}))
    return path


def test_generated_database_retains_data_and_keeps_owner_and_sql_name(tmp_path):
    source = declaration(tmp_path, "airbyte", "temporal-visibility", "temporal_visibility")
    result = databases.generate([source])
    obj = yaml.safe_load(result["databases.yaml"])
    assert obj["metadata"] == {"name": "temporal-visibility", "namespace": "cnpg-apps"}
    assert obj["spec"] == {"name": "temporal_visibility", "owner": "airbyte",
                           "cluster": {"name": "apps-cluster"}, "databaseReclaimPolicy": "retain"}


def test_generator_refuses_duplicate_database_names_and_empty_inventory(tmp_path):
    a = declaration(tmp_path, "one")
    b = declaration(tmp_path, "two", "another-resource", "example")
    with pytest.raises(ValueError, match="Duplicate database"):
        databases.generate([a, b])
    with pytest.raises(ValueError, match="empty"):
        databases.generate([])


def test_new_app_can_declare_cluster_side_credentials_without_password_values(tmp_path):
    source = declaration(tmp_path)
    value = yaml.safe_load(source.read_text())
    value["credentials"] = {"item": "example", "usernameProperty": "DB_USER", "passwordProperty": "DB_PASSWORD"}
    source.write_text(yaml.safe_dump(value))
    obj = yaml.safe_load(databases.generate([source])["app-secrets.generated.yaml"])
    assert obj["metadata"]["namespace"] == "cnpg-apps"
    assert obj["spec"]["target"]["name"] == "example-db-secret"
    assert obj["spec"]["data"] == [
        {"secretKey": "username", "remoteRef": {"key": "example/DB_USER"}},
        {"secretKey": "password", "remoteRef": {"key": "example/DB_PASSWORD"}},
    ]


def test_export_uses_an_explicit_allowlist(tmp_path, monkeypatch):
    monkeypatch.setattr(lodge, "ROOT", tmp_path)
    docs = tmp_path / "docs"
    for relative in ["reference/deployment-inventory.md", "reference/app-databases.md",
                     "runbooks/change-workflow.md", "runbooks/backup-and-restore.md", "runbooks/home-assistant.md"]:
        source = docs / relative
        source.parent.mkdir(parents=True, exist_ok=True)
        source.write_text("publishable")
    (docs / "private-notes.md").write_text("PRIVATE_CANARY")
    destination = tmp_path / "astro-content"
    destination.mkdir()
    lodge.export_docs(destination)
    assert len(list(destination.rglob("*.md"))) == 5
    assert all("PRIVATE_CANARY" not in file.read_text() for file in destination.rglob("*.md"))
