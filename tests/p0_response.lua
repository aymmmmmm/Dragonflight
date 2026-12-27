-- Count actual client API reads and draws. The simulated clock stays fixed
-- within each burst. Wall time in this harness is not a frame rate.
return function(sw,log,emit,tick,units,hero,select,verify)
    local R,C=DFUI.Raid,DFUI_Libs.libcast
    units.raid1=hero
    for i=2,40 do
        local o={name="M"..i,hp=950,id=string.format("0x%016X",100+i)}
        units["raid"..i]=o
        if sw then units[o.id]=o end
    end
    emit("RAID_ROSTER_UPDATE")
    select(units.raid40)
    DFUI.Focus:SetFocusUnit("raid40")
    tick()
    verify(R.active and R:Valid(R.units.raid40),"response roster not active")
    local counters,undo,order={},{},{}
    local function watch(owner,name)
        local original=assert(owner[name])
        table.insert(order,name)
        table.insert(undo,function() owner[name]=original end)
        owner[name]=function(...)
            counters[name]=(counters[name] or 0)+1
            return original(unpack(arg))
        end
    end
    for _,name in ipairs({"UnitIsUnit","UnitName","UnitExists","UnitHealth","UnitHealthMax",
        "GetNumRaidMembers","GetRaidRosterInfo","UnitDebuff","UnitBuff"}) do watch(_G,name) end
    for _,name in ipairs({"Update","Auras","Layout","RangeThreat"}) do watch(R,name) end
    watch(C,"Get")
    local function sample(label)
        local reads={}
        for _,k in ipairs(order) do table.insert(reads,k.."="..(counters[k] or 0)) end
        log("Response",label,table.concat(reads," "))
        local result=counters
        counters={}
        return result
    end
    for i=1,40 do
        local unit="raid"..i
        units[unit].hp=239+i
        emit("UNIT_HEALTH",unit)
        verify(R.units[unit].hp.val==239+i,"raid delayed "..unit)
    end
    local burst=sample("health40")
    verify(burst.Update==40 and not burst.Layout and not burst.Auras and not burst.RangeThreat,
        "single recipient caused collateral raid work")
    for i=1,40 do
        units.raid40.hp=500+i
        emit("UNIT_HEALTH","target")
    end
    local selected=sample("target40")
    verify(R.units.raid40.hp.val==540 and DFUI.predictBars.focus.val==540 and
        DFUI.predictBars.target.val==540,"lost selected unit aliases")
    verify(selected.Update==40 and not selected.Layout and not selected.Auras,"target burst did not isolate its raid cell")
    verify(selected.UnitIsUnit<800 and selected.UnitExists<1000,"target burst repeatedly scanned all 40 tokens")
    for i=1,40 do
        local id=sw and units["raid"..i].id or "n:"..units["raid"..i].name
        C:Set(id,"Spell",2000,"icon",1,false,not sw)
        C:Clear(id)
    end
    local spells=sample("casts40")
    verify(not spells.Layout and not spells.Update,"casts caused health draws")
    verify(spells.Get==2,"unrelated casts caused target lookups")
    for i=1,40 do emit("UNIT_AURA","raid"..i) end
    local events=sample("aura40")
    verify(not events.Layout,"aura burst relaid the roster")
    -- A player or pet alias may need another comparison, never a raid
    -- lookup for each event. This fixture has no visible subgroup.
    verify(not events.GetRaidRosterInfo and events.UnitIsUnit<=40*6,
        "aura aliases walked the roster")
    tick(.005)
    local draw=sample("first-draw")
    verify(draw.Auras==40 and not next(R.dirty),"lost or repeated raid aura draw")
    local paints=0
    local function track(label)
        local original=label.SetText
        table.insert(undo,function() label.SetText=original end)
        label.SetText=function(...)
            paints=paints+1
            return original(unpack(arg))
        end
    end
    for i=1,40 do
        local b=R.units["raid"..i]
        track(b.incoming)
        emit("CHAT_MSG_ADDON","HealComm","Heal/"..b.member.."/123/2500/","RAID","Caster"..i)
    end
    tick(.005)
    sample("heal40")
    verify(paints==40 and R.units.raid40.hp.predictAmount==123,"unmerged or late raid heal")
    paints=0
    for i=1,40 do
        emit("CHAT_MSG_ADDON","HealComm","Healstop","RAID","Caster"..i)
        verify(R.units["raid"..i].hp.predictAmount==0,"delayed cancellation "..i)
        verify(i==40 or R.units.raid40.hp.predictAmount==123,"unrelated cancellation "..i)
    end
    local cancels=sample("cancel40")
    log("Response","cancel-paints",paints)
    verify(paints==40 and not DFUI.activeScripts.HealPredictPoller,"unrelated raid redraws on cancellation")
    verify(cancels.UnitIsUnit<800 and cancels.UnitExists<1500,"full roster scan on cancellation")
    emit("CHAT_MSG_ADDON","HealComm","GrpHeal/222/2000/M2/M3/","RAID","M4")
    emit("CHAT_MSG_ADDON","HealComm","Heal/M5/333/20/","RAID","M6")
    emit("CHAT_MSG_ADDON","HealComm","Heal/M5/111/2000/","RAID","M7")
    tick(.005)
    verify(R.units.raid5.hp.predictAmount==444,"missing stacked predictions")
    tick(.025)
    verify(DFUI_Libs.libpredict:UnitGetIncomingHeals("raid5")==111,"expired heal counted")
    paints=0
    emit("CHAT_MSG_ADDON","HealComm","GrpHealstop","RAID","M4")
    verify(R.units.raid2.hp.predictAmount==0 and R.units.raid3.hp.predictAmount==0 and
        R.units.raid5.hp.predictAmount==111 and paints==3,"group and concurrent expiry")
    emit("CHAT_MSG_ADDON","HealComm","Healstop","RAID","M7")
    verify(R.units.raid5.hp.predictAmount==0 and not DFUI.activeScripts.HealPredictPoller,"expired ledger")
    for _,restore in ipairs(undo) do restore() end
    local member=units.target
    units.raid40,units.raid2=units.raid2,units.raid40
    verify(DFUI.ResolveToTrueUnit("target")=="raid2","lost identity before the roster event")
    units.party1=member
    verify(DFUI.ResolveToTrueUnit("target")=="party1","raid shortcut hid party binding")
    emit("RAID_ROSTER_UPDATE")
    tick()
    local b=R.units.raid2
    verify(R:Valid(b) and b.hp.val==540,"missing reordered member")
    for _,alias in ipairs({"party1",1,"1",false}) do
        member.offline=true
        emit("PARTY_MEMBER_DISABLE",alias or nil)
        verify(b.hp.val==0 and not DFUI.predictBars.target:IsShown(),"missed offline "..tostring(alias))
        member.offline=nil
        emit("PARTY_MEMBER_ENABLE",alias or nil)
        verify(b.hp.val==540 and DFUI.predictBars.target:IsShown(),"missed online "..tostring(alias))
    end
    units.party1=nil
    verify(DFUI.ResolveToTrueUnit("target")=="raid2","lost raid alias after party departure")
    -- One broken cell used to abort the rest of a group cancellation. Choose
    -- the first two cells in the iteration order used by the presenter.
    local key,bad=next(R.units)
    local _,good=next(R.units,key)
    emit("CHAT_MSG_ADDON","HealComm","GrpHeal/111/2500/"..bad.member.."/"..good.member.."/","RAID","Caster")
    tick(.005)
    verify(bad.hp.predictAmount==111 and good.hp.predictAmount==111,"group fault precondition")
    local report,draw,errors=DFUI.ReportError,bad.hp.SetPrediction,0
    DFUI.ReportError=function(_,_,err)
        if string.find(tostring(err),"cell failed") then errors=errors+1 end
    end
    bad.hp.SetPrediction=function() error("cell failed") end
    emit("CHAT_MSG_ADDON","HealComm","GrpHealstop","RAID","Caster")
    bad.hp.SetPrediction,DFUI.ReportError=draw,report
    verify(good.hp.predictAmount==0 and good.incoming:GetText()=="","broken cell blocked other cancellations")
    verify(errors==1 and not DFUI.activeScripts.HealPredictPoller,"unreported failure or runaway retry")
    verify(bad.hp.predictAmount==0 and bad.incoming:GetText()=="","failed cell kept its old prediction")
    emit("CHAT_MSG_ADDON","HealComm","Heal/"..bad.member.."/250/2500/","RAID","Caster")
    tick(.005)
    verify(bad.hp.predictAmount==250,"failed cell did not recover")
    emit("CHAT_MSG_ADDON","HealComm","Healstop","RAID","Caster")

    local db=DFUI.tempDB.Raid
    db.dragon,db.height,db.compact,db.tracking=true,42,false,false
    R:Layout()
    local first,second=R.units.raid3,R.units.raid4
    verify(first.layout.dragon and first.ready,"ready check fixture")
    local function optional(unit)
        if unit=="raid3" or unit=="party1" then error("broken optional API") end
        return "HEALER"
    end
    UnitGroupRolesAssigned=optional
    local valid,groups=pcall(R.Roster,R)
    verify(valid and groups[1][3].role=="NONE" and groups[1][4].role=="HEALER","optional role broke roster")
    UnitGroupRolesAssigned=function() return "HEALER" end
    verify(R:Roster()[1][3].role=="HEALER","optional role did not recover")
    UnitGroupRolesAssigned=nil
    R.readyUntil=true
    GetReadyCheckStatus=function() return "ready" end
    R:ReadyCheck()
    verify(first.ready:IsShown() and second.ready:IsShown(),"ready precondition")
    GetReadyCheckStatus=function(u) optional(u) return "waiting" end
    verify(pcall(R.ReadyCheck,R) and not first.ready:IsShown() and second.ready:IsShown(),"broken ready API blocked others")
    GetReadyCheckStatus=nil
    verify(pcall(R.ReadyCheck,R) and not second.ready:IsShown(),"removed ready API left stale icons")
    R.readyUntil=nil
    R:ReadyCheck()

    if sw then
        local distance=CheckInteractDistance
        CheckInteractDistance=noop
        local origin,others=0,0
        UnitPosition=function(u)
            if u=="player" then origin=origin+1 return 0,0,0 end
            others=others+1
            return 41,0,0
        end
        R:RangeThreat()
        log("Position",origin,others)
        verify(origin==1 and others==39 and first.rangeState=="far","redundant raid position queries")
        UnitPosition=function(u)
            if u=="player" then return 0,0,0 end
            if u=="raid3" then error("missing position") end
            if u=="raid4" then return "?",0,0 end
            return 40,0,0
        end
        verify(pcall(R.RangeThreat,R) and first.rangeState=="unknown" and second.rangeState=="unknown"
            and R.units.raid5.rangeState=="near","position failure broke other range checks")
        UnitPosition=function() error("missing player origin") end
        verify(pcall(R.RangeThreat,R) and R.units.raid5.rangeState=="unknown","failed origin retained stale range")
        CheckInteractDistance=UnitExists
        verify(pcall(R.RangeThreat,R) and first.rangeState=="near","lost native distance fallback")
        UnitPosition,CheckInteractDistance=nil,distance
    end
    -- The interval is virtual. Check what is submitted at each event and
    -- at the first rendering opportunity, including after a slow frame.
    do
        local bars=DFUI.predictBars
        local hp=bars.player
        local paint,hits=DFUI.PaintStatusBarPulse,0
        DFUI.PaintStatusBarPulse=function(bar,dt)
            if bar==hp then hits=hits+1 end
            return paint(bar,dt)
        end
        local function heal(text)
            emit("CHAT_MSG_ADDON","HealComm",text,"RAID","M6")
        end
        for _,ms in ipairs({5,10,17,33,67,100,167,250}) do
            -- Let prior animation and alert state retire before each burst.
            hero.hp=800
            emit("UNIT_HEALTH","player")
            tick(.4)
            hits=0
            for _,value in ipairs({800,150,650}) do
                hero.hp=value
                emit("UNIT_HEALTH","raid1")
                verify(hp.val==value and R.units.raid1.hp.val==value,"same event life "..ms)
            end
            heal("Heal/M40/321/1800/")
            for n=1,40 do emit("UNIT_AURA","raid"..n) end
            tick(ms/1000)
            verify(DFUI.lowHpWarnFrame:IsShown() and hits>0,"missing trough or damage on first frame "..ms)
            verify(not next(R.dirty) and b.hp.predictAmount==321 and bars.target.predictAmount==321
                and bars.focus.predictAmount==321,"missed first frame "..ms)
            heal("Healstop")
            verify(b.hp.predictAmount==0 and bars.target.predictAmount==0 and bars.focus.predictAmount==0
                and not DFUI.activeScripts.HealPredictPoller,"delayed cancellation "..ms)
            heal("Heal/M40/450/1800/")
            heal("Healstop")
            tick(.02)
            verify(not DFUI.lowHpWarnFrame:IsShown() and not DFUI.activeScripts.HealPredictPoller
                and b.hp.predictAmount==0 and bars.focus.predictAmount==0 and bars.target.predictAmount==0,
                "transient heal returned or warning stuck "..ms)
            log("FrameGap",ms,"health",hp.val,"pulses",hits,"cancelled",b.hp.predictAmount)
        end
        DFUI.PaintStatusBarPulse=paint
    end
    log("PASS: combat response counters",sw and "enhanced" or "stock")
end
