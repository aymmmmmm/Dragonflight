-- Real TOC + local frames only. Run through tests/run_native.py.
local log=print
local locale=arg[1]
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
local stop="local N=DFUI.Tweaks"
assert(loadstring(string.sub(src,1,assert(string.find(src,stop,1,true))-1)))()
local c
    DFUI:InitTempDB()
    c=DFUI.tempDB.Nameplates
    c.enabled,c.renderMode=true,"full"
    DFUI.tempDB.Ui.showPlates=false
    DFUI.Tweaks.external={}
local now=123
GetTime=function() return now end
local n,created=0,{}
local base=CreateFrame
function CreateFrame(kind,name,parent)
    local f=base(kind,name)
    n=n+1
    created[n]=f
    f.kind,f.parent,f.shown=kind,parent,true
    function f:GetParent() return self.parent end
    function f:GetObjectType() return self.kind end
    function f:SetAlpha(x) self.alpha=x end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetScale(x) self.scale=x end
    function f:GetScale() return self.scale or 1 end
    function f:GetEffectiveScale() return self:GetScale() end
    function f:GetFrameLevel() return 1 end
    function f:GetWidth() return self.w or 100 end
    function f:GetHeight() return self.h or 10 end
    function f:SetWidth(w) self.w=w end
    function f:SetHeight(h) self.h=h end
    function f:GetText() return self.text end
    function f:SetText(t) self.text=t end
    function f:GetTextColor() return 1,1,1,1 end
    function f:GetFont() return "font",12,"" end
    function f:SetFont(path,size) self.path,self.size=path,size return true end
    function f:SetTextColor(...) self.rgb=arg end
    function f:Show() self.shown=true end
    function f:Hide()
        if self.shown and self:GetScript("OnHide") then self:GetScript("OnHide")() end
        self.shown=false
    end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:EnableMouse(flag) self._mouse=flag end
    function f:IsMouseEnabled() return self._mouse end
    function f:GetStatusBarColor() return 1,0,0,1 end
    function f:GetMinMaxValues() return 0,100 end
    function f:GetValue() return 70 end
    function f:GetTexCoord() return 0,0,0,1,1,0,1,1 end
    function f:GetTexture() return self.texture end
    function f:SetTexture(t) self.texture=t end
    function f:GetStringWidth() return 50 end
    function f:GetPoint() return "CENTER",UIParent,"CENTER",0,0 end
    function f:CreateFontString() return CreateFrame("FontString",nil,self) end
    function f:CreateTexture() return CreateFrame("Texture",nil,self) end
    function f:GetThumbTexture() return self:CreateTexture() end
    function f:GetFontString() return self:CreateFontString() end
    function f:GetNormalTexture() return self:CreateTexture() end
    function f:GetHighlightTexture() return self:CreateTexture() end
    function f:GetStringHeight() return 12 end
    function f:GetNumRegions() return 0 end
    function f:GetVerticalScrollRange() return 0 end
    function f:GetVerticalScroll() return 0 end
    function f:GetNumChildren() return 0 end
    if kind=="Button" and name then _G[name.."Text"]=f:CreateFontString() end
    function f:GetLeft() return 0 end
    function f:GetRight() return 500 end
    function f:GetTop() return 500 end
    function f:GetBottom() return 0 end
    return f
end
function UIParent:GetScale() return .8 end
function UIParent:GetEffectiveScale() return .8 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function GetComboPoints() return 2 end
SpellIsTargeting=noop
local auraChecks=0
UnitDebuff=function() auraChecks=auraChecks+1 end
UnitBuff=noop
UnitIsPlayer=noop
UnitIsTapped=noop
UnitAffectingCombat=noop
UnitIsDeadOrGhost=noop
UnitIsDead=noop
UnitCanAssist=noop
UnitHealth=function() return 70 end
UnitHealthMax=function() return 100 end
UnitClassification=function() return "normal" end
local target,hover,focus
GetMouseFocus=function() return focus end
UnitExists=function(u)
    if u=="player" then return true,"P" end
    if u=="mouseover" and hover then return true,hover end
    if u=="target" and target then return true,target end
    if u=="G1" or u=="G2" then return true,u end
end
UnitName=function(u)
    if u=="player" then return "player" end
    if UnitExists(u) then return "Twin" end
end
UnitIsUnit=function(a,b)
    local _,u=UnitExists(a)
    local _,v=UnitExists(b)
    return u and u==v
