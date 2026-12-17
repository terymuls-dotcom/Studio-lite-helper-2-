# Optional desktop Roblox Studio bridge host

This Tauri 2 application is an optional integration utility for users who also run Roblox Studio on a supported desktop OS. It is not the primary Studio Lite Helper product and is not required for the Android/iOS app to launch or provide local project workflows.

It hosts a loopback API for the Roblox Studio plugin and, only when explicitly enabled, a TLS-pinned LAN API for the paired mobile app.

## Prerequisites

- Windows 10/11 or macOS.
- Rust stable toolchain.
- Node.js LTS and npm.
- Tauri native build prerequisites.

## Run in development

```sh
npm install
npm run tauri -- dev
```

## Scope

- User-visible window controls and optional compact overlay.
- Local bridge for a supported Roblox Studio plugin.
- Reviewed typed operation proposals and bounded Studio snapshots.
- Optional paired mobile access over TLS.

If this optional utility is not installed or running, the mobile product remains usable for local project management and offline drafts. Only live Studio inspection and Studio mutations are unavailable.
