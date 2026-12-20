# Standalone distribution audit — v1.0.0

This audit inventories the current working tree, including the user's existing project/export-setting edits and untracked application artwork. It does not alter gameplay, graphics, settings, personal content or the Git index. Native exports and execution are separate A0 release procedures; a source audit alone is not evidence that an executable has run on Windows or Linux.

## Runtime dependencies found

The current source inventory contains **161 non-test runtime files**, **158,375,280 bytes** before Godot import/export conversion. It is conservative: all non-test project assets/code are retained, including optional material/model variants. This is not a claim that every file is reachable in every playthrough.

| Kind | Source count | Portability finding |
| --- | ---: | --- |
| GDScript | 45 | Native Godot runtime; no Python, Blender, shell command or external process invocation |
| Scenes/materials/shaders | 14 / 10 / 3 | Project-relative resources; imported/compiled representations belong in the PCK |
| GLB models | 4 | Each embeds its binary buffer; tree variants each embed six images, bench variants each embed three; no external model URI |
| PNG/JPG/JPEG images | 36 / 37 / 1 | Environment/model textures, approved photographs, equation and loading illustrations are local |
| HDRI | 1 | Local HDR resource; its download receipt is build provenance, not runtime game data |
| WAV / OGV | 4 / 1 | Native Godot audio and Theora/Vorbis video; no FFmpeg executable required by the recipient |
| Content JSON | 5 | Explicitly include these in exports; all dynamic portrait/equation/video paths are project-relative |

Text uses the matching Godot template's bundled `ThemeDB.fallback_font`; there is no `SystemFont` or external font-file dependency in the audited game code. A font/license listing belongs with the engine's full third-party notices.

The only persistent write locations found are `user://checkpoint.json` and `user://settings.cfg`. These are Godot's platform-specific user-data directory, not the development machine's home directory. No save/settings file must be shipped. Recipient operating-system graphics/audio/display support and GPU drivers remain native platform requirements; they are distinct from development tools.

No unsafe absolute runtime path, unresolved runtime resource/UID, active external process/network operation, ignored runtime source file or unmaterialized Git LFS pointer was found. All four models were parsed structurally. References to local paths in development tools or export-preset SSH deployment templates are build-time metadata; they are not executed by the game. `res://assets/materials/%s.tres` and `res://assets/models/%s.glb` are the two dynamic path patterns; all matching asset variants remain covered by the inventory.

## Working-tree and export cautions

The one untracked runtime-source asset is `game/assets/content/Sunset City Hero Montage.png`, with its existing `.import` file. The user's Windows export preset references it as `uid://djykeb6prn3nk`, which resolves to that file. Build from the current frozen on-disk working tree, including this asset and the pre-existing settings. A plain `git archive HEAD` would omit the artwork and the user's uncommitted settings. The audit reports its warning without treating the present file as missing or committing it.

`project.godot` is recorded separately with its hash. Godot converts these settings to `res://project.binary`; do not test it as a `ResourceLoader.load("res://project.godot")` asset. Verify the frozen configuration and exported `ProjectSettings` separately, especially rendering method, MSAA, scaling and application content.

`.godot` source import caches are build artifacts. The exporter includes necessary generated `.ctex`, `.scn`, script remaps and UID/class metadata. Their presence inside the exported PCK is expected and does not create an editor dependency. A `.jpg.import` or `.gd.remap` representation in a file list alone is not proof that its target loads successfully. Exported-resource probes must use the original logical `res://` path and Godot's remapping rules.

Exclude project tests, `world/world_contract_test.gd`, private raw references and editor caches from the release. The audit rejects these in a supplied exported inventory. It separately records the local HDR acquisition receipt rather than requiring it to load as game content. Personal runtime media remains intentionally included; its redistribution scope is documented by the separate release license review.

## Reusable verification

From the repository root:

```bash
python3 tools/build/audit_distribution.py --output artifacts/release/source_audit.json
PYTHONDONTWRITEBYTECODE=1 python3 tools/build/test_distribution_audit.py -v
python3 tools/build/audit_distribution.py \
  --export-inventory artifacts/release/export_inventory.json \
  --require-load-proof --output artifacts/release/export_audit.json
```

The tool only reads project/Git state and writes the explicitly requested output file. Without `--output`, JSON goes to stdout. Exit status is nonzero for missing resources, LFS pointers, unsafe references, malformed/external model dependencies, active external runtime operations or failed export coverage. The ten focused standard-library tests exercise these failure paths and remap-aware export comparison; they passed on this source snapshot.

Export inventory contract:

```json
{
  "files": ["res://assets/content/m04/rocco.jpg.import"],
  "resources": [
    {"path": "res://assets/content/m04/rocco.jpg", "exists": true, "loaded": true},
    {"path": "res://data/content/m04_finale.json", "exists": true, "sha256": "actual_file_sha256"}
  ]
}
```

Probe each `runtime_inventory[].res_path` inside the actual exported executable. For `kind=godot_resource`, record `ResourceLoader.exists(path)` and whether `ResourceLoader.load(path)` returns a resource. For `kind=raw_data`, use `FileAccess.file_exists` and the actual SHA-256; do not attempt to load JSON as a native Godot resource. Source hashes are not compared to compressed texture/script/scene derivatives. Raw data hashes are compared when present, and `--require-load-proof` requires the appropriate proof for every inventory entry. A file-list-only comparison reports representation coverage without claiming actual load verification. Full mission/video/save execution remains a separate required release test.
