"""Validate DFUI item artwork in the working tree or an unpacked release."""
from hashlib import sha256
from pathlib import Path
import struct
import sys


def check_item_art(root):
    toc = (root / "Dragonflight.toc").read_text("utf-8-sig")
    files = {line.strip().replace("\\", "/") for line in toc.splitlines()
             if line.strip() and not line.lstrip().startswith("#")}
    for name in ("modules/panels/battlegrounds.lua", "modules/ui/itemdelta.lua", "modules/ui/itemreplacement.lua", "modules/ui/itemcompare.lua"):
        assert name in files, name
    for name in files:
        assert (root / name).is_file(), name

    tex = root / "media/tex"
    prof = tex / "panels/df/professions"
    for color in ("neutral", "green", "blue", "epic", "legendary"):
        path = prof / ("slot_" + color + ".tga")
        data = path.read_bytes()
        assert data[2] == 2 and data[12:17] == bytes([64, 0, 64, 0, 32]), path
        assert len(data) == 18 + 64*64*4, path
        alpha = data[21::4]
        xs = [i % 64 for i, a in enumerate(alpha) if a]
        ys = [i // 64 for i, a in enumerate(alpha) if a]
        assert xs and (min(xs), max(xs), min(ys), max(ys)) == (12, 51, 12, 51), path
        assert not alpha[32*64+32], path

    # The pet XP border used a bottom-up copy. Compare the same top-down BGRA rows.
    atlas = (prof / "atlas_main-petxp.tga").read_bytes()
    assert atlas[2] == 2 and struct.unpack_from("<HHBB", atlas, 12) == (512, 32, 32, 40)
    edge = b"".join(atlas[18+4*(512*y+1):18+4*(512*y+443)] for y in range(1, 20))
    assert sha256(edge).hexdigest() == "4ac2867ff6181e72798e12c091c777238d3d413ad30bebfdf9e9b7c31615b140"
    assert not (tex / "character/atlas-professions.tga").exists()
    for name in files:
        if name.endswith(".lua"):
            assert "atlas-professions.tga" not in (root / name).read_text("utf-8-sig").lower(), name

    paths = [tex / "ui/tooltip-compare-label.tga", tex / "bags/empty.tga", tex / "bags/bank-empty.tga"]
    paths.extend(tex / "bags" / ("glow-" + c + ".tga")
                 for c in ("white", "green", "blue", "purple", "orange", "artifact", "heirloom", "flash"))
    paths.extend(prof / "recipe" / ("output-" + c + ".tga")
                 for c in ("white", "green", "blue", "purple", "orange"))
    # The output icon's clipped silhouette must stay under all five quality rims.
    for path in paths[-5:]:
        data = path.read_bytes()
        assert data[2] == 2 and struct.unpack_from("<HHB", data, 12) == (128, 128, 32), path
        for i, alpha in enumerate(data[21::4]):
            radius2 = ((i % 128 - 63.5)**2 + (i // 128 - 63.5)**2) * (68 / 128)**2
            if 22.75**2 <= radius2 <= 25.5**2:
                assert alpha >= 250, (path, i, alpha)
    # A release archive must include the loose textures referenced by generated paths.
    recipe = prof / "recipe"
    paths.extend(recipe / (key + ".tga") for key in (
        "checkbox-check-disabled", "checkbox-check", "checkbox-down", "checkbox-highlight",
        "checkbox-up", "collapse", "expand", "favorite", "rock", "row-active", "row-hover",
        "skill-high", "skill-low", "skill-medium"))
    paths.extend(recipe / ("rank-" + key + ".tga") for key in ("bg", "default", "frame"))
    for kit in ("alchemy", "blacksmithing", "cooking", "enchanting", "engineering", "fishing",
                "herbalism", "inscription", "jewelcrafting", "leatherworking", "mining", "skinning", "tailoring"):
        pages = {"enchanting": 4, "jewelcrafting": 2}.get(kit, 3)
        for page in range(1, pages + 1):
            suffix = "" if page == 1 else "-" + str(page)
            path = recipe / ("rank-" + kit + suffix + ".tga")
            assert struct.unpack_from("<HHBB", path.read_bytes(), 12) == (512, 512, 32, 40), path
            paths.append(path)
    battle = tex / "panels/df/battlegrounds"
    paths.append(battle / "tg-icon.tga")
    paths.extend(battle / (key + suffix) for key in ("wsg", "ab", "av", "arena", "alliance", "horde")
                 for suffix in (".tga", "-icon.tga"))
    micro = tex / "micromenu"
    paths.extend([tex / "interface/redbutton2x.BLP", micro / "uimicromenu2x.tga",
                  micro / "pvp-swords.tga", micro / "color_micro/talents-disabled.tga"])
    sheet = (micro / "player-classes.tga").read_bytes()
    assert sheet[2] == 2 and struct.unpack_from("<HHBB", sheet, 12) == (512, 512, 32, 40)
    assert len(sheet) == 18 + 512*512*4
    for col in range(9):
        for row in range(6):
            x, y = col*56+2, row*80+5
            tile = b"".join(sheet[18+4*(512*j+x):18+4*(512*j+x+51)] for j in range(y, y+70))
            assert min(tile[3::4]) == 0 and max(tile[3::4]) == 255, (col, row)
            assert max(tile[2::4]) > 20, (col, row)
            if row in (3, 4):
                assert tile[0::4] == tile[1::4] == tile[2::4], (col, row)
    paths.extend(micro / "color_micro" / (key + "-" + state + ".tga")
                 for key in ("book", "eye", "horseshoe", "quest", "question", "shield",
                             "spellbook", "tabard", "talents", "wow")
                 for state in ("regular", "faded", "highlight"))
    for path in paths:
        assert path.is_file() and path.stat().st_size > 18, path
    print("PASS: TOC, five item rims, glow layers, round outputs, comparison label, pet XP pixels and panel/menu artwork")


if __name__ == "__main__":
    check_item_art(Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1])
