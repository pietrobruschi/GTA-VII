# Mission 2 integration evidence — 9 December 2026

These are actual Godot4.7.2 logs and machine-readable reports for the complete Mission2 gate. verification.json records procedure counts, exit codes, original portrait integrity, audio generator provenance, preserved user configuration and final artifact hashes. See docs/MISSION_02_IMPLEMENTATION.md and docs/PROGRESS.md for commands, scope and remaining limitations.

The measured report_graphical.json and m02_graphical.log describe the native1920×1080 GTX1650 Max-Q/VSync run:169 assertions, zero failures, natural exam13.011s. The separate report_movie.json and m02_movie.log describe the fixed30 recording, also169/0. Do not use movie timing as a performance result. Its delivered video is1280×720/30fps,82.6s, H.264/AAC; FFmpeg full decoding succeeded.

Final screenshots were refreshed during recording. Their hashes/dimensions are in verification.json, and their ignored local paths are artifacts/m02. The twelve user portraits are explicitly approved private-game assets, copied unchanged; their originals are neither downloaded nor generated. The classroom and all new default audio are original local implementation. No automatic face recognition, voice cloning, cloud generation or paid service was used.

m02_pack_runtime_final.log records16 successful assertions from /tmp with only the exported PCK, matching engine and an external verification harness. It validates imported texture remaps, mission progression, completion and checkpoint restoration. Source tests are excluded from the PCK.

M01 regression remains separate: smoke.log122/0 headless, m02_m01_graphical.log134/0 native graphical including default50s driving. Missing standalone templates, actual Windows validation, stylized character bodies and pending M03/M04 gameplay are documented limitations, not successful tests.
