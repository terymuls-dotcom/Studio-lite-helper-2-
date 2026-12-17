# Nine-stage coordinated implementation program

Branch: `all-stages-implementation`

All nine stages are authorized for coordinated implementation. Work can proceed in parallel where contracts are stable; integration gates remain mandatory.

## Product invariants

- Flutter Android/iOS is the primary app. Desktop is optional and never required for local projects, drafts, skill search, cached assets, or navigation.
- Mobile cannot claim to run Roblox Studio. Live DataModel inspection and mutation require the authorized desktop plugin bridge.
- No paid developer API keys. AI integrations use installed-client handoffs with manual fallback and explicit response verification.
- No arbitrary downloaded code execution. Skill hooks are typed allow-listed actions.
- Lock enforcement occurs inside the final mutation transaction, not only at queue admission.
- Destructive Studio changes require explicit approval and recoverable ChangeHistoryService recording.
- Platform limitations and simulated traces are labeled honestly.

## Workstreams and acceptance gates

| Stage | Workstream | Required acceptance evidence |
|---|---|---|
| 1 | Architecture and shared foundation | schema validation, migrations, core crate tests |
| 2 | Mobile app and optional Studio bridge | Flutter analyze/test/build; Rust clippy/test; bridge protocol tests |
| 3 | 3D and animation | scene serialization, touch controls, import/export validation, deterministic animation tests |
| 4 | Skill registry | exactly 900 skills, 225/domain, unique IDs/names, schema and hook validation |
| 5 | Native AI handoffs | no API-key path, handoff tests, manual fallback |
| 6 | Collaboration | versioned blackboard, role routing, approvals, conflict/recovery tests |
| 7 | Queue and locks | SQLite atomic lock tests, contention, restart/lease recovery, mutation-boundary enforcement |
| 8 | End-to-end | reproducible sample project, packet fixtures, logs labeled simulated unless run against Studio |
| 9 | Release | CI matrix, security checks, performance measurements, signed-build instructions, troubleshooting |

## Dependency graph

- Stage 3 consumes project schemas and produces asset/animation interchange contracts.
- Stage 4 exposes a stable skill execution contract to Stages 6–8.
- Stage 5 provides AI handoff adapters to Stage 6; no adapter may claim a verified response without evidence.
- Stage 6 submits typed jobs to Stage 7.
- Stage 7 gates all Studio and project mutations.
- Stage 8 exercises Stages 2–7 with fixtures and optional real Studio.
- Stage 9 validates integration and packaging targets.

## Release honesty

CI success is not equivalent to mobile-store approval, iOS signing, physical-device performance, or live Roblox Studio compatibility. Those require their platform environments and human authorization.
