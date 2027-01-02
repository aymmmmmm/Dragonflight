-- Lua 5.0.3. Load the actual TOC, module, callbacks, bindings and UI scripts.
local log=print
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a") f:close()
local cut=assert(string.find(src,"local N=DFUI.Tweaks",1,true))
assert(loadstring(string.sub(src,1,cut-1)))()
DFUI:InitTempDB()
local D,R=DFUI.Dispel,DFUI.Raid
local db=DFUI.tempDB.Dispel
for _,key in ipairs({"Dispel","Raid"}) do
    for k,v in pairs(DFUI.defaults[key]) do DFUI.tempDB[key][k]=v[1] end
end
function DFUI:ReportError(where,msg) error(tostring(where).." "..tostring(msg)) end
function DFUI.Tweaks:Login(fn) fn() end
local old=CreateFrame
local width,height,uiScale=1366,768,1
function CreateFrame(kind,name,parent)
    local b=old(kind,name)
    b.parent=parent
    function b:SetParent(p) self.parent=p end
    function b:SetFrameLevel(v) self.level=v end
    function b:GetFrameLevel() return self.level or 1 end
    function b:SetWidth(w) self.w=w end
    function b:GetWidth() return self.w or 1 end
    function b:SetHeight(h) self.h=h end
    function b:GetHeight() return self.h or 1 end
    function b:GetAlpha() return 1 end
    function b:Show() self.hidden=nil end
    function b:Hide() self.hidden=true end
    function b:IsShown() return not self.hidden end
    function b:IsVisible() return not self.hidden and (not self.parent or self.parent:IsVisible()) end
    function b:SetPoint(...) self.point=arg end
    function b:SetTexture(t) self.texture=t end
    function b:SetBackdropBorderColor(...) self.edge=arg end
    function b:SetScale(s) self.zoom=s end
    function b:GetEffectiveScale() return (self.zoom or 1)*uiScale end
    function b:GetRight() return 560 end
    function b:GetLeft() return 420 end
    function b:GetTop() return 510 end
    return b
end
UIParent=CreateFrame()
function UIParent:GetRight() return width/uiScale end
function UIParent:GetLeft() return 0 end
function UIParent:GetTop() return height/uiScale end
PlayerFrame=CreateFrame()
TargetFrame=CreateFrame()
GameTooltip=CreateFrame()
function GameTooltip:SetOwner(b) self.owner=b end
function GameTooltip:IsOwned(b) return self.owner==b end
for i=1,4 do CreateFrame("Button","PartyMemberFrame"..i) end
local unit={}
local function person(n,hp,hostile)
    return {name=n,guid="id-"..n,health=hp or 80,hostile=hostile,list={}}
end
local me,friend,enemy=person("Hero"),person("Traveller"),person("Wolf",100,true)
unit.player=me
local class,party,raid,zone="PALADIN",0,0,"Forest"
local spells,names={},{}
for id,words in pairs(D.names) do
    names[id]=words[1]
    table.insert(spells,words[1])
end
names[122]="Frost Nova"
names[26180]="Wyvern Sting"
names[10001]="Pain"
names[10002]="Venom"
names[10003]="Curse"
names[10004]="Disease"
names[19386]="Wyvern Sting"
names[28169]="Injection"
function SpellInfo(id) return names[id] end
function UnitClass() return class,class end
function UnitExists(u) if unit[u] then return true,unit[u].guid end end
function UnitName(u) return unit[u] and unit[u].name end
function UnitIsUnit(a,b) return unit[a] and unit[a]==unit[b] end
function UnitHealth(u) return unit[u].health end
function UnitHealthMax() return 100 end
function UnitCanAssist(x,u) return unit[u] and not unit[u].hostile end
function UnitCanAttack(x,u) return unit[u] and unit[u].hostile end
function UnitIsConnected(u) return not unit[u].offline end
function UnitIsPlayer(u) return not unit[u].hostile end
function UnitIsDeadOrGhost(u) return unit[u].dead end
function UnitIsCharmed(u) return unit[u].charmed end
function UnitIsVisible(u) return not unit[u].invisible end
function UnitAffectingCombat(u) return unit[u].fighting end
function UnitPosition(u) if unit[u].x then return unit[u].x,0,0 end end
function CheckInteractDistance() return false end
function GetRealZoneText() return zone end
function GetNumRaidMembers() return raid end
function GetNumPartyMembers() return party end
function GetRaidRosterInfo(i) return UnitName("raid"..i),0,math.ceil(i/5) end
BOOKTYPE_SPELL,BOOKTYPE_PET="spell","pet"
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "All",nil,0,table.getn(spells) end
function GetSpellName(i,book)
    if book=="pet" then
        if i==1 then return names[19505],"Rank 2" end
        return
    end
    return spells[i],"Rank 1"
