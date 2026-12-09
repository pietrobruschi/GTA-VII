# Mission 2 — L'ultimo esame

Current integration: 9 December 2026, codex/graphics-overhaul. The complete request is in MISSION_02_BRIEF.md. This implements Mission2 and the existing Mission3 lab entry only; no robot quiz/story was added.

## Play and direct testing

From the repository, with the installed Godot4.7.2 engine:

```bash
bash tools/run_nvidia.sh
bash tools/run_nvidia.sh -- --dev-scene=piazza
bash tools/run_nvidia.sh -- --dev-scene=classroom
```

In the normal flow, complete Mission1, walk to the marked university entrance and press E/Enter. The player stops, the scene fades and an existing supplied loading illustration appears while the twelve portraits preload. The classroom introduction then offers an explicit start button. Direct-scene flags are development-only.

Select with arrows/WASD and Enter, number keys1–4, or mouse. Those numbers always mean the current card position. Esc pauses and restores card focus on resume. Correct choices recruit one friend, animate feedback for1.25s and advance automatically. Wrong choices run a2.8s original WASTED presentation with red selection, shake, full-screen desaturation/vignette, synchronized bass/descending sound and a final fade. All recruitment resets; a new shuffled attempt starts at Gabri without walking back or replaying Mission1.

The gang presentation lasts2.6s. The13s first-person exam uses a fixed seated eye position with a small head lean, four timed phases, red sleeves/hands and pen, fictional control-engineering papers, an adjacent recruited friend's completed work, progressive writing, a supervising generic lecturer and original meow cues. Hold Space to skip while applying the same final state. MISSION PASSED lasts3.5s or accepts confirmation. Completion is idempotent and saves the gang/completion flag/lab checkpoint before fading into an existing loading illustration and the separated IL ROBOT entry.

## Assets and architecture

- `game/data/content/m02_gang.json`: explicit source filenames, asset IDs, hashes/sizes and exactly one correct item per question. Question order is Gabri/Mich/Sam. All twelve originals are included unchanged under game/assets/minigames/gang_recognition. The correct Gabri/Mich files are the already cropped PNGs, and Sam's correct file is the original JPEG; the other nine are PNGs. This format variation is explicit rather than converting or editing supplied images. No portrait placeholder remains.
- `game/missions/m02/gang_catalog.gd`, `gang_session.gd`: validation/preload, private RNG/Fisher–Yates per-question layouts, attempts, locked selection and recruitment. Correctness follows the underlying ID, never screen position. Filenames/IDs/correctness never become player-facing labels.
- `game/missions/m02/mission_02.gd`, `piazza_entry.gd`, `m02_resources.gd`: state machine, real entrance activation, resource warming and timing/routing. Core plaza wrapper path is preserved.
- `game/ui/m02/`: native responsive cards, slots, introduction/team presentation and cheap full-screen WASTED shader. Native1080 uses four cards in one row; compact windows use2×2. The layout also handles the existing1280-unit canvas stretched to a real1920px window. Images keep aspect ratio.
- `game/cinematics/m02/exam_stage.gd`: an original daylit3D classroom with textured rounded desks/chairs, board/diagrams, lectern, windows, props and the first-person sequence.913 static source meshes merge into51 material batches. Maximum measured head displacement0.081m. No external classroom asset or video service is required.
- `game/audio/m02/m02_audio.gd`: original22.05kHz PCM16 mono synthesis, quiet classroom loop and four cues, bounded players/master-bus volume, pause and safe stop. An explicitly assigned authorized_failure AudioStream supports a future authorized override. Provenance and reference measurements: assets_source/audio/m02_manifest.json. No GTA recordings or private voice messages were used.
- Shared changes: classroom route/checkpoint, optional validated completed_missions save-v1 extension, idempotent completion persistence, mission overlay/fade and pause focus. Old v1 saves remain valid. The user's existing project.godot changes were left byte-for-byte intact.

## Reproducible verification

```bash
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-check bash tools/qa/m02.sh headless
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-logic bash tools/godot.sh --headless --script "$PWD/tools/assets/test_m02_catalog.gd"
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-stage bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/exam_stage_test.gd
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-audio bash tools/godot.sh --headless --script "$PWD/tools/qa/test_m02_audio.gd"
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-layout bash tools/godot.sh --headless --script "$PWD/tools/qa/test_m02_display_layout.gd"
GTA_LOCAL_STATE_DIR=/tmp/gta-m02-gpu bash tools/run_nvidia.sh --rendering-method forward_plus --rendering-driver vulkan --script res://tests/m02_test.gd -- --m02-capture
```

Run these commands from the repository root; the external scripts use absolute paths and are included in the source archive. The headless integration suite covers all nine distractors across all question stages, repeated failures/input, mouse/keyboard, held Enter, responsive layout, pause/focus, restart, missing assets, legacy/corrupt/new saves, all-success/natural13s sequence, equivalent skip, once-only completion and lab transition. The separate433-check catalog/session suite also covers all four correct positions and malformed/duplicate/hash cases.

Actual checks:433 catalog/session,145 mission headless,22 stage and48 audio checks passed. The measured target-GPU run passed169 assertions with12 real1920×1080 captures. Mission1 regression passed122 headless and134 graphical assertions, including its unchanged50s driving requirement and the new live entrance at its destination. Detailed logs/reports are preserved in docs/evidence/2026-12-09/m02 after the integration gate.

Measured GTX1650 Max-Q4096MiB / driver580.196.07 / Forward+ / native1920×1080 / scale1 / medium2×MSAA / VSync: recognition91 presented frames over1.515s,60.06FPS, p95/p9917.393/20.197ms; natural examination749 presented frames over12.352s,60.64FPS, p95/p9917.397/18.842ms. PNG readback pauses are excluded. These are presented-frame samples including CPU/driver/compositor, not GPU timestamps, an uncapped maximum or a long-session guarantee. The natural exam clock measured13.011s.

## Visual evidence and limits

Actual screenshots are under artifacts/m02: introduction, Gabri question, recruitment, WASTED, gang, four first-person exam phases, passed and loading. The entrance's last-metres test spawn is an explicit QA fixture; interactions/attempts/cinematic use normal production behavior. Recordings use the same real engine, not generated visual mockups.

Movie mode is available through tools/qa/m02.sh movie or the NVIDIA launcher with --write-movie and --fixed-fps 30. It records an AVI plus sound at the project's base movie resolution1280×720; native1920 screenshots are captured separately. Its fixed-step timing is excluded from FPS claims. The delivered artifacts/m02/Mission02.mp4 is a real82.6s H.264/AAC recording at1280×720/30fps, validated by full decoding. Its run also passed169 assertions. Final package paths and validation are recorded in PROGRESS.

The exported PCK passed16 checks from /tmp with only the pack, matching engine and external tools/qa/test_m02_pack.gd harness. This covers portrait remaps, entrance/loading, all recruitments, exam skip/final paper, completion persistence, lab entry and checkpoint restoration. The PCK does not include test scripts or raw reference folders.

The classroom is an inspired original interior, not a surveyed Politecnico reconstruction. Generic student/lecturer bodies remain stylized; the requested papers/hands/framing carry the comic sequence. The whole game is not finished: Mission3 remains an entry interface and Mission4 is deferred. Matching standalone export templates and actual Windows runtime testing remain unavailable; the source and engine-run PCK are the runnable formats.
