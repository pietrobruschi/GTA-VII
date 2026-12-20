# Agent task board — integration gate G0/G1

## Standalone v1.0.0 release ownership

| Owner | Exclusive paths and dependencies | Deliverable / acceptance |
| --- | --- | --- |
| release_audit | `tools/build/audit_distribution.py`, its focused test and `docs/DISTRIBUTION_AUDIT.md`; source and exported-inventory schemas | Read-only dependency/absolute-path/LFS/GLB audit; strict logical resource comparison; 10 focused tests passed |
| release_qa | `tools/qa/standalone_release_test.gd`, `standalone_inventory.gd`; QA-only staged autoload; depends on A0's shipping export | Full natural-duration release-template Linux playthrough and packed resource proof, no QA code in shipping; 61 checks passed headlessly |
| release_licenses | `tools/build/release_legal/engine/`; depends on matching installed Godot | Extract engine MIT and third-party notices from actual engine license APIs; A0 integrates source/private notices |
| A0 | Export/package scripts, staged presets, exact PCK probes/comparison, private/source notices, release metadata/docs/Git | Both ZIPs and checksums, extracted Linux startup, honest Windows limit, no gameplay edits or public upload |

The original user `project.godot`, `export_presets.cfg` and new Windows icon remain outside release commits; their bytes are included in the isolated build input snapshot. Release QA scripts are never shipped.

## Final supplied-content revision

| Actual owner | Exclusive files, dependency and interface | Deliverable / acceptance |
| --- | --- | --- |
| final_road | M01 mission/events, road content, world_builder road branch, new road_profile; subsequent final_road/road_voice tests | Four supplied exams, exact parent greeting fallback, shared height/slope API, collidable downhill, matching actors/recovery; actual production-length driving |
| final_lab_exam | M03 root/duel/content/panel, equation PNG, M02 exam_stage; subsequent final_lab_exam test | Image answer and 25000, readable 14s duel, Tiago label, coherent negative feedback on papers/board, unchanged 13s exam |
| final_runner_people | M04 runner_art, portraits helper, three unchanged supplied photos | Native face silhouettes, detailed role outfits, mother's supplied clothing, unchanged collision/course APIs |
| A0 | Shared content/UI/router, supplied media processing/manifest, ending panel, tests, GPU, docs, Git/builds | Dedicated Campus loading, no player-facing disclaimers, full film with fades and drumroll, source integrity, mission regressions and actual viewports |

These independent agents ran in parallel in the shared checkout. Handoffs returned ownership to A0; no agent ran GPU work or made commits. Tests and final acceptance are recorded in PROGRESS and FINAL_CONTENT_REVISION. Final target-GPU and standalone-platform limitations must be reported separately from gameplay checks.

No supplied content remains pending for this revision. Next optional release tasks are not started:

| Responsibility / ownership | Dependency | Acceptance |
| --- | --- | --- |
| A8 desktop packaging: `tools/build/`, delivery docs and ignored exports | Matching 4.7.2 export templates; Windows host for real Windows testing | Offline standalone Linux/Windows launch, full journey and supplied film outside the repository |
| A8 target-GPU QA: benchmark tools and ignored measurements | Working NVIDIA host driver; exclusive GPU slot assigned by A0 | Actual GTX 1650 resolution/frame-time/memory evidence for all four missions, with separate composite GL cleanup investigation |
| A0/A3 later art review: specifically assigned character/world paths | Further user visual direction | Optional 3D hero/geographic refinement; preserve all supplied content, mission contracts and final progression |

## Mission 4 — thesis discussion

| Owner | Exclusive paths and contract | Acceptance |
| --- | --- | --- |
| m04_theatre | `game/world/graduation/` | Tiered lecture theatre, continuous central walk route, commission and cattedra. Exact marker floors and safe companion access. |
| m04_runner | `thesis_runner.gd` and `game/ui/m04/runner_art.gd` | Original 2D paired runner. Three named generic human obstacles, three collectible celebration items, pergamena finish, keyboard/mouse jump, pause and retry. |
| m04_ending | `game/ui/m04/ending_panel.gd` and owned helpers | Timed video placeholder, local video integration point, congratulations and keyboard-operable replay/menu. |
| A0 | M04 root, content, shared integration, tests, docs, GPU and Git | Cattedra interaction, runner-to-ending flow, completed-game persistence, direct replay, earlier-mission regressions and actual screenshots. |

