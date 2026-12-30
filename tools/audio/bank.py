"""Appends sounds to game/data/audio/sound_bank.tres without renumbering what is there
(regenerating the whole bank changes every id and conflicts with other branches)."""

import os
import re

BANK_PATH = os.path.join(os.path.dirname(__file__), "..", "..", "game", "data", "audio", "sound_bank.tres")


def append(entries) -> int:
    """entries: dicts with id, streams (paths under assets/audio/), volume_db, pitch_jitter,
    max_voices, min_interval and optionally bus, positional, loop, bpm. Ids already in the bank are skipped."""
    with open(BANK_PATH, encoding="utf-8") as source:
        text = source.read()
    ext, sub, refs = [], [], []
    for e in entries:
        if f'id = &"{e["id"]}"' in text:
            continue
        streams, files = [], []
        for stream in e["streams"]:
            path = "res://assets/audio/" + stream
            if stream.startswith("music/"):
                files.append(f'"{path}"')  # songs are kept as paths and loaded when they play
                continue
            known = re.search(r'path="%s" id="([^"]+)"' % re.escape(path), text + "".join(ext))
            key = known[1] if known else "s_" + os.path.splitext(os.path.basename(stream))[0]
            if not known:
                kind = "AudioStreamOggVorbis" if stream.endswith(".ogg") else "AudioStreamWAV"
                ext.append(f'[ext_resource type="{kind}" path="{path}" id="{key}"]\n')
            streams.append(f'ExtResource("{key}")')
        audio = (f'files = PackedStringArray({", ".join(files)})' if files
                 else f'streams = Array[AudioStream]([{", ".join(streams)}])')
        sub.append(f'[sub_resource type="Resource" id="d_{e["id"]}"]\nscript = ExtResource("data_script")\nid = &"{e["id"]}"\n'
                   f'{audio}\nbus = &"{e.get("bus", "SFX")}"\nvolume_db = {float(e["volume_db"])}\n'
                   f'pitch_jitter = {float(e["pitch_jitter"])}\nmax_voices = {e["max_voices"]}\nmin_interval = {float(e["min_interval"])}\n'
                   f'positional = {"true" if e.get("positional", True) else "false"}\n' + ("loop = true\n" if e.get("loop") else "")
                   + (f'bpm = {float(e["bpm"])}\n' if e.get("bpm") else "") + "\n")
        refs.append(f', SubResource("d_{e["id"]}")')
    if not refs:
        return 0
    cut = text.index("\n", text.rindex("[ext_resource")) + 1
    text = text[:cut] + "".join(ext) + text[cut:]
    text = text.replace("\n[resource]\n", "\n" + "".join(sub) + "[resource]\n")
    end = text.rindex("])")
    text = text[:end] + "".join(refs) + text[end:]
    text = re.sub(r"load_steps=(\d+)", lambda m: "load_steps=%d" % (int(m[1]) + len(ext) + len(sub)), text, count=1)
    with open(BANK_PATH, "w", encoding="utf-8") as out:
        out.write(text)
    return len(refs)
