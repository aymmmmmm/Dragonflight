-- Lua 5.0.3. Real receiver, sender hooks and presenter, no game or saved variables.
local now,frames,sent,failed=10,{},{},0
local names={player="Me",party1="Tank",party2="Rogue",target="Tank"}
local dead,offline={},{}
local function noop() end
function GetTime() return now end
function GetLocale() return arg[1] or "zhCN" end
function GetRealmName() return "Fixture" end
function GetRealZoneText() return "" end
function GetNumPartyMembers() return names.party2 and 2 or 1 end
function GetNumRaidMembers() return 0 end
function UnitName(u) return names[u] end
function UnitExists(u) return names[u]~=nil end
function UnitIsDeadOrGhost(u) return dead[names[u]] end
function UnitIsConnected(u) return not offline[names[u]] end
function UnitHealthMax() return 1000 end
function UnitHealth() return 650 end
function UnitCanAssist() return true end
function SendAddonMessage(prefix,msg,channel) table.insert(sent,{prefix,msg,channel}) end
CastSpell,CastSpellByName,SpellTargetUnit,UseAction,GetInventoryItemLink=noop,noop,noop,noop,noop
SlashCmdList={}
function CreateFrame()
    local f={events={},scripts={}}
    function f:RegisterEvent(ev) self.events[ev]=true end
    function f:UnregisterAllEvents() self.events={} end
    function f:SetScript(k,v) self.scripts[k]=v end
    function f:Show() self.visible=true end
    function f:Hide() self.visible=false end
    function f:IsShown() return self.visible end
    table.insert(frames,f)
    return f
end
local function emit(ev,a,b,c,d)
    for _,f in ipairs(frames) do
        if f.events[ev] then
            event,arg1,arg2,arg3,arg4,this=ev,a,b,c,d,f
            f.scripts.OnEvent()
        end
    end
end
local function tick(dt)
    dt=dt or .11
    now=now+dt
    for _,f in ipairs(frames) do
        if f.visible and f.scripts.OnUpdate then
            this,arg1=f,dt
            f.scripts.OnUpdate()
        end
    end
end
local function check(label,fn)
    local ok,msg=pcall(fn)
    if not ok then failed=failed+1 print("FAIL",label,msg) else print("PASS",label) end
end
local function incoming(msg,who) emit("CHAT_MSG_ADDON","HealComm",msg,"PARTY",who or "Healer") end
local synchronous,retarget
local actionScan={}
function actionScan:SetAction(slot) self.slot=slot end
function actionScan:GetLine()
    if self.slot==17 then return "Flash","" elseif self.slot==18 then return "Renew","" end
end
function GetActionText() end
function IsCurrentAction(slot) return slot==17 end
local function castInput()
    if retarget then names.target=retarget end
    if synchronous=="startedThenFailed" then
        emit("SPELLCAST_START","Flash",2500)
        emit("SPELLCAST_FAILED")
    elseif synchronous then emit(synchronous,"Flash",2500) end
    return 3,nil,7
end
local bars,raid,reports={},{},{}
for u in pairs(names) do
    bars[u]={predict=true,SetPrediction=function(self,x) self.amount=x end,
        SetPredictionColor=noop,SetPredictionOverheal=noop}
end
bars.focus={predict=true,SetPrediction=bars.target.SetPrediction,SetPredictionColor=noop,SetPredictionOverheal=noop}
DFUI={activeScripts={},predictBars=bars,NewDefaults=noop,GetTempDB=noop,
    ReportError=function(_,where,msg) table.insert(reports,where) end,
    ResolveToTrueUnit=function(u) return u end,NewMod=function(self,k,n,fn) self[k]=fn end,
    NewCallbacks=function(self,k,cb) cb.showParty(true) cb.showPlayer(true) cb.showTarget(true) cb.showFocus(true) end,
    Raid={Predict=function(self,lib) raid.amount=lib:UnitGetIncomingHeals("party1") end}}
DFUI_Libs={libtipscan={GetScanner=function() return actionScan end},libspell={GetSpellInfo=function(_,name) return name,"" end}}
dofile("libs/libunitscan.lua")
dofile("libs/libpredict.lua")
dofile("modules/unit/healpredict.lua")
local L=DFUI_Libs.libpredict
check("off leaves spell functions, events and communication alone",function()
    assert(CastSpell==noop and CastSpellByName==noop and SpellTargetUnit==noop and UseAction==noop)
    for _,f in ipairs(frames) do assert(not next(f.events)) end
    incoming("Heal/Tank/100/2000/")
    assert(not L:HasAny() and not next(sent))
end)
if not arg[2] then CastSpellByName,UseAction=castInput,castInput end
if arg[2]=="external" then ShaguTweaks={libpredict={}} end
local hc,forwarded={},0
if arg[2]=="ace" or arg[2]=="lateace" then
    function UnitInRaid() return false end
    function GetNumPartyMembers() return 0 end
    function hc:SendAddonMessage(msg)
        assert(self==hc)
        forwarded=forwarded+1
        return 5,nil,7
    end
    AceLibrary=setmetatable({HasInstance=function(_,key) return key=="HealComm-1.0" end},
        {__call=function() return hc end})
    if arg[2]=="lateace" then hc.deferred,AceLibrary=AceLibrary,nil end
