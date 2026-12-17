# Stage 1 threat model

## Assets

Project files/scripts, Roblox hierarchy snapshots, local credentials and device identities, AI handoff content, user approvals, pairing state, audit records, and later queue/lock state.

## Trust boundaries

1. Flutter/Tauri UI to Rust host.
2. Desktop companion to mobile over LAN.
3. Desktop companion to Roblox Studio plugin.
4. Native AI applications and clipboard/share interfaces.
5. Project import/export files and untrusted external assets.

## Threats and controls

| Threat | Required control |
|---|---|
| UI invokes privileged operation | Typed allow-listed commands, validation, scoped capabilities |
| Malicious LAN client | Pairing, TLS identity, scoped permissions, rate limits, replay defense |
| Stolen mobile device | Per-device revoke, least privilege, short-lived sessions, secure storage |
| Replayed request | Sequence number, timestamp, idempotency record |
| Path traversal during import | Canonicalize paths, sandbox imports, reject traversal and symlink escapes |
| Malicious asset/oversized payload | Type validation, size budgets, parser isolation, bounded memory |
| Prompt/data leakage | User-mediated handoff, packet preview, secret redaction, no clipboard logging |
| AI destructive change | Diff preview, policy validation, approval gate, recoverable transaction |
| Queue/lock bypass | Check lock and authorization inside the final mutation transaction |
| Credential exposure | OS secure storage; redact logs; no credentials in config/SQLite |
| Compromised update | Signed artifacts, verified update metadata, rollback |
| Mobile bypasses desktop policy | Desktop authenticates and authorizes every privileged request |

## Secure defaults

- Companion disabled on first launch.
- Loopback bind by default.
- LAN listener requires explicit opt-in and authenticated pairing.
- Telemetry disabled by default and opt-in only.
- No developer API keys or password collection.
- No web-login wrappers or authentication/CAPTCHA bypass.
- No arbitrary shell execution from UI or AI agents.
- No silent destructive Studio changes.
- No trust based only on LAN presence.

## Logging policy

Log IDs, state transitions, authorization outcomes, timings and redacted error codes. Do not log access tokens, private keys, raw clipboard contents, full AI prompts by default or unredacted project secrets. Users control diagnostic export.

## Residual risks

OS accessibility/window automation surfaces may change after application updates. Local networks may be hostile. Native apps may not expose busy/response status. Degrade to visible manual operation rather than weakening security.
