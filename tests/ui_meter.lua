-- Lua 5.0.3. Replay a small subset of the Octo patch-A / dev patch-Z formats.
local log=print
local zh=arg[1]=="zhCN"
dofile("tests/native.lua")
local layout=arg[2]=="layout"
if layout then
    -- Exercise the loaded-texture branch, not just the missing-file fallback in native.lua.
    local create=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local f=create(kind,name,parent,template)
        function f:CreateTexture()
            local t=create()
            function t:SetTexture(path) self.image=path return 1 end
            function t:SetAlpha(alpha) self.opacity=alpha end
            return t
        end
        return f
    end
elseif arg[2] then dofile(arg[2])
elseif zh then
ABSORB_TRAILER = "(%d点被吸收)";
AURADISPELOTHER = "%s的%s被移除了。";
COMBATHITOTHEROTHER = "%s击中%s造成%d点伤害。";
COMBATHITOTHERSELF = "%s击中你造成%d点伤害。";
COMBATHITSELFOTHER = "你击中%s造成%d点伤害。";
HEALEDOTHERSELF = "%s的%s为你恢复了%d点生命值。";
HEALEDSELFOTHER = "你的%s治疗了%s%d点生命值。";
PARTYKILLOTHER = "%s被%s干掉了！";
PERIODICAURADAMAGEOTHEROTHER = "%4$s的%5$s使%1$s受到了%2$d点%3$s伤害。";
PERIODICAURAHEALOTHERSELF = "你因%2$s的%3$s而获得了%1$d点生命值。";
RESIST_TRAILER = "(%d点被抵抗)";
SPELLINTERRUPTOTHEROTHER = "%s打断了%s的%s。";
SPELLLOGCRITSCHOOLOTHEROTHER = "%s的%s致命一击对%s造成%d点%s伤害。";
SPELLLOGOTHERSELF = "%s的%s击中你造成%d点伤害。";
SPELLLOGSELFOTHER = "你的%s击中%s造成%d点伤害。";
UNITDIESOTHER = "%s死亡了。";
UNITDIESSELF = "你死了。";
VSENVIRONMENTALDAMAGE_LAVA_SELF = "你泡在岩浆中，损失了%d点生命值。";
else
ABSORB_TRAILER = " (%d absorbed)";
AURADISPELOTHER = "%s's %s is removed.";
COMBATHITOTHEROTHER = "%s hits %s for %d.";
COMBATHITOTHERSELF = "%s hits you for %d.";
COMBATHITSELFOTHER = "You hit %s for %d.";
HEALEDOTHERSELF = "%s's %s heals you for %d.";
HEALEDSELFOTHER = "Your %s heals %s for %d.";
PARTYKILLOTHER = "%s is slain by %s!";
PERIODICAURADAMAGEOTHEROTHER = "%s suffers %d %s damage from %s's %s.";
PERIODICAURAHEALOTHERSELF = "You gain %d health from %s's %s.";
RESIST_TRAILER = " (%d resisted)";
SPELLINTERRUPTOTHEROTHER = "%s interrupts %s's %s.";
SPELLLOGCRITSCHOOLOTHEROTHER = "%s's %s crits %s for %d %s damage.";
SPELLLOGOTHERSELF = "%s's %s hits you for %d.";
SPELLLOGSELFOTHER = "Your %s hits %s for %d.";
UNITDIESOTHER = "%s dies.";
UNITDIESSELF = "You die.";
VSENVIRONMENTALDAMAGE_LAVA_SELF = "You lose %d health for swimming in lava.";
end

local names={player="Hero",party1="Cleric",pet="Cat",target="Wolf"}
local now,fighting,external=10,true,false
UnitName=function(u) return names[u] end
UnitExists=function(u) return names[u]~=nil end
UnitAffectingCombat=function() return fighting end
UnitIsDeadOrGhost=function() return false end
UnitHealthMax=function() return 1000 end
UnitHealth=function() return 800 end
UnitCanAttack=function() return true end
GetNumRaidMembers=function() return 0 end
GetNumPartyMembers=function() return 1 end
IsShiftKeyDown=function() return false end
IsAddOnLoaded=function(addon) return addon=="ShaguDPS" or (addon=="TWThreat" and external) end
GetTime=function() return now end
local sent=0
SendAddonMessage=function(prefix,msg,chan)
    assert(prefix=="TWT_UDTSv4" and msg=="limit=40" and chan=="PARTY")
    sent=sent+1
end
local m=DFUI.Meter
do
    local root=DFUI:GetInfoOrCons("tex").."meter\\"
    local texture={}
    function texture:SetTexture(value)
        self.value=value
        self.calls=self.calls+1
        return self.result
    end
    function texture:GetTexture() return self.loaded and self.value or nil end
    for _,name in ipairs({"header","rail","fill","arrow","gear","socket","grip","hover","minus","plus","close","next","radio","selected"}) do
        texture.calls,texture.result=0,1
        assert(m:Skin(texture,name) and texture.calls==1 and texture.value==root..name..".tga",name)
        texture.calls,texture.result=0,nil
        assert(not m:Skin(texture,name))
        if name~="grip" then
            assert(texture.calls==2 and (type(texture.value)=="number" or not strfind(texture.value,root,1,true)),name)
        end
    end
    texture.loaded=true
    assert(m:Skin(texture,"gear") and texture.value==root.."gear.tga")
    texture.result=false
    local toggle={face=texture}
    m:Face(toggle,"minus")
    assert(texture.value=="Interface\\Buttons\\UI-MinusButton-Up")
    m:Face(toggle,"plus")
    assert(texture.value=="Interface\\Buttons\\UI-PlusButton-Up")
    log("PASS meter: custom art, missing textures, fallback controls and fold states")
