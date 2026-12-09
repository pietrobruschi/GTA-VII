# Village snow and supplied character recordings

Implemented9 December2026 after the Mission2 gate3a62926. All changes run offline with the existing engine/renderer/settings. Existing project.godot user edits are preserved outside the implementation commit.

## Behavior

- The first Valle Imagna village now has falling snow and patches on ground, plaza, sidewalks and road. Wheel tracks/markings remain readable. Snow does not follow the player into the connector, Piazza or classroom. It changes no collisions or vehicle traction.
- The actual supplied miao replaces the synthesized character meow, including existing greeting/examination cues. During normal exploration/driving, the character also meows after7–11 unpaused seconds without another voice. Chatter is disabled in menus, loading screens, recognition and cinematics.
- Road exams produce alternating miao/yuppi when genuinely bypassed forward with the whole car clear. A collision alone is not a pass; a subsequent legitimate bypass can qualify. Each exam rewards once; recovery/teleports, reversing or a disabled car do not qualify. Tennis/volleyball hits use the same alternating celebrations. Each pedestrian impact uses the supplied repeated meow once.
- A correct portrait immediately requests yuppi. WASTED's original0.3s audiovisual impact requests the supplied repeated meow. Existing feedback/retry/cinematic durations and progression remain intact. Original synthesized musical cues and quiet classroom ambience remain underneath.
- One pausable character voice avoids overlaps. A bounded32-event FIFO preserves nearby explicit events; events preempt incidental meowing. Scene/menu/loading/restart clears pending voices. Current road content has at most14 explicit encounters; no new audio setting is required because the existing Master volume applies.

## Source and implementation

Raw source recordings remain unchanged in the user's Telegram Desktop Downloads folder. game/audio/voice includes only supported WAV derivatives: miao1.137s, multi_miao2.540s and yuppi0.853s. Preparation removes observed silent padding, applies5ms/10ms edge fades and constant normalization to−3dBFS. There is no pitch/time change, generated speech, voice cloning, upload or paid service. The source/output hashes and processing details are in assets_source/audio/character_voice_manifest.json. Godot's normal import compresses runtime WAV data; the included source WAVs remain mono44.1kHz PCM16.

protagonist_voice.gd extends AudioStreamPlayer to preserve UI._meow compatibility. say, celebrate, set_chatter_enabled and stop_all own playback only; requested_counts and cue_started distinguish accepted event requests from actual sequential mixer playback. UI owns chatter gates and shared playback. Mission1 consumes RoadEvents.encounter_completed; Mission2 triggers recordings alongside its existing audio. No state/correctness logic lives in the audio controller.

VillageSnow uses one1400-instance MultiMesh and five snow-layer meshes with original noise shaders. CPU-owned time freezes on pause; a wrapped field follows the active camera. Nine building footprints suppress flakes indoors. The overlays are non-colliding, and world deletion removes all weather. Building/terrain geometry, PBR UVs/materials, markers and personal portraits remain unchanged.

## Run and reproduce

```bash
bash tools/run_nvidia.sh
bash tools/run_nvidia.sh -- --dev-scene=village
python3 tools/audio/prepare_character_voice.py --verify-only
python3 tools/audio/prepare_character_voice.py --source-dir '/home/pietro/Downloads/Telegram Desktop'
```

Preparation uses only Python's standard library and local FFmpeg; current verified outputs are cached without redundant conversion. Originals are unnecessary for playback or --verify-only.

```bash
GTA_LOCAL_STATE_DIR=/tmp/gta-winter-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/winter_voice_test.gd
GTA_LOCAL_STATE_DIR=/tmp/gta-snow-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/village_snow_test.gd
GTA_LOCAL_STATE_DIR=/tmp/gta-road-voice-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/road_voice_events_test.gd
GTA_LOCAL_STATE_DIR=/tmp/gta-voice-check bash tools/godot.sh --headless --script "$PWD/tools/audio/test_character_voice.gd"
GTA_LOCAL_STATE_DIR=/tmp/gta-winter-capture bash tools/run_nvidia.sh --rendering-method forward_plus --rendering-driver vulkan --script res://tests/winter_voice_test.gd -- --winter-capture
```

Actual results:25 focused headless/34 graphical assertions;16 snow checks;23 road-event checks, including actual input/physics through all4 exams;26 real-clock queue/playback/pause checks;122 Mission1 and145 Mission2 regression assertions. All pass, exit0. Fixed-FPS headless simulation is not an audio-quality or performance measurement. Real graphical playback drained every explicit recording sequentially.

Four actual1920×1080 screenshots are under artifacts/winter_voice. 00_without_snow and01_village_snow use the same real paused camera/state with the weather hidden/visible. 02_snowy_road is an explicitly elevated QA camera;03_wasted_voice is the actual failure overlay. Road signal dispatches in the integration harness are explicit bridge fixtures; the separate road test validates actual driving/impact detection. No generated image substitutes for a viewport.

Actual GTX1650 Max-Q4096MiB/driver580.196.07, Forward+/Vulkan, native1920×1080, medium2×MSAA, scale1, VSync: snowy spawn180 presented frames/3.057532s,58.87FPS, p9519.075ms/p9933.141ms. This is a short wall-time sample including CPU/driver/compositor with PNG readback excluded; it is not GPU timing or a sustained/uncapped performance guarantee. Detailed reports are saved separately from the earlier Mission2 captures.

The previous Mission02.mp4 records the original Mission2 milestone before these supplied voice additions. Current runnable source/PCK and new screenshots are the updated deliverables. Standalone export-template/Windows limitations are unchanged. Snow is a decorative local effect, not simulated accumulation/traction, and generic character/geographic models remain stylized.
