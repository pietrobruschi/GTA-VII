#!/usr/bin/env python3
"""Read-only standalone distribution audit (Python standard library).

This is build/QA tooling, never a dependency of the exported game. It inventories
all non-test runtime source files conservatively, rather than claiming a complete
GDScript call-graph/reachability proof. Imported resources are verified through
Godot's logical resource paths, not by requiring raw JPEG/GDScript files in PCKs.
"""
from __future__ import annotations

import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import struct
import subprocess
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
TEXT_TYPES = {".gd", ".tscn", ".tres", ".gdshader", ".godot", ".json", ".gltf"}
METADATA_TYPES = {".import", ".uid"}
QUOTED = re.compile(r'''"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*' ''', re.X)
LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"
DEFAULT_EXCLUDED = ("tests/", "world/world_contract_test.gd")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def without_comments(text: str) -> str:
    """Keep quoted hashes, but exclude GDScript/config comments from findings."""
    output = []
    for line in text.splitlines():
        quote, escape, kept = "", False, []
        for char in line:
            if quote:
                kept.append(char)
                if escape:
                    escape = False
                elif char == "\\":
                    escape = True
                elif char == quote:
                    quote = ""
            elif char in "\"'":
                quote = char
                kept.append(char)
            elif char in "#;":
                break
            else:
                kept.append(char)
        output.append("".join(kept))
    return "\n".join(output)


def quoted_values(text: str):
    for match in QUOTED.finditer(text):
        value = match.group()
        if value[0] == '"':
            try:
                value = json.loads(value)
            except json.JSONDecodeError:
                value = value[1:-1].replace("\\\\", "\\")
        else:
            value = value[1:-1].replace("\\\\", "\\").replace("\\'", "'")
        yield value, text.count("\n", 0, match.start()) + 1


def json_strings(value, location="$"):
    if isinstance(value, str):
        yield value, location
    elif isinstance(value, dict):
        for key, child in value.items():
            yield from json_strings(child, location + "." + str(key))
    elif isinstance(value, list):
        for index, child in enumerate(value):
            yield from json_strings(child, f"{location}[{index}]")


def absolute_path(value: str) -> bool:
    return bool(re.match(r"^[A-Za-z]:[\\/]", value) or value.startswith(("file://", "\\\\")) or (value.startswith("/") and len(value) > 1 and not value[1].isspace()))


def in_project(path: Path, project: Path) -> bool:
    try:
        path.resolve().relative_to(project.resolve())
        return True
    except ValueError:
        return False


def git_paths(repo: Path | None, args: list[str], input_paths=None):
    if repo is None or not (repo / ".git").exists():
        return None
    try:
        data = None if input_paths is None else b"\0".join(os.fsencode(p) for p in input_paths) + b"\0"
        result = subprocess.run(["git", "-C", str(repo), *args], input=data, capture_output=True, check=False)
        if result.returncode not in (0, 1):
            return None
        return [os.fsdecode(p) for p in result.stdout.split(b"\0") if p]
    except FileNotFoundError:
        return None


def source_files(project: Path, excluded=DEFAULT_EXCLUDED):
    files, omitted = [], Counter()
    for directory, dirs, names in os.walk(project, followlinks=False):
        base = Path(directory)
        for name in list(dirs):
            relative = (base / name).relative_to(project).as_posix() + "/"
            if (base / name).is_symlink():
                dirs.remove(name)
                omitted["symlink_directory:" + relative] += 1
            elif name in {".godot", ".git", "__pycache__"} or any(relative.startswith(rule) for rule in excluded if rule.endswith("/")):
                dirs.remove(name)
                omitted[name] += 1
        for name in names:
            path = base / name
            relative = path.relative_to(project).as_posix()
            if any(relative == rule or (rule.endswith("/") and relative.startswith(rule)) for rule in excluded):
                omitted[relative] += 1
            else:
                files.append(path)
    return sorted(files), dict(omitted)


def gltf_json(path: Path):
    if path.suffix.lower() == ".gltf":
        return json.loads(path.read_text(encoding="utf-8"))
    data = path.read_bytes()
    if len(data) < 20:
        raise ValueError("GLB header truncated")
    magic, version, length = struct.unpack_from("<4sII", data)
    if magic != b"glTF" or version != 2 or length != len(data):
        raise ValueError("Invalid GLB magic/version/length")
    offset = 12
    while offset + 8 <= len(data):
        size, kind = struct.unpack_from("<I4s", data, offset)
        offset += 8
        if offset + size > len(data):
            raise ValueError("GLB chunk truncated")
        if kind == b"JSON":
            return json.loads(data[offset:offset + size].rstrip(b" \t\r\n\0").decode("utf-8"))
        offset += size
    raise ValueError("No GLB JSON chunk")


