# Process, IPC, persistence and synchronization

## Desktop IPC

Expose explicit typed commands grouped by capability: project.read, project.propose_change, companion.pair, companion.revoke, window.set_mode and system.capabilities. These names define future contracts; implementations arrive with their owning stages.

Every command validates type, size, identity, authorization and current project revision. UI code never receives OS handles.

## Companion request envelope

See shared-schemas/protocol-envelope.schema.json. Each request includes schema version, unique message ID, paired device ID, message kind, timestamp, monotonic sequence, idempotency key, optional correlation ID/capability and typed payload.

The receiver checks TLS identity, pairing status, capability scope, timestamp skew, sequence freshness, request size and idempotency before dispatch.

## Database invariants

- Foreign keys remain enabled.
- Migrations run in a transaction and record version plus checksum.
- Project revisions increase monotonically.
- A pending operation's base revision is checked before apply.
- Audit records redact secrets, raw clipboard contents and sensitive script values where configured.
- Device revocation invalidates future requests immediately.

## Conflict resolution

For an operation based on revision N when canonical state is at N+K:
1. Determine resource type and change set.
2. Auto-merge only explicitly merge-safe metadata.
3. Otherwise persist a CONFLICT operation and retain both versions.
4. Present deterministic diff to an authorized user.
5. Apply the chosen resolution as a new revision; never rewrite history.

## Failure and recovery

- Migration error: rollback and open read-only recovery mode.
- Keychain unavailable: disable pairing and report status; never use plaintext fallback.
- Expired pairing: require fresh user-approved pairing.
- Network disconnect: persist pending operations and retry with bounded exponential backoff and jitter.
- Duplicate request: return stored idempotent outcome.
- Revision mismatch: create conflict; do not overwrite.
- Shutdown during mutation: rollback or persist interrupted marker; never report success without commit.
