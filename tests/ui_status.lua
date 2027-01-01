local log=print
-- Offline Lua 5.0.3. Reuse the isolated TOC loader without entering a game.
if arg[2]=="xp-fix" then DFUI_TEST_TOC="Dragonflight-Fix.toc" end
-- Local OCTO combat strings, English fallback and a reordered fixture.
if arg[1]=="zhCN" then
    COMBATLOG_XPGAIN_FIRSTPERSON="%s死亡，你获得%d点经验值。"
    COMBATLOG_XPGAIN_EXHAUSTION1="%s死亡，你获得了%d点经验值。（%s点经验值的%s奖励）"
elseif arg[1]=="deDE" then
    COMBATLOG_XPGAIN_FIRSTPERSON="%s stirbt, Ihr erhaltet %d Erfahrung."
    COMBATLOG_XPGAIN_EXHAUSTION1="%s stirbt, Ihr erhaltet %d Erfahrung. (%s EP %s-Bonus)"
elseif arg[1]=="esES" then
    COMBATLOG_XPGAIN_FIRSTPERSON="%s muere, ganas %d de experiencia."
    COMBATLOG_XPGAIN_EXHAUSTION1="%s muere, ganas %d de experiencia. (%s exp %s bonus)"
elseif arg[1]=="ruRU" then
    COMBATLOG_XPGAIN_FIRSTPERSON="%s погибает, вы получаете %d ед. опыта."
    COMBATLOG_XPGAIN_EXHAUSTION1="%1$s погибает, вы получаете %2$d ед. опыта (%4$s: %3$s)."
else
    COMBATLOG_XPGAIN_FIRSTPERSON="%s dies, you gain %d experience."
    COMBATLOG_XPGAIN_EXHAUSTION1="%s dies, you gain %d experience. (%s exp %s bonus)"
end
COMBATLOG_XPGAIN_EXHAUSTION2="%2$d XP / %1$s (%4$s +%3$s)"
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a") file:close()
local stop=assert(string.find(src,"local N=DFUI.Tweaks",1,true))
assert(loadstring(string.sub(src,1,stop-1)))()
DFUI:InitTempDB()
do
    local defaults=DFUI.defaults.Xprep
    assert(defaults.showXpOnGain==nil and DFUI.tempDB.Xprep.hoverXP)
    -- Generate an old export with the real codec, then import under today's schema.
    for _,timed in ipairs({true,false}) do
        defaults.showXpOnGain={true,"checkbox"}
        local old={Xprep={showXpText=true,hoverXP=false,showXpOnGain=timed,showRepOnGain=true}}
        local code=DFUI:SerializeProfile(nil,old)
        defaults.showXpOnGain=nil
        local imported=assert(DFUI:DeserializeProfile(code)).Xprep
        assert(imported.showXpOnGain==nil and imported.hoverXP==timed and imported.showRepOnGain)
    end
end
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
local compactHUD=arg[2]=="xp-512"
if compactHUD and arg[1]=="zhCN" then dofile("tests/xp_atlas.lua") end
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
    function f:SetAlpha(a) self.alpha=a end
    function f:SetGradientAlpha(...) self.gradient=arg end
    function f:SetTexCoord(...) self.uv=arg end
    function f:SetTexture(v)
        if compactHUD and v==DFUI.XPArt[17112][1] then
            self.path=nil
            if arg[1]=="zhCN" then return 0 end
            return nil
        end
        self.path=v
    end
    function f:GetTexture() return self.path end
    function f:SetBlendMode(v) self.blend=v end
    function f:SetStatusBarTexture(v) self.fill=v end
    function f:CreateTexture(_,layer)
        local t=CreateFrame()
        t.layer=layer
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
                local u=s.atlas[17117]
                assert(table.getn(b.edges)==1 and l==s.edge)
                assert(l.path==u[1] and l.uv[1]==u[2] and l.uv[2]==u[3])
                assert(s.width==w and s.height==h and s.bg.w==w)
                assert(math.abs(l.w*563/571-w)<.001 and math.abs(l.point[4]+l.w*2/571)<.001)
                assert(math.abs(l.h*9/17-s.bg.h)<.001 and math.abs(s.bg.point[5]+l.h*2/17)<.001)
                assert(s.fill.point[2]==s.bg and math.abs(s.fill.w-.1*w)<.001)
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
log("PASS: 160 XP and reputation layouts including odd widths, Dragonflight frame and mirrored rep edges")

-- 当前经验立即入账，0.9 秒闪光叠加在末端。条宽此时为 700。
local bar=DFUI.xpBar
local atlas=bar.xpDisplay.atlas
local path=DFUI:GetInfoOrCons("tex").."xprep\\"..(compactHUD and "xp-hud-512.tga" or "xp-hud.tga")
assert((atlas~=DFUI.XPArt)==compactHUD)
if compactHUD then
    assert(atlas[17145][3]==504/512 and atlas[17117][3]==511/512)
    assert(atlas[20884][2]==1/512 and atlas[20884][4]==73/512)
    assert(atlas[20879][2]==1/512 and atlas[20879][4]==227/512)
    assert(atlas[37849][4]==381/512 and atlas[39469][2]==62/512)
end
for _,key in ipairs({"bg","rested","fill","shade","gain","edge"}) do
    assert(bar.xpDisplay[key].path==path,key)
end
local gain,restSeg=bar.xpDisplay.gain,bar.xpDisplay.rested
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
local function checkFrame(id,index)
    local a=atlas[id]
    local u=math.mod(index,4)*116/(compactHUD and 512 or 1024)
    local v=math.floor(index/4)*22/(compactHUD and 512 or 256)
    assert(gain.visible and gain.path==a[1] and gain.blend=="ADD")
    assert(gain.uv[1]==a[2]+u and gain.uv[2]==a[3]+u)
    assert(gain.uv[3]==a[4]+v and gain.uv[4]==a[5]+v)
