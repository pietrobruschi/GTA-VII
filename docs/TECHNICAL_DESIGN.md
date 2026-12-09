# Technical design — contract v1

The stable API and path ownership live in `AGENTS.md`. Godot 4.7.2 and GDScript; the production revision uses Forward+ by default with a Compatibility fallback. No addons or runtime services. Original geometry and included CC0 assets keep the game reproducible offline. Main scene is a tiny bootstrap; autoloads own only persistent state, routing, mission status, UI and cinematic timing. Each mission owns its actors and an independently instanced world.

Scene flow: bootstrap/menu -> first-play instructions -> M01 wrapper + Sant'Omobono world -> walkable Piazza entrance -> M02 classroom/recognition/exam -> separated M03 lab entry. Robot gameplay and graduation remain pending. GameState persists versioned checkpoint data under user://. No transient car/animation references are serialized. Restart replays a safe mission boundary. Completion and cinematic finalization are guarded against repeats.

Player forward is -Z, Y is up; feet at node origin, metres throughout. World collision layer 1, player layer 2, vehicle layer 4. Cameras use collision exclusion for their owning body. Interaction resolves enabled Interactable nodes by range, and missions toggle interaction availability explicitly. Pause uses tree.paused with UI process mode ALWAYS. Save and configuration files are local only.

Shared checkout integration is intentional: exclusive path ownership, frozen contracts, lead-only shared configuration and review before verification. No concurrent shared-file edits and no subagent branch switches. Every delegation records dependencies, evidence and acceptance criteria in the task board.

The fictional connector is an independent 1.26km flat scene, instanced by M01 after crossing the village departure marker. It is deliberately longer than the 150–250m village/plaza scope to permit 45–60s of uninterrupted manual driving without hairpins or loading stalls. Markers and safety barriers bound it; the default 50s clock only accumulates at new forward progress. Speed is capped to reserve enough road for the configured duration. R returns the vehicle to its furthest safe progress point, without granting elapsed time or losing progress.

Graphical review found that Control.position assignments after anchor presets placed HUD elements off-screen. UI now sets explicit anchor-relative offsets; bounds regressions protect visible prompts, subtitles, banners, direction, driving panel and pause dialog. Compatibility lighting uses linear tone mapping and lower direct/ambient energy after actual render checks exposed clipping. These are verified implementation corrections, not assumptions inferred from headless physics.

## Mission 1 revision contracts — 8 December 2026

`CharacterArt` adds father/mother/pedestrian roles without changing foot origins or joint names. A shared outward-wave helper controls the right shoulder; curls use one MultiMesh per actor. Parent shirt/blanket details are procedural user-directed art.

`RoadEvents` is a child of the compressed road world, configured with the current car. Mission progression remains in Mission1. Static exam proxies are layer1; the car mask stays1. Pedestrian impacts and ball launches use a swept relative segment against the car footprint to avoid missed high-speed contacts. Balls then fly as real layer8/mask1 RigidBody3D objects. Each actor is hit once; blood uses capped 32-instance MultiMesh bursts with a 1.4s lifetime, no persistent timers or global actors. Scene removal frees all events. Safe recovery chooses an open bypass lane without advancing mission progress. Data is editable in m01_road_events.json.

`SceneRouter.go_to_with_splash` owns a deferred destination and request serial. CinematicDirector provides the normal 10s countdown/hold-skip/pause semantics; UI owns a full-aspect illustration overlay. Cancellation resets the overlay and invalidates pending callbacks, including completion-frame races. The two illustrations are local resources with separate user-provided provenance. No networking is introduced.

## Mission 2 contracts — 9 December 2026

The existing Piazza wrapper now uses m02/piazza_entry.gd and the public world Objective marker; world geometry and Mission1 arrival paths remain unchanged. Its Interactable disables movement and duplicates before a0.6s fade. The existing villa loading screen warms all twelve portrait textures through m02_resources.gd before the classroom route opens.

GangCatalog validates the explicit original-file manifest atomically and caches Texture2D resources, including exported texture remaps. GangSession owns a private RNG, per-question Fisher–Yates shuffle, ID-based correctness and attempt locks. GangPanel owns input/focus, cards, progress and effects; it emits selections without evaluating them. Root Mission2 alone owns1.25s correct,2.8s failure and2.6s gang timers, the13s examination,3.5s passed presentation, completion and routing. Failures reset only the current minigame attempt.

ExamStage owns original batched classroom geometry, seated-eye animation, sleeves/hands/pen, papers and two meow signals. No external cinematic video or physics simulation is required. Natural completion and skip call the same finalization, with a fully written paper. Mission-local M02Audio synthesizes original bounded PCM cues/ambience and stops on teardown. The full-screen failure shader affects the classroom and cards; WASTED text draws above it.

The persistent UI layer30 covers the mission layer20 with pause/loading/fade. A weak reference restores mission focus after pause; only intentional pause freezes physics/timers/audio. Normal cinematic HUD suppresses stale navigation. GameState save version1 adds an optional validated completed_missions string array and classroom checkpoint while accepting older v1 payloads. Validation finishes before any state mutation. M02 completion records the recruited IDs and lab checkpoint exactly once, then the existing Wimbledon illustration leads to m03_pending. Mission3 story remains outside this implementation.

The user's pre-existing project.godot editor changes remain byte-for-byte unchanged and outside the implementation commit. Detailed reproduction, test scope and limitations are in MISSION_02_IMPLEMENTATION.md.
