# Studio Lite Helper

A mobile-first Luau development companion for **Studio Lite by ScottSpiritWalker**, the Roblox game (experience ID 10959918411).

The Flutter app helps users draft Luau scripts, save offline work, copy code to the clipboard and paste it into Studio Lite's in-game script editor. It is not a desktop Roblox Studio controller.

## Product behavior

- Android and iOS are the primary platforms.
- Local Luau drafts and the skill library work offline.
- Script templates cover Script, LocalScript and ModuleScript.
- The user explicitly copies code, switches to Roblox, and pastes it into Studio Lite.
- No Roblox password, cookie, session token or account credentials are requested.
- No external code injection, app-memory inspection, traffic interception or automated in-game tapping.
- Direct live control of the Studio Lite Roblox experience is not claimed or implemented.

## Repository

- `mobile-app/`: Flutter/Dart Android and iOS application.
- `skills-registry-900/`: built-in skill catalog.
- `shared-schemas/`: portable project and proposal contracts.
- `overlay-shell/`, `studio-bridge/`: legacy optional desktop Roblox Studio tooling; not a Studio Lite connection and not required by the mobile app.

## Build

```sh
cd mobile-app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

See [mobile-app/README.md](mobile-app/README.md) for the Studio Lite copy/paste workflow and platform details.