end
assert(table.getn(bar.segs)==2 and table.getn(bar.edges)==1 and not bar.xpDisplay.turnin)
local shade=bar.xpDisplay.shade
local function head() return gain.point[4]+gain.w end
assert(gain.layer=="ARTWORK" and bar.xpDisplay.fill.layer=="BORDER")
assert(bar.value==100 and not gain.visible)
assert(restSeg.visible and near(restSeg.point[4],70) and near(restSeg.w,140))
xp=150 xpEvent("UPDATE_EXHAUSTION")
assert(not gain.visible and bar.value==150)
xpEvent("PLAYER_XP_UPDATE")
assert(bar.value==150 and near(bar.xpDisplay.fill.w,105))
assert(restSeg.visible and near(restSeg.point[4],105) and near(restSeg.w,140))
assert(near(head(),71) and near(gain.w,gain.h*3.25))
assert(shade.visible and near(shade.point[4],70) and near(shade.w,35))
assert(shade.gradient[1]=="HORIZONTAL" and shade.uv[2]==bar.xpDisplay.fill.uv[2])
assert(not bar.xpDisplay.caption:IsShown() and not bar.xpDisplay.panel)
checkFrame(20879,0)
local uv=gain.uv
now=1000.01 frames()
assert(gain.uv==uv,"同一帧不重复写贴图坐标")
now=1000.14 frames()
assert(near(head(),97.25) and near(shade.point[4]+shade.w,105))
checkFrame(20879,4)
-- 连续入账接续当前光点，不能跳回起点、直接跳到终点或重播第零帧。
xp=200 xpEvent("PLAYER_XP_UPDATE")
checkFrame(20879,4)
assert(near(head(),97.25) and near(shade.point[4]+shade.w,140))
assert(bar.value==200 and near(bar.xpDisplay.fill.w,140) and near(restSeg.point[4],140))
-- 改宽和同值通知不能重播或延长闪光。
DFUI:SetTempDB("Xprep","xpBarWidth",350)
assert(near(head(),49.125) and near(shade.point[4]+shade.w,70) and near(restSeg.w,70))
DFUI:SetTempDB("Xprep","xpBarWidth",700)
now=1000.5 frames()
assert(near(head(),141) and not shade.visible)
xpEvent("PLAYER_XP_UPDATE")
checkFrame(20879,15)
now=1000.899 frames()
checkFrame(20879,27)
now=1000.9 frames()
assert(not gain.visible and not DFUI.activeScripts.XpGainSegmentScript)
assert(not bar.xpDisplay.caption:IsShown() and not DFUI.activeScripts.XpGainTimerScript)
assert(not bar.xpDisplay.driver:GetScript("OnUpdate"))
-- 休息经验超过本级剩余时只画到条的末端。没有休息经验时播放紫色闪光。
xp=950 xpEvent("PLAYER_XP_UPDATE")
assert(near(restSeg.point[4],665) and near(restSeg.w,35))
assert(near(head(),141))
do
    local x=head()
    for i=0,27 do
        now=1000.9+(i+.5)*.9/28 frames()
        checkFrame(20879,i)
        assert(head()>=x and head()<=666 and not bar.xpDisplay.caption:IsShown())
        if i>=12 then assert(near(head(),666) and not shade.visible) end
        x=head()
    end
end
now=1020 frames()
rest=nil xpEvent("UPDATE_EXHAUSTION")
assert(not restSeg.visible and not gain.visible and bar.value==950)
xp=960 xpEvent("PLAYER_XP_UPDATE")
checkFrame(20884,0)
assert(shade.visible)
now=1020.7 frames()
xp=970 xpEvent("PLAYER_XP_UPDATE")
assert(near(head(),673) and shade.visible)
checkFrame(20884,8)
DFUI:SetTempDB("Xprep","showXpBar",false)
assert(not gain.visible and not shade.visible and not DFUI.activeScripts.XpGainSegmentScript)
DFUI:SetTempDB("Xprep","showXpBar",true)
assert(not gain.visible)
rest=300 xp=980 xpEvent("PLAYER_XP_UPDATE")
assert(gain.visible)
xpEvent("PLAYER_LEVEL_UP",11)
assert(not gain.visible,"升级先到时应立即清除上一级的闪光")
xp,xpMax,level=29,1200,11 xpEvent("PLAYER_XP_UPDATE")
assert(gain.visible and near(head(),1) and bar.value==29 and not bar.xpDisplay.caption:IsShown())
xp=30 xpEvent("PLAYER_XP_UPDATE")
assert(bar.value==30 and near(restSeg.point[4],700*30/1200) and near(restSeg.w,700*300/1200))
now=1020.85 frames()
assert(gain.visible and near(gain.point[4],0) and near(gain.w,18.5))
assert(gain.uv[1]>atlas[20879][2] and gain.uv[2]==atlas[20879][3] and not shade.visible)
now=1022 frames()
log("PASS: XP 28-frame gain flares, stacking, expiry, resize, crop, hide and level up")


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
-- A level and new cap may arrive several seconds before the XP reset.
local earnedBefore=s.earned
level,xpMax=12,1450
xpEvent("PLAYER_LEVEL_UP",12)
for i=1,5 do step(2) end
assert(s.provisional and not s.caption:IsShown())
xp=20 xpEvent("PLAYER_XP_UPDATE")
assert(not s.provisional and s.earned==earnedBefore+1190)
assert(not s.caption:IsShown() and not s.panel and gain.visible and near(head(),1))
now=now+1 step(1)
assert(not gain.visible and not s.driver:GetScript("OnUpdate"))
-- The reputation timer must still work without waking the XP text or panel.
do
    local watched=GetWatchedFactionInfo
    GetWatchedFactionInfo=function() return "test",6,0,1000,920 end
    xpEvent("UPDATE_FACTION")
    assert(DFUI.activeScripts.RepGainTimerScript and not s.caption:IsShown() and not s.panel)
    for i=1,51 do frames() end
    assert(not DFUI.activeScripts.RepGainTimerScript and not DFUI.activeScripts.XpGainTimerScript)
    GetWatchedFactionInfo=watched
