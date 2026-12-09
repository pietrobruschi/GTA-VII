#!/usr/bin/env python3
"""Prepare explicitly supplied private-game voice clips using local FFmpeg only.

No source file is modified or copied into Git. Runtime PCM WAV derivatives are
included with exact provenance. --verify-only needs no original Downloads files.
"""
from __future__ import annotations

import argparse
import array
import hashlib
import json
import math
from pathlib import Path
import subprocess
import sys
import wave

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "assets_source/audio/character_voice_manifest.json"
OUTPUT = ROOT / "game/audio/voice"
RATE = 44100
TARGET_DBFS = -3.0
FADE_IN_SECONDS = 0.005
FADE_OUT_SECONDS = 0.010
# These explicit cuts remove observed silent padding, with a speech margin.
# miao: first sound ~0.800s; multi: trailing silence starts ~2.458s.
CLIPS = (
    ("miao", "miao .m4a", 0.740, None),
    ("multi_miao", "miamiaomiaomiao.m4a", 0.000, 2.540),
    ("yuppi", "yuppi.m4a", 0.000, None),
)
PROCESSING_VERSION = 1


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def stats(samples: array.array) -> dict:
    peak = max(abs(value) for value in samples)
    rms = math.sqrt(sum(float(value) ** 2 for value in samples) / len(samples))
    return {
        "peak": peak / 32767.0,
        "peak_dbfs": 20 * math.log10(max(peak / 32767.0, 1e-12)),
        "rms": rms / 32767.0,
        "clipped_samples": sum(abs(value) >= 32767 for value in samples),
    }


def verify(manifest: dict) -> None:
    if manifest.get("processing_version") != PROCESSING_VERSION:
        raise ValueError("Unsupported voice processing version")
    if {a["id"] for a in manifest["assets"]} != {clip[0] for clip in CLIPS}:
        raise ValueError("Voice manifest must contain exactly the three supplied clips")
    for asset in manifest["assets"]:
        path = ROOT / asset["path"]
        data = path.read_bytes()
        if len(data) != asset["size"] or sha256(data) != asset["sha256"]:
            raise ValueError(f"Voice derivative failed integrity: {path.name}")
        with wave.open(str(path), "rb") as wav:
            if (wav.getnchannels(), wav.getsampwidth(), wav.getframerate()) != (1, 2, RATE):
                raise ValueError(f"Unexpected PCM format: {path.name}")
            samples = array.array("h", wav.readframes(wav.getnframes()))
            if sys.byteorder != "little":
                samples.byteswap()
            measured = stats(samples)
            if measured["clipped_samples"] or measured["peak"] > 0.709:
                raise ValueError(f"Voice derivative lacks headroom: {path.name}")
            if len(samples) != asset["samples"] or measured["rms"] < 0.005:
                raise ValueError(f"Empty or changed voice derivative: {path.name}")
    print("VOICE INTEGRITY: 3 supplied clips, SHA256/size/mono PCM/headroom verified")


