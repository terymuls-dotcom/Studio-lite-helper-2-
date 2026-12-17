# Stage 1 — System Architecture

## Mission and scope

Studio Lite Helper is a local-first Roblox development companion with a desktop development workstation and a first-class mobile companion. Both clients share project identity, schema versions, portable metadata and future collaboration/locking contracts.

This stage establishes architecture, repository boundaries, configuration defaults, shared schemas, initial Rust domain primitives and a SQLite baseline. It does not claim desktop automation, native AI automation, Roblox CRUD, modeling, animation or synchronization are operational yet.

## System invariants

1. Project data is portable and versioned.
2. Every write is authenticated, authorized, validated and attributable.
3. Mobile has no privileged path around desktop authorization.
4. Studio changes pass through a paired desktop companion and supported Studio plugin APIs.
5. AI integration uses user-owned native applications and user-approved handoffs; developer API keys are prohibited.
6. The future queue/lock manager enforces ownership at the mutation boundary.
7. Offline changes are staged operations, not silent overwrites.
8. Platform capabilities are detected and represented explicitly.
9. Defaults are secure: no LAN listener, no telemetry, no experimental features, no unapproved destructive operations.

## Technology decisions

| Layer | Decision | Reason and constraint |
|---|---|---|
| Windows/macOS desktop | Tauri 2 + Rust | Native shell with privileged operations isolated in Rust |
| Android/iOS | Flutter | Purpose-built touch-first UI and shared cross-platform layer |
| Shared business logic | Rust workspace crate | Typed, deterministic validation and core models |
| Desktop 3D viewport | Three.js; WebGPU preferred, WebGL2 fallback | Runtime feature detection required |
| Mobile 3D | Embedded renderer selected after profiling | Do not assume identical GPU APIs or memory budgets on phones |
| Persistence | SQLite | Transactional local storage and migrations |
| Interchange | JSON + JSON Schema 2020-12 | Language-neutral contract with machine validation |
| Companion transport | TLS WebSocket/HTTPS over LAN | Pairing, device identity, scoped capabilities and replay controls |
| Secrets | Windows Credential Manager / macOS Keychain / Android Keystore / iOS Keychain | Credentials never live in JSON config or plaintext SQLite |
| Desktop automation | Narrow OS-specific Rust services | Capability-scoped and deny-by-default |

### Version policy

Use stable releases at implementation time, pin exact dependencies for release builds and record tested OS/runtime versions in release metadata. The Rust toolchain uses stable; the lockfile must be generated and committed during build validation. Flutter and JS dependency versions are pinned when their shell stages are implemented. This avoids asserting an untested patch-version matrix.

## Monorepo map

| Path | Responsibility | Stage |
|---|---|---|
| overlay-shell/ | Tauri desktop overlay and UI | 2 |
| mobile-app/ | Flutter mobile/tablet workspace | 2 |
| shared-core/ | Rust models, validation, shared rules | 1 |
| studio-bridge/ | Studio plugin and paired desktop bridge | 2 |
| viewport-3d/ | Three.js viewport and scene serialization | 3 |
| animation-engine/ | Rig, pose, timeline and export contracts | 3 |
| skills-registry-900/ | Deterministic 900-skill generator and catalog | 4 |
| native-ai-adapters/ | OS-level native app discovery/handoff | 5 |
| collab-engine/ | Blackboard, assignments and review gates | 6 |
| queue-lock-manager/ | Transactional scheduler and lock authority | 7 |
| state-store/ | SQLite schema and migration history | 1 |
| shared-schemas/ | JSON Schema source of truth | 1 |
| companion-sync/ | Pairing and revision-aware synchronization | 1 contract; implementation 2+ |
| tests/ | Cross-package verification | 1 baseline; expands each stage |
| packaging/ | Signing, installers and release assets | 9 |

## Desktop process model