end
local calls={0,0}
ShowNameplates=function() calls[1]=calls[1]+1 end
HideNameplates=ShowNameplates
ShowFriendNameplates=function() calls[2]=calls[2]+1 end
HideFriendNameplates=ShowFriendNameplates
local function plate(name,guid)
    local p=CreateFrame("Button",nil,WorldFrame)
    local hp=CreateFrame("StatusBar",nil,p)
    local border=p:CreateTexture()
    border:SetTexture("Interface\\Tooltips\\Nameplate-Border")
    local glow,label,level,icon,raid=p:CreateTexture(),p:CreateFontString(),p:CreateFontString(),p:CreateTexture(),p:CreateTexture()
    glow:Hide() icon:Hide() raid:Hide()
    label:SetText(name) level:SetText("60")
    p._mouse=true
    function p:GetRegions() return border,glow,label,level,icon,raid end
    function p:GetChildren() return hp end
    function p:GetName(i) if i==1 then return guid end end
    return p
end
local children={}
function WorldFrame:GetNumChildren() return table.getn(children) end
local worldScans=0
function WorldFrame:GetChildren() worldScans=worldScans+1 return unpack(children) end

GetBuildInfo=function() return "1.12.1","5875","Sep 19 2006",11200 end
IsAddOnLoaded=function(name) return name=="Dragonflight" end
GetCVar=function(k) if k=="gxResolution" then return "1920x1080" end return "1" end
SetCVar=noop
strfind,strsub,strlen,strlower,strupper,gsub,format=string.find,string.sub,string.len,string.lower,string.upper,string.gsub,string.format
floor,ceil,abs,max,min,mod=math.floor,math.ceil,math.abs,math.max,math.min,math.mod
MAX_PARTY_MEMBERS,MAX_RAID_MEMBERS=4,40
GameTooltip=CreateFrame("GameTooltip","GameTooltip")
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"
UISpecialFrames={}
GetAddOnInfo=noop
GetNumAddOns=function() return 0 end
UnitLevel=function() return 60 end
GetRealmName=function() return "mock" end
GetNumPartyMembers,GetNumRaidMembers,GetNumFriends=GetNumAddOns,GetNumAddOns,GetNumAddOns
ITEM_QUALITY_COLORS={}
FONT_COLOR_CODE_CLOSE="|r"
for i=0,7 do ITEM_QUALITY_COLORS[i]={hex="|cffffffff"} _G["ITEM_QUALITY"..i.."_DESC"]="rare" end
NONE="None"
SPELLREFLECTSELFOTHER="%2s"
CooldownFrame_SetTimer=noop
local host=DFUI.Plates
assert(not host.active and not ShaguPlates)
c.renderMode="basic"
host:Login()
assert(not host.active and not DFUI_PlatesCharacter)
c.renderMode="full"
pfUI={nameplates={}}
host:Login()
assert(not host.active)
pfUI=nil
DFUI.Tweaks.external[13]=true
host:Login()
assert(not host.active)
DFUI.Tweaks.external[13]=nil
if arg[2]=="import" then
    ShaguPlates={nameplates={}}
    ShaguPlates_config={nameplates={width="142",glowcolor="0,1,0,0.8",heighthealth="11"}}
    ShaguPlates_profiles={Custom={nameplates={width="167"}}}
    host:Login()
    assert(not host.active and DFUI_PlatesCharacter.config.nameplates.width=="142")
    assert(DFUI_PlatesAccount.profiles.Custom.nameplates.width=="167")
    assert(DFUI_PlatesAccount.profiles.Custom~=ShaguPlates_profiles.Custom)
    assert(DFUI_PlatesCharacter.config.nameplates~=ShaguPlates_config.nameplates)
    ShaguPlates,ShaguPlates_config,ShaguPlates_profiles=nil,nil,nil
elseif arg[2]=="turtle" then
    TargetHPText,TargetHPPercText=CreateFrame(),CreateFrame()
elseif arg[2]=="super" then
    SUPERWOW_VERSION="1"
    SpellInfo=function() return "Moonfire","Rank 1","icon" end
end
host:Login()
local s=assert(host.active)
local L=DFUI_Libs.libnameplate
assert(not ShaguPlates and not ShaguPlates_config and not s.env and not s.nameplates)
assert(SlashCmdList.DFUIPLATES and SLASH_DFUIPLATES1=="/dfplates" and not SlashCmdList.SHAGUPLATES)
assert(s.invalid==0 and table.getn(host.fields)==109)
if arg[2]=="import" then assert(s.config.width==142 and s.config.glowColorAlpha==.8) end
local bad=host:Read({nameplates={width=0,healthtexture="bogus",glowcolor="-1,0,0,1",heighthealth=13,showhp=false}})
assert(bad.invalid==3 and bad.config.width==120 and bad.config.healthHeight==13 and bad.config.healthTexture=="bar")
-- Round trip all controls, rather than counting schema rows as edits.
local settings=DFUI.gui.Settings
local original=DFUI.Tweaks.Clone(DFUI_PlatesCharacter.config)
local defaults=host:Read({})
for _,r in ipairs(host.fields) do
    local d=r.def
    local value
    if d.kind=="boolean" then value=d.default and "0" or "1"
    elseif d.kind=="choice" or d.key=="minImprovements" then
        value=tostring(d.spec[1]==defaults.config[d.key] and d.spec[2] or d.spec[1])
    elseif d.kind=="number" then
        value=tostring(d.default==d.spec[2] and d.default-d.spec[3] or d.default+d.spec[3])
    elseif d.kind=="color" then value="0.1,0.3,0.5,0.7"
    else value=" Slow #frostbolt#slow" end
    assert(host:Edit(r,value),r.path)
    local actual=settings:Values(r.record)
    assert(settings:Different(r.record),r.path)
    local restored=host:Read(DFUI_PlatesCharacter.config)
    assert(restored.invalid==0,r.path)
    if d.kind=="color" then
        assert(restored.config[d.key][2]==.3 and restored.config[d.key.."Alpha"]==.7,r.path)
    else assert(restored.config[d.key]==host.active.config[d.key],r.path) end
    assert(settings:ResetPlate(r.record) and not settings:Different(r.record),r.path)