end
DFUI_PredictDB={Fixture={Me={ver=2,heals={Flash={800}}}}}
DFUI.HealPredict()
emit("PLAYER_LOGIN")
if hc.deferred then
    assert(L.sender.enabled and L.prepareUnitCast and CastSpellByName~=noop)
    AceLibrary=hc.deferred
end
emit("PLAYER_ENTERING_WORLD")
if arg[2]=="ace" or arg[2]=="lateace" then
    assert(not L.sender.enabled and not L.prepareUnitCast and L.activeSender=="HealComm-1.0" and CastSpellByName==noop)
    local saved=hc.SendAddonMessage
    L:Start()
    emit("PLAYER_ENTERING_WORLD")
    assert(hc.SendAddonMessage==saved)
    local a,b,c=hc:SendAddonMessage("Heal/Me/99/1000/")
    tick()
    assert(a==5 and not b and c==7 and bars.player.amount==99 and forwarded==1)
    local parse=L.ParseChatMessage
    L.ParseChatMessage=function() error("fixture parser fault") end
    hc:SendAddonMessage("Healstop")
    L.ParseChatMessage=parse
    assert(forwarded==2 and table.getn(reports)==1)
    hc:SendAddonMessage("Healstop")
    assert(forwarded==3 and bars.player.amount==0 and not L:HasAny() and failed==0)
    print("PASS: HealComm ownership, local loopback and isolated parser failure")
    return
end
if arg[2]=="external" then
    assert(L.activeSender=="ShaguTweaks" and not L.sender.enabled)
    assert(CastSpell==noop and CastSpellByName==noop and SpellTargetUnit==noop and UseAction==noop)
    incoming("Heal/Tank/77/2000/","Me")
    tick()
    assert(bars.party1.amount==77 and not next(sent) and failed==0)
    print("PASS external sender, receiver only")
    return
end
local function reset()
    now=now+90
    dead,offline={},{}
    names.target,names.party2="Tank","Rogue"
    L:Sweep()
    tick()
end
for _,stop in ipairs({"Healstop","HealStop","GrpHealstop","GrpHealStop"}) do
    check(stop.." updates every recipient before the next tick",function()
        reset()
        incoming("GrpHeal/100/2000/Tank/Rogue/Me/")
        incoming("Heal/Tank/250/2000/","Other")
        tick()
        assert(bars.party1.amount==350 and bars.party2.amount==100 and raid.amount==350)
        incoming(stop)
        assert(bars.party1.amount==250 and bars.party2.amount==0 and raid.amount==250)
        incoming("Healstop","Other")
        assert(bars.player.amount==0 and bars.target.amount==0 and not DFUI.activeScripts.HealPredictPoller)
    end)
