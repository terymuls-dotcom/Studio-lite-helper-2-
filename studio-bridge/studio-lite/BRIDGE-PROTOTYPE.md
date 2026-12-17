# Studio Lite Helper in-game bridge

This folder contains two different integration targets:

- `../plugin/Main.plugin.lua` is a **desktop Roblox Studio plugin**. It uses desktop-only plugin APIs and is not the Studio Lite in-game plugin.
- `StudioLiteHelperBridge.client.lua` is a **Studio Lite-compatible in-game bridge prototype**. It is an ordinary LocalScript with a small GUI, not a privileged plugin API.

## Install the in-game bridge prototype

1. Open a project you own in Studio Lite.
2. Create a LocalScript under StarterPlayerScripts (or use the script location supported by your Studio Lite version).
3. Paste the contents of `StudioLiteHelperBridge.client.lua`.
4. Run the experience. The bridge panel should appear.
5. Paste a JSON package from Studio Lite Helper and choose **Validate and build**.

## Package format

```json
{
  "version": 1,
  "operations": [
    {
      "type": "create_part",
      "name": "ExampleBlock",
      "size": [4, 1, 4],
      "position": [0, 5, 0],
      "color": [0.2, 0.6, 1],
      "anchored": true
    }
  ]
}
```

## Current prototype capabilities

- Explicit, manual JSON handoff from the mobile helper.
- Strict schema validation before changes are made.
- Maximum 20 operations and 12,000 input characters.
- Only creates basic Parts with bounded size, position and color.
- Groups created parts under `Workspace/StudioLiteHelperRuntimeBuild`.

## Important limitations

- This prototype does not establish a direct network connection between the phone app and Roblox. Mobile operating systems isolate apps; use copy/paste or the share sheet.
- Runtime-created parts are temporary play-session objects. This script does not edit or save the underlying place file.
- The prototype does not read scripts, inspect the Explorer, publish experiences, or execute arbitrary Luau.
- Studio Lite's exact script placement and runtime behavior can change. Test in a project you own.
- This is not an exploit, executor, injector, or Roblox account integration.

## Next integration step

Add a matching **Export bridge package** action in the Flutter app so users can generate the version 1 JSON format without writing it manually. Then add more narrowly scoped, validated operations only after confirming Studio Lite compatibility.
