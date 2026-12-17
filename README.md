# Studio Lite Helper

A cross-platform Roblox development companion with a desktop workstation and a first-class mobile companion.

## Delivery gates

This repository is developed in nine explicit stages. **Only Stage 1 is currently authorized.**

- [x] Stage 1 — architecture and cross-platform foundation
- [ ] Stage 2 — desktop/mobile shells and Roblox Studio bridge
- [ ] Stage 3 — 3D modeling and animation workspace
- [ ] Stage 4 — exactly 900 built-in executable skills
- [ ] Stage 5 — native AI client adapters
- [ ] Stage 6 — multi-AI collaboration engine
- [ ] Stage 7 — transactional queue and exclusive locks
- [ ] Stage 8 — end-to-end workflow
- [ ] Stage 9 — testing, performance, security and release

## Architecture baseline

- Desktop: Tauri 2 + Rust.
- Mobile: Flutter.
- Shared domain logic: Rust crate(s), exposed through typed, versioned JSON contracts.
- Desktop viewport: Three.js, preferring WebGPU when available with WebGL2 fallback.
- Persistence: SQLite with transactional migrations.
- Companion: authenticated, paired-device LAN protocol; no public listener by default.
- Roblox: supported Studio plugin APIs connected to an authorized desktop companion. Mobile does not directly control Studio.

Read [the Stage 1 architecture](docs/architecture/overview.md), [capability matrix](docs/architecture/capability-matrix.md), [security model](docs/security/threat-model.md), and [contracts](shared-schemas/README.md).

## Scope discipline

Stage 1 commits architecture decisions, repository boundaries, shared core types, configuration templates, JSON schemas, and the initial database migration. It does not claim that desktop automation, AI control, Roblox mutations, modeling, animation, or synchronization are already operational.
