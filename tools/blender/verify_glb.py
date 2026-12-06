#!/usr/bin/env python3
"""Validate GLB structure, embedded buffers/images and recorded processing hashes."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import struct


def verify(path: Path) -> dict:
    payload = path.read_bytes()
    magic, version, length = struct.unpack_from("<4sII", payload)
    assert magic == b"glTF" and version == 2 and length == len(payload), path
    cursor = 12
    chunks = {}
    while cursor < length:
        size, kind = struct.unpack_from("<I4s", payload, cursor)
        cursor += 8
        assert cursor + size <= length, "Truncated GLB chunk"
        chunks[kind] = payload[cursor:cursor + size]
        cursor += size
    assert cursor == length and b"JSON" in chunks and b"BIN\x00" in chunks
    document = json.loads(chunks[b"JSON"].rstrip(b" \x00"))
    binary = chunks[b"BIN\x00"]
    assert document.get("asset", {}).get("version") == "2.0"
    for buffer in document.get("buffers", []):
        assert "uri" not in buffer, "External GLB buffer dependency"
        assert buffer["byteLength"] <= len(binary)
    views = document.get("bufferViews", [])
    for view in views:
        assert view.get("buffer", 0) == 0
        assert view.get("byteOffset", 0) + view["byteLength"] <= len(binary)
    for image in document.get("images", []):
        assert "uri" not in image and "bufferView" in image, "External image dependency"
        assert 0 <= image["bufferView"] < len(views)
        view = views[image["bufferView"]]
        offset = view.get("byteOffset", 0)
        data = binary[offset:offset + view["byteLength"]]
        if data.startswith(b"\x89PNG\r\n\x1a\n"):
            width, height = struct.unpack_from(">II", data, 16)
            maximum = 512 if "_lod1" in path.stem else 1024
            assert max(width, height) <= maximum, f"Embedded image exceeds {maximum}px: {width}x{height}"
    tris = 0
    accessors = document.get("accessors", [])
    for mesh in document.get("meshes", []):
        for primitive in mesh["primitives"]:
            assert primitive.get("mode", 4) == 4, "Non-triangle output geometry"
            assert "POSITION" in primitive["attributes"]
            if "indices" in primitive:
                count = accessors[primitive["indices"]]["count"]
                assert count % 3 == 0
                tris += count // 3
            else:
                tris += accessors[primitive["attributes"]["POSITION"]]["count"] // 3
    assert tris > 0
    for material in document.get("materials", []):
        assert material.get("alphaMode", "OPAQUE") != "BLEND", "Expensive blended foliage not allowed"
    return {"path": str(path), "triangles": tris, "meshes": len(document.get("meshes", [])),
            "materials": len(document.get("materials", [])), "images": len(document.get("images", [])),
            "bytes": len(payload), "sha256": hashlib.sha256(payload).hexdigest()}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, default=Path(__file__).resolve().parents[2] / "assets_source/model_processing.json")
    parser.add_argument("paths", type=Path, nargs="+")
    args = parser.parse_args()
    expected = {}
    root = Path(__file__).resolve().parents[2]
    if args.report.is_file():
        for model in json.loads(args.report.read_text())["models"]:
            for output in model["outputs"]:
                expected[(root / output["path"]).resolve()] = output
    for path in args.paths:
        result = verify(path)
        if path.resolve() in expected:
            record = expected[path.resolve()]
            assert result["sha256"] == record["sha256"], "Model hash differs from processing report"
            assert result["triangles"] == record["triangles"], "Model triangles differ from processing report"
            assert result["bytes"] == record["size"], "Model size differs from processing report"
        print(json.dumps(result))


if __name__ == "__main__":
    main()
