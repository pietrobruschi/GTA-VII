# Grand Thesis Auto — Graduation Edition

## Standalone v1.0.0 distribution

The private Windows and Linux x86_64 archives are in [`dist/`](dist/). Recipients extract one ZIP and launch the included executable; Godot and other development tools are not needed. Italian controls, requirements and troubleshooting are in [`dist/README.txt`](dist/README.txt); verify downloads with [`dist/SHA256SUMS.txt`](dist/SHA256SUMS.txt). Build and test details, including the distinction between Linux execution and untested native Windows execution, are in [the distribution report](docs/DISTRIBUTION_RELEASE_REPORT.md). The [release metadata](.github/release-v1.0.0.json) is a guarded local template; GitHub publication is authorized only for the private repository.

Private Godot graduation parody. The primary specification is [CODEX_MASTER_PROMPT.md](CODEX_MASTER_PROMPT.md); agent contracts are in [AGENTS.md](AGENTS.md). Mission 1 now uses acquired CC0 PBR environment materials, HDRI and prepared models. Mission 1 now also includes recognizable procedural parent details, a church and labeled Resegone, an explicit cartoon car theft, exam obstacles, crossing pedestrians and hittable sports balls. The supplied illustrations provide 10-second transitions. Characters/car and geographic geometry remain stylized and provisional. Mission 2 is playable through recognition of gabri/michael/samu, WASTED/retry, the first-person last exam and the Mission 3 laboratory entry. Mission 3 adds the robotics lab, three questions and a persistent robot companion. Mission 4 contains the tiered lecture theatre, a final paired 2D runner and the graduation ending. The original playable milestone is preserved at `c884a50`; production integration is on `codex/graphics-overhaul`.

Latest supplied-content revision: the four road exams have their final names and a gentle descent follows Analisi 1. The gang is gabri, michael and samu. Mission 3 includes the supplied equation, 25000 words and a clearer 14-second duel with Tiago. The final runner uses Rocco, Ferrarini and the mother's supplied faces/outfit. The complete supplied graduation film follows an original two-second drumroll, with two-second fades at both ends. Player-facing development disclaimers are removed. See [the final content report](docs/FINAL_CONTENT_REVISION.md).

The initial village also has falling snow and ground/road accumulation. The three supplied recordings are integrated locally: recurring miao during exploration/driving, alternating miao/yuppi for passed road exams and ball hits, repeated meows for pedestrian impacts, yuppi for correct portraits and repeated meows for WASTED. Voice playback pauses with the game and queues close events. See [winter/audio implementation and tests](docs/WINTER_AND_VOICE.md).

