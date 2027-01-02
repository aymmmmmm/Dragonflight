-- A roster notification can precede the matching unit data. No second
-- notification, health event or normal five-cell polling pass is guaranteed.
local function recovery(sw,log,emit,tick,units,verify)
    if not GetTalentTabInfo then function GetTalentTabInfo() return nil end end
    local R=DFUI.Raid
    local info,exists=GetRaidRosterInfo,UnitExists
    local token="raid12"
    local member=units[token]
    local function roster() emit("RAID_ROSTER_UPDATE") tick(.016) end
    local function count()
        local n=0
        for i=1,40 do if R:Valid(R.units["raid"..i]) then n=n+1 end end
        return n
    end
    for _,mode in ipairs({"missing","stale","both","empty"}) do
        function GetRaidRosterInfo(i)
            if mode=="empty" or i==12 or (mode=="both" and i==19) then
                if mode=="stale" then return "Old",0,3 end
                return nil
            end
            return info(i)
        end
        roster()
        verify(not R.units[token],"bound incomplete roster "..mode)
        GetRaidRosterInfo=info
        tick(.016)
        verify(count()==40 and R.units[token].hp.val==member.hp,"unrecovered slot "..mode)
    end
    -- One half of a subgroup exchange can arrive before the other, with no
    -- second event. The displaced member can be different from either mover.
    do
        local settled=false
        function GetRaidRosterInfo(i)
            if i==6 then return UnitName("raid6"),0,1 end
            if settled and i==1 then return UnitName("raid1"),0,2 end
            return info(i)
        end
        roster()
        verify(count()==39 and R.missingSlots,"temporary six-member subgroup")
        local layout=R.units.raid2.layout
        for i=1,4 do tick(.25) end
        verify(R.units.raid2.layout==layout,"persistent overflow kept rebuilding")
        settled=true tick(.25)
        verify(count()==40 and not R.missingSlots,"subgroup exchange never recovered")
        GetRaidRosterInfo=info
        roster()
    end
    -- The headcount itself can be incomplete, even with every reported slot valid.
    local size=GetNumRaidMembers
    for _,n in ipairs({39,0}) do
        function GetNumRaidMembers() return n end
        roster()
        verify(count()==n and not R.units.raid40,"retained departed member "..n)
        GetNumRaidMembers=size
        tick(.016)
        verify(count()==40,"lost last slot after brief undercount "..n)
    end
    function GetNumRaidMembers() return 39 end
    roster()
    for i=1,12 do tick(.25) end
    verify(count()==39 and not R.units.raid40,"real departure was undone")
    GetNumRaidMembers=size
    emit("UNIT_HEALTH","raid40")
    tick(.016)
    verify(count()==40,"out-of-range notification did not recheck headcount")
    local reads,layouts=0,0
    local layout=R.Layout
    function R:Layout(...) layouts=layouts+1 return layout(self,unpack(arg)) end
    function GetRaidRosterInfo(i)
        if i==12 then reads=reads+1 return nil end
        return info(i)
    end
    roster()
    reads=0
    for i=1,30 do tick(.016) end
    verify(layouts==1 and reads>0 and reads<=5,"persistent hole is rebuilding or scanning every frame")
    GetRaidRosterInfo=info
    tick(.25)
    verify(count()==40 and layouts==2,"delayed roster recovery")
    R.Layout=layout
    do
        local cell=R.units[token]
        local geometry,oldHP=cell.layout,member.hp
        local targeting,cast,aimed=SpellIsTargeting,SpellTargetUnit
        function SpellIsTargeting() return true end
        function SpellTargetUnit(u) aimed=u end
        this,arg1=cell,"LeftButton"
        cell:GetScript("OnMouseDown")()
        cell.flash:SetText("stale")
        cell.auraRetry=GetTime()+10
        emit("PLAYER_LEAVING_WORLD")
        member.hp=137
        emit("PLAYER_ENTERING_WORLD")
        emit("RAID_ROSTER_UPDATE")
        tick(.016)
        verify(cell.layout==geometry and R:Valid(cell) and cell.hp.val==137,"zone geometry or health")
        verify(cell.flash:GetText()=="" and not cell.auraRetry and not R.dirty[cell],"stale zone feedback")
        this,arg1=cell,"LeftButton"
        cell:GetScript("OnClick")()
        verify(not aimed,"pre-zone press survived")
        SpellIsTargeting,SpellTargetUnit=targeting,cast
        member.hp=oldHP
        emit("PLAYER_LEAVING_WORLD")
        units.raid12,units.raid13=units.raid13,units.raid12
        emit("RAID_ROSTER_UPDATE")
        emit("PLAYER_ENTERING_WORLD")
        tick(.016)
        verify(R.units.raid12.layout~=geometry and R:Valid(R.units.raid12)
            and R.units.raid12.member==units.raid12.name,"reordered zone kept old unit")
        units.raid12,units.raid13=units.raid13,units.raid12
        roster()
    end
    if sw then
        local cell=R.units[token]
        local oldHP=member.hp
        -- Only the alias loses its name. The verified live raid token is sufficient.
        local name=UnitName
        function UnitName(u) if u~=member.id then return name(u) end end
        member.hp=91
        emit("UNIT_HEALTH",member.id)
        verify(cell.hp.val==91,"lost health on anonymous GUID")
        member.dead=true
        emit("UNIT_FLAGS",member.id)
        verify(cell.hp.val==0 and cell.status=="死亡","lost death on anonymous GUID")
        member.dead=nil
        member.hp=oldHP
        emit("UNIT_HEALTH",member.id)
        verify(cell.hp.val==oldHP and not cell.status,"lost revival on anonymous GUID")
        tick(.016)
        emit("UNIT_AURA",member.id)
        verify(R.dirty[cell],"lost aura on anonymous GUID")
        tick(.016)
        verify(not R.dirty[cell],"GUID aura did not paint")
        UnitName=name
        local function gap(event,alias)
            function UnitExists(u)
                if u==token then return true end
                return exists(u)
            end
            emit(event,alias or token)
            verify(not R:Valid(cell),"missing GUID accepted")
            UnitExists=exists
        end
        for _,dt in ipairs({.016,.033,.067,.100,.167,.250}) do
            member.hp=900
            emit("UNIT_HEALTH",token)
            member.hp=120
            gap("UNIT_HEALTH")
            verify(cell.hp.val==900,"unverified health")
            tick(dt)
            verify(cell.hp.val==120,"late GUID health "..dt)
        end
        -- A simultaneous roster notice must not downgrade a GUID-bound cell.
        function UnitExists(u)
            if u==token then return true end
            return exists(u)
        end
        member.hp=310
        emit("UNIT_HEALTH",token)
        roster()
        verify(not R:Valid(cell),"roster accepted a missing GUID")
        UnitExists=exists
        tick(.016)
        verify(R:Valid(cell) and cell.hp.val==310,"lost roster + health recovery")
        member.dead=true
        gap("UNIT_FLAGS")
        tick(.016)
        verify(cell.hp.val==0 and cell.status=="死亡","late GUID death")
        member.dead=nil
        member.hp=390
        gap("UNIT_HEALTH",member.id)
        tick(.016)
        verify(cell.hp.val==390 and not cell.status,"late GUID revival through alias")
        member.hp=100
        gap("UNIT_HEALTH")
        member.hp=720
        emit("UNIT_HEALTH",token)
        verify(cell.hp.val==720,"retry delayed newer event")
        tick(.016)
        verify(cell.hp.val==720,"stale retry replaced newer event")
        gap("UNIT_FLAGS")
        units[token]={name=member.name,id="0x000000000000AAAA",hp=73}
        tick(.016)
        emit("UNIT_HEALTH",member.id)
        verify(not R:Valid(cell) and cell.hp.val~=73,"retry painted a replacement")
        roster()
        verify(R:Valid(R.units[token]) and R.units[token].hp.val==73,"real rebind blocked")
        units[token].hp=74
        emit("UNIT_HEALTH",member.id)
        verify(R.units[token].hp.val==73,"late old GUID updated the new occupant")
        -- The replacement itself can arrive with a temporarily missing ID.
        units[token],member.hp=member,oldHP
        function UnitExists(u)
            if u==token then return true end
            return exists(u)
        end
        roster()
        verify(not R:Valid(R.units[token]),"unverified replacement accepted")
        UnitExists=exists
        tick(.016) tick(.016)
        verify(R:Valid(R.units[token]) and R.units[token].hp.val==oldHP,"confirmed replacement never rebound")
    end
    log("Recovery","roster and unit identity",sw and "enhanced" or "stock")