end
local function newCharacter()
    made={} -- Only dispatch events to the next character's frames.
    start("Xprep")
    for _,f in ipairs(made) do
        if rawget(f,"PLAYER_ENTERING_WORLD") and not rawget(f,"QUEST_LOG_UPDATE") and f:GetScript("OnEvent") then
            this,event=f,"PLAYER_ENTERING_WORLD"
            f:GetScript("OnEvent")()
        end
    end
    bar=DFUI.xpBar
    s=bar.xpDisplay
end

-- A level 5 player with only The Stolen Journal (0/1) still has 560 XP in progress.
do
    local done,empty
    function GetNumQuestLogEntries() if empty then return 0,0 end return 2,1 end
    function GetQuestLogTitle(i)
        if i==1 then return "寒脊山谷",0,nil,true end
        return "被窃取的日记",5,nil,nil,nil,done
    end
    function GetNumQuestLeaderBoards() return 1 end
    level,xp,xpMax,rest=5,1495,2800,3150
    newCharacter()
    step(.2)
    invoke(bar,"OnEnter")
    local p=s.panel
    local q=assert(p.quests,"unfinished quests disappeared without a turn-in")
    assert(p.h==273 and q:IsShown() and not q.turnin:IsShown() and not s.turnin)
    assert(q.pending.text=="560" and q.pendingPct.text=="20.0%" and s.todo==1)
    if GetLocale()=="zhCN" then assert(q.pendingText.text=="未完成任务  1 个") end
    pfQuest={questlog={[999999]={qlogid=2,title="被窃取的日记"}}}
    notify("QUEST_LOG_UPDATE") step(.2)
    assert(s.missing==0 and q.pending.text=="560","unknown ID obscured a unique matching reward")
    pfQuest=nil
    done=1 notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==317 and q.turnin:IsShown() and not s.turnin and q.ready.text=="+560")
    assert(near(s.rested.point[4],s.fill.w))
    assert(string.find(q.result.text,"73.4%",1,true))
    done=nil notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==273 and not q.turnin:IsShown() and q.pending.text=="560")
    notify("PLAYER_REGEN_DISABLED") notify("QUEST_LOG_UPDATE") step(1)
    assert(p.h==239 and not q:IsShown())
    notify("PLAYER_REGEN_ENABLED") step(.2)
    assert(p.h==273 and q:IsShown() and q.pending.text=="560")
    empty=true notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==239 and not q:IsShown())
    invoke(bar,"OnLeave") step(.21)
    assert(not p:IsShown() and not s.driver:GetScript("OnUpdate"))
    log("PASS: level 5 journal, 560 XP pending only, ready, combat, restored and empty")
end

-- The journal is closed. pfQuest publishes IDs after the native update and
-- replaces its table on every scan, even when nothing has changed.
do
    local entries={
        {"千针石林",0,header=true},{"小赫米特·奈辛瓦里",31,5762,done=1},{"流放者马特克",35,1106,done=true},
        {"码头管理员迪兹维格",36,1111,done=true},{"地精赞助商",37,1178,done=1},{"荒芜之地",0,header=true},
        {"[unindexed title]",42,41280} -- Exercise a delayed ID even after new translations ship.
    }
    local scans=0
    function GetNumQuestLogEntries() scans=scans+1 return table.getn(entries),5 end
    function GetQuestLogTitle(i)
        local q=entries[i]
        return q[1],q[2],nil,q.header,nil,q.done
    end
    function GetNumQuestLeaderBoards(i) return i==7 and 1 or 0 end
    pfQuest={questlog={}}
    function pfQuest:UpdateQuestlog()
        local nextLog={}
        for i,q in ipairs(entries) do
            if q[3] then nextLog[q[3]]={qlogid=i,title=q[1]} end
        end
        self.questlog=nextLog
        return true
    end
    level,xp,xpMax,rest=40,2724,90700,102038
    newCharacter()
    notify("QUEST_LOG_UPDATE") step(.2)
    invoke(bar,"OnEnter")
    local q=s.panel.quests
    local unknown=DFUI.XPTracker.labels.unknown
    assert(scans==1 and s.count+s.unknown==4 and s.todo+s.missing==1)
    assert(q.ready.text=="+2,750 + ?" and q.pending.text==unknown and q.result.text=="≥ 6.0%")
    assert(pfQuest:UpdateQuestlog())
    step(.2)
    assert(scans==2 and s.count==4 and s.todo==1,"delayed IDs must refresh XP without a native event")
    assert(q.ready.text=="+4,710" and q.pending.text=="3,200" and string.find(q.result.text,"8.2%",1,true))
    assert(not s.turnin and near(s.rested.point[4],s.width*2724/90700))
    entries[5][3]=1180 -- Same title, level and XP. Remember the new ID even when totals match.
    pfQuest:UpdateQuestlog() step(.2)
    for i=1,60 do pfQuest:UpdateQuestlog() step(1) end
    assert(scans==3,"identical journal contents caused extra scans")
    entries[5][3]=nil
    pfQuest:UpdateQuestlog() step(.2)
    assert(scans==4 and q.ready.text=="+4,000 + ?" and q.pending.text=="3,200" and q.result.text=="≥ 7.4%")
    notify("PLAYER_REGEN_DISABLED")
    entries[5][3]=1181 -- Same name, different reward.
    for i=1,5 do pfQuest:UpdateQuestlog() step(1) end
    assert(scans==4 and not q:IsShown())
    notify("PLAYER_REGEN_ENABLED") step(.2)
    assert(scans==5 and q.ready.text=="+4,285")
    DFUI:SetTempDB("Xprep","showXpBar",false)
    entries[5][3]=1178
    pfQuest:UpdateQuestlog() step(.2)
    assert(scans==5 and not s.driver:GetScript("OnUpdate"))
    DFUI:SetTempDB("Xprep","showXpBar",true)
    notify("QUEST_LOG_UPDATE")
    pfQuest:UpdateQuestlog()
    step(.2)
    assert(scans==6 and s.ready==4710)
    -- When supported, an indexed link disambiguates these same-level quests
    -- even before pfQuest finishes. A link for a reused slot must be ignored.
    local oldLink=GetQuestLink
    local link="|cffffff00|Hquest:1181:37|h[地精赞助商]|h|r"
    function GetQuestLink(i) if i==5 then return link end end
    entries[5][3]=nil
    pfQuest:UpdateQuestlog() step(.2)
    assert(s.ready==4285 and s.unknown==0)
    link="|Hquest:1181:37|h[旧任务]|h"
    notify("QUEST_LOG_UPDATE") step(.2)
    assert(s.ready==4000 and s.unknown==1)
    link="|Hquest:1181:36|h[地精赞助商]|h"
    notify("QUEST_LOG_UPDATE") step(.2)
    assert(s.ready==4000 and s.unknown==1)
    invoke(bar,"OnLeave") step(.21)
    link="|Hquest:1178:37|h[地精赞助商]|h"
    invoke(bar,"OnEnter") step(.2)
    assert(s.ready==4710 and s.unknown==0 and q.ready.text=="+4,710")
    GetQuestLink=oldLink
    pfQuest,GetNumQuestLogEntries,GetQuestLogTitle,GetNumQuestLeaderBoards=nil,nil,nil,nil
    log("PASS: delayed pfQuest IDs, identical rewards, ambiguity, combat deferral and hidden XP bar")
