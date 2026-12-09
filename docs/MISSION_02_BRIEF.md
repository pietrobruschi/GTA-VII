# MISSION 2 — THE LAST EXAM

## 1. General objective

Continue the development of the existing GTA-inspired graduation game.

The current implementation has reached the entrance of Politecnico di Milano. The next development milestone is the complete implementation of Mission 2, including its recognition minigame, failure and success sequences, first-person cinematic, and transition towards Mission 3.

Before implementing anything, inspect the current repository, existing architecture, AGENTS.md, mission management system, loading screens, audio resources, and visual conventions.

Preserve all existing functionality. Do not redesign or rebuild previously completed missions.

The mission must be polished, humorous, visually consistent with the GTA-inspired presentation of the existing game, and fully playable.

All player-facing text must be in Italian, except for iconic GTA-style messages such as WASTED and MISSION PASSED.

---

## 2. Mission activation

Mission 2 begins when the player reaches the entrance of Politecnico di Milano.

Implement the following sequence:

1. Detect the existing university entrance interaction or mission trigger.
2. Disable player movement and further interactions.
3. Fade out the current gameplay scene.
4. Display one of the existing customized loading screens.
5. Preload the minigame resources.
6. Transition into the university classroom.
7. Display the mission title.

Mission title:

**L'ULTIMO ESAME**

Mission subtitle:

**Raduna la gang**

Display the following introductory message:

> È arrivato il momento dell'ultimo esame. Ma prima devi radunare la gang. Riuscirai a riconoscere i tuoi compagni tra tutti questi impostori?

After the introductory message, allow the player to begin the minigame.

---

## 3. Visual environment

The minigame takes place inside a university classroom inspired by Politecnico di Milano.

The classroom is exclusively a visual background. Free movement and physical interaction with the environment are not required.

Use either:

- A high-quality static classroom background.
- A pre-rendered classroom image generated using Blender.
- A lightweight 3D classroom scene with a fixed camera.

Prefer the solution that provides the best visual quality without introducing unnecessary development complexity.

The classroom should include:

- University desks.
- Chairs and benches.
- A lecturer's desk.
- A blackboard or whiteboard.
- Large windows.
- Natural daylight.
- Academic objects and decorations.
- Subtle references to Automation and Control Engineering.

Optional background details include block diagrams, Bode plots, transfer functions, MATLAB code, and control engineering equations.

The classroom background should be slightly darkened or blurred during the recognition minigame to ensure that the selectable portraits remain visually dominant.

Avoid primitive geometry and generic low-poly aesthetics wherever possible.

---

## 4. Recognition minigame

### 4.1 General mechanics

The player must identify three friends:

- Gabri.
- Mich.
- Sam.

For each friend, the player is presented with four images.

Exactly one image is correct.

The remaining three images are distractors, representing altered versions of the same person or humorous fictional transformations.

The player must correctly identify all three friends to complete the minigame.

Only one friend is presented at a time.

The default question order is:

1. Gabri.
2. Mich.
3. Sam.

The order of the four images must be randomized independently for every question and every new attempt.

Never expose the original image filenames, numerical identifiers, or correct answer through the user interface.

### 4.2 Image assets

The user will provide twelve PNG images.

The expected naming convention is:

```text
gabri1.png
gabri2.png
gabri3.png
gabri4.png

mich1.png
mich2.png
mich3.png
mich4.png

sam1.png
sam2.png
sam3.png
sam4.png
```

The image with numerical suffix 1 is always the correct answer.

All images with numerical suffixes 2, 3, and 4 are incorrect answers.

Do not generate replacement images or modify the supplied images.

Inspect the actual asset filenames before integration. Support reasonable naming variations, such as capitalization, underscores, and hyphens, through an explicit asset manifest.

Suggested asset directory:

```text
assets/
└── minigames/
    └── gang_recognition/
        ├── gabri/
        ├── mich/
        └── sam/
```

Create a data-driven configuration for the minigame rather than hardcoding each question separately.

Example configuration:

```json
{
  "questions": [
    {
      "id": "gabri",
      "display_name": "Gabri",
      "correct_image": "gabri1.png",
      "incorrect_images": [
        "gabri2.png",
        "gabri3.png",
        "gabri4.png"
      ]
    },
    {
      "id": "mich",
      "display_name": "Mich",
      "correct_image": "mich1.png",
      "incorrect_images": [
        "mich2.png",
        "mich3.png",
        "mich4.png"
      ]
    },
    {
      "id": "sam",
      "display_name": "Sam",
      "correct_image": "sam1.png",
      "incorrect_images": [
        "sam2.png",
        "sam3.png",
        "sam4.png"
      ]
    }
  ]
}
```

