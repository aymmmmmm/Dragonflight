"""Lua 5.0 offline tests. Isolate both manifests and never open a live profile."""
import itertools
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from run_help import ROOT, LANGS, FONTS, snapshot

project = ROOT.parents[2]
lua = project / "_tmp/dfui-native-tests/lua50.exe"
out = project / "outputs/DFUI-skill-alerts"
out.mkdir(parents=True, exist_ok=True)
tmp = Path(tempfile.mkdtemp(dir=out, prefix="isolated-")).resolve()
dest = tmp / "Interface/AddOns/Dragonflight"
log = out / (tmp.name + ".json")
result = dict(path=str(tmp), runs=[], cleaned=False)


def record():
    log.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf8")


def run(case):
    p = subprocess.run([str(lua), "tests/"+case[0]+".lua", *case[1:]], cwd=dest,
                       capture_output=True, timeout=90)
    text = (p.stdout + p.stderr).decode("utf8", errors="replace")
    marker = "PASS"
    if case[0] == "skill_alerts":
        marker = "PASS settings launch" if case[-1]=="settings" else "PASS skill alerts"
    if case[0]=="skill_hud_edit": marker="PASS skill HUD save and cancel"
    if case[0]=="ui_layers": marker="PASS: late windows"
    ok = p.returncode == 0 and marker in text
    return dict(case=case, ok=ok, output=text[-300:] if ok else text[-1800:])


try:
    result["toc"]=snapshot(dest)
    for path in ("tests/raid_dragon.lua", "tests/raid_settings.lua", "Dragonflight-Fix.toc", "core/fix.lua", "tests/skill_alerts.lua", "tests/motion.lua",
                 "tests/ui_settings_v2.lua", "tests/ui_hud_settings.lua", "tests/ui_edit_panels.lua",
                 "tests/ui_hud_parts.lua", "tests/skill_hud_edit.lua", "tests/ui_layers.lua", "tests/ui_interaction.lua", "docs/native-acceptance.md"):
        (dest/path).parent.mkdir(exist_ok=True, parents=True)
        shutil.copyfile(ROOT/path, dest/path)
    shutil.copytree(ROOT/"media/tex/motion", dest/"media/tex/motion")
    shutil.copytree(ROOT/"media/tex/edges", dest/"media/tex/edges", dirs_exist_ok=True)
    # Both materials must cover the entire native bar without transparent padding.
    for path in ("media/tex/character/fill-white.tga", "media/tex/unitframes/personal/barfill.tga"):
        (dest/path).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT/path, dest/path)
        data = (dest/path).read_bytes()
        w, h = (int.from_bytes(data[i:i+2], "little") for i in (12, 14))
        start = 18 + data[0]
        assert data[2] == 2 and data[16] == 32 and w and h and len(data) >= start+w*h*4, path
        assert min(data[start+3:start+w*h*4:4]) == 255, path
    art = Path("media/tex/skill")
    shutil.copytree(ROOT/art, dest/art)
    expected=set("eye empty tab selected spells auras team arrow gear left plus minus mid sound add bar barbg flash ants sweep".split())
    assert {p.stem for p in (dest/art).glob("*.tga")}==expected
    for p in (dest/art).glob("*.tga"):
        data=p.read_bytes()
        w,h=[int.from_bytes(data[i:i+2],"little") for i in (12,14)]
        assert data[2]==2 and data[16]==32 and w>0 and h>0 and not (w&(w-1) or h&(h-1)) and len(data)==18+w*h*4,p
    atlas=(dest/art/"spells.tga").read_bytes()
    assert atlas[12:16]==bytes((0,1,0,1)) and atlas[17]==40
    alpha=atlas[21::4]
    for x,y,w,h in ((0,0,117,128),(128,0,110,120),(0,128,64,64),(64,128,54,54)):
        assert alpha[256*y+x]<15 and max(alpha[256*(y+h//2)+x:256*(y+h//2)+x+w])==255
    # Procedural half-plane mask. The alpha boundary must run through u=.5.
    sweep=(dest/art/"sweep.tga").read_bytes()
    assert sweep[12:16]==bytes((0,1,16,0)) and sweep[17]&15==8
    assert sweep[21::4]==(bytes(128)+bytes([255])*128)*16
    result["art_count"]=len(expected)
    audio=ROOT/"media/sound/skill"
    counts=[len(list((audio/p).glob("*.mp3"))) for p in ("",*LANGS)]
    assert counts==[93,416,360,426,420,365,426,425,362],counts
    result["mp3_counts"]=dict(zip(["effects",*LANGS],counts))
    result["scope"]="Lua 5.0 offline. Each skill case covers four resolutions, UI scales 0.8 and 1.0, and nine class catalogs."
    launch = [("skill_alerts", lang, "1.5", "all", toc, "settings") for lang,toc in
              (("zhCN","main"),("enUS","fix"))]
    cases = [("skill_alerts", locale, "1", "all", "main") for locale in ("zhCN","zhTW","enUS")]
    if "--matrix" in sys.argv:
        launch = [("skill_alerts", lang, font, "all", toc, "settings") for lang, font, toc in
                  itertools.product(LANGS, FONTS, ("main", "fix"))]
        cases = [("skill_alerts", lang, font, "all", toc) for lang, font, toc in
                 itertools.product(LANGS, FONTS, ("main","fix"))]
        cases.extend([("raid_dragon","zhCN"),("raid_dragon","enUS","Dragonflight-Fix.toc"),("raid_settings","zhCN","1.5"),("ui_layers","zhCN"),("motion","zhCN"),("motion","enUS"),("ui_settings_v2","zhCN","1","all"),
                      ("ui_settings_v2","enUS","1","all","fix"),("ui_hud_settings","zhCN","1","all")])
    cases.extend(launch)
    cases.append(("skill_hud_edit","zhCN","1","all"))
    with ThreadPoolExecutor(max_workers=4) as pool:
        for data in pool.map(run, cases):
            result["runs"].append(data)
    bad=[r for r in result["runs"] if not r["ok"]]
    print(log, len(cases), "cases,",len(bad),"failed")
    for r in bad[:2]:
        print(r["case"],r["output"])
    if bad:
        raise SystemExit(1)
finally:
    record()
    if (tmp.parent == out.resolve() and tmp.name.startswith("isolated-") and
        not tmp.is_symlink() and not tmp.is_junction() and not any(
            p.name in (".git","WTF") or p.is_symlink() or p.is_junction() for p in tmp.rglob("*"))):
        shutil.rmtree(tmp)
        result["cleaned"]=not tmp.exists()
        record()
    print("Cleaned",result["cleaned"])
