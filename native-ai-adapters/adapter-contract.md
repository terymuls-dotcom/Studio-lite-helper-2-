# Native AI handoff contract (Stage 5 core)

## Safety boundary

This integration never accepts developer API keys and never automates login, CAPTCHA, security dialogs, or protected app internals. Mobile supports user-initiated native app/share-sheet/clipboard handoff only. Desktop automation is allowed only through documented OS accessibility APIs and user-granted permissions.

## Packet

```json
{
  "schemaVersion": 1,
  "taskId": "task-uuid",
  "projectId": "project-uuid",
  "role": "Luau developer",
  "objective": "Propose a server-authoritative checkpoint module",
  "constraints": ["typed Luau", "no dynamic code loading", "preview only"],
  "expectedOutput": {"format": "markdown-plus-code", "mustInclude": ["files", "tests", "risks"]}
}
```

## Lifecycle

1. Build a minimal context packet with no secrets.
2. User chooses Gemini, Claude, or ChatGPT and explicitly invokes handoff.
3. Open the installed app using an OS-supported link or share sheet when available; otherwise copy packet and show manual steps.
4. User returns the response through paste/share/import.
5. Parse as untrusted proposal; attach task marker and content hash.
6. Validate schema, project revision, permissions and domain lock.
7. Require approval before any mutation.

A deep-link launch is not proof that the target app is installed, accepted the packet, or returned a response. Mark response received only after user import and validation. Busy state and cancellation are manual on mobile where no supported app API exists.
