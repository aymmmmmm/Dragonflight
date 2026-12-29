local log=print
-- Offline Lua 5.0.3. Reuse the isolated TOC loader without entering a game.
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a") file:close()
local stop=assert(string.find(src,"local N=DFUI.Tweaks",1,true))
assert(loadstring(string.sub(src,1,stop-1)))()
DFUI:InitTempDB()
local function start(name)
    local fn=DFUI.modules[name].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end

-- The client updates the target icon even on the player's own faction change.
local faction,ffa,pvp="Alliance",false,true
function UnitExists(unit) return unit=="target" end
function UnitFactionGroup() return faction end
function UnitIsPVPFreeForAll() return ffa end
function UnitIsPVP() return pvp end
TargetPVPIcon=CreateFrame()
function TargetPVPIcon:SetTexture(path) self.path=path end
function TargetPVPIcon:Show() self.visible=true end
function TargetPVPIcon:Hide() self.visible=false end
function TargetPVPIcon:SetVertexColor(r,g,b) self.red=r end
function TargetFrame_CheckFaction()
    TargetPVPIcon:SetTexture("Interface\\TargetingFrame\\UI-PVP-"..faction)
end
-- Player badge geometry, confirmation-only estimate and native timer override.
local clock=0
local savedTime=GetTime
GetTime=function() return clock end
local timerMode,remaining=arg[2],90750
if timerMode=="timer" or timerMode=="refused" or timerMode=="unsupported" then
    function IsPVPTimerRunning() return true end
    function GetPVPTimer()
        if remaining=="broken" then error("provider stopped") end
        return remaining
    end
end
function UnitIsUnit(a,b)
    return a==b or a=="raid7" and b=="player" or a=="mouseover" and b=="target"
end
local owner=CreateFrame
local driver,labels=nil,{}
PlayerFrame=owner()
PlayerFrame.portrait=owner()
PlayerFrameTextureFrame=owner()
PlayerPVPIcon=owner()
PlayerPVPIconHitArea=owner()
local function observe(t)
    function t:SetTexture(v) self.path=v end
    function t:SetTexCoord(...) self.uv=arg end
    function t:SetPoint(...) self.point=arg end
    function t:SetWidth(v) self.w=v end
    function t:SetHeight(v) self.h=v end
    function t:Show() self.visible=true end
    function t:Hide() self.visible=false end
end
observe(PlayerPVPIcon)
observe(PlayerPVPIconHitArea)
function PlayerFrameTextureFrame:CreateFontString(_,layer,template)
    assert(layer=="OVERLAY" and template==nil)
    local t=owner()
    observe(t)
    function t:SetFont(face,size) self.face=face self.size=size end
    function t:SetText(s) self.text=s end
    table.insert(labels,t)
    return t
end
function CreateFrame(...)
    local f=owner(unpack(arg))
    if not driver then
        driver=f
        driver.testParent=arg[3]
        local reg=f.RegisterEvent
        function f:RegisterEvent(e)
            if e=="PVP_TIMER_UPDATE" then
                if timerMode=="unsupported" then error("missing timer event") end
                if timerMode=="refused" then return false end
            end
            return reg(self,e)
        end
    end
    return f
end
function PlayerFrame_UpdatePvPStatus()
    PlayerPVPIcon:SetTexture("stock")
end
ERR_PVP_TOGGLE_OFF,ERR_PVP_TOGGLE_ON="off","on"
PVP_TOGGLE_OFF_VERBOSE,PVP_TOGGLE_ON_VERBOSE="verbose off","verbose on"
local function send(e,a)
    this,event,arg1=driver,e,a
    assert(driver[e],e)
    driver:GetScript("OnEvent")()
end
local function at(t)
    clock=t
    this,arg1=driver,.11
    driver:GetScript("OnUpdate")()
