-- Lua 5.0.3, addon root. Mock frames and client signals, real catalog, locale data,
-- UTF-8 helpers, rendering and autoattack. Never touches saved variables.
local locale=arg and arg[1] or "zhCN"
function GetLocale() return locale end
local now,points,current,focus,spell,looking,attacks,fighting=10,0,nil,nil,false,false,0,true
function GetTime() return now end
function GetCVar() return "3840x2160" end
function GetComboPoints() return points end
function GetGuildInfo() return "Guild" end
function GetMouseFocus() return focus end
function SpellIsTargeting() return spell end
function MouselookStart() looking=true end
function MouselookStop() looking=false end
function IsMouselooking() return looking end
function UnitExists() return current~=nil end
function UnitName() return current end
function UnitIsUnit(a,b) return a==b end
function UnitAffectingCombat() return fighting end
function UnitCanAttack() return true end
function UnitIsDeadOrGhost() return false end
function AttackTarget() attacks=attacks+1 end
local count,writes=0,0
local M={}
function CreateFrame(kind,name,parent)
    count=count+1
    return setmetatable({parent=parent,scale=1,w=90,h=16,alpha=1,mouse=true,scripts={},
        text="",color={1,1,1},uv={.2,.4,.5,.8},min=0,max=100,value=100,clicks=0},{__index=M})
end
function M:RegisterEvent() end
function M:RegisterForClicks() end
function M:SetFrameStrata() end
function M:SetFrameLevel(n) self.layer=n end
function M:SetScript(k,s) self.scripts[k]=s end
function M:GetScript(k) return self.scripts[k] end
function M:Fire(k,a)
    this,arg1=self,a
    self.scripts[k]()
end
function M:Click(s) self.clicks=self.clicks+1 self.last=s end
function M:CreateTexture() return CreateFrame() end
M.CreateFontString=M.CreateTexture
function M:SetBackdrop(t) self.edge,self.file=t.edgeSize,t.edgeFile end
function M:SetBackdropBorderColor(r,g,b,a) self.border={r,g,b,a} end
function M:SetBlendMode(mode) self.blend=mode end
function M:SetOrientation(s) self.orient=s end
function M:SetTexture(s) self.tex=s end
M.SetStatusBarTexture=M.SetTexture
function M:GetTexture() return self.tex end
function M:GetTexCoord() return unpack(self.uv) end
function M:SetTexCoord(a,b,c,d) self.uv={a,b,c,d} end
function M:SetAlpha(a) self.alpha=a end
function M:GetAlpha() return self.alpha end
function M:GetWidth() return self.w end
function M:SetWidth(w) writes=writes+1 self.w=w end
function M:GetHeight() return self.h end
function M:SetHeight(h) writes=writes+1 self.h=h end
function M:GetScale() return self.scale end
M.GetEffectiveScale=M.GetScale
function M:SetScale(n) self.scale=n end
function M:SetPoint(k,o,dk,x,y) writes=writes+1 self.point,self.rel,self.to,self.x,self.y=k,o,dk,x,y end
function M:SetAllPoints() end
function M:ClearAllPoints() writes=writes+1 end
function M:EnableMouse(b) self.mouse=b end
function M:IsMouseEnabled() return self.mouse end
function M:Hide() self.hidden=true end
function M:Show() self.hidden=false end
function M:IsShown() return not self.hidden end
M.IsVisible=M.IsShown
function M:GetText() return self.text end
function M:SetText(s) self.text=s end
function M:GetStringWidth() return string.len(self.text)*5 end
function M:GetFont() return self.font,self.fs,self.style end
function M:SetFont(font,fs,style) self.font,self.fs,self.style=font,fs,style end
function M:GetTextColor() return unpack(self.color) end
function M:SetTextColor(r,g,b,a) self.color={r,g,b,a} end
M.GetStatusBarColor,M.SetStatusBarColor,M.SetVertexColor=M.GetTextColor,M.SetTextColor,M.SetTextColor
function M:GetMinMaxValues() return self.min,self.max end
function M:SetMinMaxValues(a,b) self.min,self.max=a,b end
function M:GetValue() return self.value end
function M:SetValue(n) self.value=n end
UIParent,WorldFrame=CreateFrame(),CreateFrame()
UIParent.scale=.8
local P,c={animations={} },{}
DFUI_Libs={libnameplate=P}
DFUI={defaults={},tempDB={Nameplates=c},tools={},Assist={L={}}}
function DFUI.Assist:register(m) self.auto=m end
function DFUI:GetEnv() return _G end
function DFUI:GetClassColor(key) if key=="MAGE" then return {r=.1,g=.6,b=1} end end
function DFUI:NewDefaults() end
local cb,cf
function P:CombatColors() return cb,cf end
function P:HPText() return "80%" end
dofile("core/tools.lua")
dofile("data/plate_settings.lua")
dofile("data/plate_data.lua")
for k,def in pairs(DFUI.PlateSettings.keys) do c[k]=def.default end
c=dofile("tests/plate_trace.lua")(c)
DFUI.tempDB.Nameplates=c
local tracker
local original=CreateFrame
function CreateFrame() tracker=original() return tracker end
dofile("modules/assist/autoattack.lua")
CreateFrame=original
dofile("modules/unit/plate_render.lua")
local p=CreateFrame()
function p:SetScale() error("the client owns the projection scale") end
local prior=function() end
p:SetScript("OnMouseDown",prior)
p.alpha=.55
local d={name="Wolf",kind="ENEMY_NPC",parent=p,serial=1,scale=1,w=90,h=16,level=58,target=false}
for _,key in ipairs({"health","cast","border","glow","label","levelLabel","levelIcon","raidIcon"}) do d[key]=CreateFrame() end
d.raidIcon.tex="sheet"
d.levelIcon:Hide()
d.label.alpha=.7
local function refresh()
    d.label:SetText(d.name)
    P:Render(d,c)
