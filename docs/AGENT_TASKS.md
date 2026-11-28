# Agent task board — integration gate G0/G1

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

## Next controlled batch (not launched)

Freeze this gate and obtain visual feedback before detailed final models. Missing personal inputs must still use labeled fixtures. A0 remains sole writer of scene routing/config and integrates the next scene IDs after acceptance.

| Agent / ownership | Dependencies and interface | Deliverable and acceptance | Verification evidence |
| --- | --- | --- | --- |
| A3 `game/characters/`, `assets_source/characters/` | Existing CharacterArt factory retained; CompanionController `follow(target)`, `stop()`; read GameState, never duplicate global state | Original articulated light/dark robot variants; idle/startup/arms/turning; companion avoids obstacles and safely catches up; reinstantiate at each world CompanionSpawn | Headless obstacle/catch-up/state tests and real robot/follow screenshots; no assumed video availability |
| A5 `game/missions/m02/`, `game/data/content/m02*` | Existing plaza Markers/Objective; parent friend data read-only; own portrait modal under mission; `completed(friend_ids)` signal; CinematicDirector for exam | Seeded 3 friends + 3 fictional decoys; keyboard selection/wrong/retry; gang reveal; first-person comic exam camera; exactly-once completion to lab | Correct/wrong/repeated selections, deterministic order, focus after modal/skip/restart, sequence M01->M02 |
| A6 `game/missions/m03/`, designated `quiz.json` content | Lab markers; A3 robot API before final integration; own quiz modal; three validated question records; shared CinematicDirector | Interactable door, exactly three correct answers with retry, startup, original selection overlay and cartoon robot duel, skip applies final state once, unlock companion and route to M04 stub | Wrong/correct/repeated answers, door states, skip at each stage, companion alive after scene load; never claim M04 story complete |
| A8 `game/tests/`, `tools/qa/`, `tools/build/` | Reviewed A3/A5/A6 interfaces; matching export templates supplied locally | Regress M01; independently test M02/M03 and full available sequence; Linux/Windows packaging and actual offline executable validation | Nonzero runners, logs/screenshots, real hardware measurements and exact template/export status; Windows run requires actual Windows environment |

Each assignment must still be sent as an actual task with explicit path ownership and handoff. Do not launch detailed asset work automatically in a later session without reviewing user visual direction. A0 implements any shared Interactable/SceneRouter/API changes and reconciles marker requirements with A2.
