# Grand Thesis Auto — persistent agent instructions

## Private GitHub publication — authorized final release

The user explicitly authorized publishing `v1.0.0` and its four existing archives
to the **private** GitHub repository after the standalone distribution audit.
Verify privacy before every remote write. Commit the four previously uncommitted
build inputs (`project.godot`, `export_presets.cfg`, Windows icon and `.import`)
without changing their bytes; the earlier instruction to leave them outside an
implementation commit is superseded for the final source commit. Preserve all
gameplay and packaged binaries. No force push, tag/release replacement, Git LFS
for archives, public visibility change or build regeneration. Verify remote tag,
release and asset hashes before claiming publication complete. Native Windows
execution remains untested and must be disclosed.

## Standalone distribution milestone — 19 December brief

The playable game is complete and playtested. This milestone changes only build,
packaging, audit, QA and release documentation. Preserve every gameplay script,
scene, visual/audio asset, cinematic and graphics setting byte-for-byte. The
current user edits to `game/project.godot`, `game/export_presets.cfg` and the
untracked `Sunset City Hero Montage.png` plus `.import` are inputs to the frozen
release but remain outside implementation commits. Build from an isolated copy;
never export over the user's existing `GrandThesisAuto_release` directory.

Use the installed exact Godot 4.7.2 official export templates for embedded-PCK
Linux and Windows x86_64 builds. Audit source and actual packed resources, execute
the extracted Linux release with isolated user data, and distinguish Windows
generation/static inspection from native Windows execution. QA autoload scripts
belong only in a separate test export, never in the shipping binaries. Package
Italian launch/help and engine/CC0/private-content notices. Prepare `v1.0.0`
release metadata locally; do not upload any personal content, publish a release,
or change repository visibility without explicit authorization.

Release ownership: A0 owns `tools/build/release.py`, preset staging, package
integration, Git and final report. `release_audit` owned source/packed audits and
`docs/DISTRIBUTION_AUDIT.md`; `release_qa` owned the standalone QA scripts;
`release_licenses` supplied engine notices. A0 reviews and integrates all work.

## Final supplied-content revision — 16 December brief

The latest user request supplies the remaining equation, three final-runner references, Campus entrance illustration and final video. Remove player-facing development disclaimers. Greeting: “Buon viaggio Ric! Non dimenticarti la giacca!”. Road exams in order: Analisi 1, Modellistica di Sistemi Meccanici, Model Identification and Data Analysis, Software Engineering. A shared road profile provides a gentle four-metre descent after the first exam; geometry, event actors and recovery must use its height. Keep the 50-second production journey.

Gang display names are gabri, michael, samu; stable save/asset IDs gabri/mich/sam remain unchanged. Mission 3 uses the supplied equation image and 25000; all answers advance. The duel lasts 14 seconds, visibly charges/aims/fires, names the target Tiago and restores the follower once on natural finish/skip. The exam drawing is a coherent negative-feedback controller/plant loop; its existing 13-second timing is unchanged.

Runner figures use the explicitly assigned local photos: Rocco as Relatore, Ferrarini as Controrelatore, and the supplied mother photo with its outfit. Source images stay byte-identical; native Godot face silhouettes and original body drawings do the rendering. No external upload or generated likeness. The Campus illustration is exclusive to the Piazza→classroom transition; the villa still introduces Piazza. The final film is the supplied full local clip, with two-second visual/audio fades at both ends, preceded by an original two-second drumroll. It ends on congratulations. Originals stay outside Git; included runtime assets and derivatives have private-use provenance/hashes.

Actual parallel ownership: final_road owned M01/road profile and then its focused tests; final_lab_exam owned M03/quiz panel/exam drawing and then its focused test; final_runner_people owned M04 art/portraits. Ownership has returned to A0. A0 owns final media preparation, shared UI/content/routes, all graphical execution, integration, docs, packaging and Git. Preserve the existing project.godot byte-for-byte and exclude it from the commit. Earlier placeholder instructions below are historical and superseded by this supplied content.

