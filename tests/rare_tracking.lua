-- Run in run_native.py's isolated addon. No real targeting or SavedVariables.
local report=print
DFUI_TEST_TOC=arg[2]
dofile("tests/native.lua")
local R=DFUI.Rares
-- Exercise both 10.1 artwork and the old client's missing-file fallback.
local ready=DFUI.HUDTextureReady
local textured=arg[2]~="Dragonflight-Fix.toc"
DFUI.HUDTextureReady=function(path)
    if string.find(path,"scenarioparts.blp",1,true) then return textured end
    return ready(path)
end
R:Start()
local db=DFUI.tempDB.WorldMap
db.enabled=true
assert(db.rareEnabled and db.rareNormal and db.rareElite and db.rareAuto and db.rareRange==40)
local now,combat,dead,selected,hover,range,slot=100,false,false,nil,nil,39,"id1"
local sounds,requests={},{}
local class="rare"
local name="巴加洛什"
local function id(u)
    if u=="target" then return selected end
    if u=="mouseover" then return hover end
    if u=="slot" then return slot end
    return u
end
function GetTime() return now end
function time() return 5000+now end
function UnitExists(u) return id(u)~=nil,id(u) end
function UnitName(u) return id(u)=="other" and "Other" or name end
function UnitClass() return "","" end
function UnitLevel() return 37 end
function UnitIsVisible() return true end
function UnitClassification(u) if id(u)=="other" then return "normal" end return class end
function UnitIsPlayer() return false end
function UnitIsDead() return dead end
function UnitIsDeadOrGhost() return false end
function UnitCanAttack() return true end
function UnitAffectingCombat() return combat end
function UnitIsUnit(a,b) return id(a)==id(b) end
function SpellIsTargeting() return false end
function MouseIsOver() return false end
SUPERWOW_VERSION="fixture"
function UnitPosition(u)
    if not range then return end
    if u=="player" then return 10,20,0 end
    return 10+range,20,0
end
UnitXP=nil
CheckInteractDistance=nil
CastingBarFrame=nil
function PlaySound(s) table.insert(sounds,s) end
function TargetUnit(u)
    table.insert(requests,id(u))
    selected=id(u)
end
function TargetByName() error("unsafe name selection") end
function AttackTarget() error("must never attack") end
local function fire(f,k,a)
    this,arg1=f,a
    assert(f:GetScript(k),k)()
end
local function signal(e,u)
    event=e
    fire(R.driver,"OnEvent",u)
end
local function tick(n)
    now=now+(n or .2)
    if R.driver:GetScript("OnUpdate") then fire(R.driver,"OnUpdate",.2) end
end
local function fresh()
    R:Reset()
    R.last={}
    combat,dead,selected,hover,range,slot=false,false,nil,nil,39,"id1"
    class,name="rare","巴加洛什"
    signal("PLAYER_ENTERING_WORLD")
end
local function plate()
    local d={serial=1,parent=CreateFrame(),label=CreateFrame(),health=CreateFrame(),guid=slot,token="slot"}
    function d.parent:GetName(n) assert(n==1) return "slot" end
    function d.health:GetValue() return 99 end
    d.label:SetText(name)
    return d
end
local function discover()
    local d=plate()
    assert(R:Observe(slot,d))
    assert(d.rareIcon:IsShown() and R.notice:IsShown())
    return d