end
local fn=DFUI.modules.Meter.func
setfenv(fn,DFUI:GetEnv()) fn()
local function fire(frame,key,a,b,c)
    this,arg1,arg2,event=frame,a,b,c
    assert(frame:GetScript(key),key)()
end
local function chat(e,s)
    assert(m.driver["CHAT_MSG_"..e])
    fire(m.driver,"OnEvent",s,nil,"CHAT_MSG_"..e)
    assert(arg1==s)
end
local createScroll=DFUI.CreateMinimalScrollbar
local insets={}
DFUI.CreateMinimalScrollbar=function(parent,list,opts)
    local bar=createScroll(parent,list,opts)
    insets[bar]=opts
    return bar
end
fire(m.driver,"OnEvent",nil,nil,"PLAYER_LOGIN")
DFUI.CreateMinimalScrollbar=createScroll
local w=m.windows[1]
assert(DFUI_MeterDB[1]==w.cfg and not w.frame:IsShown())
do
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    assert(w.cfg.width==400 and w.cfg.height==140 and w.cfg.x==-96 and w.cfg.y==236-sh)
    assert(w.frame.point[4]==sw-496 and w.frame.point[5]==236-sh)
    local f=w.frame
    local left,top,stop=f.GetLeft,f.GetTop,f.StopMovingOrSizing
    local x,y=w.cfg.x,w.cfg.y
    local moving=true
    function f:GetLeft() return moving and sw-400 or 0 end
    function f:GetTop() return moving and sh-50 or 0 end
    function f:StopMovingOrSizing() moving=false end
    fire(w.title,"OnDragStart")
    fire(w.title,"OnDragStop")
    assert(not moving and w.cfg.x==0 and w.cfg.y==-50,"meter lost edge drop")
    f.GetLeft,f.GetTop,f.StopMovingOrSizing=left,top,stop
    w.cfg.x,w.cfg.y=x,y
    m:Place(w)
    for id=1,3 do
        local old={width=326,height=166,x=-22,y=-70-176*(id-1),bar=21,gap=3,font=13,mode="hps"}
        local cfg=m:RestoreConfig(id,old)
        assert(cfg.y==old.y and cfg.x==old.x and cfg.width==326 and cfg.height==166 and cfg.mode=="hps")
        assert(cfg.bar==21 and cfg.gap==3 and cfg.font==13)
        local fresh=m:Config(id)
        assert(fresh.y==236-sh+148*(id-1) and fresh.bar==16 and fresh.gap==4 and fresh.background==50)
        local prior=m:RestoreConfig(id,{width=200,height=104,x=-96,y=200-sh+112*(id-1),font=11,titleSize=11})
        assert(prior.x==-96 and prior.y==200-sh+112*(id-1) and prior.width==200 and prior.height==104)
        assert(prior.titleSize==11 and prior.font==11)
        old.x=-77
        cfg=m:RestoreConfig(id,old)
        assert(cfg.x==-77 and cfg.y==old.y and cfg.width==326 and cfg.height==166)
        old.width,old.height=250,130
        cfg=m:RestoreConfig(id,old)
        assert(cfg.width==250 and cfg.height==130 and cfg.bar==21)
    end
    log("PASS meter: lower-right defaults, upward stacking, untouched legacy layout and custom placement")
end
SlashCmdList.DFUIMETER("")
assert(w.frame:IsShown() and m.driver.CHAT_MSG_ADDON)
assert(w.type.symbol=="arrow" and w.time.symbol=="socket" and w.time.text:GetText()=="C")
assert(w.gear.symbol=="gear" and w.fold.symbol=="minus" and w.timer:GetText()=="")
assert(not w.empty:IsShown() and not w.frame.scrollbar:IsShown())
local function checkHeader()
    local short=w.cfg.height<60
    local small=w.cfg.width<170 or short
    assert(w.type:GetWidth()==(small and 19 or 25) and w.type.point[5]==(short and -2 or small and -6 or -3))
    assert(w.fold.point[5]==(short and -3 or -5) and w.fold:GetWidth()==(small and 16 or 18))
    assert(w.gear:GetWidth()==(small and 20 or 27) and w.gear.point[5]==-2 and w.time.point[5]==3)
    assert(w.time.point[2]==w.gear and w.gear.point[2]==w.fold and w.gear.point[4]==w.time.point[4])
    local titleRight=w.type.point[4]+w.type:GetWidth()+w.title.point[4]+w.title:GetWidth()
    local scopeLeft=w.frame:GetWidth()+w.fold.point[4]-w.fold:GetWidth()+w.gear.point[4]-w.gear:GetWidth()+w.time.point[4]-w.time:GetWidth()
    assert(scopeLeft-titleRight==5 and w.title:GetWidth()>0)
