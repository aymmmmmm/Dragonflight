-- Mixed combat with only the named consumers enabled. All game APIs come
-- from tests/p0_encounter.lua, all handlers and frames come from the real TOC.
return function(sw,log,emit,tick,frames,verify,units,hero,tank,healer,a,b,on,select)
    local bars=DFUI.predictBars
    local R=DFUI.Raid
    local C,L=DFUI_Libs.libcast,DFUI_Libs.libpredict
    local function heal(msg) emit("CHAT_MSG_ADDON","HealComm",msg,"RAID","Priest") end
    local targetCast,tot,icon,ownIcon
    for _,frame in ipairs(frames) do
        if frame.parent==TargetFrame and rawget(frame,"Bind") then
            assert(not targetCast,"duplicate target cast")
            targetCast=frame
        end
        if rawget(frame,"parentUnit")=="target" and rawget(frame,"debuffIndex")==1 then icon=frame end
        if rawget(frame,"parentUnit")=="player" and rawget(frame,"debuffIndex")==1 then ownIcon=frame end
        if frame.parent==TargetofTargetFrame and rawget(frame,"fill") and frame:GetHeight()==13 then tot=frame end
    end
    verify((not not targetCast)==on.TargetCast,"target cast ownership")
    verify((not not DFUI.castbar)==on.Cast,"player cast ownership")
    verify((not not bars.player)==on.Player,"player bar ownership")
    verify((not not bars.target)==on.Target,"target bar ownership")
    verify((not not tot)==on.Mini,"target of target ownership")
    if on.Ui then DFUI:SetTempDB("Ui","lowHpThreshold",25) end
    if on.Assist then
        DFUI:SetTempDB("Assist","masterOn",true)
        DFUI:SetTempDB("Assist","safeHealth",true)
    end
    if on.Orbs then DFUI:SetTempDB("Orbs","showOrbs",true) end
    if on.TargetCast then DFUI:SetTempDB("TargetCast","showBar",true) end
    if on.Auras then DFUI:SetTempDB("Auras","playerDebuffs",true) end
    local spell="Test100"
    if not sw then
        local names={}
        for name,d in pairs(DFUI_Libs.spells) do
            if type(d.t)=="number" and d.t>=1500 then table.insert(names,name) end
        end
        table.sort(names)
        spell=assert(names[1])
    end
    local function start(o)
        if sw then emit("UNIT_CASTEVENT",o.id,tank.id,"START",100,1800)
        else
            local text=string.format(SPELLCASTOTHERSTART,o.name,spell)
            if o.npc then
                -- A namesake's player-channel message cannot start an NPC bar.
                emit("CHAT_MSG_SPELL_FRIENDLYPLAYER_BUFF",text)
                if on.TargetCast then verify(not targetCast:IsShown(),"player cast painted on NPC") end
                emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_BUFF",text)
            else emit("CHAT_MSG_SPELL_FRIENDLYPLAYER_BUFF",text) end
        end
    end
    local function stop(o)
        if sw then emit("UNIT_CASTEVENT",o.id,tank.id,"FAIL",100,0)
        else emit("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLINTERRUPTSELFOTHER,o.name,spell)) end
    end
    local function checkBars(n,stage)
        if on.Player then verify(bars.player.val==n,stage.." player") end
        if on.Target then verify(bars.target.val==n,stage.." target") end
        if on.Mini then verify(tot.val==n or n==0 and not tot:IsShown(),stage.." target of target") end
        if on.Focus then verify(bars.focus.val==n,stage.." focus") end
        if on.Raid then
            local cell=R.units.raid1
            verify(cell and R:Valid(cell) and cell.hp.val==n and (not not cell.status)==(n==0),stage.." raid")
        end
        if on.Orbs then verify(string.find(DFUI_HealthOrb.tipValue,"^"..n.." / 1000 "),stage.." orb") end
    end
    local function alert(want)
        if on.Ui then verify((not not DFUI.lowHpWarnFrame:IsShown())==want,"UI low health") end
        if on.Assist then verify((not not DFUIAssistDangerFlash:IsShown())==want,"Assist low health") end
    end
    local function prediction(n)
        if not on.HealPredict then
            verify(not L:HasAny() and not DFUI.activeScripts.HealPredictPoller,"disabled prediction")
            return
        end
        verify(L:UnitGetIncomingHeals("player")==n,"incoming heal ledger "..n)
        for _,slot in ipairs({"player","target","focus"}) do
            local bar=bars[slot]
            if bar then verify((bar.predictAmount or 0)==n,slot.." incoming heal "..n) end
        end
        if on.Raid then verify((R.units.raid1.hp.predictAmount or 0)==n,"raid prediction "..n) end
    end
    local function cancelled()
        if on.Cast then verify(not DFUI.castbar:IsShown(),"player cast not cleared") end
        if on.TargetCast then verify(not targetCast:IsShown(),"target cast not cleared") end
    end
    local function cycle(i)
        units.raid1,units.raid2,units.raid3=hero,tank,healer
        units.targettarget,hero.hp=hero,800
        emit("RAID_ROSTER_UPDATE")
        select(hero)
        if on.Focus then DFUI.Focus:SetFocusUnit("player") end
        emit("UNIT_HEALTH","player")
        tick(.03)
        checkBars(800,"initial")
        hero.hp=150
        emit("UNIT_HEALTH",i==1 and "target" or "raid1")
        tick(.03)
        checkBars(150,"low via alias")
        alert(true)
        emit("SPELLCAST_START","Test100",1800)
        start(hero)
        if on.Cast then verify(DFUI.castbar:IsShown(),"player cast missing") end
        if on.TargetCast then verify(targetCast:IsShown(),"target cast missing") end
        heal("Heal/Hero/230/2500/")
        tick(.005)
        prediction(230)
        emit("PLAYER_DEAD")
        checkBars(0,"early death")
        cancelled()
        heal("Heal/Hero/230/2500/")
        emit("UNIT_MANA","player")
        emit("UNIT_HEALTH","raid1")
        emit("SPELLCAST_CHANNEL_START",2500,"Drain")
        start(hero)
        tick(.25)
        checkBars(0,"stale sample")
        alert(false)
        cancelled()
        prediction(0)
        hero.hp=700
        emit(i==1 and "PLAYER_ALIVE" or "PLAYER_UNGHOST")
        tick(.03)
        checkBars(700,"revived")
        heal("Heal/Hero/100/2500/")
        tick(.005)
        prediction(100)
        heal("Healstop")
        prediction(0)
        select(a)
        if on.Auras then
            hero.poison=true
            emit("UNIT_AURA","raid1")
            verify(ownIcon and ownIcon:IsShown() and not icon:IsShown(),"standalone raid alias missed player or affected target")
            hero.poison=nil
            emit("UNIT_AURA","raid1")
            verify(not ownIcon:IsShown() and not ownIcon.timerStart and not ownIcon.cooldown:IsShown(),
                "standalone raid alias left the player debuff running")
            a.poison=true
            emit("UNIT_AURA","target")
            verify(icon and icon:IsShown(),"standalone target aura missing")
            a.poison=nil
            emit("UNIT_AURA","target")
            verify(icon and not icon:IsShown() and not icon.timerStart,"standalone dispel left the icon or timer")
        end
        start(a)
        if on.TargetCast then verify(targetCast:IsShown(),"NPC cast missing") end
        select(b)
        if on.TargetCast then verify(not targetCast:IsShown(),"same-name target inherited cast") end
        stop(a)
        if on.Target then verify(bars.target.val_==b.hp,"same-name target retained health") end
        select(hero)
        start(hero)
        emit("SPELLCAST_START","Test100",2500)
        emit("PLAYER_LEAVING_WORLD")
        heal("Heal/Hero/230/2500/")
        emit("SPELLCAST_START","Test100",2500)
        start(hero)
        cancelled()
        prediction(0)
        emit("PLAYER_ENTERING_WORLD")
        tick(.04)
        checkBars(700,"entry")
        cancelled()
        prediction(0)
        if not on.HealPredict then verify(not L.started and not L.sender.enabled,"prediction claimed sender") end
        if not on.TargetCast and not on.Nameplates then
            verify(not next(C.casts) and not next(C.listeners),"idle cast library collecting events")
        end
        if not on.Meter then verify(not DFUI.Meter.driver,"meter started") end
        if not on.Player then verify(not DFUI_Libs.libabsorb.started,"shield work without player") end
        if on.Player and on.Shield then
            verify(DFUIShieldMonitor and DFUIShieldMonitor.events.UNIT_COMBAT,"shield monitor not restored")
        end
        if on.Nameplates then verify(DFUI_Libs.libnameplate.driver,"standalone nameplates lost driver") end
    end
    for i=1,3 do cycle(i) end
    if sw and arg[3]=="Mini" then
        -- Simulate a role provider failing during a party health update,
        -- then unloading. Neither should freeze the member's actual health.
        units.raid1,units.raid2,units.raid3=nil,nil,nil
        units.party1,units.party2=tank,healer
        emit("PARTY_MEMBERS_CHANGED")
        tick()
        local badge=PartyMemberFrame1.dfPartyRole
        verify(badge and badge.dfRole=="HEALER","party role precondition")
        UnitGroupRolesAssigned=function(u)
            if u=="party1" then error("optional role unavailable") end
            return "TANK"
        end
        tank.hp=220
        emit("UNIT_HEALTH","party1")
        tick(.03)
        verify(bars.party1.val==220 and badge.dfRole=="NONE","role fault blocked party health")
        UnitGroupRolesAssigned=nil
        tank.hp=300
        emit("UNIT_HEALTH","party1")
        tick(.03)
        verify(bars.party1.val==300 and badge.dfRole=="NONE","missing provider blocked party health")
        UnitGroupRolesAssigned=function() return "TANK" end
        emit("PLAYER_ROLES_ASSIGNED")
        tick(.03)
        verify(badge.dfRole=="TANK","role badge did not recover")
    end
    log("Independent",arg[3],arg[5],"cycles",3)
end
