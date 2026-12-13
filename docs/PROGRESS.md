# Implementation evidence

## Mission 4 — accepted 13 December 2026

Implemented the final thesis-discussion brief after Mission 3 checkpoint `5e9c6e5` on `codex/graphics-overhaul`. Three parallel agents owned the tiered theatre, paired runner and ending panel; A0 integrated the mission, persistence, content, shared companion correction and verification. The existing user `project.godot` is unchanged byte for byte and excluded from the implementation commit.

The protagonist and persistent robot descend the central aisle to the commission desk. Six seating tiers contain 48 desks/chairs. Interacting starts an original 2D runner: jump over Relatore, Controrelatore and Madre, collect Corona, Bottiglia and Festoni, then reach the pergamena. Both characters jump together. Collisions or missed items allow unlimited course retries. The normal course lasts about 24 seconds. Completion saves the finished game, plays the six-second animated video placeholder and displays congratulations. Continue restores the ending; replay restarts only the runner. The companion now follows uphill as well as downhill without treating a ramp as a wall.

Final verification passed with process exit 0 and zero failures: clean editor import, 27 Mission 4 headless assertions, 28 graphical assertions, 126 Mission 1 regression assertions, 145 Mission 2 regression assertions, 29 Mission 3 regression assertions, eight companion regression checks, seven real theatre traversal checks, nine runner checks, 12 ending-panel checks and six actual local Theora playback checks. The exported PCK passed 24 checks from outside the repository, covering Mission 2 through the completed Mission 4 ending. The synthetic video fixture is not included in the delivery.

Seven real 1280×720 viewport captures are under `artifacts/m04`; A0 inspected the theatre, paired jump, placeholder and congratulations. Actual graphics hardware was Intel ADL GT2/Mesa 23.2.1 using OpenGL Compatibility. No fresh NVIDIA or frame-rate result is claimed. Normalized logs, capture hashes, configuration hash and procedure counts are in `docs/evidence/2026-12-13/m04`.

The source ZIP and engine-run PCK are refreshed locally. Generic figures await the user's three reference photos; the final video remains an explicit placeholder configured through `m04_finale.json`. Matching standalone export templates and Windows runtime validation remain unavailable. No critical gameplay blocker is known for this final mission. No publishing or remote writes occurred. Reproduction and content integration points are in `MISSION_04_IMPLEMENTATION.md`.

## Mission 3 — accepted 12 December 2026

Implemented the user's lab mission after checkpoint d1db1d0 on codex/graphics-overhaul. The Politecnico shirt image opens the lab and the boss-with-robot image follows its exit. Both supplied PNGs match their originals byte for byte. The nearby robot starts the three-question minigame. Every listed option advances, with the supplied equation and word-count placeholders retained in m03_quiz.json.

The original robot meshes use the light housing, face display, articulated dark joints and ribbed body from the local video reference. An original circular equipment interface precedes a staged pulse at the second robot. Natural completion and skip both unlock the follower once. Player control resumes for the walk to the lab exit. The robot respawns and follows in the temporary graduation space, including after a checkpoint restart.

Actual parallel work covered the lab, robot and panel in exclusive paths. A0 completed integration and validation after interrupted agent runs. Final verification passed with process exit0 and zero failures:29 Mission3 headless assertions,34 graphical assertions,8 companion physics checks,125 Mission1 regression assertions and145 Mission2 regression assertions. All nine answer positions are covered through three full quiz runs. Follower tests include wall/corner routing, stop, pause, supported catch-up, disabled state and teardown. The lab floor/clearance checks also passed. The exported PCK ran from /tmp and passed20 checks covering Mission2 through Mission3 and the next-space follower.

Ten actual1280×720 PNG captures are saved under artifacts/m03. A0 inspected the questions, robot view, selector, pulse and following. The final graduation HUD capture was refreshed after correcting its objective setup. This session used Intel ADL GT2/Mesa23.2.1/OpenGL Compatibility. The host NVIDIA driver is unavailable. No new frame-rate claim is made. Evidence and normalized logs are in docs/evidence/2026-12-12/m03.

