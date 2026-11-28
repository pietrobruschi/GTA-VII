# Grand Thesis Auto — Graduation Edition
## Codex master prompt / project implementation specification

You are the lead game developer, technical director, and multi-agent coordinator for a small, personalized 3D graduation parody game. Implement the game in the current private GitHub repository. Do not stop at a proposal: create the project, runnable scenes, source assets, tests, and reproducible export instructions. Start by delivering a playable vertical slice, then implement the remaining missions in controlled increments.

The game is a private graduation gift for an Automation and Control Engineering graduate at Politecnico di Milano. It should evoke the upbeat, cinematic, humorous atmosphere of GTA-style games without copying proprietary assets, branding, soundtrack, maps, code, or UI artwork. Use original art and a fictional parody identity. The provisional title is **Grand Thesis Auto — Graduation Edition**; make it configurable. The deadline is **15 December 2026**. The project date is 28 November 2026. All additional software, assets, and services must be free to use and require no paid APIs; prefer open-source tools and original or appropriately licensed free assets. Codex is the already available development environment. The game must work offline after installation. No external runtime services, accounts, telemetry, or cloud dependencies.

## 1. Scope and technical constraints

- Use a stable Godot 4.x release, GDScript, and the Compatibility renderer. Record the exact engine version and export-template requirements in the README. Use Blender (headless Python scripts where useful), glTF/GLB, FFmpeg and/or local audio tools only where needed. Keep dependencies minimal and pin them. Prefer procedural primitives and original meshes over costly asset pipelines. Do not use proprietary game assets, unlicensed music, or paid generators.
- Desktop Windows/Linux is the primary target; browser WebGL 2 is a secondary, best-effort deliverable after the desktop game is reliable. Aim for 30 FPS or better on a modest desktop, and record actual test hardware and measurements rather than claiming unmeasured performance. No need for multiplayer, full open world, real-time combat, realistic car physics, weather system, or complex traffic AI. Optimize for 8–15 minutes of play (subject to Mission 4), 1080p target with scalable settings, and small scene sizes.
- Third-person camera with collision handling, walking, sprinting, and contextual interaction. Arrow keys and WASD are both supported; keyboard-only play is mandatory. E/Enter interaction, Esc pause, optional mouse camera, clear focus navigation. In vehicles, forward/back and steering on the same directional keys. Show contextual prompts. Include restart/checkpoint and cutscene skip (hold or confirm to prevent accidental skip).
- The world is a set of small, independently loaded scenes. Make transitions seamless narratively, not geographically. Keep loading and collision behavior reliable. Preserve progress and the robot companion across scene loads; a local checkpoint save is desirable, not a blocking dependency if it becomes unstable.
- The tone is light, colorful, humorous and non-dark. Use warm cinematic lighting, saturated but coherent colors, strong silhouettes and legible original typography. No graphic violence. The vehicle theft and robot duel are fictional, brief, cartoonish game events, not realistic simulations. Do not add a combat or police system.

## 2. User-supplied reference material and outstanding inputs

The following files exist in the original conversation, but may not yet be accessible in this repository or Codex session. Check explicitly. Do not invent availability or silently assign identities.

| Original reference filename | Purpose |
| --- | --- |
| `photo_2026-11-28_15-24-25.jpg` | Group graduation photo; candidates for friends/protagonist, exact mapping to be confirmed |
| `photo_2026-11-28_15-24-15.jpg` | Group photo with parents and other people; role mapping to be confirmed |
| `image001.jpg` | Professor reference; narrative role not yet specified |
| `video_2026-11-28_15-24-07.mp4` | Robot reference; approximately 110 s; light head and torso, dark articulated arms and ribbed lower body, dark facial display with luminous eyes |

Protagonist: a young graduate with a red hoodie with an original cat illustration. His signature sound is a meow. Do not assign a face from the group photos until the user specifies which person he is. Parents, friends, and professor should be stylized, recognizable fictional avatars where authorized. The professor's role is not yet defined; do not invent defamatory or embarrassing behavior for recognizable real people. Decoys in the friend minigame must be fictional generated/procedural portraits or consenting references, not random scraped real faces. No face recognition algorithms; the player visually identifies friends. Do not clone voices. Use an original or licensed meow, and avoid identifying people by automated face analysis.

