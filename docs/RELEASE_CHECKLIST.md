# Release and acceptance gates

## Standalone v1.0.0 (distribution)

- [x] Matching Godot 4.7.2 official Linux/Windows release templates; embedded-PCK x86_64 exports.
- [x] Linux and Windows ZIPs generated with Italian README, rights notices and SHA-256 sums; ZIP CRC and extracted executable hashes pass.
- [x] Exact extracted Linux shipping executable starts outside the repository with isolated user data; headless 120-frame smoke exits zero.
- [x] Exact extracted Linux shipping executable renders the menu, instructions and Wimbledon splash on GTX 1650 Max-Q Forward+/Vulkan with external X11 keyboard input; process exits zero.
- [x] Separate official release-template Linux QA export completes all four missions, minigames, natural film, checkpoint/Continue and packed resource probes (61/0).
- [x] Exact Linux/Windows shipping PCKs contain identical 317 files; QA/test code absent from both.
- [ ] Native Windows execution and full playthrough on a Windows PC; currently only PE/PCK static inspection on Linux.
- [ ] Explicit owner authorization and rights clearance before any public upload or GitHub Release publication.

## Historical gameplay acceptance

- [x] Import: no parser/resource errors.
- [x] Smoke runner exits zero only if all assertions pass (122/0 latest Mission1 regression; wall-clock watchdog).
- [x] Keyboard menu -> instructions -> village -> greeting -> car -> controllable drive -> arrival -> Piazza.
- [x] Arrows and WASD, contextual E/Enter, sprint, keyboard camera.
- [x] Pause/resume, checkpoint restart, cinematic skip, repeated input and car recovery.
- [x] Floor, world barriers and collision camera visually inspected.
- [x] Checkpoint reload; corrupt/missing saves safe; no network/personal reference dependency.
- [x] Real rendered screenshots and actual test hardware/results recorded (134/0 latest Mission1 graphical regression; Mission2 below).
- [x] Desktop templates match exact engine; Linux shipping export runs offline outside repository. Windows export is generated but awaits native Windows execution.
- [x] Include attribution/control README; no raw references or generated caches in source package. Audit full engine third-party licenses when distributing standalone executables.
- [x] M02 portrait/exam implemented and tested from the existing entrance through the laboratory transition.
- [x] M03 quiz, staged duel and persistent companion implemented and tested through the next scene.
- [x] M04 discussion brief implemented through the final runner, supplied video and congratulations.
- [x] Integrate the supplied final personal content, remove development notices and record remaining platform/renderer limits.
- [ ] Trailer from stable game, 30–60s, reproducible local capture, private delivery (future gate).

Web is secondary after desktop validation. No first-gate trailer is required. Checklist results are recorded in PROGRESS rather than inferred from these tasks.

Production material gate:

- [x] Official identified/paced API acquisition, pinned selection and license/source manifest.
- [x] SHA/size checks, cache/offline reuse, ZIP CRC/traversal tests.
- [x] Eight PBR sets with physical UVs, OpenGL normals, correct scalar/map channels and compression/mipmaps.
- [x] CPU Blender preparation/baking, optimized GLBs and reduced-resolution distant LODs.
- [x] Real matched NVIDIA1080p before/after screenshots, frame-time/draw/geometry/memory reports.
- [x] Existing mission progression and controls pass fresh headless and graphical assertions.
- [x] Fresh NVIDIA full-playthrough replay after resolving host driver/library mismatch (8–9 December,134 assertions).
- [ ] Clean Compatibility shutdown (texture diagnostics currently reproduced).
- [ ] Final hero characters, car, geographic reconstruction and mature vegetation/art direction.

## Mission 1 corrections — 8 December 2026