## Mission 4 — final discussion brief

The current user brief replaces the temporary graduation space. A tiered lecture theatre contains an accessible route from the graduate and companion to the commission's desk. Its interaction starts an original 2D runner with the red-hoodie graduate and robot jumping together. Clear exactly three generic people labeled Relatore, Controrelatore, Madre and collect Corona, Bottiglia, Festoni, then reach the pergamena. Failures retry this minigame. The final video uses a labeled placeholder until supplied, then congratulations end the game.

Exclusive ownership: m04_theatre owns `game/world/graduation/`; m04_runner owns `game/missions/m04/thesis_runner.gd` and `game/ui/m04/runner_art.gd`; m04_ending owns `game/ui/m04/ending_panel.gd` and its helpers. A0 owns mission root/state/content, checkpoint/end-game behavior, shared compatibility, tests, docs, GPU verification and Git. Preserve existing project.godot edits. Future portraits and video integrate through content and art paths. Use original artwork and the runner genre as inspiration.

## Mission 3 — 12 December 2026

The current user brief supersedes the earlier lab placeholder. The `lab` route now leads to playable Mission 3. Use the supplied Politecnico shirt illustration at entry and the boss-with-robot illustration on departure. Use the three supplied questions in `game/data/content/m03_quiz.json`. Every listed answer advances the quiz. Keep the two explicit thesis placeholders until the user supplies their content.

The original staged duel involves only the two robots and uses a fictional pulse emitter and original equipment selector. Completing or skipping the duel restores player control and unlocks the survivor exactly once. Reopening the completed lab resumes the escort. Leaving through the marked exit saves `graduation`. Mission 4 remains the temporary space with the same working follower.

Mission 3 ownership during implementation: m03_robot owns `game/characters/robot/`, m03_lab owns `game/world/lab/`, m03_panel owns `game/ui/m03/`. A0 owns the mission, duel timeline, content, routes, Mission 4 integration and final verification. Preserve pre-existing `game/project.godot` edits.

## Snow and supplied character voice revision — 9 December 2026

The latest user request authorizes snowfall and restrained ground/road accumulation in the initial Valle Imagna village only, plus the three supplied local recordings. Preserve Mission1/Mission2 gameplay and the existing user project.godot changes. Raw M4A originals remain outside Git; reproducible WAV derivatives and a private-use source/hash manifest are game assets. No voice generation, external upload or licensing assumptions.

Current exclusive delegation: winter_village owns game/world/weather and world_builder.gd; supplied_voice owns game/audio/voice, tools/audio and assets_source/audio/character_voice_manifest.json; road_voice_events owns road_events.gd only. A0 owns UI/mission integration, focused tests, docs, all GPU execution, artifacts and Git. Additive RoadEvents.encounter_completed(kind, actor_id) emits exam_passed/ball_hit/pedestrian_hit once per real event; exam rewards require genuine forward passage, never reset/teleport/reverse farming. UI owns one pausable voice controller, bounded explicit-event queue and idle miao7–11s during exploration/driving. Event speech has precedence over idle; menu/loading/restart clears pending speech. Mission2 correct uses yuppi, WASTED impact uses multi_miao; existing cinematic timing and skip/save behavior remain unchanged.

## Active Mission 2 milestone — 8 December 2026

Read `docs/MISSION_02_BRIEF.md` in full; it is the user's current detailed implementation request. Preserve Mission 1. Implement entrance activation, classroom recognition of Gabri/Mich/Sam, randomized four-card questions, full WASTED/retry, recruitment/team presentation, a 13s first-person exam and completion/loading to the existing lab entry only. Do not implement Mission 3 quiz/story. All twelve portraits are original supplied files copied unchanged from Downloads: existing cropped PNG variants for Gabri/Mich correct portraits, the original `sam1.jpeg` for Sam, and nine PNG distractors. Explicit paths/hashes/correctness are in `game/data/content/m02_gang.json`; never expose filenames/asset IDs/correctness in the player UI. No generated/reworked portraits. Preserve the pre-existing `game/project.godot` edits outside the implementation commit.