end
-- Replay the level 35 Northwind/Balor journal against the packaged Octo tables.
do
    local entries={
        {"需要蹄铁",28,1350},{"援助学校",32,1650},{"比铁还要黑",32,2150},
        {"制奴者",33,2950,1},{"舍伍德采石场的苦难",34,1950},{"最后几行",27,1850},
        {"无尽风暴",29,2500},{"巴洛自有月光照",30,2500},{"来自大海的怀疑",30,240},
        {"污秽精华",30,2600},{"真菌热",31,2800},{"刺痛的催眠曲",32,3000},
        {"一位母亲的关心",34,750,1}
    }
    function GetNumQuestLogEntries() return table.getn(entries),table.getn(entries) end
    function GetQuestLogTitle(i)
        local e=entries[i]
        return e[1],e[2],nil,nil,nil,e[4]
    end
    level,xp,xpMax,rest=35,21280,67100,71253
    newCharacter()
    step(.2)
    invoke(bar,"OnEnter")
    local q=s.panel.quests
    assert(s.count==2 and s.todo==11 and s.unknown==0 and s.missing==0)
    local gui=DFUI.tempDB["GUI-Dragonflight"]
    local font,w,h,u,b=gui.guiFontScale,UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale,bar.GetEffectiveScale
    for _,screen in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        for _,zoom in ipairs({.8,1}) do
            local pixels=screen[2]/768*zoom
            function UIParent:GetWidth() return screen[1]/pixels end
            function UIParent:GetHeight() return screen[2]/pixels end
            function UIParent:GetEffectiveScale() return zoom end
            bar.GetEffectiveScale=UIParent.GetEffectiveScale
            for scale=7,15 do
                gui.guiFontScale=scale/10
                DFUI.XPTracker.Draw(s)
                assert(q.ready.text=="+3,700" and q.pending.text=="22,590" and string.find(q.result.text,"37.2%",1,true))
                local p=s.panel
                assert(p.posX>=7.99 and p.posX+p.w*p.zoom<=UIParent:GetWidth()-7.99)
                assert(p.posY>=7.99 and p.posY+p.h*p.zoom<=UIParent:GetHeight()-7.99)
            end
        end
    end
    gui.guiFontScale,UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale,bar.GetEffectiveScale=font,w,h,u,b
    local frame=QuestLogFrame
    QuestLogFrame={dfJournal=true,IsVisible=function() return false end}
    start("QuestLogXP")
    QuestLogFrame=frame
    local function check(i,title,lvl,text)
        assert(DFUI.QuestRewardText(i,title,lvl)==text,title)
    end
    for i,e in ipairs(entries) do check(i,e[1],e[2],e[3].." XP") end
    check(4,"The Slavemakers",33,"2950 XP")
    do
        local oldBook,oldRest,oldDead=GetSpellName,GetRestState,UnitIsDeadOrGhost
        local book={{"龟速模式",50000}}
        function GetSpellName(i) if book[i] then return book[i][1],"",book[i][2] end end
        function GetRestState() return 1,"Rested",1.75 end
        xpEvent("SPELLS_CHANGED") step(.2)
        assert(s.normal==110 and s.ready==3700 and s.pending==22590)
        assert(string.find(s.panel.each.text,"110 × 1.75",1,true))
        UnitIsDeadOrGhost=function() return true end
        xp=20000 xpEvent("PLAYER_XP_UPDATE")
        assert(bar.value==20000 and s.lastValue==20000 and s.earned==0)
        assert(s.lost==1280 and s.panel.earned.text=="-1,280" and s.panel.eta.text=="—")
        assert(s.panel.earned.title.text==DFUI.XPTracker.labels.net and not s.gain.visible)
        UnitIsDeadOrGhost=oldDead
        xp=21280 xpEvent("PLAYER_XP_UPDATE")
        assert(s.earned==1280 and s.panel.earned.text=="0" and s.panel.rate.text=="—")
        book={{"War Mode",50008}}
        xpEvent("SPELLS_CHANGED") step(.2)
        assert(s.normal==253 and s.ready==4256 and s.panel.kills.title.text==DFUI.XPTracker.labels.outdoor)
        book={{"Trial of Heroism",57846}}
        xpEvent("SPELLS_CHANGED") step(.2)
        assert(s.kills==nil and s.panel.kills.text=="—" and s.unknown==2)
        book={{"Exhaustion",50004}}
        xpEvent("SPELLS_CHANGED") step(.2)
        assert(s.rest==0 and not s.rested.visible and s.panel.coverage.text==DFUI.XPTracker.labels.none)
        book={}
        xpEvent("SPELLS_CHANGED") step(.2)
        assert(s.rest==rest and s.normal==220 and s.ready==3700)
        GetSpellName,GetRestState=oldBook,oldRest
    end
    check(10,"污秽的本质",30,"2600 XP")
    check(1,"展示",42,"3200 XP")
    -- Positive XP, explicit zero and an unknown reward must remain distinct.
    entries={{"translated",33,2950,1},{"zero",60,0,1},{"[unknown]",35,0,1}}
    pfQuest={questlog={[41645]={qlogid=1,title="translated"},[50311]={qlogid=2,title="zero"}}}
    notify("QUEST_LOG_UPDATE") step(.2)
    assert(s.ready==2950 and s.count==2 and s.unknown==1 and q.ready.text=="+2,950 + ?")
    level=60
    if GetLocale()=="zhCN" then check(1,"制奴者",33,"1金 71银") end
    invoke(bar,"OnLeave") step(.21)
    pfQuest,GetNumQuestLogEntries,GetQuestLogTitle=nil,nil,nil
    log("PASS: Octo rewards 13 rows, ready 3700, pending 22590, translation fallback, zero and unknown")
