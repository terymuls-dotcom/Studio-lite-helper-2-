# Animation MVP (Stage 3)

Animation interchange is defined by `shared-schemas/animation.schema.json`. Clips specify rig type, FPS, duration, joint tracks and frame-indexed transforms.

MVP capabilities: load and validate a clip, list tracks, scrub a timeline, preview a pose sequence, and export the same versioned JSON. Validate frame bounds, finite numeric values, duplicate joint tracks and missing rig joints before export. R6/R15 retargeting and Motor6D fidelity require real Roblox Studio import tests before claiming compatibility.