The source ZIP and engine-run PCK are updated locally. The two thesis placeholders, stylized models, temporary Mission4 and standalone-template/Windows validation limits are recorded in MISSION_03_IMPLEMENTATION. The user's existing project.godot remains byte-for-byte unchanged, SHA256832fe994f6097fefaf57a743bcea28bde5fc274baec0499aa2e96e519858be62, and is excluded from the implementation commit. All work stays local.

## Village snow and supplied character recordings — accepted 9 December 2026

Implemented the latest request after Mission2 checkpoint3a62926. Three actual parallel agents owned village weather, supplied-audio preparation/controller and typed road encounters; A0 reviewed and integrated UI/mission hooks, all GPU work, packaging and documentation. Exclusive scopes/contracts/handoffs are in AGENT_TASKS. User project.godot remains byte-for-byte unchanged (SHA256832fe994f6097fefaf57a743bcea28bde5fc274baec0499aa2e96e519858be62), excluded from this implementation commit. No remote writes or external audio transfer occurred.

The initial village has1400 falling flakes in one MultiMesh and five snow layers on ground, plaza, road and sidewalks, including clear wheel tracks and building masks. It adds no collision/traction changes and is removed when entering the Milan connector. The actual three supplied recordings now provide recurring miao during normal exploration/driving, alternating miao/yuppi for each genuinely bypassed exam or ball hit, and repeated meows for each pedestrian impact. Mission2 uses yuppi for correct portraits and the repeated meow at WASTED's synchronized impact. Existing greeting/exam meow hooks also use the supplied miao. One pausable player and a32-event FIFO avoid overlap/lost nearby events; loading/menu/restart clears speech. Raw M4A originals remain unchanged outside Git; reproducible WAV derivatives, exact trims/gains/source+output hashes and authorization are in the new voice manifest. No invented/generated voice or external service.

Actual verification: clean unrestricted editor import (sandbox initially blocked editor IPC),25 focused headless assertions,34 native1080 NVIDIA graphical assertions,16 snow checks,23 road-event checks including real vehicle input/physics through all4 exams,26 real-clock voice playback/queue/pause checks,122 Mission1 headless regression assertions and145 Mission2 headless regression assertions. All pass, exit0; final logs have no script/resource errors or shutdown warnings. Genuine forward approach/bypass/full-tail clearance triggers exam audio once; reversal, disabled movement and short/long recovery teleports do not. The independently exported PCK passed8 checks from /tmp for imported recordings, snowfall/accumulation, event playback, portrait preservation and transition cleanup.

A0 inspected the actual snowy player and elevated-road viewports. Four real1920×1080 PNGs are under artifacts/winter_voice; before/after use the identical paused camera with weather hidden/visible. The elevated camera and signal-dispatch bridge checks are explicit QA fixtures; separate tests validate actual driving/impact detection. GPU: GTX1650 Max-Q4096MiB, driver580.196.07, Forward+/Vulkan, native1080, medium2×MSAA, scale1 and VSync. Snowy spawn180 presented frames/3.057532s measured58.87FPS, p9519.075ms/p9933.141ms. This is a short CPU/driver/compositor wall-time sample excluding PNG readback, not sustained-play or uncapped/GPU-timestamp evidence. Graphical playback drained all five closely queued event recordings.

Evidence is committed under docs/evidence/2026-12-09/winter_voice. The source ZIP and engine-run PCK are refreshed; launch/preparation/test commands and limits are in WINTER_AND_VOICE. The earlier Mission02.mp4 remains the pre-revision recording. Snow is decorative, with no accumulation simulation or vehicle grip change; existing stylized models, pending M03/M04 content and missing standalone export-template/Windows validation remain separate. No known blocker remains for the requested snow/audio revision.

## Mission 2 — accepted 9 December 2026

