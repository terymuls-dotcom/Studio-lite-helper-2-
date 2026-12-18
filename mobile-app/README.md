# Studio Lite Helper — Android and iOS app

**Target experience:** [Studio Lite by ScottSpiritWalker on Roblox](https://www.roblox.com/games/10959918411/Studio-Lite). This is a Roblox experience that provides a simplified, mobile-friendly building and scripting workspace. It is not the desktop Roblox Studio application.

## Supported integration model

Studio Lite runs inside Roblox. The experience does not provide this helper with a supported external plugin endpoint or live-control API. The app therefore uses explicit, user-controlled handoffs:

1. Draft Luau in Studio Lite Helper.
2. Copy code to the device clipboard.
3. Switch to Roblox and open Studio Lite.
4. Create/select the appropriate Script, LocalScript or ModuleScript in Studio Lite and paste, inspect and save the code.
5. Use the Bridge tab to export a validated JSON package and paste it into the in-game bridge LocalScript when building supported Parts.

The helper does not automate taps inside Roblox, inject code, inspect another app's private memory, intercept Roblox traffic, or request Roblox passwords, cookies or session tokens.

## Mobile Studio plugin connection

The Android app starts a loopback-only HTTP bridge on `127.0.0.1:8765`. The companion plugin can POST a task to `/plugin/task` and poll `/plugin/result` for the returned code. In the app, the task appears in AI Handoff. The user shares it to an installed AI app, copies the answer back, imports it, and presses **Send response to plugin**. The plugin then retrieves the response. This creates a plugin-to-app connection while keeping AI app handoff user-controlled. Mobile Studio must allow `HttpService:RequestAsync` to localhost. This integration is Android-only for now and has not yet been verified on a physical device.

## Mobile features

- Local Luau editor with Script, LocalScript and ModuleScript starter templates.
- Copy-to-clipboard and paste-from-clipboard.
- Offline draft persistence using SQLite.
- Built-in skill catalog for scripting, modeling, GUI and animation planning.
- Explicit instructions for transferring code into the Studio Lite experience.
- Studio Lite Bridge tab that exports a validated JSON package for the in-game LocalScript prototype.
- Android floating assistant shortcut, enabled only after the user explicitly grants Android's display-over-other-apps permission.

## Android floating assistant

Tap the picture-in-picture icon in the app header to open the floating assistant controls. Grant Android's **Display over other apps** permission, then choose **Start floating assistant**. The draggable bubble can be tapped to expand and dismissed from its own panel. Return to the same controls to stop it.

The overlay is a shortcut only. It does not read other apps' screens, inspect private app data, control Roblox, or automatically collect AI responses. iOS does not support this Android-style system-wide overlay; iOS users continue to use the in-app assistant and share sheet.

## AI app handoff

The AI Handoff tab uses the Android/iOS system share sheet to send a prepared prompt to a compatible installed app. Users choose the receiving app in the operating-system share UI, then copy the response in that app and import it from the clipboard in Studio Lite Helper. It does not require an AI API key or hardcode a provider. The app cannot read another app's private screen or automatically fetch its response. Review generated code before transferring it into Studio Lite.

## Studio Lite bridge prototype

The Bridge tab currently exports a validated `create_part` operation as JSON. Copy it into the in-game bridge LocalScript panel. The LocalScript validates the whole package before creating parts in the running session. The in-game bridge remains a manual clipboard handoff; runtime-created parts are not saved back into the editable place automatically.

## What is not supported

- Direct live connection to a running Studio Lite game.
- Reading the in-game Explorer or selected script automatically.
- Applying edits to the Roblox experience from outside Roblox.
- Automatic asset insertion or publishing.
- Treating desktop Roblox Studio plugin APIs as Studio Lite APIs.
- Android-style system-wide overlay on iOS.

Asset IDs and models can be used through Studio Lite's own in-game Toolbox when the user chooses to import them. Publishing and account permissions remain inside Roblox's official UI.

## Development

From this directory:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The Android release workflow generates the Flutter Android runner and patches its manifest with the opt-in overlay service declaration. iOS archive/signing requires macOS and Xcode.
