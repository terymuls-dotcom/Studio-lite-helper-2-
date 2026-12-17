PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS schema_migrations (
  version INTEGER PRIMARY KEY NOT NULL,
  applied_at TEXT NOT NULL,
  checksum TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS projects (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 120),
  kind TEXT NOT NULL CHECK(kind IN ('ROBLOX_EXPERIENCE', 'ASSET_LIBRARY')),
  revision INTEGER NOT NULL DEFAULT 0 CHECK(revision >= 0),
  descriptor_json TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS devices (
  id TEXT PRIMARY KEY NOT NULL,
  display_name TEXT NOT NULL,
  platform TEXT NOT NULL CHECK(platform IN ('windows', 'macos', 'android', 'ios', 'ipados')),
  created_at TEXT NOT NULL,
  last_seen_at TEXT
);

CREATE TABLE IF NOT EXISTS project_revisions (
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  revision INTEGER NOT NULL CHECK(revision >= 0),
  descriptor_json TEXT NOT NULL,
  change_summary TEXT NOT NULL,
  actor_device_id TEXT REFERENCES devices(id),
  created_at TEXT NOT NULL,
  PRIMARY KEY(project_id, revision)
);

CREATE TABLE IF NOT EXISTS pairings (
  id TEXT PRIMARY KEY NOT NULL,
  device_id TEXT NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
  public_key_fingerprint TEXT NOT NULL,
  scopes_json TEXT NOT NULL,
  created_at TEXT NOT NULL,
  revoked_at TEXT
);

CREATE TABLE IF NOT EXISTS sync_cursors (
  device_id TEXT NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  last_acked_revision INTEGER NOT NULL DEFAULT 0 CHECK(last_acked_revision >= 0),
  updated_at TEXT NOT NULL,
  PRIMARY KEY(device_id, project_id)
);

CREATE TABLE IF NOT EXISTS pending_operations (
  operation_id TEXT PRIMARY KEY NOT NULL,
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  actor_device_id TEXT REFERENCES devices(id),
  base_revision INTEGER NOT NULL CHECK(base_revision >= 0),
  schema_version INTEGER NOT NULL,
  operation_type TEXT NOT NULL,
  payload_json TEXT NOT NULL,
  payload_sha256 TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN ('PENDING', 'APPLIED', 'CONFLICT', 'REJECTED')),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_pending_operations_project_status
  ON pending_operations(project_id, status, created_at);

CREATE TABLE IF NOT EXISTS audit_events (
  event_id TEXT PRIMARY KEY NOT NULL,
  project_id TEXT REFERENCES projects(id) ON DELETE SET NULL,
  actor_device_id TEXT REFERENCES devices(id) ON DELETE SET NULL,
  event_type TEXT NOT NULL,
  resource_type TEXT,
  resource_id TEXT,
  outcome TEXT NOT NULL CHECK(outcome IN ('ALLOWED', 'DENIED', 'FAILED')),
  details_redacted_json TEXT NOT NULL,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_audit_events_created_at
  ON audit_events(created_at);
