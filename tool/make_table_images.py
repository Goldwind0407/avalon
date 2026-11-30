"""Writes assets/images/table/: the cards, role cards and tokens at the size
the browser-drawn table (web/table/) shows them.

The pictures are drawn at 1080x1620; a card on a phone's table is never
shown larger than about 500x750 pixels, and one decoded picture of the full
size takes 7 MB. Opening the table decoded twenty of them at once and held
the screen for most of a second; a phone short of memory also let them go
and decoded them again in the middle of a game.

Run after changing a picture:  python tool/make_table_images.py
(test/table_images_test.dart fails while one is missing).
"""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1] / "assets" / "images"
TARGET = ROOT / "table"
# the longer side, in pixels
LONGEST = {"cards": 1080, "roles": 1080, "tokens": 360}


def make() -> int:
    made = 0
    for folder, longest in LONGEST.items():
        for source in sorted((ROOT / folder).glob("*.webp")):
            target = TARGET / folder / source.name
            if target.exists() and target.stat().st_mtime >= source.stat().st_mtime:
                continue
            image = Image.open(source)
            scale = min(1, longest / max(image.size))
            if scale < 1:
                size = (round(image.width * scale), round(image.height * scale))
                image = image.resize(size, Image.LANCZOS)
            target.parent.mkdir(parents=True, exist_ok=True)
            image.save(target, "WEBP", quality=86, method=6)
            made += 1
    return made


if __name__ == "__main__":
    print(f"{make()} pictures written to {TARGET}")
