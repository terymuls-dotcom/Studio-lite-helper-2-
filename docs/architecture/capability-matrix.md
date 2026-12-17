# Platform capability matrix

This describes architecture targets, not a claim that all later-stage features are already implemented.

| Capability | Windows 10/11 | macOS | Android | iOS/iPadOS |
|---|---|---|---|---|
| Main application UI | Full target | Full target | Full, touch-first | Full, touch-first |
| Floating always-on-top overlay | Implemented desktop window controls | Implemented desktop window controls | Not enabled in Stage 2; future opt-in permission-gated service | No unrestricted system-wide overlay |
| Click-through overlay | Implemented via Tauri cursor-event control | Implemented via Tauri cursor-event control | Not desktop-equivalent | Not available |
| Global hotkeys | Implemented in desktop shell | Implemented through supported desktop shortcut APIs | Platform-limited | Platform-limited |
| Multi-monitor tracking | Full target | Full target | Not applicable | Not applicable |
| SQLite/offline cache | Full target | Full target | Full target | Full target |
| 3D viewport | WebGPU if supported; WebGL2 fallback | WebGPU if supported; WebGL2 fallback | Profiled renderer/reduced mode | Profiled renderer/reduced mode |
| Heavy mesh processing | Desktop delegated | Desktop delegated | Delegate when unsuitable | Delegate when unsuitable |
| Native AI handoff | Native detection and supported accessibility/clipboard | Same, OS-specific | Share sheet, clipboard, supported links | Share sheet, clipboard, supported links |
| AI busy/response detection | Only when observable | Only when observable | Usually manual confirmation | Usually manual confirmation |
| Roblox Studio connection | Desktop companion + plugin | Desktop companion + plugin | Paired desktop only | Paired desktop only |
| Direct Studio control from mobile | No | No | No | No |
| Background sync | Desktop service | Desktop service | OS-limited | OS-managed and limited |
| System-wide overlay | N/A | N/A | Opt-in and permission-gated | No |

## Rules

- "Full target" means the OS offers relevant primitives; product implementation and testing are still required.
- Missing permission, unsupported API, accessibility failure or app update must produce a visible unavailable/manual-handoff state.
- Security controls may never be bypassed to make a feature appear supported.
- On iOS, use supported widgets, share extensions, notifications and multitasking where available.
