# Stage 2 integration contract — mobile-first product

## Product priority

The Flutter app for Android and iOS is the primary Studio Lite Helper product. It must be independently launchable and useful without a desktop computer. Local project metadata, user drafts, preferences, navigation and offline cache are mobile-owned.

The Tauri/Rust desktop process and Roblox Studio plugin in this repository are an **optional integration service**, not a prerequisite for using the mobile app. They exist only for workflows that require the desktop-only Roblox Studio application. iOS and Android do not directly run or control Roblox Studio.

## Components

1. **Primary mobile app:** Flutter UI, local SQLite project store/cache, secure credential storage and touch-first workflows.
2. **Optional desktop bridge:** Tauri/Rust host with loopback Studio plugin API and user-enabled TLS LAN endpoint.
3. **Roblox Studio plugin:** reads explicitly requested Studio data and applies only reviewed typed operations through supported plugin APIs.
4. **Shared contract boundary:** versioned JSON payloads validated by both mobile and desktop.

## Mobile-first behavior

- On first launch, show a usable local workspace; do not block on desktop pairing.
- Project creation, project switching, local notes/drafts, app settings and offline state must work locally.
- A disconnected desktop shows a clear "Optional desktop unavailable" state; it must not disable mobile project work.
- Live Studio hierarchy, selected Studio script capture, playtest logs and approved Studio mutations require the optional desktop bridge.
- Privileged desktop requests require paired identity and desktop-side authorization. A phone cannot bypass desktop policy.
- On iPhone/iPad, no unrestricted system-wide overlay is promised. Android overlay support is optional and permission-gated.

## Optional desktop bridge endpoints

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

```text
Mobile or desktop user drafts a typed proposal
  -> desktop validates the supported Studio operation
  -> PENDING preview
  -> user reviews the diff in mobile or desktop UI
  -> APPROVED
  -> Studio plugin fetches approved operation batch
  -> ChangeHistoryService recording begins
  -> apply validated operations
  -> COMMIT recording on success / CANCEL recording on failure
  -> completion callback
```

The Studio plugin is the only component applying live Studio mutations. It uses a fixed operation allow-list and never evaluates downloaded Luau.

## Operation contract

Operation objects use a discriminated `kind` field:
- `create_instance`
- `destroy_instance`
- `set_property`
- `set_attribute`
- `add_tag`
- `remove_tag`
- `update_script_source`

Instance paths are arrays of `{name, className, ordinal}`; ordinal distinguishes same-name/same-class siblings. Desktop validates path depth, name size, class/property allow-lists, scalar attribute values and source size. Plugin resolves each path again immediately before mutation.

## Deliberate limitations

- Snapshot is bounded; no unbounded DataModel traversal.
- Stage 2 uses polling and heartbeat, not a permanently streamed live hierarchy.
- Script transfer is explicit and selected by the user.
- Mobile approvals are permissioned by active paired token. A paired device can revoke its own grant; disabling LAN mode revokes all grants.
- TLS uses a self-signed certificate with explicit fingerprint pinning, not a public CA certificate.
- Plugin token rotates on desktop process restart.
- Live Roblox Studio integration is optional and requires an available desktop bridge.
