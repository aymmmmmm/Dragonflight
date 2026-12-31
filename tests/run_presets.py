"""Lua 5.0.3, isolated TOC snapshot. Never opens a WoW installation's saved data."""
import argparse
import csv
import hashlib
import itertools
import json
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.dont_write_bytecode = True
from run_help import ROOT, snapshot, LANGS, FONTS, SIZES

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lua", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--matrix", action="store_true")
    parser.add_argument("--suite", nargs="+")
    args = parser.parse_args()
    lua = args.lua.resolve(strict=True)
    version = subprocess.check_output([lua, "-v"], stderr=subprocess.STDOUT)
    assert b"Lua 5.0.3" in version
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    root = Path(tempfile.mkdtemp(dir=out, prefix="isolated-p1-"))
    log = {"root": str(root), "game": "untested", "results": [], "lua":str(lua),
           "version":version.decode("utf8","replace").strip()}
    record = out / "runs.json"
    def save():
        record.write_text(json.dumps(log, ensure_ascii=False, indent=2), encoding="utf8")
    try:
        save()
        addon = root / "Interface/AddOns/Dragonflight"
        log["digest"] = snapshot(addon)
        for path in ["Dragonflight-Fix.toc", "core/fix.lua", "docs/native-acceptance.md"]:
            (addon / path).parent.mkdir(exist_ok=True)
            shutil.copyfile(ROOT / path, addon / path)
        for p in (ROOT / "tests").glob("*.lua"):
            shutil.copyfile(p, addon / "tests" / p.name)
        manifests = ("Dragonflight.toc", "Dragonflight-Fix.toc")
        log["files"] = {}
        log["manifests"] = {}
        for toc in manifests:
            entries = [line.strip().replace(chr(92), "/") for line in (addon/toc).read_text("utf-8-sig").splitlines()
                       if line.strip() and not line.startswith("#")]
            log["manifests"][toc] = len(entries)
            for name in [toc, *entries]:
                path = (addon/name).resolve(strict=True)
                assert addon in path.parents
                log["files"][name] = hashlib.sha256(path.read_bytes()).hexdigest()
        for path in sorted((addon / "tests").glob("*.lua")):
            log["files"]["tests/"+path.name] = hashlib.sha256(path.read_bytes()).hexdigest()
        cases = []
        for lang in (LANGS if args.matrix else ["zhCN"]):
            for toc in manifests:
                cases.extend([("expedition", lang, toc), ("presets", lang, toc), ("class_hints", lang, toc), ("combat_additions", lang, toc)])
                if (addon / "tests/p0_storage.lua").is_file():
                    cases.append(("p0_storage", lang, toc))
            for font in (FONTS if args.matrix else ["1.0"]):
                cases.extend(("raid_settings",lang,font,toc) for toc in manifests)
                cases.append(("ui_presets",lang,font,"all"))
                cases.append(("ui_locales",lang,font,"all"))
                if args.matrix:
                    cases.append(("ui_presets",lang,font,"all","fix"))
        if not args.matrix:
            cases.append(("ui_presets","enUS","1.5","all","fix"))
        cases.extend([("fix_core","zhCN"),("fix_core","enUS")])
        if args.suite:
            cases = [c for c in cases if c[0] in args.suite]
        assert cases
        def run(c):
            p = subprocess.run([lua,"tests/"+c[0]+".lua",*c[1:]], cwd=addon,
                               stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=160)
            s = p.stdout.decode("utf-8","replace").replace("\r","")
            marker={"ui_locales":"PASS locales","ui_presets":"PASS wizard","presets":"PASS presets"}.get(c[0],"PASS")
            return dict(case=c,ok=not p.returncode and marker in s,output=s)
        with ThreadPoolExecutor(max_workers=4) as pool:
            for result in pool.map(run,cases):
                log["results"].append(result)
        failed = [r for r in log["results"] if not r["ok"]]
        for r in failed[:4]:
            print(r["case"],r["output"][-1300:])
        print(log["digest"],len(cases),"checks,",len(failed),"failed")
        if args.matrix and not args.suite:
            seen=set()
            with (out / "matrix.csv").open("w",encoding="utf-8-sig",newline="") as f:
                writer=csv.writer(f)
                writer.writerow(["width","height","locale","font","ui_scale","window_scale","effective_scale","manifest","offline","game"])
                for result in log["results"]:
                    if result["case"][0]!="ui_presets": continue
                    toc=manifests[1 if result["case"][-1]=="fix" else 0]
                    for row in result["output"].splitlines():
                        fields=row.split("\t")
                        if len(fields)==8 and fields[0]=="VIEW":
                            point=((int(fields[1]),int(fields[2])),fields[3],fields[4],float(fields[5]),toc)
                            assert point not in seen
                            seen.add(point)
                            writer.writerow(fields[1:]+[toc,"PASS" if result["ok"] else "FAIL","待验"])
            assert seen==set(itertools.product(SIZES,LANGS,FONTS,(1.0,.8),manifests)),len(seen)
            log["views"]=len(seen)
            grid=set()
            with (out / "raid-matrix.csv").open("w",encoding="utf-8-sig",newline="") as f:
                writer=csv.writer(f)
                writer.writerow(["width","height","locale","font","ui_scale","effective_scale","manifest","offline","game"])
                for result in log["results"]:
                    if result["case"][0]!="raid_settings": continue
                    for row in result["output"].splitlines():
                        fields=row.split("\t")
                        if len(fields)==8 and fields[0]=="GRID":
                            point=((int(fields[1]),int(fields[2])),fields[3],fields[4],float(fields[5]),fields[7])
                            assert point not in grid
                            grid.add(point)
                            writer.writerow(fields[1:]+["PASS" if result["ok"] else "FAIL","待验"])
            assert seen==grid,(len(seen),len(grid))
            log["raid_views"]=len(grid)
            languages=set()
            with (out / "locales.csv").open("w",encoding="utf-8-sig",newline="") as f:
                writer=csv.writer(f)
                writer.writerow(["width","height","locale","font","ui_scale","window_scale","effective_scale",
                                 "settings","plates","nonempty_notes","choices","offline","game"])
                for result in log["results"]:
                    if result["case"][0]!="ui_locales": continue
                    for line in result["output"].splitlines():
                        fields=line.split("\t")
                        if len(fields)==12 and fields[0]=="L10N":
                            point=((int(fields[1]),int(fields[2])),fields[3],fields[4],float(fields[5]))
                            assert point not in languages
                            languages.add(point)
                            writer.writerow(fields[1:]+["PASS" if result["ok"] else "FAIL","待验"])
            assert languages==set(itertools.product(SIZES,LANGS,FONTS,(1.0,.8)))
            log["locale_views"]=len(languages)
        return int(bool(failed))
    finally:
        save()
        assert root.resolve()==root and root.parent==out and root.name.startswith("isolated-p1-")
        for p in itertools.chain([root],root.rglob("*")):
            assert not p.is_symlink() and not getattr(p,"is_junction",lambda:False)() and p.name not in {".git","WTF"}
        shutil.rmtree(root)
        log["cleaned"]=not root.exists()
        save()
        print(root,"removed",log["cleaned"])
        assert log["cleaned"]

if __name__=="__main__":
    sys.exit(main())
