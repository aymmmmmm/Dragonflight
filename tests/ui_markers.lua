-- Lua 5.0.3. Optional patch-9 raid icon helpers, no game session.
local log=print
local f=assert(io.open("tests/ui_interaction.lua"))
local s=f:read("*a") f:close()
local frames,call=assert(loadstring(string.sub(s,1,assert(string.find(s,"DFUI.gui.Base=",1,true))-1).."\nreturn frames,call"))()
DFUI:InitTempDB()
DFUI:SetTempDB("Assist","enabled",true)
DFUI:SetTempDB("Assist","masterOn",true)
do
    local feature=DFUI.Assist.modules.uiCombatAlert
    local function enable(key,value) DFUI:SetTempDB("Assist",key,value) end
    enable("uiCombatAlert",true)
    feature:load()
    local b=DFUIAssistCombatAlert
    function b:SetAlpha(v) self.opacity=v end
    local function tick(elapsed,expected)
        call(b,"OnUpdate",elapsed)
        assert(math.abs(b.opacity-expected)<.0001)
    end
    local function start()
        feature.events.PLAYER_REGEN_DISABLED(feature)
        assert(b:IsShown() and b.opacity==0)
        tick(.25,.5)
    end
    start()
    tick(1.75,1)
    tick(.01,2.99/3)
    tick(1.49,.5)
    feature.events.PLAYER_REGEN_ENABLED(feature)
    assert(b.timer==0 and b.opacity==0)
    tick(2,1)
    tick(3,0)
    assert(not b:IsShown())
    for _,key in ipairs({"uiCombatAlert","masterOn","enabled"}) do
        start()
        enable(key,false)
        assert(not b:IsShown() and b.timer==0 and b.opacity==0,key)
        enable(key,true)
    end
    start()
    DFUI.Assist:OnProfileChanged()
    assert(not b:IsShown() and b.opacity==0)
    enable("uiCombatAlert",false)
    log("PASS: banner fade, retrigger, cancel, feature/master disable and profile reset")
end
DFUI:SetTempDB("Assist","uiQuickMark",true)
if arg[2] then dofile(arg[2]) end
local active=1
local target="A"
function UnitExists(u) return target and u=="target" end
function UnitName() return target end
function GetRaidTargetIndex() return active end
local result
function SetRaidTarget(u,i) result=target..i end
function GetCursorPosition() return 450,400 end
UIParent:SetWidth(1366) UIParent:SetHeight(768) UIParent:SetScale(1)
GameTooltip=CreateFrame()
local old=CreateFrame
function CreateFrame(kind,name,parent)
 local b=old(kind,name,parent)
 function b:SetAlpha(v) self.al=v end
 function b:SetBlendMode(mode) self.blend=mode end
 function b:SetTexture(p,g,bl,a) self.path=p self.fill=a end
 function b:SetTexCoord(l,r,t,d) self.uv={l,r,t,d} end
 function b:CreateTexture(_,layer)
    local t=CreateFrame(nil,nil,self)
    self[layer]=t
    return t
 end
 return b
end
DFUI.Assist.ShowQuickMarkMenu()
local menu=assert(DFUIAssistQuickMarkMenu)
local list={}
for _,b in ipairs(frames) do
    if b.parent==menu and b.iconTex then list[b.markerIdx or 0]=b end
end
call(menu,"OnUpdate",.30)
for i=0,8 do
    local b=list[i]
    local h=b.HIGHLIGHT
    assert(h.path==b.iconTex.path and h.blend=="ADD" and not h.fill)
    if i==0 then assert(h.al==.45 and b.width==22)
    else
        assert(b.width==32 and h.al==.4)
        for j=1,4 do assert(h.uv[j]==b.iconTex.uv[j]) end
    end
end
local function fire(e)
    assert(rawget(menu,e))
    event=e
    call(menu,"OnEvent")
end
local function check(active,over)
    for i=1,8 do
        assert(list[i].glowTex.al==(i==over and .6 or i==active and .35 or 0))
    end
end
check(1)
active=8
fire("RAID_TARGET_UPDATE")
check(8)
call(list[6],"OnEnter")
check(8,6)
active=6
fire("RAID_TARGET_UPDATE")
call(list[6],"OnLeave")
check(6)
target="B"
fire("PLAYER_TARGET_CHANGED")
assert(not menu:IsVisible() and not DFUIAssistQMBackdrop:IsShown())
local function released()
    assert(not rawget(menu,"PLAYER_TARGET_CHANGED") and not rawget(menu,"RAID_TARGET_UPDATE"),
        "closed quick mark menu still listening")
end
released()
call(list[8],"OnClick")
assert(not result)
for _,key in ipairs({"uiQuickMark","masterOn","enabled"}) do
    DFUI.Assist.ShowQuickMarkMenu()
    assert(menu:IsVisible())
    DFUI:SetTempDB("Assist",key,false)
    assert(not menu:IsVisible() and not DFUIAssistQMBackdrop:IsShown())
    released()
    call(list[8],"OnClick")
    assert(not result)
    DFUI:SetTempDB("Assist",key,true)
end
DFUI.Assist.ShowQuickMarkMenu()
DFUI.Assist:OnProfileChanged()
assert(not menu:IsVisible())
DFUI.Assist.ShowQuickMarkMenu()
target="C"
call(list[8],"OnClick")
assert(not result)
DFUI.Assist.ShowQuickMarkMenu()
call(list[8],"OnClick")
assert(result=="C8" and not menu:IsVisible())
DFUI.Assist.ShowQuickMarkMenu()
call(list[0],"OnClick")
assert(result=="C0" and not menu:IsVisible())
DFUI.Assist.ShowQuickMarkMenu()
DFUIAssistQMBackdrop:Hide()
assert(not menu:IsShown())
released()
log("PASS: wheel highlight masks, live updates, target changes, opt-out, apply and clear")

local plate,view=CreateFrame(),CreateFrame()
local data={mode="full",view=view,target=true}
function DFUI_Libs.libnameplate:Scan() return {[plate]=data} end
function DFUI_Libs.libnameplate:ArrowTarget(p,d) return d.target end
DFUI:SetTempDB("Assist","uiTargetArrow",true)
DFUI.Assist.modules.uiTargetArrow:load()
local function tick() call(DFUIAssistTargetArrow,"OnUpdate",.06) end
for _,style in ipairs(DFUI.Assist.TargetArrowStyles) do
    DFUI:SetTempDB("Assist","targetArrowStyle",style.name)
    view.arrowRise=12
    tick()
    local arrow=view.Arrow
    local size,x,y=DFUI.Assist.TargetArrowLayout()
    assert(arrow:IsShown() and arrow.width==size and arrow.height==size)
    assert(arrow.x==x and arrow.y==12+y and arrow.path==DFUI.Assist.TargetArrowTexture())
    log("ART",style.name,size,x,y)
    view.arrowRise=0
    tick()
    assert(arrow.y==y)
end
DFUI:SetTempDB("Assist","targetArrowStyle","Arrow1")
DFUI.Assist.ApplyTargetArrowStyle()
assert(view.Arrow.width==36*128/81)
data.target=false
tick()
assert(not view.Arrow:IsShown())
log("PASS: 8 target arrow styles, preserved aspect, plate rise, preview geometry and clearing")