end

-- Compare live roster changes against a fresh layout, including flipped
-- coordinates. Neither the old plan nor an unrelated cell may be rewritten.
local function rosterGeometry(units,verify)
    local R,N,db=DFUI.Raid,DFUI.Tweaks,DFUI.tempDB.Raid
    local flow,center,combined,sort=db.flow,db.smartCenter,db.combineGroups,db.groupSortBy
    local sorts={"姓名","职责","团队名单"}
    local size=GetNumRaidMembers
    function GetNumRaidMembers() return 38 end
    for i,dir in ipairs(N.raidFlows) do
        db.flow,db.smartCenter,db.combineGroups=dir,true,false
        db.groupSortBy=sorts[1+math.mod(i-1,3)]
        R:Layout()
        for n=1,2 do
            local old=R.units.raid4.layout
            local name=old.raidRows[4].member.name
            local x,y=old.raidRows[17].x,old.raidRows[17].y
            units.raid4,units.raid38=units.raid38,units.raid4
            R:Layout(true)
            local fresh=R:Plan(db,R:Roster(),N:Own(58) and db.compact,N:Own(52) and db.headers,false)
            local actual=R.units.raid4.layout
            verify(old.raidRows[4].member.name==name and old.raidRows[17].x==x and old.raidRows[17].y==y,
                "roster rewrote a previous layout")
            verify(actual.width==fresh.width and actual.height==fresh.height and not R.units.raid39,
                "roster dimensions or stale unit")
            for j,c in ipairs(fresh.cells) do
                local b=R.cells[j]
                verify(b.unit==c.member.unit and b.member==c.member.name and b.cellX==c.x and b.cellY==c.y
                    and R:Valid(b) and R.membersByName[b.member]==b and (not b.guid or R.membersByGuid[b.guid]==b),
                    "roster geometry or binding "..i.."/"..j)
            end
        end
    end
    GetNumRaidMembers=size
    db.flow,db.smartCenter,db.combineGroups,db.groupSortBy=flow,center,combined,sort
    R:Layout()
