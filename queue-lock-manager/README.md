# Transactional queue and exclusive lock manager — Stage 7

`lock_manager.py` is a standard-library SQLite reference implementation. It uses `BEGIN IMMEDIATE`, a unique (scope, resource) lock key, expiring leases, owner-only heartbeats/releases, and a mutation-boundary check in the same transaction as the database mutation.

Run tests from the repository root:

```sh
python -m unittest queue-lock-manager/test_lock_manager.py -v
```

**Integration contract:** all persistent project mutations must call `guarded_mutation` or the equivalent Rust transaction API. Do not hold a SQLite transaction while calling Roblox Studio, an AI client, or another network service. Instead: validate and stage an immutable operation, verify lock and persist a durable outbox record atomically, release the DB transaction, call the external system, then persist the result with idempotency and ownership revalidation.

This reference implementation does not yet claim to be wired into the Rust desktop bridge or mobile queue UI.
