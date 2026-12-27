"""Offline help acceptance. One temporary TOC snapshot, one Lua process per case."""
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
    files = [toc, Path("tests/native.lua"), Path("tests/ui_settings.lua"), Path("tests/ui_help.lua")]
    for kind, n in (("info",64),("warning",64),("page",128)):
        path=Path(f"media/tex/ui/help-{kind}.tga")
        pixels=(ROOT/path).read_bytes()
        assert pixels[2]==2 and pixels[12:17]==bytes([n,0,n,0,32]),path
        assert len(pixels)==18+4*n*n and min(pixels[21::4])==0 and max(pixels[21::4])==255,path
        files.append(path)
    for line in (ROOT / toc).read_text("utf-8-sig").splitlines():
        name = line.strip().replace("\\", "/")
        if name and not name.startswith("#"):
            files.append(Path(name))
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
    with tempfile.TemporaryDirectory(prefix="dfui-help-") as tmp:
        print("Isolated root:", tmp, flush=True)
        addon = Path(tmp) / "Interface" / "AddOns" / "Dragonflight"
        digest = snapshot(addon)
        print("Snapshot SHA256", digest, flush=True)

        def execute(case):
            (w, h), lang, font, scale = case
            cmd = [lua, "tests/ui_help.lua", lang, font, "orbs", str(w), str(h), scale]
            proc = subprocess.run(cmd, cwd=addon, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=45)
            out = proc.stdout.decode("utf-8", errors="replace")
            passed = proc.returncode == 0 and "PASS help" in out
            row = (w, h, lang, font, scale, float(scale),
                   "PASS" if passed else "FAIL", "待验", digest)
            return row, "" if passed else out

        with ThreadPoolExecutor(max_workers=6) as pool:
            results = list(pool.map(execute, cases))
        if args.csv:
            with args.csv.open("w", encoding="utf-8-sig", newline="") as out:
                writer = csv.writer(out)
                writer.writerow(("宽_px", "高_px", "语言", "设置字号倍率", "模拟界面缩放",
                                 "模拟UIParent有效缩放", "设置与公共提示离线断言", "实机", "快照_SHA256"))
                writer.writerows(row for row, _ in results)
        failed = [(row, msg) for row, msg in results if row[6] != "PASS"]
        for row, msg in failed[:3]:
            print(row[:5], msg)
        print(f"{len(results) - len(failed)}/{len(results)} help cases passed")
        return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
