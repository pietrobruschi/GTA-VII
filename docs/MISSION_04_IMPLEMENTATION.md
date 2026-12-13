# Missione 4 — La discussione

The supplied final-mission brief now replaces the graduation placeholder. The protagonist and robot enter an original tiered lecture theatre, walk down the central aisle and reach the commission desk. Six seating levels contain48 desks/chairs. Three generic commission figures await at the front. A continuous central ramp supports the existing player and companion controllers.

The desk interaction opens an original2D runner. Graduate and robot run and jump together through an academic courtyard. The three generic human obstacles are labeled Relatore, Controrelatore and Madre. Corona, Bottiglia and Festoni appear along the same jump arcs. Clearing all three obstacles and collecting all three items lets the pair reach the pergamena.

The course lasts about24 seconds at normal speed. Space, Up, W or left click jumps. Contact with a figure or a missed collectible opens a retry button, which resets this course. Pause freezes movement and jump physics. Input gates prevent an opening key or repeated finish event from advancing the ending accidentally.

Reaching the pergamena completes Mission4 once and starts a six-second animated video placeholder. The graduate, robot, scroll and confetti remain visible until it finishes or the player skips. Congratulations follow. Menu and runner replay buttons remain keyboard and mouse operable. Completed progress persists under the existing save version1, and Continue returns to congratulations. A restart during the final video reopens that stage.

## Content and ownership

- `game/world/graduation/` owns the theatre, collision, batched static visuals and markers.
- `game/missions/m04/mission_04.gd` owns the desk, phase transitions and completed-game persistence.
- `game/missions/m04/thesis_runner.gd` owns course state, jump physics, collisions, pickups and retry.
- `game/ui/m04/runner_art.gd` holds the original drawings, including the three role-based people.
- `game/ui/m04/ending_panel.gd` holds video playback, placeholder animation and congratulations.
- `game/data/content/m04_finale.json` holds the future local video path and editable congratulations message.

The user will provide the three human reference images and final video later. Current artwork uses generic people and original code-native geometry/drawings. The video field is empty until a local supported clip is supplied. The panel supports Theora `.ogv` playback with preserved aspect ratio. Its playback path was checked with a local synthetic test clip.

The theatre, runner and ending were implemented through actual parallel tasks with exclusive file ownership. A0 integrated the handoffs, corrected a deferred-focus teardown race and a ribbon polygon, and verified the normal flow. The robot's clearance sweep now includes target elevation so it follows both downhill and uphill. Existing user project.godot edits are preserved outside the implementation commit.

## Run and verify

From the repository root with Godot4.7.2.

```bash
bash tools/godot.sh -- --dev-scene=graduation
GTA_LOCAL_STATE_DIR=/tmp/gta-m04-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/m04_test.gd
```

The locally checked graphical renderer is Intel ADL GT2/Mesa23.2.1/OpenGL Compatibility.

```bash
bash tools/godot.sh --rendering-method gl_compatibility --rendering-driver opengl3 -- --dev-scene=graduation
GTA_LOCAL_STATE_DIR=/tmp/gta-m04-capture bash tools/godot.sh --rendering-method gl_compatibility --rendering-driver opengl3 --script res://tests/m04_test.gd -- --m04-capture
```

Actual final procedure counts and export status are recorded in PROGRESS and docs/evidence/2026-12-13/m04. Screenshots under artifacts/m04 are real1280×720 viewports. No performance benchmark is claimed for this milestone. Generic figures and the video placeholder remain editable content awaiting the user files.