end
-- Reproduce the submitted screenshot through the bar, tooltip and quest preview.
do
    local book,totals,restState=GetSpellName,DFUI.XPQuestTotals,GetRestState
    level,xp,xpMax,rest=37,2354,76100,85613
    DFUI.XPQuestTotals=function() return 2100,2,31400,13,0,0 end
    newCharacter()
    step(.2)
    invoke(bar,"OnEnter")
    local p=s.panel
    assert(p.reserve.share.text=="112.5%" and s.kills==184 and s.caption.mobs.text=="184")
    assert(string.find(p.quests.result.text,"179",1,true))
    GetSpellName=function(i) if i==1 then return "龟速模式" end end
    xpEvent("SPELLS_CHANGED") step(.2)
    assert(s.kills==367 and s.normal==115 and s.caption.mobs.text=="367")
    assert(p.quests.ready.text=="+2,100" and p.quests.pending.text=="31,400")
    assert(string.find(p.quests.result.text,"357",1,true))
    assert(string.find(p.each.text,"115 × 1.75",1,true))
    GetRestState=function() return 1,"Rested",1.5 end
    xpEvent("UPDATE_EXHAUSTION")
    assert(s.kills==428 and string.find(p.each.text,"115 × 1.5",1,true))
    GetSpellName=function() end
    xpEvent("SPELLS_CHANGED")
    GetSpellName,DFUI.XPQuestTotals,GetRestState=book,totals,restState
    invoke(bar,"OnLeave") step(.21)
    log("PASS: OCTO level 37 rested 184/179, slow 367/357, live multiplier change")
end
local scans,ready,count,todo,pending,unknown=0,0,0,0,0,0
DFUI.XPQuestTotals=function()
    assert(not s.fighting,"combat log scan")
    scans=scans+1
    return ready,count,pending,todo,unknown,0
end
now=2000
level,xp,xpMax,rest=35,37362,67100,92816
newCharacter()
assert(s.start==now and not s.panel)
assert(DFUI.XPArt[17145][1]==DFUI:GetInfoOrCons("tex").."xprep\\xp-hud.tga")
assert(DFUI.XPArt[18095][1]==DFUI:GetInfoOrCons("tex").."xprep\\xp-detail.tga")
DFUI:SetTempDB("Xprep","xpBarWidth",552)
DFUI:SetTempDB("Xprep","xpBarHeight",18)
DFUI:SetTempDB("Xprep","xpBarTextSize",17)
step(.2)
assert(scans==1 and not s.driver:GetScript("OnUpdate"))
xpEvent("PLAYER_XP_UPDATE")
assert(not s.caption:IsShown() and not DFUI.activeScripts.XpGainTimerScript and not s.panel)
s.caption:Show()
assert(s.caption.clock:IsShown() and s.caption.eta:IsShown() and s.caption.eta.text=="—")
assert(not s.panel and not s.driver:GetScript("OnUpdate"))
s.caption:Hide()
now=now+9163*3600/7944
xp=46525
xpEvent("PLAYER_XP_UPDATE")
assert(not s.caption:IsShown() and not s.panel and not DFUI.activeScripts.XpGainTimerScript)
invoke(bar,"OnEnter")
local p=assert(s.panel)
assert(s.earned==9163 and s.left==20575 and s.kills==54 and s.normal==220)
assert(p.h==239 and not p.quests and p:IsShown() and not p.mouse and not p.close:IsShown())
assert(p.current.text=="46,525 / 67,100" and p.current.share.text=="69.3%" and p.left.text=="20,575")
assert(p.reserve.share.text=="138.3%" and string.find(p.rate.text,"7,944",1,true))
assert(s.gain.visible and near(s.fill.w,552*46525/67100))
assert(near(s.rested.point[4],s.fill.w))
assert(s.fill.uv[2]==s.rested.uv[1] and s.fill.uv[4]==s.atlas[17145][5])
assert(s.rested.uv[4]==s.atlas[17148][5])
assert(s.caption.progress.text=="69.3%" and s.caption.bonus.text==DFUI.XPTracker.labels.rested.." 138.3%" and s.caption.bonus:IsShown())
assert(s.caption.clock:IsShown() and s.caption.eta:IsShown() and s.caption.eta.text=="2.6h")
assert(s.caption.clock.path==path and s.caption.skull.path==path)
assert(s.caption.skull:IsShown() and s.caption.mobs:IsShown() and s.caption.mobs.text=="54")
do
    local h=s.caption
    assert(p.bg.h==239 and p.bg.gradient[5]==.58 and p.bg.gradient[9]==.72)
    assert(h.progress.point[1]=="LEFT" and h.progress.point[2]==bar and h.progress.point[3]=="LEFT")
    assert(h.progress.point[4]==6 and h.bonus.point[2]==h.progress and h.bonus.point[4]==11)
    assert(h.eta.point[3]=="RIGHT" and h.mobs.point[3]=="RIGHT")
    assert(h.clock.point[2]==h.eta and h.skull.point[2]==h.mobs)
    for _,node in ipairs({h.progress,h.bonus,h.eta,h.mobs,h.skull,h.clock}) do
        assert(node.point[5]==0,"all caption elements must stay centered vertically")
    end
    local _,size=h.progress:GetFont()
    assert(size==14 and h.clock.h<=18 and h.skull.h<=18)
    DFUI:SetTempDB("Xprep","xpBarHeight",10)
    local _,short=h.progress:GetFont()
    assert(short<=10 and h.clock.h<=10 and h.skull.h<=10)
    DFUI:SetTempDB("Xprep","xpBarHeight",18)
    local _,restored=h.progress:GetFont()
    assert(restored==size and DFUI.tempDB.Xprep.xpBarTextSize==17)
    local measure=h.progress.GetStringWidth
    h.progress.GetStringWidth=function() return 130 end
    DFUI:SetTempDB("Xprep","xpBarWidth",200)
    assert(h.eta:IsShown() and h.clock:IsShown() and not h.mobs:IsShown() and not h.skull:IsShown())
    h.progress.GetStringWidth=measure
    DFUI:SetTempDB("Xprep","xpBarWidth",552)
    assert(h.mobs:IsShown() and h.skull:IsShown() and h.bonus:IsShown())
