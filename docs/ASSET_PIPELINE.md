# Licensed asset pipeline — production revision, 29 November 2026

Scope: replace Mission 1 environment materials, add prepared vegetation/urban props and outdoor HDRI while retaining the tested controller, mission and collision contracts. This is a material/environment production pass; the humanoids and car still need their separate hero-model tasks from VISUAL_PRODUCTION_BRIEF. Baseline `c884a50` remains intact on its original branch; integration uses `codex/graphics-overhaul`.

## Official services and policy

The acquisition tool uses the official [Poly Haven API](https://polyhaven.com/our-api) and [ambientCG v3 API](https://docs.ambientcg.com/api/v3/assets/). Their [Poly Haven license](https://polyhaven.com/license) and [ambientCG license](https://docs.ambientcg.com/license/) describe asset files as CC0 1.0. Poly Haven's [API terms](https://github.com/Poly-Haven/Public-API/blob/master/ToS.md) separately require identification and visible source credit for live-API integrations. This pipeline identifies its requests as GrandThesisAuto-PrivateAssetPipeline; source credits are visible in game/docs. No paid tier, account or key is used.

No numeric rate ceiling was stated in the consulted pages; the tool therefore uses conservative sequential pacing rather than inventing a provider limit. It honors Retry-After and bounded backoff, caches metadata/downloads and requests only pinned selections needed by this scene. An explicit refresh is needed to replace cached metadata. The offline game performs no API calls.

`assets_source/asset_selection.json` records selection intent/resolution/physical tile sizes. `assets_source/asset_manifest.json` records actual sources, authors, license evidence, file sizes and SHA-256, plus upstream integrity data where provided. Model modifications and measured geometry live in `assets_source/model_processing.json`; generated material settings in `assets_source/material_generation.json`. Ignored HTTP caches and raw archives/Blends remain under `assets_source/cache/` and `assets_source/raw/`.

## Material contract

`python3 tools/assets/generate_materials.py` checks license and runtime-file SHA-256 before generating eight reusable StandardMaterial3D resources under `game/assets/materials/`. Albedo uses Godot's sRGB-aware color sampler; roughness, metallic, normal and AO are data maps. Roughness/metallic/AO use the source red channel. The tool prefers OpenGL normals and never silently flips or relabels DirectX data. Missing optional metal/AO maps are recorded; non-metal surfaces use metallic zero and the metal material uses a documented scalar only if no source map exists.

Godot import sidecars enable VRAM compression, RGTC normal maps and mipmaps. SDR compression remains compatible with both GL and Vulkan. HDR uses RGBE9995 rather than forcing unsupported GL HDR compression. Hero surface files are 2K, secondary files 1K, and distant vegetation/terrain use reduced detail/mips or generated <=512px derivatives. No displacement or expensive parallax is enabled.

World meshes carry UV coordinates in metres; each resource scales them by the reciprocal of its physical source tile size. UV tangents are regenerated after UV replacement, preserving correct normal-map orientation. This avoids stretching a single asphalt image over the entire road and avoids the extra shader samples of triplanar mapping on every facade. Shared material/texture resources are reused across buildings and roads.

## Model contract

Blender preparation is CPU-only and uses downloaded model geometry rather than a new primitive approximation. Inputs and dependencies stay out of Git; outputs are metre-scale, ground-origin, self-contained GLBs with bounded textures, simplified geometry and explicit lower-detail variants. Collision remains separate from visual geometry. Reports must contain actual source/output triangle counts, texture dimensions, bounds and hashes; never label an unreviewed proxy production-ready.

## Verification and evidence

Run Python offline tests with `python3 -m unittest discover -s tools/assets -p 'test_*.py' -v`, then import the Godot project and run the existing smoke/world checks. `tools/qa/benchmark.sh <phase> <renderer>` captures native 1080p, exact matched cameras, uncapped presented-frame samples and a ten-second camera orbit. `tools/run_nvidia.sh` enforces dedicated-GPU selection; the harness rejects Intel/software devices. Raw reports include percentiles, draw calls, primitive counts, engine memory monitors and external whole-GPU NVIDIA telemetry, with their distinct limits.

Results, exact acquisition/build commands, asset readiness and remaining limitations are appended after integration. Do not infer a sustained-gameplay FPS claim from a short stationary or camera-orbit sample.

## Reproducible entry points

```bash
python3 tools/assets/acquire.py plan
python3 tools/assets/acquire.py search --provider polyhaven --kind material --query asphalt
python3 tools/assets/acquire.py search --provider ambientcg --kind material --query concrete
python3 tools/assets/acquire.py acquire
python3 tools/assets/acquire.py acquire --offline
python3 tools/assets/acquire.py verify --runtime-only
python3 tools/assets/build.py --verify-only
python3 tools/assets/build.py
python3 tools/assets/build.py --fetch --models
```

`build.py` orchestrates acquisition when explicitly requested, CPU Blender preparation, resource generation, background downsampling, Godot imports, model texture dependency discovery/compression, integrity verification and the PBR gate. It uses Python's standard library and the existing Godot/Blender executables. Set `GODOT_BIN` or `BLENDER_BIN` for other executable locations. Use writable XDG state via `GTA_LOCAL_STATE_DIR` when running in a restricted environment. Godot editor import/Blender Snap may require ordinary local execution outside a sandbox.

The model stage uses `blender --background --disable-autoexec --python tools/blender/prepare_model.py`. The fir source has three separate variants; the derivative selects one whole sapling, bakes its composed base-color/opacity with CPU Cycles, retains 60,000 triangles at LOD0 and 12,000 at LOD1, and exports at 3.2m high. The original chosen variant has 157,402 triangles. A lower initial budget visibly lost detail, so it was increased and then measured. Bench output is 630 triangles at both LODs; its distant variant reduces texture size. Source maps/normals remain available, bark remains opaque, foliage uses masked alpha and both outputs are self-contained GLBs. Embedded PNG dimensions and processing-report hashes are checked by `tools/blender/verify_glb.py`.

Model LOD0 textures are capped at 1K and LOD1 at 512px; distant terrain has a 512px albedo-only derivative. Actual imported model texture dependencies are enumerated and compressed. Obsolete generated images are moved to ignored `blender_work`, rather than kept in runtime assets. Material/world visual meshes are batched by shared material and 32m cell; collision proxies and per-object vegetation LODs remain separate. Existing mission spawns/triggers/controls and bounded road are unchanged.

## Actual verification and measurements

The final selection contains **11 CC0 assets**: eight PBR materials, a daytime pure-sky HDRI, fir saplings and a wooden bench. Important road/concrete/plaster/roof surfaces are 2K; secondary stone/grass/wood/metal and model textures are 1K. Non-metal surfaces have metallic zero; the selected metal has an actual metallic map. AO is linked where supplied. A complete repeat with `acquire --offline` made **0 HTTP requests / 0 network bytes / 70 verified cache hits**. The initial night-sky candidate was rejected after rendered inspection and replaced with `kloofendal_48d_partly_cloudy_puresky`, whose metadata must satisfy `environment=outdoor,time_of_day=midday`.

Offline pipeline generation/import completed successfully. Current checks: **23 Python tests**, **52 Godot PBR assertions**, **116 gameplay assertions**, five world floor/marker/route checks and GLB/source SHA/size checks all pass. Real rendered comparison files are under `artifacts/visual_upgrade/comparisons/` (before left, after right). The source images are untouched in `before/gl_compatibility/` and `accepted/{gl_compatibility,forward_plus}/`. `comparison.md/json` validate exact stationary camera transforms/FOV and sample duration before comparison.

Measurements below were captured **29 November 2026**, using Godot 4.7.2, NVIDIA GTX 1650 Max-Q **4096 MiB**, NVIDIA driver **580.178.04**, native **1920×1080**, scale 1.0, vsync disabled. The upgraded scene uses 2× MSAA; the original had no MSAA. Each stationary sample is at least 5 seconds/300 frames; the orbit is ten seconds. These include rendering/CPU/driver/compositor latency, not GPU timestamp queries.

| View | Original GL FPS | Upgraded GL FPS | Upgraded Forward+ FPS | Forward+ p95/p99 ms | Forward+ draw calls |
| --- | ---: | ---: | ---: | ---: | ---: |
| Player spawn | 98.8 | 129.7 | 189.1 | 7.75 / 8.77 | 647 |
| Asphalt | 127.0 | 167.3 | 243.7 | 6.14 / 7.04 | 400 |
| Facade | 185.3 | 215.1 | 267.2 | 5.70 / 6.49 | 165 |
| Camera orbit | 138.1 | 160.5 | 224.5 | 6.90 / 7.96 | 420 |

Spawn draw calls fell from 1474 to 647 despite increased geometry; the recorded Forward+ spawn primitive count is 877,546. Engine texture estimates are 146.3MiB (GL) and 244.3MiB (Forward+). Whole-GPU peak usage was **578MiB GL / 864MiB Forward+** out of 4096MiB; this includes desktop/other applications and is not per-process allocation. Scene changes and renderer changes both contribute, so the FPS deltas do not isolate texture cost. No sustained-driving claim on NVIDIA is inferred from these view/orbit samples.

## Current limitations — integration check 6 December 2026

- Forward+ completed the target-GPU benchmark cleanly and is the production default. Compatibility completed all render samples but emitted two 349,524-byte texture-leak diagnostics at process shutdown; the strict wrapper correctly marks that run non-clean. This is retained in the report rather than hidden.
- A fresh NVIDIA playthrough was attempted on 6 December but the host reported **NVML driver/library version mismatch** (userspace 580.196). System driver repair/reboot is outside this asset change. Historical target-GPU measurements remain labeled with their actual capture date. Fresh Intel gameplay validation is recorded separately in PROGRESS and must not be presented as NVIDIA performance.
- The fresh Intel graphical replay completed **126 assertions with zero assertion failures** and the complete 50.017s mission progression. Its measured render target was **2880×1620**, due to desktop/DPI scaling despite a requested 1080p window. The final continuous driving segment was 46.55s / 2793 presented frames / 60.0 FPS (vsync), p95 17.157ms and p99 17.470ms. OpenGL shutdown diagnostics remain; see the actual log and PROGRESS. The original matched NVIDIA benchmark independently enforces exactly 1920×1080 image dimensions.
- The environment has visibly improved PBR detail, source HDR sky, pitched roofs, gutters/sills, model props, and metric UVs. Geographic forms/footprints and distant mountain silhouettes are still synthetic. Young saplings are deliberately modest; mature vegetation/art direction remains a later refinement.
- The primitive graduate/NPCs and stage car are still explicitly provisional. This is the requested acquisition/material integration milestone, not completion of the full hero-character/vehicle/geographic production brief. No approved personal references were supplied.
- No SDFGI/SSAO/SSR/baked GI or costly post effects were enabled indiscriminately. Low/Medium/High presets vary scale, MSAA and shadow range; baked GI and final location accuracy require a later geometry/lighting pass. Matching standalone export templates and actual Windows testing remain pending.
