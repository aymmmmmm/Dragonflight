-- Lua 5.0.3, addon root. Mock frames and client signals, real catalog, locale data,
-- UTF-8 helpers, rendering and autoattack. Never touches saved variables.
local locale=arg and arg[1] or "zhCN"
local resolution="3840x2160"
function GetLocale() return locale end
local now,points,current,focus,spell,looking,attacks,fighting=10,0,nil,nil,false,false,0,true
function GetTime() return now end
function GetCVar() return resolution end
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
function UnitIsEnemy() return true end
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
function M:SetShadowColor() end
function M:SetShadowOffset() end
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
function DFUI:GetInfoOrCons(key)
    local media="Interface\\AddOns\\Dragonflight\\media\\"
    return media..(({tex="tex\\",font="fnt\\",media=""})[key])
end
function DFUI:GetEnv() return _G end
function DFUI:GetClassColor(key) if key=="MAGE" then return {r=.1,g=.6,b=1} end end
function DFUI:NewDefaults() end
local cb,cf
function P:CombatColors() return cb,cf end
-- The real scanner's GUID and ownership checks run in plate_native.lua.
function P:OwnsButton(d,style) return style==c and d.health:GetValue()>0 end
function P:HPText() return "80%" end
dofile("core/tools.lua")
dofile("core/typography.lua")
dofile("data/plate_settings.lua")
dofile("data/plate_data.lua")
for k,def in pairs(DFUI.PlateSettings.keys) do c[k]=def.default end
c=dofile("tests/plate_trace.lua")(c)
DFUI.tempDB.Nameplates=c
local tracker
local original=CreateFrame
function CreateFrame() tracker=original() return tracker end
dofile("modules/assist/autoattack.lua")
DFUI.Assist.WatchAttack()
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
do
    -- The basic settings preview only supplies a reaction, without a full theme.
    local base,edge,alpha=DFUI_Libs.libnameplate:PlateColors("NEUTRAL_NPC",false,{})
    assert(base and edge==base and alpha==base[4])
end
local totem,icon,wrath
for pattern,path in pairs(DFUI_Libs.plateData.totems) do
    if path=="spell_fire_totemofwrath" then wrath=pattern else totem,icon=pattern,path end
end
assert(totem and wrath)
d.name,d.kind=totem.." III","ENEMY_NPC"
refresh() assert(not v.showHealth)
c.totemIcons,d.target=true,true
refresh() assert(v.totemIcon==icon and not v.showHealth and not v.name:IsShown())
d.name=wrath.." III"
refresh() assert(v.totemName=="spell_fire_totemofwrath" and not v.totemIcon)
assert(not v.totem:IsShown() and v.name:IsShown() and v.showHealth)
d.name=totem.." III"
refresh() assert(v.totemIcon==icon and v.totem:IsShown())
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
c.highlightColorAlpha=.65
refresh() assert(v.outline.border[1]==1 and v.outline.border[4]==.65 and v.health.color[1]==.5)
c.targetHighlight=false
refresh() assert(v.outline.border[1]==.9 and v.health.color[1]==.5)
cb,cf={0,.9,0,.8},nil
refresh() assert(v.outline.border[1]==0 and v.outline.border[2]==.9)
c.targetHighlight,c.highlightColorAlpha=true,1
assert(P.animations[d])
P:Animate(d,.08)
local half=v.width
assert(half>120 and half<168)
d.target=false refresh() P:Animate(d,.2)
assert(v.width==120 and not v.points[1]:IsShown() and not v.glow:IsShown())
d.target=true refresh() P:Animate(d,.2)
assert(not P.animations[d])
approx(v.width,168) approx(v.health.h,8*1.4*.9)
assert(v.glow.w==180 and v.glow.h==38)
c.targetGlow=false refresh() assert(not v.glow:IsShown())
c.targetGlow=true refresh() assert(v.glow:IsShown())
local created,before=count,writes
for n=1,100 do refresh() end
assert(created==count and p.w==v.width and writes==before)
do
    local bar,source=v.health,d.health
    local set,limits=bar.SetValue,bar.SetMinMaxValues
    local hp,cap=source.value,source.max
    local values,ranges=0,0
    function bar:SetValue(n) values=values+1 set(self,n) end
    function bar:SetMinMaxValues(a,b) ranges=ranges+1 limits(self,a,b) end
    for i=1,100 do refresh() end
    assert(values==0 and ranges==0)
    source.value=hp-1 refresh()
    assert(values==1 and ranges==0 and bar.value==hp-1)
    source.max=cap+1 refresh()
    assert(values==2 and ranges==1 and bar.max==cap+1)
    source.value,source.max=hp,cap
    bar.SetValue,bar.SetMinMaxValues=set,limits
    refresh()
    print("PASS: unchanged plate health, value and maximum invalidation")