end
DFUI_CharacterDB={}
fresh()
local d=discover()
assert(sounds[1]=="RaidWarning" and R.current.id==62639)
assert(R.notice:GetWidth()==311 and R.notice:GetHeight()==78)
assert((not R.notice.bg)==textured)
assert(not R.notice.more:IsShown())
tick(.8)
fire(R.notice,"OnUpdate",.8)
assert(R.notice:IsShown() and not R.notice.glow:IsShown() and not R.notice:GetScript("OnUpdate"))
hover="id1"
signal("UPDATE_MOUSEOVER_UNIT")
assert(table.getn(sounds)==1)
tick()
assert(selected=="id1" and table.getn(requests)==1)
signal("PLAYER_TARGET_CHANGED")
assert(table.getn(sounds)==1 and R.notice.choose.dfDisabled)
tick(120)
assert(R.notice:IsShown() and R.notice.state=="已选中" and not R.notice.choose:IsShown())
dead=true
signal("UNIT_HEALTH","target")
assert(not d.rareIcon:IsShown() and not next(R.active))
assert(R.notice:IsShown() and R.notice.state=="确认死亡" and R.notice.choose.dfDisabled)
assert(R.notice.status:IsShown() and R.notice.status:GetText()==DFUI.L("确认死亡"))
assert(not R.driver:GetScript("OnUpdate"))
local row
for _,a in ipairs(R.spawns.GrimReaches) do if a[1]==62639 then row=a end end
assert(DFUI_CharacterDB.rareDeaths[62639]==time())
assert(string.find(R:Status(row,time()),"14:00:00",1,true))
assert(R:Status(row,time()+50400)==DFUI.L("等待确认"))
fresh()
selected="other"
class,name="rareelite","Emastrasz"
combat=true
signal("PLAYER_REGEN_DISABLED")
d=discover()
assert(sounds[2]=="LevelUp" and R.current.id==62641)
tick()
assert(selected=="other" and table.getn(requests)==1)
local button=R.notice.choose
fire(button,"OnMouseDown","LeftButton")
fire(button,"OnClick","LeftButton")
assert(selected=="id1" and table.getn(requests)==2)
fresh()
selected="other"
d=discover()
tick()
assert(selected=="other")
fire(button,"OnMouseDown","LeftButton")
slot="id2"
fire(button,"OnClick","LeftButton")
assert(selected=="other" and table.getn(requests)==2)
tick()
assert(button.dfDisabled and not d.rareIcon:IsShown())
fresh()
range=41
d=discover()
tick()
assert(not selected)
range=40
tick()
assert(selected=="id1")
selected=nil
tick()
assert(not selected,"cleared target must not be reacquired")
fresh()
discover()
signal("PLAYER_REGEN_DISABLED")
tick()
signal("PLAYER_REGEN_ENABLED")
tick()
assert(not selected,"combat must cancel deferred selection")
fresh()
local position=UnitPosition
d=discover()
UnitPosition=function(u)
    if u~="player" then selected="other" end
    return position(u)
end
tick()
assert(selected=="other","target changed during range query")
UnitPosition=position
fresh()
db.rareAuto=false
d=discover()
tick()
assert(not selected and not button.dfDisabled)
db.rareAuto=true
fresh()
range=nil
discover()
tick(300)
assert(not selected and R.notice:IsShown() and button:IsShown() and not button.dfDisabled)
local function click(b)
    fire(b,"OnMouseDown","LeftButton")
    fire(b,"OnClick","LeftButton")
end
click(R.notice.close)
assert(not R.current and not R.notice:IsShown() and not R.notice:GetScript("OnUpdate"))
range=10
tick()
assert(not selected,"closed notice must cancel deferred selection")
for _,e in ipairs({"SPELLCAST_START","SPELLCAST_CHANNEL_START"}) do
    fresh()
    signal(e)
    discover()
    tick()
    assert(not selected)
end
fresh()
hover="id1"
dead=true
signal("UPDATE_MOUSEOVER_UNIT")
assert(not next(R.active))
dead=false
class="elite"
signal("UPDATE_MOUSEOVER_UNIT")
assert(not next(R.active))
class="rare"
db.rareSound=false
local before=table.getn(sounds)
signal("UPDATE_MOUSEOVER_UNIT")
tick()
assert(selected=="id1" and table.getn(sounds)==before)
fresh()
combat=true
discover()
tick()
assert(not selected)
fresh()
discover()
selected="other"
tick()
assert(selected=="other")
-- Range boundaries, alert controls and two overlapping encounters.
for _,limit in ipairs({20,30,40}) do
    fresh()
    db.rareRange=limit
    range=limit+.1
    discover()
    tick()
    assert(not selected)
    range=limit
    tick()
    assert(selected=="id1")
