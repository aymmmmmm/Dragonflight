"""Run all panel regressions from one verified, standalone DFUI snapshot."""
import argparse
import csv
import hashlib
import itertools
import json
import math
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from run_character import FONTS, LANGS, SCALES, SIZES

ROOT = Path(__file__).resolve().parents[1]
SUITES = ("panels", "recipetracker", "layers", "inventory", "character", "itemcompare", "talents",
          "talents8", "mail", "merchant", "social", "trade", "layout", "markknown", "markers",
          "questlog", "interaction", "event_safety", "status", "cast_result", "render", "combat_demo", "bag_micro")
GRIDS = {"inventory": "inventory", "talents": "talents", "talents8": "talents",
         "smallwindows": "small-windows", "smallwindows_fix": "small-windows",
         "panels": "spellbook-professions", "mail": "mail", "merchant": "merchant",
         "panel_native": "windows"}
STOCK = ("UIParent.lua", "QuestFrame.lua", "QuestLogFrame.lua", "BankFrame.lua", "MerchantFrame.lua", "StackSplitFrame.lua")


def verify_grid(out, name):
    expected = {(str(w), str(h), lang, font, scale)
                for (w, h), lang, font, scale in itertools.product(SIZES, LANGS, FONTS, SCALES)}
    with (out / f"{name}.csv").open(encoding="utf-8-sig", newline="") as stream:
        rows = list(csv.reader(stream))[1:]
    with (out / f"{name}.log").open("rb") as log:
        snapshots = [row.split()[-1].decode("ascii") for row in log if row.startswith(b"Snapshot SHA256 ")]
    if (len(snapshots) != 1 or len(snapshots[0]) != 64
            or not all(c in "0123456789abcdef" for c in snapshots[0])):
        return False
    digest = snapshots[0]
    if len(rows) != len(expected) or {tuple(row[:5]) for row in rows} != expected:
        return False
    for row in rows:
        # Help reports simulated UIParent scale. Character and social log
        # projected physical pixels per UI unit at this display height.
        scale = float(row[4]) * (1 if name == "help" else int(row[1]) / 768)
        if (not math.isclose(float(row[5]), scale, abs_tol=1e-6)
                or row[6] != "PASS" or row[-2:] != ["待验", digest]):
            return False
    return True


def manifest(root):
    files = [Path(p) for p in ("Dragonflight.toc", "Dragonflight-Fix.toc", "Bindings.xml", "docs/native-acceptance.md")]
    for directory in ("core", "data", "libs", "licenses", "media", "modules", "tests"):
        for path in (root / directory).rglob("*"):
            if path.is_file() and (directory != "tests" or path.suffix in (".lua", ".py")):
                files.append(path.relative_to(root))
    return {p.as_posix(): hashlib.sha256((root / p).read_bytes()).hexdigest() for p in sorted(files)}


def changed(before, after):
    return sorted(p for p in before.keys() | after.keys() if before.get(p) != after.get(p))