end
local function approx(a,b) assert(math.abs(a-b)<.00001) end
refresh()
local v=d.view
assert(v.parent==WorldFrame and v.showHealth and v.health.value==100)
assert(v.width==120 and v.health.h==8 and p.w==96 and p.scale==1 and v.scale==.8 and v.alpha==1)
assert(v.rel==p and v.point=="TOP" and v.to=="TOP" and v.x==0 and v.y==0)
-- Scale changes must invalidate hit geometry even with pixel rounding off.
do
    local pixel=c.pixelPerfect
    c.pixelPerfect=false
    refresh()
    for _,scale in ipairs({.87,1,.64,.8}) do
        UIParent.scale=scale
        refresh()
        approx(p.w*p.scale,v.w*v.scale)
        approx(p.h*p.scale,v.h*v.scale)
        assert(v.scale==scale and p.scale==1)
    end
    c.pixelPerfect=pixel
    refresh()
end
assert(d.label.alpha==0 and p.alpha==.55 and d.cast.alpha==0 and d.health.alpha==0)
local media="Interface\\AddOns\\Dragonflight\\media\\plates\\img\\"
assert(v.name.point=="TOP" and v.health.rel==v.name and v.health.to=="BOTTOM" and v.health.y==-4)
assert(v.health.tex==media.."bar" and v.outline.file==media.."border_blizz" and v.outline.edge==6)
assert(v.glow.tex==media.."dot" and not v.glow.blend and v.glow.w==180 and v.glow.h==38)
assert(v.hp.fs==v.name.fs-2 and v.hp.style=="OUTLINE")
assert(v.name.fs==12 and v.level.fs==11 and v.guild.fs==10)
do
    local unit,fs,style=c.useUnitFont,c.unitFontSize,c.fontStyle
    c.useUnitFont,c.unitFontSize,c.fontStyle=true,6,"NONE"
    refresh()
    assert(v.name.fs==6 and v.guild.fs==6 and v.level.style=="" and v.name.style=="")
    assert(v.hp.fs==6 and v.hp.style=="OUTLINE")
    c.unitFontSize,c.fontStyle=64,"THICKOUTLINE"
    refresh()
    assert(v.name.fs==64 and v.level.fs==63 and v.guild.fs==62 and v.guild.style=="THICKOUTLINE" and v.hp.fs==62)
    c.useUnitFont,c.unitFontSize,c.fontStyle=unit,fs,style
    refresh()
end
assert(v.raid.tex==media.."raidicons" and v.raid.uv[1]==.2 and v.raid.uv[4]==.8)
d.raidIcon.GetTexCoord=false
refresh() assert(d.raidIcon.alpha==1 and not v.raid:IsShown())
function GetRaidTargetIndex() return 4 end
d.unit="target"
refresh() assert(d.raidIcon.alpha==0 and v.raid.tex==media.."raidicons" and v.raid.uv[1]==.75 and v.raid.uv[4]==.25)
d.raidIcon.GetTexCoord,d.unit=nil,nil
for _,anchor in ipairs(DFUI.PlateSettings.keys.raidAnchor.spec) do
    c.raidAnchor,c.raidX,c.raidY,c.raidSize=anchor,-3,7,22
    refresh()
    assert(v.raid.point==anchor and v.raid.x==-3 and v.raid.y==7 and v.raid.w==22)
