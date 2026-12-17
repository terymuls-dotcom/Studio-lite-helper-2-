import json
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GENERATOR = ROOT / "skills-registry-900" / "generate_catalog.py"
OUTPUT = ROOT / "skills-registry-900" / "generated"

class SkillCatalogTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        subprocess.run([sys.executable, str(GENERATOR)], check=True, capture_output=True, text=True)
        cls.skills = json.loads((OUTPUT / "skills.json").read_text(encoding="utf-8"))
        cls.manifest = json.loads((OUTPUT / "manifest.json").read_text(encoding="utf-8"))

    def test_exactly_900_and_225_per_domain(self):
        self.assertEqual(len(self.skills), 900)
        self.assertEqual(self.manifest["total"], 900)
        self.assertEqual(self.manifest["counts"], {
            "GUI": 225, "ANIMATING": 225, "MODELING": 225, "SCRIPTING": 225
        })

    def test_ids_and_names_are_unique(self):
        self.assertEqual(len({s["id"] for s in self.skills}), 900)
        self.assertEqual(len({s["name"] for s in self.skills}), 900)

    def test_hooks_and_domain_locks_are_typed(self):
        allowed = {
            "gui.apply_spec", "animation.build_clip",
            "modeling.apply_operation", "scripting.generate_module_spec"
        }
        for skill in self.skills:
            self.assertTrue(set(skill["studioActionHooks"]) <= allowed)
            self.assertEqual(skill["requiredDomainLock"], f'DOMAIN:{skill["domain"]}')
            self.assertEqual(skill["executionMode"], "preview_then_approve")

if __name__ == "__main__":
    unittest.main()
