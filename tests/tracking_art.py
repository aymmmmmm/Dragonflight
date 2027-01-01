"""Check the 10.1 minimap tracking sheet, or repack its original BGRA rows with --write."""
import csv
import hashlib
from pathlib import Path
import struct
import sys

addon = Path(__file__).resolve().parents[1]
base = addon.parents[2]
ref = base / "_references/dragonflight_ui"
target = addon / "media/tex/minimap/tracking.tga"


def sheet():
    raw = (ref / "_wtl_extract/interface/hud/uiminimap2x.blp").read_bytes()
    manifest = (base / "_tools/wow.tools.local/manifests/10.1.0.50000.wtlm").read_bytes()
    magic, version, count = struct.unpack_from("<4sII", manifest)
    assert magic == b"WTLM" and version == 1 and len(manifest) == 24 + 20 * count
    key = next(k for i, k in struct.iter_unpack("<I16s", memoryview(manifest)[24:]) if i == 4618666)
    assert hashlib.md5(raw).digest() == key and raw[:4] == b"BLP2" and raw[8] == 3
    width, height, offset = struct.unpack_from("<III", raw, 12)
    assert (width, height) == (512, 1024)
    with (ref / "db2_csv/UiTextureAtlas.csv").open(encoding="utf-8-sig") as src:
        atlas = next(row for row in csv.DictReader(src) if row["ID"] == "1995")
        assert atlas["FileDataID"] == "4618666"
    with (ref / "db2_csv/UiTextureAtlasMember.csv").open(encoding="utf-8-sig") as src:
        members = {int(row["ID"]): row for row in csv.DictReader(src)}

    # Uncompressed top-down TGA. Keep the source's one-pixel filter margin.
    pixels = bytearray(128 * 64 * 4)
    for member, x, y, w, h in ((14953, 1, 1, 39, 38), (14969, 43, 1, 30, 28),
                               (14967, 43, 32, 32, 30), (14968, 77, 1, 30, 28)):
        row = members[member]
        left, top, right, bottom = (int(row["Committed"+side]) for side in ("Left", "Top", "Right", "Bottom"))
        assert row["UiTextureAtlasID"] == atlas["ID"] and (right-left, bottom-top) == (w, h)
        assert 0 < left < right < width and 0 < top < bottom < height
        for dy in range(-1, h+1):
            start = offset + ((top+dy)*width + left-1)*4
            dest = ((y+dy)*128 + x-1)*4
            pixels[dest:dest+(w+2)*4] = raw[start:start+(w+2)*4]
    return struct.pack("<BBB9xHHBB", 0, 0, 2, 128, 64, 32, 40) + pixels


if __name__ == "__main__":
    expected = sheet()
    if "--write" in sys.argv:
        target.write_bytes(expected)
    assert target.read_bytes() == expected, target
    print("PASS: minimap tracking background, normal, pushed and hover match build 50000")