Validate all required images at initialization.

If any asset is missing, report its exact filename. Temporary placeholders may be used for development only, but the mission must not be considered production-ready until all twelve original images have been integrated.

---

## 5. User interface

Design the minigame interface to resemble a polished GTA V character-selection or mission interface.

The interface must not resemble a generic educational quiz, web form, or PowerPoint presentation.

### Header

Display:

**RADUNA LA GANG**

Below the header, display the current question.

Examples:

- Qual è il vero Gabri?
- Qual è il vero Mich?
- Qual è il vero Sam?

### Progress indicator

Display a persistent progress counter:

**GANG: 0/3**

Update the counter after every correct answer.

Also display three small recruitment slots corresponding to the three friends.

Initially, each slot is represented by a dark silhouette or question mark.

When a friend is correctly identified, reveal their correct portrait in the corresponding slot.

### Answer selection

Display the four portraits as large selectable cards.

Prefer a single horizontal row of four images at 1920 × 1080, provided that facial features remain sufficiently visible.

Use a responsive 2 × 2 layout when required by the available screen resolution.

Every card must have:

- Consistent dimensions.
- Preserved image aspect ratio.
- A neutral border.
- A clearly visible selection indicator.
- A subtle hover or focus animation.
- A numerical label from 1 to 4, corresponding exclusively to its current screen position.

The numerical labels must not correspond to the original filenames.

Do not distort portraits to fit their containers.

### Controls

Support:

- Mouse selection.
- Left and right arrow keys.
- Up and down arrow keys when using a grid.
- Enter to confirm.
- Number keys 1–4 for direct selection.
- WASD navigation if consistent with the existing game controls.

Display the available controls at the bottom of the screen.

Prevent multiple simultaneous selections and repeated input during transitions.

---

## 6. Correct answer sequence

When the player selects the correct portrait:

1. Immediately lock further input.
2. Highlight the selected portrait with a green or gold border.
3. Slightly enlarge the selected portrait.
4. Dim the remaining portraits.
5. Play a short success sound.
6. Display a GTA-inspired recruitment notification.

Suggested messages:

**GABRI RECLUTATO**

**MICH RECLUTATO**

**SAM RECLUTATO**

Update the gang progress counter and recruitment slots.

After approximately 1–1.5 seconds, automatically advance to the next question.

Avoid unnecessary confirmation screens.

The transition between questions should be smooth and cinematic.

The selected portrait must be validated against its underlying asset identifier, not its randomized screen position.

---

## 7. Incorrect answer — WASTED sequence

Selecting any incorrect portrait immediately fails the current attempt.

Recreate the iconic GTA V WASTED presentation as closely as possible in terms of atmosphere, timing, typography, and audiovisual feedback, using original or appropriately licensed resources.

### Visual sequence

1. Immediately disable all player input.
2. Briefly highlight the incorrect selection in red.
3. Apply a rapid camera or screen shake.
4. Gradually desaturate the entire screen.
5. Transition towards grayscale.
6. Apply a dark vignette.
7. Introduce a subtle slow-motion impression through UI animation.
8. Display the iconic centered red text:

**WASTED**

The WASTED text must be large, bold, and clearly readable against the desaturated background.

Maintain the overlay for approximately 2–3 seconds.

Do not implement physical player death or graphic violence. This is simply a humorous failure state.

### Audio sequence

Play a GTA-inspired failure sound synchronized with the appearance of the WASTED text.

The sound should reproduce the general dramatic structure of the original effect:

- Deep cinematic impact.
- Low-frequency transient.
- Descending tonal effect.
- Short reverberation.

If the user supplies an authorized audio file, support its direct integration.

Otherwise, generate an original sound effect using procedural audio synthesis, Audacity-compatible processing, FFmpeg, or appropriately licensed audio assets.

Do not download or extract copyrighted audio directly from GTA V.

### Restart behavior

After the WASTED animation:

1. Fade out the failure overlay.
2. Reset the recruitment counter to zero.
3. Reset all recruitment slots.
4. Return to the first question.
5. Randomize all answer positions again.
6. Restore normal saturation and audio.
7. Re-enable player input.

There must be no need to replay Mission 1 or walk back to the university entrance.

Do not reveal the correct answer during the failure sequence.

Allow unlimited attempts.

---

## 8. Minigame completion

Once all three friends have been correctly identified:

1. Disable further answer selection.
2. Display all three correct portraits together.
3. Play a triumphant sound effect.
4. Animate the recruitment slots.
5. Display:

