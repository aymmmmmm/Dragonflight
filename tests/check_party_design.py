"""Read-only comparison against the approved 10.1 design, independent of the BLP converter."""
import base64
from io import BytesIO
from pathlib import Path
import re
import sys

from PIL import Image


addon = Path(__file__).resolve().parents[1]
design = (Path(sys.argv[1]) if len(sys.argv)>1 else addon.parents[2] / "设计稿") / "DFUI-小队框体10.1" / "小队框体.html"
html = design.read_text(encoding="utf8")
output = addon / "media" / "tex" / "unitframes" / "party"


def source(selector):
    pattern = re.escape(selector + "{") + r"[^{}]*?data:image/png;base64,([a-zA-Z0-9+/=]+)"
    data = re.search(pattern, html)
    assert data, selector
    return Image.open(BytesIO(base64.b64decode(data.group(1))))


def asset(name, size):
    im = Image.open(output / (name + ".tga"))
    assert im.mode == "RGBA" and im.size == size, name
    return im


def compare(name, image, x, y, w, h, expected):
    for j in range(h):
        for i in range(w):
            actual = image.getpixel((x + i, y + j))
            target = expected(i, j)
            assert actual == target, (name, i, j, actual, target)
    print("PASS", name, w * h, "RGBA pixels")


def check_bars():
    atlas = source(".fx")
    for name, x, y in (("health", 1, 167), ("mana", 1, 191), ("rage", 153, 191),
                       ("energy", 70, 179), ("focus", 146, 179)):
        hp = name == "health"
        w, h, u, v = (70, 10, 29, 3) if hp else (74, 7, 27, 4)
        mask = source(".hm" if hp else ".mm")

        def expected(i, j):
            r, g, b, alpha = atlas.getpixel((x + i, y + j))
            opacity = mask.getpixel((u + i, v + j))[3]
            return r, g, b, round(alpha * opacity / 255)

        compare(name, asset(name, (128, 16)), u, v, w, h, expected)


if __name__ == "__main__":
    for key, css in (("frame", ".fx"), ("disconnect", ".off")):
        original = source(css)
        compare(key, asset(key, original.size), 0, 0, original.width, original.height,
                lambda x, y: original.getpixel((x, y)))
    check_bars()
    icons = asset("icons", (128, 64))
    units = source(".unit")
    compare("leader", icons, 1, 1, 16, 16, lambda x, y: units.getpixel((129 + x, 471 + y)))
    compare("alliance", icons, 19, 1, 28, 41, lambda x, y: units.getpixel((123 + x, 420 + y)))