end
if GetLocale()=="zhCN" then
    assert(p.level.text=="35级 → 36级")
    assert(p.eta.text=="2小时36分" and p.duration.text=="1小时09分" and p.kills.text=="约 54 只")
end
invoke(bar,"OnMouseDown","LeftButton")
assert(not s.pinned and not p.mouse)
invoke(bar,"OnLeave") step(.1)
assert(p:IsShown() and near(p.alpha,.5) and not s.caption:IsShown())
invoke(bar,"OnEnter") step(.2)
assert(p:IsShown() and p.alpha==1 and not s.fade)
invoke(bar,"OnLeave") step(.21)
assert(not p:IsShown() and not s.caption:IsShown())
now=now+1 step(1)
xpEvent("PLAYER_XP_UPDATE")
assert(not s.caption:IsShown() and not p:IsShown() and not s.gain.visible)
DFUI:SetTempDB("Xprep","hoverXP",false)
assert(s.caption:IsShown() and not p:IsShown())
DFUI:SetTempDB("Xprep","hoverXP",true)
assert(not s.caption:IsShown() and not s.driver:GetScript("OnUpdate"))
-- A missing OnLeave must not leave a dialog covering the game.
local oldMouse=MouseIsOver
MouseIsOver=function(f) assert(f==bar) return nil end
invoke(bar,"OnEnter") step(.11) step(.21)
assert(not p:IsShown() and not s.caption:IsShown() and not s.driver:GetScript("OnUpdate"))
MouseIsOver=oldMouse
local function pin()
    local oldShift=IsShiftKeyDown
    IsShiftKeyDown=function() return 1 end
    invoke(bar,"OnMouseDown","LeftButton")
    IsShiftKeyDown=oldShift
