use thiserror::Error;

pub type CoreResult<T> = Result<T, CoreError>;

#[derive(Debug, Error)]
pub enum CoreError {
    #[error("invalid configuration at {field}: {reason}")]
    InvalidConfig { field: String, reason: String },
    #[error("invalid project: {0}")]
    InvalidProject(String),
    #[error("unsupported schema version {found}; supported version is {supported}")]
    UnsupportedSchema { found: u32, supported: u32 },
    #[error("serialization error: {0}")]
    Serialization(#[from] serde_json::Error),
}
