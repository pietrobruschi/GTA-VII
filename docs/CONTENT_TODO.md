# Content integration checklist

No original personal photo/video references are in this checkout. The two splash illustrations explicitly supplied on 8 December are included as approved game artwork; hashes and intended private use are recorded in `assets_source/splash_manifest.json`. Father/mother details follow the user's directions without inferring facial identities. Gameplay work proceeds with original anonymous geometry and explicitly provisional dialogue. `game/data/content/people.json`, `project.json`, and `quiz.json` separate content from mechanics. Quiz contains exactly three labeled generic placeholders; M03 is not implemented in this milestone. Mission2 now integrates the twelve explicitly supplied Gabri/Mich/Sam portraits unchanged; its classroom lecturer/students remain generic, without invented personal identities.

- [ ] Confirm protagonist name/nickname and exact photo role mapping; no automatic face identification.
- [ ] Confirm parents and friends, distribution consent, and three friend portrait IDs plus fictional decoys.
- [ ] Transfer approved references privately to `references/private/`; raw files stay ignored. Only approved game-ready derivatives may ship.
- [ ] Supply exactly three university-life questions, options and correct answer IDs; replace every placeholder.
- [ ] Specify professor's role and approve any appearance/dialogue. Current version has none.
- [ ] Supply village/plaza facade and laboratory references; current locations are unverified fictionalized blockouts.
- [ ] Supply the four difficult exam names for `game/data/content/m01_road_events.json`; current labels are ESAME 01–04, never invented biographical facts.
- [ ] Confirm car preference, title, dialogue and final credit wording.
- [ ] Define Mission 4; implement via m04 scene and `GameState.companion_unlocked`, with entry and companion spawn markers. Preserve earlier mission interfaces.
- [ ] Review visual direction before detailed final models.
- [ ] Audit release for placeholder labels, missing consent, personal metadata and private source files.

Mission2 portrait mapping is complete in m02_gang.json (11 PNG + unchanged Sam JPEG). Review final character/room art separately; no portrait replacement is pending for this mission.
