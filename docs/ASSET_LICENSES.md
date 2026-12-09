# Asset and data register

| Material | Source / license | Distribution |
| --- | --- | --- |
| Code, procedural characters, worlds, UI, cat badge | Original code/geometry/UI for this project; private repository | Included in private gift build |
| Godot Engine and built-in font | Godot Engine MIT; default font includes upstream font licenses, see installed engine license screen / https://godotengine.org/license/ | Include engine copyright/license in release |
| Meow effect | Original 22,050Hz additive synthesizer, `game/audio/synth_audio.gd`, generated locally at launch | Included; no recordings or voice cloning |
| Personal photographs/video | Expected references listed in `references/manifest.example.json`; absent, no permission inferred | Not used; raw references ignored |
| Geographical anchors | Coordinates supplied in master specification, WGS84 | Locations are stylized; no validated topography/façades |
| OSM | See `geodata/README.md` for actual retrieval/fallback status | If imported: © OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright and https://opendatacommons.org/licenses/odbl/1-0/; preserve attribution and derivative database obligations |

No Google imagery, commercial game assets, scraped portraits, cloned voices, paid services, or external runtime calls. Original synthesized sound provenance is documented beside generated audio. This is a private prototype; no source-license grant for unrelated third-party redistribution is implied.

## Production assets — acquired 29 November 2026

All rows are CC0-1.0; exact policy URLs/evidence hashes and per-file integrity are recorded in `assets_source/asset_manifest.json`. Poly Haven API source credit and voluntary ambientCG credit are visible in the menu/settings. These are provider assets, not exact Italian location measurements.

| Role | Asset / official source | Author(s) | Resolution |
| --- | --- | --- | --- |
| urban_prop | [Painted Wooden Bench](https://polyhaven.com/a/painted_wooden_bench) · polyhaven | Kirill Sannikov | 1024px |
| tree | [Fir Sapling](https://polyhaven.com/a/fir_sapling) · polyhaven | Rob Tuytel, Rico Cilliers | 1024px |
| asphalt | [Asphalt 04](https://polyhaven.com/a/asphalt_04) · polyhaven | Jenelle van Heerden, Sergej Majboroda | 2048px |
| concrete | [Concrete 049](https://ambientcg.com/a/Concrete049) · ambientcg | Lennart Demes | 2048px |
| plaster | [Beige Wall 001](https://polyhaven.com/a/beige_wall_001) · polyhaven | Dimitrios Savva, Rico Cilliers | 2048px |
| terracotta | [Clay Roof Tiles 02](https://polyhaven.com/a/clay_roof_tiles_02) · polyhaven | Amal Kumar | 2048px |
| stone | [Stone Wall](https://polyhaven.com/a/stone_wall) · polyhaven | Dario Barresi, Charlotte Baglioni | 1024px |
| grass | [Grass Ground](https://polyhaven.com/a/grass_ground) · polyhaven | Charlotte Baglioni | 1024px |
| wood | [Brown Planks 03](https://polyhaven.com/a/brown_planks_03) · polyhaven | Rob Tuytel | 1024px |
| metal | [Metal Plate](https://polyhaven.com/a/metal_plate) · polyhaven | Rob Tuytel | 1024px |
| outdoor | [Kloofendal 48d Partly Cloudy (Pure Sky)](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) · polyhaven | Greg Zaal, Jarod Guest | 2048px |

Derived GLBs retain CC0 provenance. Blender baking, scaling, geometry simplification, embedded-texture dimensions, counts and hashes are in `assets_source/model_processing.json`. Texture import/compression settings and a 512px background derivative are recorded in `assets_source/material_generation.json` and `model_runtime_dependencies.json`. Raw downloads/HTTP cache are ignored. Current library credits do not imply endorsement.

## User-supplied splash illustrations — 8 December 2026

`game/assets/splashes/wimbledon.png` and `villa.png` are the two illustrations supplied explicitly for this private game. They are used whole, in the requested order; their embedded text is visual artwork, not instructions. They are separate from the CC0 provider pipeline and are not represented as CC0 or original project art. Source filenames, byte sizes and SHA-256 are in `assets_source/splash_manifest.json`. No personal reference photographs were transmitted to external services.

## Mission 2 supplied portraits and original sound — 9 December 2026

The twelve recognition portraits were explicitly requested by the user for this private gift. They were copied byte-for-byte, with source filenames/SHA-256/sizes in game/data/content/m02_gang.json. Gabri/Mich use the pre-existing *_ritagliata.png variants for their correct image; Sam uses the original sam1.jpeg unchanged. The other nine are the supplied PNG distractors. No replacement portrait, image edit, face identification or external upload was performed. These private supplied assets are separate from the CC0 provider material pipeline and are not represented as CC0 or original project portraits.

The classroom meshes, exam-paper content, WASTED shader and presentation are original code/native geometry. Furniture reuses the already documented CC0 wood/metal/plaster/concrete textures. Generic students and lecturer are procedural figures, with no claimed real likeness. The neighbour's desk uses an aspect-preserved supplied recruited portrait.

All default M02 sound effects and the classroom loop are original local PCM synthesis. The provenance/generator hash and measured sample statistics are in assets_source/audio/m02_manifest.json. No GTA audio, sampled copyrighted music, private voice messages or paid services were used. An explicitly assigned authorized AudioStream may replace the failure cue; no automatic private-audio discovery occurs.
