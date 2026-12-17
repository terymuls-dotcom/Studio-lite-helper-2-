#![forbid(unsafe_code)]

use std::{
    collections::{BTreeMap, VecDeque},
    fs,
    net::TcpListener,
    path::{Path, PathBuf},
    sync::{Arc, Mutex},
    time::{SystemTime, UNIX_EPOCH},
};

use axum::{
    extract::{DefaultBodyLimit, Path as AxumPath, State},
    http::{HeaderMap, StatusCode},
    response::{IntoResponse, Response},
    routing::{get, post},
    Json, Router,
};
use axum_server::tls_rustls::RustlsConfig;
use rcgen::generate_simple_self_signed;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;
use tokio::task::JoinHandle;
use uuid::Uuid;

const LOCAL_ADDR: &str = "127.0.0.1:43821";
const LAN_ADDR: &str = "0.0.0.0:43822";
const MAX_BODY_BYTES: usize = 1_048_576;
const MAX_PREVIEW_OPERATIONS: usize = 50;
const MAX_PENDING_PREVIEWS: usize = 100;
const MAX_STUDIO_INSTANCES: usize = 2_000;
const MAX_LOG_ENTRIES: usize = 500;

#[derive(Clone)]
pub struct BridgeRuntime {
    data: Arc<Mutex<BridgeData>>,
    plugin_token: Arc<String>,
    data_dir: Arc<PathBuf>,
    lan_task: Arc<Mutex<Option<JoinHandle<()>>>>,
}

