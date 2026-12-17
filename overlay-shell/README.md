# Desktop overlay shell — Stage 2

Reserved for the Tauri 2 desktop application. Stage 1 defines process/security boundaries only. Future UI must keep privileged operations in Rust commands, never expose arbitrary shell execution, and report actual OS window/monitor capabilities.

Targets: Windows 10/11 and macOS. Always-on-top, click-through, global hotkeys, DPI handling and monitor tracking require per-OS implementation and verification.
