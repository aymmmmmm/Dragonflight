"""Run the P1 and existing DFUI suites against a single frozen addon tree."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
# Keep a record of work directories even when a child test fails to start.
CHILD = """
import runpy, sys
from pathlib import Path
log = Path(sys.argv.pop(1))
def record(event, args):
    if event == 'tempfile.mkdtemp':
        with log.open('a', encoding='utf8') as f:
            print(args[0],file=f)
sys.addaudithook(record)
sys.argv.pop(0)
sys.path.insert(0,str(Path(sys.argv[0]).resolve().parent))
runpy.run_path(sys.argv[0],run_name='__main__')
"""


def plain(path):
    return (not path.is_symlink() and not getattr(path, "is_junction", lambda: False)()
            and path.name not in {".git", "WTF", "__pycache__"})


def checksum(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lua", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    lua = args.lua.resolve(strict=True)
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    root = Path(tempfile.mkdtemp(dir=out, prefix="frozen-p1-"))
    addon = root / "Interface/AddOns/Dragonflight"
    report = dict(root=str(root), game="untested", suites={}, lua=str(lua))
    def save():
        (out / "summary.json").write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf8")

    try:
        save()
        version = subprocess.check_output([lua, "-v"],stderr=subprocess.STDOUT)
        assert b"Lua 5.0.3" in version
        report["version"] = version.decode().strip()
        files = [ROOT / f for f in ("Dragonflight.toc","Dragonflight-Fix.toc","Bindings.xml","docs/native-acceptance.md")]
        for toc in files[:2]:
            for row in toc.read_text("utf-8-sig").splitlines():
                if row.strip() and not row.strip().startswith("#"):
                    files.append(ROOT / row.strip().replace(chr(92),"/"))
        files.extend(p for p in (ROOT / "tests").iterdir() if p.suffix in {".py",".lua"})
        for folder in ("media","licenses"):
            for path in (ROOT/folder).rglob("*"):
                assert plain(path) and path.resolve()==path
                if path.is_file(): files.append(path)
        manifest = {}
        for src in sorted(set(files)):
            assert plain(src) and src.resolve()==src and ROOT in src.parents
            rel = src.relative_to(ROOT)
            dest = addon / rel
            dest.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(src,dest)
            manifest[rel.as_posix()] = checksum(dest)
        # An editor can save a module while large assets are being copied.
        # Recopy only changed files, then verify the entire snapshot again.
        # A changed load list or runner needs a fresh invocation.
        for attempt in range(4):
            changed = [name for name, digest in manifest.items() if checksum(ROOT / name) != digest]
            if not changed:
                break
            if attempt == 3 or any(name.endswith((".toc", ".py")) for name in changed):
                raise RuntimeError("Source changed during copy: " + ", ".join(changed))
            report.setdefault("copy_retries", []).append(changed)
            for name in changed:
                src = ROOT / name
                assert plain(src) and src.resolve() == src and ROOT in src.parents
                shutil.copyfile(src, addon / name)
                manifest[name] = checksum(addon / name)
        manifest_file = out / "files.json"
        manifest_file.write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf8")
        report["manifest_sha256"] = checksum(manifest_file)
        report["file_count"] = len(manifest)
        save()

        def run(item):
            suite,script,flags=item
            env=dict(os.environ, TEMP=str(root), TMP=str(root), TMPDIR=str(root))
            cmd=[sys.executable,"-B","-X","utf8","-u","-c",CHILD,str(out/(suite+".paths")),
                 "tests/"+script, str(lua), *flags]
            with (out / (suite+".log")).open("wb") as log:
                result=subprocess.run(cmd, cwd=addon, env=env, stdout=log, stderr=subprocess.STDOUT)
            return suite,result.returncode

        cases=[("native","run_native.py",[]),
               ("presets","run_presets.py",[str(out/"presets"),"--matrix"]),
               ("settings","run_settings_v2.py",[str(out/"settings"),"--matrix","--regression"])]
        with ThreadPoolExecutor(max_workers=2) as pool:
            for suite,code in pool.map(run,cases):
                report["suites"][suite]=code
                print(suite,code,flush=True)
                save()
        report["changed_since_copy"]=[name for name,digest in manifest.items()
                                      if not (ROOT/name).is_file() or checksum(ROOT/name)!=digest]
        report["child_roots"]=[p for paths in out.glob("*.paths") for p in paths.read_text(encoding="utf8").splitlines()]
        assert all(not Path(p).exists() for p in report["child_roots"])
        assert not any(report["suites"].values()), report["suites"]
        assert "PASS: isolated code" in (out/"native.log").read_text(encoding="utf8",errors="replace")
        p=json.loads((out/"presets/runs.json").read_text(encoding="utf8"))
        s=json.loads((out/"settings/runs.jsonl").read_text(encoding="utf8"))
        assert p["digest"]==s["digest"] and p["manifests"]==s["manifests"]
        assert all(r["ok"] for r in p["results"]+s["results"])
        report.update(digest=p["digest"], manifests=p["manifests"], preset_cases=len(p["results"]),
                      locale_views=p["locale_views"], preset_views=p["views"], raid_views=p["raid_views"], settings_cases=len(s["results"]))
        report["passed"]=True
    finally:
        save()
        assert root.resolve()==root and root.parent==out and root.name.startswith("frozen-p1-") and plain(root)
        assert all(plain(p) and p.resolve()==p for p in root.rglob("*"))
        shutil.rmtree(root)
        report["removed"]=not root.exists()
        save()
        print("Cleaned",root,report["removed"])
        assert report["removed"]


if __name__=="__main__":
    main()
