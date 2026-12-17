# Stage 2 integration — Studio Lite Roblox experience

## Target identity

The product integrates with **Studio Lite by ScottSpiritWalker**, a Roblox experience (experience ID 10959918411). It does not target the desktop Roblox Studio application.

## Supported mobile integration

The helper provides a local Luau workspace and an explicit clipboard handoff:

- Draft scripts using Script, LocalScript and ModuleScript templates.
- Save drafts offline in the helper's SQLite database.
- Copy the code to the system clipboard.
- Switch to Roblox, open Studio Lite, select/create the matching script object in the in-game Explorer, and paste into its script editor.
- Review, save and test inside Studio Lite.

## Unsupported behavior

Studio Lite does not expose a supported external plugin/API contract for this helper. Consequently, the app must not claim to pair with a live Studio Lite session, read its Explorer, inspect scripts, inject code, automate in-game UI, import assets automatically, or publish on the user's behalf.

No Roblox passwords, cookies, session tokens or other account secrets are requested.

## Legacy desktop code

The Tauri/Rust bridge and `studio-bridge/plugin/Main.plugin.lua` are for the separate desktop Roblox Studio application. They are not a Studio Lite integration. Keep them isolated and label them clearly as legacy/optional desktop tooling; they must not appear in the mobile app's primary navigation or onboarding.