Implemented the full request preserved in MISSION_02_BRIEF.md on codex/graphics-overhaul, following Mission1 checkpoint794b015. Three actual parallel agents supplied logic, UI and the classroom/exam, then separate audio and QA assignments; A0 reviewed and integrated the shared flow, all target-GPU execution and packaging. Responsibilities, contracts and acceptance are recorded in AGENT_TASKS. No remote write or publishing occurred.

The normal flow now continues through the existing Politecnico entrance: interaction lock, fade, customized loading/preload, L'ULTIMO ESAME introduction, three independently shuffled questions, recruitment feedback, full WASTED/retry, gang presentation, a13s in-engine first-person exam, MISSION PASSED and a saved transition to the separate IL ROBOT lab entry. All12 supplied portrait files are integrated byte-for-byte, with explicit cropped-filename variations and the original sam1.jpeg; no replacement images or edits. The UI never exposes source filenames/correctness. The examination has red sleeves, hands and pen, fictional control-engineering papers, an adjacent recruited friend's completed work, progressive copying, a professor glance and original meows. Original synthesized success/failure/team/passed/ambience audio introduces no external dependency.

Verification on the final implementation:

| Actual procedure | Result |
| --- | --- |
| Editor import | Exit0, no parser/resource errors |
| Mission2 headless integration | 145 assertions,0 failures, exit0; all9 distractors, consecutive retries, input latches, pause/focus/restart, legacy/corrupt/new saves, natural13s and equivalent skip |
| Catalog/session | 433 checks,0 failures, exit0; seeded positions, correct answer in every slot and invalid/duplicate/missing/hash cases |
| First-person stage | 22 checks,0 failures, exit0; seated eye displacement0.081m;913 static source meshes merged into51 batches |
| Original audio | 48 checks,0 failures, exit0; PCM, non-clipping, playback, pause and teardown |
| Native/compact display layout | Both1920px/4-column and1280px/2-column cases passed with the existing stretched1280-unit canvas |
| Measured native1080 GTX1650 Mission2 run | 169 assertions,0 failures, exit0;111.67s wall time, natural exam13.011s |
| Fixed30 movie run | 169 assertions,0 failures, exit0;2478 recorded frames,82.6s; excluded from performance claims |
| Mission1 regression | 122 headless and134 graphical assertions,0 failures, exit0; unchanged50.017s/1024.1m driving requirement and all4 barriers avoided |
| Exported PCK outside repository | 16 checks,0 failures, exit0; only pack/engine/external harness, all12 texture remaps and completion/checkpoint/lab verified |
| Provenance/media integrity | All12 runtime portraits match their original Downloads files and manifest SHA/size; audio generator hash matches; all12 screenshots1920×1080; MP4 fully decodes without errors |

Measured hardware: NVIDIA GTX1650 Max-Q4096MiB, driver580.196.07, Forward+/Vulkan, native1920×1080, medium2×MSAA, scale1, VSync enabled. Recognition:91 presented frames/1.515138s, **60.06FPS**, p95/p9917.393/20.197ms. Natural exam:749 frames/12.351885s, **60.64FPS**, p95/p9917.397/18.842ms. These are short presented-frame wall-time distributions including CPU/driver/compositor; PNG readback pauses are excluded. They are not GPU timestamps, an uncapped maximum or a long-session guarantee. The fixed-step recording is separate from this measurement.

Evidence is committed under docs/evidence/2026-12-09/m02: original logs, independent measured/movie reports, screenshot/media/source hashes and verification.json. The12 final viewports are under artifacts/m02, including the requested introduction, question, correct answer, WASTED, gang, four first-person phases and passed screen. The final images were refreshed during the movie run; the separate report_graphical.json preserves the measured run. Entrance placement in QA is an explicit last-metres spawn fixture; actual interaction, feedback, exam and loading use production behavior. A0 visually inspected the real captures. The MP4 is a real engine recording with audio, not generated imagery.

