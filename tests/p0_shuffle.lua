-- Interleave health, auras, incoming heals, mouse-up and roster swaps.
-- The oracle follows the original player object, independent of DFUI tokens.
return function(sw,log,emit,tick,frames,units,hero,select)
    local R,F,bars=DFUI.Raid,DFUI.Focus,DFUI.predictBars
    local seed,count=tonumber(arg[7]) or 211,tonumber(arg[6]) or 300
    assert(count>=50 and seed>0 and seed<2147483647)
    -- At 600 steps we cross the idle panel warm-up delay. Let the real
    -- worker build a hidden tree while the roster continues to change.
    local visited={}
    function GetTalentTabInfo(tab) return "Test"..tab,"icon"..tab,0,"magefire" end
    function GetNumTalents() return 1 end
    function GetTalentInfo(tab,id)
        assert(id==1)
        visited[tab]=true
        return "Talent"..tab,"icon"..tab,1,1,0,5,nil,1
    end
    GetTalentPrereqs=noop
    function SetPortraitToTexture(texture,path) texture:SetTexture(path) end
    local start=seed
    local function pick(n)
        seed=math.mod(seed*48271,2147483647)
        return 1+math.mod(seed,n)
    end
    units.raid1=hero
    for i=2,40 do
        local o={name="R"..i,hp=930,id=string.format("0x%016X",100+i)}
        units["raid"..i]=o
        if sw then units[o.id]=o end
    end
    DFUI:SetTempDB("Raid","deficit",0)
    emit("RAID_ROSTER_UPDATE")
    tick()
    local icon
    for _,f in ipairs(frames) do
        if rawget(f,"parentUnit")=="target" and rawget(f,"debuffIndex")==1 then icon=f break end
    end
    assert(icon and R:Valid(R.units.raid40))
    local hits,released,aim,invalid,visits,switches=0,0,nil,0,{0,0,0},0
    local oldSpell,oldTarget=SpellIsTargeting,SpellTargetUnit
    function SpellIsTargeting() return true end
    function SpellTargetUnit(token) aim=units[token] hits=hits+1 end
    local function click(b,script)
        this,event,arg1=b,script,"LeftButton"
        b:GetScript(script)()
    end
    local function receive(text)
        emit("CHAT_MSG_ADDON","HealComm",text,"RAID",units.raid2.name)
    end
    local failures,problem=0,{}
    local step,alias,point,slot
    local function check(ok,msg)
        if ok then return end
        failures=failures+1
        problem[msg]=(problem[msg] or 0)+1
        if problem[msg]==1 then log("Mismatch",msg,step,alias,point,slot,start) end
    end
    for n=1,count do
        step=n
        local from,to=pick(38)+2,pick(38)+2
        while from==to do to=pick(38)+2 end
        local left,right="raid"..from,"raid"..to
        local unit,other=units[left],units[right]
        local current=unit
        select(unit)
        units.mouseover=unit
        emit("UPDATE_MOUSEOVER_UNIT")
        F:SetFocusUnit(left)
        alias=({left,"target","mouseover",unit.id})[pick(sw and 4 or 3)]
        point,slot=pick(3),pick(3)
        visits[point]=visits[point]+1
        local b=assert(R.units[left])
        local function match(c)
            return c and R:Valid(c) and c.lastLabel==unit.name and c.hp.val==unit.hp
                and bars.focus.val==unit.hp and bars.target.val==current.hp
        end
        unit.hp=pick(600)+190
        emit("UNIT_HEALTH",alias)
        check(match(b),"selected health")
        if pick(4)==1 then
            unit.dead=true
            emit("UNIT_FLAGS",alias)
            check(b.hp.val==0 and b.status and bars.focus.val==0 and bars.target.val==0,"death")
            unit.dead=nil
            emit("UNIT_FLAGS",alias)
            check(not b.status and match(b),"revival")
        end
        unit.poison=true
        emit("UNIT_AURA",alias)
        check(icon:IsShown(),"debuff")
        unit.poison=nil
        emit("UNIT_AURA",alias)
        check(not icon:IsShown() and not icon.timerStart,"dispel")
        receive("Heal/"..unit.name.."/113/2500/")
        tick(.005)
        check(b.hp.predictAmount==113 and bars.focus.predictAmount==113 and bars.target.predictAmount==113,"incoming")
        if pick(2)==1 then
            current=other
            switches=switches+1
            select(other)
            check((bars.target.predictAmount or 0)==0 and bars.focus.predictAmount==113,"target switch")
        end
        aim=nil
        click(b,"OnMouseDown")
        units[left],units[right]=other,unit
        -- The slot is already different before its roster event. A health
        -- update for the new occupant cannot paint over the old label.
        other.hp=pick(180)+800
        emit("UNIT_HEALTH",left)
        check(not R:Valid(b) and b.hp.val~=other.hp,"old label with new occupant health")
        if slot==1 then receive("Healstop") end
        if point==1 then click(b,"OnClick") end
        emit("RAID_ROSTER_UPDATE")
        if slot==2 then receive("Healstop") end
        if point==2 then click(b,"OnClick") end
        unit.hp=pick(600)+230
        emit("UNIT_HEALTH",right)
        tick(.005)
        if point==3 then click(b,"OnClick") end
        if aim or hits~=released then invalid=invalid+1 end
        check(not aim and hits==released,"stale click")
        released=hits
        local cell,peer=R.units[right],R.units[left]
        check(match(cell) and units[F:PredictionUnit()]==unit,"rebound health")
        check(R:Valid(peer) and peer.lastLabel==other.name and peer.hp.val==other.hp and
            (peer.hp.predictAmount or 0)==0,"recycled cell")
        if slot==3 then
            check(cell.hp.predictAmount==113 and bars.focus.predictAmount==113 and (bars.target.predictAmount or 0)==(current==unit and 113 or 0),
                "rebound prediction")
            receive("Healstop")
        end
        check((cell.hp.predictAmount or 0)==0 and (bars.focus.predictAmount or 0)==0
            and (bars.target.predictAmount or 0)==0,"heal cancelled")
        aim=nil
        click(cell,"OnMouseDown")
        click(cell,"OnClick")
        check(aim==unit and hits==released+1,"fresh click")
        released=hits
    end
    SpellIsTargeting,SpellTargetUnit=oldSpell,oldTarget
    for msg,n in pairs(problem) do log("Failures",msg,n) end
    log("Shuffle",start,count,visits[1],visits[2],visits[3],switches,invalid,released,failures)
    if count>=600 then
        assert(visited[1] and visited[2] and visited[3] and BLF_TalentFrame and
            not BLF_TalentFrame:IsShown(),"talent warm-up during roster changes")
        log("Shuffle warm-up","three hidden trees")
    end
    assert(visits[1]>0 and visits[2]>0 and visits[3]>0 and switches>0 and switches<count,"shuffle coverage")
    assert(failures==0 and invalid==0 and released==count,"raid shuffle failures")
    log("PASS: mixed raid roster and click timing",count)
end
