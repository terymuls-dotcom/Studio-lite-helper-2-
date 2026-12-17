# MVP acceptance and release gate (Stage 9)

## Must work before calling the app usable

- Android app installs, launches and survives offline restart.
- Project drafts, skill search, scene/clip JSON preview and queue status remain available offline.
- Android can pair only after explicit user confirmation and certificate pin verification.
- Studio plugin authenticates to loopback bridge; mobile pairing uses TLS and a per-device revocable grant.
- Preview approval is not treated as successful Studio mutation until plugin completion is received.
- Queue lock contention tests prove one owner per exclusive resource and recheck at mutation boundary.
- Skill generator proves exactly 900 entries, 225 per domain, unique IDs and names.
- AI handoff never claims an answer arrived until the user imports and validates it.

## Release platforms

Android CI build is a smoke test, not store approval. iOS archive/signing requires macOS/Xcode and Apple developer distribution setup. Physical-device checks are required for touch, memory, background execution, TLS pairing and battery.

## Performance targets (initial engineering budgets)

- Cold start: <= 4 seconds on a mid-range supported Android device.
- Skill search: <= 100 ms over 900 entries.
- Cached project open: <= 1 second for a 5 MB project.
- UI interaction: target 60 fps; degrade viewport quality before blocking UI.
- Background sync: bounded retries with exponential backoff; never spin continuously.
- Idle CPU and battery: no continuous polling when app is backgrounded; use platform lifecycle and push/local notifications where available.
