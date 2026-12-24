#!/usr/bin/env python3
"""Renders the looping songs of the enemy themes into game/assets/audio/music/.
Run from the repository root:  python3 tools/audio/music/theme_songs.py [function ...]
Optional: --wav <dir> also keeps the unencoded renders. One process per song."""
import os
import re
import subprocess
import sys
import tempfile
import wave
import zlib
from multiprocessing import Pool

import numpy as np

import base_synth as c
from faction_songs import SONGS

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MUSIC_DIR = os.path.join(ROOT, "game", "assets", "audio", "music")
LOUDNESS = -11.0  # LUFS, like the stage music


def write_wav(path, audio):
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(c.SR)
        w.writeframes((np.clip(audio.T, -1, 1) * 32767).astype("<i2").tobytes())


def loudness(path):
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=framelog=quiet", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])


def render(job):
    name, song, keep = job
    c.rng = np.random.default_rng(zlib.crc32(song.__name__.encode()))
    audio = song()
    audio = audio / np.max(np.abs(audio)) * .9
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(keep or tmp, song.__name__ + ".wav")
        write_wav(path, audio)
        gain = 10 ** ((LOUDNESS - loudness(path)) / 20)
        # Soft clip instead of a limiter: no state, so the loop point stays seamless.
        audio = np.tanh(audio * gain * 1.1) / np.tanh(1.1 * 1.6) * .95
        write_wav(path, np.clip(audio, -.97, .97))
        out = os.path.join(MUSIC_DIR, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                        "-serial_offset", "1", "-q:a", "4", out], check=True)
        return "%-28s %-20s %5.1f s  %.1f LUFS  %d KB" % (name, song.__name__, audio.shape[1] / c.SR, loudness(path), os.path.getsize(out) // 1024)


if __name__ == "__main__":
    args = sys.argv[1:]
    keep = args.pop(args.index("--wav") + 1) if "--wav" in args else None
    wanted = [a for a in args if a != "--wav"]
    jobs = [(bank_id + ("__" + "bcd"[i - 1] if i else ""), song, keep) for bank_id, songs in SONGS.items() for i, song in enumerate(songs)
            if not wanted or song.__name__ in wanted]
    with Pool(4) as pool:
        for line in pool.imap(render, jobs):
            print(line, flush=True)
