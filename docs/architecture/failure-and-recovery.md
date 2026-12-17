# Failure and recovery model — Stage 1

| Symptom | Likely cause | Required behavior |
|---|---|---|
| Config will not load | Invalid JSON, unknown key or unsupported schemaVersion | Show file path and field-level error; do not silently discard settings |
| Database migration fails | Corrupt DB, incompatible schema or interrupted migration | Roll back migration; enter read-only recovery; preserve DB for diagnostics |
| Secure storage unavailable | Keychain/Keystore permission or OS error | Disable pairing/listener; never store keys in plaintext |
| LAN pairing fails | Wrong one-time code, stale token or certificate mismatch | Reject pairing, expire challenge, allow user to restart |
| Device appears connected but is revoked | Stale client state | Server rejects commands and prompts re-pair |
| Mobile shows stale project | Offline or sync cursor behind desktop | Display last-synced revision/time; preserve local proposal |
| Sync revision conflict | Operation base revision is behind canonical revision | Persist conflict and show diff; never overwrite automatically |
| Duplicate retry received | Client retried after timeout | Return idempotent prior outcome; do not apply twice |
| Large payload rejected | Message exceeds configured maximum | Reject with bounded error; preserve sender draft locally |
| Studio companion unreachable | Desktop asleep, app closed or firewall | Mark offline; allow read-only cached inspection and retry |
| Native AI app not detected | Not installed, unsupported version or OS API changed | Offer manual handoff; do not imitate a successful detection |
| AI response not observable | App exposes no supported response state | Require user confirmation before accepting output |
| Clipboard content changed | User or another app replaced it | Verify task marker/output; ask for manual paste rather than assuming |
| Desktop window moved off-screen | Monitor disconnected or DPI topology changed | Restore panel to a valid work area and retain preferences |
| Mobile OS suspends app | Background execution limit | Persist draft/checkpoint; resume from last acknowledged operation |
| Update verification fails | Invalid signature or metadata mismatch | Abort update and remain on current version |
| Shutdown interrupts task | App closed during active work | Persist interrupted status; never mark completion without commit |
| Pairing rate limit reached | Repeated invalid attempts | Temporarily throttle, audit redacted event, keep existing sessions intact |

## Recovery invariants

- Never delete user projects as an automatic recovery step.
- Never downgrade a database by deleting newer migration history.
- Retry only idempotent requests automatically.
- Any uncertain write is reconciled by operation ID and canonical revision before retry.
- Diagnostics exclude secrets, raw clipboard text and unredacted prompt packets by default.
