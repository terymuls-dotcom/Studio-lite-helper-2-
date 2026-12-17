# Queue and exclusive lock manager — Stage 7

Reserved for transactional job scheduling and exclusive DOMAIN, ASSET, INSTANCE and PLAYTEST locks. Enforcement must happen inside the final mutation transaction, not only at queue admission. Stage 1 establishes this security invariant; no functioning queue is claimed yet.