def snapshot(addon):
    # A simultaneous edit must not combine an old TOC with newer modules.
    copied = {}
    for _ in range(12):
        try:
            source = manifest(ROOT)
        except FileNotFoundError:
            continue  # A source file was renamed during enumeration.
        differences = changed(copied, source)
        if not differences:
            if manifest(addon) == source:
                return source
            raise RuntimeError("The isolated copy does not match its source")
        for path in differences:
            dst = addon / path
            if path not in source:
                # Only files written by this loop inside the private temporary copy.
                dst.unlink()
                del copied[path]
                continue
            try:
                data = (ROOT / path).read_bytes()
            except FileNotFoundError:
                continue
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(data)
            copied[path] = hashlib.sha256(data).hexdigest()
    raise RuntimeError("Workspace kept changing during snapshot creation")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lua", type=Path)
    parser.add_argument("--out", required=True, type=Path, help="New results directory")
    parser.add_argument("--framexml", type=Path, help="Optional extracted 1.12 FrameXML scripts")
    args = parser.parse_args()
    lua = args.lua.resolve(strict=True)
    out = args.out.resolve()
    out.mkdir(parents=True)
    with tempfile.TemporaryDirectory(prefix="dfui-panels-") as tmp:
        print("Isolated root:", tmp, flush=True)
        addon = Path(tmp) / "Interface" / "AddOns" / "Dragonflight"
        files = snapshot(addon)
        stock = Path(tmp) / "FrameXML"
        suites = SUITES
        if args.framexml:
            stock.mkdir()
            for name in STOCK:
                shutil.copyfile(args.framexml / name, stock / name)
            suites += ("panel_native", "questlog_native")
            extra = ("MirrorTimer.lua", "WorldStateFrame.lua", "DurabilityFrame.lua",
                     "CoinPickupFrame.lua", "LFT/LFT.lua")
            if all((args.framexml / name).is_file() for name in extra):
                (stock / "LFT").mkdir()
                for name in ("StaticPopup.lua", "ChatFrame.lua"):
                    if (args.framexml / name).is_file():
                        shutil.copyfile(args.framexml / name, stock / name)
                for name in extra:
                    shutil.copyfile(args.framexml / name, stock / name)
                suites += ("smallwindows", "smallwindows_fix")
            else:
                print("Partial FrameXML tree. Small window integration skipped.")
        else:
            print("No local FrameXML supplied. Native script integration skipped.")
        encoded = json.dumps(files, sort_keys=True, indent=2).encode()
        (out / "manifest.json").write_bytes(encoded)
        print("Snapshot SHA256", hashlib.sha256(encoded).hexdigest(), len(files), flush=True)

        def official(name):
            cmd = [sys.executable, "-B", "-u", f"tests/run_{name}.py", lua]
            if name != "native":
                cmd += ["--csv", out / f"{name}.csv"]
            with (out / f"{name}.log").open("wb") as log:
                result = subprocess.run(cmd, cwd=addon, stdout=log, stderr=subprocess.STDOUT)
            ok = result.returncode == 0 and (name == "native" or verify_grid(out, name))
            print(name, "PASS" if ok else "FAIL", flush=True)
            return ok

        def panel(case):
            lang, suite = case
            cmd = [lua, f"tests/ui_{suite}.lua", lang]
            if suite == "talents8":
                cmd = [lua, "tests/ui_talents.lua", lang, "8"]
            elif suite == "event_safety":
                cmd = [lua, "tests/event_safety.lua", lang]
            elif suite == "questlog_native":
                cmd = [lua, "tests/ui_questlog.lua", lang, stock / "QuestLogFrame.lua", stock / "QuestFrame.lua"]
            elif suite == "recipetracker" and args.framexml:
                cmd += ["Dragonflight.toc", stock / "QuestLogFrame.lua"]
            elif suite == "merchant" and args.framexml:
                cmd += [stock / "MerchantFrame.lua", stock / "StackSplitFrame.lua"]
            elif suite == "panel_native":
                cmd.append(stock)
            elif suite in ("smallwindows", "smallwindows_fix"):
                toc = "Dragonflight.toc" if suite == "smallwindows" else "Dragonflight-Fix.toc"
                cmd = [lua, "tests/ui_smallwindows.lua", lang, stock, toc]
            result = subprocess.run(cmd, cwd=addon, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            ok = result.returncode == 0 and b"PASS" in result.stdout and b"stack traceback" not in result.stdout
            if suite in GRIDS:
                ok = ok and f"PASS: panel matrix {GRIDS[suite]} 72".encode() in result.stdout
            elif suite in ("questlog", "questlog_native"):
                ok = ok and f"PASS: quest journal offline layout\t{lang}\t72".encode() in result.stdout
            elif suite == "recipetracker":
                ok = ok and b"PASS: recipe placement matrix\t2304\t" in result.stdout
            (out / f"{suite}-{lang}.log").write_bytes(result.stdout)
            return f"{lang} {suite}", ok

        cases = [(lang, s) for lang in LANGS for s in suites]
        with ThreadPoolExecutor(4) as runners, ThreadPoolExecutor(2) as workers:
            jobs = [runners.submit(official, name) for name in ("native", "character", "social", "help")]
            with (out / "matrix.log").open("w", encoding="utf-8") as log:
                passed = 0
                for case, ok in workers.map(panel, cases):
                    passed += int(ok)
                    print(case, "PASS" if ok else "FAIL", file=log, flush=True)
                print(passed, "/", len(cases), file=log)
            print("Panel cases", passed, "/", len(cases), flush=True)
            results = [j.result() for j in jobs]
        if manifest(addon) != files:
            raise RuntimeError("The isolated addon changed during the run")
        delta = changed(files, manifest(ROOT))
        (out / "workspace-changes.txt").write_text("\n".join(delta), encoding="utf-8")
        print("Workspace changes after snapshot", len(delta), flush=True)
        return int(not (all(results) and passed == len(cases)))


if __name__ == "__main__":
    raise SystemExit(main())
