#!/usr/bin/env python3
"""Verify included release media hashes, decoder integrity, fades and drum audio."""
from array import array
import argparse
import hashlib
import json
import math
from pathlib import Path
import subprocess
import sys
import wave

ROOT = Path(__file__).resolve().parents[2]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def verify(source=None):
    media = json.loads((ROOT / 'assets_source/finale_media_manifest.json').read_text())
    content = json.loads((ROOT / 'assets_source/final_content_manifest.json').read_text())
    for item in content['assets'] + media['files']:
        path = ROOT / item['path']
        assert path.stat().st_size == item['size'] and sha(path) == item['sha256'], item['path']
        if 'source_sha256' in item:
            assert item['source_sha256'] == item['sha256']
    video = ROOT / 'game/assets/video/finale.ogv'
    info = json.loads(subprocess.check_output(['ffprobe','-v','error','-show_format','-show_streams','-of','json',str(video)], text=True))
    picture = next(s for s in info['streams'] if s['codec_type'] == 'video')
    sound = next(s for s in info['streams'] if s['codec_type'] == 'audio')
    assert picture['codec_name'] == 'theora' and sound['codec_name'] == 'vorbis'
    assert (picture['width'],picture['height'],picture['r_frame_rate']) == (1280,720,'30/1')
    assert abs(float(info['format']['duration']) - media['source_duration_seconds']) < 0.1
    # Decode every video frame and audio packet. A one-pixel image records the
    # actual mean luminance at each instant; both ends must fade to black.
    means = list(subprocess.check_output(['ffmpeg','-v','error','-i',str(video),'-an','-vf','scale=1:1,format=gray','-f','rawvideo','-']))
    subprocess.run(['ffmpeg','-v','error','-i',str(video),'-vn','-f','null','-'],check=True)
    assert len(means) >= 580 and means[0] <= 2 and means[-1] <= 4 and max(means[70:500]) > 50
    if source:
        assert sha(source) == media['source_sha256'], 'Supplied source video changed'
        originals = list(subprocess.check_output(['ffmpeg','-v','error','-i',str(source),'-an','-vf','fps=30,scale=1:1,format=gray','-f','rawvideo','-']))
        # Compare matching content during the two fades, allowing conversion
        # rounding and the source's variable frame rate at 60fps.
        assert 0.30 < means[30] / max(originals[30],1) < 0.70
        remaining = media['source_duration_seconds'] - 18.5
        ratio = means[555] / max(originals[555],1)
        assert abs(ratio - remaining / 2.0) < 0.20
    with wave.open(str(ROOT / 'game/audio/finale/drumroll.wav'),'rb') as stream:
        assert stream.getnchannels() == 1 and stream.getsampwidth() == 2
        assert abs(stream.getnframes()/stream.getframerate() - 2.0) < 0.001
        pcm = array('h',stream.readframes(stream.getnframes()))
    if sys.byteorder != 'little':
        pcm.byteswap()
    def rms(values):
        return math.sqrt(sum(x*x for x in values)/len(values))
    assert max(abs(x) for x in pcm) < 32767
    assert rms(pcm[-len(pcm)//3:]) > rms(pcm[:len(pcm)//3]) * 1.8
    report={'assets_verified':7,'video_frames_decoded':len(means),'video_seconds':float(info['format']['duration']),'video_resolution':[1280,720],'video_fps':30,'fade_seconds':2,'first_frame_luminance':means[0],'last_frame_luminance':means[-1],'drumroll_seconds':2,'drumroll_peak':max(abs(x) for x in pcm),'source_video_verified':source is not None}
    print(json.dumps(report,indent=2))


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--video-source',type=Path)
    verify(parser.parse_args().video_source)