def build(source_dir: Path, force: bool) -> None:
    cached = json.loads(MANIFEST.read_text()) if MANIFEST.is_file() else None
    generator_hash = sha256(Path(__file__).read_bytes())
    source_hashes = {cue: sha256((source_dir / name).read_bytes()) for cue, name, _, _ in CLIPS}
    if not force and cached and cached.get("processing_version") == PROCESSING_VERSION and cached.get("generator_sha256") == generator_hash:
        if all(a["source_sha256"] == source_hashes.get(a["id"]) for a in cached["assets"]):
            try:
                verify(cached)
                print("Voice outputs already current; no redundant conversion")
                return
            except (OSError, ValueError, KeyError, wave.Error):
                pass
    OUTPUT.mkdir(parents=True, exist_ok=True)
    assets = []
    ffmpeg_version = subprocess.check_output(["ffmpeg", "-version"], text=True).splitlines()[0]
    for cue, name, trim_start, trim_end in CLIPS:
        source = source_dir / name
        probe = json.loads(subprocess.check_output([
            "ffprobe", "-v", "error", "-show_entries",
            "format=duration,size:stream=codec_name,sample_rate,channels", "-of", "json", str(source)
        ], text=True))
        trim = f"atrim=start={trim_start:.3f}" + (f":end={trim_end:.3f}" if trim_end else "")
        filters = trim + ",asetpts=PTS-STARTPTS,aformat=channel_layouts=mono"
        command = ["ffmpeg", "-v", "error", "-i", str(source), "-map_metadata", "-1",
                   "-af", filters, "-ar", str(RATE), "-ac", "1", "-f", "f32le", "pipe:1"]
        decoded = array.array("f", subprocess.check_output(command))
        if sys.byteorder != "little":
            decoded.byteswap()
        fade_in = round(FADE_IN_SECONDS * RATE)
        fade_out = round(FADE_OUT_SECONDS * RATE)
        for index in range(len(decoded)):
            decoded[index] *= min(1.0, index / fade_in, (len(decoded) - 1 - index) / fade_out)
        peak = max(abs(value) for value in decoded)
        if peak < 0.0001:
            raise ValueError(f"Source has no usable sound: {name}")
        gain = 10 ** (TARGET_DBFS / 20) / peak
        pcm = array.array("h", (round(value * gain * 32767) for value in decoded))
        measurement = stats(pcm)
        if sys.byteorder != "little":
            pcm.byteswap()
        destination = OUTPUT / f"{cue}.wav"
        with wave.open(str(destination), "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(RATE)
            wav.writeframes(pcm.tobytes())
        data = destination.read_bytes()
        assets.append({
            "id": cue,
            "kind": "audio",
            "source": "explicitly-user-supplied-local-recording",
            "source_filename": name,
            "source_sha256": source_hashes[cue],
            "source_size": source.stat().st_size,
            "source_probe": probe,
            "license": "user-provided-private-game-use",
            "authorization": "User explicitly requested these three recordings as character/game event sounds on 9 December 2026.",
            "path": str(destination.relative_to(ROOT)),
            "sha256": sha256(data),
            "size": len(data),
            "samples": len(decoded),
            "duration_seconds": len(decoded) / RATE,
            "trim_start_seconds": trim_start,
            "trim_end_seconds": trim_end,
            "decoded_peak_before_gain": peak,
            "applied_gain_db": 20 * math.log10(gain),
            "ffmpeg_filter": filters,
            "measurement": measurement,
        })
        print(f"Prepared {cue}: {len(decoded) / RATE:.3f}s, {len(data):,} bytes, peak {measurement['peak_dbfs']:.2f}dBFS")
    manifest = {
        "version": 1,
        "processing_version": PROCESSING_VERSION,
        "generator": "tools/audio/prepare_character_voice.py",
        "generator_sha256": generator_hash,
        "recorded_on": "2026-12-09",
        "notice": "Authorized private-game derivatives of the user's three local recordings. No CC0 claim, downloaded source, synthesized imitation, voice cloning or third-party transmission. Original M4A files remain unchanged outside the repository.",
        "format": "PCM16 little-endian mono WAV",
        "sample_rate_hz": RATE,
        "target_peak_dbfs": TARGET_DBFS,
        "fade_in_seconds": FADE_IN_SECONDS,
        "fade_out_seconds": FADE_OUT_SECONDS,
        "processing": "Explicit silent-padding trims; local FFmpeg mono decode/resample; linear 5ms/10ms edge fades; single constant peak normalization gain; PCM16 WAV. No time/pitch changes or compression.",
        "ffmpeg_version": ffmpeg_version,
        "regeneration": "python3 tools/audio/prepare_character_voice.py --source-dir <local Telegram Desktop directory>",
        "offline_verification": "python3 tools/audio/prepare_character_voice.py --verify-only",
        "assets": assets,
    }
    MANIFEST.write_text(json.dumps(manifest, indent=2) + "\n")
    verify(manifest)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=Path.home() / "Downloads/Telegram Desktop")
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()
    if args.verify_only:
        verify(json.loads(MANIFEST.read_text()))
    else:
        build(args.source_dir, args.force)


if __name__ == "__main__":
    main()
