# Stage 1 dependency and integration contracts

## Dependency direction

```text
overlay-shell (Tauri UI/Rust host) ──┐
                                    ├── shared-schemas (JSON contracts)
mobile-app (Flutter) ───────────────┘
            │                               │
            └── companion-sync ─────────────┤
                                            ▼
                                        shared-core
                                            │
                        ┌───────────────────┴────────────────┐
                        ▼                                    ▼
                    state-store                          tests
```

Feature-stage boundaries:
- Stage 2 consumes shared-core, schemas and state-store. It adds desktop/mobile shells and the Roblox plugin/desktop bridge.
- Stage 3 consumes project and asset contracts. It adds scene, rig, animation and export modules.
- Stage 4 consumes domain contracts and adds the deterministic executable skills catalog.
- Stage 5 consumes the AI manifest policy and adds native app adapters.
- Stage 6 consumes project revisions and approval concepts.
- Stage 7 becomes the sole authority for queued work and exclusive locks.
- Stage 8 composes verified interfaces; it must not introduce bypass paths.
- Stage 9 adds release signing, performance budgets and full integration verification.

## Contract ownership

| Contract | Owner | Consumers | Compatibility rule |
|---|---|---|---|
| ProjectDescriptor | shared-core + project.schema.json | All clients and store | Versioned; additive fields only in new compatible revision |
| AppConfig | shared-core + config schema | Desktop host | Unknown keys rejected |
| Protocol envelope | protocol-envelope.schema.json | Desktop/mobile/Studio bridge | Strict version and message-size checks |
| Persistence schema | state-store migrations | Desktop service and sync | Forward-only, checksummed migrations |
| Capability matrix | mobile-capabilities.json + docs | Both UIs | Runtime detection overrides static expectation |
| AI client policy | ai-apps.manifest.json | Native adapters | No API-key or authentication-bypass implementation |

## Rust/Flutter boundary

Rust core types are authoritative for shared domain validation. Mobile consumes generated or handwritten Dart representations of the versioned JSON schemas; it does not call desktop Rust symbols directly. Every client validates inbound/outbound data at the boundary.

## Error contract

Errors should expose a stable code, safe message, retryability and correlation ID. Raw OS errors, secrets and stack traces remain in restricted diagnostics. Stage 1 Rust errors are internal typed errors; the network error envelope will be added with Stage 2.