end

-- An unreadable debuff must not keep other members in their old state.
local function auraRecovery(log,emit,tick,units,verify)
    local R=DFUI.Raid
    local old,report,draw=UnitDebuff,DFUI.ReportError,R.Auras
    local errors,calls,seen=0,0,{}
    local bad="raid12"
    DFUI.ReportError=function(self,context,err)
        if context=="Raid/Auras "..bad and string.find(tostring(err),"injected debuff",1,true) then
            errors=errors+1
        else report(self,context,err) end
    end
    function R:Auras(cell)
        draw(self,cell)
        seen[cell.unit]=true
    end
    function UnitDebuff(unit,i)
        if unit==bad then calls=calls+1 error("injected debuff") end
        return old(unit,i)
    end
    for i=1,40 do emit("UNIT_AURA","raid"..i) end
    tick(.016)
    local cell=R.units[bad]
    for i=1,40 do
        local u="raid"..i
        verify((seen[u] or false)==(u~=bad),"debuff error blocked "..u)
    end
    verify(R.dirty[cell] and calls==1 and errors==1,"lost debuff retry")
    tick(.016)
    verify(calls==2,"first retry delayed")
    local hp=units[bad].hp
    units[bad].hp=89
    emit("UNIT_HEALTH",bad)
    verify(cell.hp.val==89,"debuff error delayed health")
    units[bad].hp=hp
    emit("UNIT_HEALTH",bad)
    for i=1,20 do emit("UNIT_AURA",bad) tick(.016) end
    verify(calls<=5 and errors==1,"unbounded debuff errors")
    UnitDebuff=old
    tick(.12)
    verify(seen[bad] and not R.dirty[cell] and not cell.auraRetry,"debuff retry stuck")
    R.Auras,DFUI.ReportError=draw,report
    log("PASS: independent raid aura recovery",calls,errors)