end
local saved={nameplates={width="217",debuffs={whitelist="Slow#slow#Frostbolt"}}}
assert(host:Apply(saved))
saved.nameplates.width="145"
assert(host.active.config.width==217 and host.active.config.debuffWhitelist=="frostbolt#slow")
assert(not host:Apply({nameplates={width=9999}}) and host.active.config.width==217)
assert(host:Apply(DFUI_PlatesCharacter.previous) and host.active.config.width==120)
assert(host:Apply(original))
assert(host:Read({appearance={cd={foreign="1"}}}).config.useSharedTimers)
assert(not host:Read({dfui={useSharedTimers="0"},appearance={cd={foreign="1"}}}).config.useSharedTimers)
log("PASS: 109 individual edits, reload and resets, style isolation, rollback",locale)
do
    local style=dofile("tests/plate_trace.lua")(host.active.config)
    host.active.config=style
    L:Visibility()
    assert(NAMEPLATES_ON and not FRIENDNAMEPLATES_ON)
    local x,y=calls[1],calls[2]
    L:Visibility()
    assert(calls[1]==x and calls[2]==y)
    style.showHostile,style.showFriendly="hide","show"
    L:Visibility()
    assert(not NAMEPLATES_ON and FRIENDNAMEPLATES_ON)
    style.showHostile,style.showFriendly="show","hide"
    DFUI.tempDB.Ui.showPlates=true
    L.inCombat=false L:Visibility("combat")
    assert(not NAMEPLATES_ON and not FRIENDNAMEPLATES_ON)
    L.inCombat=true L:Visibility("combat")
    assert(NAMEPLATES_ON)
    DFUI.tempDB.Ui.showPlates=false
end
local a,b=plate("Twin","G1"),plate("Twin","G2")
children={a,b}
target="G1"
L:Refresh()
local d,e=assert(L.plates[a]),assert(L.plates[b])
assert(d.view and e.view and d.health:GetAlpha()==0)
assert(not e.target and not e.unit or SUPERWOW_VERSION and e.unit=="G2")
if SUPERWOW_VERSION then assert(d.target and d.unit=="G1") else assert(not d.target and not d.unit) end
local view=d.view
children={a}
L:Refresh()
assert(d.target and d.unit and not e.view:IsShown() and e.health:GetAlpha()==1)
if not SUPERWOW_VERSION then
    local c=host.active.config
    local overlap,offset=c.overlap,c.verticalOffset
    target=nil
    c.overlap,c.verticalOffset=true,10
    L:Refresh()
    focus,hover=view,"G1"
    L:Refresh()
    assert(d.unit=="mouseover" and not d.target,"proxy hover lost the inspected unit")
    focus=nil
    d.glow:Show() L:Refresh()
    assert(d.unit=="mouseover","stock highlight lost mouseover")
    children={a,b} L:Refresh()
    assert(not d.unit and not e.unit,"ambiguous mouseover must not cross plates")
    d.glow:Hide()
    children={a}
    c.overlap,c.verticalOffset=overlap,offset
    hover,target=nil,"G1"
    L:Refresh()
end
local pool=n
for i=1,100 do
    target=nil L:Refresh()
    target="G1" L:Refresh()
end
assert(n==pool and d.view==view)
a:Hide()
assert(not view:IsShown() and d.health:GetAlpha()==1 and a:GetWidth()==100 and a:IsMouseEnabled())
a:Show() L:Refresh()
assert(d.view==view and view:IsShown())
if arg[2]=="pool" then
    for i=2,40 do children[i]=plate("npc"..i) end
    L:Refresh()
    local baseline=n
    for i=1,50 do L:Refresh() end
    assert(n==baseline)
end
pfUI={nameplates={}}
L:Refresh()
assert(not view:IsShown() and a:GetScale()==1 and d.health:GetAlpha()==1)
log("PASS: native full mode, ownership, storage, target, recycling",locale,arg[2] or "stock")
