# Studio Lite in-game plugin package

This package targets **Studio Lite by ScottSpiritWalker**, the Roblox experience, not the desktop Roblox Studio plugin runtime.

## Compatibility boundary

Roblox's documented `plugin:CreateToolbar()`, `PluginToolbarButton`, `DockWidgetPluginGui`, `Selection`, and local-plugin installation flow are desktop Studio plugin APIs. Do not assume those APIs exist inside the Studio Lite experience.

The supported baseline for this companion is an ordinary in-game `ScreenGui` with a `LocalScript` (for the mobile-facing controls) and ordinary Luau scripts for project content. Install the GUI into the user's own Studio Lite project through its Explorer/script editor. This is a **plugin-style in-game tool**, not a Roblox-installed desktop plugin.

## In-game bridge prototype

A separate prototype is now available in [`StudioLiteHelperBridge.client.lua`](./StudioLiteHelperBridge.client.lua), with setup and package details in [`BRIDGE-PROTOTYPE.md`](./BRIDGE-PROTOTYPE.md). It runs as an ordinary LocalScript and accepts a small, validated JSON package pasted by the user. It currently creates basic Parts in the running session only. It is not a direct phone-to-game connection and does not save edits into the place file.

The desktop plugin under `studio-bridge/plugin/Main.plugin.lua` is a separate target and must not be installed or described as a Studio Lite plugin.

## Current scope

- Mobile-friendly in-game helper panel.
- Safe, explicit build actions such as creating anchored parts.
- Luau templates generated and edited in the Flutter companion.
- Copy/paste transfer between the Android app and Studio Lite.
- No Roblox credentials, cookies, session tokens, executor, or remote-code loader.

## Future integration

Before implementing deeper control, verify the exact Studio Lite plugin workflow and available APIs in the current game version. Prefer a documented in-game plugin hook if Studio Lite exposes one. Otherwise keep using ordinary GUI/script assets and supported Roblox APIs. Never use exploit executors or modify the Roblox client.

## Installation

1. Open Studio Lite and open the project you own.
2. In Explorer, create a `ScreenGui` under `StarterGui`.
3. Add a `LocalScript` inside that `ScreenGui`.
4. In Studio Lite Helper, choose **Forge GUI installer** and copy its Luau.
5. Paste the code into the LocalScript, review it, then test and save your project.

The installer currently provides simple in-game building buttons. It does not provide remote control from the Android app or AI generation inside the Roblox game.