end
start("PVPIcon")
CreateFrame=owner
if timerMode=="timer" then
    send("PLAYER_ENTERING_WORLD")
    local timer=assert(labels[1])
    assert(timer.visible and not labels[2] and driver:GetScript("OnUpdate"))
    remaining="broken"
    send("PVP_TIMER_UPDATE")
    assert(PlayerPVPIcon.visible and not timer.visible and not driver:GetScript("OnUpdate"))
    remaining="invalid"
    send("PVP_TIMER_UPDATE")
    assert(not timer.visible)
    remaining=89100
    send("PVP_TIMER_UPDATE")
    assert(timer.visible and timer.text==string.format(DFUI.L("%d秒"),89))
    -- The parent hid for longer than the timer. No OnUpdate ran in between.
    clock=clock+90
    driver:GetScript("OnShow")()
    assert(not timer.visible and not driver:GetScript("OnUpdate"))
    send("PVP_TIMER_UPDATE")
    assert(timer.visible)
    send("PLAYER_LEAVING_WORLD")
    send("PVP_TIMER_UPDATE")
    assert(not timer.visible and not driver:GetScript("OnUpdate"))
    send("PLAYER_ENTERING_WORLD")
    assert(timer.visible and driver.testParent==PlayerFrame)
    remaining=0
    send("PVP_TIMER_UPDATE")
    assert(not timer.visible and not driver:GetScript("OnUpdate"))
    log("PASS: optional PvP timer, failure, recovery and world change")
    return
elseif timerMode=="refused" or timerMode=="unsupported" then
    send("PLAYER_ENTERING_WORLD")
    assert(not labels[1] and not rawget(driver,"PVP_TIMER_UPDATE"))
    send("CHAT_MSG_SYSTEM",ERR_PVP_TOGGLE_OFF)
    assert(labels[1].visible and labels[2].visible)
    send("CHAT_MSG_SYSTEM",ERR_PVP_TOGGLE_ON)
    assert(not driver:GetScript("OnUpdate"))
    log("PASS: unavailable PvP timer event falls back to confirmation")
    return
end
DFUI:SetTempDB("PVPIcon","pvpDark",true)
for _,side in ipairs({"Alliance","Horde"}) do
    faction=side
    TargetFrame_CheckFaction()
    assert(TargetPVPIcon.path=="Interface\\AddOns\\"..(DFUI_TEST_TOC=="Dragonflight-Fix.toc" and "Dragonflight-Fix" or "Dragonflight").."\\media\\tex\\unitframes\\UI-PVP-"..side)
    assert(TargetPVPIcon.visible and TargetPVPIcon.red==.1)
end
ffa=true
TargetFrame_CheckFaction()
assert(TargetPVPIcon.path=="Interface\\TargetingFrame\\UI-PVP-FFA")
pvp,ffa=false,false
TargetFrame_CheckFaction()
assert(not TargetPVPIcon.visible)
log("PASS: native faction rewrite, both PvP badges, dark tint, free-for-all and hidden")

