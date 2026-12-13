-- Offline Lua 5.0 fixture. Run from the addon root with zhCN or enUS.
local locale=(arg and arg[1]) or "zhCN"
local cn=locale=="zhCN"
local moon,kidney=cn and "月火术" or "Moonfire",cn and "肾击" or "Kidney Shot"
local events,clock,active={},20,{}
local function noop() end
local frame={}
function frame:RegisterEvent(e)
    if e=="UNIT_CASTEVENT" and rejectEvent then error("unsupported event") end
    events[e]=events[e] or {}
    table.insert(events[e],self)
end
function frame:SetScript(k,f) self[k]=f end
function frame:Show() self.visible=true end
function frame:Hide() self.visible=false end
function frame:SetValue(v) self.value=v end
function frame:GetValue() return self.value end
function frame:GetMinMaxValues() return 0,self.maximum end
function frame:GetHeight() return 8 end
function frame:SetPoint(a,b,c,x,y) self.point,self.rel,self.to,self.x,self.y=a,b,c,x,y end
function frame:SetStatusBarColor(r,g,b) self.rgb={r,g,b} end
function frame:GetFrameLevel() return 3 end
function frame:SetText(v) self.text=v end
function frame:SetFont(path,size,style) self.font,self.fontSize,self.fontStyle=path,size,style end
function frame:SetTexture(v) self.texture=v end
function frame:CreateTexture() return CreateFrame() end
function frame:CreateFontString() return CreateFrame() end
function CreateFrame()
    return setmetatable({},{__index=function(t,k)
        if frame[k] then return frame[k] end
        if string.find(k,"^Set") or k=="ClearAllPoints" then return noop end
    end})
end
local function fire(e,a,b,c,d,f,h)
    event,arg1,arg2,arg3,arg4,arg5,arg8=e,a,b,c,d,f,h
    for _,obj in ipairs(events[e] or {}) do obj.OnEvent() end
end
local target,dead,other,enemy="A",false,"player",true
local hp,hpMax,creature=100,100,"Beast"
function UnitExists(u)
    if u=="target" then u=target end
    if u=="Atarget" then u=other end
    if u then return true,SUPERWOW_VERSION and u end
end
function UnitName(u) if u=="player" then return "Me" elseif u~="mouseover" then return "Wolf" end end
function UnitClass() return "Rogue","ROGUE" end
function UnitLevel() return 60 end
function UnitCreatureType() return creature end
function UnitClassification() return "normal" end
function UnitHealth() return hp end
function UnitHealthMax() return hpMax end
function UnitAffectingCombat() return enemy end
function UnitIsDead() return dead end
function UnitIsPlayer() return false end
function UnitCanAttack() return true end
function UnitIsTapped() return true end
function UnitIsUnit(a,b)
    if a=="Atarget" then a=other end
    if b=="target" then b=target end
    return a==b
end
UnitIsFriend,UnitPlayerControlled,UnitCanAssist,UnitIsTappedByPlayer=noop,noop,noop,noop
function GetComboPoints() return 3 end
function GetTime() return clock end
function GetLocale() return locale end
function SpellInfo(id) return id==7 and moon or "Channel","Rank 2","icon" end
local scans=0
function UnitDebuff(unit,i)
    if i==1 then scans=scans+1 end
    if active[i] then return "icon"..i,i,"Magic" end
end
local scan={}
function scan:SetUnitDebuff(unit,i) self.i=i end
function scan:GetLine() return active[self.i],"Rank 2" end
local swipes=0
function CooldownFrame_SetTimer(cd,start,dur)
    assert(cd.noCooldownCount and dur>0)
    swipes=swipes+1
end
GetNumRaidMembers=function() return 0 end
GetNumPartyMembers,GetNumFriends,IsInGuild=GetNumRaidMembers,GetNumRaidMembers,noop
SlashCmdList={}
local config={
    enabled=true,renderMode="full",showHP=true,hpFormat="curmax",estimateHP=true,minImprovements=4,minDamageFraction=.05,
    combatBar=true,combatBorder=true,stateCasting=true,stateOnMe=true,stateOnOther=true,stateNoTarget=true,
    castingColor={1,0,0},onMeColor={2,0,0},onOtherColor={3,0,0},noTargetColor={4,0,0},onMeColorAlpha=.4,
    castbar=true,castHeight=8,castSpellName=true,showDebuffs=true,debuffPosition="BOTTOM",debuffSize=16,
    estimateDebuffs=true,debuffOffset=4,debuffTimers=true,debuffStacks=true,
    timerLow={1,0,0},timerSeconds={1,1,1},timerTenths=true,timerSize=10,
}
local N={Own=function() return true end,On=function() return true end,Turtle=function() return turtle end}
function N:Login(fn) self.run=fn end
DFUI={Tweaks=N,tempDB={Nameplates=config},PlateSettings={FontPath=noop,BarPath=noop},NewDefaults=noop,NewMod=noop}
DFUI_Libs={libtipscan={GetScanner=function() return scan end}}
for _,file in ipairs({"data/debuffs","data/casts_enUS","data/casts_zhCN","data/plate_data",
    "libs/libunitscan","libs/libnameplate","libs/libcast","libs/libdebuff","libs/libhealth",
    "modules/ui/cooldowns","modules/unit/plate_combat"}) do dofile(file..".lua") end
