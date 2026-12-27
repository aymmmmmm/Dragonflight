"""Offline character acceptance. One temporary TOC snapshot, one Lua process per case."""
import argparse
import csv
import hashlib
import itertools
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SIZES = ((1366, 768), (1920, 1080), (2560, 1440), (3440, 1440))
LANGS = ("zhCN", "zhTW", "enUS", "deDE", "frFR", "esES", "ruRU", "koKR")
FONTS = tuple(f"{i / 10:.1f}" for i in range(7, 16))
SCALES = ("1.0", "0.8")


def snapshot(addon):
    toc = Path("Dragonflight.toc")
    files = [toc, Path("tests/native.lua"), Path("tests/ui_interaction.lua"), Path("tests/ui_character.lua"), Path("tests/character_acceptance.lua"),
             Path("tests/ui_itemcompare.lua"), Path("tests/ui_iteminfo.lua"),
             Path("tests/panel_matrix.lua")]
    for line in (ROOT / toc).read_text("utf-8-sig").splitlines():
        name = line.strip().replace("\\", "/")
        if name and not name.startswith("#"):
            files.append(Path(name))
    files.extend(sorted(p.relative_to(ROOT) for p in (ROOT/'media/tex/character').glob('doll-*')
                        if p.suffix.lower() in ('.tga', '.blp')))
    digest = hashlib.sha256()
    for file in files:
        if file.anchor or ".." in file.parts:
            raise ValueError(file)
        dest = addon / file
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / file, dest)
        digest.update(file.as_posix().encode() + b"\0" + hashlib.sha256(dest.read_bytes()).digest())
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lua", type=Path)
    parser.add_argument("--csv", type=Path)
    parser.add_argument("--quick", action="store_true", help="Only run one baseline case")
    args = parser.parse_args()
    lua = args.lua.resolve(strict=True)
    cases = list(itertools.product(SIZES, LANGS, FONTS, SCALES))
    if args.quick:
        cases = [(SIZES[0], "zhCN", "1.0", "1.0")]
    with tempfile.TemporaryDirectory(prefix="dfui-character-") as tmp:
        print("Isolated root:", tmp, flush=True)
        addon = Path(tmp) / "Interface" / "AddOns" / "Dragonflight"
        digest = snapshot(addon)
        print("Snapshot SHA256", digest, flush=True)
        for lang in LANGS if not args.quick else ["zhCN"]:
            for test in ["ui_iteminfo", "ui_itemcompare"]:
                subprocess.run([lua, "tests/" + test + ".lua", lang], cwd=addon, check=True,
                               stdout=subprocess.DEVNULL, timeout=90)
        print("Item info and comparison passed", flush=True)

        def execute(case):
            (w, h), lang, font, scale = case
            cmd = [lua, "tests/ui_character.lua", lang, "acceptance", str(w), str(h), font, scale]
            proc = subprocess.run(cmd, cwd=addon, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
            out = proc.stdout.decode("utf-8", errors="replace")
            metrics = next((s.split()[-3:] for s in out.splitlines() if s.startswith("PASS character matrix")), None)
            passed = proc.returncode == 0 and metrics and "PASS Octo enchants:" in out and "PASS nine classes:" in out
            row = (w, h, lang, font, scale, round(h / 768 * float(scale), 6),
                   "PASS" if passed else "FAIL", *(metrics or ["", "", ""]), "待验", digest)
            return row, "" if passed else out

        with ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(execute, cases))
        if args.csv:
            with args.csv.open("w", encoding="utf-8-sig", newline="") as out:
                writer = csv.writer(out)
                writer.writerow(("宽_px", "高_px", "语言", "设置字号倍率", "模拟界面缩放",
                                 "投影物理像素每UI单位", "角色离线断言", "布局次数", "精简最大高度_UI", "明细最大高度_UI", "实机", "快照_SHA256"))
                writer.writerows(row for row, _ in results)
        failed = [(row, msg) for row, msg in results if row[6] != "PASS"]
        for row, msg in failed[:3]:
            print(row[:5], msg)
        print(f"{len(results) - len(failed)}/{len(results)} character cases passed")
        return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
