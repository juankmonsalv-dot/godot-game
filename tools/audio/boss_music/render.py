#!/usr/bin/env python3
"""Renders the boss songs (one minute, one per phase) into game/assets/audio/music/ and adds them to the bank.
Run from anywhere:  python3 tools/audio/boss_music/render.py [borer_1 king_3 ...]   (~30 s per song; needs numpy scipy numba pyloudnorm ffmpeg)
--bank only adds the bank entries. rave.py = voices and mix, songs.py/bosses.py = scores, forms.py = structure of each song."""
import os
os.environ.update(OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", NUMBA_NUM_THREADS="1")
import subprocess
import sys
import tempfile
import zlib
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..")]
MUSIC_DIR = os.path.join(HERE, "..", "..", "..", "game", "assets", "audio", "music")
SAME_SONGS = {"fortress_elite": "fortress"}
# Songs that carry their hooks a little louder than their own mix says.
HOOKS = {"lead": 2.5, "acid": 2.5, "honk": 2.5, "vox": 2.5, "pipe": 2.5, "arp": 2.5, "stab": 2.5, "bass": 1, "lead2": 2.5}


def render(name):
    import numpy as np
    import scipy.io.wavfile
    import bosses, forms, rave, songs
    rave.rng = songs.rng = bosses.rng = forms.rng = np.random.default_rng(zlib.crc32(name.encode()))
    song, levels, depth = forms.build_song(name)
    if bosses.ALL[name].__module__ == "songs":
        levels = {k: v + HOOKS.get(k, 0) for k, v in levels.items()}
    audio = song.mix(levels, depth)
    boss, phase = name.rsplit("_", 1)
    out = os.path.join(MUSIC_DIR, f"music_boss_{boss}_p{phase}.ogg")
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "song.wav")
        scipy.io.wavfile.write(wav, rave.SR, (audio.T * 32767).astype("i2"))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                        "-serial_offset", "1", "-q:a", "2.5", out], check=True)
    return name


def tempo(name):
    import bosses
    return name, bosses.ALL[name]()[0].bpm


def add_to_bank():
    import bank, bosses, forms
    with Pool(4) as pool:
        bpm = dict(pool.map(tempo, bosses.ALL))
    names = {b: b for b in forms.FORM} | SAME_SONGS
    entries = [dict(id=f"music_boss_{boss}_p{p}", streams=[f"music/music_boss_{song}_p{p}.ogg"], bus="Music", volume_db=-6.0, pitch_jitter=0,
                    max_voices=1, min_interval=0, positional=False, loop=True, bpm=bpm[f"{song}_{p}"])
               for boss, song in names.items() for p in (1, 2, 3)]
    print(bank.append(entries), "bank entries added")


if __name__ == "__main__":
    import bosses
    if "--bank" not in sys.argv:
        with Pool(4, maxtasksperchild=3) as pool:
            for done in pool.imap_unordered(render, sys.argv[1:] or list(bosses.ALL)):
                print(done, flush=True)
    add_to_bank()