These are actual parallel assignments in separate shared-checkout paths. A0 reviews and integrates all handoffs.

Handoffs are complete. A0 accepted 27 headless and 28 graphical Mission 4 assertions plus the earlier-mission regressions and 24 exported-pack checks. Exact evidence is in `docs/evidence/2026-12-13/m04`.

The next batch is pending user content and environment availability; it has not started:

| Responsibility / owned paths | Dependency and interface | Deliverable / acceptance |
| --- | --- | --- |
| Final portraits: `game/ui/m04/runner_art.gd` and approved image derivatives | User supplies Relatore, Controrelatore and Madre photos; retain course collision dimensions and labels | Recognizable figures without changed jump timing; repeat runner and graphical checks |
| Final video: approved local video asset and `game/data/content/m04_finale.json` | User supplies clip; `EndingPanel.show_ending(video_path)` remains stable | Verified local Theora derivative, provenance and aspect ratio; natural/skip/pause/Continue checks |
| A0 release QA: tests, build helpers, docs and artifacts | Working target NVIDIA driver and matching export templates; Windows host for Windows validation | Repeat full target-GPU journey, measure actual performance, validate standalone packages and preserve private assets |

## Mission 3 — 12 December 2026

| Owner | Files and interface | Acceptance |
| --- | --- | --- |
| m03_lab | `game/world/lab/` and lab markers | Corridor and two accessible robot bays. Direct `RobotNear`, `RobotFar`, `Exit` and spawn markers. |
| m03_robot | `game/characters/robot/` with pose, equipment and follow APIs | Two distinct articulated robots based on the supplied reference. Collision-aware following, including across scene loads. |
| m03_panel | `game/ui/m03/` with `answer_selected` and display methods | Readable keyboard and mouse quiz. Original radial scanner for the staged duel. |
| A0 | `game/missions/m03/`, shared routes, M02/M04 integration, quiz content, art imports and QA | Both requested loading images. All nine answer positions accepted, skip and normal completion, persistent escort and final verification. |

Agents work in separate paths in the shared checkout. A0 runs graphical validation and integrates the handoffs.

## Village snow and supplied voice — 9 December 2026

Actual parallel tasks on the accepted Mission2 gate3a62926. All agents returned ownership; only A0 runs GPU work and writes Git/shared integration. No agent changed project.godot.

| Exclusive owner/files | Contract/dependencies | Deliverable and actual acceptance |
| --- | --- | --- |
| winter_village: world/weather, world_builder.gd, village_snow_test | Preserve geometry/markers/PBR; child VillageSnow; camera-following, pausable, bounded visuals | 1400 flakes in one MultiMesh, five non-colliding snow layers, building masks; village only;16 headless checks passed |
| supplied_voice: audio/voice, tools/audio, character_voice_manifest | Supplied local M4As; AudioStreamPlayer-compatible say/celebrate/stop_all/chatter API | Three verified WAV derivatives, source/output SHA, reproducible cached preparation, one voice and32-event queue;26 real-clock playback/pause checks passed |
| road_voice_events: road_events.gd, road_voice_events_test | Preserve existing banners/physics; additive encounter_completed(kind,actor_id) | Genuine forward exam passage and once-only ball/pedestrian events; no recovery/reverse rewards;23 checks passed including real physics through all4 exams |
| A0: UI/missions, winter_voice tests, docs/build/Git | Reviewed APIs above; keep existing user config unchanged | Recurring/event-specific voices, M02 audio synchronization, pause/menu/route cleanup;25 headless/34 graphical checks; M01/M02 regressions122/145 passed |

Final evidence and artifact verification are recorded in PROGRESS and WINTER_AND_VOICE. The proposed next batch after Mission2 below remains pending; this revision adds no M03 narrative.

## Mission 2 — implementation batch, 8–9 December 2026

The full user request is preserved in MISSION_02_BRIEF.md. Existing Mission 1 is preserved; only the university destination now activates M02 at its entrance. These are actual delegated tasks with exclusive shared-checkout ownership; A0 performs integration and all GPU work. An interrupted agent run was resumed; no missing work was claimed complete.