Keep raw photos and videos in `references/private/` (gitignored by default), with an example manifest and role IDs in version control. Do not transmit them to third-party services. If using a cloud Codex environment, explicitly request a permitted private transfer mechanism or the user's decision to commit selected, consented reference assets to the private repository; private references on a local machine are not automatically accessible in a cloud session. Never publish or make the repository public. Distinguish references from game-ready assets and ensure the final build contains only materials authorized for distribution to the gift recipient. If any reference is missing, use visibly labeled placeholders and continue implementing gameplay.

Maintain `docs/CONTENT_TODO.md` and `game/data/content/` with editable data for:
- protagonist identity, name/nickname, role-to-photo mapping for parents and friends;
- friend list, correct portraits, fictional decoys, and gang member names;
- exactly three quiz questions, each with answer options and one correct option;
- professor's role, dialogue, and optional examination appearance;
- additional location photos, laboratory details, car preference, title and Mission 4 brief.

Do not block technical work on these inputs. Use clearly marked provisional dialogue, quiz and portraits; no fabricated biographical facts in a release build.

## 3. Geographic design

Use WGS84 coordinates as anchors, not as instructions to retrieve copyrighted Street View imagery:

| Scene | Coordinates | Initial scope (adjust after visual inspection) |
| --- | --- | --- |
| Sant'Omobono Terme | 45.816235, 9.519984 | Approx. 150–250 m playable area |
| Politecnico di Milano, Piazza Leonardo da Vinci | 45.478115, 9.226888 | Approx. 150–250 m playable area including approach and entrance |
| Road to Milan | fictional compressed connector | 45–60 seconds of driving/animation, no actual intercity map |
| Research laboratory | interior, location to be supplied | corridor, door, room with two robots |

Use OpenStreetMap extracts, e.g. Overpass (small cached query; respect usage limits) for roads and footprints where data is available. Record exact extraction bounds, coordinate transform, data source, attribution (© OpenStreetMap contributors), and ODbL obligations in `docs/ASSET_LICENSES.md` and credits. Convert to local metric coordinates, simplify geometry, add collision proxies and hand-authored landmarks. Provide a deterministic local import or regeneration script and a fallback blockout if the network is unavailable. Use user-supplied or appropriately licensed photographs for façade references; do not scrape or extract Google Street View imagery, tiles, or textures or derive assets from them in violation of terms. Request additional photos if needed. No claim of accurate topography or exact façades unless verified. Give the village a distinctive valley/hills silhouette if supported by references; Piazza Leo should emphasize recognizable university entrances, façades, and plaza layout. Establish a distinct readable layout and visual landmark for each scene. The lab can be fictionalized based on the robot video; actual lab layout is unconfirmed.

## 4. Player-facing flow and mission specifications

### Main menu and instruction screen

Start with an original title screen, Play, Instructions, Settings and Quit (desktop). Before first gameplay show movement, interaction, vehicle controls, quiz/portrait selection, pause and skip. All screens are in Italian, with original GTA-inspired English mission completion labels if desired. Include HUD: current objective, directional marker or simple minimap, interaction prompts and mission completion banner. A simple navigation arrow is acceptable in the MVP. Use text + icon, not color alone. No mandatory mouse or external controller.

### Mission 1 — La Partenza

Scene: Sant'Omobono Terme. Spawn player facing parents NPCs, who greet him before departure. Use editable subtitles and simple wave/idle animations; no unconfirmed personal dialogue in final. Display mission title and objective: obtain a car and leave for Milan. A single scripted passing NPC car stops or moves slowly at a safe scripted trigger; E initiates a short stylized vehicle-taking sequence (driver exits unharmed, player enters), then control switches to a simple arcade car with chase camera. The encounter must be deterministic and replayable, with a reset if the car is inaccessible. No police or realistic theft mechanics. Drive along a bounded, compressed road segment for roughly one minute total (default 45–60 seconds, configurable), incorporating a short cinematic arrival transition. The journey is not a real drive to Milan. Finish with mission-complete feedback and load Piazza Leo. Keep player agency during driving, with route markers and optional short cutscene. Acceptance: greeting → car interaction → controllable drive → transition can be completed without leaving the map or softlocking.

### Mission 2 — L'ultimo Esame

