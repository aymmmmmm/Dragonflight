"""Read-only V3 RGBA and release manifest checks. Pass a design folder for isolated copies."""
from pathlib import Path
from PIL import Image
import base64
import json
import sys
from package_addon import contents

addon=Path(__file__).resolve().parents[1]
design=Path(sys.argv[1]) if len(sys.argv)>1 else addon.parents[2]/"设计稿"
v3=(design/"DFUI-队伍巨龙视觉基准-V3"/"巨龙视觉基准.html").read_text("utf8")
sheets=json.JSONDecoder().raw_decode(v3.split(",sheets=",1)[1])[0]
assets=addon/"media/tex/unitframes"
pack=set(contents(addon))
total=0
assert len(sheets)==15
for key,(width,height,data) in sheets.items():
    path=assets/("party/frame.tga" if key=="uipartyframe" else "raid/"+key+".tga")
    assert path.relative_to(addon).as_posix() in pack
    with Image.open(path) as im:
        assert im.size==(width,height) and im.mode=="RGBA",key
        # V3 texture() swaps BGRA bytes 0 and 2 before drawing on its canvas.
        assert im.tobytes("raw","BGRA")==base64.b64decode(data),key
    total+=width*height
print("PASS: V3 identical RGBA",len(sheets),"sheets",total,"pixels, packaged files",len(pack))
for key in ("readycheck-waiting","readycheck-notready"):
    path=assets/"raid"/(key+".tga")
    assert path.relative_to(addon).as_posix() in pack
    with Image.open(path) as im:
        assert im.mode=="RGBA" and im.size==(64,64) and im.getbbox()