| Owner / exclusive files | Dependencies and interface | Deliverable / acceptance | Actual handoff |
| --- | --- | --- | --- |
| B m02_logic: gang_catalog.gd, gang_session.gd, catalog test | Explicit twelve-original manifest; no presentation dependency | Atomic image/config validation; private RNG; per-question shuffles; underlying-ID correctness; retry/recruitment locks | 433 actual engine checks passed |
| C m02_presentation: game/ui/m02 | GangPanel signals/methods in AGENTS; A0 owns timing/audio | Responsive four cards /2×2, aspect preservation, slots, keyboard/mouse/latches, correct/team feedback and screen-wide WASTED | 17 isolated UI checks passed; integrated QA below |
| D m02_exam_stage: game/cinematics/m02 | Fixed ExamStage API; root owns 13s completion/skip/routing | Rich daylit classroom; rounded PBR furniture, papers, red sleeves/hands/pen, four first-person phases, progressive copying and meow cues | 22 actual engine checks passed; eye displacement<=0.081m; 913 static meshes merged to51 batches |
| E m02_logic second assignment: game/audio/m02, audio manifest | Mission-local player API, existing master bus | Original success/failure/team/passed/ambience PCM, pause, bounded voices, safe stop, explicit optional authorized override | 48 actual playback/PCM checks passed; no borrowed game audio |
| F m02_presentation second assignment: new m02 tests/launcher | Production interfaces only; no implementation changes | Entrance/key/mouse path; all9 wrong choices; input/pause/retry; natural exam/skip; save compatibility; native1080 screenshots/report/movie mode | 145 headless and169 measured graphical assertions passed; A0 owns final captures/packaging |
| A0 lead: mission02, plaza activation, resources, router/UI/save, manifest/portraits, docs/Git | All handoffs above; keep existing user project.godot unchanged | Entry fade/loading/preload; complete mission state machine; checkpoint/completion persistence; M03 lab entry only; regress M01, visual review and offline pack | M01 regression122 headless/134 full graphical assertions passed; final evidence in PROGRESS |

Next scope remains Mission 3 quiz/robot/companion after its brief and content, followed by Mission 4. Do not relaunch the historical M02 plan below; it was superseded by this twelve-portrait request and is now implemented.

### Next batch after the Mission 2 gate (proposed, not launched)

| Responsibility / exclusive ownership | Dependencies and interface | Deliverable and acceptance criteria |
| --- | --- | --- |
| A0 lead: core/shared content/docs/config | Preserve the accepted M01/M02 routes and saved friend IDs; review the next user brief | Freeze M03 interfaces and content ownership; integrate without changing the existing exam. Missing personal questions use explicitly labeled fixtures |
| Robot agent: game/characters/robot, designated assets_source/characters | Authorized robot reference if available; CompanionController.follow(target)/stop; world CompanionSpawn | Original articulated robot variants and following with obstacle/catch-up safety; independently tested state restoration and scene teardown |
| M03 logic agent: game/missions/m03, designated m03 content | Frozen robot/door/UI APIs; exactly3 validated questions; shared state read-only until lead integration | Door, retryable quiz, activation, deterministic non-graphic duel and completion; skip applies final state once; no fabricated personal facts |
| QA/release agent: designated game/tests/m03*, tools/qa and build helpers | Reviewed interfaces; A0 allocates GPU; matching export templates when available | Regress M01/M02; natural/skip/pause/restart/companion tests through M04 stub; real screenshots and separate standalone offline/Windows status |

Do not treat these planned assignments as completed or started. Mission4 story/content requires its own brief; geographic/hero-art production remains separate.

## Mission 1 corrections — 8 December 2026

Actual parallel assignments on the existing production branch, with exclusive shared-checkout ownership. A0 preserves the pre-existing editor changes to project.godot outside its commit and serializes all GPU runs.

