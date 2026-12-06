"""Material-generation invariants: no network, no Godot import or image dependency."""
import copy
import hashlib
import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("generate_materials", Path(__file__).with_name("generate_materials.py"))
generator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)


class MaterialGenerationTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.old_root = generator.ROOT
        generator.ROOT = Path(self.directory.name)
        self.addCleanup(setattr, generator, "ROOT", self.old_root)
        (generator.ROOT / "assets_source").mkdir()
        self.assets = []
        for role in generator.ROLE_SETTINGS:
            files = []
            for channel in ("albedo", "normal", "roughness", "ao"):
                path = generator.ROOT / "game/assets/textures" / role / f"{channel}.jpg"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(b"fixture:" + role.encode() + channel.encode())
                files.append({"map": channel, "path": str(path.relative_to(generator.ROOT)),
                              "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
            self.assets.append({"kind": "material", "role": role, "license": "CC0-1.0", "provider": "fixture",
                                "resolution": 2048, "tile_size_m": 2.5, "files": files, "normal_convention": "OpenGL"})

    def test_required_maps_channels_and_physical_scale(self):
        report = generator.generate({"assets": self.assets})
        self.assertEqual(len(report["materials"]), 8)
        resource = (generator.ROOT / "game/assets/materials/asphalt.tres").read_text()
        self.assertIn("uv1_scale = Vector3(0.40000000, 0.40000000, 0.40000000)", resource)
        self.assertIn("ao_enabled = true", resource)
        self.assertIn("roughness_texture_channel = 0", resource)
        self.assertIn("metallic = 0.0", resource)
        self.assertNotIn("metallic_texture =", resource)
        sidecar = generator.ROOT / "game/assets/textures/asphalt/normal.jpg.import"
        self.assertIn("compress/normal_map=1", sidecar.read_text())
        self.assertIn("mipmaps/generate=true", sidecar.read_text())

    def test_tampered_bytes_are_rejected(self):
        self.assets[0]["files"][0]["sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "Checksum mismatch"):
            generator.generate({"assets": self.assets})

    def test_license_and_normal_convention_fail_closed(self):
        assets = copy.deepcopy(self.assets)
        assets[0]["license"] = "unknown"
        with self.assertRaisesRegex(ValueError, "Unverified license"):
            generator.generate({"assets": assets})
        assets = copy.deepcopy(self.assets)
        assets[0]["normal_convention"] = "DirectX"
        with self.assertRaisesRegex(ValueError, "OpenGL normal"):
            generator.generate({"assets": assets})

    def test_import_update_preserves_engine_uid_and_is_idempotent(self):
        path = generator.ROOT / self.assets[0]["files"][0]["path"]
        sidecar = path.with_name(path.name + ".import")
        sidecar.write_text('[remap]\nuid="uid://fixture"\n[params]\ncompress/mode=0\n')
        generator.write_import(path, "albedo")
        first = sidecar.read_text()
        generator.write_import(path, "albedo")
        self.assertEqual(first, sidecar.read_text())
        self.assertIn('uid="uid://fixture"', first)
        self.assertEqual(first.count("compress/mode="), 1)

    def test_path_escape_is_rejected(self):
        with self.assertRaises(ValueError):
            generator.local_path("../../outside.jpg")


if __name__ == "__main__":
    unittest.main()