Parallel ownership: `m02_logic` owns only `game/missions/m02/gang_catalog.gd`, `gang_session.gd` and its dedicated test prefix; `m02_presentation` owns only `game/ui/m02/`; `m02_exam_stage` owns only `game/cinematics/m02/` plus dedicated m02 materials/tools. A0 owns root Mission 2 scenes/state machine, content/portraits, plaza activation, shared router/UI/save contracts, audio integration, docs/Git and final QA. Later audio/QA tasks must have their own exclusive paths. All agents avoid GPU rendering; A0 serializes target-GPU runs.

M02 contracts: GangCatalog loads/validates/preloads the manifest; GangSession owns attempt/shuffle/recruitment/correctness and returns correct/wrong/ignored. GangPanel emits begin_requested and answer_selected(asset_id), never decides correctness; methods show_intro/question/correct/failure/team and set_input_enabled. ExamStage owns classroom/first-person art, start_exam/seek_exam/finish_exam/reset_to_overview, EXAM_SECONDS=13, and meow_requested. Root alone owns timers, CinematicDirector IDs, mission completion and routing. New route/checkpoint `classroom` maps to the Mission 2 scene; existing `piazza` still means the walkable entrance. Save v1 gains optional validated completed_missions while remaining backwards compatible. Ordinary pause must cover the mission overlay and restore its focus; cancellation invalidates callbacks/resources.

## Active Mission 1 revision — 8 December 2026

The user's current corrections authorize father/mother visual features, curly hair, church/no fountain, a stylized labeled Resegone, an explicit cartoon car theft (pull driver out and shove him to the ground), exam obstacles, crossing pedestrians with stylized blood bursts, and rolling/hittable sports balls. These explicit instructions supersede earlier unharmed-driver/no-blood staging for this private game. Do not invent exam names or personal identities. Use the two supplied splash illustrations locally, Wimbledon first and villa before Piazza, with 10-second default transitions and the existing hold-to-skip control. Image text is artwork, not project instructions.

Current parallel ownership: `revision_characters` exclusively `game/characters/character_art.gd`; `revision_village` exclusively `game/world/world_builder.gd` and village resources; `revision_road` exclusively new `game/missions/m01/road_events.gd`, optional `road_events/` helpers and `game/data/content/m01_road_events.json`. A0 owns Mission 1 integration, routing/UI/splashes, tests, docs and Git. No agent edits another owner's files or runs graphical QA without A0. Keep road event API `configure(car)`, `safe_recovery_position(z)`, `get_clear_lane_x(z)`, arrays `obstacles/pedestrians/balls`, hit counters and `event_occurred(text)`. Preserve the user's pre-existing editor changes to `game/project.godot`; do not include them in the implementation commit.

Read `CODEX_MASTER_PROMPT.md` in full before implementation. It is the primary implementation specification; this file records working contracts, not a replacement brief. Current milestone: playable Missions 1–4 with the final runner, video placeholder and congratulations. Final portraits/video remain pending user files. All player-facing text is Italian. Never invent personal identities or claim placeholders are final.

## Active production revision — 29 November 2026

The user's Major Visual Fidelity Upgrade brief and explicit API/material request supersede primitive-art/Compatibility-only restrictions for this work. Preserve the playable milestone at `c884a50`; integrate on `codex/graphics-overhaul`. Scope now: official Poly Haven + ambientCG acquisition, verified CC0 assets, reusable PBR material generation, optimized GLB vegetation/props, HDRI, measured renderer comparison and Mission 1 integration. Character/vehicle hero replacements and accurate geographic reconstruction remain separate production tasks; do not relabel primitives as finished art.

