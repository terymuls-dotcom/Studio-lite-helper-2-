#!/usr/bin/env python3
"""Deterministically generate and validate the 900-skill catalog.

The catalog is data, not executable code. Runtime execution must dispatch only
the typed hook names in ALLOWED_HOOKS; promptTemplate is never eval'd.
"""
from __future__ import annotations
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "generated"
DOMAINS = {
    "GUI": {
        "prefix": "GUI", "hook": "gui.apply_spec", "target": "Roblox Studio UI",
        "targets": [
            "health bar", "resource meter", "inventory grid", "hotbar", "quest tracker",
            "dialog panel", "settings menu", "pause menu", "notification toast", "interaction prompt",
            "shop interface", "team roster", "map legend", "progress tracker", "mobile navigation bar"
        ],
        "actions": [
            ("Design", "Create a visual hierarchy, spacing scale, and component layout."),
            ("Build", "Construct the target from typed UI instances and reusable components."),
            ("Make responsive", "Define phone, tablet, and desktop breakpoints with safe-area handling."),
            ("Add accessibility", "Add readable labels, focus order, contrast checks, and scalable text."),
            ("Theme", "Apply semantic color, typography, spacing, and state tokens."),
            ("Animate", "Specify short, interruptible transitions and reduced-motion behavior."),
            ("Bind data", "Connect typed project state to display fields without untrusted evaluation."),
            ("Add validation", "Check required children, constraints, bounds, and duplicate identifiers."),
            ("Optimize", "Reduce layout work, unnecessary updates, and expensive visual effects."),
            ("Localize", "Prepare text keys, expansion-safe layouts, and fallback strings."),
            ("Add interaction", "Define explicit input states, disabled states, and action outcomes."),
            ("Test", "Generate deterministic viewport and interaction test cases."),
            ("Document", "Describe component structure, properties, and integration events."),
            ("Refactor", "Extract reusable components while preserving public identifiers."),
            ("Review", "Inspect usability, touch targets, overflow, and failure states.")
        ]
    },
    "ANIMATING": {
        "prefix": "ANIM", "hook": "animation.build_clip", "target": "Animation workspace",
        "targets": [
            "idle cycle", "walk cycle", "run cycle", "jump sequence", "landing recovery",
            "turn-in-place", "emote gesture", "tool equip", "tool unequip", "interaction reach",
            "climb cycle", "swim cycle", "victory pose", "transition blend", "custom R15 pose"
        ],
        "actions": [
            ("Plan", "Define clip intent, timing, rig assumptions, and validation bounds."),
            ("Block", "Create readable key poses with stepped timing before refinement."),
            ("Refine", "Improve arcs, spacing, weight, and pose continuity."),
            ("Mirror", "Generate a mirrored pose while preserving rig-side mapping."),
            ("Loop", "Align start and end poses and validate cyclic continuity."),
            ("Retarget", "Map source joints to a compatible target rig with missing-joint checks."),
            ("Blend", "Define blend windows and interruption-safe transition behavior."),
            ("Add root motion", "Specify root transform tracks with bounded displacement."),
            ("Bake", "Sample animation curves at a declared frame rate."),
            ("Optimize", "Reduce redundant keys while respecting an error tolerance."),
            ("Validate", "Check rig compatibility, keyframe ranges, and curve finiteness."),
            ("Preview", "Create a deterministic preview configuration and camera framing."),
            ("Export", "Serialize a versioned animation interchange document."),
            ("Compare", "Report pose and timing differences against a reference clip."),
            ("Document", "Record clip purpose, rig mapping, frame rate, and known limitations.")
        ]
    },
    "MODELING": {
        "prefix": "MOD", "hook": "modeling.apply_operation", "target": "3D viewport",
        "targets": [
            "low-poly prop", "environment module", "platform tile", "door assembly", "stair module",
            "barrier segment", "decorative column", "crate asset", "vehicle shell", "tree asset",
            "rock formation", "interior furnishing", "modular wall", "pickup collectible", "character accessory"
        ],
        "actions": [
            ("Plan", "Define dimensions, topology budget, pivots, and intended use."),
            ("Create", "Generate a base mesh from documented primitives and dimensions."),
            ("Extrude", "Apply a constrained extrusion to selected editable geometry."),
            ("Inset", "Create inset faces with validated thickness and boundary handling."),
            ("Bevel", "Apply bounded bevel segments and width with topology checks."),
            ("Mirror", "Create symmetry across a declared local or world axis."),
            ("Optimize", "Reduce redundant geometry while preserving silhouette tolerance."),
            ("Unwrap", "Generate UV islands and report overlap and texel-density issues."),
            ("Assign materials", "Bind named material slots and validate texture references."),
            ("Set pivot", "Place an origin and pivot according to the asset's interaction purpose."),
            ("Generate collision", "Create simplified collision geometry within a declared budget."),
            ("Validate scale", "Check units, bounds, transforms, normals, and export axes."),
            ("Preview", "Create a mobile-budget preview with controlled lighting."),
            ("Export", "Write a versioned GLB interchange asset and metadata."),
            ("Document", "Record dimensions, triangle count, materials, and export settings.")
        ]
    },
    "SCRIPTING": {
        "prefix": "SCR", "hook": "scripting.generate_module_spec", "target": "Luau project",
        "targets": [
            "player data service", "round state machine", "checkpoint system", "quest service",
            "inventory service", "interaction controller", "save schema", "settings service",
            "spawn coordinator", "matchmaking interface", "leaderboard adapter", "dialogue controller",
            "collection service", "client notification bus", "server validation module"
        ],
        "actions": [
            ("Plan", "Define module responsibilities, dependencies, and server/client ownership."),
            ("Scaffold", "Create typed Luau module boundaries and documented public interfaces."),
            ("Implement", "Produce a bounded implementation specification and safe code proposal."),
            ("Validate inputs", "Define server-side validation, limits, and rejection behavior."),
            ("Add state machine", "Specify states, legal transitions, and invalid-transition handling."),
            ("Add persistence", "Define versioned serialization, migration, and failure recovery."),
            ("Add events", "Specify typed event payloads and lifecycle cleanup."),
            ("Add tests", "Create deterministic unit and integration test cases."),
            ("Optimize", "Identify hot paths and bound allocations and remote traffic."),
            ("Secure", "Review trust boundaries, authorization, replay, and rate limits."),
            ("Refactor", "Separate responsibilities without changing public contracts."),
            ("Document API", "Describe exported functions, types, invariants, and examples."),
            ("Review errors", "Map expected failures to typed results and actionable diagnostics."),
            ("Integrate", "Define dependencies and DataModel placement for the module."),
            ("Audit", "Check for unsafe dynamic loading and client-authoritative state.")
        ]
    }
}

