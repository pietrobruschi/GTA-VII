#!/usr/bin/env python3
"""Build and package offline standalone releases without changing game sources."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[2]
VERSION = "v1.0.0"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(command, log, env):
    log.parent.mkdir(parents=True, exist_ok=True)
    print("Running:", " ".join(str(p) for p in command), flush=True)
    with log.open("w") as output:
        result = subprocess.run([str(x) for x in command], cwd=ROOT, env=env, stdout=output, stderr=subprocess.STDOUT)
    text = log.read_text(errors="replace")
    if result.returncode or any(marker in text for marker in ("SCRIPT ERROR:", "Parse Error:", "\nERROR:")):
        raise RuntimeError(f"Build failed; see {log}:\n{text[-4000:]}")


def stage_project(stage):
    target = stage / "game"
    if target.exists():
        raise RuntimeError(f"Stage already exists: {target}; choose a fresh --stage to preserve earlier evidence")
    target.parent.mkdir(parents=True, exist_ok=True)
    def ignore(directory, names):
        return [name for name in names if name in {".godot", "__pycache__", ".DS_Store"} or name.endswith(".tmp")]
    shutil.copytree(ROOT / "game", target, ignore=ignore)
    # All source/quality settings stay byte-identical. QA is excluded by export
    # filters, rather than altering the original project's resource tree.
    return target


def build(args):
    engine = Path(args.engine or shutil.which("godot") or shutil.which("godot4") or "").resolve()
    if not engine.is_file():
        raise RuntimeError("Godot 4.7.2 is required at build time")
    version = subprocess.check_output([str(engine), "--version"], text=True).strip()
    if version != "4.7.2.stable.official.ed1daf0bf":
        raise RuntimeError(f"Unexpected engine: {version}")
    templates = Path(args.templates).expanduser().resolve()
    for name in ["linux_release.x86_64", "windows_release_x86_64.exe"]:
        if not (templates / name).is_file():
            raise RuntimeError(f"Missing matching official template: {templates / name}")
    stage = Path(args.stage).resolve()
    logs = ROOT / "artifacts/release_v1.0.0/logs"
    outputs = ROOT / "artifacts/release_v1.0.0/exports"
    outputs.mkdir(parents=True, exist_ok=True)
    game = stage_project(stage)
    env = os.environ.copy()
    for label, name in [("DATA", "data"), ("CONFIG", "config"), ("CACHE", "cache")]:
        env[f"XDG_{label}_HOME"] = str(stage / "state" / name)
    run([engine,"--headless","--path",game,"--editor","--import"],logs/"release_import.log",env)
    run([engine,"--headless","--path",game,"--script",ROOT/"tools/build/prepare_release_presets.gd","--",f"--presets={game/'export_presets.cfg'}",f"--output={game/'export_presets.cfg'}",f"--templates={templates}",f"--export-dir={outputs}"],logs/"prepare_presets.log",env)
    for platform, preset, filename in [("linux", "Linux", "GrandThesisAuto.x86_64"),("windows", "Windows", "GrandThesisAuto.exe")]:
        output = outputs / platform / filename
        output.parent.mkdir(exist_ok=True)
        run([engine,"--headless","--path",game,"--export-release",preset,output],logs/f"export_{platform}.log",env)
        if platform == "linux":
            output.chmod(0o755)
    finalize(args, engine, templates, stage, game, version)
    print("Both standalone release exports generated. Original gameplay/project/settings unchanged.")


def finalize(args, engine=None, templates=None, stage=None, game=None, version=None):
    engine = engine or Path(args.engine or shutil.which("godot") or shutil.which("godot4") or "").resolve()
    version = version or subprocess.check_output([str(engine), "--version"], text=True).strip()
    if version != "4.7.2.stable.official.ed1daf0bf":
        raise RuntimeError(f"Unexpected engine: {version}")
    templates = templates or Path(args.templates).expanduser().resolve()
    stage = stage or Path(args.stage).resolve()
    game = game or stage / "game"
    if not game.is_dir():
        raise RuntimeError(f"Missing staged game: {game}")
    outputs = ROOT / "artifacts/release_v1.0.0/exports"
    source_files = {}
    regenerated_import_sidecars = {}
    for path in (ROOT / "game").rglob("*"):
        relative = path.relative_to(ROOT / "game")
        if path.is_file() and ".godot" not in relative.parts and "__pycache__" not in relative.parts and relative.name != "export_presets.cfg":
            if not (game / relative).is_file():
                raise RuntimeError(f"Export staging lost game content: {relative}")
            if sha(path) != sha(game / relative):
                if relative.suffix != ".import":
                    raise RuntimeError(f"Export staging changed game content: {relative}")
                # Godot rewrites texture import sidecars with its generated GPU
                # compression target. Source bytes and importer parameters are
                # unchanged; keep an explicit record of each rewritten sidecar.
                regenerated_import_sidecars[str(relative)] = {"source_sha256":sha(path),"staged_sha256":sha(game / relative)}
            source_files[str(relative)] = sha(path)
    report = {"version":VERSION,"engine":version,"source_commit":subprocess.check_output(["git","rev-parse","HEAD"],cwd=ROOT,text=True).strip(),"source_status":subprocess.check_output(["git","status","--short"],cwd=ROOT,text=True).splitlines(),"staged_game":str(game),"embedded_pck":True,"source_game_file_sha256":source_files,"regenerated_import_sidecars":regenerated_import_sidecars,"template_hashes":{name:sha(templates/name) for name in ["linux_release.x86_64","windows_release_x86_64.exe"]},"exports":{}}
    for platform, filename in [("linux","GrandThesisAuto.x86_64"),("windows","GrandThesisAuto.exe")]:
        output = outputs/platform/filename
        if not output.is_file():
            raise RuntimeError(f"Missing export: {output}")
        report["exports"][platform] = {"path":str(output.relative_to(ROOT)),"size":output.stat().st_size,"sha256":sha(output),"generated":True,"executed_on_target_os":False}
    (ROOT/"artifacts/release_v1.0.0/build_manifest.json").write_text(json.dumps(report,indent=2)+"\n")
    print(f"Validated both exports; Godot regenerated {len(regenerated_import_sidecars)} texture import sidecars in the isolated stage.")


def package():
    artifacts = ROOT / "artifacts/release_v1.0.0"
    report = json.loads((artifacts / "build_manifest.json").read_text())
    dist = ROOT / "dist"
    dist.mkdir(exist_ok=True)
    readme = ROOT / "tools/build/release_README.txt"
    if not readme.exists():
        raise RuntimeError("Missing final Italian README")
    legal = ROOT / "tools/build/release_legal"
    for name in ["ATTRIBUZIONI.txt", "USO_PRIVATO.txt", "engine/GODOT_LICENSE.txt", "engine/GODOT_THIRD_PARTY_NOTICES.txt"]:
        if not (legal/name).is_file():
            raise RuntimeError(f"Missing redistribution notices: {name}")
    packages = []
    for platform, label, filename in [("linux","Linux","GrandThesisAuto.x86_64"),("windows","Windows","GrandThesisAuto.exe")]:
        executable = artifacts / "exports" / platform / filename
        if sha(executable) != report['exports'][platform]['sha256']:
            raise RuntimeError(f"Export modified after build: {executable}")
        archive = dist / f"GrandThesisAuto-{label}-x86_64.zip"
        folder = f"GrandThesisAuto-{label}-x86_64"
        with zipfile.ZipFile(archive,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
            z.write(executable,f"{folder}/{filename}")
            if platform == "windows":
                console = executable.with_name("GrandThesisAuto.console.exe")
                if console.exists():
                    z.write(console,f"{folder}/{console.name}")
            z.write(readme,f"{folder}/README.txt")
            for path in sorted(legal.rglob("*.txt")):
                z.write(path,f"{folder}/LICENZE/{path.relative_to(legal)}")
            if platform == "linux":
                normal = '#!/bin/sh\ncd -- "$(dirname -- "$0")" || exit 1\nexec ./GrandThesisAuto.x86_64 "$@"\n'
                fallback = '#!/bin/sh\ncd -- "$(dirname -- "$0")" || exit 1\nexec ./GrandThesisAuto.x86_64 --rendering-method gl_compatibility --rendering-driver opengl3 "$@"\n'
                for name, content in [("Avvia.sh",normal),("Avvia_compatibilita.sh",fallback)]:
                    info=zipfile.ZipInfo(f"{folder}/{name}");info.create_system=3;info.external_attr=0o100755<<16;info.compress_type=zipfile.ZIP_DEFLATED;z.writestr(info,content)
            else:
                z.writestr(f"{folder}/Avvia_compatibilita.bat",'@echo off\r\ncd /d "%~dp0"\r\nstart "" "GrandThesisAuto.exe" --rendering-method gl_compatibility --rendering-driver opengl3\r\n')
            z.writestr(f"{folder}/VERSION.txt",f"Grand Thesis Auto {VERSION}\nGodot {report['engine']}\nPCK incorporato nell'eseguibile.\n")
        with zipfile.ZipFile(archive) as z:
            if z.testzip() is not None:
                raise RuntimeError(f"ZIP integrity failure: {archive}")
        packages.append({"path":str(archive.relative_to(ROOT)),"size":archive.stat().st_size,"sha256":sha(archive)})
    shutil.copyfile(readme,dist/"README.txt")
    sums="".join(f"{item['sha256']}  {Path(item['path']).name}\n" for item in packages)
    sums+=f"{sha(dist/'README.txt')}  README.txt\n"
    (dist/"SHA256SUMS.txt").write_text(sums)
    report['packages']=packages
    (artifacts/"build_manifest.json").write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps(packages,indent=2))


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action",choices=["build","finalize","package"])
    parser.add_argument("--stage",default="/tmp/grand-thesis-auto-release-v1.0.0")
    parser.add_argument("--engine")
    parser.add_argument("--templates",default=str(Path.home()/".local/share/godot/export_templates/4.7.2.stable"))
    args=parser.parse_args()
    try:
        if args.action == "build":
            build(args)
        elif args.action == "finalize":
            finalize(args)
        else:
            package()
    except (OSError,ValueError,RuntimeError,subprocess.CalledProcessError) as error:
        print(error,file=sys.stderr)
        sys.exit(1)