local badge=PlayerPVPIcon
pvp,ffa,faction=true,false,"Alliance"
send("PLAYER_ENTERING_WORLD")
assert(badge.visible and badge.w==28 and badge.h==41 and badge.uv[1]==2/512)
assert(badge.point[2]==PlayerFrame.portrait and badge.point[4]==-43 and badge.point[5]==-1)
assert(not driver:GetScript("OnUpdate"))
send("CHAT_MSG_SYSTEM","off?")
assert(not labels[1])
send("UI_INFO_MESSAGE",ERR_PVP_TOGGLE_OFF)
local timer,marker=assert(labels[1]),assert(labels[2])
assert(marker.face==DFUI.env.DFUI_FONT_PATHS.RobotoMono and marker.text=="≈" and marker.visible)
assert(marker.point[1]=="RIGHT" and marker.point[2]==timer and marker.point[3]=="LEFT")
assert(timer.point[4]==marker.w/2)
assert(timer.point[1]=="TOP" and timer.point[2]==badge and timer.point[3]=="BOTTOM" and timer.point[5]==2)
assert(timer.face==DFUI.Typography.face and timer.size==DFUI.Typography.small)
local minFmt,secFmt=DFUI.L("%d分"),DFUI.L("%d秒")
assert(timer.visible and timer.text==string.format(minFmt,5))
at(210)
assert(timer.text==string.format(minFmt,2))
-- A frame just past 90 s must already show 89 s, even at high FPS.
clock,this,arg1=210+1/144,driver,1/144
driver:GetScript("OnUpdate")()
assert(timer.text==string.format(secFmt,89))
if GetLocale()=="zhCN" then assert(marker.text..timer.text=="≈89秒")
elseif GetLocale()=="enUS" then assert(marker.text..timer.text=="≈89s") end
faction="Horde"
PlayerFrame_UpdatePvPStatus()
assert(badge.w==44 and badge.h==44 and badge.uv[1]==34/512 and badge.point[4]==-51)
assert(PlayerPVPIconHitArea.w==44 and timer.visible)
send("CHAT_MSG_SYSTEM",PVP_TOGGLE_ON_VERBOSE)
assert(not timer.visible and not marker.visible and not driver:GetScript("OnUpdate") and badge.visible)
send("CHAT_MSG_SYSTEM",PVP_TOGGLE_OFF_VERBOSE)
assert(timer.visible and marker.visible)
local expires=clock+300
at(expires-1/144)
assert(timer.visible and marker.visible)
clock,this,arg1=expires,driver,1/144
driver:GetScript("OnUpdate")()
assert(not timer.visible and not marker.visible and badge.visible and not driver:GetScript("OnUpdate"))
send("UI_ERROR_MESSAGE",ERR_PVP_TOGGLE_OFF)
pvp=false
send("UNIT_FACTION","player")
assert(not timer.visible and not marker.visible and not badge.visible)
pvp=true
send("CHAT_MSG_SYSTEM",ERR_PVP_TOGGLE_OFF)
ffa=true
send("PLAYER_FLAGS_CHANGED","player")
assert(not timer.visible and not marker.visible and badge.visible and badge.w==28 and badge.h==44 and badge.uv[1]==82/512)
faction,ffa="Neutral",false
send("UNIT_FACTION","player")
assert(not badge.visible)
faction="Alliance"
send("UI_INFO_MESSAGE",ERR_PVP_TOGGLE_OFF)
send("PLAYER_LEAVING_WORLD")
assert(not timer.visible and not marker.visible and table.getn(labels)==2)
send("CHAT_MSG_SYSTEM",ERR_PVP_TOGGLE_OFF)
local stopped=not timer.visible and not driver:GetScript("OnUpdate")
send("PLAYER_ENTERING_WORLD")
send("CHAT_MSG_SYSTEM",ERR_PVP_TOGGLE_OFF)
pvp=false
send("PLAYER_FLAGS_CHANGED","raid7")
local playerCleared=not timer.visible and not badge.visible
send("UNIT_FACTION","mouseover")
local targetCleared=not TargetPVPIcon.visible
pvp,faction=true,"Neutral"
send("UNIT_FACTION","target")
assert(stopped and playerCleared and targetCleared and not TargetPVPIcon.visible,
    "zone="..tostring(stopped).." alias player="..tostring(playerCleared).." target="..
    tostring(targetCleared).." neutral="..tostring(not TargetPVPIcon.visible))
assert(driver.testParent==PlayerFrame)
local same=UnitIsUnit
UnitIsUnit=function(a,b) return a=="target" and b=="player" or same(a,b) end
faction="Alliance"
send("UNIT_FACTION","target")
assert(badge.visible and TargetPVPIcon.visible)
pvp=false
send("PLAYER_FLAGS_CHANGED","target")
assert(not badge.visible and not TargetPVPIcon.visible)
UnitIsUnit=same
GetTime=savedTime
log("PASS: player faction badges, FFA, confirmation, timer boundaries, flag cancellation and expiry")

