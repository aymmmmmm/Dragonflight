-- Lua 5.0.3. Replay a small subset of the Octo patch-A / dev patch-Z formats.
local log=print
local zh=arg[1]=="zhCN"
dofile("tests/native.lua")
if arg[2] then dofile(arg[2])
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
    assert(w.cfg.width==200 and w.cfg.height==104 and w.cfg.x==-96 and w.cfg.y==200-sh)
    assert(w.frame.point[4]==sw-296 and w.frame.point[5]==200-sh)
    for id=1,3 do
        local old={width=326,height=166,x=-22,y=-70-176*(id-1),bar=21,gap=3,font=13,mode="hps"}
        local cfg=m:RestoreConfig(id,old)
        assert(cfg.y==200-sh+112*(id-1) and cfg.width==200 and cfg.height==104 and cfg.mode=="hps")
        assert(cfg.bar==16 and cfg.gap==2 and cfg.font==11)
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
    assert(w.type:GetWidth()==16 and w.type.point[5]==-4 and w.fold.point[5]==-4)
    assert(w.time.point[2]==w.gear and w.gear.point[2]==w.fold and w.gear.point[4]==w.time.point[4])
    local titleRight=w.type.point[4]+w.type:GetWidth()+w.title.point[4]+w.title:GetWidth()
    local scopeLeft=w.frame:GetWidth()+w.fold.point[4]-w.fold:GetWidth()+w.gear.point[4]-w.gear:GetWidth()+w.time.point[4]-w.time:GetWidth()
    assert(scopeLeft-titleRight==4 and w.title:GetWidth()>0)
end
checkHeader()
assert(w.cfg.titleFont==1 and w.cfg.titleSize==11 and w.titleFace==DFUI.tools.GUIFont())
assert(insets[w.frame.scrollbar].botInset>=w.grip:GetHeight())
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
assert(w.frame.pool[1].point[5]==-26 and w.gear.symbol=="gear")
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
m:Draw(threat)
assert(threat.frame.pool[1].entry.name=="Hero")
m:Reply("TWTv4=broken") assert(m.threat.Hero)
m:OnEvent("PLAYER_TARGET_CHANGED") m:Reply(reply)
assert(not next(m.threat))
external=true m:Poll(now+1) assert(sent==1)
m:Reply(reply) assert(m.threat.Hero)
m:Poll(now+3) assert(not next(m.threat))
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
function w.title.text:SetFont(face,n) actualFace,actualSize=face,n end
assert(table.getn(m.editor.fields.titleFont.spec[3])==(zh and 3 or 6))
selectChoice(m.editor.fields.titleFont,3)
titleSize:SetValue(16)
assert(actualFace==DFUI.env.DFUI_FONT_PATHS.BigNoodleTitling and actualSize==16 and w.cfg.font==11)
assert(m.editor.fields.titleSize.valueText:GetText()=="16" and m.editor.fields.font.valueText:GetText()=="11")
checkHeader()
click(m.editor.fields.icons)
click(m.editor.cancel)
assert(w.cfg.width==200 and w.cfg.icons and not m.editing and not w.overlay:IsShown())
assert(w.cfg.titleFont==1 and actualSize==11 and actualFace==DFUI.tools.GUIFont())
m:Command("edit 1")
assert(m.editing==w and w.cfg.style==1)
selectChoice(m.editor.fields.style,2)
selectChoice(m.editor.fields.titleFont,2)
titleSize:SetValue(9)
click(m.editor.apply)
assert(w.cfg.style==2 and DFUI_MeterDB[1].style==2)
local restored=m:Config(1,DFUI_MeterDB[1])
assert(restored.titleFont==2 and restored.titleSize==9 and actualSize==9)
assert(actualFace==DFUI.env.DFUI_FONT_PATHS["FRIZQT__.TTF"] and heal.cfg.titleSize==11)
click(w.fold) assert(w.frame:GetHeight()==24 and w.fold.symbol=="plus") click(w.fold)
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
assert(bad.mode=="damage" and bad.gap==0 and bad.bar==32 and bad.alpha==100)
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
assert(limit==4 and pool[limit].entry.name=="Hero" and w.frame.scrollbar:IsShown())
fire(w.frame,"OnMouseWheel",-60)
assert(w.offset==36 and pool[1].entry.name=="Member4")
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
    assert(pool[1].entry.name=="Aster" and pool[4]:IsShown() and (not pool[5] or not pool[5]:IsShown()) and w.offset==36)
    assert(p.fields.width:GetValue()==250 and p.fields.alpha.valueText:GetText()=="100%")
    left,top=8,sh-10
    fire(p.fields.width,"OnMouseUp","LeftButton")
    assert(p.point[4]>f:GetRight() and p.point[5]<=sh-16)
    fire(p,"OnDragStart","LeftButton")
    fire(p,"OnDragStop","LeftButton")
    local placed=p.point
    left,top=sw-260,140
    click(p.defaults)
    assert(p.point==placed and w.cfg.width==200 and p.fields.width:GetValue()==200)
    click(p.cancel)
    assert(w.offset==36 and pool[1].entry.name=="Member4" and not w.overlay:IsShown())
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
assert(large.width==520 and large.height==460)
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
        if n and font==DFUI.env.DFUI_FONT_PATHS["PT-Sans-Narrow-Bold"] then return string.len(value)*n*.5 end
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