def compare_export(inventory, dump, require_load_proof=False):
    """Accept raw file listings and optional actual Godot resource-load proofs.

    Format: {files:[res paths], resources:[{path,exists,loaded,sha256?}]}.
    Raw JSON/data proofs use exists+sha256, not ResourceLoader.load(JSON).
    """
    if not isinstance(dump, dict) or not isinstance(dump.get("files", []), list):
        raise ValueError("Export inventory must be an object with files/resources")
    files = set(dump.get("files", []))
    proofs = dump.get("resources", [])
    if isinstance(proofs, dict):
        proofs = [dict(value, path=key) if isinstance(value, dict) else {"path": key, "exists": bool(value)} for key, value in proofs.items()]
    proofs = {item["path"]: item for item in proofs}
    missing, failed_load, unverified, hash_mismatch = [], [], [], []
    for item in inventory:
        path = item["res_path"]
        proof = proofs.get(path)
        if proof is not None:
            if not proof.get("exists", False):
                missing.append(path)
            elif item["kind"] != "raw_data" and proof.get("loaded") is False:
                failed_load.append(path)
            elif item["kind"] != "raw_data" and proof.get("loaded") is not True:
                unverified.append(path)
            if proof.get("sha256") and proof["sha256"] != item["sha256"]:
                hash_mismatch.append(path)
            elif item["kind"] == "raw_data" and not proof.get("sha256"):
                unverified.append(path)
        elif path in files or path + ".import" in files or path + ".remap" in files:
            unverified.append(path)
        else:
            missing.append(path)
    forbidden = sorted(path for path in files if path.startswith(("res://tests/", "res://references/private/", "res://.godot/editor/")) or path.startswith("res://world/world_contract_test.gd"))
    return {"files_listed": len(files), "resources_probed": len(proofs), "missing": missing, "failed_load": failed_load, "hash_mismatch": hash_mismatch, "representation_without_load_proof": unverified, "development_files_present": forbidden, "passed": not (missing or failed_load or hash_mismatch or forbidden or (require_load_proof and unverified)), "load_proof_complete": not (missing or failed_load or unverified)}


