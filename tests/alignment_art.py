"""Read-only by default. Reconstruct a single DF 50000 asset group with --write."""
import argparse
import csv
import hashlib
import io
from pathlib import Path
import struct

ADDON = Path(__file__).resolve().parents[1]
TEX = ADDON / "media/tex"
# Atlas, extraction path, shipped path. No download or client directory lookup.
SHEETS = {
    202: ("containerframe/bags", "panels/spellbook_retail_bags.tga"),
    1390: ("framegeneral/uiframemetal2x", "interface/UIFrameMetal2x.blp"),
    1394: ("framegeneral/uiframemetalvertical2x", "interface/UIFrameMetalVertical2x.BLP"),
    1395: ("framegeneral/uiframemetalhorizontal2x", "interface/UIFrameMetalHorizontal2x.BLP"),
    1979: ("hud/uiactionbar", "actionbars/frame-101.tga"),
}
CORNERS = {8504: "TOPLEFT -13 16", 8501: "TOPLEFT -8 16", 17133: "TOPLEFT -13 16",
           8502: "TOPRIGHT 4 16", 8499: "BOTTOMLEFT -13/-8 -3", 8500: "BOTTOMRIGHT 4 -3"}
EDGES = {8514: "LEFT", 8515: "RIGHT", 8516: "BOTTOM", 8517: "TOP"}
ACTIONS = {15806: (1, 1), 15802: (49, 1), 15805: (1, 48)}
GLOWS = (3409, 3410, 3411, 3412, 3413, 3414, 3418, 5354)
FIXED = {3414: (209, 133, 248, 172), 15806: (181, 254, 227, 299), 8502: (153, 1, 303, 151)}


def table(path):
    with path.open(encoding="utf-8-sig") as f:
        return {int(r["ID"]): r for r in csv.DictReader(f)}


def rect(data, width, x, y, w, h):
    return b"".join(data[i:i+4*w] for i in (4*(j*width+x) for j in range(y, y+h)))


def tga(w, h, data, top=True):
    return struct.pack("<BBB9xHHBB", 0, 0, 2, w, h, 32, 40 if top else 8) + data


