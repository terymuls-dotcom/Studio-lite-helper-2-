use serde::{Deserialize, Serialize};

use crate::{CoreError, CoreResult};

pub const CONFIG_SCHEMA_VERSION: u32 = 1;

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct AppConfig {
    pub schema_version: u32,
    pub app_id: String,
    pub network: NetworkConfig,
    pub storage: StorageConfig,
    pub features: FeatureFlags,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct NetworkConfig {
    pub companion_enabled: bool,
    pub listen_on_lan: bool,
    pub port: u16,
    pub require_pairing: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct StorageConfig {
    pub database_file: String,
    pub project_directory: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct FeatureFlags {
    pub experimental_features: bool,
    pub telemetry_enabled: bool,
}

impl AppConfig {
    pub fn validate(&self) -> CoreResult<()> {
        if self.schema_version != CONFIG_SCHEMA_VERSION {
            return Err(CoreError::UnsupportedSchema {
                found: self.schema_version,
                supported: CONFIG_SCHEMA_VERSION,
            });
        }

        if self.app_id.trim().is_empty() {
            return Err(CoreError::InvalidConfig {
                field: "appId".into(),
                reason: "must not be empty".into(),
            });
        }

        if self.network.port == 0 {
            return Err(CoreError::InvalidConfig {
                field: "network.port".into(),
                reason: "must be between 1 and 65535".into(),
            });
        }

        if self.network.listen_on_lan && !self.network.require_pairing {
            return Err(CoreError::InvalidConfig {
                field: "network.requirePairing".into(),
                reason: "LAN listening requires authenticated device pairing".into(),
            });
        }

        if self.storage.database_file.trim().is_empty()
            || self.storage.project_directory.trim().is_empty()
        {
            return Err(CoreError::InvalidConfig {
                field: "storage".into(),
                reason: "databaseFile and projectDirectory must not be empty".into(),
            });
        }

        Ok(())
    }

    pub fn from_json(input: &str) -> CoreResult<Self> {
        let config: Self = serde_json::from_str(input)?;
        config.validate()?;
        Ok(config)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn valid_config() -> AppConfig {
        AppConfig {
            schema_version: 1,
            app_id: "studio-lite-helper".into(),
            network: NetworkConfig {
                companion_enabled: false,
                listen_on_lan: false,
                port: 43821,
                require_pairing: true,
            },
            storage: StorageConfig {
                database_file: "studio-lite.sqlite3".into(),
                project_directory: "projects".into(),
            },
            features: FeatureFlags {
                experimental_features: false,
                telemetry_enabled: false,
            },
        }
    }

    #[test]
    fn rejects_zero_port() {
        let mut config = valid_config();
        config.network.port = 0;
        assert!(config.validate().is_err());
    }

    #[test]
    fn lan_requires_pairing() {
        let mut config = valid_config();
        config.network.listen_on_lan = true;
        config.network.require_pairing = false;
        assert!(config.validate().is_err());
    }

    #[test]
    fn valid_config_round_trips() {
        let input = serde_json::to_string(&valid_config()).expect("serialize");
        assert_eq!(
            AppConfig::from_json(&input).expect("valid config"),
            valid_config()
        );
    }
}