Scene: Politecnico di Milano, Piazza Leo. Spawn on the plaza, walk to the marked entrance. At the entrance launch a keyboard-operable portrait identification minigame. Mix actual friend portraits (after approval) with fictional decoys; shuffle with deterministic seed for tests. The objective is to identify all friends, gather the gang, and take the final exam. Configurable number of friends/decoys (default 3 friends + 3 decoys solely for placeholder build). Show selection feedback and allow retry without irreversible failure. Correctly selected friends become gathered NPCs or appear together in a short cutscene. Then play a brief first-person fictional exam scene: seated protagonist looks sideways at a friend's answer sheet and copies in a comic, exaggerated moment. This is a staged joke, not instructions for real academic misconduct. Use original unreadable/generic exam paper, no actual personal results. Implement a camera-animated scene instead of depending on generated video. Professor cameo optional and only after role approval. Acceptance: arrival → shuffled portrait selection → gang gathered → first-person sequence → mission passed → lab loads.

### Mission 3 — Il Robot

Scene: research lab. Player walks through corridor to an interactable door; it opens and reveals two robots, one disabled and one intact. The featured robot should resemble the supplied video through a stylized original mesh: light torso/head, dark two articulated arms, expressive display with glowing eyes, ribbed lower section. Create a rig or simple joint hierarchy for idle, arm motion, activation, turning and companion following. Make two variants visually distinguishable. Use a simple lower-body movement solution for the companion if locomotion is unclear in the reference; do not claim that it reproduces the real robot's mechanics.

Objective: repair/activate the evil little robot by answering exactly three multiple-choice questions about the graduate's university life. Questions/options/correct answer IDs live in an editable JSON or Resource file. Placeholder questions must be labeled as such. Wrong answers give humorous feedback and retry the same question (default, configurable). After the third correct answer, animate startup, then a short original GTA-inspired weapon-selection overlay and a cartoon, non-graphic robot-vs-robot duel: the evil robot selects a stylized fictional blaster, fires a brief visual/audio effect at the other robot, which deactivates with sparks and a comic shutdown. No player-controlled weapons, realistic firearms assets or combat system. Do not target any human character. Cutscene is deterministic, can be skipped while applying the final state exactly once. The activated robot then follows the player using simple waypoint/navigation or distance-based behavior; handle obstacles and catch-up safely. Store companion-unlocked state globally and reinstantiate companion in subsequent levels. Acceptance: door opens → three questions validated → activation → duel → robot follows → Mission 4 placeholder loads with robot present.

### Mission 4 — La Laurea (deferred content)

User will define this later. Create a real scene stub, a mission ID, entry spawn, companion spawn, debug restart, and a clean transition from Mission 3. Show a clearly labeled temporary ending/credits in development builds. Do not fabricate the final mission story or call the placeholder a completed final product. Add a content integration checklist so a later agent can implement it without changing Missions 1–3. Make the final trailer title/date and credits configurable.

## 5. Core architecture and ownership

Use a structure along these lines; adapt only with documented rationale. Keep `game/` as Godot project root (contains `project.godot`).

```text
AGENTS.md
README.md
.gitignore
docs/{GAME_DESIGN,TECHNICAL_DESIGN,AGENT_TASKS,CONTENT_TODO,PROGRESS,ASSET_LICENSES,RELEASE_CHECKLIST}.md
references/private/             # gitignored; do not commit raw personal inputs by default
game/
  project.godot
  core/                         # lead-owned contracts, state, scene flow
  player/                       # controller + camera
  world/{santomobono,piazza_leo,road,lab,graduation}/
  characters/{player,npcs,robot}/
  vehicles/
  missions/{m01,m02,m03,m04}/
  data/content/
  ui/
  audio/
  cinematics/
  tests/
assets_source/                  # Blender sources and regeneration scripts, non-private inputs
geodata/                        # open geographic datasets and attribution
tools/                          # bootstrap/import/build/capture/test helpers
```

Remove any accidental leading whitespace in directory names. Define stable interfaces before dispatch: `GameState` (mission ID, objective ID, checkpoint, friend IDs, quiz progress, companion unlocked), `SceneRouter` (spawn ID and scene transitions), `MissionManager` (start, objective update, completion, restart), `Interactable` (prompt + interact), `PlayerController` and `VehicleController` (control enable/disable), `CinematicDirector` (play/skip, completion signal), `CompanionController` (spawn/follow/stop), and UI signals. Use simple typed GDScript, signals, resources and data files. Avoid magic node paths and duplicate singleton state. Ensure input focus is restored after each menu/minigame/cutscene. Use idempotent mission completion, deterministic tests and explicit state transitions. Preserve resource UIDs and scene references when merging. Use consistent node names, units (1 unit = 1 m), axes, asset scales and naming conventions.