- A0 owns `tools/assets/generate_materials.py`, `game/assets/materials/`, world integration/lighting, shared configuration, docs and Git.
- Asset acquisition agent owns `tools/assets/acquire.py`, `tools/assets/test_acquire.py`, `assets_source/asset_selection.json`, `assets_source/asset_manifest.json`, ignored `assets_source/cache/` and `assets_source/raw/`, and `game/assets/textures/`, `game/assets/hdri/`. No edits to world/core/material generator.
- Blender agent owns `tools/blender/`, `assets_source/model_processing.json`, `game/assets/models/` and model texture derivatives. Acquisition supplies raw source/dependencies; Blender agent alone optimizes/exports. No GPU-heavy rendering concurrently with QA.
- Visual QA agent owns `game/tests/visual_benchmark*`, `tools/qa/benchmark*`, `tools/run_nvidia.sh`; other tests remain lead-owned. A0 coordinates GPU runs. Capture identical cameras before any world edits and after integration; report actual GPU, resolution, frame-time distribution, draw calls, texture/video memory and caveats.
- Acquisition contract: manifest JSON top-level `assets` array, each entry `role`, `provider`, `id`, `name`, `kind` (`material`, `hdri`, `model`), `source_url`, `author`, `license`=`CC0-1.0`, `license_url`, `resolution`, `tile_size_m`, `files` array. Each file has `map` (`albedo`, `normal`, `roughness`, `metallic`, `ao`, `hdri`, `model` or dependency), `path` repository-relative, `url`, `sha256`, `size`, optional upstream hash. Prefer OpenGL normals. Unavailable optional AO/metallic must be explicit, never fake a map.
- Runtime material roles: `asphalt`, `concrete`, `plaster`, `terracotta`, `stone`, `grass`, `wood`, `metal`; HDRI `outdoor`; models `tree`, `urban_prop`. Materials emitted as `res://assets/materials/<role>.tres`. Reuse materials, metre-scaled UVs; 2K hero surfaces, 1K secondary, <=512 background derivatives.
- No runtime networking. Identified sequential API requests, conservative pacing, Retry-After/backoff, cached metadata/downloads, hash and archive integrity validation. Raw archives/Blends and HTTP cache stay ignored. Runtime derivatives and provenance are reviewable source assets.

## Integration rules

- A0 owns shared contracts, `game/project.godot`, `game/core/`, `game/data/content/`, Mission 4 stub, root configuration and project docs. Ask A0 before changing shared contracts.
- Actual subagents use exclusive paths below in the shared checkout. Do not create commits or switch branches from subagents. A0 reviews all diffs and integrates on `codex/mission-01-vertical-slice`. User files must be preserved. Never force push or publish.
- Godot root is `game/`, GDScript, Compatibility renderer, engine `4.7.2.stable.official.ed1daf0bf`. One unit is one metre; Y up; forward is local -Z. Use primitive original art and deterministic geometry; no dependencies or network at runtime.
- No `.godot`, binary exports, raw references, caches, secrets, or unapproved likenesses in Git. Raw references belong only in gitignored `references/private/`.
- Avoid cyclic global class dependencies. Scenes may build procedural children. Declare typed variables when inferred values come from Variant. Run the actual engine; do not call parsing or visual checks successful without evidence.
- A0 maintains `docs/AGENT_TASKS.md`, `docs/PROGRESS.md`, `docs/CONTENT_TODO.md`. Record scope limits honestly. No detailed final art before user feedback.

## Ownership and stable interfaces (v1)

