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
function frame:IsShown() return self.visible end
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
function frame:GetTexture() return self.texture end
function frame:SetTexCoord(...) self.uv=arg end
function frame:CreateTexture() return CreateFrame() end
function frame:CreateFontString() return CreateFrame() end
function CreateFrame()
    return setmetatable({visible=true},{__index=function(t,k)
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
local scenario=arg[2]
local points=5
function CastSpellByName() points=0 end
local switchInput,over
if scenario=="retention" then
    local function apply(spell,unit)
        local victim=unit=="mouseover" and over or target
        if switchInput then switchInput("cast") end
        return victim,53
    end
    CastSpellByName,CastSpell,UseAction=apply,apply,apply
    GetActionText=noop
    function IsCurrentAction() return true end
end
function UnitClass()
    if scenario=="judgement" then return "Paladin","PALADIN" end
    return "Rogue","ROGUE"
end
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
    if a=="mouseover" then a=over end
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
DFUI_FONT_PATHS={BigNoodleTitling="Interface\\AddOns\\Dragonflight\\media\\fnt\\BigNoodleTitling.ttf"}
function DFUI:GetEnv() return _G end
dofile("core/typography.lua")
DFUI.ItemArt={Icon=function(t) t:SetTexCoord(4/64,60/64,4/64,60/64) end}
DFUI.MeasureWidth=function(value,font,size) return string.len(value)*size*.5 end
DFUI_Libs={libtipscan={GetScanner=function() return scan end}}
if scenario=="finisher" or scenario=="judgement" then
    SUPERWOW_VERSION=true
    SPELLRESISTSELFOTHER="Your %s was resisted by %s."
    COMBATHITSELFOTHER="You hit %s for %d."
    COMBATHITCRITSELFOTHER="You crit %s for %d."
end
for _,file in ipairs({"data/debuffs","data/casts_enUS","data/casts_zhCN","data/plate_data","data/octospells",
    "libs/libunitscan","libs/libnameplate","libs/libcast","libs/libdebuff","libs/libhealth",
    "modules/ui/cooldowns","modules/unit/plate_combat"}) do dofile(file..".lua") end
local P,C,D,U=DFUI_Libs.libnameplate,DFUI_Libs.libcast,DFUI_Libs.libdebuff,DFUI_Libs.libunitscan
D:Start()
DFUI.libhealth:Start()
local c=dofile("tests/plate_trace.lua")(config)
if scenario=="logs" then
    -- Synthetic combat strings, independent of the data being tested. Exercise
    -- the client's argument order and punctuation without assuming English.
    local examples={
        enUS={"Frostbolt","%s begins to cast %s.","You interrupt %s's %s."},
        zhCN={"寒冰箭","%s开始施放%s。","你打断了%s的%s。"},
        zhTW={"寒冰箭","%s開始施放%s。","你中斷了%s的%s。"},
        deDE={"Frostblitz","%s beginnt %s zu wirken.","Ihr unterbrecht %s beim Wirken von %s."},
        esES={"Descarga de Escarcha","%s comienza a lanzar %s.","Interrumpes a %s al lanzar %s."},
        frFR={"Eclair de givre","%s commence à lancer %s.","Vous interrompez %s en train de lancer %s."},
        ruRU={"Ледяная стрела","%s начинает произносить заклинание «%s».","Вы прерываете заклинание %s «%s»."},
        koKR={"얼음 화살","%s|1이;가; %s 시전 시작.","%s의 %s 시전을 방해했습니다."},
    }
    local e=assert(examples[locale])
    local spell=e[1]
    C:Compile(e[2],1,2,"start")
    C:Compile(e[3],1,2,"stop")
    C:Compile("%2$s <- %1$s",1,2,"start")
    C:Log(string.format(e[2],"Wolf",spell))
    local cast=assert(C:Get(nil,"Wolf"),"2C missing localized cast "..spell)
    assert(cast.name==spell and cast.estimated and cast.finish-clock==3)
    C:Log(string.format(e[3],"Wolf",spell))
    assert(not C:Get(nil,"Wolf"))
    local ranked=spell.."(Rank 1)"
    C:Log(string.format(e[2],"Wolf",ranked))
    cast=assert(C:Get(nil,"Wolf"))
    assert(cast.name==spell and cast.estimated and cast.finish-clock==1.5)
    C:Log(string.format(e[3],"Wolf",ranked))
    assert(not C:Get(nil,"Wolf"))
    U.names.Wolf=2 C:Log(string.format(e[2],"Wolf",spell)) U.names.Wolf=1
    assert(not C:Get(nil,"Wolf"))
    C:Log(spell.." <- Wolf") assert(C:Get(nil,"Wolf"))
    C:Log(string.format(e[2],"Wolf","UNKNOWN_000")) assert(not C:Get(nil,"Wolf"))
    AURAADDEDOTHERHARMFUL="%s + %s."
    fire("CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE","Wolf + "..spell..".")
    assert(D.debuffs.Wolf[60][spell].duration>0)
    local old=D.debuffs.Wolf[60][spell]
    local start=old.start
    clock=clock+.1
    fire("CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE","Wolf + "..spell..".")
    assert(old.start==start,"duplicate application reset the active timer")
    clock=start+old.duration+.01
    fire("CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE","Wolf + "..spell..".")
    assert(D.debuffs.Wolf[60][spell].start==clock,"expired record blocked a new application")
    -- Missing durations are cached until the usual sweep. A duplicate
    -- combat message must not repeat the spell lookup for each copy.
    local getDuration,lookups=D.GetDuration,0
    D.GetDuration=function(self,effect,rank,foreign,points)
        if effect=="UNKNOWN_000" then lookups=lookups+1 end
        return getDuration(self,effect,rank,foreign,points)
    end
    for i=1,100 do fire("CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE","Wolf + UNKNOWN_000.") end
    D.GetDuration=getDuration
    assert(lookups==1,"unknown effect lookups per burst: "..lookups)
    if locale=="zhTW" then
        for _,key in ipairs({"Fireball","火球術"}) do
            C:Log(string.format(e[2],"Wolf",key))
            assert(math.abs(C:Get(nil,"Wolf").finish-clock-3.5)<.000001)
        end
        assert(D:GetDuration("腎擊","Rank 2")==4 and D:GetDuration("割裂")==12)
    end
    print("PASS: localized start, stop, ambiguity, positional, unknown and aura",locale)
    return
elseif scenario=="finisher" then
    local rupture=cn and "割裂" or "Rupture"
    function GetComboPoints() return points end
    function SpellInfo(id) return id==1 and rupture or kidney,"Rank 2","icon" end
    DFUI_Libs.libspell={GetSpellInfo=function(self,name) return name,"Rank 2" end}
    for id=1,2 do
        local name,rank=SpellInfo(id)
        for stars=1,5 do
            clock=clock+2
            points=stars
            local duration=D:GetDuration(name,rank)
            assert(duration==(id==1 and 6+stars*2 or 1+stars))
            CastSpellByName(name)
            assert(points==0 and D.finisher and D.finisher.points==stars)
            if stars==2 then D:PersistPending(nil,true) clock=clock+.35 end
            if stars==3 then fire("SPELLCAST_STOP") end
            if stars==4 then fire("AURA_CAST_ON_OTHER",id,"player","A",nil,nil,8000) clock=clock+.4 end
            fire("UNIT_CASTEVENT","player","A","CAST",id,0)
            D:PersistPending(name)
            local record=D.debuffsByGuid.A[name]
            assert(record.duration==(stars==4 and 8 or duration),"2A lost combo points "..name)
            clock=clock+.1
            fire("UNIT_CASTEVENT","player","A","CAST",id,0)
            assert(D.debuffsByGuid.A[name]==record,"duplicate CAST restarted finisher")
            fire("AURA_CAST_ON_OTHER",id,"player","A",nil,nil,4500)
            assert(D.debuffsByGuid.A[name].duration==4.5)
        end
    end
    for _,eventName in ipairs({"PLAYER_TARGET_CHANGED","CHAT_MSG_SPELL_SELF_DAMAGE","PLAYER_ENTERING_WORLD","timeout"}) do
        clock=clock+20
        D:ForgetUnit("A","A")
        points=5 D:AddPending("Wolf",60,rupture,16,"player","A") points=0
        if eventName=="timeout" then clock=clock+4
        else fire(eventName,"Your "..rupture.." was resisted by Wolf.") end
        fire("UNIT_CASTEVENT","player","A","CAST",1,0)
        assert(not (D.debuffsByGuid.A and D.debuffsByGuid.A[rupture]),"invalid snapshot "..eventName)
        D:RemovePending()
    end
    points=5 D:AddPending("Wolf",60,rupture,16,"player","A") points=0
    fire("UNIT_CASTEVENT","player","B","CAST",1,0)
    assert(not (D.debuffsByGuid.B and D.debuffsByGuid.B[rupture]))
    print("PASS: finisher input, expiry, duplicate, resist and exact aura",locale)
    return
elseif scenario=="judgement" then
    -- Mixed-language servers can report the English aura on a localized client.
    local english="Judgement of Light"
    active={english}
    D:AddEffect("Wolf",60,english,10,"player","A")
    D:Snapshot("target","A",true)
    local before=clock
    clock=clock+1
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf for 100.")
    assert(D.debuffsByGuid.A[english].start==clock,"R09 missing English judgement")
    D:ForgetUnit("target","A")
    clock=before
    local seal=cn and "圣光审判" or "Judgement of Light"
    active={seal}
    D:AddEffect("Wolf",60,seal,10,"player","A")
    D:Snapshot("target","A",true)
    local record=D.debuffsByGuid.A[seal]
    clock=25
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf for 100.")
    assert(D.debuffs.Wolf[60][seal].start==25 and record.start==25,"2B name/GUID diverged")
    assert(D.targetTimerChanged)
    D.targetTimerChanged=nil
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf for 100.")
    assert(not D.targetTimerChanged,"same hit requested a second refresh")
    clock=31
    local row=D:Snapshot("target","A",true)[1]
    local dur,left=D:TargetTimer("icon1")
    assert(row.record==record and dur==10 and left==4)
    target="B" fire("PLAYER_TARGET_CHANGED")
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf for 100.")
    assert(not D:TargetTimer("icon1") and record.start==25)
    target="A" fire("PLAYER_TARGET_CHANGED")
    assert(D:TargetTimer("icon1")==10)
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf Alpha for 100.")
    fire("CHAT_MSG_COMBAT_SELF_HITS","You miss Wolf.")
    U.names.Wolf=2
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf for 100.")
    U.names.Wolf=1
    assert(record.start==25)
    D:CastEffect("A","other",20,seal,nil,10)
    clock=32
    fire("CHAT_MSG_COMBAT_SELF_HITS","You crit Wolf for 100.")
    assert(D.debuffsByGuid.A[seal].start==31 and D.debuffs.Wolf[60][seal].start==25)
    active={seal,seal}
    D:Snapshot("target","A",true)
    fire("CHAT_MSG_COMBAT_SELF_HITS","You hit Wolf for 100.")
    assert(not D.debuffsByGuid.A[seal])
    active={seal}
    clock=40
    D:AddEffect("Wolf",60,seal,10,"player","A")
    D:Snapshot("target","A",true)
    local mine=D.debuffsByGuid.A[seal]
    COMBATHITSELFOTHER="你击中%s造成%d点伤害。"
    BLOCK_TRAILER="（%d点被格挡）"
    GLANCING_TRAILER="(偏斜)"
    local hit="你击中Wolf造成101点伤害。 （3点被格挡） (偏斜)"
    clock=41
    fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
    assert(mine.start==41)
    U.names.Wolf=2
    clock=42
    fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
    fire("UNIT_COMBAT","target","WOUND",nil,99)
    assert(mine.start==41)
    fire("UNIT_COMBAT","target","WOUND",nil,101)
    assert(mine.start==42 and D:TargetTimer("icon1")==10)
    clock=43
    fire("UNIT_COMBAT","target","WOUND",nil,101)
    fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
    assert(mine.start==43)
    clock=44
    fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
    target="B" fire("PLAYER_TARGET_CHANGED")
    target="A" fire("PLAYER_TARGET_CHANGED")
    fire("UNIT_COMBAT","target","WOUND",nil,101)
    assert(mine.start==43)
    clock=45
    fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
    assert(mine.start==43)
    U.names.Wolf=1
    SPELLLOGSCHOOLSELFOTHER="你的%s击中%s造成%d点%s伤害。"
    fire("CHAT_MSG_SPELL_SELF_DAMAGE","你的神圣打击击中Wolf造成101点神圣伤害。")
    assert(mine.start==45)
    clock=56
    fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
    assert(mine.start==45,"expired judgement revived")
    -- 实机只有通用审判 CAST，目标上的具体审判由 UNIT_AURA 提供。
    local base=cn and "审判" or "Judgement"
    local wisdom=cn and "智慧审判" or "Judgement of Wisdom"
    local light=cn and "光明审判" or english
    local effects={wisdom,light,cn and "十字军审判" or "Judgement of the Crusader",
        cn and "正义审判" or "Judgement of Justice"}
    function SpellInfo(id)
        if id==20271 then return base end
        if id==20352 or id==20354 then return wisdom,"Rank 2","icon1" end
    end
    local function prepare()
        clock=clock+20
        active,target={},"A"
        fire("PLAYER_ENTERING_WORLD")
        fire("PLAYER_TARGET_CHANGED")
    end
    local function judge(who)
        fire("UNIT_CASTEVENT",who or "player","A","CAST",20271,0)
    end
    local function apply(a,b)
        active={a,b}
        fire("UNIT_AURA","target")
    end
    local function strike(expected)
        clock=clock+4
        fire("CHAT_MSG_COMBAT_SELF_HITS",hit)
        local r=D:Snapshot("target",target)[1].record
        if expected then
            assert(r and r.caster=="player" and r.start==clock and r.duration==10)
            assert(D.debuffsByGuid[target][r.effect]==r and D:TargetTimer("icon1")==10)
        else
            assert(not r or (r.start<clock and r.caster~="player"),"claimed unconfirmed judgement")
        end
    end
    for _,name in ipairs(effects) do
        prepare() judge() apply(name)
        strike(true) strike(true) strike(true)
    end
    prepare() apply(wisdom) judge() strike(true) -- 同帧反序
    prepare() judge() clock=clock+.25 apply(wisdom)
    fire("UNIT_CASTEVENT","player","player","CAST",20352,0)
    assert(not D.debuffsByGuid.player)
    strike(true)
    prepare() judge() apply(wisdom)
    fire("AURA_CAST_ON_OTHER",20354,"other","A",nil,nil,10000)
    strike(false)
    prepare() judge("other") apply(wisdom) strike(false)
    prepare() judge() judge("other") apply(wisdom) strike(false)
    prepare() judge() apply(wisdom) judge("other") strike(false)
    prepare() judge() apply(wisdom,light) strike(false)
    prepare() judge() apply(wisdom,wisdom) strike(false)
    prepare() apply(wisdom) clock=clock+1 judge() strike(false)
    prepare() judge() clock=clock+1 apply(wisdom) strike(false)
    prepare() judge() target="B" fire("PLAYER_TARGET_CHANGED") apply(wisdom) strike(false)
    prepare() judge() fire("CHAT_MSG_SPELL_SELF_DAMAGE","Your "..base.." was resisted by Wolf.")
    apply(wisdom) strike(false)
    prepare() judge() apply(wisdom)
    fire("CHAT_MSG_SPELL_SELF_DAMAGE","Your "..base.." was resisted by Wolf.")
    strike(false)
    prepare() judge() apply(wisdom) apply(nil) apply(wisdom) strike(false)
    print("PASS: generic judgement, aura order, shared timers, proc, ambiguity, switch, resist and dispel",locale)
    print("PASS: judgement hit, duplicate name, foreign caster and shared timer",locale)
    return
end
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
if scenario=="retention" then
    for i=1,500 do
        D:AddPending("Wolf",60,moon,12,"player")
        D:RemovePending()
    end
    local backlog=table.getn(D.queueFrame.queue)
    D:AddPending("Wolf",60,moon,12,"player")
    this,arg1=D.queueFrame,.21
    clock=clock+arg1
    this.OnUpdate()
    local delayed=D.pending[3]
    D:RemovePending()
    for i=1,1500 do
        D:AddEffect("stale"..i,60,moon,2,"player","old"..i)
    end
    D:AddEffect("live",60,moon,45,"player","live-guid")
    clock=clock+12
    D:Snapshot("target",nil,true)
    local retained=0
    for i=1,1500 do if D.debuffs["stale"..i] then retained=retained+1 end end
    print("Canceled timeouts / delayed / stale names",backlog,delayed,retained)
    assert(backlog==0 and not delayed and retained==0 and not D.queueFrame.visible)
    assert(D.debuffs.live[60][moon].caster=="player" and D.debuffsByGuid["live-guid"][moon])
    -- GUID events also arrive with neither a target nor a visible nameplate.
    for i=1,1000 do D:CastEffect("offscreen"..i,"other",1,moon,nil,1,true) end
    clock=clock+11
    D:CastEffect("latest","other",1,moon,nil,2,true)
    assert(D.debuffsByGuid.latest[moon].exact and D.debuffsByGuid["live-guid"][moon])
    for i=1,1000 do assert(not D.debuffsByGuid["offscreen"..i],"offscreen GUID retained") end
    D:AddPending("Wolf",60,moon,12,"player")
    fire("SPELLCAST_STOP")
    assert(not D.queueFrame.visible and D.debuffs.Wolf[60][moon].caster=="player")
    D:AddPending("Wolf",60,moon,12,"player")
    fire("PLAYER_ENTERING_WORLD")
    assert(not D.queueFrame.visible and not D.pending[3])
    active={moon}
    local _,_,_,_,_,dur,remaining=D:UnitDebuff("target",1)
    assert(not dur and remaining==-1,"old name-only timer survived a world change")
    assert(not next(D.debuffs) and not next(D.debuffsByGuid))
    D:AddEffect("Wolf",60,moon,12,"other")
    assert(({D:UnitDebuff("target",1)})[6]==12)
    target="B" fire("PLAYER_TARGET_CHANGED")
    assert(not ({D:UnitDebuff("target",1)})[6],"switched target borrowed a name-only duration")
    D:AddEffect("Wolf",60,moon,7,"other")
    assert(({D:UnitDebuff("target",1)})[6]==7,"same-frame new application was dropped")
    -- The native action already used A. An inner wrapper or the subsequent
    -- spell lookup may rebind the target to another Wolf before we return.
    local function lookup()
        switchInput("lookup")
        return moon,"Rank 2"
    end
    DFUI_Libs.libspell={GetSpellInfo=lookup}
    function scan:SetAction(slot) switchInput("lookup") self.i=1 end
    local failures,total=0,0
    local function check(hit,ret,input,stage,enhanced)
        assert(ret==53)
        fire("SPELLCAST_STOP")
        D:Snapshot("target",U:Guid("target"),true)
        local row={D:UnitDebuff("target",1)}
        total=total+1
        if hit~=target then
            if row[6] or row[8] or D.pending[3] or next(D.debuffsByGuid) then
                failures=failures+1
                print("Transferred",enhanced,input,stage,row[6],row[8])
            end
        else
            assert(row[6] and row[8]=="player","steady target lost its own confirmed debuff")
        end
    end
    for _,enhanced in ipairs({false,true}) do
        SUPERWOW_VERSION=enhanced or nil
        for _,input in ipairs({"CastSpellByName","CastSpell","UseAction"}) do
            local stages={"stable","cast","lookup"}
            if enhanced then table.insert(stages,"silent") end
            for _,stage in ipairs(stages) do
                target,active="A",{moon}
                fire("PLAYER_ENTERING_WORLD")
                fire("PLAYER_TARGET_CHANGED")
                switchInput=function(when)
                    if stage==when then target="B" fire("PLAYER_TARGET_CHANGED")
                    elseif enhanced and stage=="silent" and when=="cast" then target="B" end
                end
                local hit,ret=_G[input](input=="CastSpellByName" and moon or 1)
                assert(hit=="A")
                check(hit,ret,input,stage,enhanced)
            end
        end
        for _,initial in ipairs({"A","B"}) do
            target,over="A",initial
            fire("PLAYER_ENTERING_WORLD")
            fire("PLAYER_TARGET_CHANGED")
            switchInput=function(when) if when=="cast" then over="A" end end
            local hit,ret=CastSpellByName(moon,"mouseover")
            assert(hit==initial)
            check(hit,ret,"CastSpellByName","mouseover",enhanced)
        end
    end
    assert(failures==0,"debuff input applied to replacement target")
    print("PASS: debuff input binding",total,locale)
    print("PASS: canceled and confirmed debuff timers, timeout ordering and expiry",locale)
    return
end
assert(D:GetDuration(kidney,"等级 1")==3 and D:GetDuration(kidney,"Rank 2")==4)
assert(D:GetDuration("冰锥")==8)
turtle=true
assert(D:GetDuration(moon,nil)==18,"Turtle rank-zero Moonfire")
do
    local immolate=cn and "献祭" or "Immolate"
    local seal=cn and "智慧审判" or "Judgement of Wisdom"
    SPELLLOGSELFOTHER=cn and "你的%s对%s造成%d点伤害。" or "Your %s hits %s for %d."
    local strike=string.format(SPELLLOGSELFOTHER,cn and "神圣打击" or "Holy Strike","Wolf",100)
    local conflagrate=cn and "燃烧" or "Conflagrate"
    local function burn(victim) return string.format(SPELLLOGSELFOTHER,conflagrate,victim,100) end
    local dots,low={},{}
    local original=D.debuffs.Wolf
    D.debuffs.Wolf={[60]=dots,[0]=low}
    active={}
    D:Snapshot("target",nil,true)
    D:AddEffect("Wolf",0,seal,10,"player")
    active={seal}
    D:Snapshot("target",nil,true)
    clock=clock+.2
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",strike,100)
    assert(low[seal].start==clock,"level-zero judgement did not refresh")
    active={} D:ForgetUnit("target") clock=clock-.2
    local oldUnit,oldGuid,oldTime=d.unit,d.guid,clock
    for _,enhanced in ipairs({false,true}) do
        SUPERWOW_VERSION=enhanced or nil
        local guid=enhanced and "A" or nil
        d.unit,d.guid="target",guid
        local function setup(owner)
            active={}
            D:ForgetUnit("target",guid)
            D:Snapshot("target",guid,true)
            D:AddEffect("Wolf",60,immolate,15,owner,guid)
            active={immolate}
            D:Snapshot("target",guid,true)
        end
        local function expect(seconds)
            P:UpdateCombat(d,c)
            local r=assert(d.combatRows[1].record)
            local duration,left=D:TargetTimer("icon1")
            assert(r.duration==seconds and duration==seconds and left==r.start+seconds-clock)
            assert(tonumber(d.combatIcons[1].timer.text)==seconds,"R03 stale plate countdown")
            assert(dots[immolate].duration==seconds and d.visibleDebuffs==1)
            if guid then assert(D.debuffsByGuid[guid][immolate]==r) end
        end
        setup("player")
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf Alpha"),100)
        assert(dots[immolate].duration==15,"R03 substring victim shortened Immolate")
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Alpha Wolf"),100)
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),nil)
        fire("CHAT_MSG_SPELL_FAILED_LOCALPLAYER",burn("Wolf"),100)
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLLOGSELFOTHER,conflagrate.." X","Wolf",100),100)
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",cn and "你的燃烧对Wolf" or "Your Conflagrate hits Wolf",100)
        U.names.Wolf=2 fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100) U.names.Wolf=1
        turtle=nil fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100) turtle=true
        expect(15)
        assert(not D.targetTimerChanged)
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        expect(12)
        assert(D.targetTimerChanged)
        D.targetTimerChanged=nil
        clock=clock+.05
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        expect(12)
        assert(not D.targetTimerChanged,"duplicate requested a second target refresh")
        local firstHit=clock-.05
        for _,dt in ipairs({.349,.35,.351,.5,1,2}) do
            clock=firstHit+dt
            fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
            local duration,left=D:TargetTimer("icon1")
            assert(duration==12 and math.abs(left-(12-dt))<.001 and dots[immolate].duration==12)
            assert(not D.targetTimerChanged,"R03 delayed duplicate refreshed the timer")
        end
        local book,cool=DFUI_Libs.libspell,GetSpellCooldown
        DFUI_Libs.libspell={GetSpellIndex=function(_,spell)
            assert(spell==conflagrate) return 42,"spell"
        end}
        local epoch=clock
        GetSpellCooldown=function(index,kind)
            assert(index==42 and kind=="spell") return epoch,6,1
        end
        epoch=firstHit+.02
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        assert(dots[immolate].duration==12,"R03 delayed cooldown mistaken for another use")
        epoch=clock
        setup("player")
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        expect(12)
        clock=clock+1
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLLOGSELFOTHER,conflagrate,"Wolf",200),200)
        assert(dots[immolate].duration==12,"R03 one cooldown counted twice")
        clock=clock+5 epoch=clock
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        assert(dots[immolate].duration==9 and D:TargetTimer("icon1")==9,"R03 second use was lost")
        DFUI_Libs.libspell,GetSpellCooldown=book,cool
        D:AddEffect("Wolf",60,immolate,15,"player",guid)
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        expect(12)
        print("PASS: R03 delayed duplicate, new cooldown and reapplication",locale,enhanced)
        if guid then
            -- AddEffect can reuse the same table for a new application.
            D:AddEffect("Wolf",60,immolate,15,"player",guid)
            fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
            expect(12)
        end
        setup(nil)
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        assert(dots[immolate].duration==15)
        if guid then assert(D.debuffsByGuid[guid][immolate].duration==15) end
        setup("other")
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        assert(dots[immolate].duration==15)
        if guid then assert(D.debuffsByGuid[guid][immolate].duration==15) end
        setup("player")
        active={}
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        assert(dots[immolate].duration==15 and not D:TargetTimer("icon1"))
        setup("player")
        active={immolate,immolate}
        fire("CHAT_MSG_SPELL_SELF_DAMAGE",burn("Wolf"),100)
        assert(dots[immolate].duration==15)
        setup("player")
        SPELLLOGCRITSELFOTHER="%2$s / %1$s / %3$d"
        fire("CHAT_MSG_SPELL_SELF_DAMAGE","Wolf / "..conflagrate.." / 100",100)
        expect(12)
        D:ForgetUnit("target",guid)
        P:ClearCombat(d)
    end
    active,SUPERWOW_VERSION,d.unit,d.guid,clock={},nil,oldUnit,oldGuid,oldTime
    print("PASS: R03 exact victim, ownership, duplicates, target and plate timers",locale)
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
SPELLINTERRUPTSELFOTHER="You interrupt %s's %s."
SPELLINTERRUPTOTHEROTHER="%s interrupts %s's %s."
dofile("libs/libcast.lua") dofile("libs/libdebuff.lua") dofile("modules/unit/plate_combat.lua")
C,D=DFUI_Libs.libcast,DFUI_Libs.libdebuff
D:Start()
N.run()
C:Track(noop,true)
assert(C.enhanced and table.getn(events.UNIT_CASTEVENT)==1)
do
    local function begin(victim)
        fire("UNIT_CASTEVENT","A",victim,"START",7,2000)
        return assert(C:Get("A","Wolf"))
    end
    local function fail(victim) fire("UNIT_CASTEVENT","A",victim,"FAIL",7) end
    local saved=clock
    for _,delay in ipairs({0,.02,.35,1.95}) do
        local first=begin()
        clock=clock+.18
        local second=begin()
        clock=clock+delay
        fail()
        assert(first~=second and C:Get("A","Wolf")==second and C:PlateCast(d)==second)
        fail()
        assert(not C:Get("A","Wolf"),"R07 second failure ignored")
    end
    begin() begin()
    fire("UNIT_CASTEVENT","A",nil,"CAST",7,1400)
    local updated=assert(C:Get("A","Wolf"))
    fail()
    assert(C:Get("A","Wolf")==updated,"R07 timed CAST dropped the unresolved start")
    fire("UNIT_CASTEVENT","A",nil,"CAST",7,1100)
    fail()
    assert(not C:Get("A","Wolf"),"R07 timed CAST rearmed the failure guard")
    begin() fail() begin() fail()
    assert(not C:Get("A","Wolf"),"R07 ordered interrupt left a bar")
    begin("X") begin("Y") fail("Y")
    assert(not C:Get("A","Wolf"),"R07 new target not respected")
    -- Five fields can still disambiguate different recipients, even if
    -- the previous slot was already consumed or the new cast is a channel.
    for _,kind in ipairs({"START","CHANNEL"}) do
        begin("X")
        fire("UNIT_CASTEVENT","A","Y",kind,7,2000)
        local active=assert(C:Get("A","Wolf"))
        fire("UNIT_CASTEVENT","A","X","CAST",7,450)
        assert(C:Get("A","Wolf")==active,kind.." retimed by old recipient")
        fire("UNIT_CASTEVENT","A","X","CAST",7,0)
        assert(C:Get("A","Wolf")==active,kind.." stopped by old recipient")
        fail("X") fail("X")
        assert(C:Get("A","Wolf")==active,kind.." stopped by repeated old FAIL")
        fail("Y")
        assert(not C:Get("A","Wolf"),kind.." ignored matching FAIL")
    end
    begin("X") fail("0x0000000000000000")
    assert(not C:Get("A","Wolf"),"an empty GUID is not a known different recipient")
    begin("X") begin("Y") fail("X") fail(nil)
    assert(not C:Get("A","Wolf"),"known old FAIL must consume the overlap guard")
    begin() local current=begin()
    C:Event("A","FAIL",7,nil,current.serial,current.start)
    assert(not C:Get("A","Wolf"))
    begin() current=begin()
    U.names.Wolf=2
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLINTERRUPTSELFOTHER,"Wolf",moon))
    assert(C:Get("A","Wolf")==current)
    U.names.Wolf=1
    fire("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLINTERRUPTSELFOTHER,"Wolf","Other"))
    assert(C:Get("A","Wolf")==current)
    fail()
    fire("CHAT_MSG_SPELL_PARTY_DAMAGE",string.format(SPELLINTERRUPTOTHEROTHER,"Ally","Wolf",moon))
    assert(not C:Get("A","Wolf"),"R07 confirmed interrupt left a bar")
    begin() begin()
    fire("PLAYER_ENTERING_WORLD")
    begin() fail()
    assert(not C:Get("A","Wolf"))
    clock=saved
    print("PASS: R07 overlap, ordered/confirmed interrupt, target and reset",locale)
end
local spellInfo=SpellInfo
UNKNOWN="Unknown"
SpellInfo=noop
fire("UNIT_CASTEVENT","A",nil,"START",90001,1700)
P:UpdateCombat(d,c)
assert(d.combatCast and d.combatCast.label.text==UNKNOWN,"missing spell metadata should still show timing")
fire("UNIT_CASTEVENT","A",nil,"FAIL",90001)
local report=DFUI.ReportError
DFUI.ReportError=function(_,key,err) error(key.." "..tostring(err)) end
for _,mode in ipairs({"throw","missing","malformed"}) do
    SpellInfo=spellInfo
    fire("UNIT_CASTEVENT","A","Tank","START",7,2000)
    if mode=="throw" then SpellInfo=function() error("metadata unavailable") end
    elseif mode=="malformed" then SpellInfo=function() return {},false,{} end
    else SpellInfo=nil end
    fire("UNIT_CASTEVENT","A","Priest","CHANNEL",90002,1500)
    P:UpdateCombat(d,c)
    local current=C:Get("A","Wolf")
    assert(current and current.id==90002 and current.channel and current.name==UNKNOWN and
        current.finish==clock+1.5 and d.combatCast.label.text==UNKNOWN,"stale metadata "..mode)
    fire("UNIT_CASTEVENT","A","Priest","FAIL",90002)
    assert(not C:Get("A","Wolf"),"unknown spell not interrupted")
end
SpellInfo=spellInfo
fire("UNIT_CASTEVENT","A","Tank","START",7,2000)
assert(C:Get("A","Wolf").name==moon,"metadata did not recover")
fire("UNIT_CASTEVENT","A","Tank","FAIL",7)
DFUI.ReportError=report
do
    local units={}
    c.importantCasts,c.castSpellName=true,false
    for i,name in ipairs({"Frostbolt","Heal","Unknown","Mind Flay"}) do
        local guid="mixed"..i
        local unit={unit=guid,guid=guid,serial=i,health=d.health,view=CreateFrame(),target=i==1}
        local v=unit.view
        v.width,v.health,v.edge,v.fontSize,v.path,v.topGap,v.bottomGap=86,CreateFrame(),1,12,"menu",10,3
        C:Set(guid,name,3000,"art",nil,i==4,i==2)
        P:UpdateCombat(unit,c)
        local bar=unit.combatCast
        assert(bar.visible and bar.h==(i==2 and 12 or 8) and bar.label.visible==(i==2))
        if i==2 then assert(string.sub(bar.clock.text,1,1)=="~" and bar.label.text=="Heal") end
        if i==4 then assert(bar.rgb[1]==.07 and bar.value==1) end
        units[i]=unit
    end
    c.castTargetOnly=true
    for i,unit in ipairs(units) do P:UpdateCombat(unit,c) assert(unit.combatCast.visible==(i==1)) end
    c.castbar=false
    for _,unit in ipairs(units) do
        P:UpdateCombat(unit,c) assert(not unit.combatCast.visible)
        C:Clear(unit.guid)
    end
    c.castbar,c.castTargetOnly,c.importantCasts,c.castSpellName=true,false,false,true
end
local edge,fill=P:CombatColors(d,c)
assert(edge[1]==2 and fill[4]==.4)
c.stateOnMe=false
edge,fill=P:CombatColors(d,c) assert(not edge and fill[1]==.5)
c.stateOnMe=true other="someone" assert(P:CombatColors(d,c)[1]==3)
other=nil assert(P:CombatColors(d,c)[1]==4)
enemy=false assert(not P:CombatColors(d,c))
enemy=true d.guid=nil assert(not P:CombatColors(d,c)) d.guid="A"
fire("UNIT_CASTEVENT","A",nil,"START",7,2000)
assert(P:CombatColors(d,c)[1]==1)
P:UpdateCombat(d,c)
local b=d.combatCast
clock=20.7 b.OnUpdate()
assert(b.clock.text=="0.7" and b.label.text==moon and b.icon.texture=="icon")
assert(b.icon.uv[1]==4/64 and b.icon.uv[4]==60/64)
assert(b.clock.point=="RIGHT" and b.clock.to=="LEFT" and b.clock.x==-4 and b.clock.fontSize==12)
assert(b.label.point=="CENTER" and b.label.fontStyle=="OUTLINE")
assert(b.rgb[1]==.9 and b.rgb[2]==.8 and b.rgb[3]==0,"1D normal cast lost its colour")
print("CAST RGB",locale,b.rgb[1],b.rgb[2],b.rgb[3],b.value)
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
fire("UNIT_CASTEVENT","A",nil,"CAST",7,3000)
C:Clear("A",7,previous.serial,previous.start)
clock=21.7 c.castSpellName=false P:UpdateCombat(d,c)
assert(not b.label.visible and b.clock.text=="2.0" and b.value>.66 and b.value<.67)
assert(b.rgb[1]==.07 and b.rgb[2]==.58 and b.rgb[3]==.59,"1D channel lost its colour")
print("CHANNEL RGB",locale,b.rgb[1],b.rgb[2],b.rgb[3],b.value)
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
assert(scans==1 and d.visibleDebuffs==3 and d.combatIcons[2].stack.text=="2")
assert(swipes==0 and d.combatIcons[1].timer.text=="12" and d.combatIcons[3].timer.text=="")
do
    local icon=d.combatIcons[2]
    local colors=0
    function icon.timer:SetTextColor(r,g,b,a)
        colors=colors+1
        self.opacity=a
    end
    P:UpdateCombat(d,c)
    assert(colors==0 and icon.timer.text=="10")
    c.timerSecondsAlpha=.4
    P:UpdateCombat(d,c)
    assert(colors==1 and icon.timer.opacity==.4 and icon.timer.text=="10")
    c.timerSecondsAlpha=nil
    local old=UnitDebuff
    UnitDebuff=function(unit,i)
        if i==2 then return "icon2",4,"Magic" end
        return old(unit,i)
    end
    D:Snapshot("target","A",true)
    P:UpdateCombat(d,c)
    assert(icon.stack.text=="4" and icon.icon.texture=="icon2" and icon.timer.opacity==1)
    c.showDebuffs=false
    P:UpdateCombat(d,c)
    assert(not icon.visible and icon.timer.text=="" and icon.stack.text=="" and not icon.icon.texture)
    UnitDebuff=old
    c.showDebuffs=true
    D:Snapshot("target","A",true)
    P:UpdateCombat(d,c)
    assert(d.combatIcons[2]==icon and icon.visible and icon.icon.texture=="icon2")
    local texture=icon.icon
    local attempts=0
    icon.texturePath,texture.texture=nil,nil
    function texture:SetTexture(path)
        attempts=attempts+1
        if attempts==1 then return false end
        self.texture=path
    end
    for i=1,3 do P:UpdateCombat(d,c) end
    assert(attempts==2 and texture.texture=="icon2","failed plate icon was cached or repainted")
    texture.SetTexture=nil
    assert(icon.timer.text=="10" and icon.stack.text=="2")
    icon.timer.SetTextColor=nil
end
c.debuffTimers=false
d.view.path,d.view.fontSize,d.view.style="menu",13,"THICKOUTLINE"
P:UpdateCombat(d,c)
local second=d.combatIcons[2]
local baseY=second.y
for _,spacing in ipairs({2,0,1}) do
    c.debuffSpacing=spacing
    P:UpdateCombat(d,c)
    assert(second.x==c.debuffSize+spacing and second.y==baseY)
    assert(d.auraColumns==math.floor((d.view.width+spacing)/(c.debuffSize+spacing)))
end
assert(second.stack.text=="2" and second.timer.text=="" and second.visible)
assert(second.stack.font=="menu" and second.stack.fontSize==13 and second.stack.fontStyle=="THICKOUTLINE")
d.view.fontSize,d.view.style=11,""
c.debuffTimers=true
P:UpdateCombat(d,c)
assert(second.stack.fontSize==7 and second.stack.fontStyle=="" and second.timer.text=="10")
assert(second.stack.point=="TOPRIGHT" and second.timer.point=="BOTTOM")
for _,side in ipairs({14,16,20,10,14}) do
    c.debuffSize=side
    P:UpdateCombat(d,c)
    assert(second.stack.text=="2")
    if side<12 then assert(second.timer.text=="")
    else assert(second.timer.text=="10" and second.timer.fontSize+second.stack.fontSize<side) end
end
c.debuffSize=16
c.debuffStacks=false P:UpdateCombat(d,c)
assert(second.stack.text=="" and second.timer.point=="CENTER" and second.timer.text=="10")
c.debuffStacks=true
local t=CreateFrame()
P:Timer(t,4.2,c,14,12,0)
assert(t.text=="5")
P:Timer(t,4.2,c,20,12,0)
assert(t.text=="4.2")
c.ownDebuffs=true P:UpdateCombat(d,c) assert(d.visibleDebuffs==1 and swipes==0)
D:CastEffect("A","mage",7,moon,nil,8)
P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
fire("AURA_CAST_ON_OTHER",7,"player","A",nil,nil,4200)
P:UpdateCombat(d,c) assert(d.visibleDebuffs==1 and d.combatIcons[1].timer.text=="4.2")
local sharedDuration,sharedLeft=D:TargetTimer("icon1")
assert(sharedDuration==4.2 and math.abs(sharedLeft-4.2)<.001)
D:CastEffect("B","mage",7,moon,nil,9)
assert(D:Snapshot("B","B",true)[1].record.duration==9 and D:TargetTimer("icon1")==4.2)
active[2]=moon
D:Snapshot("A","A",true) P:UpdateCombat(d,c) assert(d.visibleDebuffs==0)
assert(not D:TargetTimer("icon1"))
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
-- Six 18-unit icons fit the 120-unit bar with 2-unit horizontal gaps.
d.view.width,c.debuffSize,c.debuffSpacing,c.debuffOffset,c.debuffPosition=120,18,2,5,"BOTTOM"
P:UpdateCombat(d,c)
assert(d.auraColumns==6 and d.combatIcons[6].x==100 and d.combatIcons[7].x==0)
assert(d.combatIcons[7].y==d.combatIcons[1].y-19 and d.combatIcons[13].y==d.combatIcons[1].y-38)
assert(d.visibleDebuffs==16)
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
DFUI_Libs.libcast:Track(noop,true)
assert(not DFUI_Libs.libcast.enhanced and events.CHAT_MSG_SPELL_HOSTILEPLAYER_BUFF)
print("PASS: plate combat "..locale)