end
function GetSpellTexture(i,book) return "icon"..i end
local binding
function GetBindingKey(k) assert(k=="DFUI_DISPEL") return binding end
local magic={10001,"Magic"}
local frost={122,"Magic"}
local poison={10002,"Poison"}
local curse={10003,"Curse"}
local sting={26180,"Poison"}
local hunter={19386,"Poison"}
local disease={10004,"Disease"}
local injection={28169,"Disease"}
function UnitDebuff(u,i)
    local a=unit[u].list[i]
    if a then return "effect"..a[1],1,a[2],a[1] end
end
local blockCursor,item,calls,last,previous
calls=0
function SpellIsTargeting() return blockCursor end
function CursorHasItem() return item end
function SetMouseoverUnit() end
SUPERWOW_VERSION="fixture"
function CastSpellByName(spell,u)
    assert(R.boundCast and R.boundCast.unit==u)
    assert(spell==names[4987].."(Rank 1)")
    calls=calls+1 last=unit[u]
end
function TargetUnit(u) previous=unit.target unit.target=unit[u] end
function TargetLastTarget() unit.target=previous end
function ClearTarget() unit.target=nil end
function CastSpell(slot,book)
    assert(GetSpellName(slot,book)==names[4987] or book==BOOKTYPE_PET)
    calls=calls+1 last=unit.target
end
local function fire(b,k,x)
    this,arg1=b,x
    local fn=assert(b:GetScript(k),k)
    fn()
end
local function ev(e,u)
    event=e
    assert(D.driver[e],e)
    fire(D.driver,"OnEvent",u)
end
local function down(b) fire(b,"OnMouseDown","LeftButton") end
local function up(b) fire(b,"OnMouseUp","LeftButton") fire(b,"OnClick","LeftButton") end
local function click(b) down(b) up(b) end
local function expect(p) assert(D.first and unit[D.first.unit]==p,"expected "..p.name) end
local function none() assert(not D.first and not D.rows[1]) end
local function aim(p)
    unit.target=p
    ev("PLAYER_TARGET_CHANGED")
end
local function quick(p)
    local n,t=calls,unit.target
    D:CastNext()
    assert(unit.target==t)
    if p then assert(last==p and calls==n+1,"expected "..p.name.." previous "..n.." got "..(last and last.name or "-").." "..calls.." first "..(D.first and D.first.name or "-")) else assert(calls==n) end
