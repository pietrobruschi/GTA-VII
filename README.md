# Grand Thesis Auto — Graduation Edition

Private Godot graduation parody. The primary specification is [CODEX_MASTER_PROMPT.md](CODEX_MASTER_PROMPT.md); agent contracts are in [AGENTS.md](AGENTS.md). Current milestone: first playable Mission 1 using original, anonymous temporary assets. Missions 2–4 and personal content are pending.

Godot project root: `game/`. Engine verified here: **Godot 4.7.2 stable official (`ed1daf0bf`)**, standard GDScript build, **Compatibility** renderer. No addons, package installation, accounts, network, Blender or paid services are required to play. Export templates must match **4.7.2.stable** exactly. Get the standard engine and matching templates from the [official Godot archive](https://godotengine.org/download/archive/); templates can be installed through Editor → Manage Export Templates. Earlier/later engine versions are unverified.

Linux, from this repository:

```bash
godot --path game --editor --import
godot --path game
```

If your executable is named `godot4` or is elsewhere, use it directly or the wrapper:

```bash
GODOT_BIN=/path/to/godot bash tools/godot.sh --editor --import
GODOT_BIN=/path/to/godot bash tools/godot.sh
```

Windows PowerShell, from this repository (substitute the installed path):

```powershell
$GodotExe = "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe"
& $GodotExe --path game --editor --import
& $GodotExe --path game
```

Choose **Gioca**, read the controls, greet the parents, approach the car and interact. Drive to the village exit, then follow the fictional connector to Milan. The default journey needs 50 seconds of forward driving and actual distance; the car remains under player control. The university arrival is this prototype's endpoint; explore the plaza, pause, or begin again from the menu.

| Action | Keys |
| --- | --- |
| Walk / drive | WASD or arrow keys |
| Sprint on foot | Shift |
| Interact / confirm | E / Enter (menus use Enter/Space) |
| Rotate / reset walking camera | Q, C / F |
| Optional camera | Hold right mouse and drag |
| Pause / menu back | Esc |
| Recover car | R |
| Skip cinematic | Hold Space for 0.7s |

All menus support keyboard focus. Progress and settings stay in the local Godot `user://` folder. Checkpoint restart safely replays the current mission boundary. Raw reference photographs/video are absent and ignored by Git; no real likenesses are used. Every placeholder remains labeled.

Verification:

```bash
godot --headless --path game --editor --import
godot --headless --fixed-fps 60 --path game --script res://tests/smoke_test.gd
```

For a restricted environment, the wrapper supports writable, isolated Godot state without touching personal saves:

```bash
GTA_LOCAL_STATE_DIR=/tmp/gta-check bash tools/godot.sh --headless --editor --import
GTA_LOCAL_STATE_DIR=/tmp/gta-check bash tools/qa/check.sh
```

The fixed-FPS headless runner advances the full 50 seconds of gameplay simulation quickly; it is not a performance measurement. It checks real physics and key events, wrong/corrupt save input, repeated interactions, camera/world collision, pause, skip, recovery, restart and the complete Mission 1 transition. Missions 2/3 mechanics are future work, so their minigames are not claimed tested. On Windows the same smoke command works with `& $GodotExe`.

Graphical verification and ten actual viewport screenshots (requires a display, no fixed FPS):

```bash
GTA_LOCAL_STATE_DIR=/tmp/gta-capture bash tools/qa/capture.sh
```

Screenshots and measured render rates are written to `artifacts/screenshots/`; logs to `artifacts/logs/`. The graphical runner drives real keys and leaves the normal 50-second journey intact. It preserves existing checkpoint bytes. Manual UX check: navigate every menu with arrows/Enter, greet with E, enter the car with Enter, steer/brake/recover, pause/restart during a cinematic, and reach the plaza.

Package the game resources without templates:

```bash
bash tools/build/pack.sh
cd exports/pack
godot --main-pack GrandThesisAuto.pck
```

Create a compact source-project archive with `python3 tools/build/source_bundle.py`. The resulting `artifacts/GrandThesisAuto-source.zip` excludes caches, exports and private references. Extract it, then run the import and play commands above from its root.

The pack runs offline with the matching installed engine, including from outside the repository. It includes content JSON and excludes tests/private references. To produce standalone desktop executables after installing matching templates:

```bash
bash tools/build/export.sh
```

On Windows, set `$env:GODOT_BIN = $GodotExe`, then `powershell -ExecutionPolicy Bypass -File tools/build/export.ps1`. Desktop outputs are `exports/linux/GrandThesisAuto.x86_64` and `exports/windows/GrandThesisAuto.exe` with their `.pck` files. The build helper explicitly fails when required templates are absent. No standalone executable has been validated at this gate; templates are missing in this environment.

Development builds also accept `-- --dev-scene=village` (or `piazza`, `lab`, `graduation`) for scene selection; `-- --dev-fast` shortens the road solely for iteration. Both switches are guarded by `OS.is_debug_build()` and do not change release gameplay.

Runtime evidence and build status are recorded in [docs/PROGRESS.md](docs/PROGRESS.md) and [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md). Generated exports and screenshots stay ignored by Git.

Content requests and future agent tasks are in [docs/CONTENT_TODO.md](docs/CONTENT_TODO.md) and [docs/AGENT_TASKS.md](docs/AGENT_TASKS.md). Original geometry is deliberately stylized; no precise facade or terrain accuracy is claimed. Asset provenance and geographic import/fallback status are in [docs/ASSET_LICENSES.md](docs/ASSET_LICENSES.md) and `geodata/README.md`. Do not publish this repository or private gift builds.
