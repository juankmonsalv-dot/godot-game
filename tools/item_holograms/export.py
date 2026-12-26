"""Writes the hologram of every item: export.py items.json out_dir [id,id...]"""

import json
import sys
from concurrent.futures import ProcessPoolExecutor

from hologram import holo
from models import MODELS, PAINTED, build
from relief import relief


def export(job):
    seed, item, out = job
    hand_made = item["id"] in MODELS or item["id"] in PAINTED
    surface, light, lightness = build(item["id"]) if hand_made else relief(item)
    holo(surface, item["color"], light, lightness, seed=seed).save(f"{out}/{item['id']}.png")
    return item["id"]


if __name__ == "__main__":
    items = json.load(open(sys.argv[1]))
    only = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    jobs = [(i, item, sys.argv[2]) for i, item in enumerate(items) if only is None or item["id"] in only]
    with ProcessPoolExecutor(4) as pool:
        print(len(list(pool.map(export, jobs))), "holograms")