end
checkHeader()
local defaultTitle=(zh or GetLocale()=="zhTW") and 14 or 13
assert(w.cfg.titleFont==1 and w.cfg.titleSize==defaultTitle and w.titleFace==DFUI.tools.GUIFont())
assert(insets[w.frame.scrollbar].botInset>=w.grip:GetHeight())
if layout then
    local gui=DFUI.tempDB["GUI-Dragonflight"]
    local root=DFUI:GetInfoOrCons("tex").."meter\\"
    assert(w.header.image==root.."header.tga" and w.frame.bg.image==root.."background.tga")
    assert(w.frame.bg.opacity==.5 and w.frame.bg:IsShown())
    for _,b in ipairs({w.gear,w.type,w.time}) do
        local name=b.symbol
        fire(b,"OnEnter")
        assert(b.face.image==root..name.."-hover.tga")
        fire(b,"OnMouseDown","LeftButton")
        assert(b.face.image==root..name.."-down.tga")
        fire(b,"OnMouseUp","LeftButton")
        fire(b,"OnClick","LeftButton")
        assert(b.face.image==root..name.."-open.tga")
        fire(b,"OnLeave")
        m:Dismiss()
        assert(b.face.image==root..name..".tga")
    end
    local resolution,scale
    local cvar=GetCVar
    function GetCVar(k)
        if k=="gxResolution" then return resolution end
        if k=="useUiScale" then return "1" end
        if k=="uiScale" then return tostring(scale) end
        return cvar(k)
    end
    local count=0
    for _,res in ipairs({"1366x768","1920x1080","2560x1440","3440x1440"}) do
        resolution=res
        for _,ui in ipairs({1,.8}) do
            scale=ui
            local sw,sh=DFUI:GetScreenSizeFor(UIParent)
            assert(math.abs(sh-768/ui)<.001)
            for step=7,15 do
                gui.guiFontScale=step/10
                assert(DFUI.tools.ScaledSize(12)==DFUI.Typography.GuiSize(12,step/10))
                for _,rect in ipairs({{400,140},{200,104},{326,166},{140,52},{600,460}}) do
                    local saved={width=rect[1],height=rect[2],x=-28.5,y=-62.5,titleSize=defaultTitle}
                    local c=m:RestoreConfig(1,saved)
                    w.cfg=c
                    m:Place(w)
                    w.scope="overall"
                    m:Draw(w)
                    checkHeader()
                    assert(w.titleSize==defaultTitle and w.time.text:GetText()=="O")
                    assert(w.frame.point[4]==sw-c.width+saved.x and w.frame.point[5]==saved.y)
                    assert(w.frame:GetWidth()==saved.width and w.frame:GetHeight()==saved.height)
                    assert(w.header:GetHeight()==(c.height<60 and 24 or 32))
                    m.editing=w
                    m:Draw(w)
                    local visible=0
                    for _,row in ipairs(w.frame.pool) do
                        if row:IsShown() then
                            visible=visible+1
                            assert(row.point[4]+row:GetWidth()<=c.width and -row.point[5]+row:GetHeight()<=c.height)
                            assert(row.nameFS:GetWidth()>0 and row.amount:GetWidth()>0)
                            assert(row.edge.image==root.."edge.tga" and row.bar.image==root.."fill.tga")
                        end
                    end
                    assert(visible>0 and (c.width~=400 or visible==5))
                    m.editing=nil
                    w.scope={id=12,elapsed=65,stats={damage={Hero={name="Hero",value=100,details={Fire=100}}}}}
                    w.selected="Hero"
                    m:Draw(w)
                    checkHeader()
                    assert(w.details:IsShown() and w.details.pool[1].entry.value==100)
                    assert(w.time:GetWidth()==((c.width<170 or c.height<60) and 24 or 32))
                    if c.width==400 then assert(w.timer:GetText()=="[01:05]") end
                    w.selected=nil
                    c.mini=true
                    m:Draw(w)
                    assert(w.frame:GetHeight()==w.header:GetHeight() and not w.frame.bg:IsShown())
                    assert(c.x==saved.x and c.y==saved.y and c.width==saved.width and c.height==saved.height)
                end
                count=count+1
            end
        end
    end
    assert(count==72)
    log("PASS meter layout",GetLocale(),count,"combinations, five sizes, empty, preview, history, details, fold, button states")
    return
