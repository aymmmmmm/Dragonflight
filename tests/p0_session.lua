-- Long repeated sequence on the same loaded TOC. Use real health, aura,
-- prediction, click and cast callbacks. Elapsed steps include simulated stalls.
return function(count,log,emit,tick,frames,units,a,b,select,recv,bar,spell,sw,icon)
    local hp,raid=DFUI.predictBars.player,DFUI.Raid
    local hero=units.player
    local owners={}
    local function status(n)
        local events,updates,mouse=0,0,0
        for _,f in ipairs(frames) do
            if f.events then
                local keys={}
                for k in pairs(f.events) do
                    table.insert(keys,k)
                    events=events+1
                end
                if f:IsVisible() then
                    if f:GetScript("OnUpdate") then table.insert(keys,"OnUpdate") updates=updates+1 end
                    if f.mouse then table.insert(keys,"mouse") mouse=mouse+1 end
                end
                table.sort(keys)
                local state=table.concat(keys,",")
                if n==50 then owners[f]=state end
                assert(owners[f]==state,"registration drift "..tostring(f.source).." after "..n)
            end
        end
        collectgarbage(0)
        local heap=gcinfo()
        local mark=table.concat({table.getn(frames),events,updates,mouse},"/")
        log("Session",n,"objects/events/visible updates/visible mouse",mark,"KiB",heap)
        return mark,heap
    end
    local warm,baseline,released,aimed
    local oldSpell,oldTarget=SpellIsTargeting,SpellTargetUnit
    function SpellIsTargeting() return true end
    function SpellTargetUnit(token) released=released+1 aimed=UnitName(token) end
    local function button(cell,script)
        this,event,arg1=cell,script,"LeftButton"
        cell:GetScript(script)()
    end
    released=0
    assert(GetNumRaidMembers()==40 and count>=100 and math.mod(count,50)==0)
    for n=1,count do
        local previous=assert(raid.units.raid4)
        aimed=nil
        button(previous,"OnMouseDown")
        units.raid4,units.raid40=units.raid40,units.raid4
        emit("RAID_ROSTER_UPDATE")
        tick(.016)
        button(previous,"OnClick")
        assert(not aimed,"stale click "..n)
        local current=raid.units.raid4
        assert(raid:Valid(current) and current.lastLabel==UnitName("raid4"))
        button(current,"OnMouseDown")
        button(current,"OnClick")
        assert(aimed==current.lastLabel and released==n,"rebound click "..n)
        for _,v in ipairs({800,150,650}) do
            hero.hp=v
            emit("UNIT_HEALTH","player")
        end
        tick(.016)
        assert(hp.val==650 and DFUI.lowHpWarnFrame:IsShown(),"lost trough "..n)
        tick(.016)
        assert(not DFUI.lowHpWarnFrame:IsShown())
        select(a)
        a.poison=true
        emit("UNIT_AURA","target")
        assert(icon:IsShown() and icon.timerStart,"missing aura "..n)
        if sw then
            emit("UNIT_CASTEVENT",a.id,hero.id,"START",100,2000)
        else
            emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_BUFF",string.format(SPELLCASTOTHERSTART,a.name,spell))
        end
        assert(bar:IsShown() and bar.cast and bar.cast.name==spell,"lost cast "..n)
        select(b)
        assert(not bar:IsShown() and not icon:IsShown() and not icon.timerStart,"stale target "..n)
        a.poison=nil
        if sw then emit("UNIT_CASTEVENT",a.id,hero.id,"FAIL",100,0) end
        select(nil)
        recv("Heal/Hero/300/2500/")
        tick(.15)
        assert(hp.predictAmount==300,"lost prediction "..n)
        recv(math.mod(n,2)==0 and "Healstop" or "HealStop")
        assert(hp.predictAmount==0,"old prediction "..n)
        if math.mod(n,10)==0 then
            emit("PLAYER_LEAVING_WORLD")
            emit("PLAYER_ENTERING_WORLD")
        end
        tick(.75)
        tick(2.5)
        if math.mod(n,50)==0 then
            local mark,heap=status(n)
            warm,baseline=warm or mark,baseline or heap
            assert(mark==warm,"owners grew "..n.." "..warm.." -> "..mark)
            assert(heap<=baseline+128,"heap grew "..n.." "..baseline.." -> "..heap)
        end
    end
    SpellIsTargeting,SpellTargetUnit=oldSpell,oldTarget
    log("PASS: repeated encounters",count,"zones",count/10,"valid clicks",released)
end
