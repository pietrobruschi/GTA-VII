#!/usr/bin/env python3
"""Reproduce anchor manifest; optionally cache one small OSM query (not gameplay)."""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import sys
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
RADIUS_M = 6_378_137.0
ANCHORS = {"village": (45.816235, 9.519984), "piazza": (45.478115, 9.226888)}


def manifest() -> dict:
    places = {}
    for name, (lat, lon) in ANCHORS.items():
        lat_radius = math.degrees(120.0 / RADIUS_M)
        lon_radius = math.degrees(120.0 / (RADIUS_M * math.cos(math.radians(lat))))
        places[name] = {
            "anchor_latitude": lat,
            "anchor_longitude": lon,
            "proposed_overpass_bounds_south_west_north_east": [
                round(lat - lat_radius, 9), round(lon - lon_radius, 9),
                round(lat + lat_radius, 9), round(lon + lon_radius, 9),
            ],
            "current_geometry_source": "original_synthetic_fallback",
            "osm_used": False,
            "elevation_verified": False,
        }
    return {
        "version": 1,
        "source_of_anchors": "CODEX_MASTER_PROMPT.md, user-provided",
        "coordinate_reference_system": "WGS84 latitude/longitude in degrees",
        "earth_radius_m": RADIUS_M,
        "transform": {"x": "R*cos(lat0)*radians(lon-lon0)", "z": "-R*radians(lat-lat0)", "y": "0; unverified"},
        "places": places,
    }


def fetch(place: str, refresh: bool) -> int:
    target = ROOT / "geodata" / f"{place}.osm.json"
    if target.exists() and not refresh:
        print(f"Using existing cache {target.relative_to(ROOT)}")
        return 0
    bounds = manifest()["places"][place]["proposed_overpass_bounds_south_west_north_east"]
    bbox = ",".join(str(value) for value in bounds)
    query = f"[out:json][timeout:15];(way[highway]({bbox});way[building]({bbox}););out geom;"
    request = urllib.request.Request(
        "https://overpass-api.de/api/interpreter",
        data=urllib.parse.urlencode({"data": query}).encode("utf-8"),
        headers={"User-Agent": "GrandThesisAuto-private-blockout/1.0"},
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            data = json.loads(response.read(8_000_000).decode("utf-8"))
        if not isinstance(data.get("elements"), list):
            raise ValueError("OSM response missing elements")
    except (OSError, urllib.error.URLError, ValueError) as error:
        print(f"OSM cache unavailable: {error}. Synthetic fallback remains playable.", file=sys.stderr)
        return 1
    target.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print(f"Cached {len(data['elements'])} ways in {target.relative_to(ROOT)}. Not imported into gameplay.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fetch-osm", choices=ANCHORS)
    parser.add_argument("--refresh", action="store_true")
    args = parser.parse_args()
    target = ROOT / "geodata" / "anchors.json"
    target.write_text(json.dumps(manifest(), indent=2) + "\n", encoding="utf-8")
    print(f"Wrote deterministic {target.relative_to(ROOT)} (original synthetic fallback).")
    return fetch(args.fetch_osm, args.refresh) if args.fetch_osm else 0


if __name__ == "__main__":
    raise SystemExit(main())