end
fresh()
db.rareSound=true
combat=true
local count=table.getn(sounds)
d=discover()
assert(R.notice.glow:IsShown() and table.getn(sounds)==count+1)
fire(button,"OnMouseDown","LeftButton")
fire(R.notice.close,"OnMouseDown","LeftButton")
local first=R.current
slot="id2"
db.rareFlash=false
discover()
assert(not R.notice.glow:IsShown() and not R.notice:GetScript("OnUpdate"))
fire(button,"OnClick","LeftButton")
assert(not selected,"alert changed between mouse down and click")
fire(R.notice.close,"OnClick","LeftButton")
assert(table.getn(R.notices)==2 and R.current~=first and R.notice.more:IsShown())
local second=R.current
local soundsBefore=table.getn(sounds)
click(R.notice.more)
assert(R.current==first and table.getn(R.notices)==2)
click(R.notice.more)
assert(R.current==second and table.getn(sounds)==soundsBefore)
click(R.notice.close)
assert(R.current==first and R.notice:IsShown() and not R.notice.more:IsShown())
tick()
assert(not selected and R.notice.state=="目标离开" and button.dfDisabled)
click(R.notice.close)
assert(not R.current and not R.notice:IsShown() and table.getn(R.notices)==0)
R:Release(d)
tick()
assert(not DFUI_CharacterDB.rareDeaths[62639],"released plate is not a death")
fresh()
db.rareFlash=true
combat=true
d=discover()
assert(R.notice.glow:IsShown())
count=table.getn(sounds)
R:Release(d)
tick(2)
assert(not next(R.active))
assert(R.notice:IsShown() and button.dfDisabled and not R.driver:GetScript("OnUpdate"))
d=plate()
assert(R:Observe(slot,d))
assert(R.current==d.rareRecord and not button.dfDisabled and table.getn(R.notices)==1)
assert(table.getn(sounds)==count,"duplicate on rediscovery")
R:Release(d)
tick(db.rareRepeat)
d=discover()
assert(table.getn(sounds)==count+1)
dead=true
local deathTime=time()
R:Release(d)
tick()
assert(DFUI_CharacterDB.rareDeaths[62639]==deathTime)
dead=false
tick(2)
d=discover()
assert(not DFUI_CharacterDB.rareDeaths[62639],"live sighting must clear old estimate")

-- A world transition invalidates the binding, not the outstanding acknowledgement.
signal("PLAYER_LEAVING_WORLD")
signal("PLAYER_ENTERING_WORLD")
tick(7200)
assert(R.notice:IsShown() and R.notice.state=="目标离开" and button.dfDisabled)
assert(not R.driver:GetScript("OnUpdate") and not R.notice:GetScript("OnUpdate"))
click(R.notice.close)
assert(not R.current and not R.notice:IsShown())
fresh()
d=discover()
click(R.notice.close)
dead=true
signal("UNIT_HEALTH","id1")
assert(DFUI_CharacterDB.rareDeaths[62639]==time() and not R.notice:IsShown())
hover="id1"
signal("UPDATE_MOUSEOVER_UNIT")
assert(not R.notice:IsShown(),"a witnessed death is not a new corpse sighting")

