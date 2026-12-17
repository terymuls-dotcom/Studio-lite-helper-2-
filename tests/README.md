# Verification baseline

Stage 1 checks:
- cargo fmt --all -- --check
- cargo clippy --workspace --all-targets -- -D warnings
- cargo test --workspace
- Parse config and schema JSON files.
- Apply migration 0001 to an empty SQLite database with foreign keys enabled.
- Validate valid and invalid project descriptors against project.schema.json.
- Check that no secrets are committed in config/source.

Cross-platform GUI, bridge, 3D, AI, locking and synchronization integration tests are added in their owning stages.
