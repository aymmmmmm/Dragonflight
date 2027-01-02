"""Verify one disposable DFUI build. No installed client, live accounts or DLLs."""
import argparse
import csv
import hashlib
import itertools
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import traceback
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone

sys.dont_write_bytecode = True
from package_addon import PLAYER_DOCS, contents, runtime_media
from run_character import FONTS, LANGS, SCALES, SIZES
from run_panels import ROOT, changed, manifest, snapshot

TOCS = ("Dragonflight.toc", "Dragonflight-Fix.toc")
GROUPS = ("boot", "combat", "storage", "settings", "panels", "stock")
STOCK = {
    "xml": ("LFT_Data", "LFT", "UIPanelTemplates", "TabardFrame", "Turtle_ArenaUI",
            "Turtle_ShopUI", "Turtle_GuildBankUI", "CustomMerchantFrame"),
    "ah": ("Blizzard_AuctionUI",),
    "trainer": ("Blizzard_TrainerUI",),
}
EXTRA = ("tests/release_media.txt", "README.md", "Upgrade.ps1", "docs/p0-modules.md") + PLAYER_DOCS
GRID = set(itertools.product(SIZES, LANGS, FONTS, map(float, SCALES)))


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def save(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2), encoding="utf-8")


def stamp():
    return datetime.now(timezone.utc).isoformat()


def check_grid(path, manifests=("",)):
    with path.open(encoding="utf-8-sig", newline="") as file:
        header, *rows = csv.reader(file)
    expected = set(itertools.product(GRID, manifests))
    actual = set()
    for row in rows:
        case = ((int(row[0]), int(row[1])), row[2], row[3], float(row[4]))
        toc = row[header.index("manifest")] if "manifest" in header else ""
        effective = float(row[header.index("effective_scale")])
        scale = float(row[4])
        for field in ("frame_scale", "window_scale"):
            if field in header:
                scale *= int(row[1]) / 768 * float(row[header.index(field)])
        if not math.isfinite(effective) or effective <= 0 or not math.isclose(effective, scale, abs_tol=1e-6):
            raise ValueError(f"Invalid effective scale in {path}: {case}")
        if row[header.index("offline")] != "PASS" or row[header.index("game")] != "待验":
            raise ValueError(f"Invalid offline status in {path}: {case}")
        actual.add((case, toc))
    if actual != expected or len(rows) != len(expected):
        raise ValueError(f"{path}: {len(rows)} rows, {len(expected - actual)} missing, "
                         f"{len(actual - expected)} unexpected")
    return len(rows)


def safe_clean(root, parent, token):
    if root.parent != parent or root.resolve() != root or (root / ".owner").read_text() != token:
        raise RuntimeError(f"Unrecognized scratch directory: {root}")
    for path in itertools.chain((root,), root.rglob("*")):
        if (path.is_symlink() or getattr(path, "is_junction", lambda: False)()
                or path.name.lower() in (".git", "wtf") or not path.resolve().is_relative_to(root)):
            raise RuntimeError(f"Preserved unexpected scratch entry: {path}")
    shutil.rmtree(root)


