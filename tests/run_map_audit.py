"""Offline DFUI map regression suite. Never starts a client or reads SavedVariables."""
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
import argparse
import subprocess
import sys

ADDON = Path(__file__).resolve().parents[1]
ROOT = ADDON.parents[2]
LUA = ROOT / "_tmp/dfui-native-tests/lua50.exe"
PREVIEW = ROOT / "_dev/DFUI-design/map-journal/df101"
LANGS = ("zhCN", "zhTW", "enUS", "deDE", "frFR", "esES", "ruRU", "koKR")


def cases(group):
    if group in ("all", "settings"):
        for step in range(7, 16):
            scale = f"{step/10:.1f}"
            for lang in LANGS:
                yield (f"settings {lang} {scale}", ADDON,
                       [LUA, "tests/ui_settings.lua", lang, scale, "all"],
                       ("PASS: localized labels", "PASS: Escape priority"))
    if group in ("all", "map"):
        yield ("quest area geometry", ADDON, [LUA, "tests/map_questareas.lua"],
               ("PASS: quest sites",))
        yield ("pfQuest compatibility", ADDON, [LUA, "tests/map_pfquest.lua"],
               ("PASS: pfQuest compatibility",))
        yield ("build 50000 source", ADDON, [sys.executable, "-B", "tests/verify_map_source.py"],
               ("PASS: 87 build 50000",))
        for lang in LANGS:
            yield (f"maps {lang}", ADDON, [LUA, "tests/ui_layout.lua", lang],
                   ("PASS: Elwynn exploration", "PASS: pfQuest tracker overlap", "PASS: map blackout",
                    "PASS: minimap zone hover", "PASS: minimap ping sender", "PASS: tracking cycle",
                    "PASS: minimap collapse", "PASS: minimap clock", "PASS: region switch",
                    "PASS: waypoint arrow", "PASS: map detail round trip", "PASS: map areas",
                    "PASS: map detail rewards", "PASS: mixed area badges", "PASS: map goal index",
                    "PASS: offscreen journal", "PASS: four viewport sizes", "PASS: 30 map cycles",
                    "PASS: Elwynn 12/3/0 scrollbar", "PASS: Shagu exploration", "PASS: waypoint hit",
                    "PASS: delegated map filter", "PASS: resize fit",
                    "PASS: exploration fallback", "PASS: one reveal control", "PASS: patch-9 terrain",
                    "PASS: OCTO tracking scope in filter",
                    "PASS: journal scrollbar", "PASS: map journal with pfQuest and missing area module",
                    "PASS: partial pfQuest runtime", "PASS: single native taxi",
                    "PASS: Wetlands geometry", "PASS: compact first map"))
            for toc in ("Dragonflight.toc", "Dragonflight-Fix.toc"):
                yield (f"rares {lang} {toc}", ADDON, [LUA, "tests/rare_tracking.lua", lang, toc],
                       ("PASS rares: exact identity",))
            yield (f"journal {lang}", ADDON, [LUA, "tests/ui_questlog.lua", lang],
                   ("PASS: quest log selection",))
        yield ("area atlas", ADDON, ["node", "tests/build_quest_areas.js", "--verify"],
               ("all shared edges identical",))
        yield ("Dragonflight 10.1", PREVIEW, ["node", "verify-game.cjs"],
               ("18 scrollbar states", "Original BLP hashes"))
        for script in ("pfquest_smoke.py", "pfquest_hover.py", "stress.py"):
            yield (script, PREVIEW, [sys.executable, "-B", script], ("zhCN", "enUS", "PASS"))


def run(case):
    name, cwd, cmd, expected = case
    # Lua 5.0 can report an error on stderr while returning status zero.
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, timeout=240)
    out = p.stdout.decode("utf8", "replace")
    missing = [s for s in expected if s not in out]
    if p.returncode or p.stderr or missing:
        raise RuntimeError(f"{name} status {p.returncode}, missing {missing}\n"
                           + out[-320:] + p.stderr.decode("utf8", "replace")[-900:])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--group", choices=("all", "settings", "map"), default="all")
    parser.add_argument("--jobs", type=int, default=4)
    args = parser.parse_args()
    failures = []
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        jobs = {pool.submit(run, case): case[0] for case in cases(args.group)}
        for i, job in enumerate(as_completed(jobs), 1):
            try:
                job.result()
            except (RuntimeError, OSError, subprocess.TimeoutExpired) as exc:
                failures.append(jobs[job])
                print("FAIL", jobs[job], exc, flush=True)
            if i % 8 == 0:
                print(f"{i}/{len(jobs)} complete, {len(failures)} failed", flush=True)
    print(f"Offline {args.group}: {len(jobs)-len(failures)}/{len(jobs)} passed")
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
