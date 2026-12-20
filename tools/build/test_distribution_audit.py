#!/usr/bin/env python3
"""Focused failure/portability checks for distribution inventory tooling."""
import json
from pathlib import Path
import struct
import tempfile
import unittest

import audit_distribution as audit


class AuditTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.project = Path(self.temporary.name) / "game"
        self.project.mkdir()
        self.put("project.godot", 'config_version=5\n[application]\nrun/main_scene="res://main.tscn"\n')
        self.put("main.tscn", '[gd_scene format=3]\n[node name="Root" type="Node"]\n')

    def tearDown(self):
        self.temporary.cleanup()

    def put(self, name, content):
        target = self.project / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(content if isinstance(content, bytes) else content.encode())
        return target

    def run_audit(self):
        return audit.audit(self.project)

    def codes(self):
        return {issue["code"] for issue in self.run_audit()["issues"]}

    def test_native_fallback_user_paths_and_dynamic_assets_are_portable(self):
        self.put("main.gd", 'extends Node\nconst SAVE="user://checkpoint.json"\nvar f=ThemeDB.fallback_font\nvar p="res://models/%s.glb" % "tree"\n# load("/tmp/ignored-comment.png")\n')
        report = self.run_audit()
        self.assertTrue(report["passed"])
        self.assertEqual(report["user_data_paths"], ["user://checkpoint.json"])
        self.assertEqual(len(report["dynamic_patterns"]), 1)
        self.assertNotIn("project.godot", [p["path"] for p in report["runtime_inventory"]])

    def test_missing_resource_and_development_dependency_fail(self):
        self.put("main.gd", 'extends Node\nvar a=load("res://absent.png")\nvar b=load("res://tests/helper.gd")\n')
        self.put("tests/helper.gd", "extends Node\n")
        self.assertTrue({"missing_runtime_reference", "runtime_reference_to_development_file"} <= self.codes())

    def test_absolute_runtime_paths_fail_but_relative_user_data_does_not(self):
        self.put("data.json", json.dumps({"path": "C:\\Users\\Graduate\\photo.jpg", "save": "user://save.json"}))
        self.put("main.gd", 'extends Node\nvar p="/development.png"\n')
        self.assertIn("absolute_runtime_string", self.codes())

    def test_comments_and_credit_urls_do_not_become_runtime_dependencies(self):
        self.put("main.gd", '# HTTPRequest /home/private/test.png\nextends Node\nvar note="https://example.com/credits"\n')
        self.put("data.json", json.dumps({"credits": "https://example.com/credits"}))
        self.assertTrue(self.run_audit()["passed"])
        self.put("network.json", json.dumps({"video_path": "https://example.com/private.mp4"}))
        self.assertIn("external_runtime_resource_url", self.codes())

    def test_external_process_and_active_network_resource_are_found(self):
        self.put("main.gd", 'extends Node\nfunc go():\n OS.execute("python3",[])\n var t=load("https://example.com/image.png")\n')
        self.assertTrue({"runtime_external_operation", "external_runtime_resource_url"} <= self.codes())

    def test_lfs_pointer_is_not_an_asset(self):
        self.put("face.png", b"version https://git-lfs.github.com/spec/v1\noid sha256:abc\nsize 100\n")
        self.assertIn("git_lfs_pointer", self.codes())

    def test_uid_icon_resolves_from_import_metadata(self):
        self.put("face.png", b"image bytes")
        self.put("face.png.import", '[remap]\nuid="uid://abc"\n')
        self.put("export_presets.cfg", '[preset.0.options]\napplication/icon="uid://abc"\n')
        report = self.run_audit()
        self.assertTrue(report["passed"])
        self.assertEqual(report["build_only_settings"]["references"][0]["path"], "face.png")
        self.put("export_presets.cfg", '[preset.0.options]\napplication/icon="uid://missing"\n')
        self.assertIn("unresolved_build_icon_uid", self.codes())

    def test_glb_embedded_data_and_missing_external_image(self):
        def glb(data):
            text = json.dumps(data).encode()
            text += b" " * (-len(text) % 4)
            return struct.pack("<4sII", b"glTF", 2, 20 + len(text)) + struct.pack("<I4s", len(text), b"JSON") + text
        self.put("tree.glb", glb({"asset": {"version": "2.0"}, "buffers": [{"byteLength": 0}], "images": [{"bufferView": 0}]}))
        self.assertTrue(self.run_audit()["passed"])
        self.put("tree.glb", glb({"asset": {"version": "2.0"}, "images": [{"uri": "missing.png"}]}))
        self.assertIn("missing_model_dependency", self.codes())

    def test_imported_alias_is_present_but_not_false_load_proof(self):
        expected = [{"res_path": "res://face.png", "kind": "godot_resource", "sha256": "source"}]
        report = audit.compare_export(expected, {"files": ["res://face.png.import"]})
        self.assertTrue(report["passed"])
        self.assertFalse(report["load_proof_complete"])
        self.assertFalse(audit.compare_export(expected, {"files": ["res://face.png.import"]}, True)["passed"])
        proof = {"files": [], "resources": [{"path": "res://face.png", "exists": True, "loaded": True}]}
        self.assertTrue(audit.compare_export(expected, proof, True)["passed"])
        proof["resources"][0]["loaded"] = False
        self.assertFalse(audit.compare_export(expected, proof)["passed"])

    def test_missing_data_corruption_and_exported_tests_fail(self):
        expected = [{"res_path": "res://content.json", "kind": "raw_data", "sha256": "correct"}]
        self.assertFalse(audit.compare_export(expected, {"files": []})["passed"])
        proof = {"files": ["res://tests/secret.gdc"], "resources": [{"path": "res://content.json", "exists": True, "sha256": "incorrect"}]}
        result = audit.compare_export(expected, proof)
        self.assertFalse(result["passed"])
        self.assertEqual(result["hash_mismatch"], ["res://content.json"])
        self.assertEqual(result["development_files_present"], ["res://tests/secret.gdc"])


if __name__ == "__main__":
    unittest.main()
