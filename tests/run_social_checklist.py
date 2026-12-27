"""Run the offline portions of C01..R12 against an isolated TOC and fake client."""
import argparse
import csv
import hashlib
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from run_social import ROOT, LANGS, snapshot

IDS = [f"{group}{i:02}" for group, count in zip("CFWGR", (8, 10, 9, 11, 12))
       for i in range(1, count + 1)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lua", type=Path)
    parser.add_argument("--quick", action="store_true")
    parser.add_argument("--csv", type=Path)
    args = parser.parse_args()
    lua = args.lua.resolve(strict=True)
    runs = [(locale, scale) for locale in LANGS for scale in ("1.0", "0.8")]
    if args.quick:
        runs = runs[:1]
    rows = []
    with tempfile.TemporaryDirectory(prefix="dfui-social-cases-") as tmp:
        print("Isolated root:", tmp, flush=True)
        addon = Path(tmp) / "Interface/AddOns/Dragonflight"
        digest = snapshot(addon)
        extra = Path("tests/social_checklist.lua")
        shutil.copyfile(ROOT / extra, addon / extra)
        suite = hashlib.sha256((addon / extra).read_bytes()).hexdigest()
        social = hashlib.sha256((addon / "modules/panels/social.lua").read_bytes()).hexdigest()
        print("Snapshot", digest, "Suite", suite, "Social", social, flush=True)
        for locale, scale in runs:
            cmd = [lua, "tests/ui_social.lua", locale, "1920", "1080", "1.0", scale, "checklist"]
            proc = subprocess.run(cmd, cwd=addon, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, timeout=90)
            log = proc.stdout.decode("utf-8", "replace")
            passed = re.findall(r"^CASE ([A-Z]\d\d) PASS\s*$", log, re.M)
            ok = (not proc.returncode and passed == IDS and "PASS: social checklist complete" in log)
            print(locale, scale, len(passed), "PASS" if ok else "FAIL", flush=True)
            if not ok:
                print(log)
                return 1
            rows.extend((case, locale, scale, "PASS", "待验", digest, suite, social) for case in passed)
    if args.csv:
        with args.csv.open("w", encoding="utf-8-sig", newline="") as out:
            writer = csv.writer(out)
            writer.writerow(("场景", "语言", "模拟缩放", "离线断言", "实机", "加载快照", "清单测试", "社交代码"))
            writer.writerows(rows)
    print("PASS", len(rows), "offline cases at 1920x1080, font 1.0")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