Delivered local artifacts: artifacts/GrandThesisAuto-source.zip (updated runnable source, portraits, tools/provenance/docs; excludes raw references/caches/exports), exports/pack/GrandThesisAuto.pck (112,479,792bytes; successful export and independent runtime test), artifacts/m02/Mission02.mp4 (H.2641280×720/30fps, AAC stereo48kHz,82.6s,16,675,586bytes). Video resolution is the actual MovieMaker base resolution; native1080 screenshots are separate. Reproduction and launch commands are in README and MISSION_02_IMPLEMENTATION.

The pre-existing user project.godot remains byte-for-byte intact (SHA256832fe994f6097fefaf57a743bcea28bde5fc274baec0499aa2e96e519858be62), excluded from the implementation commit. The source archive includes the current working configuration so it runs with the verified settings.

No critical runtime blocker is known for Mission2. Remaining limitations: stylized generic student/lecturer bodies; an original inspired classroom rather than surveyed Politecnico geometry; Mission3 entry only, with quiz/robot/companion intentionally deferred; Mission4 brief outstanding. Matching standalone export templates and actual Windows runtime validation remain unavailable. This milestone delivers runnable source and an engine-run PCK, not a claimed Windows executable or a finished whole game.

## Mission 1 user corrections — accepted 8 December 2026

Implemented the current user's requested revision on codex/graphics-overhaul. The three independent character/village/road agents and focused QA agent handed over their exclusive files; A0 reviewed, integrated and performed all target-GPU runs serially. The user's pre-existing editor changes in game/project.godot were preserved byte-for-byte (SHA256 832fe994f6097fefaf57a743bcea28bde5fc274baec0499aa2e96e519858be62) and remain outside the implementation commit.

Delivered: corrected outward parent wave (minimum measured sleeve/torso separation 2.13cm); racket shirt for Padre; longer curls and wrapped blanket for Madre; curls on all procedural roles; separate Padre/Madre labels. Removed the fountain and replaced the shop with a recognizable church beside the bell tower; added a jagged, explicitly stylized Resegone with its name. The theft now visibly pulls the driver through the open door, moves around him, shoves him down, then enters; natural finish/skip preserve the same final pose and controls.

The compressed road now has four alternating solid exam obstacles with safe bypass lanes, four crossing pedestrians with once-only swept impacts/knockdowns and short red particle bursts, and six rolling tennis/volleyball balls that launch under real rigid-body impulses when hit. R recovers into a clear lane without advancing progress. Exam names remain ESAME 01–04 in game/data/content/m01_road_events.json, as explicitly requested.

The two supplied illustrations are local runtime assets with separate user-provided provenance/hash records, not CC0 acquisitions or instructions. Wimbledon precedes the first village scene; the villa precedes Piazza. Each defaults to ten unpaused seconds, supports the normal 0.7s hold skip, and can be paused/restarted/cancelled without stale callbacks. Focused timing measurements are saved with their actual values (~10.07s headless / ~10.2s rendered including load/frame boundaries).

Actual verification of the final code: clean editor import, **122 general headless assertions**, **68 focused revision assertions**, **52 PBR assertions**, all source/GLB/illustration hashes, and whitespace checks pass. Focused native1080 GPU detail captures passed **92 assertions**, producing 12 actual images; impacts and camera placements are clearly identified as deterministic QA fixtures. The final complete keyboard playthrough passed **134 assertions / 0 failures / process exit0 / 140.67s wall time**, with a normal 50.017s progression and 1024.1m. Actual key steering avoided all four barriers. It includes menus, the two natural transitions, movement/interactions, skip/pause/recovery/restart, Continue and arrival at Piazza.

GPU: NVIDIA GTX1650 Max-Q 4096MiB, driver580.196.07, Forward+, native1920×1080, medium/native3Dscale1, 2×MSAA, VSync enabled. Final continuous driving sample: **2790 presented frames / 46.485234s / 60.019 FPS**, p95 **18.504ms**, p99 **20.914ms**. This is measured gameplay, not the earlier uncapped stationary benchmark or an implied hardware ceiling. The 6 December host NVIDIA mismatch is resolved in this session. The final graphical log has no script/resource errors or shutdown diagnostics. Runners now use process-clock durations for hold-skip checks and the game's normal scene/material cleanup on exit.

