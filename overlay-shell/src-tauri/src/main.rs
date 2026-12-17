#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
#![forbid(unsafe_code)]

mod bridge;

use bridge::{BridgeInfo, BridgeRuntime, PendingPreview, PluginOperation, StudioSnapshot, StudioLog};
use tauri::{Manager, State};

#[tauri::command]
fn get_bridge_info(state: State<'_, BridgeRuntime>) -> BridgeInfo {
    state.info()
}

#[tauri::command]
fn get_pending_previews(state: State<'_, BridgeRuntime>) -> Vec<PendingPreview> {
    state.pending_previews()
}

#[tauri::command]
fn submit_change_preview(
    summary: String,
    operations: Vec<PluginOperation>,
    state: State<'_, BridgeRuntime>,
) -> Result<String, String> {
    state.submit_preview(summary, operations)
}

#[tauri::command]
fn approve_change_preview(id: String, state: State<'_, BridgeRuntime>) -> Result<(), String> {
    state.approve_preview(&id)
}

#[tauri::command]
fn reject_change_preview(id: String, state: State<'_, BridgeRuntime>) -> Result<(), String> {
    state.reject_preview(&id)
}

#[tauri::command]
fn get_studio_snapshot(state: State<'_, BridgeRuntime>) -> Option<StudioSnapshot> {
    state.snapshot()
}

#[tauri::command]
fn get_recent_studio_logs(state: State<'_, BridgeRuntime>) -> Vec<StudioLog> {
    state.recent_logs()
}

#[tauri::command]
fn get_selected_script(state: State<'_, BridgeRuntime>) -> Option<bridge::SelectedScript> {
    state.selected_script()
}

#[tauri::command]
async fn set_lan_companion_enabled(
    enabled: bool,
    state: State<'_, BridgeRuntime>,
) -> Result<BridgeInfo, String> {
    state.set_lan_enabled(enabled).await?;
    Ok(state.info())
}

#[tauri::command]
fn emergency_stop(state: State<'_, BridgeRuntime>) -> bool {
    state.request_emergency_stop()
}

#[tauri::command]
fn clear_emergency_stop(state: State<'_, BridgeRuntime>) {
    state.clear_emergency_stop();
}

fn main() {
    tauri::Builder::default()
        .plugin(tauri_plugin_global_shortcut::Builder::new().build())
        .setup(|app| {
            let data_dir = app.path().app_data_dir()?;
            std::fs::create_dir_all(&data_dir)?;
            let bridge = BridgeRuntime::new(data_dir);
            app.manage(bridge.clone());

            tauri::async_runtime::spawn(async move {
                if let Err(error) = bridge.serve_local().await {
                    eprintln!("Studio Lite local bridge stopped: {error}");
                }
            });
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            get_bridge_info,
            get_pending_previews,
            submit_change_preview,
            approve_change_preview,
            reject_change_preview,
            get_studio_snapshot,
            get_recent_studio_logs,
            get_selected_script,
            set_lan_companion_enabled,
            emergency_stop,
            clear_emergency_stop
        ])
        .run(tauri::generate_context!())
        .expect("failed to run Studio Lite Helper");
}
