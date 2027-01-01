"""Check the 10.1 HUD regions against build 50000. Use --write to repack the TGA files."""
import csv
import hashlib
from pathlib import Path
import struct
import sys

ADDON = Path(__file__).resolve().parents[1]
PROJECT = ADDON.parents[2]


def tables(ref, name):
    with (ref / "db2_csv" / (name + ".csv")).open(encoding="utf-8-sig") as f:
        return {int(row["ID"]): row for row in csv.DictReader(f)}


def verify(addon=ADDON, project=PROJECT, write=False):
    tex = addon / "media/tex"
    ref = project / "_references/dragonflight_ui"
    hud = ref / "_wtl_extract/interface/hud"
    atlas = tables(ref, "UiTextureAtlas")
    members = tables(ref, "UiTextureAtlasMember")
    sources = {4618666: hud / "uiminimap2x.blp", 4631591: hud / "uiunitframe.blp",
               4691255: tex / "bags/bagslots2x.blp"}
    manifest = (project / "_tools/wow.tools.local/manifests/10.1.0.50000.wtlm").read_bytes()
    magic, version, count = struct.unpack_from("<4sII", manifest)
    assert magic == b"WTLM" and version == 1 and len(manifest) == 24 + count * 20
    keys = {i: key for i, key in struct.iter_unpack("<I16s", memoryview(manifest)[24:]) if i in sources}
    sheets = {}
    for ident, path in sources.items():
        data = path.read_bytes()
        assert hashlib.md5(data).digest() == keys[ident], path
        assert data[:4] == b"BLP2" and data[8:10] == b"\x03\x08"
        sheets[ident] = data

    def rows(member, ident, x, y, w, h):
        row = members[member]
        assert int(atlas[int(row["UiTextureAtlasID"])]["FileDataID"]) == ident
        assert [int(row["Committed"+s]) for s in ("Left", "Top", "Right", "Bottom")] == [x, y, x+w, y+h]
        data = sheets[ident]
        width, height, offset = struct.unpack_from("<III", data, 12)
        assert x+w <= width and y+h <= height
        for j in range(y, y+h):
            start = offset + 4 * (j*width+x)
            yield data[start:start+w*4]

    def tga(name, width, height, pixels):
        path = tex / (name + ".tga")
        assert len(pixels) == 4*width*height
        result = struct.pack("<BBB9xHHBB", 0, 0, 2, width, height, 32, 40) + pixels
        if write:
            path.write_bytes(result)
        assert path.read_bytes() == result, path

    # The compass centre in 14963 is (216,230). Use a 460px square UV window.
    rim = bytearray(512*512*4)
    for y, row in enumerate(rows(14963, 4618666, 1, 58, 438, 460), 26):
        start = (y*512+40)*4
        rim[start:start+len(row)] = row
    tga("minimap/MinimapRound", 512, 512, rim)

    # TargetFrame.ReputationColor, unchanged BGRA. Player uses reversed U in Lua.
    name_bar = bytearray(256*32*4)
    for y, row in enumerate(rows(16713, 4631591, 813, 160, 135, 18), 1):
        start = (y*256+1)*4
        name_bar[start:start+len(row)] = row
    tga("unitframes/UI-HUD-UnitFrame-Target-PortraitOn-Type", 256, 32, name_bar)

    # TargetFrame.xml places ManaBarMask 61 texels left and 3 above the fill.
    # Member 18405 already carries the alpha contour below the portrait.
    power = bytearray(256*16*4)
    for y, row in enumerate(rows(18405, 4631591, 467, 211, 134, 10), 3):
        start = (y*256+61)*4
        power[start:start+len(row)] = row
    tga("unitframes/TargetPower", 256, 16, power)

    # Separate only the contiguous dark wells inside both gold dividers.
    # Each source pixel belongs to exactly one layer. No resampling or mirroring.
    for name, src, width, dx, dy, hp, mp in (
        ("Player", (16110, 4631591, 808, 1, 198, 71), 256, 35, 7, (27,45), (48,56)),
        ("Target", (16118, 4631591, 782, 87, 192, 67), 256, 26, 10, (24,42), (45,53)),
        ("ToT", (16121, 4631591, 1, 420, 120, 49), 128, 0, 0, (18,26), (29,34)),
    ):
        height = width//2
        front, back = bytearray(width*height*4), bytearray(width*height*4)
        for y, row in enumerate(rows(*src)):
            start = ((y+dy)*width+dx)*4
            front[start:start+len(row)] = row
            if hp[0] <= y < hp[1] or mp[0] <= y < mp[1]:
                left = right = src[4]//2
                def inside(x):
                    return row[4*x+2] < 37 and 50 < row[4*x+3] < 205
                while left > 0 and inside(left-1):
                    left -= 1
                while right < src[4] and inside(right):
                    right += 1
                assert right-left >= (65 if width == 128 else 118), (name, y, left, right)
                a, b = start+left*4, start+right*4
                back[a:b] = front[a:b]
                front[a:b] = bytes(b-a)
            assert bytes(a | b for a, b in zip(front[start:start+len(row)], back[start:start+len(row)])) == row
        tga("unitframes/"+name+"Portrait", width, height, front)
        tga("unitframes/"+name+"Inset", width, height, back)
        if name == "Target":
            # Every interior texel of the expanding well must receive fill at 100%.
            for y in range(55, 63):
                for x in range(30, 160):
                    if back[4*(y*width+x)+3]:
                        assert power[4*((y-54+3)*256+x-29+61)+3] > 0, (x, y)
        if name in ("Player", "Target"):
            # Walk from the rounded outer edge towards the portrait on both frames.
            x, step = (226, -1) if name == "Player" else (28, 1)
            for j in range(18):
                start = 4*((j+1)*256+1)+3
                alpha = name_bar[start:start+135*4:4]
                edge = 4*((19+j)*width+x)+3
                if j < 3:
                    corner = next(k for k, a in enumerate(alpha) if a)
                    assert corner == 2-j and front[edge+4*step*corner] == (94, 99, 95)[j], (name, j)
                for k, a in enumerate(alpha):
                    i = edge+4*step*k
                    assert not a or front[i] or back[i], (name, x+step*k, 19+j)

    # The unmodified 2x backpack atlas is already shipped with the addon.
    assert struct.unpack_from("<II", sheets[4691255], 12) == (512, 128)
    for member, x in ((16752, 1), (16949, 99)):
        assert len(b"".join(rows(member, 4691255, x, 1, 96, 96))) == 96*96*4
    print("PASS: 10.1 minimap, player, target, mirrored name background, target of target, backpack and highlight")


if __name__ == "__main__":
    verify(write="--write" in sys.argv)
