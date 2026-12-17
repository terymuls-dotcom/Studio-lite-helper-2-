# MVP acceptance — Studio Lite Helper

## Must work

- Android app installs and launches.
- Luau editor opens offline.
- Script, LocalScript, ModuleScript and Part setup templates load.
- User can edit code, save it locally, close/reopen the app and recover the draft.
- Copy for Studio Lite places the exact editor text on the system clipboard.
- Paste clipboard imports text into the editor.
- Instructions accurately describe the user-driven in-game paste workflow.
- Skill library contains exactly 900 entries with unique IDs and names.
- The app does not request Roblox credentials or claim a live game connection.

## Explicit non-goals

- Direct connection to a running Studio Lite Roblox experience.
- Reading or mutating its private in-game DataModel from another app.
- Code injection, automated taps, memory access or traffic interception.
- Direct publishing or account management.

## Release platforms

Android CI build is a smoke test, not store approval. iOS archive/signing requires macOS/Xcode and Apple developer distribution setup. Physical-device checks are required for touch, clipboard behavior, persistence and battery.