end
d.raidIcon:Hide()
d.levelIcon.tex="skull"
d.levelIcon:Show()
d.level=-1
refresh()
assert(not v.raid:IsShown() and v.skull:IsShown() and v.level.text=="??B")
d.levelIcon:Hide()
d.level=60
for k,s in pairs({rareelite="R+",rare="R",elite="+",boss="B"}) do
    d.elite=k refresh() assert(v.level.text=="60"..s)
end
local edge=v.edge
c.hiDPI,c.showHP,c.verticalHealth,c.hpAlign=false,true,true,"LEFT"
refresh()
approx(v.edge,edge/2)
assert(v.health.orient=="VERTICAL" and v.hp.text=="80%" and v.hp.point=="LEFT")
c.pixelPerfect,c.borderSize,c.blizzardBorder,c.matchScale=false,-1,false,false
refresh()
assert(v.outline.edge==3 and v.scale==1 and p.scale==1)
c.borderSize=0 refresh() assert(not v.outline:IsShown())
c.borderSize,c.castbar=2,false
for _,id in ipairs(DFUI.PlateSettings.keys.healthTexture.spec) do
    c.healthTexture=id refresh()
    assert(v.health.tex==DFUI.PlateSettings:BarPath(id) and d.cast.alpha==1)
end

for kind,key in pairs({ENEMY_NPC="hideEnemyNPC",FRIENDLY_NPC="hideFriendlyNPC",NEUTRAL_NPC="hideNeutral",
                     ENEMY_PLAYER="hideEnemyPlayer",FRIENDLY_PLAYER="hideFriendlyPlayer"}) do
    d.kind,c[key]=kind,true
    refresh()
    assert(not v.showHealth and v.name:IsShown() and v.level.rel==v.name)
    d.target=true refresh() assert(v.showHealth)
    d.target,d.health.value=false,99 refresh() assert(v.showHealth)
    d.health.value=100 refresh() assert(not v.showHealth)
    c[key]=false
end
d.name,d.kind=next(DFUI_Libs.plateData.critters),"NEUTRAL_NPC"
refresh() assert(not v.showHealth)
d.kind="ENEMY_PLAYER" refresh() assert(v.showHealth)
local totem,icon=next(DFUI_Libs.plateData.totems)
d.name,d.kind=totem.." III","ENEMY_NPC"
refresh() assert(not v.showHealth)
c.totemIcons,d.target=true,true
refresh() assert(v.totemIcon==icon and not v.showHealth and not v.name:IsShown())
d.kind="FRIENDLY_PLAYER" refresh() assert(not v.totemIcon and v.showHealth)
d.name,d.class,d.guild,d.target="Archmage of the Violet Citadel","MAGE","Guild",false
c.guildName,c.friendlyNameClass,c.friendlyClassColor=true,true,false
refresh()
assert(v.guild:IsShown() and v.guild.color[1]==0 and v.name.color[1]==.1 and v.health.color[1]==.2)
assert(string.sub(v.name.text,1,3)=="A. ")
d.guild,d.name="Other","超长测试名字超长测试名字超长测试名字"
c.useUnitFont,c.menuFontSize,c.fontStyle=false,18,"NONE"
refresh() assert(v.guild.color[1]==.8 and v.name.fs==18 and v.name.style=="")
assert(string.sub(v.name.text,-3)=="…" and math.mod(string.len(v.name.text),3)==0)
d.guild=nil
d.label:SetTextColor(1,0,0)
refresh() assert(not v.guild:IsShown() and v.name.color[1]==1 and v.name.color[2]==.4)
d.name,current,d.unit,d.kind="Wolf","Wolf","target","ENEMY_NPC"
refresh() assert(v.alpha==.75 and not v.glow:IsShown())
d.label:SetTextColor(.3,.8,.2)
d.levelLabel:SetTextColor(.3,.8,.2)
refresh()
assert(v.name.color[2]==.8 and v.level.color[2]==1,"plate lost the original non-red name or difficulty color")
approx(v.level.color[1],.6)
c.combatName=false refresh() assert(v.name.color[1]==1)
c.combatName=true
d.kind,c.borderEnemy="ENEMY_PLAYER",false
c.borderColorAlpha=.3
refresh() assert(v.health.color[1]==.1 and v.outline.border[4]==.3)
c.classColor=false refresh() assert(v.health.color[1]==.9)
d.kind,c.classColor,c.borderEnemy="ENEMY_NPC",true,true
d.target,c.targetZoom,c.comboPoints,c.targetHighlight=true,true,true,true
for n=0,5 do
    points=n refresh()
    assert(v.comboCount==n)
    if n>0 then
        local point=v.points[n]
        assert(point:IsShown() and point.w==5 and point.h==5 and point.to=="BOTTOMRIGHT")
        assert(point.x==-(n-1)*(5+3*v.edge) and point.y==-3*v.edge)
    end
