#!/usr/bin/env python3
"""Generate offline Godot StandardMaterial3D resources from verified acquisition data.

No image library or network required. Texture sampling determines color space:
albedo uses Godot's source_color sampler; normal/roughness/metal/AO are linear.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
MAP_PROPERTIES = {"albedo": "albedo_texture", "normal": "normal_texture", "roughness": "roughness_texture", "metallic": "metallic_texture", "ao": "ao_texture"}
ROLE_SETTINGS = {
    "asphalt": (0.65, 0.0), "concrete": (0.55, 0.0),
    "plaster": (0.45, 0.0), "terracotta": (0.65, 0.0),
    "stone": (0.7, 0.0), "grass": (0.5, 0.0),
    "wood": (0.55, 0.0), "metal": (0.35, 0.85),
}


def local_path(value: str) -> Path:
    path = (ROOT / value).resolve()
    if not path.is_relative_to(ROOT / "game/assets") or not path.is_file():
        raise ValueError(f"Asset must exist within game/assets: {value}")
    return path


def resource_path(path: Path) -> str:
    return "res://" + path.relative_to(ROOT / "game").as_posix()


def write_import(path: Path, map_name: str) -> None:
    """Preserve Godot-assigned UID/cache paths while updating import parameters."""
    sidecar = path.with_name(path.name + ".import")
    if sidecar.exists():
        text = sidecar.read_text()
    else:
        text = (f'[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
                f'[deps]\nsource_file="{resource_path(path)}"\n\n[params]\n')
    values = {"compress/mode": "2", "compress/high_quality": "false",
              "compress/normal_map": "1" if map_name == "normal" else "2",
              "mipmaps/generate": "true", "process/normal_map_invert_y": "false",
              "process/size_limit": "0", "detect_3d/compress_to": "0"}
    if map_name == "hdri":
        # RGBE9995 works across GL and Vulkan; avoid an HDR/BC6H-only fallback.
        values.update({"compress/mode": "0", "compress/hdr_compression": "0",
                       "process/hdr_as_srgb": "false"})
    for key, value in values.items():
        pattern = rf"(?m)^{re.escape(key)}=.*$"
        if re.search(pattern, text):
            text = re.sub(pattern, f"{key}={value}", text)
        else:
            text += f"{key}={value}\n"
    sidecar.write_text(text)


def generate(manifest: dict, verify: bool = True) -> dict:
    output = ROOT / "game/assets/materials"
    output.mkdir(parents=True, exist_ok=True)
    report = {"schema_version": 1, "generator": "tools/assets/generate_materials.py", "materials": []}
    roles: set[str] = set()
    for asset in manifest["assets"]:
        if asset["kind"] == "model":
            continue
        role = asset["role"]
        if asset.get("license") != "CC0-1.0":
            raise ValueError(f"Unverified license for {role}")
        if role in roles:
            raise ValueError(f"Duplicate material role {role}")
        roles.add(role)
        maps: dict[str, Path] = {}
        for record in asset["files"]:
            channel = record["map"]
            if channel not in {*MAP_PROPERTIES, "hdri"}:
                continue
            path = local_path(record["path"])
            if verify and hashlib.sha256(path.read_bytes()).hexdigest() != record["sha256"]:
                raise ValueError(f"Checksum mismatch: {record['path']}")
            if channel == "normal" and not asset.get("normal_convention", "").startswith("OpenGL"):
                raise ValueError(f"Expected OpenGL normal map for {role}")
            maps[channel] = path
            write_import(path, channel)
        if asset["kind"] == "hdri":
            if "hdri" not in maps:
                raise ValueError("Outdoor HDRI missing")
            sky = ('[gd_resource type="PanoramaSkyMaterial" load_steps=2 format=3]\n\n'
                   f'[ext_resource type="Texture2D" path="{resource_path(maps["hdri"])}" id="1"]\n\n'
                   '[resource]\npanorama = ExtResource("1")\nenergy_multiplier = 0.65\n')
            (output / "outdoor_sky.tres").write_text(sky)
            continue
        if role not in ROLE_SETTINGS or not {"albedo", "normal", "roughness"}.issubset(maps):
            raise ValueError(f"Incomplete/unknown material: {role}")
        normal_strength, metallic_value = ROLE_SETTINGS[role]
        tile = asset.get("tile_size_m", 2.0)
        if isinstance(tile, (list, tuple)):
            tile = min(float(v) for v in tile[:2] if float(v) > 0)
        tile = float(tile)
        if not 0.1 <= tile <= 50:
            raise ValueError(f"Invalid physical tile size {role}: {tile}")
        keys = sorted(maps)
        lines = [f'[gd_resource type="StandardMaterial3D" load_steps={len(keys)+1} format=3]', ""]
        for index, channel in enumerate(keys, 1):
            lines.append(f'[ext_resource type="Texture2D" path="{resource_path(maps[channel])}" id="{index}"]')
        lines += ["", "[resource]", f'resource_name = "{role} · {asset["provider"]} · CC0"',
                  "albedo_color = Color(1, 1, 1, 1)", "roughness = 1.0",
                  f"metallic = {1.0 if 'metallic' in maps else metallic_value}",
                  "normal_enabled = true", f"normal_scale = {normal_strength}",
                  "texture_filter = 5", "texture_repeat = true",
                  "uv1_triplanar = false", "uv1_world_triplanar = false",
                  f"uv1_scale = Vector3({1/tile:.8f}, {1/tile:.8f}, {1/tile:.8f})",
                  "uv1_triplanar_sharpness = 8.0", "roughness_texture_channel = 0"]
        if role == "terracotta":
            lines += ["cull_mode = 2"]
        if "ao" in maps:
            lines += ["ao_enabled = true", "ao_light_affect = 0.25", "ao_texture_channel = 0"]
        if "metallic" in maps:
            lines += ["metallic_texture_channel = 0"]
        for index, channel in enumerate(keys, 1):
            lines.append(f'{MAP_PROPERTIES[channel]} = ExtResource("{index}")')
        (output / f"{role}.tres").write_text("\n".join(lines) + "\n")
        report["materials"].append({"role": role, "tile_size_m": tile,
                                   "maps": keys, "missing_optional_maps": [m for m in ("metallic", "ao") if m not in maps],
                                   "normal_convention": "OpenGL", "projection": "mesh_metre_uv",
                                   "resolution": asset["resolution"], "resource": f"res://assets/materials/{role}.tres"})
    missing = set(ROLE_SETTINGS) - roles
    if missing:
        raise ValueError(f"Missing required roles: {sorted(missing)}")
    distant = ROOT / "game/assets/textures/background/grass_albedo.jpg"
    if distant.is_file():
        write_import(distant, "albedo")
        (output / "grass_distant.tres").write_text(
            '[gd_resource type="StandardMaterial3D" load_steps=2 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="{resource_path(distant)}" id="1"]\n\n'
            '[resource]\nresource_name = "Grass · distant 512px derivative"\n'
            'albedo_texture = ExtResource("1")\nalbedo_color = Color(0.8, 0.87, 0.77, 1)\n'
            'roughness = 1.0\ntexture_filter = 5\nuv1_triplanar = true\n'
            'uv1_world_triplanar = true\nuv1_scale = Vector3(0.04, 0.04, 0.04)\n')
        report["background_derivatives"] = [{"source_role": "grass", "resolution": 512,
            "path": str(distant.relative_to(ROOT)), "sha256": hashlib.sha256(distant.read_bytes()).hexdigest(),
            "modification": "Lanczos downsample; albedo only on distant mountain silhouette"}]
    (ROOT / "assets_source/material_generation.json").write_text(json.dumps(report, indent=2) + "\n")
    return report


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=ROOT / "assets_source/asset_manifest.json")
    args = parser.parse_args()
    report = generate(json.loads(args.manifest.read_text()))
    print(f'Generated {len(report["materials"])} verified PBR materials and HDRI resource')


if __name__ == "__main__":
    main()
