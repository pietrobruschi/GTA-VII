# Release rights review — v1.0.0

This review covers the frozen game assets used in the private standalone archives. It is an inventory and permission scope record, not a transfer of rights. `tools/build/make_release_notices.py` generates the two Italian notices bundled with each platform archive.

| Component | Evidence | Redistribution status |
| --- | --- | --- |
| Godot 4.7.2 engine and embedded libraries/fonts | `tools/build/release_legal/engine/GODOT_LICENSE.txt` and `GODOT_THIRD_PARTY_NOTICES.txt` extracted from the installed matching engine's license APIs | MIT engine license plus bundled component notices; include both files in every archive |
| 11 Poly Haven / ambientCG materials, models, HDRI | `assets_source/asset_manifest.json` records per-asset creator, source URL, CC0-1.0 license URL, hashes and processed runtime products | CC0 redistribution permitted; voluntary creator/source credit bundled in `ATTRIBUZIONI.txt`; no endorsement implied |
| Mission 2 synthesized audio and original final drumroll | `assets_source/audio/m02_manifest.json` and `assets_source/finale_media_manifest.json` | Project-original audio for this private game; no CC0 claim |
| User-provided photographs, quiz equation, five loading illustrations, three voice recordings, final video and new Windows icon | `assets_source/final_content_manifest.json`, `splash_manifest.json`, `audio/character_voice_manifest.json`, `finale_media_manifest.json`, current working tree | Included under the user's instructions for this private game only. Public redistribution rights, depicted-person consent and any embedded trademark/music rights are unverified. Do not upload archives or publish a GitHub Release without explicit owner approval and rights clearance. |

The 12 user-provided recognition portraits are inside `game/assets/minigames/gang_recognition/`; they also belong to the private-content group. The new user-supplied `Sunset City Hero Montage.png` is untracked and used as a Windows icon in the current export settings; the build freezes its bytes in the isolated stage without adding it to Git. Any visual references to external brands in the supplied illustrations remain the user's artwork and do not imply endorsement or a license to publish those marks.

No FFmpeg, Blender, Python, downloaded source archive or asset-service API client is shipped as a runtime dependency. The final film is the local Theora/Vorbis game derivative; Godot's relevant codec notices are in the engine notice bundle. Release preparation is offline and does not change repository visibility or transmit personal content.
