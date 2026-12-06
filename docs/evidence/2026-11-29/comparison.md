# Actual rendering comparison

GPU: NVIDIA GeForce GTX 1650 with Max-Q Design. Render target: 1920×1080, vsync disabled.

Camera transforms/FOV for stationary views and sample completeness are checked before comparison.

## accepted/gl_compatibility

Render quality: `{"msaa_3d": 1, "scaling_3d_mode": 0, "scaling_3d_scale": 1.0, "screen_space_aa": 0}`.

| View | Before FPS | After FPS | Change | p95 ms | p99 ms | Draw calls | Primitives | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 01_player_spawn | 98.8 | 129.7 | +31.3% | 11.33 | 13.84 | 689 | 877546 | 146.3 |
| 02_asphalt | 127.0 | 167.3 | +31.7% | 8.68 | 10.29 | 438 | 560626 | 146.3 |
| 03_facade | 185.3 | 215.1 | +16.1% | 6.93 | 8.77 | 183 | 387860 | 146.3 |
| 04_plaza_orbit | 138.1 | 160.5 | +16.2% | 8.79 | 10.84 | 454 | 542489 | 146.3 |

Completed rendering measurements, but runner reported diagnostics (not a clean pass): ERROR: Texture with GL ID of 100: leaked 349524 bytes.; ERROR: Texture with GL ID of 101: leaked 349524 bytes.

Whole-GPU VRAM peak: 578/4096 MiB. This includes desktop/other applications.

## accepted/forward_plus

Render quality: `{"msaa_3d": 1, "scaling_3d_mode": 0, "scaling_3d_scale": 1.0, "screen_space_aa": 0}`.

| View | Before FPS | After FPS | Change | p95 ms | p99 ms | Draw calls | Primitives | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 01_player_spawn | 98.8 | 189.1 | +91.5% | 7.75 | 8.77 | 647 | 877546 | 244.3 |
| 02_asphalt | 127.0 | 243.7 | +91.9% | 6.14 | 7.04 | 400 | 560626 | 244.3 |
| 03_facade | 185.3 | 267.2 | +44.2% | 5.70 | 6.49 | 165 | 387860 | 244.3 |
| 04_plaza_orbit | 138.1 | 224.5 | +62.6% | 6.90 | 7.96 | 420 | 528958 | 244.3 |

Whole-GPU VRAM peak: 864/4096 MiB. This includes desktop/other applications.

## Measurement limits

Frame times measure presented-frame wall-clock latency, including CPU, driver and compositor. They are not GPU timestamp-query timings. The ten-second repeatable camera orbit measures rendering motion, not a complete player/driving playthrough. Graphics settings and scene complexity may differ between revisions and are included in each metrics file. Godot memory monitors are engine estimates; a zero monitor can mean the renderer does not report that metric.