end
check("first paint on the next frame and one draw per burst",function()
    reset()
    local draw,calls=DFUI.Raid.Predict,0
    DFUI.Raid.Predict=function(...) calls=calls+1 return draw(unpack(arg)) end
    for i=1,40 do incoming("Heal/Tank/10/2500/","Healer"..i) end
    tick(.005)
    local amount=bars.party1.amount
    tick(.005)
    DFUI.Raid.Predict=draw
    assert(calls==1 and amount==400 and bars.target.amount==400 and raid.amount==400,"late or duplicate paint")
end)
check("skip unrelated life checks and retain every healing and resurrection caster",function()
    reset()
    incoming("Heal/Tank/150/1200/","Rogue")
    local life,connected=UnitIsDeadOrGhost,UnitIsConnected
    local checks=0
    UnitIsDeadOrGhost=function(u) checks=checks+1 return life(u) end
    UnitIsConnected=function(u) checks=checks+1 return connected(u) end
    for i=1,40 do
        names.raid1="Spare"..i
        emit("UNIT_HEALTH","raid1")
    end
    names.raid1=nil
    UnitIsDeadOrGhost,UnitIsConnected=life,connected
    assert(checks==0 and L:UnitGetIncomingHeals("party1")==150)
    dead.Rogue=true
    emit("UNIT_FLAGS","party2") -- before the first poll
    dead.Rogue=nil
    assert(not L:HasAny())
    dead.Tank=true
    incoming("Resurrection/Tank/","Rogue")
    tick()
    assert(L:UnitHasIncomingResurrection("party1"))
    offline.Rogue=true
    emit("UNIT_HEALTH","party2") -- after Sweep rebuilt the index
    offline.Rogue,dead.Tank=nil,nil
    assert(not L:HasAny() and not DFUI.activeScripts.HealPredictPoller)
end)
check("replace amount and expiry together, hide unavailable maxima and redraw immediately on rebind",function()
    reset()
    incoming("Heal/Tank/140/50/")
    tick(.005)
    incoming("Heal/Tank/300/500/")
    local maximum=UnitHealthMax
    local reads=0
    UnitHealthMax=function(u)
        reads=reads+1
        if u=="target" then return 0 end
        return maximum(u)
    end
    tick(.11)
    UnitHealthMax=maximum
    assert(reads==2 and bars.target.amount==0 and bars.party1.amount==300)
    DFUI.RefreshPrediction("target")
    assert(bars.target.amount==300)
    tick(.4)
    assert(bars.target.amount==0 and bars.party1.amount==0 and not L:HasAny())
end)
check("a new complete group list retires recipients missing from the next cast",function()
    reset()
    incoming("GrpHeal/270/5000/Tank/Rogue/")
    incoming("Heal/Tank/60/2000/","Other")
    tick(.005)
    incoming("GrpHeal/270/-5/Me/")
    incoming("GrpHeal/270/1000//")
    assert(L:UnitGetIncomingHeals("party1")==330,"malformed list erased valid predictions")
    incoming("GrpHeal/320/5000/Rogue/Me/")
    local old=bars.party1.amount
    tick(.005)
    local keeps=bars.party2.amount==320 and bars.player.amount==320 and bars.party1.amount==60
    incoming("GrpHealstop")
    assert(old==60 and keeps and bars.party1.amount==60 and bars.party2.amount==0,"previous group still predicted")
    incoming("Healstop","Other")
    -- pfUI, EGD and ShaguTweaks can send one Heal per group member.
    incoming("Heal/Tank/220/3000/")
    incoming("Heal/Rogue/220/3000/")
    tick(.005)
    assert(bars.party1.amount==220 and bars.party2.amount==220,"split group lost a recipient")
    incoming("Healstop")
end)
check("switch with equal health and a reused focus token",function()
    reset()
    DFUI.predictFocus="party2"
    DFUI.Focus={PredictionUnit=function() if names.party2=="Rogue" then return "party2" end end}
    incoming("Heal/Tank/410/2000/")
    incoming("Heal/Rogue/270/2000/","Other")
    tick()
    assert(bars.target.amount==410 and bars.focus.amount==270)
    names.target="Rogue"
    DFUI.RefreshPrediction("target") -- target.lua after binding, also exercised by p0_encounter
    assert(bars.target.amount==270)
    names.party2="Tank"
    tick()
    assert(bars.focus.amount==0)
end)
check("death, revival, disconnection and roster removal",function()
    reset()
    incoming("Heal/Tank/300/5000/")
    tick()
    dead.Tank=true
    emit("UNIT_HEALTH","party1")
    dead.Tank=nil
    emit("UNIT_HEALTH","party1")
    assert(bars.party1.amount==0 and not L:HasAny())
    incoming("Heal/Tank/300/5000/","Rogue")
    tick()
    names.party2=nil
    emit("PARTY_MEMBERS_CHANGED")
    assert(bars.party1.amount==0 and not L:HasAny())
    incoming("Heal/Tank/300/5000/","Me2")
    tick()
    offline.Tank=true
    emit("UNIT_HEALTH","party1")
    assert(bars.party1.amount==0 and not L:HasAny())
end)
check("roster-only death and offline transitions never revive an old cast",function()
    reset()
    for _,who in ipairs({"Tank","Rogue"}) do
        for _,state in ipairs({dead,offline}) do
            incoming("Heal/Tank/300/5000/","Rogue")
            tick()
            state[who]=true
            emit("RAID_ROSTER_UPDATE")
            state[who]=nil
            emit("RAID_ROSTER_UPDATE")
            tick()
            assert(not L:HasAny() and bars.party1.amount==0,who.." kept old heal")
        end
    end
    dead.Tank=true
    incoming("Resurrection/Tank/","Rogue")
    emit("PARTY_MEMBERS_CHANGED")
    assert(L:UnitHasIncomingResurrection("party1"))
    dead.Tank=nil
    emit("PARTY_MEMBERS_CHANGED")
    assert(not L:HasAny(),"revived member retained resurrection")
end)
check("late resurrection messages must not cross death or reconnect",function()
    reset()
    for _,channel in ipairs({"CTRA","HealComm"}) do
        local msg=channel=="CTRA" and "RES Tank" or "Resurrection/Tank/"
        for _,condition in ipairs({"alive","offline","caster","deadCaster"}) do
            dead.Tank=condition~="alive"
            offline.Tank=condition=="offline"
            offline.Rogue=condition=="caster"
            dead.Rogue=condition=="deadCaster"
            emit("CHAT_MSG_ADDON",channel,msg,"PARTY","Rogue")
            dead.Tank,offline.Tank,offline.Rogue,dead.Rogue=true,nil,nil,nil
            emit("UNIT_FLAGS","party1")
            assert(not L:UnitHasIncomingResurrection("party1") and not L:HasAny(),channel.." stale "..condition)
            emit("CHAT_MSG_ADDON",channel,msg,"PARTY","Rogue")
            assert(L:UnitHasIncomingResurrection("party1"))
            dead.Tank=nil
            emit("UNIT_HEALTH","party1")
            assert(not L:HasAny())
        end
    end
end)
check("friendly NPC names cannot consume a player's prediction",function()
    reset()
    local isDead=UnitIsDeadOrGhost
    UnitIsPlayer=function(unit) return unit~="target" end
    UnitIsDeadOrGhost=function(unit) return unit=="target" end
    incoming("Heal/Tank/230/5000/","Rogue")
    incoming("Heal/Rogue/350/5000/","Tank")
    emit("UNIT_HEALTH","target")
    UnitIsPlayer,UnitIsDeadOrGhost=nil,isDead
    assert(L:UnitGetIncomingHeals("party1")==230 and L:UnitGetIncomingHeals("party2")==350)
end)
check("heals delivered during death or disconnect do not revive on the next health event",function()
    reset()
    local stale=0
    for _,who in ipairs({"Tank","Rogue"}) do
        for _,state in ipairs({dead,offline}) do
            state[who]=true
            local unit=who=="Tank" and "party1" or "party2"
            emit("UNIT_FLAGS",unit)
            incoming("Heal/Tank/300/5000/","Rogue")
            tick(.005)
            stale=stale+bars.party1.amount
            state[who]=nil
            emit("UNIT_HEALTH",unit)
            tick()
            stale=stale+bars.party1.amount
            incoming("Healstop","Rogue")
            incoming("Heal/Tank/200/5000/","Rogue")
            tick(.005)
            assert(bars.party1.amount==200,"fresh post-revival heal suppressed")
            incoming("Healstop","Rogue")
        end
    end
    dead.Tank=true
    incoming("GrpHeal/250/5000/Tank/Me/","Rogue")
    dead.Tank=nil
    tick(.005)
    assert(bars.player.amount==250 and bars.party1.amount==0 and stale==0,"stale group or single: "..stale)
end)
check("a roster swap before its event cannot revive a late heal or resurrection",function()
    local leaked,fresh=0,0
    for _,case in ipairs({"caster","recipient","group","resurrection","local"}) do
        reset()
        emit("PARTY_MEMBERS_CHANGED")
        incoming("Heal/Tank/61/2000/","Rogue")
        assert(L:UnitGetIncomingHeals("party1")==61)
        incoming("Healstop","Rogue")
        names.party1,names.party2="Rogue","Tank"
        if case=="caster" then offline.Rogue=true
        elseif case~="resurrection" then dead.Tank=true end
        if case=="local" then
            sent={}
            CastSpellByName("Flash","party2")
            emit("SPELLCAST_START","Flash",2500)
            if next(sent) or L.sender.healing then leaked=leaked+1 end
            emit("SPELLCAST_INTERRUPTED")
        elseif case=="group" then
            incoming("GrpHeal/150/2000/Tank/Me/","Rogue")
            assert(L:UnitGetIncomingHeals("player")==150)
        elseif case=="resurrection" then
            incoming("Resurrection/Tank/","Rogue")
        else
            incoming("Heal/Tank/150/2000/","Rogue")
        end
        dead.Tank,offline.Rogue=case=="resurrection",nil
        emit("PARTY_MEMBERS_CHANGED")
        if L:UnitGetIncomingHeals("party2")~=0 or L:UnitHasIncomingResurrection("party2") then
            leaked=leaked+1
        end
        incoming("Healstop","Rogue")
        dead.Tank=nil
        emit("UNIT_HEALTH","party2")
        incoming("Heal/Tank/207/2000/","Rogue")
        if L:UnitGetIncomingHeals("party2")==207 then fresh=fresh+1 end
        incoming("Healstop","Rogue")
        names.party1,names.party2="Tank","Rogue"
    end
    emit("PARTY_MEMBERS_CHANGED")
    assert(leaked==0 and fresh==5,"stale="..leaked.." fresh="..fresh)
end)
check("a party pet can receive a heal through a live alias without transferring it to its replacement",function()
    reset()
    local same,player,life=UnitIsUnit,UnitIsPlayer,UnitIsDeadOrGhost
    names.target,names.partypet1,names.pet="Wolf","Wolf","Bear"
    UnitIsPlayer=function(u) return u~="target" and not string.find(u,"pet") end
    UnitIsUnit=function(a,b) return a==b or a=="target" and b=="partypet1" end
    incoming("Heal/Wolf/260/3000/","Rogue")
    local preview=L:UnitGetIncomingHeals("target")
    UnitIsDeadOrGhost=function(u) return u=="target" or u=="partypet1" end
    emit("UNIT_FLAGS","target")
    UnitIsDeadOrGhost=life
    local revived=L:UnitGetIncomingHeals("partypet1")
    incoming("Heal/Wolf/270/3000/","Rogue")
    incoming("Heal/Bear/275/3000/","Tank")
    incoming("Heal/Me/290/3000/","Rogue")
    emit("UNIT_PET","party1")
    local kept=L:UnitGetIncomingHeals("pet")==275 and L:UnitGetIncomingHeals("player")==290
    local replaced=L:UnitGetIncomingHeals("partypet1")
    emit("UNIT_PET","player")
    local mine=L:UnitGetIncomingHeals("pet")
    UnitIsUnit,UnitIsPlayer=same,player
    names.target,names.partypet1,names.pet="Tank",nil,nil
    assert(kept and preview==260 and revived==0 and replaced==0 and mine==0,preview.."/"..revived.."/"..replaced.."/"..mine)
end)
check("pet lane retains unambiguous heals but never impersonates a party member",function()
    reset()
    local isDead=UnitIsDeadOrGhost
    names.partypet1,names.pet="Wolf","Rogue"
    UnitIsPlayer=function(u) return not string.find(u,"pet") end
    incoming("Heal/Wolf/220/5000/","Tank")
    incoming("Heal/Rogue/310/5000/","Tank")
    incoming("Heal/Tank/435/5000/","Rogue")
    emit("PARTY_MEMBERS_CHANGED")
    local pet=L:UnitGetIncomingHeals("partypet1")
    local ambiguous=L:UnitGetIncomingHeals("pet")
    UnitIsDeadOrGhost=function(unit) return unit=="pet" or unit=="partypet1" end
    emit("UNIT_HEALTH","pet")
    emit("UNIT_HEALTH","partypet1")
    UnitIsPlayer,UnitIsDeadOrGhost=nil,isDead
    local kept=L:UnitGetIncomingHeals("party1")==435 and L:UnitGetIncomingHeals("party2")==310
    local expired=L:UnitGetIncomingHeals("partypet1")==0
    names.pet,names.partypet1=nil,nil
    assert(pet==220 and ambiguous==0 and kept and expired)
end)
check("offline party names and two identical pet names cannot revive a stale heal",function()
    reset()
    names.pet="Rogue"
    incoming("Heal/Rogue/250/3000/","Tank")
    offline.Rogue=true
    emit("PARTY_MEMBER_DISABLE","party2")
    offline.Rogue=nil
    emit("PARTY_MEMBER_ENABLE","party2")
    local stale=L:UnitGetIncomingHeals("party2")
    names.pet,names.partypet1="Wolf","Wolf"
    incoming("Heal/Wolf/260/3000/","Tank")
    local duplicate=L:UnitGetIncomingHeals("pet")+L:UnitGetIncomingHeals("partypet1")
    emit("UNIT_PET","party1")
    names.pet=nil
    local inherited=L:UnitGetIncomingHeals("partypet1")
    names.partypet1=nil
    assert(stale==0 and duplicate==0 and inherited==0,stale.."/"..duplicate.."/"..inherited)
end)
check("discard malformed messages, expire inactive entries",function()
    reset()
    for _,msg in ipairs({"Heal/Tank/-300/5000/","Heal/Tank/300/1e99/","Heal/Tank/1000/-1/","Heal/Tank/1e99/3000/",false}) do
        incoming(msg)
    end
    assert(not L:HasAny())
    incoming("Heal/Tank/300/1000/")
    incoming("Healdelay/500/")
    now=now+1
    tick()
    assert(bars.party1.amount==300)
    now=now+.5
    tick()
    assert(bars.party1.amount==0 and not DFUI.activeScripts.HealPredictPoller)
end)
check("cancel after STOP, echo from prior cast and repeated startup",function()
    reset()
    local before=CastSpellByName
    if L.Start then L:Start() end
    assert(before==CastSpellByName)
    sent={}
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    tick()
    assert(bars.party1.amount==800 and table.getn(sent)==1)
    emit("SPELLCAST_STOP")
    emit("SPELLCAST_INTERRUPTED")
    assert(bars.party1.amount==0 and table.getn(sent)==2 and sent[2][2]=="Healstop")
    CastSpellByName("Flash","party2")
    emit("SPELLCAST_START","Flash",2500)
    incoming(sent[1][2],"Me")
    incoming(sent[2][2],"Me")
    tick()
    assert(bars.party2.amount==800 and bars.party1.amount==0)
    emit("SPELLCAST_FAILED")
    assert(bars.party2.amount==0 and table.getn(sent)==4)
end)
check("one input cannot be reused by an unobserved cast",function()
    reset()
    for _,ending in ipairs({"SPELLCAST_STOP","SPELLCAST_FAILED","SPELLCAST_INTERRUPTED"}) do
        sent={}
        CastSpellByName("Flash","party1")
        emit("SPELLCAST_START","Flash",2500)
        emit(ending)
        local count=table.getn(sent)
        emit("SPELLCAST_START","Flash",2500)
        local leaked=L:HasAny() or table.getn(sent)~=count
        emit("SPELLCAST_INTERRUPTED")
        assert(not leaked,ending.." reused old target")
    end
end)
check("synchronous start, rejected repeat and failed inputs",function()
    reset()
    sent={}
    synchronous="SPELLCAST_START"
    local a,b,c=CastSpellByName("Flash","party2")
    synchronous="SPELLCAST_FAILED"
    CastSpellByName("Flash","party1")
    synchronous=nil
    local valid=L:UnitGetIncomingHeals("party2")==800 and table.getn(sent)==1
    emit("SPELLCAST_STOP")
    synchronous="SPELLCAST_FAILED"
    CastSpellByName("Flash","party1")
    synchronous=nil
    emit("SPELLCAST_START","Flash",2500)
    local leaked=L:HasAny()
    emit("SPELLCAST_INTERRUPTED")
    assert(a==3 and not b and c==7 and valid and not leaked)
end)
check("a synchronous failure after its own START cancels that cast",function()
    reset()
    for _,fn in ipairs({function() CastSpellByName("Flash","party1") end,
                         function() UseAction(17) end}) do
        sent={}
        synchronous="startedThenFailed"
        fn()
        synchronous=nil
        local canceled=not L:HasAny() and table.getn(sent)==2 and sent[2][2]=="Healstop"
        emit("SPELLCAST_INTERRUPTED")
        assert(canceled,"own failure mistaken for a rejected repeat")
    end
end)
check("action slot synchronous and delayed START use the current self-cast flag",function()
    reset()
    sent={}
    synchronous="SPELLCAST_START"
    local a,b,c=UseAction(17,nil,true)
    synchronous=nil
    local selfHeal=L:UnitGetIncomingHeals("player")
    emit("SPELLCAST_STOP")
    UseAction(17)
    emit("SPELLCAST_START","Flash",2500)
    local other=L:UnitGetIncomingHeals("party1")
    emit("SPELLCAST_STOP")
    assert(a==3 and not b and c==7 and selfHeal==800 and other==800 and table.getn(sent)==4)
end)
check("own HoTs bind the completed cast and discard rejected or stale attempts",function()
    reset()
    local R,seen=DFUI.Raid,{}
    function R:WatchHotAction() return true end
    function R:IsHot(name) return name=="Renew" end
    function R:LocalHot(name,target) table.insert(seen,name.."/"..target) end
    CastSpellByName("Renew","party1")
    emit("SPELLCAST_STOP")
    CastSpellByName("Regrowth","party2")
    emit("SPELLCAST_START","Regrowth",2000)
    names.target="Me"
    emit("SPELLCAST_STOP")
    names.target="Tank"
    CastSpellByName("Rejuvenation","party1")
    emit("SPELLCAST_FAILED")
    emit("SPELLCAST_STOP")
    CastSpellByName("Renew","party1")
    now=now+2
    emit("SPELLCAST_STOP")
    synchronous="SPELLCAST_STOP"
    UseAction(18,nil,true)
    synchronous=nil
    UseAction(18)
    emit("SPELLCAST_STOP")
    R.WatchHotAction,R.IsHot,R.LocalHot=nil,nil,nil
    assert(table.concat(seen,",")=="Renew/Tank,Regrowth/Rogue,Renew/Me,Renew/Tank",table.concat(seen,","))
end)
check("player death before health and delayed stop",function()
    reset()
    sent={}
    CastSpellByName("Flash","party2")
    emit("SPELLCAST_START","Flash",2500)
    tick()
    emit("PLAYER_DEAD")
    local active=L:HasAny() or bars.party2.amount~=0 or L.sender.healing
    emit("SPELLCAST_STOP")
    incoming("Heal/Me/300/2000/")
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    local late=L:HasAny() or L.sender.healing
    emit("PLAYER_ALIVE")
    assert(not late,"late start from or to the dead player")
    incoming("Heal/Me/300/2000/")
    assert(L:UnitGetIncomingHeals("player")==300,"revived recipient still blocked")
    incoming("Healstop")
    assert(not active and table.getn(sent)==2 and sent[2][2]=="Healstop")
end)
check("the submitted recipient dies or disconnects before start",function()
    for _,state in ipairs({"dead","offline"}) do
        reset()
        sent={}
        CastSpellByName("Flash","party1")
        local status=state=="dead" and dead or offline
        status.Tank=true
        emit("SPELLCAST_START","Flash",2500)
        status.Tank=nil
        local published=L:HasAny() or L.sender.healing or next(sent)
        emit("SPELLCAST_INTERRUPTED")
        assert(not published,state.." recipient was advertised")
    end
end)
check("retire a local direct heal once on confirmed death or disconnect",function()
    local failures=0
    for _,ev in ipairs({"UNIT_HEALTH","UNIT_FLAGS","PARTY_MEMBER_DISABLE","RAID_ROSTER_UPDATE"}) do
        reset()
        sent={}
        CastSpellByName("Flash","party1")
        emit("SPELLCAST_START","Flash",2500)
        tick(.005)
        assert(bars.party1.amount==800)
        local status=(ev=="UNIT_FLAGS" or ev=="RAID_ROSTER_UPDATE") and dead or offline
        status.Rogue=true
        emit(ev,"party2")
        assert(table.getn(sent)==1 and L.sender.healing and bars.party1.amount==800,"unrelated unit canceled heal")
        status.Tank=true
        emit(ev,"party1")
        local stopped=not L.sender.healing and bars.party1.amount==0 and table.getn(sent)==2 and sent[2][2]=="Healstop"
        emit("SPELLCAST_DELAYED",500)
        emit("SPELLCAST_INTERRUPTED")
        emit("SPELLCAST_STOP")
        if not stopped or table.getn(sent)~=2 then failures=failures+1 end
    end
    assert(failures==0,failures.." missing or repeated remote heal cancellations")
end)
check("action slot retains the submitted target across synchronous retargeting",function()
    reset()
    sent={}
    local valid=true
    for i=1,2 do
        names.target="Tank"
        retarget="Rogue"
        if i==1 then synchronous="SPELLCAST_START" end
        local a,b,c=UseAction(17)
        synchronous,retarget=nil,nil
        if i==2 then emit("SPELLCAST_START","Flash",2500) end
        if a~=3 or b or c~=7 or L:UnitGetIncomingHeals("party1")~=800 or
            L:UnitGetIncomingHeals("party2")~=0 then valid=false end
        emit("SPELLCAST_INTERRUPTED")
    end
    assert(valid and table.getn(sent)==4)
end)
check("outgoing casts do not advertise a pet or NPC heal on a namesake teammate",function()
    reset()
    local oldPlayer,oldTarget=UnitIsPlayer,SpellIsTargeting
    names.pet="Tank"
    UnitIsPlayer=function(u) return u~="pet" and u~="target" end
    SpellIsTargeting=function() return true end
    sent={}
    local leaked=false
    for i=1,4 do
        if i==1 then CastSpellByName("Flash","pet")
        elseif i==2 then CastSpellByName("Flash")
        elseif i==3 then CastSpellByName("Flash","party1") SpellTargetUnit("pet")
        else UseAction(17) end
        emit("SPELLCAST_START","Flash",2500)
        if L:HasAny() or next(sent) then leaked=true end
        emit("SPELLCAST_INTERRUPTED")
    end
    names.pet="Wolf"
    sent={}
    CastSpellByName("Flash","pet")
    emit("SPELLCAST_START","Flash",2500)
    local valid=L:UnitGetIncomingHeals("pet")==800 and table.getn(sent)==1
    emit("SPELLCAST_INTERRUPTED")
    names.pet,UnitIsPlayer,SpellIsTargeting=nil,oldPlayer,oldTarget
    assert(valid and not leaked)
end)
check("hostile names do not receive or remove party heals",function()
    reset()
    incoming("Heal/Tank/350/2000/")
    local isDead=UnitIsDeadOrGhost
    UnitCanAttack=function(_,u) return u=="target" end
    local active=L:UnitGetIncomingHeals("target")
    UnitIsDeadOrGhost=function(u) return u=="target" end
    emit("UNIT_HEALTH","target")
    UnitCanAttack,UnitIsDeadOrGhost=nil,isDead
    assert(active==0 and L:UnitGetIncomingHeals("party1")==350)
end)
check("one broken frame cannot interrupt a cancellation or keep the poller awake",function()
    reset()
    sent={}
    local original,paint=DFUI.Raid.Predict,bars.player.SetPrediction
    local function bad() error("fixture paint fault") end
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    tick()
    local before=table.getn(reports)
    DFUI.Raid.Predict,bars.player.SetPrediction=bad,bad
    local ok=pcall(emit,"SPELLCAST_INTERRUPTED")
    DFUI.Raid.Predict,bars.player.SetPrediction=original,paint
    assert(ok and table.getn(reports)==before+2 and not DFUI.activeScripts.HealPredictPoller)
    assert(bars.party1.amount==0 and sent[2][2]=="Healstop")
    incoming("Heal/Tank/333/1250/")
    tick()
    assert(raid.amount==333)
end)
check("vanished explicit recipient never falls back to an unrelated target",function()
    reset()
    sent={}
    CastSpellByName("Flash","raid10")
    emit("SPELLCAST_START","Flash",2500)
    local leaked=L:HasAny() or next(sent)
    emit("SPELLCAST_INTERRUPTED")
    assert(not leaked)
end)
check("a failed send cannot block immediate local cancellation",function()
    reset()
    local send=SendAddonMessage
    local before=table.getn(reports)
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    tick()
    SendAddonMessage=function() error("fixture channel unavailable") end
    local ok=pcall(emit,"SPELLCAST_STOP")
    SendAddonMessage=send
    assert(ok and table.getn(reports)==before+1 and not L:HasAny())
    assert(not L.sender.healing and bars.party1.amount==0)
end)
check("no extra stop after an on-time heal, only valid cast delays extend the deadline",function()
    reset()
    sent={}
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",1000)
    emit("SPELLCAST_DELAYED",500)
    emit("SPELLCAST_DELAYED",-50)
    emit("SPELLCAST_DELAYED")
    now=now+1.1
    tick()
    assert(bars.party1.amount==800)
    now=now+.4
    emit("SPELLCAST_STOP")
    assert(table.getn(sent)==2 and sent[2][2]=="Healdelay/500/" and bars.party1.amount==0)
end)
check("replacement cast and world transition clear previous targets even without STOP",function()
    reset()
    sent={}
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    tick()
    CastSpellByName("Flash","party2")
    emit("SPELLCAST_START","Flash",2500)
    tick()
    assert(bars.party1.amount==0 and bars.party2.amount==800 and sent[2][2]=="Healstop")
    incoming("Heal/Tank/200/2500/","Rogue")
    tick()
    emit("PLAYER_LEAVING_WORLD")
    local count=table.getn(sent)
    incoming("Heal/Tank/500/2500/","Rogue")
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    CastSpellByName("Flash","party2")
    emit("PLAYER_ENTERING_WORLD")
    assert(table.getn(sent)==count,"broadcast while outside the world")
    assert(not L:HasAny() and not L.sender.healing and not DFUI.activeScripts.HealPredictPoller)
    assert(bars.party1.amount==0 and bars.party2.amount==0)
    -- A stale queued target cannot be reused after zoning.
    emit("SPELLCAST_START","Flash",2500)
    assert(not L:HasAny())
    emit("SPELLCAST_STOP")
end)
check("a group cast uses one HealComm ledger through delay, replacement and cancellation",function()
    reset()
    local spell=({
        deDE="Gebet der Heilung",enUS="Prayer of Healing",esES="Rezo de curación",
        frFR="Prière de soins",koKR="치유의 기원",ruRU="Молитва исцеления",
        zhCN="治疗祷言",zhTW="治療禱言"
    })[GetLocale()]
    local cache=DFUI_PredictDB.Fixture.Me.heals
    cache[spell]={333}
    sent={}
    names.party3,names.party4="Mage","Druid"
    CheckInteractDistance=function(_,range) assert(range==4) return true end
    CastSpellByName(spell,"party1")
    emit("SPELLCAST_START",spell,1500)
    tick()
    -- HealComm-1.0 replaces the previous target for every single-target Heal.
    assert(table.getn(sent)==1,"group cast sent "..table.getn(sent).." packets")
    assert(sent[1][2]=="GrpHeal/333/1500/Me/Tank/Rogue/Mage/Druid/" and sent[1][3]=="PARTY")
    assert(bars.player.amount==333 and bars.party1.amount==333 and bars.party2.amount==333)
    assert(L:UnitGetIncomingHeals("party4")==333)
    dead.Rogue=true
    emit("UNIT_FLAGS","party2")
    dead.Rogue=nil
    assert(table.getn(sent)==1 and L.sender.healing=="GrpHeal" and L:UnitGetIncomingHeals("party4")==333,
        "one fallen recipient canceled the group")
    emit("SPELLCAST_DELAYED",600)
    assert(sent[2][2]=="GrpHealdelay/600/")
    now=now+1.5
    tick()
    assert(bars.player.amount==333 and bars.party1.amount==333)
    incoming("Heal/Tank/90/1000/","Other")
    emit("SPELLCAST_STOP")
    emit("SPELLCAST_INTERRUPTED")
    assert(table.getn(sent)==3 and sent[3][2]=="GrpHealstop")
    assert(bars.player.amount==0 and bars.party1.amount==90 and bars.party2.amount==0)
    incoming("Healstop","Other")
    assert(not L:HasAny() and not DFUI.activeScripts.HealPredictPoller)
    sent={}
    dead.Rogue,offline.Mage=true,true
    CheckInteractDistance=function(u) return u~="party4" end
    CastSpellByName(spell,"party1")
    emit("SPELLCAST_START",spell,1500)
    assert(sent[1][2]=="GrpHeal/333/1500/Me/Tank/")
    dead.Rogue,offline.Mage=nil,nil
    assert(L:UnitGetIncomingHeals("party2")==0 and L:UnitGetIncomingHeals("party3")==0)
    CastSpellByName("Flash","party2")
    emit("SPELLCAST_START","Flash",1000)
    assert(sent[2][2]=="GrpHealstop" and sent[3][2]=="Heal/Rogue/800/1000/")
    emit("SPELLCAST_DELAYED",100)
    emit("SPELLCAST_INTERRUPTED")
    assert(sent[4][2]=="Healdelay/100/" and sent[5][2]=="Healstop")
    assert(not L:HasAny())
    names.party3,names.party4,CheckInteractDistance=nil,nil,nil
end)
check("corrupt cache on one character and localized battleground",function()
    reset()
    DFUI_PredictDB.Fixture.Me="damaged"
    DFUI_PredictDB.Fixture.Alt={ver=2,heals={Flash={300}}}
    emit("PLAYER_ENTERING_WORLD")
    assert(type(DFUI_PredictDB.Fixture.Me.heals)=="table" and DFUI_PredictDB.Fixture.Alt.heals.Flash[1]==300)
    DFUI_PredictDB.Fixture.Me.heals.Flash={500}
    MAX_BATTLEFIELD_QUEUES=3
    GetBattlefieldStatus=function(i) if i==2 then return "active","Goulet des Warsong" end end
    sent={}
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",1000)
    assert(table.getn(sent)==1 and sent[1][3]=="BATTLEGROUND")
    emit("SPELLCAST_INTERRUPTED")
end)
check("late HealComm ownership retires only our sender and preserves foreign wrappers",function()
    reset()
    sent={}
    MAX_BATTLEFIELD_QUEUES=nil
    local before=CastSpellByName
    emit("ADDON_LOADED","Unrelated")
    assert(before==CastSpellByName and L.sender.enabled)
    CastSpellByName("Flash","party1")
    emit("SPELLCAST_START","Flash",2500)
    incoming("Heal/Tank/90/2000/","Rogue")
    tick(.005)
    assert(bars.party1.amount==590 and table.getn(sent)==1)
    local wrapped=function(...) return before(unpack(arg)) end
    CastSpellByName=wrapped
    ShaguTweaks={libpredict={}}
    emit("ADDON_LOADED","ShaguTweaks")
    assert(L.activeSender=="ShaguTweaks" and not L.sender.enabled and not L.prepareUnitCast and not next(L.sender.events))
    assert(CastSpellByName==wrapped and UseAction==castInput and CastSpell==noop and SpellTargetUnit==noop)
    assert(table.getn(sent)==2 and sent[2][2]=="Healstop" and bars.party1.amount==90)
    local first,second,third=CastSpellByName("Flash","party1")
    assert(first==3 and not second and third==7)
    emit("SPELLCAST_START","Flash",2500)
    emit("SPELLCAST_INTERRUPTED")
    assert(table.getn(sent)==2)
    incoming("Heal/Tank/120/1000/","Me")
    tick(.005)
    assert(bars.party1.amount==210)
end)
assert(failed==0,failed.." prediction cases failed")