end
DFUI_CharacterDB={raidClicks={ctrl="preserve"}}
setfenv(DFUI.modules.Dispel.func,DFUI:GetEnv())
DFUI.modules.Dispel.func()
assert(SLASH_DFUIDISPEL1=="/dfdispel" and type(SlashCmdList.DFUIDISPEL)=="function")
none()
me.list={poison}
ev("PLAYER_AURAS_CHANGED")
expect(me)
local self=D.buttons.player
-- Durations must come from the inspected aura, never another slot or a guessed timer.
GetPlayerBuff=function(i,filter) assert(filter=="HARMFUL") return i==0 and 2 or -1 end
GetPlayerBuffTexture=function(slot) return "effect10002" end
GetPlayerBuffTimeLeft=function(slot) assert(slot==2) return 8 end
ev("PLAYER_AURAS_CHANGED")
assert(self.row.aura.ends==GetTime()+8)
GetPlayerBuff,GetPlayerBuffTexture,GetPlayerBuffTimeLeft=nil,nil,nil
me.list={}
for i=1,16 do me.list[i]=magic end
me.list[17]=sting
ev("PLAYER_AURAS_CHANGED")
assert(self.row.reason=="禁止驱散")
quick()
me.list={poison}
ev("PLAYER_AURAS_CHANGED")
down(self)
me.list={poison,sting}
ev("PLAYER_AURAS_CHANGED")
me.list={poison}
ev("PLAYER_AURAS_CHANGED")
local attempts=calls
up(self)
assert(calls==attempts)
PlayerFrame:Hide()
D:Refresh(false)
assert(not self.row and D.queue.lines[1].row.unit=="player")
PlayerFrame:Show()
D:Refresh(false)
assert(self.row and not D.queue:IsShown())
assert(self.point[4]==237 and self.point[5]==-23 and self.w==32 and self.icon.texture==D.first.ability.icon)
quick(me)
aim(enemy)
quick(me)
aim(friend)
friend.list={frost}
ev("UNIT_AURA","target")
expect(friend)
assert(D.buttons.target.point[3]=="TOPRIGHT")
binding="F"
ev("UPDATE_BINDINGS")
assert(D.buttons.target.key.text=="F" and D.buttons.target.info.text==names[4987])
quick(friend)
click(self)
assert(last==me and unit.target==friend)
local n=calls
down(D.buttons.target)
aim(enemy)
up(D.buttons.target)
assert(calls==n and not D.buttons.target:IsShown())
me.list={curse}
ev("UNIT_AURA","player")
assert(not D.first and self.row.reason=="无法驱散")
click(self)
assert(calls==n)
me.list={magic}
ev("PLAYER_AURAS_CHANGED")
blockCursor=true quick() blockCursor=nil
item=true quick() item=nil
ev("PLAYER_DEAD") none()
ev("PLAYER_ALIVE") expect(me)
me.list={}
ev("UNIT_AURA","player")
none()
assert(not self:IsShown())
log("PASS: solo, friendly, enemy, binding, cursor, death and stale input")
party=4
for i=1,4 do unit["party"..i]=person("Member"..i,50) end
local a,b,c,d=unit.party1,unit.party2,unit.party3,unit.party4
a.list,b.list,c.list,d.list={magic},{frost},{poison},{disease}
me.x,c.x=0,41
a.health,b.health=10,88
ev("PARTY_MEMBERS_CHANGED")
expect(b)
assert(D.byUnit.party3.reason=="超出距离" and D.byUnit.party1.unknown)
assert(D.buttons.party1.point[4]==128 and D.buttons.party1.w==28)
aim(a)
click(D.buttons.party4)
assert(last==d and unit.target==a)
c.x=40
fire(D.driver,"OnUpdate")
assert(not D.byUnit.party3.reason)
b.dead=true
ev("UNIT_FLAGS","party2")
assert(not D.byUnit.party2)
expect(a)
b.dead=nil b.list={}
ev("UNIT_HEALTH","party2")
assert(not D.byUnit.party2)
a.offline=true c.charmed=true
ev("UNIT_FLAGS","party1")
expect(d)
assert(not D.byUnit.party3)
a.offline=nil c.charmed=nil
c.health=5
ev("UNIT_HEALTH","party3")
expect(c)
c.health=10
ev("UNIT_HEALTH","party3")
expect(a)
n=calls
down(D.buttons.party1)
a.guid="replacement"
ev("UNIT_AURA","party1")
up(D.buttons.party1)
assert(calls==n)
down(D.buttons.party1)
a.list={}
up(D.buttons.party1)
assert(calls==n)
expect(c)
C_UnitAuras={UnitAura=function(u,i,filter)
    assert(filter=="HARMFUL")
    if u=="party3" and i==1 then return "Venom","effect10002",2,"Poison",9,GetTime()+7 end
end}
C_Spell={IsSpellInRange=function(sp,u) if u=="party3" then return 0 end end}
ev("UNIT_AURA","party3")
assert(D.byUnit.party3.aura.ends==GetTime()+7 and D.byUnit.party3.reason=="超出距离")
C_Spell,C_UnitAuras=nil,nil
ev("UNIT_AURA","party3")
local prepare=DFUI_Libs.libdebuff.prepareUnitCast
DFUI_Libs.libdebuff.prepareUnitCast=function() c.guid="changed-on-prepare" end
quick()
DFUI_Libs.libdebuff.prepareUnitCast=prepare
assert(calls==n)
d.list={magic,sting}
ev("UNIT_AURA","party4")
assert(D.byUnit.party4.reason=="禁止驱散")
click(D.buttons.party4) assert(calls==n)
d.list={magic,hunter}
ev("UNIT_AURA","party4")
assert(not D.byUnit.party4.reason)
d.list={injection,poison}
ev("UNIT_AURA","party4")
assert(D.byUnit.party4.reason=="禁止驱散")
d.list={magic}
ev("UNIT_AURA","party4")
assert(not D.byUnit.party4.reason)
log("PASS: 5 players, sorting, range, death, roster, observer race and cross-school protection")

