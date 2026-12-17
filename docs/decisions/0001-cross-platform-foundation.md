# ADR-0001: Cross-platform foundation

- Status: Accepted for Stage 1
- Date: 2026-12-17

## Context
The product requires a native desktop overlay and a distinct mobile companion while sharing business rules, project formats and coordination state. Desktop window management and mobile overlay/background behavior differ materially.

## Decision
Use Tauri 2 + Rust for Windows/macOS desktop; Flutter for Android/iOS; Rust shared domain crates; JSON Schema contracts; SQLite local persistence; Three.js for desktop viewport with runtime feature detection and WebGL2 fallback.

## Consequences
- Separate platform shells are necessary; mobile is not a shrunken desktop interface.
- Shared core logic and schemas reduce divergent behavior.
- Rust/Flutter interop requires a stable JSON/FFI boundary.
- OS-specific integration modules remain isolated.
- Runtime capabilities must be checked and displayed honestly.
