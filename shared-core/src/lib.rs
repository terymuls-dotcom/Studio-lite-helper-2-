#![forbid(unsafe_code)]

//! Portable domain primitives shared by desktop services and contract tests.
//! Platform APIs, network listeners, UI code, and Roblox mutations do not belong here.

pub mod config;
pub mod error;
pub mod project;

pub use error::{CoreError, CoreResult};
pub use project::{ProjectDescriptor, ProjectId, ProjectKind};

/// Version of the cross-client domain contract implemented by this crate.
pub const DOMAIN_CONTRACT_VERSION: u32 = 1;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn contract_version_is_positive() {
        assert!(DOMAIN_CONTRACT_VERSION > 0);
    }

    #[test]
    fn project_ids_are_generated_and_round_trip() {
        let id = ProjectId::new();
        let parsed: ProjectId = id.to_string().parse().expect("valid UUID");
        assert_eq!(id, parsed);
    }
}