end
assert(v.glow:IsShown() and v.outline.border[1]==1 and v.alpha==1)
cb,cf={.9,0,0,.8},{.5,.5,.5,.8}
refresh() assert(v.outline.border[1]==.9 and v.health.color[1]==.5)
cb,cf={0,.9,0,.8},nil
refresh() assert(v.outline.border[1]==0 and v.outline.border[2]==.9)
P:Animate(d,.08)
local half=v.width
assert(half>120 and half<168)
d.target=false refresh() P:Animate(d,.2)
assert(v.width==120 and not v.points[1]:IsShown() and not v.glow:IsShown())
d.target=true refresh() P:Animate(d,.2)
approx(v.width,168) approx(v.health.h,8*1.4*.9)
assert(v.glow.w==180 and v.glow.h==38)
c.targetGlow=false refresh() assert(not v.glow:IsShown())
c.targetGlow=true refresh() assert(v.glow:IsShown())
local created,before=count,writes
for n=1,100 do refresh() end
assert(created==count and p.w==v.width and writes==before)
local prevY,prevName=v.health.y,v.name.y
c.healthOffset=c.healthOffset-3
refresh() assert(v.health.y==prevY-3 and v.name.y==prevName)
c.width=130 refresh() approx(v.width,182)
c.width=120 refresh()

-- Mouse routes, cancellation and safe attack deduplication.
c.overlap=true refresh()
assert(not p.mouse and p.w==1 and p.h==1 and v.mouse and p:GetScript("OnMouseDown")==prior)
v:Fire("OnClick","LeftButton") assert(p.clicks==1)
spell=true refresh() assert(not v.mouse and not p.mouse)
spell,c.overlap,c.verticalOffset=false,false,15 refresh()
assert(not p.mouse and v.mouse and p.w==v.w and v.y==15)
c.clickThrough=true refresh() assert(not p.mouse and not v.mouse)
c.clickThrough,c.verticalOffset,c.rightAttack=false,0,true
refresh() assert(p.mouse and not v.mouse and p:GetScript("OnMouseDown")~=prior)
local function right(seconds)
    P.animations[d]=nil
    p:Fire("OnMouseDown","RightButton")
    assert(looking and P.animations[d])
    now=now+seconds
    looking=false
    P:Animate(d,.01)
    refresh()
end
right(.5)
assert(p.clicks==2 and p.last=="LeftButton" and attacks==1)
DFUI.Assist.auto.events.PLAYER_TARGET_CHANGED()
assert(attacks==1)
event="PLAYER_ENTER_COMBAT" tracker:Fire("OnEvent")
right(.51) assert(p.clicks==2)
right(.2) assert(p.clicks==3 and attacks==1)
event="PLAYER_LEAVE_COMBAT" tracker:Fire("OnEvent")
fighting=false right(.2) assert(attacks==1)
fighting=true
focus=CreateFrame() right(.2) assert(p.clicks==4 and attacks==1)
focus=nil
function MouseIsOver() return false end
right(.2) assert(p.clicks==4 and attacks==1)
MouseIsOver=nil
c.rightLook=false refresh() assert(p:GetScript("OnMouseDown")==prior)
c.rightLook=true refresh()
p:Fire("OnMouseDown","RightButton")
d.serial=d.serial+1
P:Animate(d,.01)
assert(not looking and p.clicks==4)
p:Fire("OnMouseDown","RightButton")
P:Release(d)
assert(not looking and not v:IsShown() and not v.mouse and p.mouse)
assert(p.w==90 and p.h==16 and p.scale==1 and p:GetScript("OnMouseDown")==prior)
assert(d.label.alpha==.7 and d.health.alpha==1 and d.cast.alpha==1)
d.view=nil refresh() P:Animate(d,.2) approx(d.view.width,168)
p:SetWidth(999)
d.health:SetAlpha(.4)
P:Release(d)
assert(p.w==999 and d.health.alpha==.4)
print("PASS: plate render "..locale)