def verify(project, write=None):
    ref = project / "_references/dragonflight_ui"
    atlas = table(ref / "db2_csv/UiTextureAtlas.csv")
    members = table(ref / "db2_csv/UiTextureAtlasMember.csv")
    ids = {int(atlas[i]["FileDataID"]) for i in SHEETS}
    manifest = (project / "_tools/wow.tools.local/manifests/10.1.0.50000.wtlm").read_bytes()
    keys = {i: k for i, k in struct.iter_unpack("<I16s", memoryview(manifest)[24:]) if i in ids}
    pages, targets, regions, rows = {}, {}, {}, []
    output = bytearray(128*128*4)
    occupied = set()
    for atlas_id, (name, path) in SHEETS.items():
        a = atlas[atlas_id]
        fid = int(a["FileDataID"])
        raw = (ref / "_wtl_extract/interface" / (name + ".blp")).read_bytes()
        assert hashlib.md5(raw).digest() == keys[fid] and raw[8:10] == b"\x03\x08", name
        w, h, offset = struct.unpack_from("<III", raw, 12)
        assert (w, h) == (int(a["AtlasWidth"]), int(a["AtlasHeight"]))
        pixels = raw[offset:offset+w*h*4]
        assert len(pixels) == w*h*4
        pages[atlas_id] = w, h, pixels
        if atlas_id == 202:
            # The existing spell book sheet has a bottom-left TGA origin.
            flipped = b"".join(pixels[i*4*w:(i+1)*4*w] for i in reversed(range(h)))
            targets[path] = "bags", tga(w, h, flipped, False)
        elif atlas_id != 1979:
            targets[path] = "metal", raw

    for member in (*GLOWS, *CORNERS, *EDGES, *ACTIONS):
        m = members[member]
        aid = int(m["UiTextureAtlasID"])
        fid = int(atlas[aid]["FileDataID"])
        width, height, pixels = pages[aid]
        coords = tuple(int(m["Committed"+k]) for k in ("Left", "Top", "Right", "Bottom"))
        l, t, r, b = coords
        assert 0 <= l < r <= width and 0 <= t < b <= height
        if member in FIXED:
            assert coords == FIXED[member]
        w, h = r-l, b-t
        visible = rect(pixels, width, l, t, w, h)
        regions[member] = (w, h, visible)
        alpha = sum(v > 0 for v in visible[3::4])
        assert alpha and any(visible[0::4]+visible[1::4]+visible[2::4]), member
        if member == 3414:
            assert alpha == 1436 and not any(rect(pixels, width, 261, 87, w, h)[3::4])
        x, y, dw, dh = l, t, width, height
        if member in ACTIONS:
            assert (aid, w, h) == (1979, 46, 45)
            x, y = ACTIONS[member]
            dw = dh = 128
            for j in range(-1, h+1):
                for i in range(-1, w+1):
                    pos = (y+j)*dw+x+i
                    assert pos not in occupied and 0 <= x+i < dw and 0 <= y+j < dh
                    occupied.add(pos)
                    old = (t+j)*width+l+i
                    output[4*pos:4*pos+4] = pixels[4*old:4*old+4]
            assert rect(output, dw, x-1, y-1, w+2, h+2) == rect(pixels, width, l-1, t-1, w+2, h+2)
        scale = 2 if member in CORNERS or member in EDGES else 1
        anchor = CORNERS.get(member) or EDGES.get(member) or ("CENTER" if member in GLOWS else "TOPLEFT")
        rows.append([50000, "Dragonflight", scale, m["CommittedName"], member, aid, fid,
                     width, height, *coords, m["OverrideWidth"], m["OverrideHeight"],
                     w/scale, h/scale, anchor, alpha, keys[fid].hex(), SHEETS[aid][1], dw, dh, x, y])

    # Corners are different widths. Match the outside edge, not the inside edge.
    # The source shading varies along a strip. Its alpha profile must join exactly.
    def sample(i, x, y, w, h):
        width, height, data = regions[i]
        return rect(data, width, x if x >= 0 else x+width, y if y >= 0 else y+height, w, h)[3::4]
    for corner, side, x, y in ((8504,8514,0,-1), (8501,8514,0,-1), (17133,8514,0,-1),
                               (8502,8515,-64,-1), (8499,8514,0,0), (8500,8515,-64,0)):
        assert sample(corner,x,y,64,1) == sample(side,x,0 if y < 0 else -1,64,1), corner
    for corner, edge, x in ((8504,8517,-1), (8501,8517,-1), (17133,8517,-1),
                            (8502,8517,0), (8499,8516,-1), (8500,8516,0)):
        h = regions[edge][1]
        assert sample(corner,x,0,1,h) == sample(edge,0 if x < 0 else -1,0,1,h), corner
    targets[SHEETS[1979][1]] = "actions", tga(128, 128, output)
    text = io.StringIO()
    writer = csv.writer(text, lineterminator="\n")
    writer.writerow("build branch scale member id atlas FileDataID width height left top right bottom overrideW overrideH uiWidth uiHeight anchor nonempty CKey file outW outH x y SHA256".split())
    for row in rows:
        writer.writerow(row+[hashlib.sha256(targets[row[20]][1]).hexdigest()])
    targets["../../docs/alignment-art.csv"] = "index", text.getvalue().encode()
    for path, (group, data) in targets.items():
        dest = (TEX / path).resolve()
        assert ADDON in dest.parents
        if write == group and (not dest.exists() or dest.read_bytes() != data):
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        if not write or write == group:
            assert dest.read_bytes() == data, path
    print("PASS", write or "all", len(rows), "members, 12 corner joins, action gutters, 50000 CKeys")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ADDON.parents[2])
    parser.add_argument("--write", choices=("metal", "bags", "actions", "index"))
    args = parser.parse_args()
    verify(args.source, args.write)
