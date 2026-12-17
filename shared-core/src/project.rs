use std::{fmt, str::FromStr};
use serde::{Deserialize, Serialize};
use uuid::Uuid;
use crate::{CoreError, CoreResult};

pub const PROJECT_SCHEMA_VERSION: u32 = 1;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(transparent)]
pub struct ProjectId(Uuid);
impl ProjectId {
    pub fn new() -> Self { Self(Uuid::new_v4()) }
}
impl Default for ProjectId {
    fn default() -> Self { Self::new() }
}
impl fmt::Display for ProjectId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result { self.0.fmt(f) }
}
impl FromStr for ProjectId {
    type Err = uuid::Error;
    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Uuid::parse_str(value).map(Self)
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "SCREAMING_SNAKE_CASE")]
pub enum ProjectKind { RobloxExperience, AssetLibrary }

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct ProjectDescriptor {
    pub schema_version: u32,
    pub id: ProjectId,
    pub name: String,
    pub kind: ProjectKind,
    pub revision: u64,
    pub created_at: String,
    pub updated_at: String,
}
impl ProjectDescriptor {
    pub fn validate(&self) -> CoreResult<()> {
        if self.schema_version != PROJECT_SCHEMA_VERSION {
            return Err(CoreError::UnsupportedSchema {
                found: self.schema_version, supported: PROJECT_SCHEMA_VERSION,
            });
        }
        if self.name.trim().is_empty() || self.name.chars().count() > 120 {
            return Err(CoreError::InvalidProject(
                "name must contain 1 to 120 characters".into(),
            ));
        }
        if self.created_at.trim().is_empty() || self.updated_at.trim().is_empty() {
            return Err(CoreError::InvalidProject(
                "createdAt and updatedAt must be RFC 3339 timestamps".into(),
            ));
        }
        Ok(())
    }
}
