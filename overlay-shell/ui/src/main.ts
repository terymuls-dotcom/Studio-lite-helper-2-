import { invoke } from "@tauri-apps/api/core";
import { availableMonitors, getCurrentWindow, LogicalSize } from "@tauri-apps/api/window";
import { PhysicalPosition } from "@tauri-apps/api/dpi";
import { register, unregister } from "@tauri-apps/plugin-global-shortcut";
import "./style.css";

type BridgeInfo = {
  localEndpoint: string;
  pluginToken: string;
  studioConnected: boolean;
  lastHeartbeatUnix?: number | null;
  studioVersion?: string | null;
  placeId?: string | null;
  gameName?: string | null;
  pendingPreviewCount: number;
  lanEnabled: boolean;
  lanEndpoint: string;
  lanPort: number;
  pairingCode?: string | null;
  certificateSha256?: string | null;
  lanAddresses: string[];
  pairedDevices: Array<{ deviceId: string; deviceName: string; platform: string; pairedAtUnix: number }>;
  emergencyStop: boolean;
  lastError?: string | null;
};
type Preview = {
  id: string;
  summary: string;
  operations: unknown[];
  createdAtUnix: number;
  status: string;
  source: string;
};
type Snapshot = {
  capturedAtUnix: number;
  placeId: string;
  gameName: string;
  truncated: boolean;
  instanceCount: number;
  instances: Array<{ name: string; className: string; depth: number; path: unknown[] }>;
};
type SelectedScript = {
  name: string;
  className: string;
  source: string;
  capturedAtUnix: number;
};

const appWindow = getCurrentWindow();
const rootElement = document.querySelector<HTMLDivElement>("#app");
if (!rootElement) throw new Error("App root element missing");
const root: HTMLDivElement = rootElement;

let info: BridgeInfo | null = null;
let previews: Preview[] = [];
let snapshot: Snapshot | null = null;
let selectedScript: SelectedScript | null = null;
let clickThrough = false;
let alwaysOnTop = true;
let compact = false;
let opacity = 1;
let activeTab = "overview";
let refreshTimer: number | undefined;

root.innerHTML = `
  <div class="shell" id="shell">
    <header class="titlebar" data-tauri-drag-region>
      <div class="brand-mark">SL</div>
      <div class="brand-copy"><strong>Studio Lite Helper</strong><small>Desktop workstation</small></div>
      <span class="spacer"></span>
      <button class="icon-button" id="compact" title="Compact mode">—</button>
      <button class="icon-button" id="hide" title="Hide panel">×</button>
    </header>
    <div class="status-row">
      <span class="status-dot" id="studio-dot"></span>
      <span id="studio-status">Connecting to local bridge…</span>
      <span class="spacer"></span>
      <span class="tiny-status" id="pending-status">0 pending</span>
    </div>
    <nav class="tabs">
      <button data-tab="overview" class="tab active">Overview</button>
      <button data-tab="studio" class="tab">Studio</button>
      <button data-tab="changes" class="tab">Changes</button>
      <button data-tab="settings" class="tab">Settings</button>
    </nav>
    <main id="content" class="content"></main>
    <footer><span>Stage 2 · Desktop shell + Studio bridge</span><span id="clock-state">Local only</span></footer>
  </div>`;