end
-- Reference screenshots 41, 42 and 45: totals, rates, detail percentages and counts.
assert(m:Value("damage",{value=740},21,1381,2)=="740 (35.2)")
assert(m:Value("damage",{value=301},22.3,740,3)=="301 (13.5)  41%")
assert(m:Value("healing",{value=107},22.1,209,3)=="107 (4.8)  51%")
assert(m:Value("interrupts",{value=12},21,19,2)=="12")
chat("COMBAT_SELF_HITS",format(COMBATHITSELFOTHER,"Wolf",100))
chat("SPELL_SELF_DAMAGE",format(SPELLLOGSELFOTHER,"Fire","Wolf",200))
chat("COMBAT_PET_HITS",format(COMBATHITOTHEROTHER,"Cat","Wolf",50))
chat("SPELL_PARTY_DAMAGE",format(SPELLLOGCRITSCHOOLOTHEROTHER,"Cleric","Bolt","Wolf",90,"Holy"))
chat("SPELL_PERIODIC_CREATURE_DAMAGE",zh and "Cleric的Pain使Wolf受到了30点Shadow伤害。" or "Wolf suffers 30 Shadow damage from Cleric's Pain.")
chat("COMBAT_FRIENDLYPLAYER_HITS",format(COMBATHITOTHEROTHER,"Stranger","Wolf",999))
chat("COMBAT_CREATURE_VS_SELF_HITS",format(COMBATHITOTHERSELF,"Wolf",55)..format(ABSORB_TRAILER,10)..format(RESIST_TRAILER,3))
chat("COMBAT_SELF_HITS",format(VSENVIRONMENTALDAMAGE_LAVA_SELF,40))
chat("SPELL_CREATURE_VS_SELF_DAMAGE",format(SPELLLOGOTHERSELF,"Wolf","Rain of Fire",15))
chat("SPELL_PARTY_BUFF",format(HEALEDOTHERSELF,"Cleric","Heal",320))
chat("SPELL_SELF_BUFF",format(HEALEDSELFOTHER,"Heal","Cleric",100))
chat("SPELL_PERIODIC_SELF_BUFFS",zh and "你因Cleric的Renew而获得了50点生命值。" or "You gain 50 health from Cleric's Renew.")
chat("SPELL_PARTY_DAMAGE",format(SPELLINTERRUPTOTHEROTHER,"Cleric","Wolf","Fire"))
chat("SPELL_BREAK_AURA",format(AURADISPELOTHER,"Hero","Pain"))
chat("COMBAT_FRIENDLY_DEATH",UNITDIESSELF)
m:OnEvent("PLAYER_DEAD")
chat("COMBAT_FRIENDLY_DEATH",format(UNITDIESOTHER,"Cleric"))
chat("COMBAT_FRIENDLY_DEATH",format(PARTYKILLOTHER,"Cleric","Wolf"))
chat("SPELL_SELF_DAMAGE","not a hit")
local s=m.current.stats
assert(s.damage.Hero.value==350 and s.damage.Hero.details.Fire==200 and not s.damage.Stranger)
assert(s.enemy.Wolf.value==470 and s.enemy.Wolf.details.Cleric==120)
assert(s.taken.Hero.value==110 and s.avoid.Hero.value==55 and s.absorbed.Hero.value==10)
assert(s.healing.Cleric.value==250 and s.raw.Cleric.value==370 and s.over.Cleric.value==120)
assert(s.healing.Hero.value==100 and s.interrupts.Cleric.details.Fire==1)
assert(s.dispels[m.unknown].value==1 and s.deaths.Hero.value==1 and s.deaths.Cleric.value==1)
assert(m:Value("dps",s.damage.Hero,10,500,3)=="35.0 (350)  70%")
assert(m:Value("hps",s.healing.Cleric,10,250,2)=="25.0 (250)")
log("PASS meter: localized damage, pets, enemy, healing, aura, interrupts, removal, death, shield and environment")

local function click(b) fire(b,"OnClick","LeftButton") end
local function item(i) click(m.menu.buttons[i]) end
now=20
m:Update()
assert(w.frame.pool[1].entry.name=="Hero")
assert(w.timer:GetText()=="[00:10]" and w.title.point[2]==w.type)
assert(w.frame.pool[1].point[5]==-34 and w.gear.symbol=="gear")
do
    local first=w.frame.pool[1]
    local calls=0
    local function unexpected() calls=calls+1 end
    local nameFont,amountFont=first.nameFS.SetFont,first.amount.SetFont
    local nameText,amountText=first.nameFS.SetText,first.amount.SetText
    first.nameFS.SetFont,first.amount.SetFont=unexpected,unexpected
    first.nameFS.SetText,first.amount.SetText=unexpected,unexpected
    for i=1,100 do m:Draw(w) end
    assert(calls==0,"unchanged rows must not rebind fonts or replace their text")
    first.nameFS.SetFont,first.amount.SetFont=nameFont,amountFont
    first.nameFS.SetText,first.amount.SetText=nameText,amountText
