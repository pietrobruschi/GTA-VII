# Geographic inputs and deterministic fallback

The current first slice uses **original synthetic blockouts**, not downloaded map geometry. No street image, tile, photograph or façade measurement was used. Building positions, clock tower and hills are fictional visual cues; no claim of accurate topography or recognisable personal property is made. Sant'Omobono Terme and Piazza Leonardo da Vinci are location labels anchored at the WGS84 coordinates provided in `CODEX_MASTER_PROMPT.md`.

`anchors.json` is reproduced by `python3 tools/geography/geography.py`. It contains exact proposed extraction bounds and the local metric transform. It is an input manifest, not an OpenStreetMap extract. Godot geometry is generated deterministically at scene load by `game/world/world_builder.gd`; no import or online dependency is required to play.

For a later map-data pass, the same tool offers a single small cached Overpass request per place:

```sh
python3 tools/geography/geography.py --fetch-osm village
python3 tools/geography/geography.py --fetch-osm piazza
```

This is optional; the first implementation did not issue network requests because there was no supplied map cache and the authorized offline fallback already supports the gameplay gate. The fetch command never replaces existing cache unless `--refresh` is supplied; it fails with a clear message and keeps the synthetic geometry usable if networking is unavailable. Use limits respectfully. Raw OSM JSON is not consumed by the current blockout. A future importer must simplify roads/buildings and apply the recorded transform before replacing geometry, then review all collision/mission markers.

Coordinate convention: origin at each supplied anchor, metres, +X east, +Y up, -Z north. Local equirectangular approximation at origin latitude, sphere radius 6,378,137 m: `x = R * cos(lat0) * radians(lon - lon0)`, `z = -R * radians(lat - lat0)`. Sufficient for a 150–250m blockout; no elevation is inferred. Proposed boxes are ~240m square and are recorded exactly in the manifest.

If OSM data is fetched and used in future: data is © OpenStreetMap contributors, licensed under ODbL 1.0, https://www.openstreetmap.org/copyright and https://opendatacommons.org/licenses/odbl/1-0/. Add attribution to credits and distribute any adapted database under the applicable ODbL terms; keep the source/bounds/extraction date. The current original synthetic geometry is not an OSM-derived database.

## Stable scene API

All scenes add `Markers` at runtime during `_ready()`. Do not query before a world has entered the scene tree. There are no mission triggers or personal NPCs in world files.

| Scene | Required markers | Geometry |
| --- | --- | --- |
| village | PlayerSpawn (0,0,10), Parents (0,0,3), CarStop (12,0,2), Departure (12,0,-75) | Road X=12, width8, Z=-95..25. Village floor X=-85..85 Z=-110..80; hedge boundaries X=±80 Z=-100..70. |
| road | PlayerSpawn and CarSpawn (0,0,10), Objective and Departure (0,0,-1100) | Fictional straight road X=0 width12, Z=-1215..45; barriers X=±10, end barriers Z=-1214/43. Flat continuous floor. |
| piazza | PlayerSpawn (0,0,20), Objective (0,0,-31), CompanionSpawn (2,0,22) | Navigable plaza, broad fictional university façade/portico. |
| lab | PlayerSpawn (0,0,8), Objective (0,0,2), CompanionSpawn (3,0,-12) | Corridor, open 7m doorway, laboratory benches; mission agent adds actual door and robots. |
| graduation | PlayerSpawn (0,0,8), Objective (0,0,-6), CompanionSpawn (2,0,8) | Deliberate temporary ending courtyard; final story pending. |

All floor, boundary and building collisions are layer1/mask0 StaticBody3D with box proxies. Trees/fountain/benches are visual-only to avoid snagging. World origin is ground level; floor top can be -0.05m. The connector is not an actual route to Milan. Mission1 owns time/distance rules and can arrive before the final safety barrier. No loop or world streaming is needed for the first 50s drive.