-- A reused plate is not death evidence. A verified death of the original GUID is.
fresh()
combat=true
d=discover()
slot="id2"
dead=true
signal("UNIT_HEALTH","id1")
assert(R.notice.state=="确认死亡" and DFUI_CharacterDB.rareDeaths[62639]==time())
assert(not d.rareRecord and not next(R.active) and not R.driver:GetScript("OnUpdate"))
-- A corpse can be visible even when it is no longer attackable.
fresh()
dead=true
hover="id1"
local attack,visible,player=UnitCanAttack,UnitIsVisible,UnitIsPlayer
UnitCanAttack=function() return false end
local deathStamp=DFUI_CharacterDB.rareDeaths[62639]
local nSound,nTarget=table.getn(sounds),table.getn(requests)
signal("UPDATE_MOUSEOVER_UNIT")
assert(R.notice:IsShown() and R.notice.state=="已死亡" and R.notice.glow:IsShown())
assert(R.notice.fullStatus==DFUI.L("已死亡") and not button:IsShown() and button.dfDisabled)
assert(not next(R.active) and not R.driver:GetScript("OnUpdate"))
assert(sounds[nSound+1]=="RaidWarning" and DFUI_CharacterDB.rareDeaths[62639]==deathStamp)
selected=hover
signal("PLAYER_TARGET_CHANGED")
tick(120)
assert(R.notice:IsShown() and table.getn(R.notices)==1)
click(R.notice.close)
signal("PLAYER_ENTERING_WORLD")
signal("UPDATE_MOUSEOVER_UNIT")
assert(not R.notice:IsShown() and table.getn(sounds)==nSound+1 and table.getn(requests)==nTarget)
UnitCanAttack=attack
dead=false
signal("PLAYER_TARGET_CHANGED")
assert(R.notice:IsShown() and R.notice.state=="已选中" and not DFUI_CharacterDB.rareDeaths[62639])
fresh()
dead,combat,selected=true,true,"id1"
class,name="rareelite","Emastrasz"
db.rareElite=false
signal("PLAYER_TARGET_CHANGED")
db.rareElite=true
UnitIsVisible=function() return false end
signal("PLAYER_TARGET_CHANGED")
UnitIsVisible=visible
UnitIsPlayer=function() return true end
signal("PLAYER_TARGET_CHANGED")
UnitIsPlayer=player
assert(not R.notice:IsShown())
db.rareFlash,db.rareSound=false,false
signal("PLAYER_TARGET_CHANGED")
assert(R.current.elite and R.notice.state=="已死亡" and not R.notice.glow:IsShown())
assert(table.getn(sounds)==nSound+2 and not DFUI_CharacterDB.rareDeaths[62641])
db.rareFlash,db.rareSound=true,true
-- Rare tracking owns enabled rare ranks only. The safety warning still covers elites.
fresh()
local assist=DFUI.Assist
local warn=assist.modules.safeElite.events.PLAYER_TARGET_CHANGED
local oldAlert,hits=assist.Alert,0
assist.Alert=function() hits=hits+1 end
selected="id1"
-- Badlands: a selected dead rare can still return UnitCanAttack on this client.
name,dead="作战傀儡",true
local level=UnitLevel
UnitLevel=function() return 36 end
signal("PLAYER_TARGET_CHANGED")
warn()
assert(hits==0 and R.notice:IsShown() and R.notice.state=="已死亡")
assert(R.current.id==2751 and R.current.level==36 and not DFUI_CharacterDB.rareDeaths[2751])
assert(not button:IsShown() and not R.driver:GetScript("OnUpdate"))
UnitLevel=level
dead=false
for _,rank in ipairs({"rare","rareelite"}) do
    class=rank
    warn()
    assert(hits==0,"double elite warning")
end
class="elite"
warn()
assert(hits==1)
tick(11)
class="rareelite"
db.rareElite=false
warn()
assert(hits==2 and not R:Observe("target"))
db.rareElite=true
tick(11)
db.rareEnabled=false
warn()
assert(hits==3 and not R:Observe("target"))
db.rareEnabled=true
assist.Alert=oldAlert
fresh()
hover="id1"
function UnitExists(u) return id(u)~=nil end
UnitGUID=nil
signal("UPDATE_MOUSEOVER_UNIT")
tick()
assert(R.current and not selected and button.dfDisabled)
assert(R.notice.state=="请点击姓名板" and not button:IsShown() and R.notice:IsShown())
-- On stock clients a brief hover must not displace an already tracked target.
fresh()
selected="id1"
signal("PLAYER_TARGET_CHANGED")
hover=selected
signal("UPDATE_MOUSEOVER_UNIT")
hover=nil
signal("UPDATE_MOUSEOVER_UNIT")
assert(next(R.active),"lost stock target on mouseout")
dead=true
signal("UNIT_HEALTH","target")
assert(DFUI_CharacterDB.rareDeaths[62639]==time(),"lost stock target death")
fresh()
hover="id1"
dead=true
signal("UPDATE_MOUSEOVER_UNIT")
assert(R.notice:IsShown() and R.notice.state=="已死亡" and not next(R.active))
click(R.notice.close)
selected=hover
signal("PLAYER_TARGET_CHANGED")
assert(not R.notice:IsShown(),"stock target repeated the mouseover alert")
R:Reset()
assert(not R.driver:GetScript("OnUpdate") and not R.notice:IsShown() and not next(R.notices))
report("PASS rares: persistent notices, closing, cycling, combat, 40 yd, duplicates, casts, death, stale plates and no GUID",GetLocale())