Evidence is committed under docs/evidence/2026-12-08. Real screenshots are artifacts/revision_m01 (details/fixtures) and artifacts/screenshots (full playthrough). The latest church pediment fix is visible in artifacts/screenshots/04_village.png; the focused landmark image precedes that final thin-facade correction. No generated mockups are substituted for game captures. Earlier intermediate graphical attempts remain in ignored logs; only final clean results are acceptance evidence.

Packaging: the updated PCK exported successfully, then ran headlessly from /tmp with only the pack, matching engine and an external verification harness. All ten checks passed: both packed illustrations, village/church, theft outcome, exam JSON, pedestrian/ball construction and Piazza transition. The final source ZIP includes local assets, provenance, regeneration tools and tests, excluding caches/raw inputs/private references.

Remaining content: supplied difficult-exam names; the existing broader hero-model/geographic/M02–M04 work remains separate. These requested scene corrections have no known gameplay blocker. Standalone export templates/actual Windows validation are still unavailable; the included Godot source and engine-run PCK are the runnable delivery format. No publishing or remote writes occurred.

## Production asset integration — current checkpoint, 6 December 2026

Work is on `codex/graphics-overhaul`, preserving the playable `c884a50` milestone. Actual parallel agents authored acquisition, Blender and benchmark components; A0 took over external-command execution/integration when agent approvals and usage limits prevented further runs. No remote writes or publishing occurred.

Implemented: identified/cached official Poly Haven + ambientCG API acquisition, pinned 11-asset selection, per-file provenance/license/size/hash verification, eight generated StandardMaterial3D sets, OpenGL normals, metal/AO channels, metric UV/tangent geometry, compressed/mipmapped textures, 2K/1K/512 budgets, CPU Blender color/opacity baking and 60k/12k tree LODs, 630-triangle bench variants, local HDRI, material/spatial batching, graphics presets and dedicated-NVIDIA launcher. Existing player/vehicle mission logic and collision/marker contracts are retained. The source archive includes runtime assets and manifests, while raw inputs/caches remain ignored.

Real NVIDIA screenshots and timing evidence were captured on **29 November**: native1080p Forward+ **189.1/243.7/267.2 FPS** for spawn/asphalt/facade and **224.5 FPS** for a ten-second camera orbit. The same original views measured **98.8/127.0/185.3/138.1 FPS** on GL. Memory, percentiles, draw calls, exact commands, renderer differences and limitations are in [ASSET_PIPELINE.md](ASSET_PIPELINE.md), plus actual `artifacts/visual_upgrade/{before,accepted}/` and `comparison.md/json`.

Current offline rechecks: **23 Python tests, 52 PBR assertions, 116 gameplay assertions**, GLB integrity and all five world contract checks pass. The complete offline asset-builder was executed successfully; repeating acquisition offline used zero requests and 70 cache hits. A fresh NVIDIA graphical replay is blocked by a host NVML driver/library mismatch (userspace580.196); this is distinct from the measured driver580.178.04 session. Compatibility rendering also has two small shutdown texture diagnostics. Forward+ is the default and its saved benchmark exits cleanly.

Before/after composites are real viewport images, not generated mockups: `artifacts/visual_upgrade/comparisons/{01_player_spawn,02_asphalt,03_facade,04_plaza_orbit}.png`, before left / after right. Final Intel gameplay replay and packaging status are recorded below. Character/car hero art, mature vegetation refinement and accurate terrain remain pending; no claim that the broader visual-production brief is finished.