end
checkHeader()
click(w.frame.pool[1])
assert(w.details:IsShown() and w.details.pool[1].entry.value==200)
do
    local mode,selected,icons=w.cfg.mode,w.selected,w.cfg.icons
    local details=s.damage[selected].details
    -- Five clients use data/plate_data.lua rather than the enUS instant icon list.
    local localized={
        deDE={"Ruhestein","Schattenblitz"},frFR={"Pierre de foyer","Trait de l'ombre"},
        esES={"Descorazonado","Descarga de las Sombras"},ruRU={"Камень возвращения","Стрела Тьмы"},
        koKR={"귀환석","어둠의 화살"},
    }
    local pair=localized[GetLocale()]
    local strike=zh and "英勇打击" or GetLocale()=="zhTW" and "英勇打擊" or "Heroic Strike"
    local spell=pair and pair[2] or (zh or GetLocale()=="zhTW") and "暗影箭" or "Shadow Bolt"
    local path="Interface\\Icons\\"
    local stone=pair and pair[1] or zh and "炉石" or "Hearthstone"
    local texture=pair and "INV_Misc_QuestionMark" or "Ability_Rogue_Ambush"
    assert(DFUI_Libs.libcast:PlayerTexture(stone)==path..(pair and "INV_Misc_Rune_01" or "inv_misc_rune_01_purple"))
    assert(DFUI_Libs.libcast:PlayerTexture(spell)==path.."Spell_Shadow_ShadowBolt")
    assert(not DFUI_Libs.spells[strike])
    if pair then assert(not DFUI_Libs.libcast:PlayerTexture(strike))
    else assert(DFUI_Libs.libcast:PlayerTexture(strike)==path..texture) end
    local icon=w.details.pool[1].icon
    local set,uv=icon.SetTexture,icon.SetTexCoord
    function icon:SetTexture(value) self.image=value end
    function icon:SetTexCoord(...) self.crop=arg end
    w.cfg.icons=true
    for _,key in ipairs({"damage","deaths","damage"}) do
        w.cfg.mode=key
        s.damage[selected].details={[strike]=210,[spell]=140}
        m:Draw(w)
        assert(icon.image==path..(key=="damage" and texture or "INV_Misc_Bone_HumanSkull_01"),icon.image)
        assert(icon.crop[1]==4/64 and icon.crop[4]==60/64)
    end
    s.damage[selected].details={[spell]=140}
    m:Draw(w)
    assert(icon.image==path.."Spell_Shadow_ShadowBolt",icon.image)
    icon.SetTexture,icon.SetTexCoord=set,uv
    s.damage[selected].details=details
    w.cfg.mode,w.cfg.icons=mode,icons
    m:Draw(w)
    log("PASS meter: instant, hearthstone and pooled damage/death icons")
end
assert(not w.details.close:IsShown() and w.details.pool[1].point[5]==-12)
click(w.details.pool[1])
assert(not w.details:IsShown())
IsShiftKeyDown=function() return true end
local screen=DFUI:GetScreenSizeFor(UIParent)
w.frame.GetLeft=function() return 8 end
w.frame.GetRight=function() return 334 end
click(w.frame.pool[1])
assert(w.details.close:IsShown() and w.details.point[1]=="TOPLEFT")
local regularHeight,regularBar=w.cfg.height,w.cfg.bar
w.cfg.height,w.cfg.bar=86,21
m:Draw(w)
assert(w.details.scrollbar:IsShown() and w.details.close:IsShown())
assert(insets[w.details.scrollbar].topInset>=w.details.close:GetHeight()-w.details.close.point[5],
    "close button overlaps the first scroll arrow")
fire(w.details,"OnMouseWheel",-1)
assert(w.scroll==1)
w.cfg.height,w.cfg.bar=regularHeight,regularBar
w.frame.GetLeft=function() return screen-334 end
w.frame.GetRight=function() return screen-8 end
m:Draw(w)
assert(w.details.point[1]=="TOPRIGHT")
click(w.details.close)
IsShiftKeyDown=function() return false end
w.type.GetLeft=function() return screen-12 end
w.type.GetBottom=function() return 8 end
click(w.type)
assert(m.menu.point[1]=="BOTTOMRIGHT")
m.menu.GetRight=function() return screen-1 end
fire(m.menu.buttons[1],"OnEnter")
assert(m.branch.point[1]=="TOPRIGHT" and m.branch.buttons[1].mark:IsShown())
m.menu.GetRight=function() return 150 end
fire(m.menu.buttons[2],"OnEnter")
assert(m.branch.point[1]=="TOPLEFT" and m.branch.buttons[1].value=="healing")
click(m.menu.buttons[1])
assert(m.menu:IsShown() and m.branch:IsShown())
assert(m.branch.buttons[1].value=="damage" and m.branch.buttons[2].value=="dps")
click(m.branch.buttons[2])
assert(not m.branch:IsShown() and not m.menu:IsShown())
assert(w.cfg.mode=="dps" and w.frame.pool[1].amount:GetText()=="35.0 (350)")
log("PASS meter: timer, compact spell pane, sticky close, edge-aware menus and two-way hover")
click(w.gear) item(7)
local heal=m.windows[2]
assert(heal.cfg.mode=="healing" and heal.frame.pool[1].entry.name=="Cleric")
click(heal.time)
assert(m.menu.n==2 and m.menu.buttons[1].value=="current" and m.menu.buttons[1].divider:IsShown())
item(2)
assert(heal.scope=="overall" and w.scope=="current")
click(w.gear) item(7)
local threat=m.windows[3]
assert(not m:Add() and threat.cfg.mode=="threat")
m:Poll(now)
m:Poll(now+.1)
assert(sent==1)
local reply="TWTv4=Hero:1:1200:100:1;Cleric:0:500:42:0;Fake:1:9999:100:1#TMTv1=other"
fire(m.driver,"OnEvent","",reply,"CHAT_MSG_ADDON")
assert(m.threat.Hero.tank and m.threat.Cleric.percent==42 and not m.threat.Fake)
do
    local previous=m.nextTick
    local roster,updates=m.Roster,0
    function m:Roster() updates=updates+1 return roster(self) end
    m.nextTick=GetTime()+.2
    names.party1="NewMember"
    for i=1,40 do m:OnEvent("PARTY_MEMBERS_CHANGED") end
    m:Update()
    assert(not m.threat.Cleric and m.threat.Hero and m.members.NewMember,"departed member drawn on first paint")
    assert(updates==1 and sent==1,"roster burst caused repeated work or extra queries")
    names.party1="Cleric"
    m:OnEvent("UNIT_NAME_UPDATE","party1")
    m:Update()
    assert(m.members.Cleric and not m.members.NewMember and not m.threat.Cleric and sent==1)
    m.nextTick,m.Roster=previous,roster