local original=CreateFrame
local loader
local made={}
local xp,xpMax,rest,now,level=100,1000,200,1000,10
function CreateFrame(kind,name,parent)
    local f=original(kind,name,parent)
    if not loader then loader=f end
    table.insert(made,f)
    f.visible=true
    function f:Show()
        if self.visible then return end
        self.visible=true
        if self._scripts.OnShow then self._scripts.OnShow() end
    end
    function f:Hide()
        if not self.visible then return end
        self.visible=false
        if self._scripts.OnHide then self._scripts.OnHide() end
    end
    function f:IsShown() return self.visible end
    function f:GetFrameLevel() return 1 end
    function f:GetEffectiveScale() return 1 end
    function f:EnableMouse(v) self.mouse=v end
    function f:StartMoving() self.dragging=true end
    function f:StopMovingOrSizing() self.dragging=nil end
    function f:GetStringWidth() return string.len(string.gsub(self.text or "", "|c%x%x%x%x%x%x%x%x", "")) * 5 end
    function f:SetText(value) self.text=value end
    function f:SetValue(v) self.value=v end
    function f:SetWidth(v) self.w=v end
    function f:SetHeight(v) self.h=v end
    function f:SetPoint(...) self.point=arg end
    function f:SetTexCoord(...) self.uv=arg end
    function f:SetTexture(v) self.path=v end
    function f:SetStatusBarTexture(v) self.fill=v end
    function f:CreateTexture(_,layer)
        local t=CreateFrame()
        if layer=="OVERLAY" then
            self.edges=self.edges or {}
            table.insert(self.edges,t)
        elseif layer=="BORDER" then
            self.segs=self.segs or {}
            table.insert(self.segs,t)
            function t:Show() self.visible=true end
            function t:Hide() self.visible=false end
        end
        return t
    end
    return f
end
function UnitXP() return xp end
function UnitXPMax() return xpMax end
function UnitLevel() return level end
function GetXPExhaustion() return rest end
GetTime=function() return now end
function GetWatchedFactionInfo() return "test",6,0,1000,900 end
FACTION_STANDING_LABEL6="Honored"
start("Xprep")
this,event=loader,"PLAYER_ENTERING_WORLD"
loader:GetScript("OnEvent")()
for _,key in ipairs({"xp","rep"}) do
    local b=DFUI[key.."Bar"]
    local l,r=b.edges[1],b.edges[2]
    for _,w in ipairs({200,300,400,501,700}) do
        DFUI:SetTempDB("Xprep",key.."BarWidth",w)
        for h=5,20 do
            DFUI:SetTempDB("Xprep",key.."BarHeight",h)
            assert(b.w==w and b.h==h)
            if key=="xp" then
                local s=b.xpDisplay
                local u=DFUI.XPArt[39236]
                assert(table.getn(b.edges)==2 and l==s.edge and r==s.pip)
                assert(l.path==u[1] and l.uv[1]==u[2] and l.uv[2]==u[3])
                assert(r.path==DFUI.XPArt[39238][1] and table.getn(s.ticks)==19)
                assert(s.width==w and s.height==h and math.abs(r.point[4]-.1*w)<.001)
                assert(math.abs(s.ticks[10].point[4]-w/2)<.001 and s.ticks[1].w>=1)
            else
                assert(b.w==w and b.h==h and table.getn(b.edges)==2)
                assert(l.w==r.w and l.h==r.h and l.path==DFUI.XprepArt.edge and r.path==l.path)
                assert(b.fill==DFUI.XprepArt.fill and l.uv[2]==509/512 and r.uv[1]==l.uv[2])
                assert(l.point[1]=="TOPRIGHT" and r.point[1]=="TOPLEFT" and l.point[3]=="TOP" and r.point[3]=="TOP")
                assert(math.abs(l.h*6/32-l.point[5])<.001 and math.abs(r.h*24/32-r.point[5]-h)<.001)
                assert(math.abs(l.w*(509-2.5)/509-w/2)<.001)
            end
        end
    end
end
log("PASS: 160 XP and reputation layouts including odd widths, C60 ticks, mirrored rep edges and no new layers")

-- 经验条分三段：填充、刚获得段、休息奖励段。条宽此时为 700。
local bar=DFUI.xpBar
local gainSeg,restSeg=bar.segs[1],bar.segs[2]
local function near(a,b) return math.abs(a-b)<.001 end
local function xpEvent(e,a)
    for _,f in ipairs(made) do
        if rawget(f,"PLAYER_XP_UPDATE") and f:GetScript("OnEvent") then
            this,event,arg1=f,e,a
            f:GetScript("OnEvent")()
        end
    end
end
local function frames()
    for _,f in ipairs(made) do
        local fn=f:GetScript("OnUpdate")
        if fn then this,arg1=f,.1 fn() end
    end