Fresh graphical replay on **6 December**: **126 assertions / 0 assertion failures**, 119.29s wall time, all ten real screenshots updated, full 50.017s mission progress / 1027.1m. Actual renderer was **Intel ADL GT2 / Compatibility**, because the NVIDIA host driver is mismatched. Window/DPI scaling produced a measured **2880×1620 render target**; this must not be relabeled as the separate native1080p NVIDIA benchmark. The continuous driving segment measured 2793 presented frames over 46.55s, average60.0 FPS with vsync, p95 17.157ms / p99 17.470ms. These are Intel numbers, not a new NVIDIA result. The application still logged OpenGL shutdown texture diagnostics after the successful assertions; this is not a clean-renderer pass. Actual log is `artifacts/logs/production_graphical_intel.log`, driving data `artifacts/visual_upgrade/gameplay_drive.json`.

Packaging commands: `python3 tools/build/source_bundle.py` and `bash tools/build/pack.sh`. The source package includes CC0 runtime assets, provenance, regeneration tools and tests, and excludes HTTP caches/source Blends/private references. The PCK is launchable with the matching installed engine without repository files. Standalone Linux/Windows executables still require matching export templates; there was no automatic publishing or remote write.

## Historical playable-source gate — 28 November 2026

G0/G1 playable-source milestone accepted on 28 November 2026. Starting commit f7b1749; local integration branch `codex/mission-01-vertical-slice`. Initial repository contained only master spec and nine-byte README; working tree was clean. All 25,447 bytes of the specification were read before implementation. No remote writes or publishing were performed.

Environment: Linux x86_64 kernel 6.8.0-149-generic; Intel i7-1280P (20 logical CPUs); about 15GiB RAM. `/usr/local/bin/godot` reports `4.7.2.stable.official.ed1daf0bf`. Real graphical run used X11 display `:1`, OpenGL 4.6, Mesa 23.2.1 and Intel Mesa Graphics (ADL GT2). Driver discovery printed a failed nouveau probe before selecting the working Intel renderer; it did not prevent rendering. FFmpeg and Blender are installed; neither is needed for this primitive-art slice. Matching export templates are absent; standalone exports require 4.7.2.stable templates.

Missing inputs: all four expected personal references, role mapping, personal quiz, professor role and M04 story. Original labeled placeholders are authorized and do not block this gate.

Actual parallel subagents: A1 player, A2 world and A7 UI/cinematics launched after contract freeze. A1 then completed the separately assigned A4 vehicle/M01 responsibility; A8 created regression/capture/build tooling after a slot opened. Each task specified ownership, APIs, dependencies, evidence and acceptance. A0 reviewed source, integrated shared contracts, returned graphical defects to A2/A7, completed final QA and packaging. Agents shared the checkout with exclusive paths; only A0 manages Git.

## Delivered behavior

- Italian keyboard-operable menu, first-play instruction page, volume/camera sensitivity/window settings, pause/resume/checkpoint restart and Continue.
- Red cat-hoodie anonymous graduate; third-person WASD/arrows walking and sprint, Q/C orbit/F recenter, optional right-drag camera, wall-aware spring arm, contextual E/Enter and fall reset.
- Original Sant'Omobono valley blockout, anonymous waving parents and editable provisional subtitles; no personal reference content used.
- Deterministic passing/stopping stage car, unharmed fictional driver exit, player entry, control handoff, village departure and bounded manually driven fictional connector. Default journey accumulates 50s only at new forward progress; actual distance and arrival position also required. R recovers position/heading without losing progress.
- Skippable cinematics, visible Mission Passed banner, exactly-once completion, checkpoint save and separate walkable Piazza arrival scene. Lab preview and real M04 pending entry exist; companion state is serialized and M04 reserves a labeled proxy, not a finished follower.
- Persistent AGENTS/API contracts, editable people/title/dialogue/three-question fixture data, deterministic geographic manifest, private-reference policy, export presets and source/pack/build helpers.

## Verification evidence