end
m:Draw(threat)
assert(threat.frame.pool[1].entry.name=="Hero")
assert(threat.title.note and threat.title.note==m.hints.threat)
m:Reply("TWTv4=broken") assert(m.threat.Hero)
m:OnEvent("PLAYER_TARGET_CHANGED") m:Reply(reply)
assert(not next(m.threat))
do
    local clock,tick=GetTime,now
    GetTime=function() return tick end
    external=true tick=now+1 m:Poll(tick) assert(sent==1)
    m:Reply(reply) assert(not next(m.threat))
    tick=now+1.6 m:Poll(tick)
    local fresh=string.gsub(reply,"1200","1250")
    m:Reply(fresh) assert(not next(m.threat))
    tick=now+2.1 m:Poll(tick)
    m:Reply(fresh) assert(m.threat.Hero.value==1250 and sent==1)
    tick=now+4.2 m:Poll(tick) assert(not next(m.threat))
    GetTime=clock
end
log("PASS meter: three shared windows, detail, filters, target clearing, packet validation, timeout and passive coexistence")

fighting=false
m:Combat(now)
now=22 m:Combat(now)
assert(not m.active and m.current.elapsed==10)
m:Draw(w)
assert(w.timer:GetText()=="")
now=40
chat("COMBAT_SELF_HITS",format(COMBATHITSELFOTHER,"Boar",10))
assert(m.current.stats.damage.Hero.value==10 and m.overall.stats.damage.Hero.value==360)
assert(m:Duration(m.overall,45)==15)
click(w.time)
assert(m.menu.n==3 and m.menu.buttons[1].value==m.history[1])
assert(m.menu.buttons[1].caption=="Wolf [00:10]" and not m.menu.buttons[1].divider:IsShown())
assert(m.menu.buttons[2].value=="current" and m.menu.buttons[2].divider:IsShown())
assert(m.menu.buttons[3].value=="overall")
item(1)
assert(w.scope==m.history[1] and w.frame.pool[1].entry.value==350)
assert(w.timer:GetText()=="[00:10]")
for i=1,11 do
    m:Finish(now+1) now=now+2
    chat("COMBAT_SELF_HITS",format(COMBATHITSELFOTHER,"Boar",i))
end
assert(table.getn(m.history)==10 and w.scope=="current")
click(w.time)
for i=1,10 do assert(m.menu.buttons[i].value==m.history[i]) end
assert(m.menu.buttons[11].divider:IsShown() and m.menu.buttons[12].value=="overall")
item(11)
log("PASS meter: empty header, pinned detail scrolling, history order and session divider")
-- Simulate native slider value events in the standalone game panel.
local oldCreate=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=oldCreate(kind,name,parent,template)
    f.testParent=parent
    if kind=="Slider" then
        function f:SetValue(value)
            if value==self.value then return end
            self.value=value
            if self:GetScript("OnValueChanged") then fire(self,"OnValueChanged") end
        end
        function f:GetValue() return self.value end
    end
    return f
end
click(w.gear) item(2)
CreateFrame=oldCreate
local function selectChoice(b,index)
    click(b)
    assert(b.arrow and m.menu:IsShown() and m.editing==w and not DFUI.tools.DropDownOpen())
    local entry=m.menu.buttons[index]
    assert(entry.caption==b.spec[3][index] and entry.mark:IsShown())
    click(entry)
    assert(not m.menu:IsShown() and b.text:GetText()==entry.caption and w.cfg[b.spec[1]]==index)