local boss=person("Princess Huhuran",100,true)
zone="Ahn'Qiraj"
boss.fighting,me.fighting=true,true
aim(boss)
SlashCmdList.DFUIDISPEL("block 10002")
assert(D.byUnit.party3.reason=="禁止驱散")
SlashCmdList.DFUIDISPEL("first 10001")
expect(d)
SlashCmdList.DFUIDISPEL("clear 10002")
SlashCmdList.DFUIDISPEL("clear 10001")
expect(c)
local baseDebuff=UnitDebuff
local scan=DFUI_Libs.libtipscan.GetScanner
function DFUI_Libs.libtipscan:GetScanner(key)
    assert(key=="Dispel")
    return {SetUnitDebuff=function(t,u,i) t.value=names[unit[u].list[i][1]] end,
        GetLine=function(t) return t.value end}
end
function UnitDebuff(u,i)
    local tex,count,kind=baseDebuff(u,i)
    return tex,count,kind
end
d.list={magic,sting}
ev("UNIT_AURA","party4")
assert(D.byUnit.party4.reason=="禁止驱散")
zone="Forest"
ev("ZONE_CHANGED_NEW_AREA")
assert(not D.byUnit.party4.reason)
UnitDebuff=baseDebuff
DFUI_Libs.libtipscan.GetScanner=scan
SUPERWOW_VERSION=nil
ev("PLAYER_ENTERING_WORLD")
aim(enemy)
d.list={magic}
ev("UNIT_AURA","party4")
quick(c)
aim(nil)
quick(c)
C_Spell={CastAtUnit=function(name,u) assert(name==names[4987]) calls=calls+1 last=unit[u] end}
quick(c)
C_Spell=nil
SUPERWOW_VERSION="fixture"
log("PASS: scoped rules, non-ID fallback, stock target restoration and optional CastAtUnit")
party,raid=0,40
R.units,R.active,R.root={},true,CreateFrame()
for i=1,40 do
    local token="raid"..i
    local p=person("Raider"..i,i+20)
    p.list={poison}
    if i==40 then p=me p.list={magic} end
    unit[token]=p
    local cell=CreateFrame("Button",nil,R.root)
    cell.unit,cell.member,cell.guid=token,p.name,p.guid
    R.units[token]=cell