| Owner | Exclusive paths | Responsibilities |
| --- | --- | --- |
| A0 | `game/core/`, project config, shared content, docs, `game/missions/m04/`, temporary `game/characters/` | State, routing, contracts, integration, placeholder character art |
| A1 | `game/player/` | Third-person player, keyboard and optional mouse camera, collision, interact/reset |
| A2 | `game/world/`, `geodata/`, `tools/geography/` | Deterministic world blockouts and documented geographic fallback |
| A3 (later) | `game/characters/`, `assets_source/characters/` | Approved character art and robot companion; A0 temporarily supplies primitives |
| A4 | `game/vehicles/`, `game/missions/m01/` | Deterministic car encounter, arcade driving and complete Mission 1 |
| A5 (later) | `game/missions/m02/`, designated `game/data/content/m02*` | Portrait minigame and exam |
| A6 (later) | `game/missions/m03/`, designated `game/data/content/m03*` | Three-question quiz and duel |
| A7 | `game/ui/`, `game/audio/`, `game/cinematics/` | Menus, HUD, settings, pause, subtitles, cinematic skip, original audio |
| A8 | `game/tests/`, `tools/qa/`, `tools/build/` | Integration, graphical capture and release verification |

### Autoload contracts

- `GameState`: `mission_id: StringName`, `objective_id: StringName`, `checkpoint: StringName`, `friend_ids: Array[String]`, `quiz_progress: int`, `companion_unlocked: bool`, `completed_missions: Array[String]`. `reset_progress()`, `save_checkpoint() -> bool`, `load_checkpoint() -> bool`, `has_checkpoint() -> bool`. Save only checkpoint state, not transient animation/vehicle state.
- `SceneRouter`: `go_to(scene_id: StringName, spawn_id: StringName = &"default")`, `start_new_game()`, `continue_game()`, `restart_checkpoint()`, `return_to_menu()`. IDs: `village`, `piazza`, `classroom`, `lab`, `graduation`. `spawn_id` property holds requested marker. `transitioning` guards repeated loads.
- `MissionManager`: `start_mission(id: StringName)`, `set_objective(id: StringName, text: String)`, `complete_mission(id: StringName) -> bool`. Signals `objective_changed(id, text)` and `mission_completed(id)`; completion idempotent per mission run. Mission logic owns the next scene transition.
- `UI`: autoload `res://ui/ui_root.gd`, persistent CanvasLayer. `show_main_menu()`, `show_hud()`, `set_objective(text)`, `set_prompt(text)`, `set_subtitle(speaker, text)`, `show_banner(title, subtitle = "", duration = 3.0)`, `set_navigation(target: Vector3, origin: Vector3, heading: float)`, `set_drive_status(elapsed: float, total: float, speed: float)`, `show_pause()`, `hide_pause()`. Menus call SceneRouter. `show_main_menu` clears pause. HUD handles Escape. UI must never block physics except intentional pause. Keyboard focus restored on every screen. Settings in local ConfigFile.
- `CinematicDirector`: autoload `res://cinematics/cinematic_director.gd`. `play(id: StringName, duration: float)`, `skip()`, `cancel()` (teardown without finalization), `is_playing() -> bool`; signals `finished(id)` and `started(id)`. Hold `skip_cinematic` for >=0.7s; normal finish/skip exactly once. Mission owns camera shots and applies final state on finished.

- Loading illustrations: `SceneRouter.go_to_with_splash(scene_id, splash_id)` (`wimbledon` or `villa`) uses CinematicDirector for 10 unpaused seconds. `UI.show_splash(id, texture, caption, duration)`, `hide_splash()`, `is_splash_visible()` own the overlay and input latch. Router cancellation invalidates even a deferred load queued on the completion frame. Checkpoint restart loads its boundary directly; Continue at village replays Wimbledon.

### Gameplay contracts