end
assert(m.editing==w and w.frame.pool[1].entry.value==740)
assert(w.overlay:IsShown() and w.timer:GetText()=="")
local panel=m.editor
assert(panel.Bg and table.getn(panel.edges)==8 and panel.body.bg and panel.body:IsShown())
assert(panel.close.currentType=="close" and panel.close.testParent==panel and panel.close.point[4]==-3)
assert(panel.title.point[1]=="CENTER" and panel.title.point[5]==-DFUI.PANEL_TITLE_HEIGHT/2)
assert(panel.apply.label and panel.cancel.label and panel.position.label and panel.defaults.label)
for _,field in pairs(panel.fields) do assert(field.testParent==panel.body) end
log("PASS meter: DFUI paper doll frame, centered game title, retail inset, close and action buttons")
local width=m.editor.fields.width
width:SetValue(400)
assert(w.cfg.width==400 and w.frame:GetWidth()==400)
click(width.less)
assert(w.cfg.width==399 and width.valueText:GetText()=="399")
fire(width,"OnMouseWheel",1)
assert(w.cfg.width==400)
local titleSize=m.editor.fields.titleSize
local actualFace,actualSize
function w.title.text:SetFont(face,n) if face~=nil and n~=nil then self._needsFont=false end; actualFace,actualSize=face,n end
assert(table.getn(m.editor.fields.titleFont.spec[3])==((zh or GetLocale()=="zhTW") and 3 or 6))
selectChoice(m.editor.fields.titleFont,3)
titleSize:SetValue(16)
assert(actualFace==DFUI.env.GetFontPath("BigNoodleTitling") and actualSize==16 and w.cfg.font==12)
assert(m.editor.fields.titleSize.valueText:GetText()=="16" and m.editor.fields.font.valueText:GetText()=="12")
checkHeader()
click(m.editor.fields.icons)
click(m.editor.cancel)
assert(w.cfg.width==400 and w.cfg.icons and not m.editing and not w.overlay:IsShown())
assert(w.cfg.titleFont==1 and actualSize==defaultTitle and actualFace==DFUI.tools.GUIFont())
m:Command("edit 1")
assert(m.editing==w and w.cfg.style==1)
selectChoice(m.editor.fields.style,2)
selectChoice(m.editor.fields.titleFont,2)
titleSize:SetValue(9)
click(m.editor.apply)
assert(w.cfg.style==2 and DFUI_MeterDB[1].style==2)
local restored=m:Config(1,DFUI_MeterDB[1])
assert(restored.titleFont==2 and restored.titleSize==9 and actualSize==9)
assert(actualFace==DFUI.env.DFUI_FONT_PATHS["FRIZQT__.TTF"] and heal.cfg.titleSize==defaultTitle)
click(w.fold) assert(w.frame:GetHeight()==32 and not w.frame.bg:IsShown() and w.fold.symbol=="plus") click(w.fold)
log("PASS meter: compact header, font menu, independent title sizes, preview, undo and persistence")
click(w.gear) item(4) assert(w.cfg.pass)
m:Command("") assert(not w.cfg.pass)
m:Command("hide 1") assert(not w.frame:IsShown())
m:Command("show 1") assert(w.frame:IsShown())
click(heal.gear) item(6)
assert(m.windows[2]==threat and m:Add()==heal)
assert(threat.cfg.y~=heal.cfg.y and heal.cfg.mode=="damage")
m:Command("reset") item(2) assert(m.current.id)
m:Command("reset") item(1)
assert(not next(m.current.stats) and not next(m.overall.stats) and not next(m.history))
assert(not w.frame.pool[1]:IsShown())
local bad=m:Config(1,{mode="invalid",gap=-40,bar=500,alpha="bad",titleFont=0,titleSize=80})
assert(bad.titleFont==1 and bad.titleSize==16)
assert(bad.mode=="damage" and bad.gap==0 and bad.bar==40 and bad.alpha==100)
log("PASS meter: history eviction, current/overall, edit, resize, undo, minimize, pass, hide, pool reuse, reset and corrupt settings")

chat("SPELL_SELF_BUFF",format(HEALEDSELFOTHER,"Heal","Cleric",100))
assert(not m.active and not m.current.id)
GetNumRaidMembers=function() return 40 end
GetNumPartyMembers=function() return 0 end
names.raid1="Hero"
for i=2,40 do names["raid"..i]="Member"..i end
names.raidpet2,names.raidpet3="Twin","Twin"
m:OnEvent("RAID_ROSTER_UPDATE")
chat("COMBAT_SELF_HITS",format(COMBATHITSELFOTHER,"Wolf",1))
assert(not m:Owner("Twin"))
for n=1,25 do
    for i=2,40 do
        chat("COMBAT_PARTY_HITS",format(COMBATHITOTHEROTHER,names["raid"..i],"Wolf",i))
    end
    m:Draw(w)
end
local rows,sum=m:Rows(m.current,"damage")
assert(table.getn(rows)==40 and sum==20476 and rows[1].value==1000)
local pool=w.frame.pool
local limit=table.getn(pool)
assert(limit==5 and pool[limit].entry.name=="Hero" and w.frame.scrollbar:IsShown())
fire(w.frame,"OnMouseWheel",-60)
assert(w.offset==35 and pool[1].entry.name=="Member5")
do
    local f=w.frame
    local oldLeft,oldRight,oldTop=f.GetLeft,f.GetRight,f.GetTop
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local left,top=sw-260,140
    f.GetLeft=function() return left end
    f.GetRight=function() return left+f:GetWidth() end
    f.GetTop=function() return top end
    m:Command("edit 1")
    local p=m.editor
    w.cfg.width,w.cfg.height,w.cfg.bar,w.cfg.gap,w.cfg.font=250,130,21,3,11
    m:Preview()
    m:PlaceEditor()
    assert(p:GetHeight()<=525 and p.point[2]==UIParent and p.point[5]-p:GetHeight()>=16)
    assert(p.point[4]+p:GetWidth()<left and p.close.point[4]+p.close:GetWidth()<p:GetWidth() and p.close.point[5]<0)
    assert(p.fields.icons.point[5]==p.fields.colors.point[5] and p.cancel.point[5]==p.apply.point[5])
    assert(pool[1].entry.name=="Aster" and pool[3]:IsShown() and not pool[4]:IsShown() and w.offset==35)
    assert(p.fields.width:GetValue()==250 and p.fields.alpha.valueText:GetText()=="100%")
    left,top=8,sh-10
    fire(p.fields.width,"OnMouseUp","LeftButton")
    assert(p.point[4]>f:GetRight() and p.point[5]<=sh-16)
    fire(p,"OnDragStart","LeftButton")
    fire(p,"OnDragStop","LeftButton")
    local placed=p.point
    left,top=sw-260,140
    click(p.defaults)
    assert(p.point==placed and w.cfg.width==400 and p.fields.width:GetValue()==400)
    click(p.cancel)
    assert(w.offset==35 and pool[1].entry.name=="Member5" and not w.overlay:IsShown())
    f.GetLeft,f.GetRight,f.GetTop=oldLeft,oldRight,oldTop
    log("PASS meter: 250x130 preview, compact editor, corner clearance, manual placement and scroll restoration")
