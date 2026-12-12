# Missione 3 — Il robot

Implemented on 12 December 2026 after checkpoint d1db1d0. The supplied Politecnico shirt illustration loads between the exam and the lab. Its ten-second loading screen supports the existing pause and hold-to-skip controls. A short mission banner asks the player to approach the closest robot.

The robotics room has an open corridor, two marked robot bays, work benches, diagnostic cabinets and an exit. E or Enter at the nearer robot opens the three-question quiz. The supplied Italian wording lives in `game/data/content/m03_quiz.json`. All three choices advance each question. The thesis equation and number stay as explicit placeholders. Arrows, WASD, Enter, number keys and mouse work with an input-release gate.

Completing the quiz starts a seven-second staged sequence. The robot activates, selects a pulse emitter through an original circular equipment interface, equips it and fires at the second robot. A short luminous beam, sparks and synthesized sounds accompany the shutdown. Holding Space applies the final state exactly once. The player regains movement and the surviving robot follows through the lab to the marked exit.

The exit displays the supplied boss-and-robot illustration and loads the temporary graduation space. The same robot model resumes following there. The saved companion flag and completed Mission 3 state survive checkpoint restart. Reopening the completed lab resumes the escort. Mid-quiz restart starts at the lab entry.

## Files and interfaces

- `game/missions/m03/` owns progression and the timed duel.
- `game/ui/m03/` owns the quiz and equipment scanner.
- `game/characters/robot/` owns the original articulated models, pose API and collision-aware following. The local user reference video informed the light shell, dark joints, display and ribbed body. A compact wheeled base provides locomotion.
- `game/world/lab/` owns laboratory geometry and explicit entry, robot, exit and companion markers.
- SceneRouter routes `lab` to Mission 3. The old lab preview scene also enters the implemented mission.
- M02 routes through the new Politecnico illustration. M04 restores the follower. Existing save version 1 fields store quiz progress, companion unlock and completed missions.

Raw robot footage stays outside the repository. The two runtime illustrations match the supplied PNG bytes and have source hashes in `assets_source/splash_manifest.json`. Personal data and production configuration remain editable through the existing content files.

## Launch and verification

From the repository root with the installed Godot 4.7.2 engine.

```bash
bash tools/godot.sh -- --dev-scene=lab
GTA_LOCAL_STATE_DIR=/tmp/gta-m03-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/m03_test.gd
GTA_LOCAL_STATE_DIR=/tmp/gta-robot-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/robot_follow_test.gd
```

For the locally available Intel renderer.

```bash
bash tools/godot.sh --rendering-method gl_compatibility --rendering-driver opengl3 -- --dev-scene=lab
```

Actual final checks pass with zero assertion failures: 29 Mission 3 integration assertions, 34 graphical assertions, 8 companion physics checks, 125 Mission 1 regression assertions and 145 Mission 2 regression assertions. All nine answer positions are covered through three full quiz runs. Follower checks include a wall/corner, stop, pause, supported catch-up, disabled state and teardown. The laboratory has additional floor, clearance and camera-sightline checks.

Ten actual 1280×720 screenshots are under `artifacts/m03/`. They include both loading illustrations, lab approach, all three questions, equipment scanner, pulse, companion and graduation. The final graduation HUD image was refreshed after correcting its objective setup. Graphical evidence uses Intel ADL GT2, Mesa 23.2.1, OpenGL Compatibility. The host NVIDIA driver is unavailable in this session. Frame-rate targets have no new measurement for this milestone.

The models and room use stylized original geometry. Mission 4 is the temporary final space. The two thesis placeholders remain pending user content. Standalone export templates and Windows runtime validation remain pending. Runnable source and an engine-run PCK are the current delivery formats.