function el<T extends HTMLElement>(selector: string): T {
  const node = root.querySelector<T>(selector);
  if (!node) throw new Error(`Missing UI element: ${selector}`);
  return node;
}
function escapeHtml(value: unknown): string {
  return String(value ?? "").replace(/[&<>"']/g, (c) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[c] as string);
}
function timeAgo(epoch?: number | null): string {
  if (!epoch) return "Never";
  const seconds = Math.max(0, Math.floor(Date.now() / 1000 - epoch));
  if (seconds < 60) return `${seconds}s ago`;
  if (seconds < 3600) return `${Math.floor(seconds / 60)}m ago`;
  return `${Math.floor(seconds / 3600)}h ago`;
}
function setNotice(message: string, bad = false): void {
  const target = root.querySelector<HTMLElement>("#notice");
  if (target) {
    target.textContent = message;
    target.className = bad ? "notice error" : "notice";
  }
}
async function refresh(): Promise<void> {
  try {
    info = await invoke<BridgeInfo>("get_bridge_info");
    previews = await invoke<Preview[]>("get_pending_previews");
    snapshot = await invoke<Snapshot | null>("get_studio_snapshot");
    selectedScript = await invoke<SelectedScript | null>("get_selected_script");
    el("#studio-dot").classList.toggle("online", info.studioConnected);
    el("#studio-status").textContent = info.studioConnected
      ? `Roblox Studio connected · ${info.gameName ?? "Experience"}`
      : "Roblox Studio plugin not connected";
    el("#pending-status").textContent = `${previews.length} pending`;
    el("#clock-state").textContent = info.lanEnabled ? "LAN pairing enabled" : "Local-only mode";
    const focused = document.activeElement as HTMLElement | null;
    const editing = focused !== null && (focused.tagName === "INPUT" || focused.tagName === "TEXTAREA");
    if (!editing) render();
  } catch (error) {
    setNotice(`Desktop service error: ${String(error)}`, true);
  }
}

function render(): void {
  if (!info) return;
  const content = el<HTMLElement>("#content");
  if (activeTab === "overview") {
    content.innerHTML = `
      <section class="hero">
        <div class="eyebrow">WORKSPACE STATUS</div>
        <h1>${escapeHtml(snapshot?.gameName ?? "Your Roblox workspace")}</h1>
        <p>${info.studioConnected ? "Studio plugin is paired with this desktop." : "Open Roblox Studio and enable the Studio Lite Helper plugin to connect."}</p>
        <div class="hero-meta">
          <span class="pill ${info.studioConnected ? "good" : "muted"}">${info.studioConnected ? "CONNECTED" : "WAITING"}</span>
          <span class="muted-text">${escapeHtml(snapshot ? `${snapshot.instanceCount} hierarchy entries` : "No hierarchy snapshot yet")}</span>
        </div>
      </section>
      <div class="metric-grid">
        <article class="metric"><span>Studio heartbeat</span><strong>${escapeHtml(timeAgo(info.lastHeartbeatUnix))}</strong></article>
        <article class="metric"><span>Change reviews</span><strong>${previews.length}</strong></article>
        <article class="metric"><span>Place ID</span><strong class="small-value">${escapeHtml(info.placeId ?? "—")}</strong></article>
        <article class="metric"><span>Studio version</span><strong class="small-value">${escapeHtml(info.studioVersion ?? "—")}</strong></article>
      </div>
      <section class="panel">
        <div class="panel-heading"><div><div class="eyebrow">QUICK ACTIONS</div><h2>Development controls</h2></div></div>
        <div class="action-grid">
          <button class="action-card" id="goto-studio"><span class="action-icon">▤</span><strong>Inspect hierarchy</strong><small>View last Studio snapshot</small></button>
          <button class="action-card" id="goto-changes"><span class="action-icon">✓</span><strong>Review changes</strong><small>Approve or reject proposals</small></button>
        </div>
      </section>
      <section class="panel">
        <div class="panel-heading"><div><div class="eyebrow">SAFETY</div><h2>Emergency queue lock</h2></div><span class="pill ${info.emergencyStop ? "danger" : "muted"}">${info.emergencyStop ? "STOP ACTIVE" : "READY"}</span></div>
        <p class="muted-text">Stops new helper change proposals from being submitted. Stage 7 will add full queue cancellation and lock recovery.</p>
        <button class="button ${info.emergencyStop ? "secondary" : "danger-button"}" id="emergency">${info.emergencyStop ? "Clear emergency stop" : "Activate emergency stop"}</button>
      </section>
      <div id="notice" class="notice"></div>`;
    el("#goto-studio").addEventListener("click", () => switchTab("studio"));
    el("#goto-changes").addEventListener("click", () => switchTab("changes"));
    el("#emergency").addEventListener("click", async () => {
      if (info?.emergencyStop) await invoke("clear_emergency_stop");
      else await invoke("emergency_stop");
      await refresh();
    });
  } else if (activeTab === "studio") {
    const items = snapshot?.instances.slice(0, 120) ?? [];
    content.innerHTML = `
      <section class="panel">
        <div class="panel-heading"><div><div class="eyebrow">ROBLOX STUDIO BRIDGE</div><h2>DataModel snapshot</h2></div><button class="button secondary" id="refresh-now">Refresh</button></div>
        <p class="muted-text">${snapshot ? `Captured ${escapeHtml(timeAgo(snapshot.capturedAtUnix))} · ${snapshot.truncated ? "truncated at configured limit" : "complete within configured bounds"}` : "No snapshot received. Use the plugin's Refresh Snapshot button in Studio."}</p>
        <div class="tree-list">${items.length ? items.map((item) => `<div class="tree-row" style="padding-left:${Math.min(item.depth, 8) * 14 + 10}px"><span class="tree-dot"></span><span>${escapeHtml(item.name)}</span><small>${escapeHtml(item.className)}</small></div>`).join("") : '<div class="empty-state">Nothing to display yet.</div>'}</div>
      </section>
      <section class="panel">
        <div class="panel-heading"><div><div class="eyebrow">SCRIPT INSPECTOR</div><h2>${escapeHtml(selectedScript?.name ?? "No script selected")}</h2></div></div>
        <p class="muted-text">${selectedScript ? escapeHtml(selectedScript.className) + " · captured " + timeAgo(selectedScript.capturedAtUnix) : "Select a Script, LocalScript or ModuleScript in the plugin and choose Inspect Selected Script. Source is only transferred after that action."}</p>
        <pre class="code-preview">${escapeHtml(selectedScript?.source ?? "-- Selected script source appears here after an explicit Studio plugin action.")}</pre>
      </section>`;
    el("#refresh-now").addEventListener("click", refresh);
  } else if (activeTab === "changes") {
    content.innerHTML = `
      <section class="panel">
        <div class="eyebrow">CHANGE REVIEW GATE</div><h2>Submit a preview</h2>
        <p class="muted-text">Operations are validated, reviewed here, and only then made available to the Studio plugin. Each applied batch is recorded with ChangeHistoryService for undo/redo.</p>
        <label class="field-label" for="summary">Change summary</label><input id="summary" class="text-input" maxlength="240" value="Create a generated project folder" />
        <label class="field-label" for="operations">Operations JSON</label>
        <textarea id="operations" class="code-input" spellcheck="false">${escapeHtml(JSON.stringify([{kind:"create_instance",parentPath:[],className:"Folder",name:"StudioLiteGenerated"}], null, 2))}</textarea>
        <button class="button primary" id="submit-preview">Create review preview</button>
        <div id="notice" class="notice"></div>
      </section>
      <section class="panel">
        <div class="panel-heading"><div><div class="eyebrow">PENDING</div><h2>Proposals awaiting review</h2></div><span class="pill muted">${previews.length}</span></div>
        ${previews.length ? previews.map((preview) => `
          <article class="preview-card">
            <div class="preview-head"><strong>${escapeHtml(preview.summary)}</strong><span class="pill ${preview.status === "approved" ? "good" : "muted"}">${escapeHtml(preview.status.toUpperCase())}</span></div>
            <small>${escapeHtml(preview.source)} · ${escapeHtml(timeAgo(preview.createdAtUnix))} · ${preview.operations.length} operations</small>
            <pre class="code-preview compact-code">${escapeHtml(JSON.stringify(preview.operations, null, 2))}</pre>
            ${preview.status === "pending" ? `<div class="button-row"><button class="button primary" data-approve="${escapeHtml(preview.id)}">Approve</button><button class="button secondary" data-reject="${escapeHtml(preview.id)}">Reject</button></div>` : '<p class="muted-text">Approved. The Studio plugin can now retrieve and apply this batch.</p>'}
          </article>`).join("") : '<div class="empty-state">No proposals pending review.</div>'}
      </section>`;
    el("#submit-preview").addEventListener("click", async () => {
      try {
        const raw = (el<HTMLTextAreaElement>("#operations")).value;
        const operations = JSON.parse(raw) as unknown[];
        const summary = (el<HTMLInputElement>("#summary")).value;
        const id = await invoke<string>("submit_change_preview", { summary, operations });
        setNotice(`Preview created: ${id}`);
        await refresh();
      } catch (error) {
        setNotice(`Could not create preview: ${String(error)}`, true);
      }
    });
    content.querySelectorAll<HTMLButtonElement>("[data-approve]").forEach((button) => {
      button.addEventListener("click", async () => {
        await invoke("approve_change_preview", { id: button.dataset.approve });
        await refresh();
      });
    });
    content.querySelectorAll<HTMLButtonElement>("[data-reject]").forEach((button) => {
      button.addEventListener("click", async () => {
        await invoke("reject_change_preview", { id: button.dataset.reject });
        await refresh();
      });
    });
  } else {
    content.innerHTML = `
      <section class="panel">
        <div class="eyebrow">DESKTOP SETTINGS</div><h2>Window and accessibility</h2>
        <div class="setting-row"><div><strong>Always on top</strong><small>Keep this panel above other windows.</small></div><button class="button secondary" id="top-toggle">${alwaysOnTop ? "Enabled" : "Disabled"}</button></div>
        <div class="setting-row"><div><strong>Click-through</strong><small>Pass pointer events to windows behind the panel. Toggle off with Ctrl/Cmd+Shift+Space.</small></div><button class="button secondary" id="click-toggle">${clickThrough ? "Enabled" : "Disabled"}</button></div>
        <div class="setting-row column"><label for="opacity"><strong>Panel opacity</strong><small>Adjust panel transparency.</small></label><input id="opacity" type="range" min="0.55" max="1" step="0.05" value="${opacity}" /></div>
        <div class="setting-row"><div><strong>Multi-monitor detection</strong><small>Available monitor information from Tauri.</small></div><button class="button secondary" id="monitors">Detect</button></div>
        <div id="monitor-result" class="muted-text"></div>
      </section>
      <section class="panel">
        <div class="eyebrow">MOBILE COMPANION</div><h2>Secure LAN pairing</h2>
        <p class="muted-text">LAN mode is off by default. Enabling it starts a TLS listener on your local network. Pair a phone using the one-time code and the SHA-256 certificate fingerprint shown below.</p>
        <button class="button ${info.lanEnabled ? "danger-button" : "primary"}" id="lan-toggle">${info.lanEnabled ? "Disable LAN companion" : "Enable LAN companion"}</button>
        ${info.lanEnabled ? `
          <div class="pairing-box">
            <label>Desktop address</label><strong>${escapeHtml(info.lanAddresses.join(", ") || "No LAN IPv4 address detected")}:43822</strong>
            <label>One-time pairing code</label><code>${escapeHtml(info.pairingCode ?? "")}</code>
            <label>Certificate SHA-256</label><code class="fingerprint">${escapeHtml(info.certificateSha256 ?? "")}</code>
          </div>` : ""}
        ${info.lastError ? `<p class="error-text">${escapeHtml(info.lastError)}</p>` : ""}
      </section>
      <section class="panel">
        <div class="eyebrow">ROBLOX STUDIO PLUGIN</div><h2>Local bridge credentials</h2>
        <p class="muted-text">Paste this short-lived token into the plugin's settings on this computer. It rotates when the desktop helper restarts. Never share it in screenshots or public issue reports.</p>
        <div class="token-row"><input id="plugin-token" class="text-input mono" readonly value="${escapeHtml(info.pluginToken)}" /><button class="button secondary" id="copy-token">Copy</button></div>
        <code class="endpoint">${escapeHtml(info.localEndpoint)}</code>
      </section>
      <div id="notice" class="notice"></div>`;
    el("#top-toggle").addEventListener("click", async () => {
      alwaysOnTop = !alwaysOnTop;
      await appWindow.setAlwaysOnTop(alwaysOnTop);
      render();
    });
    el("#click-toggle").addEventListener("click", async () => {
      clickThrough = !clickThrough;
      await appWindow.setIgnoreCursorEvents(clickThrough);
      render();
    });
    el<HTMLInputElement>("#opacity").addEventListener("input", (event) => {
      opacity = Number((event.target as HTMLInputElement).value);
      document.documentElement.style.setProperty("--panel-opacity", String(opacity));
      el("#shell").style.opacity = String(opacity);
      void appWindow.setOpacity(opacity).catch((error) => setNotice(`Native opacity is unavailable: ${String(error)}`, true));
    });
    el("#monitors").addEventListener("click", async () => {
      const monitors = await availableMonitors();
      el("#monitor-result").textContent = `${monitors.length} monitor(s) detected: ${monitors.map(m => `${m.size.width}×${m.size.height} @ ${m.scaleFactor}x`).join(", ")}`;
    });
    el("#lan-toggle").addEventListener("click", async () => {
      try {
        await invoke("set_lan_companion_enabled", { enabled: !info?.lanEnabled });
        await refresh();
      } catch (error) {
        setNotice(String(error), true);
      }
    });
    el("#copy-token").addEventListener("click", async () => {
      await navigator.clipboard.writeText(info?.pluginToken ?? "");
      setNotice("Plugin token copied to clipboard.");
    });
  }
}

function switchTab(tab: string): void {
  activeTab = tab;
  root.querySelectorAll<HTMLButtonElement>("[data-tab]").forEach((button) => {
    button.classList.toggle("active", button.dataset.tab === tab);
  });
  render();
}

root.querySelectorAll<HTMLButtonElement>("[data-tab]").forEach((button) => {
  button.addEventListener("click", () => switchTab(button.dataset.tab ?? "overview"));
});
el("#compact").addEventListener("click", async () => {
  compact = !compact;
  await appWindow.setSize(new LogicalSize(430, compact ? 106 : 720));
  el("#shell").classList.toggle("compact", compact);
});
el("#hide").addEventListener("click", () => appWindow.hide());

async function setupHotkeys(): Promise<void> {
  await register("CommandOrControl+Shift+Space", async () => {
    if (clickThrough) {
      clickThrough = false;
      await appWindow.setIgnoreCursorEvents(false);
    }
    const visible = await appWindow.isVisible();
    if (visible) await appWindow.hide();
    else await appWindow.show();
  });
  await register("CommandOrControl+Shift+Escape", async () => {
    await invoke("emergency_stop");
    await appWindow.show();
    await refresh();
  });
}
void setupHotkeys().catch((error) => console.error("Hotkey setup failed", error));
void refresh();
refreshTimer = window.setInterval(() => void refresh(), 2500);

let snapInProgress = false;
void appWindow.onMoved(async ({ payload }) => {
  if (snapInProgress) return;
  try {
    const monitors = await availableMonitors();
    const size = await appWindow.outerSize();
    const monitor = monitors.find((item) =>
      payload.x >= item.position.x && payload.x < item.position.x + item.size.width &&
      payload.y >= item.position.y && payload.y < item.position.y + item.size.height
    );
    if (!monitor) return;
    const left = monitor.position.x;
    const top = monitor.position.y;
    const right = left + monitor.size.width - size.width;
    const bottom = top + monitor.size.height - size.height;
    let x = payload.x;
    let y = payload.y;
    const threshold = 18;
    if (Math.abs(x - left) <= threshold) x = left;
    else if (Math.abs(x - right) <= threshold) x = right;
    if (Math.abs(y - top) <= threshold) y = top;
    else if (Math.abs(y - bottom) <= threshold) y = bottom;
    if (x !== payload.x || y !== payload.y) {
      snapInProgress = true;
      await appWindow.setPosition(new PhysicalPosition(x, y));
      snapInProgress = false;
    }
  } catch (error) {
    snapInProgress = false;
    console.warn("Edge snap unavailable on this platform", error);
  }
});

window.addEventListener("beforeunload", () => {
  if (refreshTimer !== undefined) window.clearInterval(refreshTimer);
  void unregister("CommandOrControl+Shift+Space");
  void unregister("CommandOrControl+Shift+Escape");
});