Godot project root: `game/`. Engine verified here: **Godot 4.7.2 stable official (`ed1daf0bf`)**, standard GDScript build, **Forward+** renderer by default. No addons, package installation, accounts, network, Blender or paid services are required to play. Assets are included locally. Export templates must match **4.7.2.stable** exactly. Get the standard engine and matching templates from the [official Godot archive](https://godotengine.org/download/archive/); earlier/later engine versions are unverified.

Linux, from this repository:

```bash
godot --path game --editor --import
godot --path game
```

For the target GTX 1650 Max-Q on Ubuntu, use the dedicated GPU launcher after import:

```bash
bash tools/run_nvidia.sh --fullscreen --resolution 1920x1080
```

It checks the NVIDIA driver and requests PRIME offload; the rendering log must identify NVIDIA rather than Intel/software. The local GPU has 4,096 MiB VRAM. A driver/library mismatch blocked NVIDIA runs on 6 December. The host driver works again on 8 December (580.196.07); the current Mission 1 revision passed its full native1080p NVIDIA playthrough (134 assertions, process exit0), with 60.0 presented FPS/VSync during the measured driving segment. Saved native-1080p NVIDIA measurements from 29 November are documented in [the asset pipeline report](docs/ASSET_PIPELINE.md). Compatibility can be selected explicitly with `--rendering-method gl_compatibility --rendering-driver opengl3`; it is secondary and has documented shutdown diagnostics.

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

Choose **Gioca**, read the controls and view the Wimbledon transition (10 seconds, hold Space to skip). Greet the parents, approach the car and interact to start the staged theft. Drive to the village exit, then follow the fictional connector to Milan. The default journey needs 50 seconds of forward driving and actual distance; the car remains under player control. Steer around the exam barriers, watch the crossings and try hitting the rolling tennis/volleyball balls. R recovers into a clear bypass lane without losing progress. The villa illustration appears for 10 seconds before Piazza Leo. At Piazza Leo, reach the Politecnico entrance and press E/Enter. Mission 2 loads the classroom: identify gabri, michael and samu among four independently shuffled portraits each. Wrong choices trigger WASTED and reset only the attempt. Recruit all three, watch or skip the 13-second first-person examination, then reach the laboratory. The Politecnico shirt illustration introduces the lab. Walk to the nearest robot and press E or Enter. Any answer advances each of the three questions. After the staged duel, walk to the marked exit with the companion. The boss-and-robot illustration leads to the thesis discussion. Walk down the lecture theatre aisle with the robot to the commission desk and interact. Jump over Relatore, Controrelatore and Madre, collect Corona, Bottiglia and Festoni, then reach the pergamena. The supplied graduation film and congratulations finish the game.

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
| Portrait selection | Arrows / WASD, Enter, number keys 1–4, or mouse |
| Final runner jump | Space / Up / W / left click |

All menus support keyboard focus. Progress and settings stay in the local Godot `user://` folder. Checkpoint restart safely replays the current mission boundary. Raw reference photographs/video stay outside Git. The twelve explicitly supplied Mission 2 portraits and five splash illustrations are included as approved private-game assets, unchanged. Procedural people and location geometry remain stylized; unprovided content stays labeled.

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

Focused Mission 1 revision checks (natural splash timing, father/mother details, wave clearance, theft, obstacles, pedestrian effects, ball impulses and restart/cancellation):

```bash
GTA_LOCAL_STATE_DIR=/tmp/gta-revision bash tools/qa/revision_m01.sh headless
GTA_LOCAL_STATE_DIR=/tmp/gta-revision-capture bash tools/run_nvidia.sh --rendering-method forward_plus --rendering-driver vulkan --script res://tests/revision_m01_test.gd -- --revision-capture
```

The second command captures 12 real native-1080p viewports in `artifacts/revision_m01/`. Its report explicitly identifies staged impact/camera fixtures. Full keyboard playthrough screenshots remain under `artifacts/screenshots/`. The supplied exam names are editable in `game/data/content/m01_road_events.json`; the supplied illustrations and their hashes are listed separately in `assets_source/splash_manifest.json`.

The fixed-FPS headless runner advances the full 50 seconds of gameplay simulation quickly; it is not a performance measurement. It checks real physics and key events, wrong/corrupt save input, repeated interactions, camera/world collision, pause, skip, recovery, restart and the complete Mission 1 transition. Mission 2 has its own integration suite below. On Windows the same smoke command works with `& $GodotExe`.

Mission 2 can be launched directly for development testing:

```bash
bash tools/run_nvidia.sh -- --dev-scene=classroom
```

Use `-- --dev-scene=piazza` to test the real entrance interaction. The twelve original portraits are mapped explicitly in `game/data/content/m02_gang.json`: existing cropped PNG variants for Gabri/Mich, the unchanged Sam JPEG and nine PNG distractors. No replacement portrait was generated or edited. Filenames/correctness are never displayed by the interface.

```bash
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-check bash tools/qa/m02.sh headless
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-capture bash tools/run_nvidia.sh --rendering-method forward_plus --rendering-driver vulkan --script res://tests/m02_test.gd -- --m02-capture
```

Real screenshots and measured frame reports are in `artifacts/m02/`; the entrance's last-metres spawn is an explicit QA fixture. Normal attempts, feedback, exam and transitions use production timings. The optional `bash tools/qa/m02.sh movie` records a real in-engine AVI at fixed30 simulation; it is a recording mode, not a performance benchmark. See [the Mission 2 implementation report](docs/MISSION_02_IMPLEMENTATION.md) for reproduction, test scope and limitations.

Mission 4 can be tested directly with the commands below. The supplied final video is included as local Theora/Vorbis, with its original sound and a short drumroll before playback. `game/data/content/m04_finale.json` holds its path and congratulations text. The three human obstacles use the explicitly assigned photos and original body drawings; the mother's outfit follows her photo.

```bash
bash tools/godot.sh -- --dev-scene=graduation
GTA_LOCAL_STATE_DIR=/tmp/gta-m04-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/m04_test.gd
```

A failed run retries the final course. Finishing saves the completed-game state, so Continue restores congratulations. The ending also offers a runner replay. See [the final mission report](docs/MISSION_04_IMPLEMENTATION.md) for all contracts, checks and current art/video scope.

For Mission 3, open the lab directly or run the integration test from the repository root.

```bash
bash tools/godot.sh -- --dev-scene=lab
GTA_LOCAL_STATE_DIR=/tmp/gta-m03-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/m03_test.gd
```

The supplied equation and thesis word count (25000) are configured in `game/data/content/m03_quiz.json`. Quiz controls include arrows, WASD, Enter, 1–3 and mouse. Hold Space to skip the duel or a loading illustration.

Reproduce and verify the final supplied media locally (FFmpeg and Python standard library):

```bash
python3 tools/media/prepare_finale.py --source '/path/to/supplied-final-video.mp4'
python3 tools/media/verify_release_content.py
GTA_LOCAL_STATE_DIR=/tmp/gta-final-road bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/final_road_test.gd
GTA_LOCAL_STATE_DIR=/tmp/gta-final-lab bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/final_lab_exam_test.gd
```

The preparation script verifies its cache and avoids redundant encoding. Source video remains outside Git; derivatives and provenance are included. The final-video integration test waits for real audio/decoder completion even with accelerated game simulation. Current graphical captures under `artifacts/final_release/captures`, `artifacts/m03` and `artifacts/m04` identify enlarged photo/diagram and positioned-road QA fixtures separately from ordinary gameplay.

Reproduce or verify the production assets (Python standard library; Blender **5.3.0** only for model regeneration):

```bash
python3 tools/assets/build.py --verify-only
python3 tools/assets/build.py
python3 tools/assets/build.py --fetch --models
```

The first command verifies included asset hashes/licenses and GLB structure with no network. The second regenerates materials, imports, background derivatives and texture settings from included runtime files. The third acquires pinned source assets through the official APIs, prepares/bakes/optimizes them in Blender, and repeats integration. Raw HTTP caches and source Blends stay ignored. See [docs/ASSET_PIPELINE.md](docs/ASSET_PIPELINE.md) for individual search/acquire/cache/verification commands, manifest locations and actual results.

Matched 1080p rendering measurements and side-by-side screenshots:

```bash
bash tools/qa/benchmark.sh my_run forward_plus
python3 tools/qa/benchmark_report.py --candidates accepted/gl_compatibility accepted/forward_plus
bash tools/qa/compare_images.sh
```

The benchmark checks GPU identity, native render size and camera transforms. It preserves existing evidence. The comparisons use real captured viewports; original is left, upgraded is right. Stored measurements include frame-time percentiles, draw calls, geometry and memory, with renderer differences and limitations disclosed.

Mission 1 graphical verification and twelve actual viewport screenshots (requires a display, no fixed FPS):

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

Development builds also accept `-- --dev-scene=village` (or `piazza`, `classroom`, `lab`, `graduation`) for scene selection; `-- --dev-fast` shortens the road solely for iteration. Both switches are guarded by `OS.is_debug_build()` and do not change release gameplay.

Runtime evidence and build status are recorded in [docs/PROGRESS.md](docs/PROGRESS.md) and [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md). Generated exports and screenshots stay ignored by Git.

Content requests and future agent tasks are in [docs/CONTENT_TODO.md](docs/CONTENT_TODO.md) and [docs/AGENT_TASKS.md](docs/AGENT_TASKS.md). Original geometry is deliberately stylized; no precise facade or terrain accuracy is claimed. Asset provenance and geographic import/fallback status are in [docs/ASSET_LICENSES.md](docs/ASSET_LICENSES.md) and `geodata/README.md`. Do not publish this repository or private gift builds.