def audit(project: Path, repo: Path | None = None, export_inventory=None, require_load_proof=False):
    project = project.resolve()
    files, omitted = source_files(project)
    issues, warnings, references, dynamic, user_paths, operations, models, system_fonts = [], [], [], [], set(), [], [], []
    uid_index = {}
    metadata = []
    def issue(code, source, detail):
        issues.append({"code": code, "source": source, "detail": detail})
    for key in omitted:
        if key.startswith("symlink_directory:"):
            issue("symlink_directory_requires_review", key.partition(":")[2], "Materialize symlinked asset directories before building a portable release")
    for path in files:
        rel = path.relative_to(project).as_posix()
        if path.is_symlink() and not in_project(path, project):
            issue("external_symlink", rel, "Symlink target is outside the project")
            continue
        with path.open("rb") as stream:
            if stream.read(200).startswith(LFS_HEADER):
                issue("git_lfs_pointer", rel, "Actual Git LFS object has not been materialized")
        if path.suffix.lower() in METADATA_TYPES or path.suffix.lower() in {".tscn", ".tres"}:
            text = path.read_text(encoding="utf-8")
            if path.suffix == ".uid":
                value = text.strip()
                if value.startswith("uid://"):
                    uid_index[value] = path.with_suffix("")
            else:
                for uid in re.findall(r'uid="(uid://[^"]+)"', text):
                    uid_index[uid] = path.with_suffix("") if path.suffix == ".import" else path
            if path.suffix in METADATA_TYPES:
                metadata.append({"path": rel, "size": path.stat().st_size, "sha256": sha256(path)})
    # Godot converts project settings to project.binary; it is not a resource
    # which ResourceLoader.load(project.godot) should be asked to load. Download
    # receipts are source provenance, not runtime game data.
    runtime = [p for p in files if p.suffix.lower() not in METADATA_TYPES and p.name not in {"project.godot", "export_presets.cfg", ".gdignore", ".DS_Store"} and not p.name.endswith(".receipt.json")]
    provenance = [{"path": p.relative_to(project).as_posix(), "size": p.stat().st_size, "sha256": sha256(p)} for p in files if p.name.endswith(".receipt.json")]
    tracked = git_paths(repo, ["ls-files", "-z"])
    relative_paths = []
    for path in runtime:
        try:
            relative_paths.append(path.relative_to(repo).as_posix() if repo else "")
        except ValueError:
            relative_paths.append("")
    ignored = git_paths(repo, ["check-ignore", "-z", "--stdin"], [p for p in relative_paths if p]) if repo else None
    tracked_set, ignored_set = set(tracked or []), set(ignored or [])
    inventory = []
    for path, repo_path in zip(runtime, relative_paths):
        rel = path.relative_to(project).as_posix()
        if not in_project(path, project):
            continue
        kind = "raw_data" if path.suffix.lower() in {".json", ".bin", ".txt", ".csv"} else "godot_resource"
        git_state = "unknown" if tracked is None or not repo_path else ("tracked" if repo_path in tracked_set else ("ignored" if repo_path in ignored_set else "untracked"))
        inventory.append({"path": rel, "res_path": "res://" + rel, "kind": kind, "size": path.stat().st_size, "sha256": sha256(path), "git_state": git_state})
        if git_state in {"ignored", "untracked"}:
            warnings.append({"code": "source_not_in_git", "source": rel, "detail": f"{git_state}: include the current on-disk bytes in release staging"})
        if path.suffix.lower() in {".glb", ".gltf"}:
            try:
                data = gltf_json(path)
                model = {"path": rel, "embedded_buffers": 0, "embedded_images": 0, "external_dependencies": []}
                for collection in ("buffers", "images"):
                    for entry in data.get(collection, []):
                        uri = entry.get("uri", "")
                        if not uri or uri.startswith("data:"):
                            key = "embedded_buffers" if collection == "buffers" else "embedded_images"
                            model[key] += 1
                        elif absolute_path(uri) or urlsplit(uri).scheme:
                            issue("external_model_uri", rel, uri)
                        else:
                            target = path.parent / unquote(uri)
                            if not in_project(target, project) or not target.is_file():
                                issue("missing_model_dependency", rel, uri)
                            else:
                                model["external_dependencies"].append(target.relative_to(project).as_posix())
                models.append(model)
            except (ValueError, KeyError, UnicodeDecodeError, struct.error) as error:
                issue("invalid_model", rel, str(error))
        if path.suffix.lower() not in TEXT_TYPES:
            continue
        try:
            text = path.read_text(encoding="utf-8")
            if path.suffix.lower() == ".json":
                values = list(json_strings(json.loads(text)))
            else:
                text = without_comments(text)
                values = list(quoted_values(text))
        except (ValueError, UnicodeDecodeError) as error:
            issue("invalid_text_resource", rel, str(error))
            continue
        if path.suffix.lower() == ".gd":
            # Strings/comments are blanked so examples and labels are not calls.
            code = QUOTED.sub('""', text)
            for match in re.finditer(r"\b(?:OS\.(?:execute|execute_with_pipe|create_process|shell_open)|HTTPRequest|HTTPClient|TCPServer|WebSocketPeer|ENetMultiplayerPeer)\b", code):
                operations.append({"source": rel, "line": code.count("\n", 0, match.start()) + 1, "operation": match.group()})
            if re.search(r"\bSystemFont\b|load_system_font", code):
                system_fonts.append(rel)
                warnings.append({"code": "system_font_review", "source": rel, "detail": "System font appearance/availability must be checked on the recipient OS"})
            if re.search(r'''\b(?:load|preload|ResourceLoader\.(?:load|exists)|FileAccess\.(?:open|get_file_as_string|get_file_as_bytes))\s*\(\s*["']https?://''', text):
                issue("external_runtime_resource_url", rel, "Runtime resource/file API is called with an HTTP URL")
        for value, location in values:
            value = value.removeprefix("*") if value.startswith("*res://") else value
            if value.startswith("user://"):
                user_paths.add(value)
            elif absolute_path(value):
                issue("absolute_runtime_string", rel, f"{location}: {value}")
            elif value.startswith(("http://", "https://")) and path.suffix.lower() == ".json" and str(location).rsplit(".", 1)[-1] in {"path", "video_path", "texture_path", "audio_path", "model_path", "font_path"}:
                issue("external_runtime_resource_url", rel, f"{location}: {value}")
            elif value.startswith("uid://"):
                target = uid_index.get(value)
                if target is None:
                    issue("unresolved_uid", rel, f"{location}: {value}")
                elif not target.is_file():
                    issue("missing_uid_target", rel, str(target.relative_to(project)))
            elif value.startswith("res://"):
                resource = value[6:]
                if not resource:
                    continue
                if ".." in PurePosixPath(resource).parts:
                    issue("project_escape_reference", rel, f"{location}: {value}")
                    continue
                if re.search(r"%[sdf]|\{|\*", resource) or resource.endswith("/"):
                    dynamic.append({"source": rel, "location": location, "pattern": value, "coverage": "All project assets are inventoried; this pattern is not claimed as statically resolved."})
                    continue
                references.append({"source": rel, "location": location, "target": value})
                target = project / resource
                if not in_project(target, project):
                    issue("project_escape_reference", rel, value)
                elif not target.exists():
                    issue("missing_runtime_reference", rel, f"{location}: {value}")
                elif any(resource == rule or (rule.endswith("/") and resource.startswith(rule)) for rule in DEFAULT_EXCLUDED):
                    issue("runtime_reference_to_development_file", rel, value)
    for op in operations:
        issue("runtime_external_operation", op["source"], f"{op['line']}: {op['operation']}; manual review required")
    configuration = project / "project.godot"
    project_configuration = None
    if not configuration.is_file():
        issue("missing_project_configuration", "project.godot", "Godot project settings are required to build")
    else:
        project_configuration = {"path": "project.godot", "sha256": sha256(configuration), "export_representation": "res://project.binary", "note": "Root build preserves source settings; verify exported ProjectSettings and startup separately."}
        # Validate main-scene/autoload paths without mistaking config/features
        # or input-event literals for ResourceLoader dependencies.
        for value, location in quoted_values(without_comments(configuration.read_text(encoding="utf-8"))):
            value = value.removeprefix("*") if value.startswith("*res://") else value
            if absolute_path(value):
                issue("absolute_runtime_string", "project.godot", f"{location}: {value}")
            elif value.startswith("res://"):
                target = project / value[6:]
                references.append({"source": "project.godot", "location": location, "target": value})
                if not in_project(target, project) or not target.is_file():
                    issue("missing_runtime_reference", "project.godot", value)
            elif value.startswith("uid://") and (value not in uid_index or not uid_index[value].is_file()):
                issue("unresolved_uid", "project.godot", value)
    build = {"note": "Export settings are build-time metadata, not runtime shell/process dependencies", "references": []}
    presets = project / "export_presets.cfg"
    if presets.exists():
        for value, location in quoted_values(without_comments(presets.read_text(encoding="utf-8"))):
            if value.startswith("uid://"):
                target = uid_index.get(value)
                build["references"].append({"reference": value, "path": target.relative_to(project).as_posix() if target else None})
                if target is None or not target.is_file():
                    issue("unresolved_build_icon_uid", "export_presets.cfg", f"{location}: {value}")
    comparison = None if export_inventory is None else compare_export(inventory, export_inventory, require_load_proof)
    if comparison and not comparison["passed"]:
        issue("export_coverage_failure", "export-inventory", "See export_comparison for exact missing/load/hash/development-file findings")
    return {"schema_version": 1, "scope": "Conservative inventory of all non-test runtime source resources/assets. Not a complete GDScript reachability proof. Source hashes are not expected to match imported/compressed Godot representations.", "source_game_directory": project.name, "summary": {"runtime_files": len(inventory), "source_bytes": sum(p["size"] for p in inventory), "types": dict(sorted(Counter(Path(p["path"]).suffix.lower() for p in inventory).items())), "git_tracked": sum(p["git_state"] == "tracked" for p in inventory), "git_untracked": sum(p["git_state"] == "untracked" for p in inventory), "git_ignored": sum(p["git_state"] == "ignored" for p in inventory), "git_lfs_pointers": sum(p["code"] == "git_lfs_pointer" for p in issues), "issues": len(issues), "warnings": len(warnings)}, "runtime_inventory": inventory, "runtime_references": references, "dynamic_patterns": dynamic, "user_data_paths": sorted(user_paths), "runtime_external_operations": operations, "model_dependencies": models, "project_configuration": project_configuration, "build_only_settings": build, "source_import_metadata": metadata, "source_provenance_receipts": provenance, "excluded_development": omitted, "font_dependency": {"engine_fallback": "ThemeDB fallback is bundled in the matching Godot template", "system_font_sources": system_fonts}, "export_comparison": comparison, "issues": issues, "warnings": warnings, "passed": not issues}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=ROOT / "game")
    parser.add_argument("--repo", type=Path, default=ROOT)
    parser.add_argument("--export-inventory", type=Path)
    parser.add_argument("--require-load-proof", action="store_true")
    parser.add_argument("--output", type=Path, help="Only explicit output path is written; otherwise JSON goes to stdout")
    args = parser.parse_args(argv)
    exported = json.loads(args.export_inventory.read_text()) if args.export_inventory else None
    result = audit(args.project, args.repo, exported, args.require_load_proof)
    rendered = json.dumps(result, indent=2, ensure_ascii=False) + "\n"
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(rendered, encoding="utf-8")
        print(json.dumps({"output": str(args.output), "passed": result["passed"], "summary": result["summary"]}, indent=2))
    else:
        print(rendered, end="")
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
