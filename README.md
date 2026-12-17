# Studio Lite Helper

A mobile-first Roblox development workspace for Android and iOS. The Flutter mobile app is the primary product; desktop connectivity is optional for workflows requiring Roblox Studio on a computer.

## Delivery status

All nine stages are authorized for coordinated implementation on the `all-stages-implementation` branch. Authorization is not a completion claim.

- [x] Stage 1 — architecture and cross-platform foundation (baseline checks passed)
- [~] Stage 2 — Android/iOS primary app and optional Studio bridge (CI currently exposes build/lint failures)
- [~] Stage 3 — 3D modeling and animation workspace
- [~] Stage 4 — exactly 900 executable built-in skills
- [~] Stage 5 — native AI client handoffs, no developer API keys
- [~] Stage 6 — multi-AI collaboration engine
- [~] Stage 7 — transactional queue and exclusive locks
- [~] Stage 8 — end-to-end feature workflow and recovery
- [~] Stage 9 — testing, performance, security and release

## Product priorities

1. **Android and iOS are the product.** Local project work must work without a desktop.
2. Phone-first navigation and tablet-responsive layouts; never shrink desktop UI.
3. Offline-first project drafts and cached data with explicit stale-state indicators.
4. Optional desktop bridge for authorized Roblox Studio plugin operations only.
5. Installed-client AI handoffs; no scraping, authentication bypass, or developer API keys.
6. Every mutation is validated, authorized, previewed where destructive, and checked against transactional locks.

## Architecture

- Primary app: Flutter for Android/iOS.
- Optional desktop bridge: Tauri 2 + Rust.
- Shared domain logic: Rust and versioned JSON contracts.
- Viewport: Three.js/WebGL2 baseline with capability-gated WebGPU.
- Persistence: SQLite with transactional migrations.
- Roblox integration: supported Studio plugin APIs via explicitly paired desktop bridge.

Active implementation branch: `all-stages-implementation`.

A stage is complete only when implementation, tests, security review, and platform limitations are verified. iOS signing and final device validation require macOS/Xcode and physical-device checks.
