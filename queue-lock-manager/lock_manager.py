"""SQLite reference queue lock manager with mutation-boundary enforcement.

This module is intentionally storage-only: guarded mutations must be SQL work
performed using the same connection/transaction. Never call external services
or Roblox APIs from inside the transaction callback.
"""
from __future__ import annotations
import sqlite3
import time
from contextlib import contextmanager
from pathlib import Path
from typing import Callable, TypeVar

T = TypeVar("T")

SCHEMA = """
PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS jobs (
  id TEXT PRIMARY KEY,
  agent TEXT NOT NULL,
  state TEXT NOT NULL CHECK(state IN
    ('DRAFT','QUEUED','WAITING_FOR_LOCK','LOCK_ACQUIRED','RUNNING',
     'VERIFYING','COMPLETED','FAILED','CANCELLED','DEAD_LETTER')),
  priority INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS resource_locks (
  scope TEXT NOT NULL,
  resource TEXT NOT NULL,
  owner_job TEXT NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  owner_agent TEXT NOT NULL,
  acquired_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  PRIMARY KEY(scope, resource)
);
CREATE INDEX IF NOT EXISTS idx_jobs_schedule ON jobs(state, priority DESC, created_at);
"""

class LockConflict(RuntimeError):
    pass

class LockLost(RuntimeError):
    pass

class QueueLockManager:
    def __init__(self, database: str | Path):
        self.database = str(database)
        with self.connect() as db:
            db.executescript(SCHEMA)

    def connect(self) -> sqlite3.Connection:
        db = sqlite3.connect(self.database, timeout=10, isolation_level=None)
        db.row_factory = sqlite3.Row
        db.execute("PRAGMA foreign_keys=ON")
        db.execute("PRAGMA busy_timeout=10000")
        return db

    @contextmanager
    def transaction(self):
        db = self.connect()
        try:
            db.execute("BEGIN IMMEDIATE")
            yield db
            db.commit()
        except Exception:
            db.rollback()
            raise
        finally:
            db.close()

    def enqueue(self, job_id: str, agent: str, priority: int = 0) -> None:
        now = int(time.time())
        with self.transaction() as db:
            db.execute(
                "INSERT INTO jobs(id,agent,state,priority,created_at) VALUES(?,?,'QUEUED',?,?)",
                (job_id, agent, priority, now),
            )

    def acquire(self, job_id: str, scope: str, resource: str, lease_seconds: int = 30,
                now: int | None = None) -> bool:
        if lease_seconds < 5 or lease_seconds > 300:
            raise ValueError("lease_seconds must be between 5 and 300")
        stamp = int(time.time()) if now is None else now
        with self.transaction() as db:
            db.execute("DELETE FROM resource_locks WHERE expires_at <= ?", (stamp,))
            job = db.execute("SELECT agent,state FROM jobs WHERE id=?", (job_id,)).fetchone()
            if job is None or job["state"] not in ("QUEUED", "WAITING_FOR_LOCK", "LOCK_ACQUIRED"):
                raise LockLost("job is not eligible to acquire a lock")
            existing = db.execute(
                "SELECT owner_job FROM resource_locks WHERE scope=? AND resource=?",
                (scope, resource),
            ).fetchone()
            if existing and existing["owner_job"] != job_id:
                db.execute("UPDATE jobs SET state='WAITING_FOR_LOCK' WHERE id=?", (job_id,))
                return False
            db.execute(
                """INSERT INTO resource_locks(scope,resource,owner_job,owner_agent,acquired_at,expires_at)
                   VALUES(?,?,?,?,?,?)
                   ON CONFLICT(scope,resource) DO UPDATE SET
                     acquired_at=excluded.acquired_at, expires_at=excluded.expires_at
                   WHERE owner_job=excluded.owner_job""",
                (scope, resource, job_id, job["agent"], stamp, stamp + lease_seconds),
            )
            db.execute("UPDATE jobs SET state='LOCK_ACQUIRED' WHERE id=?", (job_id,))
            return True

    def heartbeat(self, job_id: str, scope: str, resource: str, lease_seconds: int = 30,
                  now: int | None = None) -> None:
        stamp = int(time.time()) if now is None else now
        with self.transaction() as db:
            cur = db.execute(
                """UPDATE resource_locks SET expires_at=?
                   WHERE owner_job=? AND scope=? AND resource=? AND expires_at>?""",
                (stamp + lease_seconds, job_id, scope, resource, stamp),
            )
            if cur.rowcount != 1:
                raise LockLost("lock expired or is not owned by this job")

    def release(self, job_id: str, scope: str, resource: str) -> None:
        with self.transaction() as db:
            db.execute(
                "DELETE FROM resource_locks WHERE owner_job=? AND scope=? AND resource=?",
                (job_id, scope, resource),
            )

    def guarded_mutation(self, job_id: str, scope: str, resource: str,
                         mutation: Callable[[sqlite3.Connection], T],
                         now: int | None = None) -> T:
        """Verify ownership and perform DB mutation under one IMMEDIATE transaction."""
        stamp = int(time.time()) if now is None else now
        with self.transaction() as db:
            lock = db.execute(
                """SELECT 1 FROM resource_locks
                   WHERE owner_job=? AND scope=? AND resource=? AND expires_at>?""",
                (job_id, scope, resource, stamp),
            ).fetchone()
            if lock is None:
                raise LockLost("mutation denied: exclusive lock missing, expired, or owned by another job")
            return mutation(db)
