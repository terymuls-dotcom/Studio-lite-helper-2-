# System architecture — Studio Lite Helper

## Mission

Studio Lite Helper is a mobile Luau authoring companion for **Studio Lite by ScottSpiritWalker**, a Roblox experience that provides simplified building and scripting on mobile. It is not an add-on for desktop Roblox Studio.

## Product invariants

1. Android and iOS are the primary products.
2. Local Luau drafts and skill guidance work offline.
3. The user explicitly transfers code through the operating-system clipboard into Studio Lite's in-game script editor.
4. The app never claims a live connection to the Roblox experience.
5. No Roblox credentials, cookies or session tokens are requested or stored.
6. No code injection, private app-memory inspection, traffic interception or automated input into Roblox.
7. All code remains a draft until the user reviews and saves it inside Studio Lite.

## Technology

| Layer | Technology | Responsibility |
|---|---|---|
| Mobile app | Flutter + Dart | Luau editor, templates, skill catalog, navigation |
| Local persistence | SQLite | Offline drafts and preferences |
| Transfer | OS clipboard | Explicit copy/paste between apps |
| Roblox target | Studio Lite Roblox experience | User pastes and reviews code in its in-game editor |
| Optional legacy desktop tools | Tauri + Rust | Separate desktop Roblox Studio integration only; not required |

## Mobile workflow

1. User creates or edits Luau in the helper.
2. Draft is saved locally in SQLite.
3. User taps Copy for Studio Lite.
4. User switches to Roblox and opens Studio Lite.
5. User creates/selects a script in the in-game Explorer.
6. User pastes and reviews the code in the in-game script editor.
7. User saves and tests within Studio Lite.

## Deliberate limitations

Studio Lite does not expose a supported external plugin endpoint to this helper. Therefore no live bridge, automatic Explorer inspection, remote mutation, direct publishing, or automatic asset insertion is claimed. The in-game Toolbox remains the place to import supported Roblox assets. Roblox account permissions and publishing stay within Roblox's own UI.
