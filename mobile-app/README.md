# Studio Lite Helper — Android and iOS app

**Target experience:** [Studio Lite by ScottSpiritWalker on Roblox](https://www.roblox.com/games/10959918411/Studio-Lite). This is a Roblox experience that provides a simplified, mobile-friendly building and scripting workspace. It is not the desktop Roblox Studio application.

## Supported integration model

Studio Lite runs inside Roblox. The experience does not provide this helper with a supported external plugin endpoint or live-control API. Therefore the mobile app uses a safe, explicit clipboard workflow:

1. Draft Luau in Studio Lite Helper.
2. Copy the code to the device clipboard.
3. Switch to the Roblox app and open the Studio Lite experience.
4. In Studio Lite, create/select the appropriate Script, LocalScript or ModuleScript using its in-game Explorer and open the script editor.
5. Paste, inspect and save the code in Studio Lite.
6. Return to the helper to revise the local draft as needed.

The helper does not automate taps inside Roblox, inject code, inspect another app's private memory, intercept Roblox traffic, or request Roblox passwords, cookies or session tokens.

## Mobile features

- Local Luau editor with Script, LocalScript and ModuleScript starter templates.
- Copy-to-clipboard and paste-from-clipboard.
- Offline draft persistence using SQLite.
- Built-in skill catalog for scripting, modeling, GUI and animation planning.
- Explicit instructions for transferring code into the Studio Lite experience.
- Studio Lite Bridge tab that exports a validated JSON package for the in-game LocalScript prototype.


## AI app handoff

The AI Handoff tab uses the Android/iOS system share sheet to send a prepared prompt to a compatible installed app. It does not require an AI API key or hardcode a provider. Users choose the receiving app in the operating-system share UI, then copy the response in that app and import it from the clipboard in Studio Lite Helper. The app cannot read another app's private screen or automatically fetch its response. Review generated code before transferring it into Studio Lite.

## Studio Lite bridge prototype

The Bridge tab currently exports one validated `create_part` operation as JSON. Copy it into the in-game bridge LocalScript panel. The LocalScript validates the whole package before creating parts in the running session. This is a manual clipboard handoff, not live communication; runtime-created parts are not saved back into the editable place automatically.

## What is not supported

- Direct live connection to a running Studio Lite game.
- Reading the in-game Explorer or selected script automatically.
- Applying edits to the Roblox experience from outside Roblox.
- Automatic asset insertion or publishing.
- Treating desktop Roblox Studio plugin APIs as Studio Lite APIs.

Asset IDs and models can be used through Studio Lite's own in-game Toolbox when the user chooses to import them. Publishing and account permissions remain inside Roblox's official UI.

## Development

From this directory:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

iOS archive/signing requires macOS and Xcode. Android release builds are produced by the repository's GitHub Actions release workflow.
