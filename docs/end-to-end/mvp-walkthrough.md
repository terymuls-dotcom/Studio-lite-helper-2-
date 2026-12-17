# End-to-end MVP walkthrough (Stage 8)

This fixture is a design/test scenario, not a claim that a live Roblox playtest has been run.

1. User creates project `checkpoint-demo` on mobile.
2. Planner creates tasks: GUI prompt, checkpoint model, idle animation, server checkpoint module, QA.
3. Each task gets a base project revision and typed proposal packet.
4. The scripting task acquires `DOMAIN:SCRIPTING`; competing scripting proposals wait.
5. Model proposal references scene schema; animation proposal references clip schema.
6. User imports AI output manually and reviews the diff.
7. Approved proposal is staged with an immutable content hash.
8. Paired desktop plugin receives only an allow-listed operation batch.
9. Plugin applies through ChangeHistoryService recording and returns operation results.
10. User starts a playtest in Studio; logs are captured by the plugin.
11. QA proposal is imported, validated and approved.
12. Mobile synchronizes revision and shows offline/online freshness.

## Example task

```json
{
  "schemaVersion": 1,
  "taskId": "task-checkpoint-module",
  "projectId": "checkpoint-demo",
  "agent": "Claude",
  "role": "Luau developer",
  "domainLock": "DOMAIN:SCRIPTING",
  "state": "WAITING_FOR_LOCK",
  "baseRevision": 3,
  "approvalRequired": true
}
```

Expected trace: task queued -> lock acquired -> proposal imported -> verifying -> approved -> staged -> Studio applied -> playtest requested -> QA review. Every trace in this document is illustrative until captured from a real paired Studio session.
