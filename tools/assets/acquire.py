#!/usr/bin/env python3
"""Identified, cached, integrity-checked CC0 acquisition; Python standard library only.

Nothing in the game contacts these services. Run search to inspect the official
catalogs, pin a small selection, then acquire and verify it before Godot import.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import shutil
import sys
import time
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
import urllib.error
import urllib.parse
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[2]
USER_AGENT = "GrandThesisAuto-PrivateAssetPipeline/1.0 (offline game asset preparation)"
PH = "https://api.polyhaven.com"
ACG = "https://ambientcg.com/api/v3/assets"
LICENSES = {
    "polyhaven": "https://polyhaven.com/license",
    "ambientcg": "https://docs.ambientcg.com/license/",
}
POLICIES = {
    "polyhaven": "https://raw.githubusercontent.com/Poly-Haven/Public-API/master/ToS.md",
    "ambientcg": "https://docs.ambientcg.com/api/",
}
MAPS = {"albedo": "diff", "normal": "nor_gl", "roughness": "rough", "metallic": "metal", "ao": "ao"}


def digest(path: Path, algorithm: str = "sha256") -> str:
    result = hashlib.new(algorithm)
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            result.update(chunk)
    return result.hexdigest()


def atomic_json(path: Path, value: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_suffix(path.suffix + ".tmp")
    part.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    part.replace(path)


def safe_relative(value: str) -> Path:
    normalized = PurePosixPath(value.replace("\\", "/"))
    if normalized.is_absolute() or ".." in normalized.parts or not normalized.parts or ":" in normalized.parts[0]:
        raise ValueError(f"Unsafe asset path: {value}")
    return Path(*normalized.parts)


def check_file(path: Path, size: int | None = None, md5: str | None = None, sha256: str | None = None) -> bool:
    if not path.is_file() or (size is not None and path.stat().st_size != size):
        return False
    return (not md5 or digest(path, "md5") == md5) and (not sha256 or digest(path) == sha256)


def retry_delay(header: str | None, attempt: int, now: float | None = None) -> float:
    if header:
        try:
            return max(0.0, float(header))
        except ValueError:
            try:
                return max(0.0, parsedate_to_datetime(header).timestamp() - (time.time() if now is None else now))
            except (TypeError, ValueError):
                pass
    return min(60.0, 2.0 ** (attempt + 1))


class Client:
    def __init__(self, cache: Path, *, offline: bool = False, refresh: bool = False, interval: float = 1.1,
                 opener=None, sleep=time.sleep):
        self.cache = cache
        self.cache.mkdir(parents=True, exist_ok=True)
        self.offline = offline
        self.refresh = refresh
        self.interval = max(1.0, interval)
        self.opener = opener or urllib.request.urlopen
        self.sleep = sleep
        self.last_request = 0.0
        self.network_requests = 0
        self.network_bytes = 0
        self.cache_hits = 0

    def _open(self, url: str):
        if urllib.parse.urlparse(url).scheme != "https":
            raise ValueError("Only HTTPS provider URLs are allowed")
        for attempt in range(4):
            self.sleep(max(0.0, self.interval - (time.monotonic() - self.last_request)))
            self.last_request = time.monotonic()
            self.network_requests += 1
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": "*/*"})
            try:
                return self.opener(request, timeout=60)
            except urllib.error.HTTPError as error:
                retry = error.code in (429, 500, 502, 503, 504) and attempt < 3
                delay = retry_delay(error.headers.get("Retry-After"), attempt)
                error.close()
                if not retry:
                    raise
                self.sleep(delay)
            except urllib.error.URLError:
                if attempt == 3:
                    raise
                self.sleep(retry_delay(None, attempt))
        raise RuntimeError("Unreachable retry state")

    def download(self, url: str, path: Path, *, size: int | None = None, md5: str | None = None,
                 maximum: int = 350_000_000) -> Path:
        receipt = path.with_suffix(path.suffix + ".receipt.json")
        previous = json.loads(receipt.read_text()) if receipt.is_file() else {}
        valid = check_file(path, size, md5, previous.get("sha256")) and previous.get("url") == url
        if valid and not self.refresh:
            self.cache_hits += 1
            return path
        if self.offline:
            raise RuntimeError(f"Offline cache missing or corrupt: {path}")
        path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_suffix(path.suffix + ".partial")
        try:
            with self._open(url) as response, part.open("wb") as output:
                count = 0
                while chunk := response.read(1024 * 1024):
                    count += len(chunk)
                    if count > maximum:
                        raise ValueError(f"Download exceeds {maximum} byte budget: {url}")
                    output.write(chunk)
                self.network_bytes += count
            if not check_file(part, size, md5):
                raise ValueError(f"Provider size/hash mismatch: {url}")
            part.replace(path)
            atomic_json(receipt, {"url": url, "size": path.stat().st_size, "sha256": digest(path), "upstream_md5": md5})
        finally:
            part.unlink(missing_ok=True)
        return path

    def cached(self, url: str, *, extension: str = "json") -> Path:
        name = hashlib.sha256(url.encode()).hexdigest()
        return self.download(url, self.cache / "http" / f"{name}.{extension}", maximum=20_000_000)

    def json(self, url: str):
        return json.loads(self.cached(url).read_text(encoding="utf-8"))


def catalog(client: Client, provider: str, kind: str, query: str = ""):
    if provider == "polyhaven":
        kinds = {"material": "textures", "hdri": "hdris", "model": "models"}
        url = f"{PH}/assets?t={kinds[kind]}"
        # Adopt the already-identified discovery request, rather than repeat it.
        probe = Path("/tmp/gta-api-probe/polyhaven_textures.json")
        dest = client.cache / "http" / (hashlib.sha256(url.encode()).hexdigest() + ".json")
        if kind == "material" and probe.is_file() and not dest.exists() and not client.refresh:
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(probe, dest)
            atomic_json(dest.with_suffix(".json.receipt.json"), {"url": url, "size": dest.stat().st_size, "sha256": digest(dest)})
        assets = client.json(url)
        words = query.lower().split()
        return {asset_id: data for asset_id, data in assets.items() if all(w in (asset_id + " " + str(data)).lower() for w in words)}
    params = {"type": {"material": "material", "hdri": "hdri", "model": "3d-model"}[kind], "q": query,
              "limit": 30, "include": "title,url,dimensions,maps,downloads,tags"}
    result = client.json(ACG + "?" + urllib.parse.urlencode(params))
    return {data["id"]: data for data in result.get("assets", [])}


def ph_file(files: dict, name: str, resolution: int, formats=("jpg", "png")) -> dict | None:
    names = {key.lower(): key for key in files}
    aliases = {"diff": ("diff", "diffuse", "albedo", "color"),
               "rough": ("rough", "roughness"), "metal": ("metal", "metallic", "metalness"),
               "ao": ("ao", "ambientocclusion", "ambient_occlusion")}
    actual = next((names[key] for key in aliases.get(name.lower(), (name.lower(),)) if key in names), name)
    available = files.get(actual, {}).get(f"{resolution // 1024}k", {})
    for extension in formats:
        if extension in available:
            return dict(available[extension], extension=extension)
    return None


def file_record(path: Path, url: str, map_name: str, **extra) -> dict:
    return {"map": map_name, "path": path.relative_to(ROOT).as_posix(), "url": url,
            "sha256": digest(path), "size": path.stat().st_size, **extra}


def license_evidence(client: Client, provider: str) -> dict:
    url = LICENSES[provider]
    path = client.cached(url, extension="html")
    if b"CC0" not in path.read_bytes():
        raise ValueError(f"Expected CC0 policy missing from official license page: {url}")
    policy = client.cached(POLICIES[provider], extension="txt")
    return {"url": url, "sha256": digest(path), "policy_url": POLICIES[provider], "policy_sha256": digest(policy)}


def base_entry(selection: dict, metadata: dict, evidence: dict) -> dict:
    provider = selection["provider"]
    dims = metadata.get("dimensions", [])
    if isinstance(dims, dict):
        metres = [float(dims.get("width", 0)) / 100, float(dims.get("height", 0)) / 100]
    else:
        metres = [float(v) / 1000 for v in dims[:2]]
    tile = selection.get("tile_size_m") or (metres if len(metres) == 2 and min(metres) > 0 else [2.0, 2.0])
    return {"role": selection["role"], "provider": provider, "id": selection["id"],
            "name": metadata.get("name", metadata.get("title", selection["id"])), "kind": selection["kind"],
            "source_url": f"https://polyhaven.com/a/{selection['id']}" if provider == "polyhaven" else metadata.get("url", f"https://ambientcg.com/a/{selection['id']}"),
            "author": metadata.get("authors", {"Lennart Demes": "ambientCG creator"}),
            "license": "CC0-1.0", "license_url": LICENSES[provider], "license_evidence": evidence,
            "resolution": selection["resolution"], "tile_size_m": tile, "files": [],
            "intended_scene": "Mission 1 village / fictional connector", "production_readiness": "requires visual integration review",
            "modifications": ["Selected only required map/resolution; runtime filenames normalized"], "attribution_required_for_asset": False,
            "api_source_credit": "Poly Haven" if provider == "polyhaven" else "ambientCG",
            "provider_files_hash": metadata.get("files_hash")}


def acquire_ph(client: Client, selection: dict, metadata: dict, evidence: dict) -> dict:
    for key, expected in selection.get("expected_attributes", {}).items():
        if metadata.get("attributes", {}).get(key) != expected:
            raise ValueError(f"Pinned asset does not meet {key}={expected}: {selection['id']}")
    entry = base_entry(selection, metadata, evidence)
    files = client.json(f"{PH}/files/{selection['id']}")
    role, resolution = selection["role"], selection["resolution"]
    if selection["kind"] == "material":
        missing = []
        for map_name, ph_name in MAPS.items():
            info = ph_file(files, ph_name, resolution)
            if info is None:
                missing.append(map_name)
                continue
            destination = ROOT / "game/assets/textures" / role / f"{map_name}.{info['extension']}"
            cached = ROOT / "assets_source/raw" / selection["id"] / Path(urllib.parse.urlparse(info["url"]).path).name
            client.download(info["url"], cached, size=info.get("size"), md5=info.get("md5"))
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(cached, destination)
            entry["files"].append(file_record(destination, info["url"], map_name, upstream_md5=info.get("md5")))
        if any(name in missing for name in ("albedo", "normal", "roughness")):
            raise ValueError(f"Required PBR maps unavailable: {selection['id']} {missing}")
        entry["missing_optional_maps"] = missing
        entry["normal_convention"] = "OpenGL (+Y)"
    elif selection["kind"] == "hdri":
        info = ph_file(files, "hdri", resolution, ("hdr",))
        if info is None:
            raise ValueError("Pinned HDR resolution unavailable")
        destination = ROOT / "game/assets/hdri/outdoor.hdr"
        client.download(info["url"], destination, size=info.get("size"), md5=info.get("md5"))
        entry["files"].append(file_record(destination, info["url"], "hdri", upstream_md5=info.get("md5")))
    else:
        # Blend packages expose exact required dependencies; do not fetch 8K versions.
        info = ph_file(files, "blend", resolution, ("blend",))
        if info is None:
            raise ValueError(f"No pinned Blend at requested resolution: {selection['id']}; keys={list(files)}")
        raw = ROOT / "assets_source/raw/models" / role
        source = raw / f"{selection['id']}.blend"
        client.download(info["url"], source, size=info.get("size"), md5=info.get("md5"))
        entry["files"].append(file_record(source, info["url"], "model", upstream_md5=info.get("md5")))
        for relative, dep in info.get("include", {}).items():
            target = raw / safe_relative(relative)
            client.download(dep["url"], target, size=dep.get("size"), md5=dep.get("md5"))
            entry["files"].append(file_record(target, dep["url"], "dependency", upstream_md5=dep.get("md5")))
        entry["polygon_count_source"] = metadata.get("polycount")
        entry["dimensions_source_mm"] = metadata.get("dimensions")
        entry["production_readiness"] = "source acquired; Blender optimization pending"
    return entry


def safe_zip_members(archive: zipfile.ZipFile):
    total = 0
    for info in archive.infolist():
        safe_relative(info.filename)
        if (info.external_attr >> 16) & 0o170000 == 0o120000:
            raise ValueError("ZIP symbolic links are not allowed")
        total += info.file_size
        if total > 600_000_000:
            raise ValueError("ZIP expanded size exceeds selected asset budget")
        yield info


def acquire_acg(client: Client, selection: dict, metadata: dict, evidence: dict) -> dict:
    entry = base_entry(selection, metadata, evidence)
    attribute = f"{selection['resolution'] // 1024}K-JPG"
    candidates = [item for item in metadata.get("downloads", []) if item.get("attributes") == attribute and item.get("extension") == "zip"]
    if len(candidates) != 1:
        raise ValueError(f"Pinned ambientCG format unavailable or ambiguous: {selection['id']} {attribute}")
    info = candidates[0]
    raw = ROOT / "assets_source/raw" / selection["id"] / f"{selection['id']}_{attribute}.zip"
    client.download(info["url"], raw, size=info.get("size"))
    found = set()
    aliases = {"albedo": "_Color", "normal": "_NormalGL", "roughness": "_Roughness", "metallic": "_Metalness", "ao": "_AmbientOcclusion"}
    with zipfile.ZipFile(raw) as archive:
        members = list(safe_zip_members(archive))
        bad = archive.testzip()
        if bad:
            raise ValueError(f"ZIP CRC failed: {bad}")
        for map_name, suffix in aliases.items():
            matches = [member for member in members if Path(member.filename).stem.endswith(suffix) and Path(member.filename).suffix.lower() in (".jpg", ".png")]
            if not matches:
                continue
            if len(matches) != 1:
                raise ValueError(f"Ambiguous map in provider archive: {map_name}")
            member = matches[0]
            destination = ROOT / "game/assets/textures" / selection["role"] / (map_name + Path(member.filename).suffix.lower())
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes(archive.read(member))
            found.add(map_name)
            entry["files"].append(file_record(destination, info["url"], map_name, archive_member=member.filename, zip_crc32=f"{member.CRC:08x}", archive_sha256=digest(raw)))
    if not {"albedo", "normal", "roughness"} <= found:
        raise ValueError(f"Required ambientCG maps unavailable: {selection['id']}")
    entry["missing_optional_maps"] = sorted(set(aliases) - found)
    entry["normal_convention"] = "OpenGL (+Y)"
    entry["archive"] = {"url": info["url"], "sha256": digest(raw), "size": raw.stat().st_size, "integrity": "API size + ZIP CRC; provider does not supply a cryptographic hash in v3"}
    entry["modifications"].append("Provider distributes one ZIP per resolution; only Color/NormalGL/Roughness/Metalness/AmbientOcclusion extracted. DX, displacement and preview files excluded from runtime.")
    return entry


def verify(manifest: dict, *, runtime_only: bool = False) -> int:
    failures = 0
    if not isinstance(manifest.get("assets"), list) or not manifest["assets"]:
        print("FAIL empty or malformed asset manifest")
        return 1
    roles = set()
    for entry in manifest.get("assets", []):
        role = entry.get("role")
        if not isinstance(role, str) or role in roles:
            print("FAIL duplicate or invalid manifest role", role)
            failures += 1
        roles.add(role)
        if entry.get("license") != "CC0-1.0" or entry.get("license_url") != LICENSES.get(entry.get("provider")):
            print("FAIL license policy", entry.get("role"))
            failures += 1
        evidence = entry.get("license_evidence", {})
        if evidence.get("url") != entry.get("license_url") or len(evidence.get("sha256", "")) != 64:
            print("FAIL missing official license evidence", role)
            failures += 1
        maps = {record.get("map") for record in entry.get("files", [])}
        required = {"material": {"albedo", "normal", "roughness"}, "hdri": {"hdri"}, "model": {"model"}}
        if entry.get("kind") not in required or not required.get(entry.get("kind"), set()) <= maps:
            print("FAIL missing required asset files", role)
            failures += 1
        for record in entry.get("files", []):
            if runtime_only and not record["path"].startswith("game/"):
                continue
            path = ROOT / safe_relative(record["path"])
            if not check_file(path, record["size"], record.get("upstream_md5"), record["sha256"]):
                print("FAIL file integrity", record["path"])
                failures += 1
    return failures


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("search", "plan", "acquire", "verify"))
    parser.add_argument("--provider", choices=("polyhaven", "ambientcg"), default="polyhaven")
    parser.add_argument("--kind", choices=("material", "hdri", "model"), default="material")
    parser.add_argument("--query", default="")
    parser.add_argument("--selection", type=Path, default=ROOT / "assets_source/asset_selection.json")
    parser.add_argument("--manifest", type=Path, default=ROOT / "assets_source/asset_manifest.json")
    parser.add_argument("--role", action="append", help="Acquire a pinned subset; preserve other manifest entries")
    parser.add_argument("--offline", action="store_true")
    parser.add_argument("--refresh", action="store_true", help="Explicitly refresh metadata/downloads; default uses verified cache")
    parser.add_argument("--runtime-only", action="store_true", help="Verify distributable files without requiring ignored source caches")
    args = parser.parse_args(argv)
    if args.command == "verify":
        failures = verify(json.loads(args.manifest.read_text()), runtime_only=args.runtime_only)
        print(f"Integrity verification: {failures} failures")
        return 1 if failures else 0
    if args.command == "plan":
        selected = json.loads(args.selection.read_text())
        for entry in selected["assets"]:
            if not args.role or entry["role"] in args.role:
                print(json.dumps(entry, ensure_ascii=False))
        print("Plan only: no HTTP requests or downloads. IDs/resolutions remain pinned until selection is edited.")
        return 0
    client = Client(ROOT / "assets_source/cache", offline=args.offline, refresh=args.refresh)
    if args.command == "search":
        for asset_id, data in catalog(client, args.provider, args.kind, args.query).items():
            print(json.dumps({"id": asset_id, "name": data.get("name", data.get("title")), "dimensions": data.get("dimensions"), "polycount": data.get("polycount")}, ensure_ascii=False))
        return 0
    selection = json.loads(args.selection.read_text())
    old = json.loads(args.manifest.read_text()) if args.manifest.is_file() else {"assets": []}
    entries = {item["role"]: item for item in old["assets"]}
    evidence = {}
    for item in selection["assets"]:
        if args.role and item["role"] not in args.role:
            continue
        print(f"Acquire {item['role']}: {item['provider']}/{item['id']} {item['resolution']}", flush=True)
        provider = item["provider"]
        if provider not in evidence:
            evidence[provider] = license_evidence(client, provider)
        if provider == "polyhaven":
            metadata = catalog(client, provider, item["kind"]).get(item["id"])
        else:
            url = ACG + "?" + urllib.parse.urlencode({"id": item["id"], "include": "title,url,dimensions,maps,downloads", "limit": 1})
            rows = client.json(url).get("assets", [])
            metadata = rows[0] if rows and rows[0]["id"] == item["id"] else None
        if not metadata:
            raise ValueError(f"Pinned ID not present in official API: {item['id']}")
        entry = acquire_ph(client, item, metadata, evidence[provider]) if provider == "polyhaven" else acquire_acg(client, item, metadata, evidence[provider])
        entries[item["role"]] = entry
        manifest = {"schema_version": 1, "generated_utc": datetime.now(timezone.utc).isoformat(), "user_agent": USER_AGENT,
                    "api_pacing_seconds": client.interval, "runtime_networking": False,
                    "credits": "Assets acquired from Poly Haven and ambientCG; creators and CC0 source links below. No endorsement implied.",
                    "assets": list(entries.values())}
        atomic_json(args.manifest, manifest)
    print(f"Acquisition complete: {client.network_requests} HTTP requests, {client.network_bytes:,} network bytes, {client.cache_hits} verified cache hits")
    return verify({"assets": list(entries.values())})


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, zipfile.BadZipFile) as error:
        print(f"Asset pipeline failed: {error}", file=sys.stderr)
        raise SystemExit(1)