end
local prevY,prevName=v.health.y,v.name.y
c.healthOffset=c.healthOffset-3
refresh() assert(v.health.y==prevY-3 and v.name.y==prevName)
c.width=130 refresh() approx(v.width,182)
c.width=120 refresh()

-- Mouse routes, cancellation and safe attack deduplication.
c.overlap=true refresh()
assert(not p.mouse and p.w==1 and p.h==1 and v.mouse and p:GetScript("OnMouseDown")==prior)
v:Fire("OnClick","LeftButton") assert(p.clicks==0)
v:Fire("OnMouseDown","LeftButton") v:Fire("OnClick","LeftButton") assert(p.clicks==1)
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
d.dead=true
P:Animate(d,.01)
assert(not looking and p.clicks==4 and not v.pending)
d.dead=false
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
-- Exercise the actual renderer in a clean classic binding. GUI font scale
-- must not affect the saved combat font or the game's effective scale.
do
    for k,def in pairs(DFUI.PlateSettings.keys) do c[k]=def.default end
    for _,set in ipairs(DFUI.PlateSettings.dragonflight) do
        for key,value in pairs(set) do c[key]=value end
    end
    DFUI.tempDB["GUI-Dragonflight"]={}
    d.name=string.rep("巨龙测试",8)
    current=d.name
    d.elite,d.level,d.target,d.unit="elite",62,true,"target"
    c.showHP,c.comboPoints,c.shortNames=true,true,false
    points=5
    d.levelIcon:Show()
    d.raidIcon:Hide()
    local mark=1
    function GetRaidTargetIndex() return mark end
    resolution,UIParent.scale="1366x768",1
    refresh()
    local view=d.view
    local g=view.classic
    local pitch=g.pitch
    for _,gap in ipairs({2,0,1}) do
        c.debuffSpacing=gap
        refresh()
        assert(g.pitch==pitch and g.pitchX==g.auraSize+gap)
        assert(g.columns==math.floor((g.width+gap)/g.pitchX))
    end
    assert(g.baseW==110 and g.baseH==45 and view.health.w==86 and view.health.h==4)
    assert(g.castGap==2 and g.castH==8 and g.icon==10 and g.nameBottom==4)
    assert(view.w==88 and view.h==24 and p.w==88 and p.h==24)
    assert(view.hp.y<view.health.y-4 and view.level.x>43 and view.skull.rel==view.level)
    assert(string.sub(view.name.text,-3)=="…" and view.name:GetStringWidth()<=86)
    assert(view.comboCount==5 and view.points[1].y>view.name.y)
    assert(view.layer==30 and view.markers.layer>view.layer and view.outline.border[1]==1)
    for i=1,8 do
        mark=i refresh()
        assert(view.raid.w==22 and view.raid.x+11<-43-5)
        assert(view.raid.uv[1]==math.mod(i-1,4)/4 and view.raid.uv[3]==math.floor((i-1)/4)/4)
    end
    local previous=writes
    for i=1,20 do refresh() end
    assert(previous==writes,"static layout performed unnecessary writes")
    local cases=0
    for _,res in ipairs({"1366x768","1920x1080","2560x1440","3440x1440"}) do
        resolution=res
        local _,_,height=string.find(res,"x(%d+)")
        for step=7,15 do
            DFUI.tempDB["GUI-Dragonflight"].guiFontScale=step/10
            for _,scale in ipairs({1,.8,.64}) do
                UIParent.scale=scale refresh()
                local pixel=768/tonumber(height)/scale
                approx(g.pixel,pixel)
                if arg[2]=="metrics" then
                    print("METRIC",locale,res,step/10,scale,pixel,g.width,g.height,g.castH,g.castGap,g.icon,
                        g.mark,g.hitW,g.hitH,g.nameBottom,g.raidCX,g.raidCY,g.sideX,g.levelY)
                end
                approx(view.outline.edge,pixel)
                approx(p.w,view.w*scale) approx(p.h,view.h*scale)
                assert(view.fontSize==12 and g.hitH>g.height and g.hitH<g.baseH)
                for _,n in ipairs({g.width,g.height,g.castH,g.castGap,g.icon,g.mark,g.hitH,g.hitW}) do
                    approx(n/pixel,math.floor(n/pixel+.5))
                end
                for _,pair in ipairs({{86,g.width},{4,g.height},{8,g.castH},{2,g.castGap},{10,g.icon},{22,g.mark}}) do
                    assert(math.abs(pair[1]-pair[2])<=pixel+.0001)
                end
                local preview={}
                P:ClassicGeometry(preview,c,pixel,0,12,true,false,true,5,true)
                P:ClassicRows(preview,false,0)
                for _,k in ipairs({"width","height","hitH","hitW","upper","lower","levelY","raidCX","castGap"}) do
                    approx(g[k],preview[k])
                end
                P:ClassicGeometry(preview,c,pixel,0,12,true,false,true,5,true,true)
                approx(preview.height,g.height) approx(preview.hitH,g.hitH)
                approx(preview.castGap,g.castGap)
                assert(math.abs(preview.castH-12)<=pixel+.0001 and math.abs(preview.icon-14)<=pixel+.0001)
                for _,geom in ipairs({g,preview}) do
                    local room=-geom.width/2-(geom.raidCX+geom.mark/2)
                    assert(room+.0001>=geom.icon+2*pixel,"raid marker crowds the spell icon")
                end
                local oldName,oldKind=d.name,d.kind
                d.name,d.kind,d.target,d.health.value="Ally","FRIENDLY_PLAYER",false,100
                c.friendlyNameOnly,c.nameOnlyThrough=true,true
                refresh()
                assert(view.nameOnly and not view.showHealth and not p.mouse and not view.mouse and view.raid:IsShown())
                approx(p.w,view.w*scale) approx(p.h,view.h*scale)
                assert(view.w<=20+3*pixel and not view.level:IsShown() and not view.skull:IsShown())
                if arg[2]=="metrics" then
                    print("MIXED",locale,res,step/10,scale,pixel,preview.castH,preview.icon,preview.columns,view.w,view.h)
                end
                c.friendlyNameOnly,c.nameOnlyThrough=false,false
                d.name,d.kind,d.target=oldName,oldKind,true
                refresh() g=view.classic
            end
            cases=cases+1
        end
    end
    c.targetZoom=true
    resolution,UIParent.scale="1366x768",1
    for i=1,20 do
        d.target=true UIParent.scale=.73 refresh() P:Animate(d,.2)
        assert(view.width>86)
        d.target=false UIParent.scale=1 refresh() P:Animate(d,.2)
        assert(view.width==86 and view.health.h==4 and p.w==88 and p.h==24 and view.layer==3)
    end
    -- Simulated hit test in the physical plane, including every side and
    -- the adjacent outside pixels. Dispatch only to the enabled surface.
    local function hit(x,y)
        local n=0
        for _,f in ipairs({p,view}) do
            if f.mouse and math.abs(x)<=f.w*f.scale/2 and math.abs(y-(f==view and view.y or 0))<=f.h*f.scale/2 then
                n=n+1
                if f==view then f:Fire("OnMouseDown","LeftButton") f:Fire("OnClick","LeftButton")
                else f:Click("LeftButton") end
            end
        end
        return n
    end
    for _,offset in ipairs({0,18,-18}) do
        for _,overlap in ipairs({false,true}) do
            c.verticalOffset,c.overlap=offset,overlap
            refresh()
            assert((not not view.mouse)==(overlap or offset~=0))
            local clicks=p.clicks
            assert(hit(0,offset)==1)
            for _,side in ipairs({1,-1}) do
                assert(hit(44*side,offset)==1 and hit(0,offset+12*side)==1)
                assert(hit(45*side,offset)==0 and hit(0,offset+13*side)==0)
            end
            assert(p.clicks==clicks+5)
            c.clickThrough=true refresh() assert(hit(0,offset)==0)
            c.clickThrough=false refresh() assert(hit(0,offset)==1)
            spell=true refresh() assert(hit(0,offset)==0)
            spell=false refresh() assert(hit(0,offset)==1)
            local source=view.mouse and view or p
            for _,dt in ipairs({.49,.5,.51}) do
                clicks=p.clicks
                source:Fire("OnMouseDown","RightButton")
                now=now+dt looking=false P:Animate(d,.01) refresh()
                assert(p.clicks==clicks+(dt<=.5 and 1 or 0) and not view.pending)
            end
        end
    end
    local cursor=20
    function GetCursorPosition() return cursor,100 end
    local clicks=p.clicks
    view:Fire("OnMouseDown","LeftButton")
    d.serial=d.serial+1
    view:Fire("OnClick","LeftButton")
    assert(p.clicks==clicks,"stale left press selected a recycled unit")
    view:Fire("OnMouseDown","RightButton")
    cursor=26 P:Animate(d,.01)
    cursor=20 looking=false P:Animate(d,.01)
    assert(p.clicks==clicks and not view.pending)
    view:Fire("OnMouseDown","RightButton")
    c.verticalOffset=12 refresh()
    assert(not looking and not view.pending and p.clicks==clicks)
    c.plateLayout="legacyLayout" refresh()
    assert(not view.classic and view.level.point=="RIGHT" and not view.arrowRise)
    d.name,d.guild,d.kind="Ally","Guild","FRIENDLY_PLAYER"
    c.friendlyNameOnly,c.guildName,c.hideFriendlyPlayer=true,true,true
    c.keepTarget,c.keepInjured=false,false
    for _,layout in ipairs({"legacyLayout","dragonflight"}) do
        for _,proxy in ipairs({true,false}) do
            c.plateLayout,c.overlap,c.verticalOffset=layout,proxy,0
            c.nameOnlyThrough,c.clickThrough=false,false
            d.target,d.health.value=false,100 refresh()
            assert(view.nameOnly and view.raid:IsShown() and not view.guild:IsShown() and not view.health:IsShown())
            local priorWrites=writes
            refresh() assert(writes==priorWrites,"static ally spent layout writes")
            assert(hit(0,0)==1 and hit(12,0)==0)
            c.nameOnlyThrough=true refresh() assert(hit(0,0)==0)
            d.health.value=75 refresh()
            assert(view.showHealth and view.guild:IsShown() and view.raid:IsShown() and hit(0,0)==1)
            c.clickThrough=true d.target=true refresh()
            assert(view.showHealth and view.raid:IsShown() and hit(0,0)==0)
            d.health.value=100 refresh() assert(view.showHealth and view.raid:IsShown() and hit(0,0)==0)
            d.target=false refresh() assert(view.nameOnly and view.raid:IsShown() and hit(0,0)==0)
            d.kind="ENEMY_NPC" c.clickThrough=false refresh()
            assert(not view.nameOnly and hit(0,0)==1 and view.w>80)
            d.kind="FRIENDLY_PLAYER"
        end
    end
    print("PASS: compact ally, injury, target, raid, native and proxy click-through",locale)
    P:Release(d)
    assert(p.mouse and p.w==90 and p.h==16 and p:GetScript("OnMouseDown")==prior)
    print("PASS: classic geometry, three UI scales, hit perimeter and drag cancellation",locale,cases)
end
print("PASS: plate render "..locale)