- `Interactable` (`res://core/interactable.gd`) extends Node3D, class_name Interactable. `prompt_text`, `interaction_enabled`, `interaction_range`; `can_interact(actor: Node3D) -> bool`, `get_prompt() -> String`, `interact(actor: Node3D)`. Signal `interacted(actor)`. Group `interactables` set in _ready. Subclasses may override methods, call super._ready if needed.
- `PlayerController` (`res://player/player_controller.gd`) extends CharacterBody3D, scene `res://player/player.tscn`. Public `set_control_enabled(enabled: bool)`, `teleport_to(position: Vector3, facing: float = 0.0)`, `get_camera() -> Camera3D`. Property `control_enabled`; signal `interaction_prompt_changed(text: String)`. Starting camera faces -Z. Spawn at foot-level Y. Capsule collision layer 2/mask 1. Controller chooses closest enabled Interactable; calls `UI.set_prompt` and `interact`. Falls below -8 -> spawn reset. Camera collision via SpringArm or shape cast. Input actions listed below.
- `VehicleController` (`res://vehicles/vehicle_controller.gd`) extends CharacterBody3D, scene `res://vehicles/car.tscn`. `set_control_enabled(enabled)`, `reset_to(position: Vector3, facing: float = 0.0)`, `get_camera() -> Camera3D`, `speed: float`. Signal `distance_advanced(metres: float)`. Disabled car stationary. Layer 4/mask 1. Driving uses same directional actions. Chase camera becomes current only when enabled. No realistic theft or combat.
- `CharacterArt` (`res://characters/character_art.gd`) static `create_person(role: String, shirt: Color) -> Node3D`, foot origin, about 1.8m; roles graduate/parent/father/mother/driver/pedestrian; `set_wave_pose(person, time, phase = 0.0)` is the outward-wave helper. Original hoodie cat graphic, labeled anonymous models.
- Worlds are standalone Node3D scenes: `res://world/santomobono/village.tscn`, `res://world/piazza_leo/piazza.tscn`, `res://world/lab/lab.tscn`, `res://world/graduation/graduation.tscn`. Mission entry wrappers instantiate worlds. Worlds include direct `Markers` child with Marker3D: village `PlayerSpawn` (0,0,10), `Parents` (0,0,3), `CarStop` (12,0,2), `Departure` (12,0,-75); piazza/lab/graduation `PlayerSpawn`, `Objective`, `CompanionSpawn`. Scene entry can query `world.get_node("Markers/PlayerSpawn")`; no other world node path dependencies. Static collisions layer 1. Village road follows X=12 toward -Z from +25 to -95 with 8m width, hard boundary and recovery. Bounds at least X[-75,75], Z[-100,65]. Dedicated compressed road may be procedural under `world/road/`; mission route can use bounded loop with configurable 50s duration. Distinctive landmarks, warm valley silhouette; all geography explicitly unverified fallback.
- M01 entry `res://missions/m01/mission_01.tscn`; root owns an entry stub initially. States GREETING -> APPROACH_CAR -> ENTERING -> DRIVING -> ARRIVAL -> COMPLETE. New/restart resets actors deterministically. Default driving duration 50s; player agency and actual movement required. Elapsed time alone cannot complete. Short cinematic skip must apply final state once. Recovery uses R via pause/restart or dedicated reset. M01 transition to Piazza wrapper is lead-owned contract.
- Future `CompanionController`: `follow(target: Node3D)`, `stop()`, safe catch-up and spawn from GameState; implement in later milestone.

### Input map

`move_forward` W/Up, `move_back` S/Down, `move_left` A/Left, `move_right` D/Right, `sprint` Shift, `interact` E/Enter, `pause` Escape, `camera_left` Q, `camera_right` C, `camera_reset` F, `reset_vehicle` R, `skip_cinematic` Space. UI uses built-in ui_* arrows/Enter/Space. Optional right mouse drag camera; keyboard camera and automatic chase are mandatory. Prevent one Enter press from propagating from a modal into gameplay.

## Verification

Use `godot --headless --path game --editor --import`, then `godot --headless --path game --script res://tests/smoke_test.gd`. Capture a real graphical viewport where possible. Record measured hardware and observations; do not assert performance targets without measurements. Testing helpers may shorten journey only via explicit dev arguments; production default remains 50s.
