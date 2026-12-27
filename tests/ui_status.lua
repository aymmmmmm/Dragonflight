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
    if not driver then driver=f end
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
DFUI:SetTempDB("PVPIcon","pvpDark",true)
for _,side in ipairs({"Alliance","Horde"}) do
    faction=side
    TargetFrame_CheckFaction()
    assert(TargetPVPIcon.path=="Interface\\AddOns\\Dragonflight\\media\\tex\\unitframes\\UI-PVP-"..side)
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
local expected={
    zhCN={"%d分","%d秒"}, zhTW={"%d分","%d秒"}, enUS={"%dm","%ds"},
    deDE={"%d Min.","%d Sek."}, frFR={"%d min","%d s"}, esES={"%d min","%d s"},
    ruRU={"%d мин","%d с"}, koKR={"%d분","%d초"},
}
local minFmt,secFmt=unpack(expected[GetLocale()] or expected.enUS)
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
GetTime=savedTime
log("PASS: player faction badges, FFA, confirmation, timer boundaries, flag cancellation and expiry")

local original=CreateFrame
local loader
function CreateFrame(kind,name,parent)
    local f=original(kind,name,parent)
    if not loader then loader=f end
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
        end
        return t
    end
    return f
end
function UnitXP() return 100 end
function UnitXPMax() return 1000 end
function UnitLevel() return 42 end
function GetXPExhaustion() return 200 end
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
            assert(b.w==w and b.h==h and table.getn(b.edges)==2)
            assert(l.w==r.w and l.h==r.h and l.path==DFUI.XprepArt.edge and r.path==l.path)
            assert(b.fill==DFUI.XprepArt.fill and l.uv[2]==509/512 and r.uv[1]==l.uv[2])
            assert(l.point[1]=="TOPRIGHT" and r.point[1]=="TOPLEFT" and l.point[3]=="TOP" and r.point[3]=="TOP")
            assert(math.abs(l.h*6/32-l.point[5])<.001 and math.abs(r.h*24/32-r.point[5]-h)<.001)
            assert(math.abs(l.w*(509-2.5)/509-w/2)<.001)
        end
    end
end
log("PASS: 160 XP and reputation layouts including odd widths, mirrored edges and no new layers")