| Procedure | Actual result |
| --- | --- |
| `godot --headless --path game --editor --import` | Exit 0, no parser/resource errors on unrestricted local check. Sandbox initially blocked the editor IPC socket; approved local run resolved it. Writable isolated XDG state avoids sandbox user-dir errors. |
| `GTA_LOCAL_STATE_DIR=/tmp/gta-finalcheck bash tools/qa/check.sh` | **116 assertions, 0 failures, exit 0**, 14.85s wall time, no runtime errors or exit warnings. Fixed 60 FPS advances simulation quickly; not a performance benchmark. |
| Production default journey in headless suite | 50.017s of forward progress, 1033.2m. Actual key events/physics, no dev-fast switch. |
| `GTA_LOCAL_STATE_DIR=/tmp/gta-capture bash tools/qa/capture.sh` | **126 assertions, 0 failures, exit 0**, 104.51s wall time, ten actual rendered PNGs and metrics JSON. Full default journey: 50.017s progress / 1026.2m. |
| `godot --headless --path game --script res://world/world_contract_test.gd` | Five worlds loaded; marker floors, village route every 5m and connector floor/guardrails every 25m: **0 failures**, exit 0. |
| Isolated agent checks | A1 10 controller checks; A4 13 transition/recovery edge checks, both exit 0. Integrated checks above are the reproducible handoff evidence. |
| Geography/source tools | Manifest regeneration, Python compilation, shell syntax and source ZIP integrity pass. |
| PCK export and independent launch | `--export-pack Linux` succeeds without templates. Pack launches from `/tmp` using `godot --main-pack ...`, with no source-project path or reference files. |
| Desktop export helper | **Exit 2 as expected:** matching Linux/Windows templates absent. No Windows executable or Windows runtime test is claimed. PowerShell is unavailable on this Linux host. |

Smoke coverage includes both keyboard layouts, actual movement/sprint/camera collision, interaction with E and Enter, disabled control, falls, correct checkpoint reload and malformed payload rejection without partial mutation, safe cinematic hold/skip/cancel, UI focus and visible bounds, car entry, pause/restart during a cinematic, driving/steering/brake/reverse, reverse anti-farming, guardrail collision, R recovery, repeat-safe completion, Continue, independent world loads and honest future-mission/companion reservation state. Portrait/quiz gameplay and actual companion following are not implemented or claimed tested.

## Visual acceptance and performance limits

A0 inspected all ten real screenshots. The first render exposed overexposed lighting and off-screen HUD offsets, which headless physics had missed. These were fixed with lower linear lighting, explicit anchor-relative offsets and dark navigation/driving backings. Seven screen-bounds/direction regressions were added. An interrupted intermediate graphical attempt was superseded by the complete corrected 126/0 run.

At 1280×720 the final 120-presented-frame samples were: menu 60.0 FPS, instructions 60.0, settings 60.0, village 59.9, pause 60.1, road 60.0 and Piazza 60.0. These are short stable-view samples near display sync, not sustained-driving benchmarks or claims for other hardware/1080p. Final measurements are in `artifacts/screenshots/metrics.json`; actual logs in `artifacts/logs/{smoke,graphical,export_pack}.log`.

Screenshots: `01_menu`, `02_instructions`, `03_settings`, `04_village`, `05_greeting`, `06_car_entry`, `07_pause`, `08_road`, `09_mission_passed`, `10_piazza` under `artifacts/screenshots/`. All are real game viewport captures, not mockups.

## Artifacts and remaining work

Run `godot --path game`; full Linux/Windows commands are in README. `python3 tools/build/source_bundle.py` writes `artifacts/GrandThesisAuto-source.zip` with the runnable source, docs and tools, excluding raw references/caches/exports. `bash tools/build/pack.sh` writes `exports/pack/GrandThesisAuto.pck` plus launch and attribution notes. Both are ignored by Git. Standalone executable packaging, actual Windows validation and Web export remain pending.

All current art and geographic layouts are original synthetic blockouts; the optional cached OSM query helper is not a completed geographic importer, and no OSM extraction or exact-façade accuracy is claimed. No blocking gameplay defect remains known at this gate. Personal references/consent/mapping, personal questions, professor role and Mission 4 brief are outstanding. Missions 2–4, real companion mechanics, final artwork, release-quality offline executable testing and the trailer are future work. Detailed next assignments are in AGENT_TASKS; await visual feedback before detailed final assets.