end
invoke(bar,"OnEnter")
pin()
invoke(bar,"OnLeave")
assert(s.pinned and p:IsShown() and p.mouse and p.close:IsShown())
invoke(p.close,"OnClick","LeftButton")
assert(not s.pinned and not p:IsShown())
invoke(bar,"OnEnter") pin() invoke(bar,"OnLeave")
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
assert(scans==2 and p.h==317 and p.quests:IsShown())
assert(not s.turnin and near(s.rested.point[4],552*46525/67100))
local restAnchor=s.rested.point
assert(p.quests.ready.text=="+8,600" and p.quests.pending.text=="12,400")
assert(string.find(p.quests.result.text,"82.2%",1,true) and string.find(p.quests.result.text,"32",1,true))
local created=table.getn(made)
ready=30000 notify("QUEST_LOG_UPDATE") step(.2)
assert(s.rested.point==restAnchor and s.rested.visible and near(s.rested.w,552*20575/67100))
assert(string.find(p.quests.result.text,DFUI.XPTracker.labels.ding,1,true))
ready,count,unknown=0,0,1 notify("QUEST_LOG_UPDATE") step(.2)
assert(p.quests.turnin:IsShown() and p.quests.result.text==DFUI.XPTracker.labels.unknown and not s.turnin)
unknown=0 notify("QUEST_LOG_UPDATE") step(.2)
assert(p.quests:IsShown() and not p.quests.turnin:IsShown() and p.h==273 and p.quests.pending.text=="12,400")
ready,count=8600,3 notify("QUEST_LOG_UPDATE") step(.2)
assert(p.quests.turnin:IsShown() and table.getn(made)==created)
local before=scans
notify("PLAYER_REGEN_DISABLED")
for i=1,500 do notify("QUEST_LOG_UPDATE") step(.016) end
assert(not p.mouse and not p.close:IsShown() and scans==before and not p.quests:IsShown())
notify("PLAYER_REGEN_ENABLED") step(.2)
assert(p.mouse and scans==before+1 and p.quests:IsShown() and s.rested.point==restAnchor)
invoke(p,"OnMouseDown","LeftButton") invoke(p,"OnMouseUp","LeftButton")
assert(not p:IsShown() and not s.pinned)
-- Exercise the actual panel anchor and in-bar text using UIParent units. At 1366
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
        local t,b=by,by+18*u
        assert(right<bx or x>bx+552*u or bottom<t or y>b,"XP tooltip overlaps its own bar or caption")
    end
    invoke(bar,"OnEnter")
    assert(p.h==317 and p.w==364 and zoom==1)
    -- Experience changes can change rested coverage without changing level.
    local oldRest,oldCap,oldRemaining=s.rest,s.cap,s.left
    local xp=DFUI.XPTracker
    s.rest=0
    xp.Draw(s)
    assert(not s.caption.bonus:IsShown())
    assert(p.coverage.text==xp.labels.none and p.reserve.text=="0")
    s.rest=100
    xp.Draw(s)
    assert(s.caption.bonus:IsShown() and s.caption.bonus.text==xp.labels.rested.." 0.1%")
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
    local captionPoint=s.caption.progress.point
    by=22 step(1) expect("bottom")
    assert(s.caption.progress.point==captionPoint,"caption moved outside the bar")
    sw,sh,bx,by,u=760,480,104,231,1 step(1)
    assert(zoom>0 and zoom<1) expect("top")
    sw,sh,bx,by=1366,768,407,375 step(1)
    assert(zoom==1) expect("right")
    pin()
    invoke(p,"OnDragStart") invoke(p,"OnDragStop") expect("manual")
    ready,count=0,0 notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==273) expect("manual")
    dragX,dragY=450,300
    invoke(p,"OnDragStart") invoke(p,"OnDragStop") expect("right")
    ready,count=8600,3 notify("QUEST_LOG_UPDATE") step(.2)
    assert(p.h==317) expect("right")
    invoke(bar,"OnMouseDown","LeftButton") invoke(bar,"OnLeave")
    assert(not p:IsShown() and not p.placed)
    UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale=oldWidth,oldHeight,oldScale
    bar.GetLeft,bar.GetTop,bar.GetEffectiveScale=oldLeft,oldTop,oldBarScale
    p.GetLeft,p.GetTop,p.SetScale,p.GetEffectiveScale=oldX,oldY,oldSet,oldPanelScale
    log("PASS: four XP directions, in-bar labels at all scales, fallback scale, pinned drag and task resize")
end
local tab
DFUI.gui.Base={OpenConfig=function(_,id) tab=id end}
invoke(bar,"OnMouseDown","RightButton")
assert(tab==15 and not p:IsShown())
DFUI:SetTempDB("Xprep","showXpText",false)
invoke(bar,"OnEnter")
assert(not s.caption:IsShown() and p:IsShown())
xp=xp+120 xpEvent("PLAYER_XP_UPDATE")
assert(not s.caption:IsShown() and s.gain.visible and p.current.text=="46,645 / 67,100")
DFUI:SetTempDB("Xprep","showXpBar",false)
assert(not p:IsShown() and not bar:IsShown() and not s.gain.visible and not s.driver:GetScript("OnUpdate"))
DFUI:SetTempDB("Xprep","showXpBar",true)
assert(bar:IsShown())
invoke(bar,"OnEnter")
xpEvent("PLAYER_LEVEL_UP",60)
assert(not bar:IsShown() and not p:IsShown() and not s.driver:GetScript("OnUpdate"))
log("PASS: XP 35/36 two layouts, pin, drag, options, capped and unknown rewards, 700 quest events, combat deferral")