| Agent / owned paths | Dependencies / contract | Deliverable / acceptance | Handoff |
| --- | --- | --- | --- |
| revision_characters: character_art.gd | create_person(role, shirt), existing joints; new set_wave_pose | Father racket, mother blanket/longer hair, curls on all roles; wave stays outside torso | Implemented; 736 isolated geometry checks, minimum clearance 2.13cm; graphical review by A0 |
| revision_village: world_builder.gd | Existing markers, route collision, PBR helpers | Shop becomes church, no fountain, named jagged Resegone visible from spawn | Implemented; five world contract checks, zero failures; graphical review by A0 |
| revision_road: road_events.gd and m01_road_events.json | configure(car), safe_recovery_position(z), get_clear_lane_x(z), arrays/hit counters | Four solid exam placeholders with bypasses; crossing pedestrians, bounded red bursts; six rolling/hittable sports balls; pause/restart cleanup | Implemented; 19 isolated physics checks passed; integrated by A0 |
| revision_qa: revision_m01 test/suite and launcher | Frozen production APIs; headless only until A0 GPU slot | Natural 10s splash durations, pause/skip/cancel, theft intermediate/final states, actors/physics, native1080 captures clearly marked as QA fixtures | 68 headless and 92 graphical assertions passed; 12 native1080 GTX detail captures |
| A0: Mission 1, router/UI/splashes, smoke suite, docs/Git | Reviewed handoffs above | Explicit pull/shove theft, distinct parent labels, two supplied splash images in requested order, actual keyboard full drive avoiding all obstacles; no softlock | Accepted: 122 headless / 134 full graphical assertions, exit0; results in PROGRESS |

## Active production batch — 29 November 2026

User authorized the visual production revision and official API/material integration. Work is isolated on `codex/graphics-overhaul`, preserving `c884a50`. These are actual parallel agents, not hypothetical roles. A0 serializes GPU work and reviews their outputs before integration.

| Owner / files | Dependency / contract | Deliverables / acceptance |
| --- | --- | --- |
| A0 lead: core/config/world/UI integration, `tools/assets/generate_materials.py`, generated material resources, docs/Git | Existing player, car, collision and mission APIs remain stable; acquisition schema in AGENTS | Eight real PBR material roles, metre UVs/tangents, HDRI/lighting, optimized-model placement, renderer/preset configuration; passing mission and asset gates; visible before/after improvement |
| production_acquisition: `tools/assets/acquire.py`, offline tests, selection/manifest, raw/cache, texture/HDR outputs | Official provider APIs/terms only; identified paced calls; frozen assets-array schema | Pinned appropriate CC0 selections from both services, actual downloads, cache/offline behavior, size/hash/archive verification and license evidence; fail corrupted/unsafe files; return sources/authors/bytes/limits |
| production_models: `tools/blender/`, `assets_source/model_processing.json`, `game/assets/models/` | Acquisition supplies official tree/urban-prop source and texture dependencies | CPU Blender preparation, ground-origin metres, 1K secondary textures, bounded triangles, GLB + lower LODs, alpha-mask foliage; structural/hash validation and actual bounds/count report |
| production_visual_qa: `game/tests/visual_benchmark*`, `tools/qa/benchmark*`, `tools/run_nvidia.sh` | Baseline before world edits; root-approved serialized GPU execution | Native 1080p exact-camera PNGs, NVIDIA identity rejection checks, uncapped stable-view and camera-orbit frame percentiles/draw/primitive/memory reports; before GL and after GL/Forward+ comparison, no invented sustained-gameplay claims |

Final production acceptance is recorded in ASSET_PIPELINE and PROGRESS after integration. Full human/vehicle production and geographic reconstruction from the broader brief remain subsequent tasks; do not call this narrower material pass a completed visual overhaul.

Integration checkpoint, 6 December: acquisition/material/GLB pipeline implemented and exercised; 23 Python tests, 52 PBR assertions and 116 headless gameplay checks pass. Matched NVIDIA 1080p captures and measurements completed 29 November. Fresh Intel graphical replay passed 126 assertions; NVIDIA host driver mismatch prevents a fresh target-GPU replay, and the GL fallback has shutdown diagnostics. A0 completed integration after agent handoff. Next narrow tasks: resolve host driver state and repeat NVIDIA full-playthrough capture; investigate Godot GL texture teardown; review foliage/hero geometry; continue M02/M03 on the preserved gameplay contracts. Detailed evidence is in ASSET_PIPELINE.

