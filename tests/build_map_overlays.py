"""Check or rebuild the Turtle terrain table from the local client. Offline only."""
import argparse
from collections import defaultdict
from pathlib import Path
import re
import struct

import mpyq

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT.parents[2] / "Data"
HEADER = "DFUI_Libs.mapTurtle={\n"


def records(archive, name, fields):
    raw = archive.read_file("DBFilesClient\\" + name + ".dbc")
    magic, count, columns, size, strings = struct.unpack_from("<4s4I", raw)
    end = 20 + count * size
    assert (magic, columns, size, end + strings) == (b"WDBC", fields, fields * 4, len(raw))

    def label(offset):
        name = raw[end + offset:raw.index(b"\0", end + offset)].decode("ascii")
        assert re.fullmatch(r"\w+", name), name
        return name

    for pos in range(20, end, size):
        yield struct.unpack_from(f"<{columns}I", raw, pos), label


def generate():
    patch = mpyq.MPQArchive(str(DATA / "patch-9.mpq"), listfile=False)
    localized = DATA / "patch-Z.mpq"
    archives = [patch]
    if localized.is_file():
        archives.insert(0, mpyq.MPQArchive(str(localized), listfile=False))
    zones = {r[0]: label(r[3]) for r, label in records(patch, "WorldMapArea", 8) if r[3]}
    maps = defaultdict(dict)
    tiles = 0
    for r, label in records(patch, "WorldMapOverlay", 17):
        zone, asset = zones[r[1]], label(r[8]).upper()
        w, h, x, y = r[9:13]
        assert w and h and x + w <= 1002 and y + h <= 669, (zone, asset, r)
        assert asset not in maps[zone], (zone, asset)
        maps[zone][asset] = w, h, x, y
        # The patch exporter writes a padding column even for exact multiples.
        for dy in range(0, h, 256):
            for dx in range(0, w, 256):
                i = (dy // 256) * (w // 256 + 1) + dx // 256 + 1
                path = fr"Interface\WorldMap\{zone}\{asset}{i}.blp"
                image = next(a.read_file(path) for a in archives if a.get_hash_table_entry(path))
                dims = tuple(1 << max(3, (min(v, 256) - 1).bit_length()) for v in (w-dx, h-dy))
                assert image[:4] == b"BLP2" and struct.unpack_from("<II", image, 12) == dims, path
                tiles += 1
    assert (len(maps), sum(map(len, maps.values())), tiles) == (53, 707, 1019)
    lines = [HEADER]
    for zone, assets in sorted(maps.items()):
        lines.append(f'    ["{zone}"]={{\n')
        for name, (w, h, x, y) in sorted(assets.items()):
            lines.append(f'        {{"{name}",{w},{h},{x},{y}}},\n')
        lines.append("    },\n")
    return "".join(lines) + "}\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    target = ROOT / "data/overlays.lua"
    source = target.read_text(encoding="utf8")
    vanilla, turtle = source.split(HEADER)
    expected = generate()
    if args.write:
        target.write_bytes((vanilla + expected).encode("utf8"))
    elif HEADER + turtle != expected:
        raise SystemExit("Turtle terrain mismatch. Check the client version before running --write.")
    print("PASS: 53 maps, 707 overlays, 1019 BLP tiles")
