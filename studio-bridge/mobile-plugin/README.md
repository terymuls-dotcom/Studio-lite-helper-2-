# Studio Lite Helper Mobile-Compatible Plugin Prototype

This folder contains a standalone Roblox Studio plugin source file:

- `StudioLiteHelper.plugin.lua`

## Included in this first milestone

- A **Studio Lite Helper** toolbar button.
- A dockable helper panel.
- A prompt field for preparing requests to an AI app.
- An editable Luau output area for pasting AI-generated code.
- A starter ScreenGui LocalScript template.
- A starter city builder Script template.
- Explicit buttons to insert reviewed code as a Script or LocalScript.
- Local HTTP handoff buttons to send tasks to Studio Lite Helper and retrieve the reviewed AI response.

## Installation

The source file is committed as Lua text. It is not yet a packaged `.rbxm` plugin.

1. Open the target editor's Plugins or plugin-management screen.
2. Use its import/create-plugin flow to create a plugin from the Lua source, if supported.
3. Paste the contents of `StudioLiteHelper.plugin.lua` into the plugin script and save/enable it.
4. Open **Studio Lite Helper** from the plugin toolbar.

If Mobile Studio requires a packaged plugin file rather than Lua source, this repository does not yet contain that packaged export. The plugin must be packaged using a compatible Studio plugin workflow.

## Compatibility notes

The plugin uses standard Roblox Studio APIs: `Plugin:CreateToolbar()` and `Plugin:CreateDockWidgetPluginGuiAsync()`. A mobile editor may implement only a subset of the Studio plugin API. Verify that its plugin system supports toolbar buttons, dock widgets, and editing `LuaSourceContainer.Source`.

The plugin now attempts to connect to the Studio Lite Helper Android app at `http://127.0.0.1:8765`. Keep Helper open on the same device. Tap **Send task to Helper app**, then use the AI Handoff tab to share the task to an installed AI app. Copy the AI reply, import it into Helper, and tap **Send response to plugin**. Back in Mobile Studio, tap **Get AI response from Helper**. Review the code and explicitly insert it.

The app hosts a loopback-only HTTP listener on port 8765. The plugin uses `HttpService:RequestAsync`, so Mobile Studio must permit HTTP requests to localhost. If the editor blocks localhost requests or requires HTTP to be enabled in its settings, the bridge will report a connection error. This is a same-device local bridge, not an internet service.

## Safety

- No executor, injection, account access, or remote code execution.
- The plugin inserts source only after the user presses an insert button.
- Review inserted scripts before running or publishing your place.
