# CI polish fixes

This maintenance pass addresses the concrete Stage 2 CI failures observed on 2026-12-17.

- Mobile skill catalog: restore Dart string interpolation for generated IDs, names, and labels. The four domain catalogs each generate 15 actions × 15 targets = 225 entries, for exactly 900 entries total.
- Desktop UI: keep opacity adjustment in CSS. Tauri 2 does not expose the `Window.setOpacity` method used by the previous implementation.
- Desktop permissions: remove the unsupported `core:window:allow-set-opacity` capability and retain only permissions recognized by the current Tauri 2 permission schema.

The Stage 2 workflow reruns after this commit. CI results, not this document, determine whether the fixes pass.