end
unit.raid7.list={frost}
unit.raid12.list={magic,sting}
unit.raid15.x=60
aim(unit.raid23)
ev("RAID_ROSTER_UPDATE")
local q=D.queue
expect(unit.raid7)
assert(D.mode=="raid" and D.pages==8 and D.page==1 and table.getn(D.rows)==40)
assert(q.title.text==string.format(DFUI.L("可驱散 %d 人"),38))
assert(q.lines[1].row.group==2 and D.marks[1].anchor==R.units.raid7)
assert(not D.buttons.party1:IsShown() and not self:IsShown())
local line=q.lines[2]
fire(line,"OnEnter")
assert(D.marks[2].anchor==R.units[line.row.unit] and D.marks[2]:IsShown())
fire(line,"OnLeave")
assert(not D.marks[2]:IsShown())
R.hover=R.units[line.row.unit] R.dispelLink()
assert(line.edge[2]==.96)
R.hover=nil R.dispelLink()
assert(line.edge[2]~=.96)
local selected=unit[line.row.unit]
click(line)
assert(last==selected and unit.target==unit.raid23)
n=calls
down(line)
fire(line,"OnMouseWheel",-1)
up(line)
assert(D.page==2 and calls==n)
fire(q,"OnMouseWheel",1)
down(line)
unit.raid1.health=100
ev("UNIT_HEALTH","raid1")
up(line)
assert(calls==n)
down(q.lines[1])
ev("RAID_ROSTER_UPDATE")
up(q.lines[1])
assert(calls==n)
for i=1,9 do fire(q,"OnMouseWheel",-1) end
assert(D.page==8 and q.lines[5].row.reason=="禁止驱散" and q.lines[4].row.reason=="超出距离")
click(q.lines[5]) assert(calls==n)
quick(unit.raid7)
R.units.raid7.member="changed"
R.dispelLink()
assert(not D.marks[1]:IsShown())
R.units.raid7.member=unit.raid7.name
fire(q.head,"OnDragStart")
fire(q.head,"OnDragStop")
assert(DFUI_CharacterDB.dispelPos.ox==420)
D:Refresh(false)
assert(q.point[2]==UIParent)
SlashCmdList.DFUIDISPEL("reset")
assert(not DFUI_CharacterDB.dispelPos and q.point[2]==R.root)
db.raid=false
DFUI.callbacks.Dispel_raid_changed[1]()
none()
assert(not q:IsShown())
db.raid=true
D:Refresh(true)
R.preview=true
D:Refresh(false)
none()
R.preview=nil
D:Refresh(true)
expect(unit.raid7)
log("PASS: 40 players, 8 pages, grid links, identity, reordering, locks, dragging, settings and preview")
local cases=0
for _,wh in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    width,height=wh[1],wh[2]
    for font=7,15 do
        DFUI.tempDB["GUI-Dragonflight"].guiFontScale=font/10
        for _,ui in ipairs({1,.83}) do
            uiScale=ui
            for _,z in ipairs({.7,1,1.5}) do
                db.scale=z
                D:Refresh(false)
                assert(q.zoom==z and q.point[2]==R.root and q.point[3]=="TOPRIGHT")
                assert((q.w+q.point[4])*q:GetEffectiveScale()+R.root:GetRight()*ui<=width)
                assert(q.h*q:GetEffectiveScale()<height and q.h==227 and q.w==242)
                for i,v in ipairs(q.lines) do
                    assert(v.point[4]+v.w<=q.w and -v.point[5]+v.h<=q.h)
                    assert(v.info.w+v.info.point[4]<=v.w and v.title.w+v.title.point[4]<=v.group.point[4])
                    assert(v.group.w+v.group.point[4]<=v.w and v.detail.w+v.detail.point[4]<=v.info.point[4])
                end
                cases=cases+1
            end
        end
    end
end
assert(cases==216)
log("PASS: queue geometry cases (mock edges, no rasterization)",cases)
for i=1,40 do unit["raid"..i].list={} end
ev("PLAYER_AURAS_CHANGED")
D:Refresh(true)
none()
assert(not q:IsShown() and not D.marks[1]:IsShown() and not D.marks[2]:IsShown())
raid=0
R.active=nil
aim(nil)
ev("RAID_ROSTER_UPDATE")
assert(D.mode=="solo")
me.list={poison}
ev("UNIT_AURA","player")
expect(me)
ev("PLAYER_LEAVING_WORLD") none()
ev("PLAYER_ENTERING_WORLD") expect(me)
db.solo=false D:Refresh(true) none()
db.solo=true
unit.pet=person("Felhunter")
for k,sp in pairs(D.spells) do
    class=k
    ev("SPELLS_CHANGED")
    for _,spec in ipairs(sp) do
        for i=2,table.getn(spec) do assert(D.cures[spec[i]],class..spec[i]) end
    end
end
class="WARLOCK"
me.list={magic}
ev("SPELLS_CHANGED")
quick(me)
unit.pet.dead=true
ev("UNIT_FLAGS","pet")
none()
class="WARRIOR"
ev("SPELLS_CHANGED")
none()
assert(DFUI_CharacterDB.raidClicks.ctrl=="preserve")
log("PASS: mode changes, empty state, player life, pet and class books",GetLocale(),DFUI_TEST_TOC)
