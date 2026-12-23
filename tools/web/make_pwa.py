#!/usr/bin/env python3
"""Turns a Godot web export into an installable app that works offline.

    python3 tools/web/make_pwa.py build/web

Run it right after `godot --export-release Web`. It adds the manifest, the icons, pwa.js and
sw.js (with the hash of every file) and links them from index.html. Needs Pillow.
"""
import hashlib
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ICONS = ROOT / "game/assets/icon"
TEMPLATES = Path(__file__).resolve().parent / "pwa"
NAME = "Proyecto Oleada"
BACKGROUND = "#0a0c22"
HEAD = f"""<link rel="manifest" href="manifest.webmanifest">
<link rel="apple-touch-icon" href="icon-180.png">
<meta name="theme-color" content="{BACKGROUND}">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="apple-mobile-web-app-title" content="Oleada">
<script src="pwa.js" defer></script>
"""


def write_icons(build: Path) -> None:
    icon = Image.open(ICONS / "icon.png").convert("RGB")
    for side in (180, 192, 512):
        icon.resize((side, side), Image.Resampling.LANCZOS).save(build / f"icon-{side}.png")
    maskable = Image.open(ICONS / "background.png").convert("RGBA")
    maskable.alpha_composite(Image.open(ICONS / "foreground.png").convert("RGBA"))
    maskable.convert("RGB").resize((512, 512), Image.Resampling.LANCZOS).save(build / "icon-maskable-512.png")


def write_manifest(build: Path) -> None:
    def entry(name: str, side: int, purpose: str) -> dict:
        return {"src": name, "sizes": f"{side}x{side}", "type": "image/png", "purpose": purpose}

    manifest = {
        "id": "./", "start_url": "./", "scope": "./",
        "name": NAME, "short_name": "Oleada", "lang": "es",
        "display": "fullscreen", "orientation": "landscape",
        "background_color": BACKGROUND, "theme_color": BACKGROUND,
        "icons": [
            entry("icon-192.png", 192, "any"),
            entry("icon-512.png", 512, "any"),
            entry("icon-maskable-512.png", 512, "maskable"),
        ],
    }
    (build / "manifest.webmanifest").write_text(json.dumps(manifest, ensure_ascii=False, indent=1), encoding="utf-8")


def main() -> None:
    build = Path(sys.argv[1])
    index = build / "index.html"
    html = index.read_text(encoding="utf-8")
    if "manifest.webmanifest" in html:
        sys.exit("make_pwa: this build already went through here; export it again")
    if "</head>" not in html:
        sys.exit("make_pwa: index.html has no </head>")
    index.write_text(html.replace("</head>", HEAD + "</head>", 1), encoding="utf-8")
    write_icons(build)
    write_manifest(build)
    (build / "pwa.js").write_bytes((TEMPLATES / "pwa.js").read_bytes())
    files = {
        path.relative_to(build).as_posix(): hashlib.sha256(path.read_bytes()).hexdigest()
        for path in sorted(build.rglob("*")) if path.is_file() and path.name != "sw.js"
    }
    worker = (TEMPLATES / "sw.js").read_text(encoding="utf-8")
    (build / "sw.js").write_text(worker.replace("/*FILES*/{}", json.dumps(files, indent="\t")), encoding="utf-8")
    print(f"make_pwa: {len(files)} files available offline")


if __name__ == "__main__":
    main()
