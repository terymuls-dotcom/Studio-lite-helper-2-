# Desktop and mobile UX contracts — Stage 1

This document fixes the structural UX direction before either client shell is implemented. It is not a screenshot specification and does not claim the interfaces exist yet.

## Desktop workstation

### Primary layout
- **Floating compact pill:** project indicator, companion state, current job count, and expand control.
- **Developer drawer:** navigation rail for Projects, AI collaboration, Skills, Queue/Locks, 3D Workspace, Animation, Studio Bridge, Output and Settings.
- **Main work surface:** selected tool occupies the central region; inspector/context panel is dockable.
- **Status strip:** active project/revision, Studio connection, sync health, AI app availability and capability warnings.

### Interaction model
- Panel can collapse, dock to screen edges, resize and adjust opacity.
- Always-on-top is opt-in; user can disable it.
- Click-through must be explicitly toggled and visibly indicated. An escape hotkey restores interaction.
- Dragging/resizing must remain possible when multi-monitor layout or DPI changes.
- Window tracking follows a selected Roblox Studio window only after user consent.
- Any operation that changes project/Studio state has a preview, permission check and auditable result.
- Emergency stop cancels queued/running helper jobs where supported; it is not represented as a rollback guarantee.

### Accessibility and responsiveness
- Keyboard navigation and visible focus.
- High-contrast and system theme support.
- Text scaling without clipping.
- Monitor-aware minimum size and safe placement.
- Reduced motion option.

## Mobile companion

Mobile is a first-class touch workspace, not the desktop drawer squeezed into a phone.

### Navigation and information hierarchy
- Bottom navigation: Home, Projects, Collaborate, Queue, More.
- Project page: overview, files/scripts, DataModel snapshot, assets, activity and sync state.
- Collaboration page: AI client availability, assigned roles, handoff packets awaiting user action, review requests.
- Queue page: job state, lock owner/scope, priority, progress, cancellation and blocked reason.
- Asset pages: touch-friendly preview and lightweight scene inspection.
- Script pages: readable Luau editor/viewer, search, diagnostics and proposal review.
- Desktop connection page: paired device identity, granted scopes, connection health and revoke control.

### Touch and device behavior
- One-thumb primary actions; destructive actions separated from navigation.
- Pinch zoom/orbit and two-finger pan are reserved for the 3D viewer when Stage 3 arrives.
- Portrait and landscape layouts preserve current selection and draft state.
- Tablet uses a two-pane layout where width allows; phone uses a single-pane drill-down.
- Offline mode clearly labels stale data and queues proposals for later reconciliation.
- Notifications show completion/blocking summaries without embedding sensitive project content.

### Mobile authorization
- Mobile can inspect, draft and request approval.
- Desktop validates the paired device scope for every privileged action.
- Destructive Studio operations require desktop-side approval and a diff.
- Revoking a device invalidates future commands; offline UI must reflect that it cannot issue privileged operations.

## Shared visual language

Both clients share names, states, icons, project colors, job status semantics and capability warnings. Desktop and mobile optimize different interaction patterns but render the same versioned project and collaboration state.