- Tauri webview renders UI only; it is not trusted with unrestricted OS access.
- Rust host owns SQLite, filesystem access, keychain access, window management, companion listener and platform adapters.
- Frontend-to-host calls use registered typed commands with argument validation and capability checks.
- Long-running operations use bounded async tasks, cancellation, explicit progress and shutdown checkpoints.
- Arbitrary shell execution, arbitrary file paths and raw process handles are never exposed to the webview.

## Mobile process model

- Flutter owns navigation, rendering, touch gestures and accessible UI.
- A repository/service layer mediates local SQLite/cache access and network communication.
- Background work uses OS-approved scheduling only. Android foreground services require proper user-visible disclosure and permissions; iOS background activity is system-managed and limited.
- Mobile requests privileged desktop actions from the paired companion. The desktop independently authorizes them and may require confirmation.

## Secure companion protocol

Pairing sequence:
1. Desktop creates a short-lived, one-time pairing challenge.
2. Desktop displays a QR code with local endpoint, protocol version and one-time token.
3. Mobile scans and validates desktop identity/fingerprint, then requests pairing.
4. Desktop user approves the device and chooses least-privilege scopes.
5. Long-term identity keys are stored in OS secure storage. The one-time token is invalidated.
6. Revocation removes device authorization and terminates active sessions.

Transport rules:
- TLS with a pinned paired identity.
- Device identity, scoped permissions, monotonic sequence numbers, request IDs, timestamps, schema versions and idempotency keys.
- Strict message-size limits, rate limits, replay rejection and bounded queues.
- Bind to loopback by default; LAN mode is explicit and pairing-required.
- No port forwarding and no public internet listener by default.
- Destructive operations require desktop authorization and explicit approval.
- Envelope is defined in shared-schemas/protocol-envelope.schema.json.

## Persistence and synchronization

Each device has a local SQLite database. Desktop owns authoritative live Studio connection state; mobile holds a revisioned replica.

The initial schema stores projects, device identities, pairings, per-device sync cursors, pending operations and redacted audit events. Each mutation carries operation ID, actor/device ID, base revision, schema version, timestamp and payload hash.

Conflict policy:
- Independent low-risk metadata may use deterministic merge rules.
- Scripts, hierarchy, assets, rigs and animations create conflict records and require review.
- AI-generated changes remain proposals until validated and approved.
- Never use blind last-write-wins for structured project or Studio changes.

## Lifecycle

Startup:
1. Load configuration and validate schema/version.
2. Open SQLite; apply migrations transactionally.
3. Load device identity from OS keychain. If unavailable, disable pairing/listener functionality.
4. Discover actual platform capabilities.
5. Restore project state and pending operation metadata.
6. Start optional listener only when explicitly enabled and security prerequisites pass.
7. Render UI with actual health/capability status.

Shutdown:
1. Stop accepting new work.
2. Mark in-flight operations interrupted and persist checkpoints.
3. Commit audit and project transactions.
4. Close companion sessions and stop listener.
5. Release OS resources and exit within a bounded deadline.
6. Never mark interrupted work completed.

## Configuration files

- config/studio-lite.config.json — desktop/core behavior and safe defaults.
- config/ai-apps.manifest.json — native application identities and handoff policy; no credentials.
- config/keybinds.json — adjustable desktop shortcut defaults.
- config/mobile-capabilities.json — platform feature truth table.
- config/sync.config.json — explicit companion/sync policy.
- shared-schemas/project.schema.json — project interchange contract.

All are templates, not secret stores. Unknown configuration properties are rejected by the typed core model. Configuration migrations must be explicit and versioned.


## Product target clarification

The shipping Studio Lite Helper app is mobile-first and targets Android and iOS. Flutter is the primary user-facing application and must work without pairing to any desktop. The Tauri/Rust host is an optional Roblox Studio integration utility, because live Roblox Studio plugin APIs require a running desktop Roblox Studio instance. The mobile app must not be reduced to a viewer or made dependent on this optional bridge.