local P,C,D,U=DFUI_Libs.libnameplate,DFUI_Libs.libcast,DFUI_Libs.libdebuff,DFUI_Libs.libunitscan
local c=dofile("tests/plate_trace.lua")(config)
DFUI.tempDB.Nameplates=c
local d={unit="A",guid="A",kind="ENEMY_NPC",name="Wolf",level=60,target=true,serial=1,health=CreateFrame(),view=CreateFrame()}
d.view.width,d.view.health,d.view.topGap,d.view.bottomGap=120,CreateFrame(),10,3
d.view.edge,d.view.fontSize,d.view.path=2,12,"menu"
d.health.value,d.health.maximum=4200,8000
do
    local label=CreateFrame()
    function label:SetTextColor(r,g,b,a) self.red,self.opacity=r,a end
    c.timerMinutes,c.timerHours,c.timerDays={.1,0,0},{.2,0,0},{.3,0,0}
    c.timerDaysAlpha=.5
    P:Timer(label,2.65,c,12) assert(label.text=="2.7")
    c.dynamicTimer=true
    P:Timer(label,.15,c,0) assert(label.text=="0.2" and label.fontSize==16)
    c.dynamicTimer=false
    P:Timer(label,120,c,12) assert(label.text=="2m" and label.red==.1)
    P:Timer(label,7200,c,12) assert(label.text=="2h" and label.red==.2)
    P:Timer(label,432000,c,12) assert(label.text=="5d" and label.red==.3 and label.opacity==.5)
end
local expected={percent="53%",cur="4200",curperc="4200 | 53%",curmax="4200 - 8000",
    curmaxs="4200 / 8000",curmaxperc="4200 - 8000 | 53%",curmaxpercs="4200 / 8000 | 53%",deficit="-3800"}
for k,v in pairs(expected) do c.hpFormat=k assert(P:HPText(d,c)==v,k) end
c.hpFormat,c.shortNumbers="cur",true
assert(P:HPText(d,c)=="4.2k")
d.health.maximum=0 assert(P:HPText(d,c)=="")
d.health.value,d.health.maximum,c.hpFormat,c.shortNumbers=70,100,"deficit",false
assert(P:HPText(d,c)=="-30%")
MobHealth_GetTargetCurHP=function() return 1200 end
MobHealth_GetTargetMaxHP=function() return 3000 end
assert(P:HPText(d,c)=="-1800")
MobHealth_GetTargetMaxHP=nil
c.hpFormat="curmaxs"
fire("PLAYER_ENTERING_WORLD")
fire("PLAYER_TARGET_CHANGED")
for _,delta in ipairs({1,2,3,4,5,5,6}) do
    fire("UNIT_COMBAT","target","WOUND",nil,delta*100)
    hp=hp-delta
    fire("UNIT_HEALTH","target")
    if delta<=5 then assert(P:HPText(d,c)=="70%") end
end
assert(P:HPText(d,c)=="7000 / 10000")
c.minImprovements=6 assert(P:HPText(d,c)=="70%")
c.minImprovements=4 c.estimateHP=false assert(P:HPText(d,c)=="70%")
c.estimateHP=true d.unit=nil assert(P:HPText(d,c)=="7000 / 10000")
U.names.Wolf=2 assert(P:HPText(d,c)=="70%")
U.names.Wolf=1 d.unit="A" creature="Demon" assert(P:HPText(d,c)=="70%")
creature="Beast"
assert(D:GetDuration(kidney,"等级 1")==3 and D:GetDuration(kidney,"Rank 2")==4)
assert(D:GetDuration("冰锥")==8)
turtle=true
assert(D:GetDuration(moon,nil)==18,"Turtle rank-zero Moonfire")
do
    local immolate=cn and "献祭" or "Immolate"
    local seal=cn and "智慧审判" or "Judgement of Wisdom"
    local strike=cn and "你的神圣打击对Wolf" or "Your Holy Strike hits Wolf"
    local burn=cn and "你的燃烧对Wolf" or "Your Conflagrate hits Wolf"
    local dots,low={},{}
    local original=D.debuffs.Wolf
    D.debuffs.Wolf={[60]=dots,[0]=low}
    low[seal]={effect=seal,start=clock-4,duration=10}
    dots[immolate]={effect=immolate,start=clock-1,duration=15}
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn,nil)
    assert(dots[immolate].duration==15,"a miss shortened Immolate")
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",strike,100)
    assert(low[seal].start==clock,"level-zero judgement did not refresh")
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn,100)
    assert(dots[immolate].duration==12)
    turtle=nil
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn,100)
    assert(dots[immolate].duration==12)
    turtle=true
    D.debuffs.Wolf=original
