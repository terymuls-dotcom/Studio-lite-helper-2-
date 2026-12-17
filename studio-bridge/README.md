# Roblox Studio bridge — Stage 2

This folder contains the Studio plugin entry point: \`plugin/Main.plugin.lua\`.

The plugin is installed as a local Studio plugin (or packaged as a plugin model by the developer). It uses supported Studio plugin APIs and Roblox HttpService for requests to the desktop companion on loopback.

## Setup
1. Run the desktop application.
2. Open Roblox Studio.
3. Install/enable the Studio Lite Helper plugin.
4. Open the plugin dock widget from the Studio toolbar.
5. Copy the session token from desktop Settings → Roblox Studio Plugin and paste it into the plugin settings field.
6. Save the token and press **Check desktop connection**.
7. Use **Refresh DataModel snapshot** to send a bounded hierarchy snapshot.
8. Select a LuaSourceContainer and choose **Inspect selected script** to explicitly send its source to desktop.
9. Create a typed change preview in desktop. Review and approve it.
10. Return to Studio and choose **Apply approved change batch**.

On first local request, Studio may prompt the user to allow the plugin to make local network requests. Grant only for the intended development computer/helper.

## Supported plugin operations
- Create common Instance classes from an allow-list.
- Destroy an instance by typed name/class/ordinal path.
- Set allow-listed properties.
- Set scalar attributes.
- Add/remove CollectionService tags.
- Update Script/LocalScript/ModuleScript source after review.
- Read a bounded DataModel snapshot.
- Explicitly inspect selected script source.
- Stream LogService messages to desktop.
- Apply only batches marked approved by desktop/mobile.

## Safety and recovery
- The plugin never downloads or executes remote Luau source.
- Requests use a random session token in \`X-Studio-Lite-Token\`.
- The desktop accepts plugin messages only on loopback.
- Operations are allow-listed and size-validated before preview creation and revalidated by the plugin immediately before apply.
- Each batch is wrapped in ChangeHistoryService recording. On batch failure the recording is cancelled; on success Studio Undo can reverse it.
- Stop playtest before applying edits.
- A failed operation does not report success.
- The desktop token rotates on desktop restart; paste the new token after restart.

## Stage 2 boundaries
The hierarchy snapshot is capped at 2,000 instances and depth 6. It is a snapshot, not a continuous full DataModel mirror. Script inspection is explicit, not background scraping. This is not a general-purpose remote execution channel.
