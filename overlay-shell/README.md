# Desktop workstation — Stage 2

This folder contains the Tauri 2 desktop application and its Vite/TypeScript UI.

## Prerequisites
- Windows 10/11 or macOS for supported desktop targets.
- Rust stable toolchain.
- Node.js LTS and npm.
- Tauri native build prerequisites (WebView2 on Windows; Xcode command-line tools on macOS; WebKitGTK development packages for Linux CI).

## Run in development

From this directory:

\`\`\`sh
npm install
npm run tauri -- dev
\`\`\`

Build the frontend:

\`\`\`sh
npm run build
\`\`\`

Check the Rust host:

\`\`\`sh
cargo fmt --manifest-path src-tauri/Cargo.toml -- --check
cargo clippy --manifest-path src-tauri/Cargo.toml --all-targets -- -D warnings
cargo test --manifest-path src-tauri/Cargo.toml
\`\`\`

## Implemented in Stage 2
- Transparent, undecorated, initially always-on-top panel.
- Compact/expanded panel size, hide control and global show/hide shortcut.
- Click-through toggle, with hotkey to restore normal interaction.
- Opacity control.
- Multi-monitor enumeration and edge snapping.
- Studio bridge health, heartbeat, bounded hierarchy snapshot and selected-script inspection.
- Change preview, approval/rejection and emergency stop.
- Optional LAN mobile companion listener with TLS certificate pinning and one-time pairing code.

## Security
- Plugin HTTP server binds only to 127.0.0.1:43821.
- Mobile LAN server is disabled by default; when enabled it binds to port 43822 with TLS.
- Plugin token is session-scoped and rotates when the desktop helper restarts. Update it in plugin settings after restart.
- LAN pairing code is one-time and rotates after successful pairing.
- Mobile bearer tokens are revoked when LAN mode is disabled or desktop helper exits; pair again after restart.
- TLS uses a self-signed per-installation certificate and explicit SHA-256 fingerprint pinning. Verify the fingerprint on the trusted local network.
- Do not expose this port through router port forwarding or a public reverse proxy.

## Platform limitations
Tauri window hit-testing, always-on-top, global shortcuts, monitor geometry and transparency are native OS behaviors. Verify final behavior on each supported Windows/macOS window manager. Unsupported operations must fail visibly rather than be silently emulated.
