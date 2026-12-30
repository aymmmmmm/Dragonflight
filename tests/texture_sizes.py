"""检查贴图边长，并核对从超限原图重排出的贴图。--write 重新生成重排贴图。

原版 1.12 客户端拒绝宽或高达到 1024、或边长不是 2 的幂的贴图，SetTexture 失败后什么都不画。
"""
from pathlib import Path
import re
import struct
import sys

# 超限但有后备画法的贴图，以及唯一允许出现其文件名的代码。调用处都用 DFUI.TrySetTexture 判断。
FALLBACK = {
    "media/tex/xprep/xp-hud.tga": "modules/xprep/xpart.lua",
    "media/tex/small/1005293.tga": "modules/panels/smallart.lua",
    "media/tex/small/1671341.tga": "modules/panels/smallart.lua",
    "media/tex/gui/settings/options-101.tga": "modules/gui/settings_skin.lua",
}
# 没有代码引用的贴图。前四张是重排前的原图，其余是历史素材。被代码引用时检查会失败。
UNUSED = {
    "media/tex/loot/roll-dice.tga",
    "media/tex/loot/roll-rings.tga",
    "media/tex/loot/roll-toast.tga",
    "media/tex/panels/df/professions/atlas_main.tga",
    "media/tex/character/atlas-campaignlore.tga",
    "media/tex/character/border-center.tga",
    "media/tex/character/border-left.tga",
    "media/tex/character/border-right.tga",
    "media/tex/character/lore-divider.tga",
    "media/tex/character/recipe-divider.tga",
    "media/tex/character/recipe-hover.tga",
    "media/tex/character/row-highlight.tga",
    "media/tex/character/skillbar-bg.tga",
    "media/tex/character/skillbar-frame.tga",
    "media/tex/interface/buttons/128goldredbutton.tga",
    "media/tex/interface/minimalscrollbarvertical.blp",
    "media/tex/interface/minimalscrollbarvertical.tga",
    "media/tex/panels/df/professions/scroll_thumb_mid.tga",
    "media/tex/panels/df/professions/uiactionbar_atlas.tga",
}
# 原图、新图、新图尺寸、区域列表 (原左, 原上, 宽, 高, 新左, 新上)。
# 每个区域连同原图四周 1 像素一起搬移，双线性采样的结果与原图相同。
REPACK = (
    ("loot/roll-toast.tga", "loot/roll-toast-512.tga", (512, 256),
     [(1, 112, 286, 76, 1, 1), (289, 79, 277, 67, 1, 79)]),
    ("loot/roll-rings.tga", "loot/roll-rings-512.tga", (512, 64),
     [(x, y, 58, 58, 1+60*i, 1) for i, (x, y) in enumerate(
         ((867, 218), (747, 218), (279, 360), (279, 300), (687, 218), (927, 218)))]),
    ("loot/roll-dice.tga", "loot/roll-dice-512.tga", (512, 512),
     [(n % 5*58, n//5*74, 58, 74, 1+n % 8*60, 1+n//8*76) for n in range(45)]),
    ("panels/df/professions/atlas_main.tga", "panels/df/professions/atlas_main-petxp.tga", (512, 32),
     [(1364, 136, 442, 19, 1, 1)]),
)


def size(path):
    data = path.read_bytes()[:24]
    if path.suffix.lower() == ".blp":
        return struct.unpack_from("<II", data, 12)
    return struct.unpack_from("<HH", data, 12)


def valid(width, height):
    return all(0 < n <= 512 and not n & (n-1) for n in (width, height))


def referenced(name, literals):
    """字符串写出文件名（可省略扩展名），或文件名被拆成“前缀 .. 后半段”。"""
    full = name.lower()
    base = full.rsplit("/", 1)[1]
    names = {base, base.rsplit(".", 1)[0]}
    for text in literals:
        tail = text.rsplit("/", 1)[-1]
        if tail in names and full.rsplit(".", 1)[0].endswith(text.rsplit(".", 1)[0]):
            return True
        # 拆开的写法，例如 path = tex.."loot\\roll-" 之后再接 "toast.tga"。
        for whole in names:
            if len(tail) > 4 and tail == text and whole != tail and whole.endswith(tail):
                head = whole[:-len(tail)]
                if any(other.rsplit("/", 1)[-1] == head for other in literals):
                    return True
    return False


def check_sizes(root):
    known = set(FALLBACK) | UNUSED
    oversize = {p.relative_to(root).as_posix(): size(p) for p in (root/"media").rglob("*")
                if p.suffix.lower() in (".tga", ".blp") and not {"_origtga", "_orig512"}.intersection(p.parts)
                and not valid(*size(p))}
    errors = [f"{name} {w}x{h}: 边长必须是 2 的幂且不超过 512" for name, (w, h) in sorted(oversize.items())
              if name not in known]
    errors += [f"{name}: 已不存在或尺寸已合格，请从清单移除" for name in sorted(known-set(oversize))]
    toc = (root/"Dragonflight-Fix.toc").read_text("utf-8-sig")
    for line in toc.splitlines():
        script = line.strip().replace("\\", "/")
        if not script.lower().endswith((".lua", ".xml")) or script.startswith("#"):
            continue
        code = (root/script).read_text("utf-8-sig")
        # 绘制层名 BORDER 会和其他按钮的 "-left" 拼成虚假的贴图名。
        # 仅排除 CreateTexture 的显式层参数，保留同名路径和实际拼接。
        code = re.sub(r""":CreateTexture\s*\(\s*nil\s*,\s*(["'])(?:BACKGROUND|BORDER|ARTWORK|OVERLAY|HIGHLIGHT)\1\s*\)""",
                      ":CreateTexture(nil, nil)", code)
        literals = {re.sub(r"[\\/]+", "/", a or b).lower() for a, b in
                    re.findall(r'"((?:[^"\\\n]|\\.)*)"|\'((?:[^\'\\\n]|\\.)*)\'', code)}
        for name in sorted(oversize):
            if FALLBACK.get(name) != script and referenced(name, literals):
                errors.append(f"{script} 引用了超限贴图 {name} {oversize[name]}")
    assert not errors, "\n".join(errors)


def block(data, width, height, x, y, w, h):
    """取出 BGRA 像素块，图外按全透明处理。"""
    out = []
    for j in range(y, y+h):
        for i in range(x, x+w):
            at = 18+4*(width*j+i)
            out.append(data[at:at+4] if 0 <= i < width and 0 <= j < height else b"\0"*4)
    return out


def check_repack(root, write=False):
    count = 0
    for old, new, (width, height), rects in REPACK:
        source = (root/"media/tex"/old).read_bytes()
        assert source[2] == 2 and source[16:18] == bytes((32, 40)), old
        sw, sh = struct.unpack_from("<HH", source, 12)
        pixels = [b"\0"*4]*(width*height)
        used = set()
        for x, y, w, h, left, top in rects:
            cells = block(source, sw, sh, x-1, y-1, w+2, h+2)
            assert left > 0 and top > 0 and left+w < width and top+h < height, new
            for k, pixel in enumerate(cells):
                at = (top-1+k//(w+2))*width+left-1+k % (w+2)
                assert at not in used, (new, "区域重叠")
                used.add(at)
                pixels[at] = pixel
            count += 1
        # 与现有贴图相同：未压缩 32 位 BGRA，自上而下，没有文件尾。
        data = source[:12]+struct.pack("<HH", width, height)+source[16:18]+b"".join(pixels)
        path = root/"media/tex"/new
        if write:
            path.write_bytes(data)
        assert path.read_bytes() == data, path
    return count


def check_texture_sizes(root):
    check_sizes(root)
    print("PASS: texture sizes,", check_repack(root), "repacked regions match the original pixels")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--write"]
    root = Path(args[0]) if args else Path(__file__).resolve().parents[1]
    if "--write" in sys.argv:
        check_repack(root, True)
    check_texture_sizes(root)
