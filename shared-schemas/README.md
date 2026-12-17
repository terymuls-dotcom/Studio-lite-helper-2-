# Shared contracts

JSON Schema files in this directory are the language-neutral contract source for desktop Rust services, Flutter clients, and companion messages.

## Rules
- Every persisted or network object has an explicit schemaVersion.
- Breaking changes require a new schema version and migration.
- Reject unknown fields on security-sensitive commands unless forward compatibility is explicitly specified.
- Validate payload sizes, string lengths, enum values and identifiers at the receiving boundary.
- Never encode credentials, access tokens, private keys or passwords in project/config JSON.
- Generated client models do not replace source schemas.

## Stage 1 schemas
- project.schema.json: portable project descriptor.
- protocol-envelope.schema.json: authenticated request/response envelope metadata.
Command-specific payload schemas are added with their owning feature stages.
