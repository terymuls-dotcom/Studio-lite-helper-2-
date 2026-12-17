# Product capability matrix

Studio Lite Helper targets the Roblox experience **Studio Lite by ScottSpiritWalker** (experience ID 10959918411), not the desktop Roblox Studio application.

| Capability | Android | iOS/iPadOS |
|---|---|---|
| Mobile-first Luau editor | Yes | Yes |
| Script / LocalScript / ModuleScript templates | Yes | Yes |
| Copy Luau to system clipboard | Yes | Yes |
| Paste text from system clipboard | Yes | Yes |
| Offline draft persistence | Yes | Yes |
| Built-in skill catalog | Yes | Yes |
| Switch to Roblox and paste into Studio Lite | User-driven | User-driven |
| Direct live game connection | Not supported | Not supported |
| Read in-game Explorer or scripts externally | Not supported | Not supported |
| Inject code or automate in-game taps | Not supported | Not supported |
| Publish or manage Roblox account | Use Roblox's own UI | Use Roblox's own UI |

## Integration boundary

Studio Lite is a Roblox experience, not a desktop application with an installable plugin API. The helper cannot assume the experience exposes a supported external API. The supported integration is explicit clipboard handoff: draft in the helper, copy, switch to Roblox, paste into the in-game script editor, and review/save there.

The repository's Tauri/Rust desktop bridge and Roblox Studio plugin are legacy tools for the separate desktop Roblox Studio application. They are not part of the Studio Lite game integration and must not be presented as a way to connect to the Roblox experience.
