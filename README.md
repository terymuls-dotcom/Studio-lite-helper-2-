# Studio Lite Helper

A mobile-first Roblox development workspace for Android and iOS. The Flutter mobile app is the primary product; desktop connectivity is an optional integration path for features that require Roblox Studio running on a computer.

## Delivery gates

This repository is developed in nine explicit stages. **Stages 1 and 2 are authorized. Stages 3–9 remain gated.**

- [x] Stage 1 — architecture and cross-platform foundation
- [~] Stage 2 — primary Android/iOS app shell, touch-first workspace and optional Studio bridge
- [ ] Stage 3 — 3D modeling and animation workspace
- [ ] Stage 4 — exactly 900 built-in executable skills
- [ ] Stage 5 — native AI client adapters
- [ ] Stage 6 — multi-AI collaboration engine
- [ ] Stage 7 — transactional queue and exclusive locks
- [ ] Stage 8 — end-to-end workflow
- [ ] Stage 9 — testing, performance, security and release

## Architecture baseline

- Primary product: Flutter for Android and iOS, with phone-first and tablet-responsive layouts.
- Optional desktop integration: a separately run Tauri 2 + Rust bridge for authorized Roblox Studio connectivity; it is not required to launch or use the mobile app.
- Shared domain logic: Rust crate(s), exposed through typed, versioned JSON contracts.
- Desktop viewport: Three.js, preferring WebGPU when available with WebGL2 fallback.
- Persistence: SQLite with transactional migrations.
- Local-first mobile operation: SQLite project storage and offline workflows.
- Optional Roblox Studio connectivity: supported Studio plugin APIs via an explicitly paired desktop bridge. No claim of direct Roblox Studio execution on iOS/Android.

Read [the Stage 1 architecture](docs/architecture/overview.md), [capability matrix](docs/architecture/capability-matrix.md), [security model](docs/security/threat-model.md), and [contracts](shared-schemas/README.md).

## Scope discipline

Stage 1 commits architecture decisions, repository boundaries, shared core types, configuration templates, JSON schemas, and the initial database migration. It does not claim that desktop automation, AI control, Roblox mutations, modeling, animation, or synchronization are already operational.