**GANG COMPLETA**

Followed by:

> La gang è al completo. È ora di affrontare l'ultimo esame.

The three correct portraits should appear together in a short GTA-inspired team presentation.

Use cinematic framing, subtle motion graphics, and the same visual identity adopted throughout the game.

After approximately 2–3 seconds, automatically transition into the examination cinematic.

---

## 9. Examination cinematic — First-person perspective

Implement a short humorous cinematic sequence showing the protagonist cheating during his last university examination.

Target duration: 10–15 seconds.

The entire sequence must be presented from the protagonist's first-person perspective.

The player does not directly control the camera during the cinematic.

### Shot 1 — The examination begins

Duration: approximately 3 seconds.

The protagonist is sitting at a university desk.

The camera represents his eyes.

Visible elements:

- The protagonist's hands.
- Red hoodie sleeves, consistent with the existing protagonist design.
- An examination paper.
- A pen.
- Other students seated nearby.
- A professor at the front of the classroom.

The examination paper should contain plausible Automation and Control Engineering questions.

Use generic fictional examination material.

Include equations, transfer functions, block diagrams, or stability analysis questions.

### Shot 2 — The protagonist is struggling

Duration: approximately 2–3 seconds.

The camera looks down at the examination paper.

The paper is mostly empty.

The protagonist briefly taps the pen on the desk.

Add subtle ambient classroom sounds.

Optionally play a short confused cat meow, consistent with the protagonist's established sound identity.

### Shot 3 — Looking at a friend

Duration: approximately 3–4 seconds.

The protagonist slowly turns his head towards a friend sitting at the adjacent desk.

The friend's examination paper contains numerous equations and completed answers.

The camera briefly focuses on the completed paper.

The selected friend should be one of the three recruited characters.

Use existing character assets where available.

If a complete rigged character is unavailable, use cinematic framing that emphasizes the friend's hands, desk, examination paper, and recognizable clothing.

Do not delay mission development because of missing character models.

### Shot 4 — Copying

Duration: approximately 3–4 seconds.

The protagonist quickly looks back at his own paper and begins writing.

Animate the pen and hand movements where feasible.

The previously empty paper becomes progressively filled with equations.

The protagonist briefly looks towards the professor to check whether he has been noticed.

The professor continues supervising the examination.

End the sequence with a short satisfied cat meow.

The tone should be lighthearted and comedic.

### Cinematic implementation

Prefer an in-engine cinematic using Godot, AnimationPlayer, Camera3D, and animated scene objects.

Alternatively, generate a pre-rendered cinematic using Blender and integrate it as a local video.

If using a pre-rendered video, ensure that its format is supported by the installed Godot version. Use FFmpeg for conversion when necessary.

Do not depend on paid AI video-generation services.

Do not replace the first-person cinematic with a simple slideshow or textual description unless a genuine technical blocker prevents implementation.

Prioritize convincing camera movement, composition, sound design, and visual storytelling over elaborate character animation.

---

## 10. Mission completion

At the end of the examination cinematic, display the classic GTA-inspired mission completion overlay:

**MISSION PASSED**

**L'ultimo esame**

Optional additional statistics:

```text
Amici reclutati:       3/3
Ultimo esame:          Completato
Preparazione:         Discutibile
Spirito di squadra:   100%
```

Play a short original or appropriately licensed mission-completion jingle.

The overlay must follow the visual language already established in Mission 1.

After approximately 3–4 seconds, or after player confirmation:

1. Fade out the examination scene.
2. Mark Mission 2 as completed in the global game state.
3. Save progression if supported by the existing architecture.
4. Display one of the existing customized loading screens.
5. Transition towards Mission 3.

---

## 11. Transition to Mission 3

Mission 3 is titled:

**IL ROBOT**

The next mission takes place in a robotics research laboratory.

For now, implement only the transition and integration interface.

If the Mission 3 environment does not exist yet, create a clearly separated temporary entry scene that can be replaced without modifying Mission 2.

Preserve the following game-state information:

- Mission 2 completion.
- Gang recruitment completion.
- Current mission identifier.
- Relevant persistent player information.
- Existing checkpoint and save data.

Do not implement the robotics quiz or robot narrative during this task.

---

## 12. Multi-agent task allocation

If the current Codex environment supports subagents, delegate the implementation using the following roles.

### Agent A — Technical Lead

- Inspect the existing architecture.
- Define scene interfaces.
- Integrate the mission state machine.
- Coordinate other agents.
- Preserve existing functionality.
- Review and merge contributions.

### Agent B — Minigame Logic