end
assert(table.getn(bar.segs)==2 and table.getn(bar.edges)==2)
assert(bar.value==100 and not gainSeg.visible)
assert(restSeg.visible and near(restSeg.point[4],70) and near(restSeg.w,140))
xp=150 xpEvent("UPDATE_EXHAUSTION")
xpEvent("PLAYER_XP_UPDATE")
assert(bar.value==100,"填充停在获得之前的经验")
assert(gainSeg.visible and near(gainSeg.point[4],70) and near(gainSeg.w,35))
assert(restSeg.visible and near(restSeg.point[4],105) and near(restSeg.w,140))
-- 5 秒内再次获得：从第一笔之前算起，并重新计时。
now=1003 xp=200 xpEvent("PLAYER_XP_UPDATE")
assert(bar.value==100 and near(gainSeg.w,70) and near(restSeg.point[4],140))
now=1006 frames()
assert(gainSeg.visible,"第二笔之后未满 5 秒")
-- 条宽变化时两段跟着重新定位。
DFUI:SetTempDB("Xprep","xpBarWidth",350)
assert(near(gainSeg.point[4],35) and near(gainSeg.w,35) and near(restSeg.point[4],70) and near(restSeg.w,70))
DFUI:SetTempDB("Xprep","xpBarWidth",700)
now=1008.1 frames()
assert(not gainSeg.visible and bar.value==200,"5 秒后刚获得段并入填充")
assert(not DFUI.activeScripts.XpGainSegmentScript)
-- 休息经验超过本级剩余时只画到条的末端；没有休息经验时隐藏。
xp=950 xpEvent("PLAYER_XP_UPDATE")
assert(near(restSeg.point[4],665) and near(restSeg.w,35))
now=1020 frames()
rest=nil xpEvent("UPDATE_EXHAUSTION")
assert(not restSeg.visible and not gainSeg.visible and bar.value==950)
-- 升级：经验上限变化，刚获得段立即清除。
rest=300 xp=980 xpEvent("PLAYER_XP_UPDATE")
assert(gainSeg.visible)
xpEvent("PLAYER_LEVEL_UP",11)
assert(not gainSeg.visible,"升级先到时应立即清除上一级的获得段")
xp,xpMax,level=30,1200,11 xpEvent("PLAYER_XP_UPDATE")
assert(not gainSeg.visible and bar.value==30 and near(restSeg.point[4],700*30/1200) and near(restSeg.w,700*300/1200))
log("PASS: XP bar gain and rested segments, stacking gains, expiry, resize, clamp and level up")


-- Exercise the real event handlers and native textures, including the state
-- with no available quests. No player's saved variables are consulted.
local s=bar.xpDisplay
local function invoke(f,key,a)
    this,arg1=f,a
    assert(f:GetScript(key),key)()
end
local function notify(e)
    event=e
    invoke(s.driver,"OnEvent")
end
local function step(dt)
    if s.driver:GetScript("OnUpdate") then invoke(s.driver,"OnUpdate",dt) end
end
local scans,ready,count,todo,pending,unknown=0,0,0,0,0,0
DFUI.XPQuestTotals=function()
    assert(not s.fighting,"combat log scan")
    scans=scans+1
    return ready,count,pending,todo,unknown,0
end
now=2000
level,xp,xpMax,rest=35,37362,67100,92816
start("Xprep")
for _,f in ipairs(made) do
    if rawget(f,"PLAYER_ENTERING_WORLD") and not rawget(f,"QUEST_LOG_UPDATE") and f:GetScript("OnEvent") then
        this,event=f,"PLAYER_ENTERING_WORLD"
        f:GetScript("OnEvent")()
    end
end
bar=DFUI.xpBar
s=bar.xpDisplay
assert(s.start==now and not s.panel)
assert(DFUI.XPArt[39226][1]==DFUI:GetInfoOrCons("tex").."xprep\\xp-hud.tga")
assert(DFUI.XPArt[18095][1]==DFUI:GetInfoOrCons("tex").."xprep\\xp-detail.tga")
DFUI:SetTempDB("Xprep","xpBarWidth",552)
DFUI:SetTempDB("Xprep","xpBarHeight",18)
DFUI:SetTempDB("Xprep","xpBarTextSize",17)
step(.2)
assert(scans==1 and not s.driver:GetScript("OnUpdate"))
now=now+9163*3600/7944
xp=46525
xpEvent("PLAYER_XP_UPDATE")
invoke(bar,"OnEnter")
local p=assert(s.panel)
assert(s.earned==9163 and s.left==20575 and s.kills==47 and s.normal==220)
assert(p.h==264 and not p.quests and not p.expanded and p:IsShown() and not p.mouse)
assert(p.current.text=="46,525 / 67,100" and p.current.share.text=="69.3%" and p.left.text=="20,575")
assert(p.reserve.share.text=="138.3%" and string.find(p.rate.text,"7,944",1,true))
assert(near(s.pip.point[4],552*46525/67100))
if GetLocale()=="zhCN" then
    assert(p.eta.text=="2小时36分" and p.duration.text=="1小时09分" and p.kills.text=="约 47 只")