class Run:
    def __init__(self, args, root):
        self.args = args
        self.root, self.out = root, args.out
        self.addon = root / "Interface/AddOns/Dragonflight"
        self.log = self.out / "logs"
        self.log.mkdir()
        self.results = dict(created=stamp(), root=str(root), groups=args.groups,
                            game="待验", references={}, tasks=[], grids={}, skipped=[], cleaned=False)
        self.env = dict(os.environ, TMP=str(root), TEMP=str(root), TMPDIR=str(root),
                        PYTHONIOENCODING="utf-8", PYTHONDONTWRITEBYTECODE="1")
        self.save()

    def save(self):
        save(self.out / "results.json", self.results)

    def prepare(self):
        files = snapshot(self.addon)
        for name in EXTRA:
            shutil.copyfile(ROOT / name, self.addon / name)
            files[name] = sha(self.addon / name)
        save(self.out / "files.json", files)
        self.results["snapshot"] = sha(self.out / "files.json")
        version = subprocess.check_output([self.args.lua, "-v"], cwd=self.addon, env=self.env,
                                          stderr=subprocess.STDOUT)
        if b"Lua 5.0.3" not in version:
            raise RuntimeError("Use the project's Lua 5.0.3 interpreter")
        self.results["lua"] = {"path": str(self.args.lua), "sha256": sha(self.args.lua)}
        self.results["install_files"] = len(contents(self.addon))
        self.results["media"] = len(runtime_media(self.addon))
        lua_files = [n for n in files if n.endswith(".lua")]
        script = self.root / "compile.lua"
        script.write_text("".join(f"assert(loadfile({json.dumps(n)}))\n" for n in lua_files)
                          + f'print("PASS: {len(lua_files)} Lua sources")\n', encoding="utf-8")
        self.batch([("compile", [self.args.lua, script], "PASS:")])
        print("Verified snapshot", self.results["snapshot"], len(lua_files), "Lua files,",
              self.results["media"], "media files", flush=True)
        return files

    def verify(self, files):
        inventory = ["--out", self.out, "--link-root", self.args.link_root]
        if "boot" in self.args.groups:
            inventory.extend(["--logs", self.log])
        self.python("p0_inventory", *inventory)
        for key, path in (("snapshot_changes", self.addon), ("workspace_changes", ROOT)):
            current = manifest(path)
            current.update({name: sha(path / name) for name in EXTRA if (path / name).is_file()})
            self.results[key] = changed(files, current)
            print(key, len(self.results[key]), flush=True)
        self.save()

    def execute(self, job):
        label, cmd, marker = job
        started = time.monotonic()
        cwd = self.addon.parent if label == "large_fixture" else self.addon
        result = subprocess.run(cmd, cwd=cwd, env=self.env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT)
        text = result.stdout.decode("utf-8", "replace").replace("\r", "")
        (self.log / (label + ".log")).write_text(text, encoding="utf-8")
        ok = (not result.returncode and marker in text and "stack traceback:" not in text
              and not re.search(r"^FAIL(?:\s|:)", text, re.M))
        if not ok:
            print("FAIL", label, text[-600:], flush=True)
        return dict(name=label, exit=result.returncode, ok=ok, seconds=round(time.monotonic()-started, 3),
                    command=[str(a) for a in cmd])

    def batch(self, jobs):
        jobs = list(jobs)
        names = {job[0] for job in jobs}
        if len(names) != len(jobs) or names.intersection(t["name"] for t in self.results["tasks"]):
            raise ValueError("Duplicate case name")
        passed = 0
        with ThreadPoolExecutor(max_workers=self.args.jobs) as pool:
            for i, record in enumerate(pool.map(self.execute, jobs), 1):
                self.results["tasks"].append(record)
                passed += record["ok"]
                if i % 100 == 0 or i == len(jobs):
                    self.save()
                    print(f"{record['name']}  {passed}/{i} passed, {len(jobs)-i} left", flush=True)
        return passed == len(jobs)

    def lua(self, test, *args, marker="PASS", label=None):
        label = label or "-".join([test, *args])
        return label, [self.args.lua, "tests/" + test + ".lua", *args], marker

    def python(self, name, *args, marker="PASS"):
        return self.batch([(name, [sys.executable, "-B", "-u", f"tests/{name}.py", *args], marker)])

    def reference(self, path):
        if not path:
            return
        path = path.resolve(strict=True)
        dst = self.root / path.name
        shutil.copyfile(path, dst)
        self.results["references"][str(path)] = sha(dst)
        return str(dst)

    def boot(self):
        if not self.batch(self.lua("p0_modules", "zhCN", "gates", toc) for toc in TOCS):
            return
        roster = (self.log / "p0_modules-zhCN-gates-Dragonflight.toc.log").read_text(encoding="utf-8")
        names = roster.strip().split("\t")[-1].split(",")
        if not len(names) == len(set(names)) == 66 or not all(n.isalnum() for n in names):
            raise RuntimeError("Unknown module list")
        self.results["modules"] = names
        cases = [(mode, name) for mode in ("only", "except") for name in names]
        cases += [(m, "-") for m in ("all", "off", "new", "corrupt")]
        cases += list(itertools.product(("peers", "late"), ("-", "Nameplates")))
        self.batch(self.lua("p0_boot", lang, mode, name, toc, marker="PASS: profile startup")
                   for lang, toc in itertools.product(LANGS, TOCS) for mode, name in cases)
        cases = []
        for mode in ("classic", "extended"):
            args = []
            if self.args.stock and (self.args.stock / mode / "TargetFrame.xml").is_file():
                dest = self.addon.parent / mode
                dest.mkdir()
                for suffix in ("xml", "lua"):
                    source = (self.args.stock / mode / ("TargetFrame." + suffix)).resolve(strict=True)
                    dst = dest / source.name
                    shutil.copyfile(source, dst)
                    self.results["references"][str(source)] = sha(dst)
                    args.append(str(dst))
            else:
                self.results["skipped"].append(mode + " TargetFrame script (using mock hover)")
            for lang, toc in itertools.product(LANGS, TOCS):
                cases.append(self.lua("p0_boot", lang, "hover", mode, toc, *args,
                                      label=f"hover-{mode}-{lang}-{toc}", marker="PASS: profile startup"))
        self.batch(cases)

    def combat(self):
        cases = []
        for lang in LANGS:
            for toc in TOCS:
                cases.append(self.lua("runtime_tools", lang, toc, marker="PASS map levels"))
                cases.append(self.lua("layout_combinations", lang, toc, marker="PASS HUD combinations"))
                cases.append(self.lua("combat_additions", lang, toc, marker="PASS five combat additions"))
            # A broken translation file must not disable settings or combat modules.
            cases.extend(self.lua("p0_boot", lang, "battle", "stock", toc, "without-ui-locale",
                                  marker="PASS: profile startup") for toc in TOCS)
            for mode in ("stock", "stock-reverse", "enhanced", "enhanced-reverse"):
                cases.extend(self.lua("p0_boot", lang, "battle", mode, toc,
                                      marker="PASS: profile startup") for toc in TOCS)
                if lang in ("zhCN","enUS"):
                    cases.extend(self.lua("combat_identity", lang, mode, toc,
                                          marker="PASS: cast identity, interrupts") for toc in TOCS)
                    cases.extend(self.lua("p0_boot", lang, "battle", mode, toc, "response",
                                          marker="PASS: combat response counters") for toc in TOCS)
            for mode in ("external", "ace", "lateace"):
                cases.append(self.lua("p0_prediction", lang, mode))
            for source in ("timer", "refused", "unsupported"):
                cases.append(self.lua("ui_status", lang, source, marker="PvP timer"))
            cases.append(self.lua("ui_status", lang, "xp-512", marker="XP 28-frame gain flares"))
            cases.extend(self.lua(t, lang) for t in (
                "p0_prediction", "p0_threat", "p0_recovery", "raid_indicators", "perf_equiv",
                "plate_combat", "ui_cast_result", "ui_meter", "ui_iteminfo", "map_pfquest",
                "fix_unit", "fix2_unit", "fix2_libs", "fix_core", "fix_modules", "fix_panels", "fix2_misc", "fix3_loot"))
            # Exercise the live driver as well as the isolated renderer. A
            # manual Refresh would miss a one-frame notification regression.
            for flags in ((), ("super",)):
                cases.append(self.lua("plate_native", lang, *flags, marker="health, 40 plates"))
            for mode, marker in (("logs", "localized start, stop"),
                                 ("retention", "timeout ordering and expiry"),
                                 ("judgement", "foreign caster and shared timer")):
                cases.append(self.lua("plate_combat", lang, mode, marker=marker))
            for mode in ("enhanced", "reject", "partial", "off", "range", "plates", "target",
                         "predict", "combined", "scale", "colors", "quiettarget", "quietplates",
                         "swapcasts", "swapsuper", "fullquiet", "fullshared",
                         "latebasic", "latefull", "lateshared", "latewrap",
                         "visibility", "vislate", "visfull", "manage"):
                cases.extend(self.lua("p0_modules", lang, mode, toc) for toc in TOCS)
        for lang in ("zhCN", "enUS"):
            cases.append(self.lua("plate_native", lang, "pool", marker="40 plates, idle animation loop"))
            cases.append(self.lua("plate_combat", lang, "finisher", marker="duplicate, resist and exact aura"))
            cases.append(self.lua("event_safety", lang, "soak", marker="Soak: 216000"))
            cases.append(self.lua("event_retention", lang, "soak", marker="25000 identities"))
            cases.append(self.lua("p0_pressure", lang, marker="90000 combat events"))
        # Exercise real combat after startup with unrelated displays off.
        # Underscores delimit whole module names. None selects only core/settings.
        isolated = (
            "None", "Player", "Target", "Mini",
            "Focus", "Raid", "Ui",
            "Assist", "Cast", "TargetCast", "HealPredict",
            "Shield", "Nameplates", "Auras", "Player_HealPredict",
            "Target_HealPredict", "Focus_HealPredict", "Raid_HealPredict", "Cast_HealPredict",
            "TargetCast_Nameplates", "Player_Shield", "Assist_Ui", "Target_Auras",
            "Raid_Mini", "TargetCast_Focus_Raid_HealPredict", "Assist_Ui_Auras", "Nameplates_Auras",
            "Player_Auras_Shield", "Player_Target_Focus_Mini_Raid", "Auras_TargetCast", "Raid_HealPredict_Focus",
        )
        # One copy of each TOC / API / dispatch order combination remains
        # loaded for the entire session. Rotate locales across those eight runs.
        for lang, mode, toc in (
            ("zhCN", "stock", TOCS[0]), ("enUS", "enhanced-reverse", TOCS[1]),
            ("koKR", "stock-reverse", TOCS[1]), ("zhTW", "enhanced", TOCS[0]),
            ("deDE", "enhanced", TOCS[1]), ("frFR", "stock-reverse", TOCS[0]),
            ("esES", "enhanced-reverse", TOCS[0]), ("ruRU", "stock", TOCS[1]),
        ):
            cases.extend(self.lua("p0_boot", lang, "isolated", profile, toc, mode,
                                  marker=f"Independent\t{profile}\t{mode}\tcycles\t3")
                         for profile in isolated)
            # Exercise all three release boundaries during a rebind, using
            # the original roster object as an independent identity oracle.
            seed = str(211 + 37 * LANGS.index(lang))
            cases.append(self.lua("p0_boot", lang, "battle", mode, toc, "shuffle", "600", seed,
                                  marker="PASS: mixed raid roster and click timing\t600"))
            cases.append(self.lua("p0_boot", lang, "battle", mode, toc, "1000",
                                  marker="PASS: repeated encounters\t1000"))
        self.batch(cases)

    def storage(self):
        self.batch(self.lua("p0_storage", lang, toc) for lang, toc in itertools.product(LANGS, TOCS))
        # Each process saves a synthetic profile for the next login. A batch
        # boundary keeps the five steps ordered without sharing a Lua state.
        for step in ("1", "2", "3", "4", "5"):
            self.batch(self.lua("p0_boot", lang, "restart", mode, toc, step, marker="PASS: profile startup")
                       for lang, mode, toc in itertools.product(LANGS, ("stock", "enhanced"), TOCS))
        cases = [self.lua("fix2_core", lang) for lang in LANGS]
        for lang, toc in itertools.product(LANGS, TOCS):
            for key in ("reject", "missing", "broken", "live"):
                cases.append(self.lua("p0_boot", lang, "rim", key, toc, marker="PASS: profile startup"))
            for key in ("variables", "login", "reverse", "missing", "welcome"):
                cases.append(self.lua("p0_boot", lang, "identity", key, toc, marker="PASS: profile startup"))
            for key in ("waiting", "dead", "alone"):
                cases.append(self.lua("p0_boot", lang, "early", key, toc, marker="PASS: profile startup"))
            for key in ("Player-startup", "Player-allocate", "Player-callback", "Player-anchor",
                        "Target-allocate", "Target-callback", "Target-anchor"):
                cases.append(self.lua("p0_boot", lang, "fault", key, toc, marker="PASS: profile startup"))
                cases.append(self.lua("p0_boot", lang, "fault", key, toc, "alone", marker="PASS: profile startup"))
            cases.append(self.lua("p0_boot", lang, "fault", "Target-allocate", toc, "nested",
                                  marker="PASS: profile startup"))
            for key in ("container", "callback", "paint", "button"):
                cases.append(self.lua("p0_boot", lang, "aurafault", key, toc, marker="PASS: profile startup"))
        self.batch(cases)
        if os.name == "nt" and shutil.which("powershell.exe"):
            self.python("upgrade", marker="PASS Windows migration")
        else:
            self.results["skipped"].append("Windows upgrade and rollback")

    def settings(self):
        self.batch(self.lua("import_consent", lang, font, "all", mode, marker="PASS visual-only default")
                   for lang in LANGS for font, mode in (("0.7","main"),("1.5","fix")))
        for runner, dest, extra in (("run_settings_v2", "settings", ["--regression"]),
                                    ("run_presets", "presets", [])):
            marker = "failed 0" if dest == "settings" else "0 failed"
            if self.python(runner, self.args.lua, self.out / dest, "--matrix", *extra, marker=marker):
                self.results["grids"][dest] = check_grid(self.out / dest / "matrix.csv",
                                                         TOCS if dest == "presets" else ("",))
        # Each run checks both factions at all four resolutions and both UI scales.
        self.batch(self.lua("player_states", lang, font, marker="PASS player preview:")
                   for lang, font in itertools.product(LANGS, FONTS))
        jobs = [self.lua("raid_settings", lang, font, toc, marker="PASS: raid preset rows")
                for lang, font, toc in itertools.product(LANGS, FONTS, TOCS)]
        if self.batch(jobs):
            path = self.out / "raid.csv"
            with path.open("w", newline="", encoding="utf-8-sig") as file:
                writer = csv.writer(file)
                writer.writerow(["width", "height", "locale", "font", "ui_scale", "effective_scale",
                                 "manifest", "offline", "game"])
                for label, _, _ in jobs:
                    for line in (self.log / (label + ".log")).read_text(encoding="utf-8").splitlines():
                        if line.startswith("GRID\t"):
                            writer.writerow(line.split("\t")[1:] + ["PASS", "待验"])
            self.results["grids"]["raid"] = check_grid(path, TOCS)

    def panels(self):
        panel = self.out / "panels"
        extra = []
        if self.args.framexml:
            folder = self.args.framexml.resolve(strict=True)
            extra = ["--framexml", folder]
            for name in ("UIParent.lua", "QuestFrame.lua", "QuestLogFrame.lua", "BankFrame.lua",
                         "MerchantFrame.lua", "StackSplitFrame.lua", "MirrorTimer.lua",
                         "WorldStateFrame.lua", "DurabilityFrame.lua", "CoinPickupFrame.lua",
                         "LFT/LFT.lua", "StaticPopup.lua", "ChatFrame.lua"):
                if (folder / name).is_file():
                    self.results["references"][str(folder / name)] = sha(folder / name)
                else:
                    self.results["skipped"].append(name)
        else:
            self.results["skipped"].append("FrameXML integration")
        if self.python("run_panels", self.args.lua, "--out", panel, *extra, marker="native PASS"):
            for suite in ("character", "social", "help"):
                # run_panels checks the locale/font/scale product, status and digest.
                with (panel / (suite + ".csv")).open(encoding="utf-8-sig") as f:
                    self.results["grids"][suite] = len(list(csv.reader(f))) - 1
        self.python("run_social_checklist", self.args.lua, "--csv", self.out / "social.csv",
                    marker="PASS 800 offline")
        originals = {"ui_trade": self.reference(self.args.trade),
                     "ui_dressup": self.reference(self.args.dressup)}
        cases = []
        for lang in LANGS:
            cases.extend(self.lua(t, lang) for t in (
                "ui_panel_bags", "ui_panel_press", "ui_panel_help", "ui_panel_compare"))
            cases.append(self.lua("roll_behavior", lang, marker="no automatic retry"))
            cases.append(self.lua("ui_roll", lang, marker="preview matches first live roll"))
            for test, path in originals.items():
                args = [path] if path else []
                cases.append(self.lua(test, lang, *args, label=f"{test}-{lang}"))
        self.results["skipped"].extend(t + " stock script" for t, path in originals.items() if not path)
        self.batch(cases)

    def stock(self):
        if not self.args.stock:
            self.results["skipped"].append("Extracted stock XML, auction, trainer, tabard and LFT integration")
            return
        base = self.args.stock.resolve(strict=True)
        for sub, scripts in STOCK.items():
            folder = base / sub
            copy = self.addon.parent / sub
            copy.mkdir()
            paths = [folder / (name + ".lua") for name in scripts]
            if sub != "trainer":
                paths.extend(sorted(folder.glob("*.xml")))
            for path in paths:
                dst = copy / path.name
                shutil.copyfile(path, dst)
                self.results["references"][str(path)] = sha(dst)
        if not self.batch([("large_fixture", [sys.executable, "-B", self.addon / "tests/large_fixture.py"],
                            "Matched 13 windows and 4 subframes")]):
            return
        self.results["fixture"] = sha(self.addon.parent / "fixture.lua")
        cases = []
        for lang in LANGS:
            cases.append(self.lua("ui_trainer", lang, "../trainer/Blizzard_TrainerUI.lua",
                                  "../xml/UIPanelTemplates.lua", label="ui_trainer-" + lang,
                                  marker="PASS: panel matrix trainer 72"))
            cases.append(self.lua("ui_trainer", lang, "../trainer/Blizzard_TrainerUI.lua",
                                  "../xml/UIPanelTemplates.lua", "-", TOCS[1], label="ui_trainer-late-" + lang,
                                  marker="PASS: trainer empty state"))
            for toc in TOCS:
                cases.append(self.lua("ui_groupfinder", lang, toc, marker="PASS: panel matrix groupfinder 72"))
                cases.append(self.lua("ui_tabard", lang, "../xml/TabardFrame.lua", toc,
                                      label=f"ui_tabard-{lang}-{toc}", marker="PASS: panel matrix tabard 72"))
                for order in ("early", "late"):
                    cases.append(self.lua("ui_auction", lang, toc, order, marker="PASS: panel matrix auction 72"))
                    cases.append(self.lua("ui_largewindows", lang, toc, order,
                                          marker="PASS: panel matrix large-windows 72"))
                for risk in ("hidden", "failed"):
                    cases.append(self.lua("ui_largewindows", lang, toc, "early", risk,
                                          marker="PASS: hidden windows, native callbacks and atomic bank slots"))
        self.batch(cases)
        if self.args.alt_lft:
            path = self.args.alt_lft.resolve(strict=True)
            dst = self.addon.parent / "xml/LFT.lua"
            shutil.copyfile(path, dst)
            self.results["references"][str(path)] = sha(dst)
            self.batch(self.lua("ui_groupfinder", lang, TOCS[0], marker="PASS: panel matrix groupfinder 72",
                                label="ui_groupfinder-alt-" + lang) for lang in LANGS)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lua", type=Path, help="Lua 5.0.3")
    parser.add_argument("--out", type=Path, required=True, help="New evidence directory")
    parser.add_argument("--framexml", type=Path, help="Offline extracted scripts for run_panels")
    parser.add_argument("--trade", type=Path, help="Offline extracted TradeFrame.lua")
    parser.add_argument("--dressup", type=Path, help="Offline extracted DressUpFrame.lua")
    parser.add_argument("--stock", type=Path, help="Flat xml/, ah/ and trainer/ extracted script and XML folders")
    parser.add_argument("--alt-lft", type=Path, help="Second extracted LFT.lua to replay after the stock suites")
    parser.add_argument("--link-root", type=Path, default=ROOT, help="Link target for inventory source files")
    parser.add_argument("--groups", nargs="+", choices=GROUPS, default=GROUPS)
    parser.add_argument("--jobs", type=int, default=4, help="Parallel independent Lua processes")
    args = parser.parse_args()
    args.lua = args.lua.resolve(strict=True)
    args.link_root = args.link_root.resolve(strict=True)
    args.out = args.out.resolve()
    if args.jobs < 1 or len(set(args.groups)) != len(args.groups):
        parser.error("Positive jobs and distinct groups required")
    if args.alt_lft and not args.stock:
        parser.error("--alt-lft needs --stock")
    args.out.mkdir(parents=True, exist_ok=False)
    parent = Path(tempfile.gettempdir()).resolve()
    root = Path(tempfile.mkdtemp(dir=parent, prefix="dfui-p0-")).resolve()
    token = os.urandom(16).hex()
    (root / ".owner").write_text(token)
    run = None
    try:
        run = Run(args, root)
        files = run.prepare()
        for group in args.groups:
            print("Running", group, flush=True)
            getattr(run, group)()
            run.save()
        run.verify(files)
        failed = [t["name"] for t in run.results["tasks"] if not t["ok"]]
        run.results["failed"] = failed
        print("Failures", len(failed), "skipped", run.results["skipped"], flush=True)
        return int(bool(failed or run.results["snapshot_changes"] or run.results["workspace_changes"]))
    except BaseException:
        if run:
            run.results["error"] = traceback.format_exc()
        raise
    finally:
        if run:
            run.save()
        safe_clean(root, parent, token)
        if run:
            run.results.update(finished=stamp(), cleaned=not root.exists())
            run.save()
        print("Removed", root, not root.exists())


if __name__ == "__main__":
    sys.exit(main())