end
fire(pool[1],"OnMouseWheel",60)
assert(w.offset==0 and pool[1].entry.name=="Member40")
assert(table.getn(pool)==limit)
local original=m:Config(1,w.cfg)
local tiny=m:Config(1,{width=1,height=1})
assert(tiny.width==140 and tiny.height==52)
local large=m:Config(1,{width=999,height=999})
assert(large.width==600 and large.height==460)
w.cfg.width,w.cfg.height,w.cfg.bar,w.cfg.gap,w.cfg.font=250,86,32,10,20
w.cfg.titleSize=16
w.cfg.mode="avoid"
m:Draw(w)
checkHeader()
w.cfg.mode=original.mode
for style=1,4 do
    w.cfg.style=style
    m:Draw(w)
    local first=pool[1]
    assert(first:IsShown() and not pool[2]:IsShown())
    assert(first.nameFS:GetWidth()>0 and first.amount:GetWidth()>0)
    assert(first.nameFS:GetWidth()+first.amount:GetWidth()+32<first:GetWidth())
    assert(w.frame.scrollbar.lastMaxOffset==39)
end
do
    w.cfg.width,w.cfg.height=tiny.width,tiny.height
    w.cfg.mode,w.cfg.numbers="damage",3
    local measure=DFUI.MeasureWidth
    DFUI.MeasureWidth=function(value,font,n,flags)
        -- 排行的名字和数字都用界面字体，其数字字宽是字号的 0.7 倍。
        if n and font==DFUI.Typography.face and not strfind(value,"[\128-\255]") then return string.len(value)*n*.7 end
        return measure(value,font,n,flags)
    end
    local active=m.fighting
    m.fighting=true
    for style=1,4 do
        w.cfg.style=style
        m:Draw(w)
        checkHeader()
        assert(w.timer:GetText()=="" and w.title:GetWidth()>=50 and not w.frame.scrollbar:IsShown())
        local first=pool[1]
        assert(first:GetHeight()==20 and first:GetHeight()-first.point[5]<=w.frame:GetHeight())
        assert(first:GetWidth()+first.point[4]+w.grip:GetWidth()<=w.frame:GetWidth())
        assert(first.amount:GetText()=="1000" and strfind(first.tip,"%%"))
        assert(first.nameFS:GetWidth()>0 and first.amount:GetWidth()>0 and not pool[2]:IsShown())
    end
    fire(pool[1],"OnMouseWheel",-1)
    assert(w.offset==1 and pool[1].entry.name=="Member39")
    click(pool[1])
    assert(w.details:IsShown() and w.details:GetWidth()>=200 and w.details:GetHeight()>=86)
    click(pool[1])
    fire(w.frame,"OnMouseWheel",1)
    m.fighting=active
    DFUI.MeasureWidth=measure
end
for k,v in pairs(original) do w.cfg[k]=v end
m:Draw(w)
log("PASS meter: all four styles at minimum size with largest icons, font and padding")
for _,group in ipairs(m.groups) do
    for i=2,table.getn(group) do
        w.cfg.mode=group[i] m:Draw(w)
        assert(w.title.text:GetText()==m.labels[group[i]])
    end
end
m:Command("hide")
for _,win in ipairs(m.windows) do assert(not win.frame:IsShown()) end
m:Command("show")
for _,win in ipairs(m.windows) do assert(win.frame:IsShown()) end
m:Command("edit 1")
local startWidth=w.cfg.width
w.frame.GetTop=function() return 650 end
w.frame.GetLeft=function() return 100 end
GetCursorPosition=function() return 504,390 end
fire(w.grip,"OnMouseDown","LeftButton")
m:Update()
fire(w.grip,"OnMouseUp","LeftButton")
assert(w.cfg.width==404 and w.cfg.height==260 and not m.resizing)
GetCursorPosition=function() return 118,632 end
fire(w.grip,"OnMouseDown","LeftButton")
m:Update()
fire(w.grip,"OnMouseUp","LeftButton")
assert(w.cfg.width==140 and w.cfg.height==52 and w.frame:GetWidth()==140 and w.frame:GetHeight()==52)
assert(m.editor.fields.width.spec[3]==140 and m.editor.fields.height.spec[3]==52)
assert(m.editor.fields.width:GetValue()==140 and m.editor.fields.height:GetValue()==52)
log("PASS meter: 140x52 grip and slider limits, single row, compact values, wheel and details")
click(m.editor.cancel)
assert(w.cfg.width==startWidth)
log("PASS meter: 40-member raid, 976 hits, ambiguous pets, pinned self, scroll, stable rows, all filters and grip")