end
invoke(bar,"OnLeave")
assert(not p:IsShown())
invoke(bar,"OnEnter")
invoke(bar,"OnMouseDown","LeftButton")
invoke(bar,"OnLeave")
assert(s.pinned and p:IsShown() and p.mouse)
invoke(p,"OnMouseDown","LeftButton")
invoke(p,"OnDragStart")
assert(p.dragging)
invoke(p,"OnDragStop")
invoke(p,"OnMouseUp","LeftButton")
assert(s.pinned and p.placed and not p.dragging)

ready,count,pending,todo=8600,3,12400,5
for i=1,200 do notify("QUEST_LOG_UPDATE") end
assert(scans==1)
step(.2)
assert(scans==2 and p.h==342 and p.quests:IsShown())
assert(near(s.turnin.w,552*8600/67100) and near(s.rested.point[4],552*55125/67100))
assert(p.quests.ready.text=="+8,600" and p.quests.pending.text=="12,400")
assert(string.find(p.quests.result.text,"82.2%",1,true) and string.find(p.quests.result.text,"28",1,true))
local created=table.getn(made)
ready=30000 notify("QUEST_LOG_UPDATE") step(.2)
assert(near(s.turnin.w,552*20575/67100) and not s.rested.visible)
assert(string.find(p.quests.result.text,DFUI.XPTracker.labels.ding,1,true))
ready,count,unknown=0,0,1 notify("QUEST_LOG_UPDATE") step(.2)
assert(p.expanded and p.quests.result.text==DFUI.XPTracker.labels.unknown and not s.turnin.visible)
unknown=0 notify("QUEST_LOG_UPDATE") step(.2)
assert(not p.expanded and not p.quests:IsShown() and p.h==264 and pending>0)
ready,count=8600,3 notify("QUEST_LOG_UPDATE") step(.2)
assert(p.expanded and table.getn(made)==created)
local before=scans
notify("PLAYER_REGEN_DISABLED")
for i=1,500 do notify("QUEST_LOG_UPDATE") step(.016) end
assert(not p.mouse and scans==before and not s.turnin.visible)
notify("PLAYER_REGEN_ENABLED") step(.2)
assert(p.mouse and scans==before+1 and s.turnin.visible)
invoke(p,"OnMouseDown","LeftButton") invoke(p,"OnMouseUp","LeftButton")
assert(not p:IsShown() and not s.pinned)
-- Exercise the actual panel anchor and title using UIParent units. At 1366
-- by 768 the old clamped panel covered the middle of the XP bar.
do
    local sw,sh,bx,by,u=1366,768,407,375,1
    local oldWidth,oldHeight,oldScale=UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale
    local oldLeft,oldTop,oldBarScale=bar.GetLeft,bar.GetTop,bar.GetEffectiveScale
    local oldX,oldY,oldSet,oldPanelScale=p.GetLeft,p.GetTop,p.SetScale,p.GetEffectiveScale
    local zoom,dragX,dragY=1,12,12
    function UIParent:GetWidth() return sw end
    function UIParent:GetHeight() return sh end
    function UIParent:GetEffectiveScale() return .8 end
    function bar:GetEffectiveScale() return .8*u end
    function bar:GetLeft() return bx/u end
    function bar:GetTop() return (sh-by)/u end
    function p:SetScale(v) zoom=v end
    function p:GetEffectiveScale() return .8*zoom end
    function p:GetLeft() return dragX/zoom end
    function p:GetTop() return (sh-dragY)/zoom end
    local function expect(side)
        assert(p.side==side and p.point[1]=="TOPLEFT" and p.point[2]==UIParent)
        local x,y=p.point[4]*zoom,-p.point[5]*zoom
        local right,bottom=x+p.w*zoom,y+p.h*zoom
        assert(x>=7.99 and y>=7.99 and right<=sw-7.99 and bottom<=sh-7.99)
        local text=(1.6*17+5)*u
        local t,b=by,by+18*u
        if by<text then b=b+text else t=t-text end
        assert(right<bx or x>bx+552*u or bottom<t or y>b,"XP tooltip overlaps its own bar or caption")
    end
    invoke(bar,"OnEnter")
    assert(p.expanded and p.w==364 and zoom==1)
    -- Experience changes can change rested coverage without changing level.
    local oldRest,oldCap,oldRemaining=s.rest,s.cap,s.left
    local xp=DFUI.XPTracker
    s.rest=0
    xp.Draw(s)
    assert(p.coverage.text==xp.labels.none and p.reserve.text=="0")
    s.rest=100
    xp.Draw(s)
    assert(p.coverage.text==xp.labels.partial and p.reserve.text=="100")
    s.cap,s.left=s.value+100,100
    xp.Draw(s)
    assert(p.coverage.text==string.format(xp.labels.through,s.level+1))
    assert(p.current.text=="46,525 / 46,625" and p.reserve.share.text=="0.2%")
    s.rest,s.cap,s.left=oldRest,oldCap,oldRemaining
    xp.Draw(s)
    assert(p.reserve.share.text=="138.3%" and p.current.text=="46,525 / 67,100")
    expect("right")
    local unchanged=p.point
    step(1)
    assert(p.point==unchanged,"idle timer should not re-anchor")
    bx=794 step(1) expect("left")
    bx,by=407,735 step(1) expect("top")
    by=4 step(1) expect("bottom")
    u,by=.75,28.175 step(1) expect("bottom")
    assert(not s.below,"caption fits above the scaled bar")
    by=22 step(1) expect("bottom")
    assert(s.below,"caption must follow the panel threshold")
    sw,sh,bx,by,u=760,480,104,231,1 step(1)
    assert(zoom>0 and zoom<1) expect("bottom")
    sw,sh,bx,by=1366,768,407,375 step(1)
    assert(zoom==1) expect("right")
    invoke(bar,"OnMouseDown","LeftButton")
    invoke(p,"OnDragStart") invoke(p,"OnDragStop") expect("manual")
    ready,count=0,0 notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==264) expect("manual")
    dragX,dragY=450,300
    invoke(p,"OnDragStart") invoke(p,"OnDragStop") expect("right")
    ready,count=8600,3 notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==342) expect("right")
    invoke(bar,"OnMouseDown","LeftButton") invoke(bar,"OnLeave")
    assert(not p:IsShown() and not p.placed)
    UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale=oldWidth,oldHeight,oldScale
    bar.GetLeft,bar.GetTop,bar.GetEffectiveScale=oldLeft,oldTop,oldBarScale
    p.GetLeft,p.GetTop,p.SetScale,p.GetEffectiveScale=oldX,oldY,oldSet,oldPanelScale
    log("PASS: four XP directions, scaled caption threshold, fallback scale, pinned drag and task resize")
end
local tab
DFUI.gui.Base={OpenConfig=function(_,id) tab=id end}
invoke(bar,"OnMouseDown","RightButton")
assert(tab==15 and not p:IsShown())
DFUI:SetTempDB("Xprep","showXpText",false)
invoke(bar,"OnEnter")
assert(not s.caption:IsShown() and p:IsShown())
DFUI:SetTempDB("Xprep","showXpBar",false)
assert(not p:IsShown() and not bar:IsShown() and not s.driver:GetScript("OnUpdate"))
DFUI:SetTempDB("Xprep","showXpBar",true)
assert(bar:IsShown())
invoke(bar,"OnEnter")
xpEvent("PLAYER_LEVEL_UP",60)
assert(not bar:IsShown() and not p:IsShown() and not s.driver:GetScript("OnUpdate"))
log("PASS: XP 35/36 two layouts, pin, drag, options, capped and unknown rewards, 700 quest events, combat deferral")