## 6. Multi-agent orchestration

The root agent acts as A0 Technical Lead. Use actual Codex subagents for independent work if the current environment permits them. Otherwise create isolated Git branches/worktrees or independent Codex tasks with explicit handoffs; if no parallel execution exists, execute roles sequentially and document the limitation. Do not claim agents were launched unless they were. Do not require the user to manually coordinate file conflicts.

| Agent | Exclusive write scope | Concrete deliverables |
| --- | --- | --- |
| A0 Lead | `game/core/`, root configuration, shared contracts, project-level docs | project skeleton, interface definitions, merge and integration, scope decisions |
| A1 Core gameplay | `game/player/` | third-person movement, keyboard controls, camera, interaction, collision/reset |
| A2 Environment | `game/world/`, `geodata/`, geography tooling | four navigable environments, map import, spawn/trigger placement and collision proxies |
| A3 Characters/assets | `game/characters/`, designated asset source paths | stylized protagonist and cat hoodie, parents/friend placeholders, NPCs, robot variants/animations, companion implementation |
| A4 Vehicle + Mission 1 | `game/vehicles/`, `game/missions/m01/` | scripted car, arcade drive, greeting/entry/exit mission progression |
| A5 Mission 2 | `game/missions/m02/`, its content files | portrait minigame, gang gathering, exam scene logic |
| A6 Mission 3 | `game/missions/m03/`, its content files | lab door, quiz, robot activation/duel and companion unlock |
| A7 UI/audio/cinematics | `game/ui/`, `game/audio/`, `game/cinematics/` | menus, HUD, subtitles, original meow and sound effects, camera sequences, trailer capture presets |
| A8 QA/release | `game/tests/`, build/test tooling, release notes | integration and regression tests, export verification, measured performance and release checklist |

A0 creates M04 stub and owns its integration until a new brief exists. Define content-file ownership and tooling subpaths in `AGENTS.md`. A7 owns reusable cinematic infrastructure and shot assets; A4/A5/A6 own triggers and mission logic. A3 owns companion mechanics; A6 owns its mission-level activation. A2 owns world geometry; mission agents use interfaces/markers, not competing edits to world scenes. Coordinate shared-file changes through A0. Worktree changes must be committed or transferred explicitly; A0 integrates reviewed changes on an integration branch, not by simultaneously editing shared files. Never force-push, delete user branches, expose secrets, or publish anything. If remote write access is unavailable, leave a local branch and report exact next commands. Use Git LFS for large approved assets only if available without extra costs; avoid bloating Git history with source videos or generated binaries. Keep `.godot/`, exports and caches ignored.

Each delegated task must specify objective, file ownership, allowed interfaces, dependencies, acceptance criteria, test command and expected evidence. Every agent returns changed files, commits, verification, blockers and assumptions. A0 reviews diffs and tests before merging. Parallelize only independent work; first freeze interface and scene contract, then run A1/A2/A3/A7 in parallel, then A4/A5/A6 against stable contracts or mocks; A8 verifies at each gate. In case of conflict, use the lead to reconcile rather than overwrite.

## 7. Milestones and scope control

These are target dates for planning, not guarantees; report real status. Implement in order and do not spend the first iteration on final assets.

| Target date (2026) | Gate | Exit criteria |
| --- | --- | --- |
| Nov 29–30 | G0 / G1 | Repository scaffold; engine verified; start menu; keyboard character, camera, interactions; blockout of village; basic car and one complete placeholder mission loop |
| Dec 1–3 | G2 | Mission 1 fully playable; basic Piazza Leo and lab scenes; agreed visual style and first recognizable landmark |
| Dec 4–6 | G3 | Mission 2 minigame and exam; Mission 3 quiz/activation/duel/companion; end-to-end progression using placeholders |
| Dec 7–9 | G4 | Approved portraits, questions and visual refinements; replace placeholders; receive and implement Mission 4 if brief available |
| Dec 10–12 | G5 | Feature freeze; desktop packaging; playtesting and bug fixes; short trailer capture from stable build |
| Dec 13–14 | G6 | Final release candidate, offline smoke test, trailer MP4, backup build; verify no unintended personal content |
| Dec 15 | Delivery | Tested playable build and trailer, or explicit list of any unresolved limitations |

