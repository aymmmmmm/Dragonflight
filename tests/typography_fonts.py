"""Optional offline check for this game installation. Requires fonttools, mpyq and Lua 5.0.3.
Use real glyph advances with the addon's Lua fitting routines, without emulating rasterization.
"""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import re
import subprocess
import sys

from fontTools.ttLib import TTFont
import mpyq

addon = Path(__file__).resolve().parents[1]
game = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else addon.parents[2]
lua = Path(sys.argv[1]).resolve()
faces = {p.stem: p.read_bytes() for p in (addon / "media/fnt").glob("*.ttf")}
assert faces["BigNoodleTitling"] == faces["Prototype"], "Review aliases in core/tools.lua"
faces["loose"] = (game / "Fonts/FRIZQT__.TTF").read_bytes()
for filename in ("ARKai_T.ttf", "ARKai_C.ttf", "ARHei.ttf", "blei00d.ttf", "ARIALN.TTF"):
    path = game / "Fonts" / filename
    if path.exists():
        print("loose", filename, sha256(path.read_bytes()).hexdigest()[:12], flush=True)
archive = mpyq.MPQArchive(str(game / "Data/patch-Z.mpq"), listfile=False)
faces["patch-Z"] = archive.read_file(r"Fonts\FRIZQT__.TTF")

