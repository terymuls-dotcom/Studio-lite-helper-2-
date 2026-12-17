#!/usr/bin/env python3
"""Dependency-free structural checks for Stage 1 JSON and SQLite contracts."""
from __future__ import annotations

import json
import pathlib
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]

JSON_FILES = [
    "config/studio-lite.config.json",
    "config/ai-apps.manifest.json",
    "config/keybinds.json",
    "config/mobile-capabilities.json",
    "config/sync.config.json",
    "shared-schemas/app-config.schema.json",
    "shared-schemas/project.schema.json",
    "shared-schemas/protocol-envelope.schema.json",
]


def main() -> int:
    parsed: dict[str, object] = {}
    for relative in JSON_FILES:
        path = ROOT / relative
        with path.open("r", encoding="utf-8") as stream:
            parsed[relative] = json.load(stream)

    config = parsed["config/studio-lite.config.json"]
    assert isinstance(config, dict)
    assert config["schemaVersion"] == 1
    assert config["network"]["listenOnLan"] is False
    assert config["network"]["requirePairing"] is True
    assert config["features"]["telemetryEnabled"] is False

    clients = parsed["config/ai-apps.manifest.json"]["clients"]
    assert {client["id"] for client in clients} == {"gemini", "claude", "chatgpt"}
    assert parsed["config/ai-apps.manifest.json"]["policy"]["developerApiKeysAllowed"] is False

    migration = (ROOT / "state-store/migrations/0001_initial.sql").read_text(encoding="utf-8")
    connection = sqlite3.connect(":memory:")
    try:
        connection.executescript(migration)
        tables = {
            row[0] for row in connection.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            )
        }
        required = {
            "schema_migrations", "projects", "project_revisions", "devices",
            "pairings", "sync_cursors", "pending_operations", "audit_events",
        }
        assert required.issubset(tables), f"missing tables: {required - tables}"
        assert connection.execute("PRAGMA foreign_keys").fetchone()[0] == 1
    finally:
        connection.close()

    print(f"Stage 1 checks passed: {len(JSON_FILES)} JSON files and SQLite migration.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (AssertionError, OSError, json.JSONDecodeError, sqlite3.Error) as error:
        print(f"Stage 1 validation failed: {error}", file=sys.stderr)
        raise SystemExit(1)
