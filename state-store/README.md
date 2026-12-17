# State store — Stage 1

SQLite migration 0001 establishes projects, devices, pairings, sync cursors, pending operations and redacted audit events. Migrations are forward-only, checksummed and transactional. Secret material belongs in platform secure storage, not this database.