end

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
    -- An unchanged roster still invalidates every cached aura before the
    -- first paint. Keep the same bindings and do not defer a live HP read.
    do
        local index,layout=R.units,R.cells[1].layout
        local hp,update,draw=units.raid40.hp,R.Update,R.Auras
        local paints,auras={},{}
        for i=1,40 do R.cells[i].auraCache={} end
        function R:Update(cell)
            if not next(paints) then
                for i=1,40 do
                    local b=R.cells[i]
                    verify(not b.auraCache and R.dirty[b],"incomplete roster invalidation "..i)
                end
            end
            paints[cell]=true
            return update(self,cell)
        end
        function R:Auras(cell)
            auras[cell]=true
            return draw(self,cell)
        end
        units.raid40.hp=137
        R:Layout(true)
        verify(R.units==index and R.units.raid40.hp.val==137,"late or rebound roster HP")
        R.Update=update
        tick(.016)
        R.Auras=draw
        for i=1,40 do
            local b=R.cells[i]
            verify(b.layout==layout and paints[b] and auras[b] and R:Valid(b),"stable roster cell "..i)
        end
        units.raid40.hp=hp
        emit("UNIT_HEALTH","raid40")
    end
    do
        local N,labels=DFUI.Tweaks,{}
        local mode,paint=DFUI:GetTempDB("Colors","statusTextMode"),N.TextColors
        function N:TextColors(unit,t,h,m)
            labels[unit]=t
            return paint(self,unit,t,h,m)
        end
        DFUI:SetTempDB("Colors","statusTextMode","生命渐变与资源色")
        emit("UNIT_HEALTH","player")
        emit("UNIT_HEALTH","target")
        N.TextColors=paint
        for _,unit in ipairs({"player","target"}) do
            local saved,colors={},{}
            for _,key in ipairs({"healthValue","healthPercent","manaValue","manaPercent"}) do
                local t=labels[unit][key]
                saved[t]=t.SetTextColor
                t.SetTextColor=function(self,r,g,b)
                    table.insert(colors,{self,r,g,b})
                    saved[self](self,r,g,b)
                end
            end
            emit("UNIT_HEALTH",unit)
            for t,write in pairs(saved) do t.SetTextColor=write end
            verify(table.getn(colors)==4,unit.." text color writes: "..table.getn(colors))
            local r,g,b,mr,mg,mb=N:StatusColors(UnitHealth(unit)/math.max(1,UnitHealthMax(unit)),DFUI.powerColors[UnitPowerType(unit)])
            for _,v in ipairs(colors) do
                local t=labels[unit]
                if v[1]==t.healthValue or v[1]==t.healthPercent then
                    verify(v[2]==r and v[3]==g and v[4]==b,unit.." raw health gradient")
                elseif mr then
                    verify(v[2]==mr and v[3]==mg and v[4]==mb,unit.." power color")
                end
            end
        end
        DFUI:SetTempDB("Colors","statusTextMode",mode)
    end
    do
        -- A bar hook can deliver a newer event before the original paint returns.
        local player,target=DFUI.predictBars.player,DFUI.predictBars.target
        local paint,draw=player.SetValue,DFUI.Typography.Bar
        local playerText,targetText
        function DFUI.Typography.Bar(v,p,text,percent,w,h,size,path,preview)
            if h==30 and w==119 then targetText=text end
            if v==DFUI.unitTexts.player.healthValue then playerText=text end
            return draw(v,p,text,percent,w,h,size,path,preview)
        end
        local saved=hero.hp
        function player:SetValue(hp,instant)
            self.SetValue=paint
            paint(self,hp,instant)
            hero.hp=650
            emit("UNIT_HEALTH","player")
        end
        hero.hp=150
        emit("UNIT_HEALTH","player")
        verify(player.val==650 and playerText and string.find(playerText,"^650"),"old player paint overwrote nested health")
        hero.hp=saved
        emit("UNIT_HEALTH","player")
        paint=target.SetValue
        function target:SetValue(hp,instant)
            self.SetValue=paint
            paint(self,hp,instant)
            units.target.dead=true
            emit("UNIT_FLAGS","target")
        end
        emit("UNIT_HEALTH","target")
        verify(target.val==0 and targetText=="","old target paint overwrote nested death")
        units.target.dead=nil
        emit("UNIT_FLAGS","target")
        DFUI.Typography.Bar=draw
        tick(.016)
    end
    do
        local token="raid12"
        local member,cell=units[token],R.units[token]
        local raw,optional=UnitExists,UnitGUID
        local reads=0
        function UnitExists(u) reads=reads+1 return raw(u) end
        verify(R:Valid(cell) and reads==1,"repeated existence check for live occupant")
        if sw then
            function UnitExists(u) if u==token then return true end return raw(u) end
            function UnitGUID(u) if u==token then return member.id end end
            verify(R:Valid(cell),"lost fallback GUID")
            function UnitGUID(u) return "0x000000000000FFFF" end
            verify(not R:Valid(cell),"wrong fallback GUID accepted")
        end
        UnitExists,UnitGUID=raw,optional
        local bar,old=cell.hp,member.hp
        local tint,paint=bar.fill.SetVertexColor,bar.Update
        local tinted,painted=0,0
        function bar.fill:SetVertexColor(r,g,b,a)
            tinted=tinted+1
            return tint(self,r,g,b,a)
        end
        function bar:Update() painted=painted+1 return paint(self) end
        member.hp=137
        emit("UNIT_HEALTH",token)
        verify(tinted==0 and painted==1 and bar.val_==137,"static raid tint or delayed paint")
        member.maximum=2000
        emit("UNIT_MAXHEALTH",token)
        verify(tinted==0 and painted==2 and bar.maxPainted==2000,"unchanged HP hid max change")
        member.dead=true
        emit("UNIT_FLAGS",token)
        verify(tinted>0 and bar.val_==0 and cell.status=="死亡","static tint hid death")
        local deathTint=tinted
        member.dead,member.hp,member.maximum=nil,old,nil
        emit("UNIT_HEALTH",token)
        verify(tinted>deathTint and not cell.status and bar.val_==old,"stale tint after revival")
        bar.fill.SetVertexColor,bar.Update=tint,paint
        tick(.016)
    end
    do
        -- A new event must rescan every slot even at the same timestamp.
        -- Additional readers may share that event's rows, never the next one's.
        local D=DFUI_Libs.libdebuff
        local original,snapshot=UnitDebuff,D.Snapshot
        local stack,forced,lookups,slots=0,0,0,0
        function UnitDebuff(u,i,filter)
            if u=="target" and i<=16 then
                slots=slots+1
                return "Test"..i,stack,"Magic"
            end
            return original(u,i,filter)
        end
        function D:Snapshot(u,id,force,fresh)
            if u=="target" then
                lookups=lookups+1
                if force then forced=forced+1 end
            end
            return snapshot(self,u,id,force,fresh)
        end
        for i=1,10 do
            stack=i
            emit("UNIT_AURA","target")
            local rows=snapshot(D,"target",DFUI_Libs.libunitscan:Guid("target"))
            verify(rows[16] and rows[16].stacks==i,"stale stack in shared snapshot")
        end
        UnitDebuff,D.Snapshot=original,snapshot
        verify(forced==10 and slots==160 and lookups<=30,"missed rescan or per-slot snapshot lookup")
        emit("UNIT_AURA","target")
        tick(.016)
    end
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
    do
        -- A single read must feed the bar and text. Keep zero distinct from the
        -- small positive value used by the texture and redraw every transition.
        local mana,maximum=UnitMana,UnitManaMax
        local value,reads,limits,tints=0,0,0,0
        local bar=DFUI.predictBars.target
        local color=bar.SetFillColor
        local draw,power=DFUI.Typography.Bar
        function DFUI.Typography.Bar(v,p,text,percent,w,h,size,path,preview)
            if w==119 and h==12 then power=text end
            return draw(v,p,text,percent,w,h,size,path,preview)
        end
        function bar:SetFillColor(r,g,b,a)
            tints=tints+1
            return color(self,r,g,b,a)
        end
        function UnitMana(u)
            if u=="target" then reads=reads+1 return value end
            return mana(u)
        end
        function UnitManaMax(u)
            if u=="target" then limits=limits+1 return 600 end
            return maximum(u)
        end
        for i=1,40 do
            units.raid40.hp=500+i
            value,power=math.mod(i,2)*i,nil
            emit("UNIT_HEALTH","target")
            verify(bar.val==500+i and R.units.raid40.hp.val==500+i and DFUI.predictBars.focus.val==500+i,
                "late health for selected focus")
            verify(power==tostring(value) or power==value.."/600","stale target power text")
        end
        DFUI.Typography.Bar=draw
        UnitMana,UnitManaMax,bar.SetFillColor=mana,maximum,color
        verify(reads==40 and limits==40 and tints==40,"redundant target samples or tint")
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
    do
        local info,reads=GetRaidRosterInfo,0
        local change="role"
        function GetRaidRosterInfo(i)
            reads=reads+1
            if change=="role" and i==40 then return UnitName("raid40"),0,8,nil,nil,nil,nil,nil,nil,"MAINTANK" end
            if change=="group" then
                if i==35 then return UnitName("raid35"),0,8 end
                if i==40 then return UnitName("raid40"),0,7 end
            end
            return info(i)
        end
        R:Layout(true)
        verify(reads==40 and R.units.raid40.role=="MAINTANK","last role change rescanned or skipped")
        local layout=R.units.raid40.layout
        change,reads="group",0
        R:Layout(true)
        verify(reads==40 and R.units.raid40.layout~=layout and R.units.raid40.role~="MAINTANK",
            "group change rescanned or skipped")
        GetRaidRosterInfo=info
        R:Layout(true)
    end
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
        local write,writes=first.SetAlpha,0
        first.SetAlpha=function(b,a) writes=writes+1 write(b,a) end
        R:RangeThreat()
        verify(writes==0,"unchanged range opacity rewritten")
        write(first,1)
        R:RangeThreat()
        verify(writes==1 and first:GetAlpha()==db.rangeAlpha/100,"range opacity did not recover")
        first.SetAlpha=write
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
    recovery(sw,log,emit,tick,units,verify)
    auraRecovery(log,emit,tick,units,verify)
    rosterGeometry(units,verify)
    log("PASS: combat response counters",sw and "enhanced" or "stock")
end