ALLOWED_HOOKS = {
    "gui.apply_spec", "animation.build_clip",
    "modeling.apply_operation", "scripting.generate_module_spec"
}
PLATFORMS = ["android", "ios", "windows", "macos"]
INPUT_SCHEMA = {
    "type": "object", "additionalProperties": False,
    "properties": {
        "projectId": {"type": "string", "minLength": 1, "maxLength": 128},
        "targetId": {"type": "string", "minLength": 1, "maxLength": 256},
        "options": {"type": "object"}
    },
    "required": ["projectId", "targetId"]
}

def build_catalog() -> list[dict]:
    skills = []
    for domain, spec in DOMAINS.items():
        for action_index, (action, purpose) in enumerate(spec["actions"], start=1):
            for target_index, target in enumerate(spec["targets"], start=1):
                ordinal = (action_index - 1) * len(spec["targets"]) + target_index
                skill_id = f'{spec["prefix"]}-{ordinal:03d}'
                name = f'{action} {target}'
                skills.append({
                    "id": skill_id,
                    "domain": domain,
                    "subCategory": action.lower().replace(" ", "-"),
                    "name": name,
                    "description": f'{purpose} Target: {target}.',
                    "inputs": INPUT_SCHEMA,
                    "outputs": {
                        "type": "object",
                        "required": ["status", "artifact"],
                        "properties": {
                            "status": {"enum": ["preview", "validated", "rejected"]},
                            "artifact": {"type": "object"}
                        }
                    },
                    "estimatedDurationMs": 15000 + action_index * 1000,
                    "requiredDomainLock": f'DOMAIN:{domain}',
                    "targetApp": spec["target"],
                    "promptTemplate": (
                        f'For project {{{{projectId}}}}, {action.lower()} the {target}. '
                        f'{purpose} Return a typed proposal; do not apply changes.'
                    ),
                    "studioActionHooks": [spec["hook"]],
                    "validationRules": [
                        "projectId and targetId must resolve inside the active project",
                        "hook must be present in the runtime allow-list",
                        "return a preview; mutation requires separate approval and lock check"
                    ],
                    "version": "1.0.0",
                    "tags": [domain.lower(), action.lower().replace(" ", "-"), target.replace(" ", "-")],
                    "supportedPlatforms": PLATFORMS,
                    "executionMode": "preview_then_approve",
                    "permissionRequirements": ["project.read", f"{domain.lower()}.propose"]
                })
    return skills

def validate(skills: list[dict]) -> None:
    ids = [s["id"] for s in skills]
    names = [s["name"] for s in skills]
    assert len(skills) == 900, f"expected 900 skills, got {len(skills)}"
    assert len(ids) == len(set(ids)), "duplicate IDs"
    assert len(names) == len(set(names)), "duplicate names"
    for domain, spec in DOMAINS.items():
        group = [s for s in skills if s["domain"] == domain]
        assert len(group) == 225, f"{domain}: expected 225, got {len(group)}"
        assert {s["id"] for s in group} == {
            f'{spec["prefix"]}-{i:03d}' for i in range(1, 226)
        }
    for skill in skills:
        assert skill["studioActionHooks"]
        assert set(skill["studioActionHooks"]) <= ALLOWED_HOOKS
        assert skill["requiredDomainLock"] == f'DOMAIN:{skill["domain"]}'
        assert skill["inputs"]["required"] == ["projectId", "targetId"]

def main() -> None:
    skills = build_catalog()
    validate(skills)
    OUT.mkdir(parents=True, exist_ok=True)
    payload = json.dumps(skills, indent=2, ensure_ascii=False) + "\n"
    (OUT / "skills.json").write_text(payload, encoding="utf-8")
    digest = hashlib.sha256(payload.encode("utf-8")).hexdigest()
    manifest = {
        "version": "1.0.0",
        "total": len(skills),
        "counts": {domain: sum(s["domain"] == domain for s in skills) for domain in DOMAINS},
        "sha256": digest,
        "generatedBy": "generate_catalog.py",
        "executionSafety": "typed allow-listed proposals only; no eval or arbitrary code execution"
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(manifest, indent=2))

if __name__ == "__main__":
    main()
