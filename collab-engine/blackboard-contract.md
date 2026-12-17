# Collaboration core contract (Stage 6)

The versioned blackboard schema is `shared-schemas/project-blackboard.schema.json`.

## Required behavior

- Every proposal records task ID, agent/client, role, base project revision and content hash.
- Reject stale proposals if the current revision differs from the proposal base revision.
- Proposals are append-only until a human or configured reviewer approves them.
- A role assignment never grants mutation permission.
- Before a change is staged, queue admission and final mutation must independently verify the resource lock.
- Concurrent edits to the same artifact produce a conflict record; never silently choose a winner.
- Keep audit metadata, but redact credentials and private source data from diagnostics.

## MVP routing

Architect/planner -> task breakdown; GUI designer -> UI specification; modeler -> scene proposal; animator -> animation proposal; Luau developer -> script proposal; QA/security reviewer -> findings. The router creates handoff packets only; native app execution is governed by Stage 5.
