#!/usr/bin/env python3
"""Prepare the supplied local clip for Godot; synthesize an original snare roll."""
import argparse
from array import array
import hashlib
import json
import math
from pathlib import Path
import random
import subprocess
import wave

ROOT = Path(__file__).resolve().parents[2]
VIDEO = ROOT / "game/assets/video/finale.ogv"
ROLL = ROOT / "game/audio/finale/drumroll.wav"
MANIFEST = ROOT / "assets_source/finale_media_manifest.json"
SETTINGS = {"video_codec": "libtheora", "audio_codec": "libvorbis", "resolution": "1280x720", "fps": 30, "fade_seconds": 2.0, "drumroll_seconds": 2.0, "recipe_version": 1}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def probe(path):
    return json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-show_format", "-show_streams", "-of", "json", str(path)], text=True))


def drumroll():
    """Deterministic noise/tonal snare hits accelerating into a crescendo."""
    rate, seconds = 44100, SETTINGS["drumroll_seconds"]
    samples = [0.0] * round(rate * seconds)
    rng = random.Random(20261216)
    onset = 0.0
    while onset < seconds - 0.08:
        progress = onset / seconds
        strength = 0.16 + 0.64 * progress
        previous = 0.0
        for offset in range(round(0.13 * rate)):
            at = round(onset * rate) + offset
            if at >= len(samples):
                break
            t = offset / rate
            noise = rng.uniform(-1.0, 1.0)
            high = noise - previous * 0.72
            previous = noise
            envelope = min(1.0, t * 1800) * math.exp(-t * 44)
            samples[at] += strength * envelope * (high * 0.77 + math.sin(math.tau * 185 * t) * 0.23)
        onset += 1.0 / (9.0 + 13.0 * progress)
    peak = max(abs(value) for value in samples)
    pcm = array("h", (round(value / peak * 24500 * min(1.0, (len(samples) - i) / (rate * 0.07))) for i, value in enumerate(samples)))
    import sys
    if sys.byteorder != "little":
        pcm.byteswap()
    ROLL.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(ROLL), "wb") as stream:
        stream.setparams((1, 2, rate, len(pcm), "NONE", "not compressed"))
        stream.writeframes(pcm.tobytes())


def prepare(source):
    source = source.expanduser().resolve(strict=True)
    source_hash = sha(source)
    if MANIFEST.exists():
        previous = json.loads(MANIFEST.read_text())
        files = previous.get("files", [])
        if previous.get("source_sha256") == source_hash and previous.get("settings") == SETTINGS and files and all((ROOT / entry["path"]).exists() and sha(ROOT / entry["path"]) == entry["sha256"] for entry in files):
            print("Verified cached finale video and drumroll; no transcoding needed.")
            return
    info = probe(source)
    seconds = float(info["format"]["duration"])
    if seconds <= SETTINGS["fade_seconds"] * 2:
        raise ValueError("The supplied clip must be longer than its two fades")
    fade_out = seconds - SETTINGS["fade_seconds"]
    VIDEO.parent.mkdir(parents=True, exist_ok=True)
    temporary = VIDEO.with_suffix(".partial.ogv")
    command = ["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-i", str(source), "-map", "0:v:0", "-map", "0:a:0?", "-vf", f"fps=30,scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,setsar=1,fade=t=in:st=0:d=2,fade=t=out:st={fade_out:.6f}:d=2", "-af", f"afade=t=in:st=0:d=2,afade=t=out:st={fade_out:.6f}:d=2", "-c:v", "libtheora", "-q:v", "7", "-pix_fmt", "yuv420p", "-c:a", "libvorbis", "-q:a", "5", "-ar", "48000", "-ac", "2", "-map_metadata", "-1", str(temporary)]
    subprocess.run(command, check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-i", str(temporary), "-f", "null", "-"], check=True)
    temporary.replace(VIDEO)
    drumroll()
    output = probe(VIDEO)
    manifest = {
        "license": "user-provided-private-use",
        "authorization": "User explicitly supplied this local video for the game's final sequence; no upload or public distribution.",
        "source_filename": source.name, "source_sha256": source_hash, "source_size": source.stat().st_size,
        "source_duration_seconds": seconds, "output_duration_seconds": float(output["format"]["duration"]),
        "settings": SETTINGS,
        "processing": "Original clip retained in full; 30fps Theora/Vorbis derivative with two-second visual and audio fades at both ends. Original two-second synthesized snare roll is played before the clip by the pausable ending panel.",
        "files": [{"path": str(p.relative_to(ROOT)), "sha256": sha(p), "size": p.stat().st_size, "license": "original-project-audio" if p == ROLL else "user-provided-private-use"} for p in (VIDEO, ROLL)],
    }
    MANIFEST.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
    print(f"Prepared {VIDEO.relative_to(ROOT)}: {float(output['format']['duration']):.3f}s; fades 0–2s and {fade_out:.3f}–{seconds:.3f}s.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    prepare(parser.parse_args().source)
