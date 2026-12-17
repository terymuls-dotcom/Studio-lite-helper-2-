# Stage 2 integration contract

## Components
1. Tauri desktop host: owns loopback plugin bridge, optional TLS LAN bridge, review UI and OS window actions.
2. Flutter mobile app: owns local SQLite cache, secure token storage and touch navigation.
3. Roblox Studio plugin: collects explicitly requested Studio data and applies reviewed typed operations.
4. Rust/JSON boundary: versioned HTTP payloads and explicit operation shapes.

## Endpoints

### Loopback plugin endpoints (127.0.0.1:43821)

| Method | Path | Authentication | Purpose |
|---|---|---|---|
| GET | /health | none | Non-sensitive service health/version |
| POST | /v1/plugin/heartbeat | X-Studio-Lite-Token | Studio version, place ID and game name |
| POST | /v1/plugin/snapshot | X-Studio-Lite-Token | Bounded hierarchy snapshot |
| POST | /v1/plugin/logs | X-Studio-Lite-Token | Batched Studio LogService messages |
| POST | /v1/plugin/selected-script | X-Studio-Lite-Token | User-selected script source |
| GET | /v1/plugin/approved | X-Studio-Lite-Token | Approved pending change batches |
| POST | /v1/plugin/complete/{id} | X-Studio-Lite-Token | Applied/failed completion report |

### Optional LAN mobile endpoints (TLS, port 43822)

| Method | Path | Authentication | Purpose |
|---|---|---|---|
| POST | /v1/mobile/pair | One-time pairing code | Pair a device and issue bearer token |
| POST | /v1/mobile/revoke | Bearer token | Revoke the calling device's own grant |
| GET | /v1/mobile/status | Bearer token | Studio status, pending previews and recent logs |
| GET | /v1/mobile/snapshot | Bearer token | Latest DataModel snapshot |
| POST | /v1/mobile/approvals/{id}/approve | Bearer token | Approve pending proposal |
| POST | /v1/mobile/approvals/{id}/reject | Bearer token | Reject pending proposal |

Every request is bounded. Mobile pairing requires the explicit mobile client header. Disabling LAN mode clears all mobile grants. A connected mobile client can revoke its own grant through `/v1/mobile/revoke`.

## Preview/apply lifecycle

\`\`\`text
Draft request
  -> typed operation validation
  -> PENDING preview
  -> desktop/mobile user review
  -> APPROVED
  -> Studio plugin fetches approved operation batch
  -> ChangeHistoryService recording begins
  -> apply validated operations
  -> COMMIT recording on success / CANCEL recording on failure
  -> completion callback
\`\`\`

The plugin is the only component applying Studio mutations. It uses a fixed operation allow-list and does not evaluate downloaded Luau.

## Operation contract

Operation objects use a discriminated \`kind\` field:
- \`create_instance\`
- \`destroy_instance\`
- \`set_property\`
- \`set_attribute\`
- \`add_tag\`
- \`remove_tag\`
- \`update_script_source\`

Instance paths are arrays of \`{name, className, ordinal}\`; ordinal distinguishes same-name/same-class siblings. Desktop validates path depth, name size, class/property allow-lists, scalar attribute values and source size. Plugin resolves each path again immediately before mutation.

## Deliberate limitations
- Snapshot is bounded; no unbounded DataModel traversal.
- Stage 2 uses polling and heartbeat, not a permanently streamed live hierarchy.
- Script transfer is explicit and selected by the user.
- Mobile approvals are permissioned by an active paired token. A paired device can revoke its own grant; disabling LAN mode revokes all grants. Fine-grained per-action scopes are not yet implemented.
- TLS uses a self-signed certificate with explicit fingerprint pinning, not a public CA certificate.
- Plugin token rotates on desktop process restart; desktop UI displays the current token.
