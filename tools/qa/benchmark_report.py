#!/usr/bin/env python3
"""Compare real visual-benchmark captures; no third-party Python packages."""
from __future__ import annotations

import argparse
import csv
import json
import math
from pathlib import Path
import re


def number(value: str) -> float:
    match = re.search(r"[-+]?\d+(?:\.\d+)?", value)
    if not match:
        raise ValueError(f"Not a number: {value!r}")
    return float(match.group())


def telemetry(directory: Path) -> dict:
    path = directory / "nvidia_telemetry.csv"
    if not path.exists():
        return {"available": False}
    samples = []
    with path.open(newline="", encoding="utf-8") as stream:
        for row in csv.DictReader(stream, skipinitialspace=True):
            try:
                used_key = next(key for key in row if key.strip().startswith("memory.used"))
                total_key = next(key for key in row if key.strip().startswith("memory.total"))
                utilization_key = next(key for key in row if key.strip().startswith("utilization.gpu"))
                samples.append((number(row[used_key]), number(row[total_key]), number(row[utilization_key])))
            except (StopIteration, TypeError, ValueError):
                continue
    if not samples:
        return {"available": False}
    return {
        "available": True,
        "samples": len(samples),
        "whole_gpu_memory_used_min_mib": min(row[0] for row in samples),
        "whole_gpu_memory_used_peak_mib": max(row[0] for row in samples),
        "gpu_memory_total_mib": max(row[1] for row in samples),
        "gpu_utilization_average_percent": sum(row[2] for row in samples) / len(samples),
        "gpu_utilization_peak_percent": max(row[2] for row in samples),
        "scope": "Whole GPU, including desktop/other applications; not per-process VRAM.",
    }


def load_report(directory: Path) -> dict:
    report = json.loads((directory / "metrics.json").read_text(encoding="utf-8"))
    if report.get("resolution") != [1920, 1080]:
        raise ValueError(f"Native 1080p render target missing: {directory}")
    gpu = report.get("gpu", "")
    if "NVIDIA" not in gpu.upper() or "1650" not in gpu:
        raise ValueError(f"Dedicated GTX1650 evidence missing: {directory}")
    if len(report.get("measurements", [])) != 4:
        raise ValueError(f"Expected four camera measurements: {directory}")
    for measurement in report["measurements"]:
        if measurement.get("frames", 0) < 300 or measurement.get("seconds", 0) < 5:
            raise ValueError(f"Insufficient sample duration: {directory}/{measurement.get('name')}")
        if not math.isfinite(measurement.get("average_fps", math.nan)) or measurement["average_fps"] <= 0:
            raise ValueError(f"Invalid frame measurement: {directory}")
        if not (directory / (measurement["name"] + ".png")).is_file():
            raise ValueError(f"Rendered screenshot missing: {directory}/{measurement['name']}")
    report["external_telemetry"] = telemetry(directory)
    log = (directory / "run.log").read_text(encoding="utf-8") if (directory / "run.log").is_file() else ""
    report["diagnostics"] = [line for line in log.splitlines() if line.startswith("ERROR:") or "SCRIPT ERROR:" in line]
    return report


def compare(baseline: dict, candidate: dict) -> list[dict]:
    if baseline["resolution"] != candidate["resolution"]:
        raise ValueError("Render resolutions do not match")
    baseline_views = {view["name"]: view for view in baseline["measurements"]}
    comparisons = []
    for view in candidate["measurements"]:
        before = baseline_views.get(view["name"])
        if before is None:
            raise ValueError(f"No matching baseline camera: {view['name']}")
        if view.get("motion") != before.get("motion"):
            raise ValueError(f"Camera motion type changed: {view['name']}")
        if view.get("motion") == "stationary":
            a = before.get("camera_global_transform", [])
            b = view.get("camera_global_transform", [])
            if len(a) != 12 or len(b) != 12 or any(abs(x - y) > 0.002 for x, y in zip(a, b)):
                raise ValueError(f"Stationary camera transform changed: {view['name']}")
            if abs(before.get("camera_fov", -1) - view.get("camera_fov", -2)) > 0.001:
                raise ValueError(f"Camera field of view changed: {view['name']}")
        comparisons.append({
            "view": view["name"],
            "baseline_fps": before["average_fps"],
            "candidate_fps": view["average_fps"],
            "fps_change_percent": (view["average_fps"] / before["average_fps"] - 1) * 100,
            "baseline_p95_ms": before["frame_ms_p95"],
            "candidate_p95_ms": view["frame_ms_p95"],
            "candidate_p99_ms": view["frame_ms_p99"],
            "candidate_draw_calls": view["draw_calls_average"],
            "candidate_primitives": view["primitives_average"],
            "candidate_texture_memory_mib": view["texture_memory_peak_bytes"] / 1048576,
        })
    return comparisons


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path("artifacts/visual_upgrade"))
    parser.add_argument("--baseline", default="before/gl_compatibility")
    parser.add_argument("--candidates", nargs="+", default=["after/gl_compatibility", "after/forward_plus"])
    args = parser.parse_args()
    baseline = load_report(args.root / args.baseline)
    result = {"baseline": args.baseline, "gpu": baseline["gpu"], "resolution": baseline["resolution"], "comparisons": {}}
    lines = [
        "# Actual rendering comparison", "",
        f"GPU: {baseline['gpu']}. Render target: 1920×1080, vsync disabled.", "",
        "Camera transforms/FOV for stationary views and sample completeness are checked before comparison.", "",
    ]
    for name in args.candidates:
        candidate = load_report(args.root / name)
        views = compare(baseline, candidate)
        result["comparisons"][name] = {"render_quality": candidate.get("render_quality", {}), "resources": candidate.get("resources", {}), "external_telemetry": candidate["external_telemetry"], "diagnostics": candidate["diagnostics"], "views": views}
        lines += [f"## {name}", "", f"Render quality: `{json.dumps(candidate.get('render_quality', {}), sort_keys=True)}`.", "",
                  "| View | Before FPS | After FPS | Change | p95 ms | p99 ms | Draw calls | Primitives | Texture MiB |",
                  "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
        for view in views:
            lines.append("| {view} | {baseline_fps:.1f} | {candidate_fps:.1f} | {fps_change_percent:+.1f}% | {candidate_p95_ms:.2f} | {candidate_p99_ms:.2f} | {candidate_draw_calls:.0f} | {candidate_primitives:.0f} | {candidate_texture_memory_mib:.1f} |".format(**view))
        external = candidate["external_telemetry"]
        if candidate["diagnostics"]:
            lines += ["", "Completed rendering measurements, but runner reported diagnostics (not a clean pass): " + "; ".join(candidate["diagnostics"])]
        if external["available"]:
            lines += ["", f"Whole-GPU VRAM peak: {external['whole_gpu_memory_used_peak_mib']:.0f}/{external['gpu_memory_total_mib']:.0f} MiB. This includes desktop/other applications."]
        lines += [""]
    lines += ["## Measurement limits", "", "Frame times measure presented-frame wall-clock latency, including CPU, driver and compositor. They are not GPU timestamp-query timings. The ten-second repeatable camera orbit measures rendering motion, not a complete player/driving playthrough. Graphics settings and scene complexity may differ between revisions and are included in each metrics file. Godot memory monitors are engine estimates; a zero monitor can mean the renderer does not report that metric.", ""]
    output = args.root / "comparison.json"
    output.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    (args.root / "comparison.md").write_text("\n".join(lines), encoding="utf-8")
    print("\n".join(lines))
    print(f"Wrote {output} and {args.root / 'comparison.md'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