#[derive(Default)]
struct BridgeData {
    studio_connected: bool,
    last_heartbeat_unix: Option<u64>,
    studio_version: Option<String>,
    place_id: Option<String>,
    game_name: Option<String>,
    snapshot: Option<StudioSnapshot>,
    previews: BTreeMap<String, PendingPreview>,
    logs: VecDeque<StudioLog>,
    selected_script: Option<SelectedScript>,
    mobile_devices: BTreeMap<String, MobileGrant>,
    pairing_code: String,
    lan_enabled: bool,
    certificate_sha256: Option<String>,
    emergency_stop: bool,
    last_error: Option<String>,
    plugin_rate_window: u64,
    plugin_requests_in_window: u32,
    mobile_rate_window: u64,
    mobile_requests_in_window: u32,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BridgeInfo {
    pub local_endpoint: String,
    pub plugin_token: String,
    pub studio_connected: bool,
    pub last_heartbeat_unix: Option<u64>,
    pub studio_version: Option<String>,
    pub place_id: Option<String>,
    pub game_name: Option<String>,
    pub pending_preview_count: usize,
    pub lan_enabled: bool,
    pub lan_endpoint: String,
    pub lan_port: u16,
    pub pairing_code: Option<String>,
    pub certificate_sha256: Option<String>,
    pub paired_devices: Vec<PairedDeviceInfo>,
    pub lan_addresses: Vec<String>,
    pub emergency_stop: bool,
    pub last_error: Option<String>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PairedDeviceInfo {
    pub device_id: String,
    pub device_name: String,
    pub platform: String,
    pub paired_at_unix: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PathSegment {
    pub name: String,
    pub class_name: String,
    pub ordinal: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case", rename_all_fields = "camelCase")]
pub enum PluginOperation {
    CreateInstance {
        parent_path: Vec<PathSegment>,
        class_name: String,
        name: String,
    },
    DestroyInstance {
        path: Vec<PathSegment>,
    },
    SetProperty {
        path: Vec<PathSegment>,
        property: String,
        value: Value,
    },
    SetAttribute {
        path: Vec<PathSegment>,
        name: String,
        value: Value,
    },
    AddTag {
        path: Vec<PathSegment>,
        tag: String,
    },
    RemoveTag {
        path: Vec<PathSegment>,
        tag: String,
    },
    UpdateScriptSource {
        path: Vec<PathSegment>,
        source: String,
    },
}

impl PluginOperation {
    fn validate(&self) -> Result<(), String> {
        let validate_path = |path: &[PathSegment], allow_root: bool| {
            if (!allow_root && path.is_empty()) || path.len() > 32 {
                return Err("Instance path must contain 1-32 segments.".to_string());
            }
            for segment in path {
                if segment.name.is_empty()
                    || segment.name.len() > 100
                    || segment.class_name.is_empty()
                    || segment.class_name.len() > 100
                    || segment.ordinal == 0
                {
                    return Err("Invalid instance path segment.".to_string());
                }
            }
            Ok(())
        };

        match self {
            Self::CreateInstance { parent_path, class_name, name } => {
                validate_path(parent_path, true)?;
                let allowed = [
                    "Folder", "Model", "Part", "MeshPart", "Script", "LocalScript",
                    "ModuleScript", "ScreenGui", "Frame", "TextLabel", "TextButton",
                    "StringValue", "BoolValue", "NumberValue",
                ];
                if !allowed.contains(&class_name.as_str()) || name.is_empty() || name.len() > 100 {
                    return Err("CreateInstance class or name is not allowed.".to_string());
                }
            }
            Self::DestroyInstance { path } => validate_path(path, false)?,
            Self::SetProperty { path, property, value } => {
                validate_path(path, false)?;
                let allowed = [
                    "Name", "Anchored", "CanCollide", "Transparency", "Size", "Position",
                    "Color", "Material", "Text", "Visible", "Enabled", "BackgroundColor3",
                    "TextColor3",
                ];
                if !allowed.contains(&property.as_str()) {
                    return Err(format!("Property '{property}' is not in the mutation allow-list."));
                }
                if value.to_string().len() > 4_096 {
                    return Err("Property value is too large.".to_string());
                }
            }
            Self::SetAttribute { path, name, value } => {
                validate_path(path, false)?;
                if name.is_empty() || name.len() > 100 || value.to_string().len() > 4_096 {
                    return Err("Invalid attribute name or value size.".to_string());
                }
                if !(value.is_null() || value.is_boolean() || value.is_number() || value.is_string()) {
                    return Err("Attributes must be scalar JSON values in Stage 2.".to_string());
                }
            }
            Self::AddTag { path, tag } | Self::RemoveTag { path, tag } => {
                validate_path(path, false)?;
                if tag.is_empty() || tag.len() > 100 {
                    return Err("Invalid CollectionService tag.".to_string());
                }
            }
            Self::UpdateScriptSource { path, source } => {
                validate_path(path, false)?;
                if source.len() > 100_000 {
                    return Err("Script source exceeds the 100 KB Stage 2 change limit.".to_string());
                }
            }
        }
        Ok(())
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioInstance {
    pub name: String,
    pub class_name: String,
    pub path: Vec<PathSegment>,
    pub depth: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioSnapshot {
    pub captured_at_unix: u64,
    pub place_id: String,
    pub game_name: String,
    pub truncated: bool,
    pub instance_count: usize,
    pub instances: Vec<StudioInstance>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioLog {
    pub timestamp_unix: u64,
    pub message_type: String,
    pub message: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SelectedScript {
    pub name: String,
    pub class_name: String,
    pub path: Vec<PathSegment>,
    pub source: String,
    pub captured_at_unix: u64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PendingPreview {
    pub id: String,
    pub summary: String,
    pub operations: Vec<PluginOperation>,
    pub created_at_unix: u64,
    pub status: String,
    pub source: String,
}

#[derive(Debug, Clone)]
struct MobileGrant {
    device_name: String,
    platform: String,
    token: String,
    paired_at_unix: u64,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct HeartbeatPayload {
    studio_version: Option<String>,
    place_id: Option<String>,
    game_name: Option<String>,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct SnapshotPayload {
    place_id: String,
    game_name: String,
    truncated: bool,
    instances: Vec<StudioInstance>,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct LogBatchPayload {
    entries: Vec<StudioLog>,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct SelectedScriptPayload {
    name: String,
    class_name: String,
    path: Vec<PathSegment>,
    source: String,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct PairPayload {
    pairing_code: String,
    device_name: String,
    platform: String,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
struct PairResponse {
    device_id: String,
    access_token: String,
    certificate_sha256: String,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
struct CompletionPayload {
    applied: bool,
    message: Option<String>,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
struct MobileStatus {
    studio_connected: bool,
    last_heartbeat_unix: Option<u64>,
    place_id: Option<String>,
    game_name: Option<String>,
    pending_previews: Vec<PendingPreview>,
    recent_logs: Vec<StudioLog>,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
struct ApprovalResponse {
    id: String,
    approved: bool,
    operations: Vec<PluginOperation>,
}

impl BridgeRuntime {
    pub fn new(data_dir: PathBuf) -> Self {
        let mut data = BridgeData::default();
        data.pairing_code = Uuid::new_v4().to_string();
        Self {
            data: Arc::new(Mutex::new(data)),
            plugin_token: Arc::new(Uuid::new_v4().to_string()),
            data_dir: Arc::new(data_dir),
            lan_task: Arc::new(Mutex::new(None)),
        }
    }

    pub fn info(&self) -> BridgeInfo {
        let data = self.data.lock().expect("bridge state poisoned");
        let lan_addresses = local_ip_address::list_afinet_netifas()
            .map(|items| {
                items.into_iter()
                    .filter_map(|(_, address)| match address {
                        std::net::IpAddr::V4(ip) if !ip.is_loopback() => Some(ip.to_string()),
                        _ => None,
                    })
                    .collect()
            })
            .unwrap_or_default();

        BridgeInfo {
            local_endpoint: format!("http://{LOCAL_ADDR}"),
            plugin_token: self.plugin_token.as_str().to_string(),
            studio_connected: data.studio_connected && data.last_heartbeat_unix.is_some_and(|heartbeat| now_unix().saturating_sub(heartbeat) <= 15),
            last_heartbeat_unix: data.last_heartbeat_unix,
            studio_version: data.studio_version.clone(),
            place_id: data.place_id.clone(),
            game_name: data.game_name.clone(),
            pending_preview_count: data.previews.values()
                .filter(|preview| preview.status == "pending" || preview.status == "approved")
                .count(),
            lan_enabled: data.lan_enabled,
            lan_endpoint: "https://<desktop-lan-ip>:43822".into(),
            lan_port: 43822,
            pairing_code: data.lan_enabled.then(|| data.pairing_code.clone()),
            certificate_sha256: data.certificate_sha256.clone(),
            paired_devices: data.mobile_devices.iter().map(|(id, grant)| PairedDeviceInfo {
                device_id: id.clone(),
                device_name: grant.device_name.clone(),
                platform: grant.platform.clone(),
                paired_at_unix: grant.paired_at_unix,
            }).collect(),
            lan_addresses,
            emergency_stop: data.emergency_stop,
            last_error: data.last_error.clone(),
        }
    }

    pub async fn serve_local(self) -> Result<(), String> {
        let app = self.router(false);
        let listener = tokio::net::TcpListener::bind(LOCAL_ADDR)
            .await
            .map_err(|error| format!("Cannot bind local Studio plugin bridge at {LOCAL_ADDR}: {error}"))?;
        axum::serve(listener, app)
            .await
            .map_err(|error| format!("Local Studio plugin bridge error: {error}"))
    }

    fn router(&self, mobile: bool) -> Router {
        let mut app = Router::new()
            .route("/health", get(health))
            .route("/v1/plugin/heartbeat", post(plugin_heartbeat))
            .route("/v1/plugin/snapshot", post(plugin_snapshot))
            .route("/v1/plugin/logs", post(plugin_logs))
            .route("/v1/plugin/selected-script", post(plugin_selected_script))
            .route("/v1/plugin/approved", get(plugin_approved))
            .route("/v1/plugin/complete/{id}", post(plugin_complete))
            .with_state::<()>(self.clone())
            .layer(DefaultBodyLimit::max(MAX_BODY_BYTES));

        if mobile {
            app = app
                .route("/v1/mobile/pair", post(mobile_pair))
                .route("/v1/mobile/status", get(mobile_status))
                .route("/v1/mobile/snapshot", get(mobile_snapshot))
                .route("/v1/mobile/revoke", post(mobile_revoke))
                .route("/v1/mobile/approvals/{id}/approve", post(mobile_approve))
                .route("/v1/mobile/approvals/{id}/reject", post(mobile_reject));
        }
        app
    }

    pub async fn set_lan_enabled(&self, enabled: bool) -> Result<(), String> {
        if !enabled {
            if let Some(handle) = self.lan_task.lock().map_err(|_| "LAN task state unavailable")?.take() {
                handle.abort();
            }
            let mut data = self.data.lock().map_err(|_| "Bridge state unavailable")?;
            data.lan_enabled = false;
            data.mobile_devices.clear();
            data.certificate_sha256 = None;
            data.pairing_code = Uuid::new_v4().to_string();
            return Ok(());
        }

        if self.data.lock().map_err(|_| "Bridge state unavailable")?.lan_enabled {
            return Ok(());
        }

        fs::create_dir_all(self.data_dir.as_ref())
            .map_err(|error| format!("Cannot create companion certificate directory: {error}"))?;
        let cert_path = self.data_dir.join("companion-cert.pem");
        let key_path = self.data_dir.join("companion-key.pem");
        let fingerprint_path = self.data_dir.join("companion-cert.sha256");

        let fingerprint = if cert_path.exists() && key_path.exists() && fingerprint_path.exists() {
            fs::read_to_string(&fingerprint_path)
                .map_err(|error| format!("Cannot read certificate fingerprint: {error}"))?
        } else {
            let certified = generate_simple_self_signed(vec!["localhost".to_string()])
                .map_err(|error| format!("Cannot create local TLS certificate: {error}"))?;
            let cert_pem = certified.cert.pem();
            let key_pem = certified.signing_key.serialize_pem();
            write_private_file(&cert_path, cert_pem.as_bytes())?;
            write_private_file(&key_path, key_pem.as_bytes())?;
            let digest = Sha256::digest(certified.cert.der().as_ref());
            let fingerprint = hex::encode(digest);
            fs::write(&fingerprint_path, &fingerprint)
                .map_err(|error| format!("Cannot save certificate fingerprint: {error}"))?;
            fingerprint
        };

        let cert_pem = fs::read(&cert_path)
            .map_err(|error| format!("Cannot read TLS certificate: {error}"))?;
        let key_pem = fs::read(&key_path)
            .map_err(|error| format!("Cannot read TLS private key: {error}"))?;
        let tls = RustlsConfig::from_pem(cert_pem, key_pem)
            .await
            .map_err(|error| format!("Cannot configure local TLS: {error}"))?;

        let listener = TcpListener::bind(LAN_ADDR)
            .map_err(|error| format!("Cannot bind LAN companion at {LAN_ADDR}: {error}"))?;
        listener.set_nonblocking(true)
            .map_err(|error| format!("Cannot configure LAN listener: {error}"))?;

        let server = axum_server::from_tcp_rustls(listener, tls)
            .map_err(|error| format!("Cannot initialize secure LAN listener: {error}"))?;
        let app = self.router(true);
        let handle = tokio::spawn(async move {
            if let Err(error) = server.serve(app.into_make_service()).await {
                eprintln!("Secure LAN companion stopped: {error}");
            }
        });

        {
            let mut data = self.data.lock().map_err(|_| "Bridge state unavailable")?;
            data.lan_enabled = true;
            data.certificate_sha256 = Some(fingerprint);
            data.pairing_code = Uuid::new_v4().to_string();
            data.last_error = None;
        }
        *self.lan_task.lock().map_err(|_| "LAN task state unavailable")? = Some(handle);
        Ok(())
    }

    pub fn submit_preview(&self, summary: String, operations: Vec<PluginOperation>) -> Result<String, String> {
        if summary.trim().is_empty() || summary.len() > 240 {
            return Err("Preview summary must contain 1-240 characters.".into());
        }
        if operations.is_empty() || operations.len() > MAX_PREVIEW_OPERATIONS {
            return Err(format!("A change preview must contain 1-{MAX_PREVIEW_OPERATIONS} operations."));
        }
        for operation in &operations {
            operation.validate()?;
        }

        let mut data = self.data.lock().map_err(|_| "Bridge state unavailable")?;
        if data.emergency_stop {
            return Err("Emergency stop is active. Clear it before submitting new changes.".into());
        }
        if data.previews.len() >= MAX_PENDING_PREVIEWS {
            return Err("Pending preview limit reached. Resolve existing previews first.".into());
        }

        let id = Uuid::new_v4().to_string();
        data.previews.insert(id.clone(), PendingPreview {
            id: id.clone(),
            summary,
            operations,
            created_at_unix: now_unix(),
            status: "pending".into(),
            source: "desktop".into(),
        });
        Ok(id)
    }

    pub fn pending_previews(&self) -> Vec<PendingPreview> {
        self.data.lock().expect("bridge state poisoned").previews.values()
            .filter(|preview| preview.status == "pending" || preview.status == "approved")
            .cloned()
            .collect()
    }

    pub fn approve_preview(&self, id: &str) -> Result<(), String> {
        let mut data = self.data.lock().map_err(|_| "Bridge state unavailable")?;
        let preview = data.previews.get_mut(id).ok_or("Preview not found.")?;
        if preview.status != "pending" {
            return Err("Only pending previews can be approved.".into());
        }
        preview.status = "approved".into();
        Ok(())
    }

    pub fn reject_preview(&self, id: &str) -> Result<(), String> {
        let mut data = self.data.lock().map_err(|_| "Bridge state unavailable")?;
        let preview = data.previews.get_mut(id).ok_or("Preview not found.")?;
        if preview.status != "pending" {
            return Err("Only pending previews can be rejected.".into());
        }
        preview.status = "rejected".into();
        Ok(())
    }

    pub fn snapshot(&self) -> Option<StudioSnapshot> {
        self.data.lock().ok()?.snapshot.clone()
    }

    pub fn recent_logs(&self) -> Vec<StudioLog> {
        self.data.lock().map(|data| data.logs.iter().cloned().collect()).unwrap_or_default()
    }

    pub fn selected_script(&self) -> Option<SelectedScript> {
        self.data.lock().ok()?.selected_script.clone()
    }

    pub fn request_emergency_stop(&self) -> bool {
        if let Ok(mut data) = self.data.lock() {
            data.emergency_stop = true;
            for preview in data.previews.values_mut() {
                if preview.status == "pending" {
                    preview.status = "rejected".into();
                }
            }
            return true;
        }
        false
    }

    pub fn clear_emergency_stop(&self) {
        if let Ok(mut data) = self.data.lock() {
            data.emergency_stop = false;
        }
    }

    fn plugin_authorized(&self, headers: &HeaderMap) -> bool {
        let Some(header) = headers.get("x-studio-lite-token") else { return false; };
        let Ok(value) = header.to_str() else { return false; };
        if !constant_time_equal(value, &self.plugin_token) {
            return false;
        }
        let Ok(mut data) = self.data.lock() else { return false; };
        let now = now_unix();
        if now.saturating_sub(data.plugin_rate_window) >= 60 {
            data.plugin_rate_window = now;
            data.plugin_requests_in_window = 0;
        }
        if data.plugin_requests_in_window >= 300 {
            return false;
        }
        data.plugin_requests_in_window += 1;
        true
    }

    fn revoke_mobile_device(&self, headers: &HeaderMap) -> bool {
        let Some(value) = headers.get("authorization").and_then(|value| value.to_str().ok()) else { return false; };
        let Some(token) = value.strip_prefix("Bearer ") else { return false; };
        let Ok(mut data) = self.data.lock() else { return false; };
        let device_id = data.mobile_devices.iter()
            .find(|(_, grant)| constant_time_equal(token, &grant.token))
            .map(|(id, _)| id.clone());
        if let Some(id) = device_id {
            data.mobile_devices.remove(&id);
            true
        } else {
            false
        }
    }

    fn mobile_authorized(&self, headers: &HeaderMap) -> bool {
        let Some(value) = headers.get("authorization").and_then(|value| value.to_str().ok()) else {
            return false;
        };
        let Some(token) = value.strip_prefix("Bearer ") else { return false; };
        let Ok(mut data) = self.data.lock() else { return false; };
        let valid = data.mobile_devices.values()
            .any(|grant| constant_time_equal(token, &grant.token));
        if !valid {
            return false;
        }
        let now = now_unix();
        if now.saturating_sub(data.mobile_rate_window) >= 60 {
            data.mobile_rate_window = now;
            data.mobile_requests_in_window = 0;
        }
        if data.mobile_requests_in_window >= 180 {
            return false;
        }
        data.mobile_requests_in_window += 1;
        true
    }
}

fn write_private_file(path: &Path, bytes: &[u8]) -> Result<(), String> {
    fs::write(path, bytes).map_err(|error| format!("Cannot write secure local file: {error}"))?;
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        fs::set_permissions(path, fs::Permissions::from_mode(0o600))
            .map_err(|error| format!("Cannot restrict TLS key permissions: {error}"))?;
    }
    Ok(())
}

fn constant_time_equal(left: &str, right: &str) -> bool {
    left.len() == right.len() && bool::from(left.as_bytes().ct_eq(right.as_bytes()))
}

fn now_unix() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_secs()
}

async fn health() -> impl IntoResponse {
    Json(serde_json::json!({
        "service": "studio-lite-local-bridge",
        "status": "ok",
        "protocolVersion": 1,
        "authenticationRequired": true
    }))
}

async fn plugin_heartbeat(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    Json(payload): Json<HeartbeatPayload>,
) -> Response {
    if !state.plugin_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    if let Ok(mut data) = state.data.lock() {
        data.studio_connected = true;
        data.last_heartbeat_unix = Some(now_unix());
        data.studio_version = payload.studio_version;
        data.place_id = payload.place_id;
        data.game_name = payload.game_name;
    }
    Json(serde_json::json!({"accepted": true})).into_response()
}

async fn plugin_snapshot(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    Json(payload): Json<SnapshotPayload>,
) -> Response {
    if !state.plugin_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    if payload.instances.len() > MAX_STUDIO_INSTANCES
        || payload.place_id.len() > 32
        || payload.game_name.len() > 120
    {
        return (StatusCode::PAYLOAD_TOO_LARGE, "snapshot exceeds configured bounds").into_response();
    }

    let snapshot = StudioSnapshot {
        captured_at_unix: now_unix(),
        place_id: payload.place_id,
        game_name: payload.game_name,
        truncated: payload.truncated,
        instance_count: payload.instances.len(),
        instances: payload.instances,
    };
    if let Ok(mut data) = state.data.lock() {
        data.snapshot = Some(snapshot);
    }
    Json(serde_json::json!({"accepted": true})).into_response()
}

async fn plugin_logs(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    Json(payload): Json<LogBatchPayload>,
) -> Response {
    if !state.plugin_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    if payload.entries.len() > 100
        || payload.entries.iter().any(|entry| entry.message.len() > 2_000)
    {
        return (StatusCode::PAYLOAD_TOO_LARGE, "log batch exceeds configured bounds").into_response();
    }
    if let Ok(mut data) = state.data.lock() {
        for entry in payload.entries {
            data.logs.push_back(entry);
            while data.logs.len() > MAX_LOG_ENTRIES {
                data.logs.pop_front();
            }
        }
    }
    Json(serde_json::json!({"accepted": true})).into_response()
}

async fn plugin_selected_script(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    Json(payload): Json<SelectedScriptPayload>,
) -> Response {
    if !state.plugin_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    if payload.source.len() > 100_000 || payload.path.len() > 32 {
        return (StatusCode::PAYLOAD_TOO_LARGE, "script selection exceeds configured bounds").into_response();
    }
    if let Ok(mut data) = state.data.lock() {
        data.selected_script = Some(SelectedScript {
            name: payload.name,
            class_name: payload.class_name,
            path: payload.path,
            source: payload.source,
            captured_at_unix: now_unix(),
        });
    }
    Json(serde_json::json!({"accepted": true})).into_response()
}

async fn plugin_approved(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
) -> Response {
    if !state.plugin_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    let Ok(data) = state.data.lock() else { return StatusCode::INTERNAL_SERVER_ERROR.into_response(); };
    let approvals: Vec<ApprovalResponse> = data.previews.values()
        .filter(|preview| preview.status == "approved")
        .map(|preview| ApprovalResponse {
            id: preview.id.clone(),
            approved: true,
            operations: preview.operations.clone(),
        })
        .collect();
    Json(approvals).into_response()
}

async fn plugin_complete(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    AxumPath(id): AxumPath<String>,
    Json(payload): Json<CompletionPayload>,
) -> Response {
    if !state.plugin_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    let Ok(mut data) = state.data.lock() else { return StatusCode::INTERNAL_SERVER_ERROR.into_response(); };
    let Some(preview) = data.previews.get_mut(&id) else { return StatusCode::NOT_FOUND.into_response(); };
    if preview.status != "approved" {
        return StatusCode::CONFLICT.into_response();
    }
    preview.status = if payload.applied { "applied" } else { "failed" }.into();
    if let Some(message) = payload.message {
        data.logs.push_back(StudioLog {
            timestamp_unix: now_unix(),
            message_type: if payload.applied { "Information" } else { "Error" }.into(),
            message: format!("Studio Lite change {}: {}", if payload.applied { "applied" } else { "failed" }, message.chars().take(1_000).collect::<String>()),
        });
    }
    Json(serde_json::json!({"accepted": true})).into_response()
}

async fn mobile_pair(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    Json(payload): Json<PairPayload>,
) -> Response {
    if !headers.get("x-studio-lite-client").is_some_and(|value| value == "mobile") {
        return StatusCode::FORBIDDEN.into_response();
    }
    if payload.device_name.trim().is_empty()
        || payload.device_name.len() > 80
        || !["android", "ios", "ipados"].contains(&payload.platform.as_str())
    {
        return (StatusCode::BAD_REQUEST, "invalid device information").into_response();
    }

    let mut data = match state.data.lock() {
        Ok(value) => value,
        Err(_) => return StatusCode::INTERNAL_SERVER_ERROR.into_response(),
    };
    if !constant_time_equal(&payload.pairing_code, &data.pairing_code) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    let device_id = Uuid::new_v4().to_string();
    let access_token = Uuid::new_v4().to_string();
    let fingerprint = data.certificate_sha256.clone().unwrap_or_default();
    data.mobile_devices.insert(device_id.clone(), MobileGrant {
        device_name: payload.device_name,
        platform: payload.platform,
        token: access_token.clone(),
        paired_at_unix: now_unix(),
    });
    data.pairing_code = Uuid::new_v4().to_string();

    Json(PairResponse {
        device_id,
        access_token,
        certificate_sha256: fingerprint,
    }).into_response()
}

async fn mobile_status(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
) -> Response {
    if !state.mobile_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    let Ok(data) = state.data.lock() else { return StatusCode::INTERNAL_SERVER_ERROR.into_response(); };
    let pending_previews = data.previews.values()
        .filter(|preview| preview.status == "pending" || preview.status == "approved")
        .cloned()
        .collect();
    let recent_logs = data.logs.iter().rev().take(30).cloned().collect();
    Json(MobileStatus {
        studio_connected: data.studio_connected && data.last_heartbeat_unix.is_some_and(|heartbeat| now_unix().saturating_sub(heartbeat) <= 15),
        last_heartbeat_unix: data.last_heartbeat_unix,
        place_id: data.place_id.clone(),
        game_name: data.game_name.clone(),
        pending_previews,
        recent_logs,
    }).into_response()
}

async fn mobile_snapshot(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
) -> Response {
    if !state.mobile_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    let Ok(data) = state.data.lock() else { return StatusCode::INTERNAL_SERVER_ERROR.into_response(); };
    match &data.snapshot {
        Some(snapshot) => Json(snapshot).into_response(),
        None => StatusCode::NO_CONTENT.into_response(),
    }
}

async fn mobile_revoke(State(state): State<BridgeRuntime>, headers: HeaderMap) -> Response {
    if !state.mobile_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    if state.revoke_mobile_device(&headers) {
        Json(serde_json::json!({"revoked": true})).into_response()
    } else {
        StatusCode::UNAUTHORIZED.into_response()
    }
}

async fn mobile_approve(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    AxumPath(id): AxumPath<String>,
) -> Response {
    if !state.mobile_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    match state.approve_preview(&id) {
        Ok(()) => Json(serde_json::json!({"approved": true})).into_response(),
        Err(message) => (StatusCode::CONFLICT, message).into_response(),
    }
}

async fn mobile_reject(
    State(state): State<BridgeRuntime>,
    headers: HeaderMap,
    AxumPath(id): AxumPath<String>,
) -> Response {
    if !state.mobile_authorized(&headers) {
        return StatusCode::UNAUTHORIZED.into_response();
    }
    match state.reject_preview(&id) {
        Ok(()) => Json(serde_json::json!({"rejected": true})).into_response(),
        Err(message) => (StatusCode::CONFLICT, message).into_response(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mobile_device_can_revoke_its_own_grant() {
        let runtime = BridgeRuntime::new(PathBuf::from("."));
        let token = "test-mobile-token";
        runtime.data.lock().expect("state").mobile_devices.insert(
            "device-1".into(),
            MobileGrant {
                device_name: "Test phone".into(),
                platform: "android".into(),
                token: token.into(),
                paired_at_unix: now_unix(),
            },
        );
        let mut headers = HeaderMap::new();
        headers.insert(
            "authorization",
            format!("Bearer {token}").parse().expect("valid header"),
        );
        assert!(runtime.mobile_authorized(&headers));
        assert!(runtime.revoke_mobile_device(&headers));
        assert!(!runtime.mobile_authorized(&headers));
    }

    #[test]
    fn rejects_empty_destroy_path() {
        let operation = PluginOperation::DestroyInstance { path: vec![] };
        assert!(operation.validate().is_err());
    }

    #[test]
    fn rejects_non_allowlisted_property() {
        let operation = PluginOperation::SetProperty {
            path: vec![PathSegment {
                name: "Workspace".into(), class_name: "Workspace".into(), ordinal: 1,
            }],
            property: "Source".into(),
            value: Value::String("unexpected".into()),
        };
        assert!(operation.validate().is_err());
    }

    #[test]
    fn rejects_more_than_fifty_operations() {
        let runtime = BridgeRuntime::new(PathBuf::from("."));
        let operations = (0..51).map(|_| PluginOperation::AddTag {
            path: vec![PathSegment {
                name: "Workspace".into(), class_name: "Workspace".into(), ordinal: 1,
            }],
            tag: "Test".into(),
        }).collect();
        assert!(runtime.submit_preview("test".into(), operations).is_err());
    }
}
