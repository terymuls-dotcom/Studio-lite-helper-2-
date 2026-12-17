use std::{fmt, str::FromStr};

use serde::{Deserialize, Serialize};
use time::{format_description::well_known::Rfc3339, OffsetDateTime};
use uuid::Uuid;

use crate::{CoreError, CoreResult};

pub const PROJECT_SCHEMA_VERSION: u32 = 1;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(transparent)]
pub struct ProjectId(Uuid);

impl ProjectId {
    pub fn new() -> Self {
        Self(Uuid::new_v4())
    }
}

impl Default for ProjectId {
    fn default() -> Self {
        Self::new()
    }
}

impl fmt::Display for ProjectId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

impl FromStr for ProjectId {
    type Err = uuid::Error;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Uuid::parse_str(value).map(Self)
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "SCREAMING_SNAKE_CASE")]
pub enum ProjectKind {
    RobloxExperience,
    AssetLibrary,
}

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
                found: self.schema_version,
                supported: PROJECT_SCHEMA_VERSION,
            });
        }

        if self.name.trim().is_empty() || self.name.chars().count() > 120 {
            return Err(CoreError::InvalidProject(
                "name must contain 1 to 120 characters".into(),
            ));
        }

        let created = OffsetDateTime::parse(&self.created_at, &Rfc3339).map_err(|_| {
            CoreError::InvalidProject("createdAt must be an RFC 3339 timestamp".into())
        })?;
        let updated = OffsetDateTime::parse(&self.updated_at, &Rfc3339).map_err(|_| {
            CoreError::InvalidProject("updatedAt must be an RFC 3339 timestamp".into())
        })?;

        if updated < created {
            return Err(CoreError::InvalidProject(
                "updatedAt must not precede createdAt".into(),
            ));
        }

        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn descriptor() -> ProjectDescriptor {
        ProjectDescriptor {
            schema_version: PROJECT_SCHEMA_VERSION,
            id: ProjectId::new(),
            name: "Demo Experience".into(),
            kind: ProjectKind::RobloxExperience,
            revision: 0,
            created_at: "2026-12-17T08:00:00Z".into(),
            updated_at: "2026-12-17T08:00:00Z".into(),
        }
    }

    #[test]
    fn accepts_valid_descriptor() {
        assert!(descriptor().validate().is_ok());
    }

    #[test]
    fn rejects_invalid_timestamp() {
        let mut value = descriptor();
        value.created_at = "yesterday".into();
        assert!(value.validate().is_err());
    }

    #[test]
    fn rejects_update_before_creation() {
        let mut value = descriptor();
        value.updated_at = "2026-12-16T08:00:00Z".into();
        assert!(value.validate().is_err());
    }
}
