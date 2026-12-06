#!/usr/bin/env python3
"""Compress actual imported model textures and quarantine obsolete generated PNGs."""
from pathlib import Path
import hashlib
import json
from generate_materials import ROOT, write_import

manifest_path = ROOT / "assets_source/model_runtime_dependencies.json"
data = json.loads(manifest_path.read_text())
used = {ROOT / "game" / path.removeprefix("res://"): role for path, role in data["textures"].items()}
assert len(used) >= 10
for path, role in used.items():
    assert path.is_file() and path.parent == ROOT / "game/assets/models"
    write_import(path, role)
quarantine = ROOT / "assets_source/blender_work/obsolete_imports"
quarantine.mkdir(parents=True, exist_ok=True)
for path in (ROOT / "game/assets/models").glob("*.png"):
    if path not in used:
        path.replace(quarantine / path.name)
        sidecar = path.with_name(path.name + ".import")
        if sidecar.is_file():
            sidecar.replace(quarantine / sidecar.name)
data["verified_files"] = [{"path": str(p.relative_to(ROOT)), "map": role,
                           "size": p.stat().st_size, "sha256": hashlib.sha256(p.read_bytes()).hexdigest()}
                          for p, role in sorted(used.items())]
manifest_path.write_text(json.dumps(data, indent=2) + "\n")
print(f"Configured {len(used)} model textures; obsolete derivatives quarantined outside runtime")