harness = r"""
function CreateFrame()
    return {RegisterEvent=function() end, SetScript=function() end}
end
function GetLocale() return "zhCN" end
dofile("core/core.lua")
dofile("core/tools.lua")
dofile("core/typography.lua")
local T=DFUI.Typography
UIParent={}
function UIParent:CreateFontString()
    local f={}
    function f:Hide() end
    function f:SetText(s) self.text=s end
    function f:SetFont(path,size,flags) self.size=size end
    function f:GetFont() return T.face,self.size,"OUTLINE" end
    function f:GetStringWidth()
        local sum=0
        local plain=string.gsub(string.gsub(self.text,"|c%x%x%x%x%x%x%x%x",""),"|r","")
        for char in string.gfind(plain,"[%z\001-\127\194-\244][\128-\191]*") do
            sum=sum+assert(advance[char],char)
        end
        return sum*self.size
    end
    return f
end
local v,p=UIParent:CreateFontString(),UIParent:CreateFontString()
for step=7,15 do
    local scale=step/10
    local header=T.GuiSize(T.reading.header,scale)
    local body=T.GuiSize(T.reading.body,scale)
    local hint=T.GuiSize(T.body,scale)
    local prompt="搜索设置，如血条大小、自动拾取"
    local w=DFUI.MeasureWidth(prompt,T.face,hint,"")
    assert(header>body and body>hint and w<=350-16-20)
    if step==15 then
        print(string.format("settings %d/%d, search %d: %.1f / 314",header,body,hint,w))
    end
end
local function bar(s,pct,h,n)
    local left=T.Bar(v,p,s,pct,120,h,n,T.face)
    local width=left+v:GetStringWidth()
    assert(width<=120 and v.size<=h and p.size==math.min(v.size,11))
    print(string.format("%s %s  %d -> %d  %.1f / 120",pct,s,n,v.size,width))
end
for _,scale in ipairs({1,.9,.85}) do
    local group,body,note=T.PanelSize(T.section,scale),T.PanelSize(T.body,scale),T.PanelSize(T.secondary,scale)
    assert(T.title/scale>group and group>body and body>note)
end
bar("3320/5000","66%",30,T.unit.healthSize)
assert(v.size==15 and p.size==11)
for _,n in ipairs({15,16}) do bar("3320/5000 +480","66%",30,n) end
bar("5000/5000 +12340","",30,15)
bar("1590/3000","53%",12,18)
bar("500","",30,16)
assert(v.size==16)
local left=T.Bar(v,p,"12345/12345","100%",54,13,9,T.face)
assert(left+v:GetStringWidth()<=54 and v.size>=6)
print(string.format("mini %s %s  %d  %.1f / 54",p.text,v.text,v.size,left+v:GetStringWidth()))
v:SetFont(T.face,11)
T.RaidName(v,"星辰法师","离线",60)
assert(string.find(v.text,"^|cff999999离线|r .+") and v:GetStringWidth()<=60)
print(string.format("%s  %.1f / 60",v.text,v:GetStringWidth()))
local s="PT-Sans-Narrow-Regular"
local n=T.Fit(s,206,T.face,20,"OUTLINE",9)
local width=DFUI.MeasureWidth(s,T.face,n,"OUTLINE")
assert(width<=206)
print(string.format("%s  20 -> %d  %.1f / 206",s,n,width))
print("PASS")
"""
plate_labels = r"""
dofile("data/preset_locale.lua")
dofile("data/ui_locale.lua")
dofile("data/plate_settings.lua")
dofile("modules/gui/plate_locale.lua")
local P=DFUI.PlateSettings
for _,lang in ipairs({"koKR","ruRU","zhTW"}) do
    DFUI.Plates={active={config={settingsLanguage=lang}}}
    for _,d in ipairs(P.fields) do
        local s=P:Label(lang,d)
        if P:RequiresEnhanced(d) then s=s.." (SuperWoW)" end
        if d.kind=="choice" or d.key=="minImprovements" then
            for _,v in ipairs(d.spec) do
                local value=v=="dragonflight" and P:SceneText("layoutOnly") or P:Text(lang,tostring(v))
                s=s.." "..value
            end
        elseif d.kind=="number" then
            s=s.." ("..d.spec[1].."–"..d.spec[2]..")"
        end
        print(lang,d.key,s)
    end
end
"""
assert "PlateLabels" in faces
for name, data in sorted(faces.items()):
    font = TTFont(BytesIO(data))
    cmap = font.getBestCmap()
    if name == "RobotoMono":
        # Only the approximation sign uses this face, at Typography.dense.
        approx = cmap[0x2248]
        assert font["glyf"][approx].numberOfContours, "Empty PvP estimate marker"
        assert 12 * font["hmtx"][approx][0] / font["head"].unitsPerEm <= 8, "PvP estimate marker too wide"
    count = sum(0x4E00 <= k <= 0x9FFF for k in cmap)
    print(name, sha256(data).hexdigest()[:12], count, flush=True)
    if name == "PlateLabels":
        # This subset only covers static labels, option text and the fallback hint.
        code = harness[:harness.index("local T=DFUI.Typography")] + plate_labels
        result = subprocess.run([lua, "-"], cwd=addon, input=code.encode("utf8"),
                                capture_output=True, check=True)
        assert not result.stderr, result.stderr
        rows = result.stdout.decode("utf8").splitlines()
        for lang in ("zhTW", "koKR", "ruRU"):
            labels = [r.split("\t", 2)[2] for r in rows if r.startswith(lang + "\t")]
            assert len(labels) == 121, (lang, len(labels))
            text = re.sub(r"\|c[a-fA-F0-9]{8}|\|r", "", "".join(labels))
            missing = sorted(c for c in set(text + "...") if ord(c) not in cmap)
            assert not missing, (lang, missing)
            print("PASS: static labels, options and hints", lang, len(labels))
        continue
    if name not in ("loose", "patch-Z", "BigNoodleTitling", "Prototype"):
        assert count == 0, "Review Chinese font list"
        continue
    required = set("●~万…离线星辰法师0123456789+ /%.kPT-Sans-Narrow-Regular搜索设置，如血条大小、自动拾取")
    assert all(ord(c) in cmap for c in required), name
    if name == "Prototype":
        continue
    metrics = font["hmtx"].metrics
    em = font["head"].unitsPerEm
    entries = [f'["{c}"]={metrics[cmap[ord(c)]][0]}/{em}' for c in sorted(required)]
    code = "local advance={" + ",".join(entries) + "}\n" + harness
    result = subprocess.run([lua, "-"], cwd=addon, input=code.encode("utf-8"),
                            capture_output=True, check=True)
    assert not result.stderr and b"PASS" in result.stdout, result.stderr
    print(result.stdout.decode("utf-8").replace("\r", "").strip())
