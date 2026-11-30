"""Writes assets/voice/recorded.txt: which voice pieces have a recording.

One line per voice: its folder name, then the ids of its pieces, sorted
("chen v00037146 v000419b6 ..."). The game reads this small file instead of
Flutter's list of every asset, which with twenty thousand clips took the
browser half a second to read in the middle of a game.

Run after adding or removing recordings:  python tool/voice/index_voices.py
(test/bot_voices_test.dart fails while the file is out of date).
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "assets" / "voice"


def index() -> str:
    lines = []
    for folder in sorted(p for p in ROOT.iterdir() if p.is_dir()):
        ids = sorted(f.stem for f in folder.glob("*.mp3"))
        if ids:
            lines.append(" ".join([folder.name, *ids]))
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    target = ROOT / "recorded.txt"
    target.write_text(index(), encoding="utf-8", newline="\n")
    print(f"{target}: {sum(len(l.split()) - 1 for l in index().splitlines())} pieces")
