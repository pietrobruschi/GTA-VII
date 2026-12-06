#!/usr/bin/env python3
"""Package the runnable source project without caches, exports or private inputs."""
from pathlib import Path
import zipfile

root = Path(__file__).resolve().parents[2]
output = root / "artifacts" / "GrandThesisAuto-source.zip"
output.parent.mkdir(parents=True, exist_ok=True)
files = [root / name for name in ("README.md", "AGENTS.md", "CODEX_MASTER_PROMPT.md", ".gitignore", "references/manifest.example.json")]
for directory in ("game", "docs", "geodata", "tools", "assets_source"):
    files.extend(path for path in (root / directory).rglob("*") if path.is_file())
with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_DEFLATED) as archive:
    for path in sorted(set(files)):
        relative = path.relative_to(root)
        if any(part in {".godot", "__pycache__", "private", "cache", "raw", "blender_work"} for part in relative.parts):
            continue
        if path.suffix in {".pyc", ".tmp"}:
            continue
        archive.write(path, str(relative))
print(f"Created {output.relative_to(root)} ({output.stat().st_size:,} bytes)")
