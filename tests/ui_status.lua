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
start("PVPIcon")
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

