-- Lua 5.0.3. Run in an isolated addon copy: tests/texture_fallback.lua zhCN [fix] [false|nil|zero]
local log=print
local reject=arg[3] or "false"
if arg[2]=="fix" then DFUI_TEST_TOC="Dragonflight-Fix.toc" end
local file=assert(io.open("tests/ui_settings.lua"))
local src=file:read("*a") file:close()
assert(loadstring(string.sub(src,1,assert(string.find(src,"CreateFrame = makeWidget",1,true))+string.len("CreateFrame = makeWidget")-1)))()
local M=DFUI.Motion
local old=CreateFrame
local denied={}
local motion={23552,5518,609618,235399,27221,20885,20886,20887,20888}
local function missing(path)
    if type(path)~="string" then return end
    if string.find(path,"\\edges\\",1,true) or string.find(path,"\\skill\\",1,true)
        or string.find(path,"rank%-%a+%-%d%.tga$") then return true end
    for _,id in ipairs(motion) do
        if string.find(path,"\\motion\\"..id.."-",1,true) then return true end
    end
end
function CreateFrame(...)
    local f=old(unpack(arg))
    function f:SetTexture(path)
        if missing(path) then
            denied[path]=true
            -- Deliberately leave the last successful texture on this region.
            if reject=="false" then return false elseif reject=="zero" then return 0 end
            return nil
        end
        self.path=path
        return true
    end
    return f
end
local parent=CreateFrame("Frame",nil,UIParent)
parent:SetWidth(256) parent:SetHeight(16)
local function effect()
    return {layers={},host=parent,preview=true,duration=3}
end
local sample=DFUI.CreateCastSample(parent)
for _,kind in ipairs({"cast","channel","craft"}) do
    sample:UpdateBarVisual(.4,kind)
    local b=sample.barTexture
    assert(b.path==M.castBase and b.uv[3]==0 and b.uv[4]==1 and not b.castDetail)
    assert(sample.spark.path=="Interface\\CastingBar\\UI-CastingBar-Spark" and sample.spark.blend=="ADD")
    assert(sample.spark.w==3 and sample.spark.uv[1]==.25 and sample.spark.uv[2]==.75)
    assert(not sample.glow.layers[1]:IsShown())
end
assert(string.find(sample.flashTex.path,"castbar\\CastingBarFrameFlash.tga",1,true))
for _,kind in ipairs({"finish","craft","channel","corner"}) do
    local e=effect()
    M.preview[kind](e,.1)
    assert(not e.layers[1]:IsShown())
end
for _,kind in ipairs({"reticle","expiry"}) do
    local e=effect()
    M.preview[kind](e,.1)
    assert(e.layers[1]:IsShown() and not e.layers[2]:IsShown())
end
local xp=DFUI.XPTracker.Bar(CreateFrame("StatusBar",nil,parent))
DFUI.XPTracker.Resize(xp,{xpBarWidth=400,xpBarHeight=18})
xp.cap,xp.value,xp.rest=100,40,20
DFUI.XPTracker.Paint(xp)
assert(xp.fill.w==160 and xp.rested.w==80 and not xp.join:IsShown() and not xp.bar.dfValueTip:IsShown())
assert(M.rowPath()=="Interface\\Buttons\\WHITE8X8")
do
    local card=parent:CreateTexture()
    local path=M.rowPath()
    card:SetTexture(path)
    M.lootTint(card,path,0,.44,1)
    assert(card.rgb[1]==0 and card.rgb[2]==.44 and card.rgb[4]==.12)
    M.lootTint(card,path)
    assert(card.rgb[1]==.06 and card.rgb[4]==.35)
    M.lootCard(card,path,1)
    assert(not card:IsShown())
    M.lootCard(card,path,2)
    assert(card.path=="Interface\\QuestFrame\\UI-QuestTitleHighlight")
end
local e=effect()
for _,id in ipairs({20885,20887}) do
    for i=0,2 do
        for _,p in ipairs({0,1}) do
            local t=M.sprite(e,1,id,100,12,0,0,1,p,i)
            assert(not t:IsShown() and not t.path)
        end
    end
end
for _,id in ipairs({20886,20888,235399}) do assert(not M.sprite(e,1,id,50,12):IsShown()) end
for _,id in ipairs({5518,609618}) do
    local bg=M.sprite(e,1,id,300,90)
    assert(bg:IsShown() and type(bg.path)=="number" and bg.w>=200)
end
for _,p in ipairs({0,.5,1}) do
    local pin=M.sprite(e,1,23552,65,75,0,0,1,p)
    assert(pin:IsShown() and pin.path=="Interface\\Cooldown\\star4" and pin.uv[2]==1)
end
local restored=M.sprite(e,1,20882,50,12)
assert(restored:IsShown() and not restored.pageMissing and string.find(restored.path,"20882-",1,true))
local profession=effect()
profession.data="enchanting"
for _,time in ipairs({.8,1.4,2}) do
    M.preview.profession(profession,time)
    local bar=profession.layers[1]
    assert(bar:IsShown() and bar.rankStatic and bar.uv[3]==1/512 and bar.uv[4]==19/512)
    assert(not profession.layers[2]:IsShown())
end
-- Include every additional page, not just the longest animation. The
-- original page must still be valid after switching back to frame zero.
local rank=parent:CreateTexture(nil,"BORDER")
for _,kit in ipairs({"alchemy","blacksmithing","cooking","enchanting","engineering","fishing",
    "herbalism","inscription","jewelcrafting","leatherworking","mining","skinning","tailoring"}) do
    local last=M.rankIndex(kit,2)
    for i=24,last,24 do
        local top,bottom=M.rankBounds(rank,kit,i)
        assert(rank.rankStatic and rank.path==M.rankPath(kit,0) and top==1/512 and bottom==19/512)
    end
    M.rankBounds(rank,kit,0)
    assert(not rank.rankStatic and rank.path==M.rankPath(kit,0))
end
local A=DFUI.SkillAlerts
local W=A.widgets
for _,k in ipairs({"add","arrow","auras","bar","barbg","empty","eye","gear","left","mid","minus","plus","selected","sound","spells","tab","team"}) do
    local t=W.art(parent,k,0,0,30,30)
    assert(t.path and (type(t.path)=="number" or string.find(t.path,"Interface\\",1,true)==1),k)
    if t.uv then assert(t.uv[2]==1 and t.uv[4]==1) end
end
for _,k in ipairs({"ants","flash"}) do
    A:Play(parent,{effect=k,color=1})
    local a=parent.dfEffects["alert"..k].layers[1]
    assert(a.useStock and a:IsShown() and string.find(a.path,k=="ants" and "457294-" or "35433-",1,true))
end
local count=0
for path in pairs(denied) do count=count+1 end
-- 15 edges, 21 live motion sheets, 26 profession pages and 19 skill assets.
assert(count==81,count)
log("PASS texture fallback",GetLocale(),DFUI_TEST_TOC or "standard",reject,count)