end
assert(D:GetDuration(moon,"Rank 1")==9 and D:GetDuration(moon,"等级 2")==18)
turtle=nil
assert(D:GetDuration(moon,"Rank 2")==12)
-- Existing effects have no inferred caster. A new confirmed application
-- belongs only to this target binding, and a queue timeout cannot claim it.
d.unit,d.guid,c.ownDebuffs="target",nil,true
active={moon} fire("PLAYER_TARGET_CHANGED") P:UpdateCombat(d,c)
assert(d.visibleDebuffs==0)
active={} fire("UNIT_AURA","target")
D:AddPending("Wolf",60,moon,12,"player")
D:PersistPending(nil,true)
active={moon} fire("UNIT_AURA","target") P:UpdateCombat(d,c)
assert(d.visibleDebuffs==0)
active={} fire("UNIT_AURA","target")
D:AddPending("Wolf",60,moon,12,"player")
fire("SPELLCAST_STOP")
active={moon} fire("UNIT_AURA","target") P:UpdateCombat(d,c)
assert(d.visibleDebuffs==1)
fire("PLAYER_TARGET_CHANGED") P:UpdateCombat(d,c)
assert(d.visibleDebuffs==0)
active={} swipes=0 d.unit,d.guid,c.ownDebuffs="A","A",false
P:ClearCombat(d)
-- Reload the cast dispatcher under enhanced capability, then the observer.
SUPERWOW_VERSION=true
dofile("libs/libcast.lua") dofile("libs/libdebuff.lua") dofile("modules/unit/plate_combat.lua")
C,D=DFUI_Libs.libcast,DFUI_Libs.libdebuff
N.run()
assert(C.enhanced and table.getn(events.UNIT_CASTEVENT)==1)
local spellInfo=SpellInfo
UNKNOWN="Unknown"
SpellInfo=noop
fire("UNIT_CASTEVENT","A",nil,"START",90001,1700)
P:UpdateCombat(d,c)
assert(d.combatCast and d.combatCast.label.text==UNKNOWN,"missing spell metadata should still show timing")
fire("UNIT_CASTEVENT","A",nil,"FAIL",90001)
SpellInfo=spellInfo
local edge,fill=P:CombatColors(d,c)
assert(edge[1]==2 and fill[4]==.4)
c.stateOnMe=false
edge,fill=P:CombatColors(d,c) assert(edge[1]==.2 and fill[1]==.5)
c.stateOnMe=true other="someone" assert(P:CombatColors(d,c)[1]==3)
other=nil assert(P:CombatColors(d,c)[1]==4)
enemy=false assert(P:CombatColors(d,c)[1]==.2)
enemy=true d.guid=nil assert(not P:CombatColors(d,c)) d.guid="A"
fire("UNIT_CASTEVENT","A",nil,"START",7,2000)
assert(P:CombatColors(d,c)[1]==1)
P:UpdateCombat(d,c)
local b=d.combatCast
clock=20.7 b.OnUpdate()
assert(b.clock.text=="0.7" and b.label.text==moon and b.icon.texture=="icon")
assert(b.clock.point=="RIGHT" and b.clock.to=="LEFT" and b.clock.x==-4 and b.clock.fontSize==12)
assert(b.label.point=="CENTER" and b.label.fontStyle=="OUTLINE" and b.rgb[1]==.9)
assert(b.icon.point=="BOTTOMLEFT" and b.icon.to=="BOTTOMRIGHT" and b.icon.x==6 and b.iconSize==22)
assert(b.y==-6)
local previous=b.cast
assert(not b.spark)
fire("UNIT_CASTEVENT","A",nil,"CAST",8,900)
assert(C:Get("A","Wolf")==previous)
fire("UNIT_CASTEVENT","A",nil,"CAST",7,900)
local updated=assert(C:Get("A","Wolf"),"matching CAST with positive timer ended the bar early")
assert(updated.serial~=previous.serial and math.abs(updated.finish-clock-.9)<.001)
fire("UNIT_CASTEVENT","A",nil,"CHANNEL",7,3000)
C:Clear("A",7,previous.serial,previous.start)
clock=21.7 c.castSpellName=false P:UpdateCombat(d,c)
assert(not b.label.visible and b.clock.text=="2.0" and b.value>.66 and b.value<.67)
c.castTargetOnly=true d.target=false P:UpdateCombat(d,c) assert(not b.visible)
c.castTargetOnly=false d.target=true P:UpdateCombat(d,c) assert(b.visible)
fire("UNIT_CASTEVENT","A",nil,"FAIL",8)
assert(C:Get("A","Wolf"))
fire("UNIT_CASTEVENT","A",nil,"FAIL",7)
b.OnUpdate() assert(not b.visible)
-- Shared target snapshot, mixed ownership, stack changes and expiry.
active={moon,"Slow","Unknown"}
fire("UNIT_CASTEVENT","player","A","CAST",7)
D:CastEffect("A","mage",8,"Slow","Rank 1",10)
scans=0
D:Snapshot("target","A",true)
for i=1,16 do D:Slot("target",i) end
P:UpdateCombat(d,c)
assert(scans==1 and d.visibleDebuffs==3 and d.combatIcons[2].stack.text==2)
assert(swipes==0 and d.combatIcons[1].timer.text=="12" and d.combatIcons[3].timer.text=="")
c.debuffTimers=false
d.view.path,d.view.fontSize,d.view.style="menu",13,"THICKOUTLINE"
P:UpdateCombat(d,c)
local second=d.combatIcons[2]
assert(second.stack.text==2 and second.timer.text=="" and second.visible)
assert(second.stack.font=="menu" and second.stack.fontSize==13 and second.stack.fontStyle=="THICKOUTLINE")
d.view.fontSize,d.view.style=11,""
c.debuffTimers=true
P:UpdateCombat(d,c)
assert(second.stack.fontSize==11 and second.stack.fontStyle=="" and second.timer.text=="10")
c.ownDebuffs=true P:UpdateCombat(d,c) assert(d.visibleDebuffs==1 and swipes==0)
D:CastEffect("A","mage",7,moon,nil,8)
P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
fire("AURA_CAST_ON_OTHER",7,"player","A",nil,nil,4200)
P:UpdateCombat(d,c) assert(d.visibleDebuffs==1 and d.combatIcons[1].timer.text=="4.2")
active[2]=moon
D:Snapshot("A","A",true) P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
active[2]="Slow"
D:CastEffect("A","mage",8,"Slow","Rank 1",10)
D:Snapshot("A","A",true)
P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
fire("AURA_CAST_ON_OTHER",7,"player","A",nil,nil,4200)
c.ownDebuffs=false c.debuffFilter="blacklist" c.debuffBlacklist="Slow#sLoW#unknown"
P:UpdateCombat(d,c) assert(d.visibleDebuffs==1)
c.debuffFilter="whitelist" c.debuffWhitelist="" P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
c.debuffWhitelist="SLOW#unknown" P:UpdateCombat(d,c) assert(d.visibleDebuffs==2)
c.debuffFilter="none" d.unit=nil
P:UpdateCombat(d,c) assert(d.visibleDebuffs==2)
clock=26 P:UpdateCombat(d,c) assert(d.visibleDebuffs==1)
c.estimateDebuffs=false P:UpdateCombat(d,c) assert(d.visibleDebuffs==0 and not d.combatRows)
d.unit="A" c.estimateDebuffs=true
active={} D:Snapshot("A","A",true) P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
for i=1,20 do active[i]="Spell"..i end
d.view.width=10 c.debuffPosition="TOP"
D:Snapshot("A","A",true) P:UpdateCombat(d,c)
assert(d.visibleDebuffs==16 and d.combatIcons[2].y>d.combatIcons[1].y)
d.serial=2 d.unit=nil P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
d.unit="A" dead=true P:UpdateCombat(d,c) assert(not d.combatRows and not b.visible)
dead=false
d.unit=nil d.guid=nil
C:Set("n:Wolf",moon,2000,"icon",nil,false,true)
P:UpdateCombat(d,c) assert(b.clock.text=="~0.0")
U.names.Wolf=2 P:UpdateCombat(d,c) assert(not b.visible)
d.serial=3 U.names.Wolf=1 P:UpdateCombat(d,c) assert(not b.visible)
P:ClearCombat(d)
rejectEvent=true
dofile("libs/libcast.lua") N.run()
assert(not DFUI_Libs.libcast.enhanced and events.CHAT_MSG_SPELL_HOSTILEPLAYER_BUFF)
print("PASS: plate combat "..locale)
