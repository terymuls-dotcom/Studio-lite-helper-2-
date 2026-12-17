# Mobile 3D MVP (Stage 3)

The first mobile milestone is a lightweight scene inspector and preview, not a claim of full Blender parity.

## Core data

Scene interchange is defined by `shared-schemas/scene.schema.json`. Units are explicit; transforms are position (3), quaternion rotation (4), scale (3). Object IDs are stable across synchronization.

## Mobile interaction

- One finger: orbit.
- Two fingers: pan.
- Pinch: zoom.
- Tap: select object.
- Properties: edit numeric transforms in a side/bottom sheet.
- Low-memory mode: reduce texture resolution, shadow quality and visible object count.
- Heavy mesh operations are queued for a paired desktop worker; mobile never pretends those operations ran locally.

## Acceptance gate

Load, validate, list, select and preview a scene; preserve object IDs and transforms through JSON round-trip; show unsupported feature warnings rather than silently dropping data. A full mesh-editing toolset, graph editor and FBX pipeline remain later milestones.