- [x] Father's racket, mother's wrapped blanket/longer curls, all-role curls, separate parent labels and outward shoulder wave.
- [x] Shop/fountain replaced by requested church/open piazza; jagged named Resegone remains explicitly stylized.
- [x] Deterministic pull-out/shove theft, same final state on skip, no duplicate control handoff.
- [x] Four solid exam placeholders with open bypass lanes and collision-safe R recovery.
- [x] Crossing pedestrians: swept impact/knockdown, brief bounded red bursts, once-only impact.
- [x] Tennis/volleyball: readable procedural markings, rolling encounters and real impulse-driven flight.
- [x] Supplied Wimbledon then villa artwork: whole images, ten-second defaults, pause/hold-skip/cancel, no stale deferred scene loads.
- [x] Focused headless regressions and native1080 GTX1650 graphical detail captures.
- [x] Replace four exam placeholder labels with names explicitly supplied by the user; add the graded road after Analisi 1.

Latest actual full-playthrough/build evidence is recorded in PROGRESS. The original missing-template/Windows limitations remain independent of these scene corrections.

## Mission 2 — 9 December 2026

- [x] Existing university entrance interaction, movement lock, fade, customized loading screen and twelve-texture preload.
- [x] Twelve original supplied portraits integrated unchanged, explicit naming/format variations and SHA256 provenance.
- [x] Three four-card questions, per-question/per-attempt randomization, position-only labels, keyboard/mouse/number controls and held-input protection.
- [x] Correct/recruitment feedback; WASTED audiovisual effect, full retry/reset and unlimited attempts.
- [x] Gang presentation and a real13s first-person exam with hands, pen, fictional papers, recruited neighbor, copying and meows.
- [x] Natural/skip equivalence, MISSION PASSED, idempotent completion, save compatibility and transition to the separate IL ROBOT entry.
- [x] 145 headless and169 measured target-GPU assertions, plus433 catalog/session,22 stage and48 audio checks.
- [x] Mission1 regression122 headless/134 graphical assertions; no critical runtime errors in final logs.
- [x] Twelve native1920×1080 viewport screenshots and82.6s actual720p/30 H.264/AAC recording; full MP4 decode validated.
- [x] Updated PCK exported and independently exercised outside the repository:16 checks, zero failures.
- [ ] Standalone Linux/Windows executables and actual Windows runtime validation (matching export templates absent).

Latest source archive, measured frame-time distributions, scope limits and exact evidence paths are in PROGRESS and MISSION_02_IMPLEMENTATION.

## Snow and supplied voice — 9 December 2026

- [x] Village-only falling snow plus ground/road/sidewalk patches; no collisions or vehicle-traction changes.
- [x] Three supplied recordings integrated locally with verified source/output hashes and reproducible WAV processing.
- [x] Recurring miao, once-only passed-exam/ball celebrations, pedestrian repeated meow and correct/wrong portrait sounds.
- [x] Real forward-passage checks reject recovery/reverse rewards; bounded one-voice queue preserves nearby events.
- [x] Pause/resume, menu/loading/restart cleanup and both full headless mission regressions pass.
- [x] 34 target-GPU assertions and four actual1080p screenshots; independent PCK launch8/8.

Source/raw-asset and standalone-template limits remain documented in WINTER_AND_VOICE and PROGRESS.

## Mission 3 — 12 December 2026

- [x] Supplied Politecnico and boss-with-robot illustrations with local provenance.
- [x] Three supplied questions, every answer accepted, supplied equation and word count 25000.
- [x] Near-robot interaction, keyboard/mouse quiz, repeated-input lock and pause.
- [x] Original equipment selector, equipped pulse, robot shutdown and deterministic skip.
- [x] Companion follows around obstacles and persists into the temporary final space.
- [x] Final import, headless integration, earlier-mission regressions and real graphical captures.

## Mission 4 — final discussion

- [x] Tiered lecture theatre, commission and walkable cattedra approach with companion.
- [x] Original paired2D runner with three named human obstacles, three celebration items and pergamena.
- [x] Keyboard/mouse jumps, pause, collision failure, missed-object failure and direct retry.
- [x] Supplied local Theora video, original drumroll, two-second visual/audio fades, congratulations and runner replay.
- [x] Completed-game save/Continue and safe scene teardown.
- [x] Real graphical captures and independent exported-pack progression checks.
- [x] Replace generic obstacle faces with the assigned photos and reproduce the mother's supplied outfit.
- [x] Integrate the supplied final video; verify the complete clip and natural/pause/skip behavior.
- [x] Remove development disclaimers from player-facing screens; retain provenance and technical limits in project docs.