All agents read the full master specification and persistent contracts. Actual orchestration uses three concurrent subagents plus A0. Exclusive write ownership in `AGENTS.md`; shared checkout, no subagent commits or branch changes. A0 reviews each diff and performs integrated verification before committing. There is no remote publishing.

| Task | Dependency | Deliverable / acceptance | Status |
| --- | --- | --- | --- |
| A0 architecture | repository/environment inspection | runnable config, persistent APIs, state/router/checkpoint, content isolation, docs | accepted; final integration and source packaging complete |
| A1 player | frozen Interactable/UI/input contract | CharacterBody3D, camera collision, arrows/WASD, sprint, keyboard camera, context interaction, fall recovery | accepted, 10 isolated checks plus integration |
| A2 environment | marker/collision contract | navigable village, scenic bounded connector, distinct plaza/lab/graduation blockouts, source metadata | accepted; corrected lighting visually inspected |
| A7 presentation | UI/SceneRouter contract | Italian menus, first-play controls, settings, pause/focus, HUD, subtitles, safe cinematic skip, original audio | accepted; corrected HUD/pause visually inspected |
| A4 Mission 1 | player/world/UI APIs available | greeting -> safe car entry -> controllable 50s drive -> completed mission -> Piazza | implemented by A1 in a second delegated task; 13 isolated edge checks |
| A8 QA | integrated runtime | nonzero smoke runner, real imports, graphical screenshots, build checks and measured observations | accepted: 116 headless / 126 graphical assertions, zero failures; standalone templates missing |

Each handoff must list changed files, exact API, verification commands/results, assumptions and blockers. A4 owns only `game/vehicles/` and `game/missions/m01/`. A8 owns only `game/tests/`, `tools/qa/`, `tools/build/`. Geography tooling is exclusively A2; content and root docs A0. Subagents report actual evidence, never assume runtime success.

## Historical next-batch plan (M02 superseded above)

Freeze this gate and obtain visual feedback before detailed final models. Missing personal inputs must still use labeled fixtures. A0 remains sole writer of scene routing/config and integrates the next scene IDs after acceptance.

| Agent / ownership | Dependencies and interface | Deliverable and acceptance | Verification evidence |
| --- | --- | --- | --- |
| A3 `game/characters/`, `assets_source/characters/` | Existing CharacterArt factory retained; CompanionController `follow(target)`, `stop()`; read GameState, never duplicate global state | Original articulated light/dark robot variants; idle/startup/arms/turning; companion avoids obstacles and safely catches up; reinstantiate at each world CompanionSpawn | Headless obstacle/catch-up/state tests and real robot/follow screenshots; no assumed video availability |
| A5 `game/missions/m02/`, `game/data/content/m02*` | Existing plaza Markers/Objective; parent friend data read-only; own portrait modal under mission; `completed(friend_ids)` signal; CinematicDirector for exam | Seeded 3 friends + 3 fictional decoys; keyboard selection/wrong/retry; gang reveal; first-person comic exam camera; exactly-once completion to lab | Correct/wrong/repeated selections, deterministic order, focus after modal/skip/restart, sequence M01->M02 |
| A6 `game/missions/m03/`, designated `quiz.json` content | Lab markers; A3 robot API before final integration; own quiz modal; three validated question records; shared CinematicDirector | Interactable door, exactly three correct answers with retry, startup, original selection overlay and cartoon robot duel, skip applies final state once, unlock companion and route to M04 stub | Wrong/correct/repeated answers, door states, skip at each stage, companion alive after scene load; never claim M04 story complete |
| A8 `game/tests/`, `tools/qa/`, `tools/build/` | Reviewed A3/A5/A6 interfaces; matching export templates supplied locally | Regress M01; independently test M02/M03 and full available sequence; Linux/Windows packaging and actual offline executable validation | Nonzero runners, logs/screenshots, real hardware measurements and exact template/export status; Windows run requires actual Windows environment |

Each assignment must still be sent as an actual task with explicit path ownership and handoff. Do not launch detailed asset work automatically in a later session without reviewing user visual direction. A0 implements any shared Interactable/SceneRouter/API changes and reconciles marker requirements with A2.
