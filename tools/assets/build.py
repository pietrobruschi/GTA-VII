#!/usr/bin/env python3
"""Reproduce the offline asset integration, optionally acquiring/preparing sources.

  python3 tools/assets/build.py --fetch --models  # first acquisition + Blender
  python3 tools/assets/build.py                 # verify packaged assets + rebuild imports
  python3 tools/assets/build.py --verify-only   # integrity checks, no network
"""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def run(command: list[str]) -> None:
    print("ASSET STAGE:", " ".join(command), flush=True)
    result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    print(result.stdout, end="", flush=True)
    if result.returncode or "SCRIPT ERROR:" in result.stdout or any(line.startswith("ERROR:") for line in result.stdout.splitlines()):
        raise SystemExit(result.returncode or 1)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fetch", action="store_true", help="Use official identified APIs; otherwise no network")
    parser.add_argument("--models", action="store_true", help="Rebuild GLBs from cached source with CPU Blender")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    python = sys.executable
    if args.fetch:
        run([python, "tools/assets/acquire.py", "acquire"])
    else:
        run([python, "tools/assets/acquire.py", "verify", "--runtime-only"])
    if args.models:
        blender = os.environ.get("BLENDER_BIN") or shutil.which("blender")
        if not blender:
            raise SystemExit("Blender 5.3.0 required for --models; set BLENDER_BIN")
        manifest = json.loads((ROOT / "assets_source/asset_manifest.json").read_text())
        for record in manifest["assets"]:
            if record["kind"] != "model":
                continue
            source = next(f["path"] for f in record["files"] if f["map"] == "model")
            if not (ROOT / source).is_file():
                raise SystemExit("Missing ignored model source; run with --fetch --models")
            height = "3.2" if record["role"] == "tree" else "0.9"
            run([blender, "--background", "--disable-autoexec", "--python", "tools/blender/prepare_model.py", "--",
                 "--source", source, "--role", record["role"], "--asset-id", record["id"], "--target-height", height])
    if not args.verify_only:
        launcher = ["bash", "tools/godot.sh"]
        run([python, "tools/assets/generate_materials.py"])
        run(launcher + ["--headless", "--editor", "--import"])
        run(launcher + ["--headless", "--script", "res://../tools/assets/background_textures.gd"])
        run([python, "tools/assets/generate_materials.py"])
        run(launcher + ["--headless", "--editor", "--import"])
        run(launcher + ["--headless", "--script", "res://../tools/assets/model_dependencies.gd"])
        run([python, "tools/assets/finalize_model_textures.py"])
        run(launcher + ["--headless", "--editor", "--import"])
        run(launcher + ["--headless", "--script", "res://tests/pbr_validation.gd"])
    run([python, "tools/blender/verify_glb.py"] + [f"game/assets/models/{name}.glb" for name in ("tree", "tree_lod1", "urban_prop", "urban_prop_lod1")])
    print("ASSET PIPELINE PASS · sources: Poly Haven + ambientCG (CC0)")


if __name__ == "__main__":
    main()
