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

## Installation

The source file is committed as Lua text. It is not yet a packaged `.rbxm` plugin.

1. Open the target editor's Plugins or plugin-management screen.
2. Use its import/create-plugin flow to create a plugin from the Lua source, if supported.
3. Paste the contents of `StudioLiteHelper.plugin.lua` into the plugin script and save/enable it.
4. Open **Studio Lite Helper** from the plugin toolbar.

If Mobile Studio requires a packaged plugin file rather than Lua source, this repository does not yet contain that packaged export. The plugin must be packaged using a compatible Studio plugin workflow.

## Compatibility notes

The plugin uses standard Roblox Studio APIs: `Plugin:CreateToolbar()` and `Plugin:CreateDockWidgetPluginGuiAsync()`. A mobile editor may implement only a subset of the Studio plugin API. Verify that its plugin system supports toolbar buttons, dock widgets, and editing `LuaSourceContainer.Source`.

This prototype does not make network requests and does not automatically connect to an AI provider. Its current handoff is manual: prepare a task, send it to an AI app, paste the returned Luau into the output editor, review it, and explicitly insert it.

## Safety

- No executor, injection, account access, or remote code execution.
- The plugin inserts source only after the user presses an insert button.
- Review inserted scripts before running or publishing your place.