- Implement question management.
- Load and validate image assets.
- Randomize answer positions.
- Handle keyboard and mouse input.
- Implement correct-answer detection.
- Implement recruitment state and retry behavior.

### Agent C — UI and Visual Presentation

- Develop the classroom background.
- Design the portrait-selection cards.
- Implement the gang recruitment indicator.
- Develop success animations.
- Implement the WASTED overlay and visual transitions.
- Maintain consistency with the existing GTA-inspired visual identity.

### Agent D — Cinematic Production

- Create the examination environment.
- Implement the first-person camera sequence.
- Prepare examination papers and props.
- Animate the examination and copying sequence.
- Integrate the protagonist's red hoodie and cat meow.

### Agent E — Audio and Transitions

- Integrate classroom ambient audio.
- Implement success and failure sound effects.
- Synchronize WASTED audiovisual feedback.
- Implement the mission completion jingle.
- Integrate loading screens and scene transitions.
- Verify audio licensing.

### Agent F — QA and Integration Testing

- Test all correct and incorrect answer combinations.
- Verify randomization.
- Test keyboard and mouse navigation.
- Verify retry behavior.
- Test the examination cinematic.
- Verify the transition into Mission 3.
- Capture screenshots and gameplay recordings.
- Check for regressions in Mission 1.

Use isolated Git worktrees or explicit file ownership when working concurrently.

The Technical Lead must resolve dependencies and integrate contributions into a single working build.

---

## 13. Suggested state machine

Use the existing project architecture wherever possible.

A suggested logical state machine is:

```text
MISSION_2_ENTRY
    ↓
LOADING
    ↓
INTRODUCTION
    ↓
QUESTION_ACTIVE
    ├── CORRECT_ANSWER
    │       ├── NEXT_QUESTION
    │       │       └── QUESTION_ACTIVE
    │       └── GANG_COMPLETE
    │               ↓
    │        EXAM_CINEMATIC
    │               ↓
    │        MISSION_PASSED
    │               ↓
    │        MISSION_3_TRANSITION
    │
    └── INCORRECT_ANSWER
            ↓
          WASTED
            ↓
          RESET
            ↓
       QUESTION_ACTIVE
```

Ensure that state transitions cannot be triggered multiple times by rapid player input.

Keep minigame logic, visual presentation, audio management, and mission progression appropriately decoupled.

---

## 14. Performance requirements

The target machine uses an NVIDIA GeForce GTX 1650 Max-Q.

The minigame should be lightweight and run smoothly at 1920 × 1080.

Avoid unnecessary GPU-intensive rendering effects during the static recognition interface.

Preload all twelve portrait images before starting the minigame.

Prevent noticeable interruptions between questions.

Use the existing renderer and graphics settings unless a concrete technical requirement justifies changes.

Do not introduce unnecessary external dependencies.

---

## 15. Testing requirements

Test at least the following scenarios:

- All three correct answers.
- Incorrect answer during the first question.
- Incorrect answer during the second question.
- Incorrect answer during the third question.
- Multiple consecutive failures.
- Randomized answer positions.
- Correct answer appearing in every possible screen position.
- Keyboard navigation.
- Mouse navigation.
- Rapid repeated input.
- Missing image assets.
- Cinematic completion.
- Mission 3 transition.
- Restarting the game.
- Regression testing of Mission 1.

Capture representative screenshots of:

1. Mission introduction.
2. Gabri recognition question.
3. Correct answer animation.
4. WASTED overlay.
5. Gang completion screen.
6. First-person examination cinematic.
7. MISSION PASSED overlay.

---

## 16. Acceptance criteria

Mission 2 is complete only when:

- The player can enter the mission directly from the existing Politecnico entrance.
- All twelve supplied portraits are correctly integrated.
- The player can identify Gabri, Mich, and Sam.
- Correct answers advance the minigame.
- Incorrect answers trigger the complete WASTED audiovisual sequence.
- Restarting the minigame correctly resets progression.
- Portrait positions are randomized.
- The first-person examination cinematic is functional.
- The MISSION PASSED presentation is displayed.
- Mission progression is correctly updated.
- The transition towards Mission 3 is operational.
- Mission 1 remains fully functional.
- No critical runtime errors are present.

Do not stop after creating a development plan.

Implement, integrate, execute, test, and visually inspect the entire mission.

At the end, provide a concise report containing:

- Implemented functionality.
- Modified and newly created files.
- Test results.
- Screenshots.
- Remaining placeholder assets.
- Known limitations.
- Instructions for launching Mission 2 directly for testing.

Begin implementation now.