-- All rates below are simulated receipts, not observations from a realm.
do
    level,xp,xpMax,rest,now=37,2354,76100,85613,3000
    local target,kind,mobLevel,dead,party,raid,inside,serial="Wolf","normal",37,true,0,0,false,0
    function UnitName(unit) if unit=="target" then return target end return "Hero" end
    function UnitExists(unit) return true,unit..serial end
    function UnitClassification() return kind end
    function UnitLevel(unit) if unit=="target" then return mobLevel end return level end
    function UnitIsPlayer() return false end
    function UnitIsDead() return dead end
    function GetNumPartyMembers() return party end
    function GetNumRaidMembers() return raid end
    function IsInInstance() return inside,inside and "party" or "none" end
    function GetSpellName(i)
        if i==1 then return "Slow & Steady","",50000 end
        if i==2 then return "War Mode","",50008 end
    end
    DFUI.XPQuestTotals=function() return 2415,2,0,0,0,0 end
    newCharacter()
    DFUI:SetTempDB("Xprep","showXpText",true)
    step(.2) invoke(bar,"OnEnter")
    local p=s.panel
    local labels=DFUI.XPTracker.labels
    assert(s.driver.CHAT_MSG_COMBAT_XP_GAIN and s.tentative and s.kills==319 and string.find(p.coverage.text,"0/3"))
    assert(p.kills.title.text==labels.both and p.kills.text==string.format(labels.tagged,labels.tentative,"319"))
    assert(s.caption.mobs.text==labels.tentative.." 319")
    assert(string.find(p.quests.result.text,string.format(labels.tagged,labels.tentative,"309"),1,true))
    assert(string.find(p.quests.result.text,"6.3%",1,true))
    if GetLocale()=="zhCN" then
        assert(p.kills.text=="暂估 319 只" and p.coverage.text=="单杀校准 0/3")
        assert(string.find(p.each.text,"132.25 × 1.75",1,true))
    end
    local function checkSource(source)
        local gui=DFUI.tempDB["GUI-Dragonflight"]
        local font,w,h,u,b=gui.guiFontScale,UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale,bar.GetEffectiveScale
        for _,screen in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
            for _,zoom in ipairs({.8,1}) do
                local pixels=screen[2]/768*zoom
                function UIParent:GetWidth() return screen[1]/pixels end
                function UIParent:GetHeight() return screen[2]/pixels end
                function UIParent:GetEffectiveScale() return zoom end
                bar.GetEffectiveScale=UIParent.GetEffectiveScale
                for scale=7,15 do
                    gui.guiFontScale=scale/10
                    DFUI.XPTracker.Draw(s)
                    assert(p.w==364 and p.h==317 and p.posX>=7.99 and p.posY>=7.99)
                    assert(p.posX+p.w*p.zoom<=UIParent:GetWidth()-7.99 and p.posY+p.h*p.zoom<=UIParent:GetHeight()-7.99)
                    assert(s.caption.mobs.text==source.." "..s.kills and s.caption.mobs:IsShown())
                end
            end
        end
        gui.guiFontScale,UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale,bar.GetEffectiveScale=font,w,h,u,b
    end
    checkSource(labels.tentative)
    local measure=s.caption.progress.GetStringWidth
    function s.caption.progress:GetStringWidth() return 112 end
    DFUI:SetTempDB("Xprep","xpBarWidth",200)
    assert(s.caption.mobs.text=="≈319" and not s.caption.bonus:IsShown())
    s.caption.progress.GetStringWidth=measure
    DFUI:SetTempDB("Xprep","xpBarWidth",552)
    assert(s.caption.mobs.text==labels.tentative.." 319")
    local function chat(text)
        event="CHAT_MSG_COMBAT_XP_GAIN"
        invoke(s.driver,"OnEvent",text)
    end
    local function gain(amount)
        xp=xp+amount
        xpEvent("PLAYER_XP_UPDATE")
    end
    local function restedText(name,amount,bonus)
        if GetLocale()=="ruRU" then
            return name.." погибает, вы получаете "..amount.." ед. опыта (Отдых: "..bonus..")."
        end
        return string.format(COMBATLOG_XPGAIN_EXHAUSTION1,name,amount,bonus,"Rested")
    end
    local function kill(amount,bonus,first,text)
        now=now+2
        serial=serial+1
        notify("PLAYER_TARGET_CHANGED")
        text=text or (bonus and restedText(target,amount,bonus)
            or string.format(COMBATLOG_XPGAIN_FIRSTPERSON,target,amount))
        if first then chat(text) gain(amount) else gain(amount) chat(text) end
    end
    gain(2100) chat("You gain 2100 experience.")
    party=1 kill(231,99) party=0
    raid=5 kill(231,99,true) raid=0
    inside=true kill(231,99) inside=false
    mobLevel=36 kill(231,99) mobLevel=37
    kind="elite" kill(231,99) kind="normal"
    kill(231,99,true,restedText("Other",231,99))
    kill(500,99,false,restedText(target,231,99))
    kill(231,nil)
    kill(231,99,true,"Wolf dies, you gain 231 experience. (99 exp Rested bonus, +2 group bonus)")
    dead=false kill(231,99,true) step(.25) dead=true
    chat(restedText(target,231,99))
    now=now+2 gain(231)
    assert(not s.samples and not s.measured and s.tentative and s.kills)
    kill(231,99,true)
    assert(s.samples.count==1 and s.tentative and s.kills and string.find(p.coverage.text,"1/3"))
    gain(231) chat(restedText(target,231,99))
    assert(s.samples.count==1)
    kill(231,99,false,"231 XP / Wolf (Rested +99)")
    assert(s.samples.count==2 and s.tentative and s.kills)
    dead=false kill(231,99) notify("PLAYER_TARGET_CHANGED") dead=true step(.25)
    assert(s.samples.count==2 and not s.verify)
    dead=false kill(231,99) dead=true step(.25)
    assert(s.measured and s.normal==132 and s.kills==math.ceil((xpMax-xp)/231))
    assert(not s.tentative and s.caption.mobs.text==labels.measured.." "..s.kills)
    assert(string.find(p.each.text,labels.measured,1,true) and string.find(p.each.text,"100.4%",1,true))
    assert(not string.find(p.kills.text,labels.tentative,1,true))
    assert(not string.find(p.quests.result.text,labels.tentative,1,true))
    assert(string.find(p.quests.result.text,tostring(math.ceil((xpMax-xp-2415)/231)),1,true))
    assert(s.earned==xp-2354)
    checkSource(labels.measured)
    log("PASS: dual modes, estimated 319/309 to measured, compact caption and 144 source layouts")
    rest=462 xpEvent("UPDATE_EXHAUSTION")
    assert(s.kills==2+math.ceil((xpMax-xp-462)/132))
    rest=10 kill(140,8)
    assert(s.samples.total==231)
    rest=0 xpEvent("UPDATE_EXHAUSTION")
    assert(not s.samples and not s.measured and s.tentative and s.kills)
    for i=1,3 do kill(132) end
    assert(s.normal==132 and s.kills==math.ceil((xpMax-xp)/132))
    kill(100) assert(s.normal==132)
    kill(132) kill(132) assert(s.normal==132)
    kill(100) assert(s.normal==132)
    kill(100) assert(s.tentative and s.kills and not s.measured)
    kill(100) assert(s.normal==100)
    inside=true notify("PLAYER_ENTERING_WORLD") step(.2)
    assert(not s.tentative and s.normal==115 and not s.measured and p.kills.title.text==labels.slow)
    inside=false notify("PLAYER_ENTERING_WORLD") step(.2)
    assert(s.tentative and s.kills and not s.measured and p.kills.title.text==labels.both)
    for i=1,3 do kill(132) end
    assert(s.measured)
    GetSpellName=function() end
    xpEvent("SPELLS_CHANGED")
    assert(not s.measured and s.normal==230)
    for i=1,3 do kill(229) end
    assert(s.normal==229)
    level,xp,xpMax=38,20,80800
    xpEvent("PLAYER_LEVEL_UP",38)
    assert(not s.measured and s.normal==235)
    log("PASS: XP calibration, paired solo kills, exclusions, delayed death, updates, resets and hand-in")
end