P0: game launches offline, all available missions run, controls work, recognizable custom locations/characters, no softlocks. P1: stronger art, companion polish, original HUD, sound and trailer. P2: browser export, optional richer animation/traffic/minimap. If behind schedule, cut optional systems and reduce asset detail; preserve the missions and personal jokes. Do not silently drop requested mission content. If Mission 4 remains unspecified, report it as pending and maintain a usable temporary endpoint.

## 8. Testing, release, and trailer

- Provide exact README commands for Linux and Windows, engine installation and local start. Make bootstrap and test commands use the actual executable discovered (`godot` or `godot4`, or configured path). At minimum import the project headlessly, check for parser/resource errors, and run a GDScript smoke-test runner with nonzero exit on failure. Example (adapt after verifying): `godot --headless --path game --editor --import` and `godot --headless --path game --script res://tests/smoke_test.gd`. Do not claim successful execution if the runtime is absent. Add a normal graphical smoke-test procedure and capture actual gameplay screenshots from a running build when possible; headless tests alone do not verify appearance or keyboard UX.
- Test each mission independently and in sequence; correct/wrong quiz/portrait answers, repeated inputs, pause/resume, skip, checkpoint restart, entering vehicle, leaving map, companion across scene changes, missing reference assets, and end-to-end progression. Provide debug mission selection in dev builds only. Verify release build without repository files or network. A8 records evidence, logs, screenshots if available, test status, unresolved defects and real hardware used. No invented measurements.
- Target release artifacts: Windows zip (executable + required data), Linux zip/tar (executable + required data), optional Web folder and local serving instructions. Avoid public hosting by default. Include original licenses/attributions, control instructions and a simple launch README. Keep exports outside source control or attach to a private release only if explicitly authorized. If a browser export is unavailable, desktop takes priority.
- Trailer after feature freeze: original 30–60 s in-engine montage, 16:9, ideally 1080p/30 fps. Include village departure, car shot, Piazza Leo and gang, exam joke, robot reveal/duel/follow, final original title card. Avoid spoilers for Mission 4 unless user approves. Use deterministic camera paths and in-engine capture or Blender render, with FFmpeg assembly and original/appropriately licensed music and audio. No external video generation service required. Deliver MP4 (H.264/AAC where available) and a reproducible capture/render/assembly recipe; if actual video capture is impossible in current runtime, supply verified scene and exact local procedure, not a fictitious completed video. No need to generate trailer during first vertical slice.

## 9. First execution: do this now

1. Inspect repository, installed tools, network permissions, reference availability and Git state. Preserve any user files. Record environment blockers; do not pretend graphical tooling exists. If engine is missing, use authorized installation if possible; otherwise build project and scripts and explicitly mark runtime checks pending. Prefer local Linux Godot/Blender for graphical validation if cloud runtime cannot provide it.
2. Write `AGENTS.md`, `README.md`, design/technical docs, initial task board, content TODO, asset license register, progress and acceptance checklist. Include this specification in the repo if available; keep it separate from shorter persistent agent instructions.
3. Set up Godot project, scene contracts, input map, minimal menu and instructions, player/camera, and a small Sant'Omobono blockout. Add parents placeholders, basic car interaction and road transition to a Piazza Leo placeholder. Implement a playable Mission 1 vertical slice rather than isolated demo scripts.
4. Delegate independent implementation/review tasks under the ownership rules above. Run real import and test commands, integrate and fix issues, and capture screenshots or report why visual validation could not be done.
5. Report the first gate with runnable commands, branch/commit status, implemented features, tested behavior, screenshots/logs if available, unresolved content requests and next recommended task batch. Update `docs/PROGRESS.md`. Stop only at a tested integration checkpoint or a genuine blocker; do not ask for identities or questions before creating placeholder-based technical work. Do not automatically publish or claim the whole game is ready. Await user feedback on visual direction before investing in detailed final models; later sessions continue from the task board and milestones.

The project succeeds by being playable, personal, funny and recognizable, not by matching a commercial AAA title. Preserve the requested narrative beats, keep editable content external to mechanics, and prefer robust, reproducible implementation over speculative complexity.
