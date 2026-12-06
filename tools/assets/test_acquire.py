#!/usr/bin/env python3
"""Offline regression tests: transport/cache/integrity, archives and pinned selection."""
import hashlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
import urllib.error
import zipfile

SPEC = importlib.util.spec_from_file_location("gta_acquire", Path(__file__).with_name("acquire.py"))
api = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(api)


class FakeTransport:
    def __init__(self, payload=b"test asset", errors=()):
        self.payload = payload
        self.errors = list(errors)
        self.requests = []

    def __call__(self, request, timeout):
        self.requests.append(request)
        if self.errors:
            raise self.errors.pop(0)
        return io.BytesIO(self.payload)


class AssetPipelineTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.transport = FakeTransport()
        self.sleeps = []
        self.client = api.Client(self.base / "cache", opener=self.transport, sleep=self.sleeps.append)
        self.url = "https://api.polyhaven.com/test-asset"
        self.output = self.base / "cache/asset.bin"

    def tearDown(self):
        self.tmp.cleanup()

    def test_valid_cached_asset_makes_no_second_request(self):
        self.client.download(self.url, self.output, size=len(self.transport.payload))
        self.client.download(self.url, self.output, size=len(self.transport.payload))
        self.assertEqual(len(self.transport.requests), 1)
        self.assertEqual(self.client.cache_hits, 1)
        self.assertIn("GrandThesisAuto", self.transport.requests[0].get_header("User-agent"))

    def test_tampered_cache_is_detected_and_replaced(self):
        self.client.download(self.url, self.output)
        self.output.write_bytes(b"wrong data")
        self.client.download(self.url, self.output)
        self.assertEqual(len(self.transport.requests), 2)
        self.assertEqual(self.output.read_bytes(), self.transport.payload)

    def test_offline_valid_cache_works_without_transport(self):
        self.client.download(self.url, self.output)
        offline = api.Client(self.base / "cache", offline=True, opener=lambda *a, **k: self.fail("Network called"))
        offline.download(self.url, self.output)
        self.assertEqual(offline.network_requests, 0)

    def test_offline_corrupt_cache_fails(self):
        self.client.download(self.url, self.output)
        self.output.write_bytes(b"corrupt")
        self.client.offline = True
        with self.assertRaisesRegex(RuntimeError, "corrupt"):
            self.client.download(self.url, self.output)

    def test_upstream_hash_mismatch_never_installs(self):
        with self.assertRaisesRegex(ValueError, "hash mismatch"):
            self.client.download(self.url, self.output, md5="0" * 32)
        self.assertFalse(self.output.exists())
        self.assertFalse(self.output.with_suffix(".bin.partial").exists())

    def test_size_mismatch_never_installs(self):
        with self.assertRaisesRegex(ValueError, "size/hash mismatch"):
            self.client.download(self.url, self.output, size=9999)
        self.assertFalse(self.output.exists())

    def test_hash_verified_for_upstream_and_local_receipt(self):
        expected = hashlib.md5(self.transport.payload).hexdigest()
        self.client.download(self.url, self.output, md5=expected)
        receipt = json.loads(self.output.with_suffix(".bin.receipt.json").read_text())
        self.assertEqual(receipt["sha256"], hashlib.sha256(self.transport.payload).hexdigest())
        self.assertEqual(receipt["upstream_md5"], expected)

    def test_retry_after_is_honoured_for_rate_limit(self):
        self.transport.errors = [urllib.error.HTTPError(self.url, 429, "Rate limited", {"Retry-After": "3"}, None)]
        self.client.download(self.url, self.output)
        self.assertIn(3.0, self.sleeps)
        self.assertEqual(len(self.transport.requests), 2)

    def test_permission_errors_are_not_retried(self):
        self.transport.errors = [urllib.error.HTTPError(self.url, 403, "Denied", {}, None)]
        with self.assertRaises(urllib.error.HTTPError):
            self.client.download(self.url, self.output)
        self.assertEqual(len(self.transport.requests), 1)

    def test_https_only(self):
        with self.assertRaises(ValueError):
            self.client.download("http://example.com/file", self.output)
        self.assertEqual(len(self.transport.requests), 0)

    def test_download_budget_enforced(self):
        with self.assertRaisesRegex(ValueError, "budget"):
            self.client.download(self.url, self.output, maximum=1)
        self.assertFalse(self.output.exists())

    def test_archive_traversal_and_windows_paths_rejected(self):
        for name in ("../../escape", "/tmp/escape", "C:\\escape", "textures/../../escape"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                api.safe_relative(name)
        self.assertEqual(api.safe_relative("textures/normal.jpg"), Path("textures/normal.jpg"))

    def test_zip_symlinks_rejected(self):
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, "w") as archive:
            info = zipfile.ZipInfo("link")
            info.external_attr = 0o120777 << 16
            archive.writestr(info, "../../escape")
        stream.seek(0)
        with zipfile.ZipFile(stream) as archive, self.assertRaisesRegex(ValueError, "symbolic"):
            list(api.safe_zip_members(archive))

    def test_zip_normal_members_pass_crc_and_path_validation(self):
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, "w") as archive:
            archive.writestr("Texture_Color.jpg", b"color")
        stream.seek(0)
        with zipfile.ZipFile(stream) as archive:
            self.assertEqual(len(list(api.safe_zip_members(archive))), 1)
            self.assertIsNone(archive.testzip())

    def test_retry_date_and_backoff(self):
        self.assertEqual(api.retry_delay("Thu, 01 Jan 1970 00:01:00 GMT", 0, now=45), 15)
        self.assertEqual(api.retry_delay(None, 2), 8)

    def test_ph_normal_prefers_pinned_gl_not_dx(self):
        files = {"nor_dx": {"2k": {"jpg": {"url": "dx"}}}, "nor_gl": {"2k": {"jpg": {"url": "gl"}}}}
        self.assertEqual(api.ph_file(files, "nor_gl", 2048)["url"], "gl")
        self.assertIsNone(api.ph_file(files, "nor_gl", 1024))
        self.assertEqual(api.ph_file({"AO": {"1k": {"jpg": {"url": "ao"}}}}, "ao", 1024)["url"], "ao")

    def test_provider_unit_transforms(self):
        ph = {"provider": "polyhaven", "id": "fixture", "role": "test", "kind": "material", "resolution": 2048}
        acg = dict(ph, provider="ambientcg")
        self.assertEqual(api.base_entry(ph, {"dimensions": [3000, 2000]}, {})["tile_size_m"], [3, 2])
        self.assertEqual(api.base_entry(acg, {"dimensions": {"width": 110, "height": 250}}, {})["tile_size_m"], [1.1, 2.5])

    def test_selection_does_not_download_unpinned_catalog(self):
        selected = json.loads((api.ROOT / "assets_source/asset_selection.json").read_text())
        roles = [item["role"] for item in selected["assets"]]
        self.assertEqual(len(roles), len(set(roles)))
        self.assertTrue({"asphalt", "concrete", "plaster", "terracotta", "stone", "grass", "wood", "metal", "outdoor"} <= set(roles))
        self.assertTrue({item["provider"] for item in selected["assets"]} == {"polyhaven", "ambientcg"})
        self.assertTrue(all(item["resolution"] in (1024, 2048) for item in selected["assets"]))


if __name__ == "__main__":
    unittest.main()
