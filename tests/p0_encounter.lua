-- Loaded before the TOC by p0_boot. Only APIs and event delivery are simulated.
-- Drive the real health, player, target, party, casts and HealComm subscribers.
-- A spellbook hook can refresh the roster or the mouseover unit even
-- before the click leaves the Lua stack. Validate the final recipient.
local function castBinding(units,click,verify,log)
    local R=DFUI.Raid
    local cast,lookup,ctrl,db=CastSpellByName,GetSpellName,IsControlKeyDown,DFUI_CharacterDB
    local sw,over,option=SUPERWOW_VERSION,units.mouseover,DFUI.tempDB.SuperWoW.mouseoverCast
    local target,change
    DFUI_CharacterDB={raidClicks={ctrl={index=2,name="Heal",rank="Rank 1"}}}
    DFUI.tempDB.SuperWoW.mouseoverCast=true
    IsControlKeyDown=function() return true end
    CastSpellByName=function(name,unit)
        assert(name=="Heal(Rank 1)")
        target=units[unit]
    end
    GetSpellName=function()
        if change then change() end
        return "Heal","Rank 1"
    end
    local function fire(fn)
        target,change=nil,fn
        local button=R.units.raid6
        click(button,"OnMouseDown")
        click(button,"OnClick")
        change=nil
        return target
    end
    verify(fire()==units.raid6,"initial modified click")
    local function swap()
        units.raid6,units.raid7=units.raid7,units.raid6
        R:Layout()
    end
    local changed=fire(swap)
    verify(R:Valid(R.units.raid6) and R.units.raid6.member==units.raid6.name,"spell lookup refreshed grid")
    verify(fire()==units.raid6,"modified click after relayout")
    swap()
    local lost=fire(function() SUPERWOW_VERSION=nil end)
    SUPERWOW_VERSION=sw
    local slots=DFUI_CharacterDB.raidClicks
    local old=slots.ctrl
    local cleared=fire(function() slots.ctrl=nil end)
    slots.ctrl=old
    target,units.mouseover=nil,units.raid6
    change=function() units.mouseover=units.raid7 end
    SlashCmdList.DFUICAST("ctrl")
    local moved=target
    target,units.mouseover=nil,units.raid6
    change=function() units.mouseover={name=units.raid6.name,id=units.raid7.id} end
    SlashCmdList.DFUICAST("ctrl")
    local same=target
    units.mouseover=units.raid7
    target,change=nil,nil
    SlashCmdList.DFUICAST("ctrl")
    verify(target==units.raid7,"recovered mouseover")
    CastSpellByName,GetSpellName,IsControlKeyDown,DFUI_CharacterDB=cast,lookup,ctrl,db
    units.mouseover,DFUI.tempDB.SuperWoW.mouseoverCast=over,option
    verify(not changed and not lost and not cleared and not moved and not same,"stale modified click or mouseover")
    log("Raid binding","reorder, extension loss, unbind, changed and same-name mouseover")
end

-- 40 人团队里，按下格子后、松开之前收到名单通知。成员和位置都没有变时，
-- 第一次操作必须提交一次；换人、离队、预览、编辑和身份不明时必须取消。
local function stablePress(units,sw,emit,tick,click,verify,log)
    local R,db=DFUI.Raid,DFUI.tempDB.Raid
    local aim,cursor,target,mouseover=SpellIsTargeting,SpellTargetUnit,TargetUnit,SetMouseoverUnit
    local feedback,selected=db.feedback,units.target
    local got,sent,pending=nil,0,false
    local function submit(u) got,sent=units[u],sent+1 end
    function SpellIsTargeting() return pending end
    function SpellTargetUnit(u) submit(u) end
    function TargetUnit(u) submit(u) end
    DFUI:SetTempDB("Raid","feedback",true)
    tick()
    local spells={{"select",false},{"cursor",true}}
    local notices={{"RAID_ROSTER_UPDATE"},{"PARTY_MEMBERS_CHANGED"},{"PARTY_LEADER_CHANGED"},
        {"PARTY_LOOT_METHOD_CHANGED"},{"UNIT_NAME_UPDATE","raid9"},{"UNIT_PET","raid9"}}
    local lost,doubled=0,0
    -- 每次都换一个格子，避免前一次的结果影响后一次。
    for i,notice in ipairs(notices) do
        for _,spell in ipairs(spells) do
            for _,frames in ipairs({1,3}) do
                local token="raid"..(i+10)
                local cell=R.units[token]
                pending,got,sent=spell[2],nil,0
                click(cell,"OnMouseDown")
                for n=1,frames do
                    emit(notice[1],notice[2])
                    tick()
                end
                click(cell,"OnClick")
                if got~=units[token] then
                    lost=lost+1
                    log("Lost press",notice[1],spell[1],frames)
                elseif sent~=1 then doubled=doubled+1 end
                got,sent=nil,0
                click(cell,"OnMouseDown")
                click(cell,"OnClick")
                verify(got==units[token] and sent==1,"press after "..notice[1])
            end
        end
    end
    log("Stable presses","lost",lost,"repeated",doubled)
    verify(lost==0 and doubled==0,"roster notice cancelled a valid press")

    -- 伤害数字与名单通知的先后顺序不影响显示时长。
    for i,notice in ipairs(notices) do
        for order=1,2 do
            local token="raid"..(i*2+order+18)
            local cell=R.units[token]
            if order==2 then emit(notice[1],notice[2]) end
            emit("UNIT_COMBAT",token,"WOUND","",123)
            if order==1 then emit(notice[1],notice[2]) end
            tick() tick()
            verify(R.feedback[cell] and cell.flash:GetText()=="-123","damage number lost after "..notice[1].." "..order)
        end
    end
    tick(.4)
    emit("RAID_ROSTER_UPDATE")
    tick(.5)
    for i=21,32 do
        local cell=R.units["raid"..i]
        verify(not R.feedback[cell] and cell.flash:GetText()=="","damage number outlived 0.8 seconds")
    end

    -- 换位后，数字不能留在新成员的格子里。
    emit("UNIT_COMBAT","raid12","WOUND","",123)
    units.raid12,units.raid33=units.raid33,units.raid12
    emit("RAID_ROSTER_UPDATE")
    tick()
    verify(not R.feedback[R.units.raid12] and R.units.raid12.flash:GetText()=="","damage number moved to the new member")
    units.raid12,units.raid33=units.raid33,units.raid12
    emit("RAID_ROSTER_UPDATE")
    tick()

    -- 稳定名单不重建格子，血量、状态和光环仍按最新数据显示。
    do
        local cell,unit=R.units.raid30,units.raid30
        local hides,binds,plans=0,0,0
        local oldPlan,index,names,ids=R.Plan,R.units,R.membersByName,R.membersByGuid
        R.Plan=function(...) plans=plans+1 return oldPlan(unpack(arg)) end
        local hide,skin,draw=cell.Hide,R.Skin,R.Auras
        cell.Hide=function(...) hides=hides+1 return hide(unpack(arg)) end
        R.Skin=function(...) binds=binds+1 return skin(unpack(arg)) end
        local aura
        R.Auras=function(self,b) if b==cell then aura=true end return draw(self,b) end
        local old=unit.hp
        for n=1,10 do
            unit.hp,aura=300+n,nil
            emit("RAID_ROSTER_UPDATE")
            tick()
            verify(cell.hp.val==300+n and aura,"stable cell stopped refreshing")
        end
        unit.offline=true
        emit("RAID_ROSTER_UPDATE")
        tick()
        verify(cell.hp.val==0 and cell.status=="离线","stable cell missed offline")
        unit.offline=nil
        emit("RAID_ROSTER_UPDATE")
        tick()
        verify(cell.hp.val==310 and not cell.status,"stable cell missed online")
        cell.Hide,R.Skin,R.Auras=hide,skin,draw
        unit.hp=old
        R.Plan=oldPlan
        verify(plans==0 and R.units==index and R.membersByName==names and R.membersByGuid==ids,
            "stable roster rebuilt plan or indices")
        log("Stable roster","hides",hides,"rebuilds",binds,"plans",plans)
        verify(hides==0 and binds==0,"stable roster was rebuilt")
    end

    -- 悬停：成员没变时保留，换人后解除，不能转给新成员。
    do
        local over
        if sw then SetMouseoverUnit=function(u) over=u end end
        local option=DFUI.tempDB.SuperWoW.mouseoverCast
        DFUI.tempDB.SuperWoW.mouseoverCast=true
        local cell=R.units.raid12
        click(cell,"OnEnter")
        for _,notice in ipairs(notices) do
            emit(notice[1],notice[2])
            tick()
            verify(R.hover==cell and (not sw or over=="raid12"),"hover lost after "..notice[1])
        end
        units.raid12,units.raid33=units.raid33,units.raid12
        emit("RAID_ROSTER_UPDATE")
        tick()
        verify(not R.hover and not over,"hover moved to the new member")
        units.raid12,units.raid33=units.raid33,units.raid12
        emit("RAID_ROSTER_UPDATE")
        tick()
        DFUI.tempDB.SuperWoW.mouseoverCast=option
    end

    -- 下面每种变化都不能提交旧操作，恢复后重新点击必须可用。
    local last=units.raid40
    local count,hidden=GetNumRaidMembers,0
    local function swap(x,y) units[x],units[y]=units[y],units[x] end
    local function roster() emit("RAID_ROSTER_UPDATE") tick() end
    local muted=R.editorMuted
    local cases={
        {"swap",function() swap("raid12","raid34") roster() end,function() swap("raid12","raid34") roster() end},
        {"swap back between notices",function() swap("raid12","raid34") roster() swap("raid12","raid34") roster() end},
        -- 离队后客户端把最后一名成员补到空出的编号。
        {"leave",function()
            hidden,units.gone=1,units.raid12
            units.raid12,units.raid40=last,nil
            roster()
        end,function()
            hidden,units.raid12,units.raid40,units.gone=0,units.gone,last,nil
            roster()
        end},
        {"preview",function() DFUI.ShowRaidPreview(40) end,function() DFUI.HideRaidPreview() end},
        {"preview closed",function() DFUI.ShowRaidPreview(40) DFUI.HideRaidPreview() end},
        {"preview with notice",function() emit("RAID_ROSTER_UPDATE") DFUI.ShowRaidPreview(40) tick() DFUI.HideRaidPreview() roster() end},
        {"editor",function() R:SetEditorMuted(true) end,function() R:SetEditorMuted(false) end},
        {"editor closed",function() R:SetEditorMuted(true) roster() R:SetEditorMuted(false) roster() end},
        {"collapse",function() DFUI:SetTempDB("Raid","collapsed",true) tick() end,
            function() DFUI:SetTempDB("Raid","collapsed",false) tick() end},
        {"world",function() emit("PLAYER_ENTERING_WORLD") tick() end},
        {"setting",function() DFUI:SetTempDB("Raid","clickOnDown",true) roster() end,
            function() DFUI:SetTempDB("Raid","clickOnDown",false) tick() end},
    }
    if sw then
        -- 名字和编号相同，但 GUID 不同。
        local pressed=units.raid12
        local twin={name=pressed.name,hp=700,id="0x00000000000000F1"}
        table.insert(cases,{"same name, new guid",function()
            emit("UNIT_COMBAT","raid12","WOUND","",123)
            units.raid12=twin
            roster()
            local cell=R.units.raid12
            verify(R:Valid(cell) and not R.feedback[cell] and cell.hp.val==700,"new guid was not rebound")
        end,
            function() units.raid12=pressed roster() end})
    else
        -- 普通客户端没有 GUID，团队里有重名时无法确认身份。
        local other,name=units.raid35,units.raid35.name
        table.insert(cases,{"namesakes",function() swap("raid12","raid35") roster() end,
            function() swap("raid12","raid35") other.name=name roster() end,
            function() other.name=units.raid12.name roster() end})
        local pressed=units.raid12
        table.insert(cases,{"namesake left",function()
            units.raid12,units.raid35={name=pressed.name,hp=700},{name="Late",hp=500} roster()
        end,function() units.raid12,units.raid35,other.name=pressed,other,name roster() end,
            function() other.name=pressed.name roster() end})
    end
    function GetNumRaidMembers() return count()-hidden end
    for _,case in ipairs(cases) do
        for _,spell in ipairs(spells) do
            if case[4] then case[4]() end
            local cell=R.units.raid12
            pending,got,sent=spell[2],nil,0
            click(cell,"OnMouseDown")
            case[2]()
            click(cell,"OnClick")
            verify(sent==0,"stale "..spell[1].." submitted after "..case[1])
            if case[3] then case[3]() end
            got,sent=nil,0
            click(R.units.raid12,"OnMouseDown")
            click(R.units.raid12,"OnClick")
            verify(got==units.raid12 and sent==1,"press unavailable after "..case[1])
        end
    end
    GetNumRaidMembers=count
    verify(not R.editorMuted==not muted,"editor state leaked")

    -- 真实换位时，没有移动的成员仍保留按压；换位的两格立即换绑。
    pending,got,sent=false,nil,0
    local cell=R.units.raid20
    click(cell,"OnMouseDown")
    swap("raid12","raid34")
    roster()
    click(cell,"OnClick")
    verify(got==units.raid20 and sent==1,"bystander press lost during a swap")
    verify(R:Valid(R.units.raid12) and R:Valid(R.units.raid34) and R.units.raid12.lastLabel==units.raid12.name,"swap was delayed")
    swap("raid12","raid34")
    roster()

    SpellIsTargeting,SpellTargetUnit,TargetUnit,SetMouseoverUnit=aim,cursor,target,mouseover
    units.target=selected
    DFUI:SetTempDB("Raid","feedback",feedback)
    tick()
    log("Changed roster",table.getn(cases),"cancelled changes")
end

return function(mode,log)
    local sw=string.find(mode,"enhanced")~=nil
    local hero={name="Hero",hp=800}
    local tank,healer={name="Tank",hp=530},{name="Priest",hp=610}
    local a,b={name="Warden",hp=81,npc=true},{name="Warden",hp=62,npc=true}
    local units={player=hero}
    local cursor,spellTarget=nil,SpellTargetUnit
    function SpellTargetUnit(...)
        if cursor then return cursor(unpack(arg)) end
        return spellTarget(unpack(arg))
    end
    local rejected,castByName=nil,CastSpellByName
    function CastSpellByName(...)
        if rejected then return rejected(unpack(arg)) end
        return castByName(unpack(arg))
    end
    SPELLCASTOTHERSTART="%s begins to cast %s."
    SPELLINTERRUPTSELFOTHER="You interrupt %s's %s."
    local function guid(o) return o and o.id end
    for i,o in ipairs({hero,tank,healer,a,b}) do
        o.id=string.format("0x%016X",i)
        if sw then units[o.id]=o end
    end
    if sw then
        SUPERWOW_VERSION="fixture"
        function SpellInfo(id) return "Test"..id,nil,"spelltexture" end
        SetMouseoverUnit=noop
    end
    if sw and arg[2]=="isolated" and arg[3]=="Mini" then
        UnitGroupRolesAssigned=function() return "HEALER" end
    end
    function UnitName(u) return units[u] and units[u].name end
    function UnitExists(u) if units[u] then return true,sw and guid(units[u]) or nil end end
    function UnitIsUnit(x,y) return units[x] and units[x]==units[y] end
    function UnitIsPlayer(u) return units[u] and not units[u].npc and not units[u].pet end
    function UnitDebuff(u,i)
        if units[u] and units[u].poison and i==1 then return "Poison",3,"Poison" end
    end
    UnitPlayerControlled=UnitIsPlayer
    function UnitIsConnected(u) return units[u] and not units[u].offline end
    function UnitIsDeadOrGhost(u) return units[u] and units[u].dead end
    UnitIsDead=UnitIsDeadOrGhost
    function CooldownFrame_SetTimer(cd,start,duration,enabled)
        if enabled==1 and duration and duration>0 then cd:Show() else cd:Hide() end
    end
    function UnitHealth(u) return units[u] and units[u].hp or 0 end
    function UnitHealthMax(u) return units[u] and (units[u].maximum or (units[u].npc and 100 or 1000)) or 0 end
    function UnitCanAttack(x,y) return units[y] and units[y].npc end
    function UnitCanAssist(x,y) return UnitIsPlayer(y) end
    UnitIsEnemy,UnitIsFriend,UnitIsVisible=UnitCanAttack,UnitCanAssist,UnitExists
    function UnitReaction(x,y) return UnitCanAttack(x,y) and 2 or 5 end
    function UnitClassification() return "normal" end
    function GetNumPartyMembers() return units.party1 and 2 or 0 end
    local raidSize=3
    function GetNumRaidMembers() return units.raid1 and raidSize or 0 end
    function GetRaidRosterInfo(i)
        local n=UnitName("raid"..i)
        if n then return n,0,math.ceil(i/5),60,"Mage","MAGE","Durotar",true,nil,nil end
    end
    UnitInRaid,UnitInParty,UnitIsTapped,UnitIsTappedByPlayer,UnitIsPartyLeader,GetGuildInfo=noop,noop,noop,noop,noop,noop
    sin,cos,abs,max,min=math.sin,math.cos,math.abs,math.max,math.min
    return function(emit,tick,frames,verify,on,restart)
        local bars=DFUI.predictBars
        local hp,target=bars.player,bars.target
        local function waitPoll() for i=1,8 do tick() end end
        local function select(o)
            units.target=o
            emit("PLAYER_TARGET_CHANGED")
        end
        local function recv(msg) emit("CHAT_MSG_ADDON","HealComm",msg,"PARTY","Priest") end
        if restart then return restart.play(emit,tick,frames,select,a,b,hero) end
        if arg[2]=="isolated" then
            return dofile("tests/p0_independent.lua")(sw,log,emit,tick,frames,verify,units,hero,tank,healer,a,b,on,select)
        end
        DFUI:SetTempDB("Ui","lowHpThreshold",25)
        DFUI:SetTempDB("Assist","safeHealth",true)
        if arg[5]=="shuffle" then
            raidSize=40
            return dofile("tests/p0_shuffle.lua")(sw,log,emit,tick,frames,units,hero,select)
        end
        if arg[5]=="response" then
            raidSize=40
            return dofile("tests/p0_response.lua")(sw,log,emit,tick,units,hero,select,verify)
        end
        if DFUI.castbar and DFUI_Libs.libpredict.sender.enabled then
            local handle=DFUI.castbar:GetScript("OnEvent")
            local setup
            for i=1,10 do
                local key,value=debug.getupvalue(handle,i)
                if key=="Setup" then setup=value break end
            end
            assert(setup)
            emit("SPELLCAST_START","Bolt",2500)
            rejected=function() emit("SPELLCAST_FAILED") end
            CastSpellByName("Flash")
            rejected=nil
            verify(setup.state.casting and setup.label=="Bolt","a rejected second input canceled the player bar")
            emit("SPELLCAST_FAILED")
            verify(not setup.state.casting and setup.state.mode=="hold","a real cast failure was ignored")
        end
        local pulse=DFUI.PaintStatusBarPulse
        local hits=0
        DFUI.PaintStatusBarPulse=function(bar,dt)
            if bar==hp then hits=hits+1 end
            return pulse(bar,dt)
        end
        for _,v in ipairs({800,150,650}) do
            hero.hp=v
            emit("UNIT_HEALTH","player")
        end
        tick()
        verify(hp.val==650 and DFUI.lowHpWarnFrame:IsShown(),"same-frame trough or final value lost")
        verify(hits>0,"damage feedback lost")
        tick()
        verify(not DFUI.lowHpWarnFrame:IsShown(),"recovered but still low")
        hero.dead=true
        emit("PLAYER_DEAD")
        verify(hp.val==0 and hp.val_==0,"player dead before health update")
        hero.dead,hero.hp=nil,700
        emit("PLAYER_ALIVE")
        verify(hp.val==700 and hp.val_==700,"player alive")
        do
            -- Full HP can remain visible to the API through the death event.
            local hide=DFUI:GetTempDB("Player","frameHide")
            hero.hp=1000
            DFUI:SetTempDB("Player","frameHide",true)
            verify(not PlayerFrame:IsShown(),"full idle player was not hidden")
            emit("PLAYER_DEAD")
            verify(PlayerFrame:IsShown() and hp.val==0,"auto-hide concealed death before health changed")
            emit("UNIT_MANA","player")
            verify(PlayerFrame:IsShown() and hp.val==0,"power change revived the stale full-health bar")
            emit("PLAYER_ALIVE")
            verify(not PlayerFrame:IsShown() and hp.val==1000,"auto-hide did not reset on full resurrection")
            units.mouseover,hero.dead=hero,true
            emit("UNIT_FLAGS","mouseover")
            verify(PlayerFrame:IsShown() and hp.val==0,"auto-hide missed death through an alias")
            hero.dead=nil
            emit("PLAYER_UNGHOST")
            verify(not PlayerFrame:IsShown(),"auto-hide did not resume on unghost")
            hero.hp=950
            emit("UNIT_HEALTH","mouseover")
            verify(PlayerFrame:IsShown(),"auto-hide missed damage through an alias")
            local resting,reads=IsResting,0
            IsResting=function() reads=reads+1 return resting() end
            for i=1,40 do
                hero.hp=950-i
                emit("UNIT_HEALTH","player")
            end
            IsResting=resting
            verify(reads==0,"health events replayed unchanged status effects")
            units.mouseover,hero.hp=nil,700
            DFUI:SetTempDB("Player","frameHide",hide)
            emit("UNIT_HEALTH","player")
        end
        do
            -- Some clients only announce one of several tokens for the same
            -- unit. Neither event order nor a matching name is a substitute.
            select(hero)
            local before=hits
            local alert,critical=DFUI.Assist.Alert,0
            DFUI.Assist.Alert=function(...) critical=critical+1 end
            for _,v in ipairs({800,150,650}) do
                hero.hp=v
                emit("UNIT_HEALTH","target")
            end
            tick()
            verify(hp.val==650 and target.val==650,"selected self alias lost health")
            verify(hits>before and DFUI.lowHpWarnFrame:IsShown(),"selected self lost trough or damage pulse")
            verify(critical==1,"selected self alert missing or duplicated")
            tick()
            verify(not DFUI.lowHpWarnFrame:IsShown(),"selected self alert lingered")
            units.mouseover={name="Hero",hp=45}
            hero.hp=620
            emit("UNIT_HEALTH","mouseover")
            verify(hp.val==650 and target.val==650,"same name repainted player")
            units.mouseover=hero
            emit("UNIT_HEALTH","mouseover")
            verify(hp.val==620 and target.val==620,"mouseover alias lost self health")
            units.mouseover=nil
            hero.hp=700
            emit("UNIT_HEALTH","player")
            DFUI.Assist.Alert=alert
        end
        do
            local alert,critical=DFUI.Assist.Alert,0
            DFUI.Assist.Alert=function() critical=critical+1 end
            hero.maximum=3000
            emit("UNIT_MAXHEALTH","target")
            emit("UNIT_MAXHEALTH","player")
            tick()
            verify(critical==1 and DFUIAssistDangerFlash:IsShown() and DFUI.lowHpWarnFrame:IsShown(),
                "max health change missed or duplicated the warning")
            hero.maximum=nil
            emit("UNIT_MAXHEALTH","player")
            tick()
            verify(not DFUIAssistDangerFlash:IsShown() and not DFUI.lowHpWarnFrame:IsShown(),
                "max health recovery left a warning")
            hero.hp=150
            emit("UNIT_HEALTH","player")
            tick()
            emit("PLAYER_DEAD")
            tick() -- the client may still return the last nonzero health here
            verify(not DFUI.lowHpWarnFrame:IsShown() and not DFUIAssistDangerFlash:IsShown(),
                "dead player flashed on stale health")
            verify(target.val_==0,"self target missed death before flags")
            emit("UNIT_MAXHEALTH","target")
            emit("UNIT_HEALTH","player")
            tick(.02)
            verify(critical==2 and not DFUI.lowHpWarnFrame:IsShown() and not DFUIAssistDangerFlash:IsShown(),
                "unchanged health after death re-armed the warning")
            verify(target.val_==0 and hp.val_==0,"stale health revived a self alias")
            emit("PLAYER_ALIVE")
            tick()
            verify(target.val_==hero.hp and hp.val_==hero.hp,"self target missed revival without unit health")
            verify(critical==3 and DFUIAssistDangerFlash:IsShown() and DFUI.lowHpWarnFrame:IsShown(),
                "resurrection without health event did not restore the warning")
            emit("PLAYER_LEAVING_WORLD")
            emit("UNIT_HEALTH","player")
            tick()
            verify(not DFUI.lowHpWarnFrame:IsShown() and not DFUIAssistDangerFlash:IsShown(),
                "world transition redisplayed the old warning")
            emit("PLAYER_ENTERING_WORLD")
            tick()
            verify(critical==4 and DFUI.lowHpWarnFrame:IsShown() and DFUIAssistDangerFlash:IsShown(),
                "health warning did not resume on entry")
            hero.dead=true
            emit("UNIT_FLAGS","player")
            verify(not DFUIAssistDangerFlash:IsShown(),"death flags left a critical alert running")
            hero.dead,hero.hp=nil,700
            emit("PLAYER_UNGHOST")
            tick()
            DFUI.Assist.Alert=alert
        end
        units.party1,units.party2=tank,healer
        emit("PARTY_MEMBERS_CHANGED")
        do
            local function mini(parent,height)
                for _,f in ipairs(frames) do
                    if f.parent==parent and rawget(f,"fill") and f:GetHeight()==height then return f end
                end
            end
            local pet,tot=mini(PetFrame,19),mini(TargetofTargetFrame,13)
            verify(pet and tot,"mini bars available")
            if pet and tot then
                -- No native update function or extra UNIT_HEALTH is supplied.
                units.pet={name="Scout",hp=805}
                emit("UNIT_PET","player")
                verify(pet:IsShown() and pet.val_==805,"pet join without health delta")
                select(units.pet)
                units.pet.hp=447
                emit("UNIT_HEALTH","target")
                verify(pet.val==447,"pet target alias")
                units.pet.dead=true
                emit("UNIT_FLAGS","pet")
                verify(pet.val_==0,"dead pet with nonzero raw health")
                units.pet={name="Scout",hp=777}
                emit("UNIT_PET","player")
                verify(pet.val_==777,"rebound pet inherited a bar")
                units.pet=nil
                emit("UNIT_PET","player")
                verify(not pet:IsShown() or pet.val_==0,"departed pet")
                select(a)
                units.targettarget=tank
                emit("UNIT_TARGET","target")
                verify(tot:IsShown() and tot.val_==tank.hp,"target of target acquisition")
                tank.hp=322
                emit("UNIT_HEALTH","party1")
                verify(tot.val==322,"target of target party alias")
                tank.dead=true
                emit("UNIT_FLAGS","targettarget")
                verify(not tot:IsShown() or tot.val_==0,"dead target of target")
                tank.dead,tank.hp=nil,530
                emit("UNIT_FLAGS","targettarget")
                verify(tot:IsShown() and tot.val_==530,"revived target of target")
                units.targettarget=healer
                emit("UNIT_TARGET","target")
                verify(tot.val_==healer.hp,"target of target rebound")
                units.targettarget=hero
                emit("UNIT_TARGET","target")
                emit("PLAYER_DEAD")
                verify(not tot:IsShown() or tot.val_==0,"self target of target missed death")
                emit("PLAYER_ALIVE")
                verify(tot:IsShown() and tot.val_==hero.hp,"self target of target missed revival")
                units.targettarget=nil
                select(nil)
                verify(not tot:IsShown(),"departed target of target")
            end
        end
        select(tank)
        do
            local F=DFUI.Focus
            F:SetFocusUnit("party2")
            verify(F:PredictionUnit()=="party2" and bars.focus.val_==healer.hp,"focus click before first paint")
            F:SetFocusUnit("player")
            tick()
            hero.poison=true
            emit("PLAYER_AURAS_CHANGED")
            verify(DFUIFocusFrame._dfDebuffs[1]:IsShown(),"self focus missed player aura")
            hero.poison=nil
            emit("PLAYER_AURAS_CHANGED")
            verify(not DFUIFocusFrame._dfDebuffs[1]:IsShown(),"self focus missed player dispel")
            hero.dead=true
            emit("PLAYER_DEAD")
            verify(bars.focus.val_==0,"self focus missed death")
            hero.dead=nil
            emit("PLAYER_ALIVE")
            verify(bars.focus.val_==hero.hp,"self focus missed revival")
            select(hero)
            recv("Heal/Hero/225/3000/")
            tick(.02)
            verify(hp.predictAmount==225,"self incoming heal before death")
            emit("PLAYER_DEAD")
            verify(hp.predictAmount==0 and target.val_==0 and bars.focus.val_==0,"self focus stale at death")
            recv("Heal/Hero/225/3000/")
            tick(.25)
            verify(hp.predictAmount==0 and target.predictAmount==0 and bars.focus.predictAmount==0
                and bars.focus.val_==0,"late heal or focus poll revived stale data")
            select(tank)
            verify(target.val_==tank.hp,"pending self death leaked into unrelated target")
            emit("PLAYER_ALIVE")
            tick(.005)
            verify(hp.predictAmount==0 and bars.focus.val_==hero.hp,"late heal replayed on revival")
            recv("Healstop")
            if sw then
                local previous=UnitExists
                local null
                function UnitExists(u)
                    if u=="target" and units.target then return true,null end
                    return previous(u)
                end
                for _,id in ipairs({"","0x0000000000000000",0}) do
                    null=id
                    select(a)
                    F:SetFocusUnit("player")
                    F:SetFocusUnit("target")
                    select(b)
                    local token=F:GetFocus()
                    verify(token=="player","placeholder ID switched focus to a namesake "..tostring(id))
                    verify(not DFUI_Libs.libunitscan:Guid("target"),"placeholder accepted "..tostring(id))
                    emit("UNIT_CASTEVENT",id,hero.id,"START",100,2000)
                    verify(not DFUI_Libs.libcast.casts[id],"cast accepted placeholder "..tostring(id))
                    emit("UNIT_CASTEVENT",id,hero.id,"FAIL",100,0)
                end
                local optional=UnitGUID
                null="0x0000000000000000"
                UnitGUID=function(u) return guid(units[u]) end
                select(a)
                F:SetFocusUnit("target")
                local token,focus=F:GetFocus()
                verify(token=="target" and focus==a.id,"missing GUID API fallback")
                select(b)
                verify(F:PredictionUnit()==a.id,"GUID API lost focus after same-name switch")
                UnitGUID=optional
                UnitExists=previous
                select(tank)
            end
        end
        DFUI.Focus:SetFocusUnit("party1")
        verify(DFUI.Focus:PredictionUnit()=="party1" and bars.focus.val_==tank.hp,
            "new focus is clickable before displaying its health")
        tick()
        local scanner=DFUI_Libs.libtipscan:GetScanner("dfui_focus")
        function scanner:NumLines() return tank.poison and 1 or 0 end
        local label=CreateFrame("FontString",scanner:GetName().."TextLeft1",UIParent,"GameFontNormal")
        local sting=({zhCN="毒蛇钉刺",zhTW="毒蛇釘刺",enUS="Serpent Sting",deDE="Schlangenbiss",
            frFR="Morsure de serpent",esES="Aguijón de serpiente",ruRU="Укус змеи",koKR="독사 쐐기"})[GetLocale()]
        assert(DFUI_Libs.libdebuff:GetDuration(sting,nil,true)==15,GetLocale().." missing sting")
        label:SetText(sting)
        local icon=DFUIFocusFrame._dfDebuffs[1]
        local function debuff(unit)
            for _,f in ipairs(frames) do
                if rawget(f,"parentUnit")==unit and rawget(f,"debuffIndex")==1 then return f end
            end
            error("no debuff slot "..unit)
        end
        DFUI:SetTempDB("Auras","partyEnhanced",true)
        local partyIcon=debuff("party1")
        local targetIcon=debuff("target")
        local tips=DFUI_Libs.libtipscan:GetScanner("libdebuff")
        local effect=sting
        function tips:GetLine() return effect end
        local function cleared(button)
            return not button:IsShown() and not button.timerStart and not button.timerDuration
                and not button.timer:IsShown() and not button.cooldown:IsShown()
        end
        DFUI:SetTempDB("Auras","playerDebuffs",true)
        local own=debuff("player")
        hero.poison=true
        emit("PLAYER_AURAS_CHANGED")
        verify(own:IsShown(),"player aura event without a unit event")
        hero.poison=nil
        emit("PLAYER_AURAS_CHANGED")
        verify(not own:IsShown() and not own.timerStart,"player dispel without a unit event")
        do
            select(hero)
            hero.poison=true
            emit("UNIT_AURA","target")
            verify(own:IsShown() and targetIcon:IsShown(),"selected self missing aura")
            hero.poison=nil
            emit("PLAYER_AURAS_CHANGED")
            verify(cleared(own) and cleared(targetIcon),
                "selected self retained dispel")
            DFUI:SetTempDB("Auras","petDebuffs",true)
            DFUI:SetTempDB("Auras","petShowDebuffTimer",true)
            local petIcon=debuff("pet")
            local pet={name="Scout",id=sw and "0x00000000000000A1" or nil}
            units.pet=pet
            emit("UNIT_PET","player")
            select(pet)
            pet.poison=true
            emit("UNIT_AURA","target")
            verify(petIcon:IsShown() and targetIcon:IsShown(),"selected pet missing aura")
            pet.poison=nil
            emit("UNIT_AURA","target")
            verify(cleared(petIcon) and cleared(targetIcon),
                "selected pet retained dispel")
            -- Only the mouseover token emits the change. The selected
            -- unit and its own frame must both clear before the next draw.
            local prior=units.mouseover
            for _,alias in ipairs({{pet,petIcon,"pet"},{hero,own,"player"},{tank,partyIcon,"party1"}}) do
                local o,row,who=unpack(alias)
                units.mouseover=o
                select(o)
                o.poison=true
                emit("UNIT_AURA","mouseover")
                verify(row:IsShown() and targetIcon:IsShown(),"mouseover-only aura on "..who)
                -- Establish a known lit state independently of that assertion.
                emit("UNIT_AURA",who)
                verify(row:IsShown() and targetIcon:IsShown(),"direct aura on "..who)
                o.poison=nil
                emit("UNIT_AURA","mouseover")
                verify(cleared(row) and cleared(targetIcon),"mouseover-only dispel on "..who)
            end
            units.mouseover=prior
            select(pet)
            pet.poison=true
            emit("UNIT_AURA","pet")
            verify(petIcon:IsShown() and targetIcon:IsShown(),"pet aura not shared with target")
            select(nil)
            local targetUnit,chosen=TargetUnit
            TargetUnit=function(unit) chosen=unit end
            DFUI.Focus:SetFocusUnit("pet")
            this,arg1=DFUIFocusFrame,"LeftButton"
            this:GetScript("OnMouseDown")()
            units.pet={name="Scout",id=sw and "0x00000000000000A2" or nil}
            emit("UNIT_PET","player")
            verify(cleared(petIcon),"same-name pet inherited a debuff")
            this,arg1=DFUIFocusFrame,"LeftButton"
            this:GetScript("OnClick")()
            verify(not chosen,"old press targeted the replacement pet")
            if not sw then
                this,arg1=DFUIFocusFrame,"LeftButton"
                this:GetScript("OnClick")()
                verify(chosen=="pet","fresh click on the current pet blocked")
            end
            TargetUnit=targetUnit
            DFUI.Focus:SetFocusUnit("party1")
            -- The old and new summon may even have the same icon. A
            -- previous combat-log estimate cannot identify the new pet.
            local tracker=DFUI_Libs.libdebuff
            tracker:AddEffect("Scout",0,sting,37,"other",units.pet.id)
            units.pet.poison=true
            emit("UNIT_AURA","pet")
            units.pet={name="Scout",poison=true,id=sw and "0x00000000000000A3" or nil}
            emit("UNIT_PET","player")
            verify(petIcon:IsShown() and petIcon.timerDuration~=37,"new pet reused old log duration")
            units.pet=nil
            emit("UNIT_PET","player")
            select(tank)
        end
        tank.poison=true
        emit("UNIT_AURA","party1")
        verify(partyIcon:IsShown() and partyIcon.icon:GetTexture()=="Poison","party same-frame application")
        verify(targetIcon:IsShown(),"only party token reported target aura")
        emit("UNIT_AURA","target")
        verify(targetIcon:IsShown() and targetIcon.icon:GetTexture()=="Poison","target same-frame application")
        tank.poison=nil
        emit("UNIT_AURA","party1")
        verify(not partyIcon:IsShown() and not partyIcon.timerStart,"party same-frame dispel")
        verify(not targetIcon:IsShown() and not targetIcon.timerStart,"only party token reported target dispel")
        emit("UNIT_AURA","target")
        verify(not targetIcon:IsShown() and not targetIcon.timerStart,"target same-frame dispel")
        tank.poison=true
        emit("UNIT_AURA","party1")
        verify(icon:IsShown() and icon.count:IsShown() and icon.timer:IsShown(),"poison presentation")
        tank.poison=nil
        emit("UNIT_AURA","party1")
        verify(not icon:IsShown() and not icon.count:IsShown() and not icon.timer:IsShown(),"same-frame dispel")
        tank.poison=true
        emit("UNIT_AURA","target")
        verify(partyIcon:IsShown(),"only target token reported party aura")
        tank.poison=nil
        emit("UNIT_AURA","target")
        verify(not partyIcon:IsShown(),"only target token reported party dispel")
        if sw then
            -- A partial API may resolve a GUID for just one alias. The
            -- missing token must not stop the other row from updating.
            local exists=UnitExists
            for _,source in ipairs({"target","party1"}) do
                UnitExists=function(unit)
                    if unit==source then return true end
                    return exists(unit)
                end
                tank.poison=true
                emit("UNIT_AURA",source)
                verify(targetIcon:IsShown() and partyIcon:IsShown(),"partial GUID missed aura from "..source)
                tank.poison=nil
                emit("UNIT_AURA",source)
                verify(cleared(targetIcon) and cleared(partyIcon),"partial GUID missed dispel from "..source)
                UnitExists=exists
            end
        end
        tank.hp=215
        emit("UNIT_HEALTH","party1")
        verify(target.val==215 and bars.focus.val==215,"only party token reported damage")
        tank.hp=530
        emit("UNIT_HEALTH","target")
        verify(bars.party1.val==530 and bars.focus.val==530,"only target token reported healing")
        recv("Heal/Tank/250/2500/")
        tick(.005)
        verify(target.val==530 and target.predictAmount==250,"target HP or incoming heal")
        verify(bars.party1 and bars.party1.predictAmount==250,"party prediction")
        select(healer)
        verify(target.val_==610 and target.predictAmount==0,"old heal on new target")
        select(tank)
        verify(target.val_==530 and target.predictAmount==250,"switch back to incoming heal")
        units.party1,units.party2=healer,tank
        emit("PARTY_MEMBERS_CHANGED")
        verify(bars.party1.val==610 and bars.party1.predictAmount==0,"old slot after regroup")
        verify(bars.party2.val==530 and bars.party2.predictAmount==250,"new slot after regroup")
        verify(DFUI.Focus:PredictionUnit()=="party2" and bars.focus.val==530 and bars.focus.predictAmount==250,
            "focus following party slot")
        units.party1,units.party2=tank,healer
        emit("PARTY_MEMBERS_CHANGED")
        verify(bars.party1.predictAmount==250 and bars.party2.predictAmount==0,"party slot restored")
        recv("Healstop")
        verify(target.predictAmount==0 and bars.party1.predictAmount==0 and bars.focus.predictAmount==0
            and not DFUI.activeScripts.HealPredictPoller,
            "cancel did not retire all views")
        recv("Heal/Tank/210/2500/")
        waitPoll()
        tank.poison=true
        emit("UNIT_AURA","party1")
        verify(partyIcon:IsShown() and targetIcon:IsShown(),"party before offline")
        tank.offline=true
        emit("PARTY_MEMBER_DISABLE","party1")
        verify(not target:IsShown() and not bars.party1:IsShown() and not bars.focus:IsShown(),"disconnect without health")
        verify(cleared(partyIcon) and cleared(targetIcon),"offline auras still visible")
        tank.poison=nil
        tank.offline=nil
        emit("PARTY_MEMBER_ENABLE","party1")
        verify(cleared(partyIcon) and cleared(targetIcon),"reconnected member inherited stale aura")
        verify(target:IsShown() and bars.party1:IsShown() and bars.focus:IsShown()
            and target.predictAmount==0 and bars.party1.predictAmount==0 and bars.focus.predictAmount==0,"offline heal replay")
        recv("Healstop")
        tank.dead=true
        emit("UNIT_FLAGS","party1")
        verify(target.val_==0 and not bars.party1:IsShown() and bars.focus.val_==0,"death by flags")
        tank.dead=nil
        emit("UNIT_FLAGS","party1")
        verify(target.val_==530 and bars.party1:IsShown() and bars.focus.val_==530,"revive by flags")
        recv("Heal/Tank/240/2500/")
        waitPoll()
        tank.dead=true
        emit("UNIT_HEALTH","party1")
        emit("UNIT_HEALTH","target")
        verify(target.val_==0 and target.predictAmount==0 and bars.party1.predictAmount==0 and
            bars.focus.val_==0 and bars.focus.predictAmount==0,"death during heal")
        tank.dead,tank.hp=nil,411
        emit("UNIT_HEALTH","target")
        emit("UNIT_HEALTH","party1")
        verify(target.val_==411 and target.predictAmount==0 and bars.focus.val_==411,"instant revival")
        do
            local r=DFUI.Raid
            local oldMode,oldPets=DFUI.tempDB.Raid.partyMode,DFUI.tempDB.Raid.pets
            local pet={name="Tank",hp=801,id="0x00000000000000A3",pet=true}
            units.partypet1=pet
            DFUI:SetTempDB("Raid","partyMode",true)
            DFUI:SetTempDB("Raid","pets",true)
            emit("UNIT_PET","party1")
            tick()
            local human,animal=assert(r.units.party1),assert(r.units.partypet1)
            tank.hp=612
            emit("UNIT_HEALTH","target")
            verify(human.hp.val==612 and animal.hp.val==801,"namesake pet swallowed a player's health")
            emit("UNIT_AURA","target")
            verify(r.dirty[human] and not r.dirty[animal],"namesake pet swallowed a player's aura")
            units.mouseover=pet
            pet.hp=111
            emit("UNIT_HEALTH","mouseover")
            verify(animal.hp.val==111 and human.hp.val==612,"mouseover pet updated the wrong cell")
            do
                local db=DFUI.tempDB.Raid
                local feedback,low=db.feedback,db.lowMana
                local mana,maxMana,kind=UnitMana,UnitManaMax,UnitPowerType
                db.feedback,db.lowMana=true,25
                emit("UNIT_COMBAT","target","WOUND","",123)
                verify(r.feedback[human] and not r.feedback[animal],"target-only raid damage feedback lost")
                emit("UNIT_COMBAT","mouseover","HEAL","",77)
                verify(r.feedback[animal],"mouseover-only raid heal feedback lost")
                local current,cap=100,200
                function UnitPowerType(u) return 0 end
                function UnitMana(u) return current end
                function UnitManaMax(u) return cap end
                emit("UNIT_MANA","party1")
                verify(not human.low:IsShown(),"unexpected low mana")
                cap=800
                emit("UNIT_MAXMANA","party1")
                verify(human.low:IsShown(),"ignored maximum mana change")
                current=400
                emit("UNIT_MANA","target")
                verify(not human.low:IsShown(),"stale alias low mana")
                current=0
                emit("UNIT_MANA","mouseover")
                verify(animal.low:IsShown() and not human.low:IsShown(),"namesake pet mana did not update")
                db.feedback,db.lowMana=feedback,low
                UnitMana,UnitManaMax,UnitPowerType=mana,maxMana,kind
            end
            local target,cast,called=SpellIsTargeting,SpellTargetUnit
            SpellIsTargeting=function() return true end
            SpellTargetUnit=function(u) called=u end
            local function fire(b,s)
                this,event,arg1=b,s,"LeftButton"
                b:GetScript(s)()
            end
            fire(animal,"OnMouseDown")
            units.mouseover=nil
            units.partypet1={name="Tank",hp=900,id="0x00000000000000A4",pet=true}
            emit("UNIT_PET","party1")
            fire(animal,"OnClick")
            verify(not called,"release hit a new pet before relayout")
            tick()
            animal=r.units.partypet1
            fire(animal,"OnMouseDown")
            fire(animal,"OnClick")
            verify(called=="partypet1" and animal.hp.val==900,"replacement pet not usable")
            -- 小队通知可能先于宠物通知到达，同名宠物不能沿用旧的按压。
            units.partypet1.name="Wolf"
            emit("PARTY_MEMBERS_CHANGED")
            tick()
            called=nil
            animal=r.units.partypet1
            fire(animal,"OnMouseDown")
            units.partypet1={name="Wolf",hp=700,id="0x00000000000000A5",pet=true}
            emit("PARTY_MEMBERS_CHANGED")
            tick()
            fire(animal,"OnClick")
            verify(not called,"release hit a new pet after a party notice")
            SpellIsTargeting,SpellTargetUnit=target,cast
            units.partypet1,tank.hp=nil,411
            DFUI:SetTempDB("Raid","partyMode",oldMode)
            DFUI:SetTempDB("Raid","pets",oldPets)
            emit("UNIT_PET","party1")
            tick()
        end
        units.party1,units.party2=nil,nil
        units.raid1,units.raid2,units.raid3=hero,tank,healer
        emit("RAID_ROSTER_UPDATE")
        recv("Heal/Tank/215/3000/")
        waitPoll()
        local R=DFUI.Raid
        local function member(u,n,p)
            local b=R.units[u]
            return R:Valid(b) and b.member==n and b.hp.predictAmount==p
        end
        verify(member("raid2","Tank",215),"raid heal start")
        do
            local self=R.units.raid1
            emit("PLAYER_DEAD")
            verify(self.hp.val==0 and self.status,"self raid cell waited for health after death")
            emit("UNIT_HEALTH","raid1")
            tick(.02)
            verify(self.hp.val==0 and self.status,"stale raid health revived self cell")
            local read,queries=UnitDebuff,0
            local watch=R.watch
            local db={trackSpell1="Poison",trackMissing1=false}
            for i=2,8 do db["trackSpell"..i]="" end
            R.watch=R:CompileRules(db,{left=2,right=63,top=11,bottom=32,size=5,inset=8})
            UnitDebuff=function(unit,i)
                if unit=="raid1" then queries=queries+1 end
                return read(unit,i)
            end
            R:Auras(self)
            verify(queries==0,"dead self cell scanned stale auras")
            emit("CHAT_MSG_ADDON","HealComm","Resurrection/Hero/","RAID","Mender")
            tick(.02)
            verify(self.incoming:GetText()==DFUI.L("复活中"),"raid missed a resurrection before death flags")
            hero.dead=true
            emit("UNIT_FLAGS","player")
            verify(self.hp.val==0 and self.status,"raid self missed death")
            hero.dead=nil
            emit("PLAYER_ALIVE")
            verify(self.hp.val==hero.hp and not self.status and self.incoming:GetText()~=DFUI.L("复活中"),
                "raid self missed revival")
            R:Auras(self)
            verify(queries>0,"revived self cell did not resume aura scans")
            R.watch,UnitDebuff=watch,read
            tick(.005)
            hero.poison=true
            emit("PLAYER_AURAS_CHANGED")
            verify(R.dirty[self],"raid self missed new aura")
            tick(.005)
            hero.poison=nil
            emit("PLAYER_AURAS_CHANGED")
            verify(R.dirty[self],"raid self missed dispel")
            hero.poison=true
            emit("UNIT_AURA","raid1")
            verify(own:IsShown(),"raid-only player aura")
            emit("UNIT_AURA","player")
            verify(own:IsShown(),"direct player aura")
            hero.poison=nil
            emit("UNIT_AURA","raid1")
            verify(cleared(own),"raid-only player dispel")
        end
        local aimed,held=nil,R.units.raid2
        function SpellIsTargeting() return true end
        cursor=function(u) aimed=UnitName(u) end
        local function click(button,script)
            this,event,arg1=button,script,"LeftButton"
            button:GetScript(script)()
        end
        click(held,"OnMouseDown")
        units.raid3,units.raid2=tank,healer
        emit("RAID_ROSTER_UPDATE")
        tick()
        verify(member("raid2","Priest",0) and member("raid3","Tank",215),"raid move")
        click(held,"OnClick")
        verify(not aimed,"released on a different raid member")
        click(R.units.raid3,"OnMouseDown")
        click(R.units.raid3,"OnClick")
        verify(aimed=="Tank" and DFUI.Focus:PredictionUnit()=="raid3" and bars.focus.predictAmount==215,
            "fresh click or focus binding")
        recv("Healstop")
        verify(member("raid3","Tank",0),"raid heal stop")
        tank.hp=289
        emit("UNIT_HEALTH","raid3")
        verify(target.val==289 and bars.focus.val==289,"selected raid member damaged")
        tank.hp=520
        emit("UNIT_HEALTH","target")
        verify(R.units.raid3.hp.val==520,"only target token reported raid heal")
        tank.poison=true
        emit("UNIT_AURA","raid3")
        verify(targetIcon:IsShown(),"selected raid member aura")
        tank.offline=true
        emit("RAID_ROSTER_UPDATE")
        verify(cleared(targetIcon),"disconnected raid target retained aura")
        tick()
        verify(not target:IsShown() and not bars.focus:IsShown() and R.units.raid3.hp.val==0,"raid offline status")
        tank.poison=nil
        tank.offline=nil
        emit("RAID_ROSTER_UPDATE")
        verify(cleared(targetIcon),"reconnected raid target reused cached aura")
        tick()
        verify(target:IsShown() and target.val_==520 and bars.focus.val_==520 and R.units.raid3.hp.val==520,
            "raid online status")
        DFUI:SetTempDB("Raid","deficit",0)
        local clicks=0
        cursor=function(u) aimed=UnitName(u) clicks=clicks+1 end
        for _,n in ipairs({5,10,20,40}) do
            for i=raidSize+1,n do
                local o={name="M"..i,hp=950,id=string.format("0x%016X",100+i)}
                units["raid"..i]=o
                if sw then units[o.id]=o end
            end
            raidSize=n
            emit("RAID_ROSTER_UPDATE")
            tick()
            local old=assert(R.units.raid4)
            local last="raid"..n
            aimed=nil
            click(old,"OnMouseDown")
            units.raid4,units[last]=units[last],units.raid4
            emit("RAID_ROSTER_UPDATE")
            tick()
            click(old,"OnClick")
            verify(not aimed,"stale click on "..n.." members")
            for i=1,n do
                local u="raid"..i
                local cell=assert(R.units[u])
                local recipient=UnitName(u)
                verify(R:Valid(cell) and cell:IsVisible() and cell.lastLabel==recipient,"raid label "..u)
                aimed=nil
                click(cell,"OnMouseDown")
                click(cell,"OnClick")
                verify(aimed==recipient,"raid spell recipient "..u)
            end
        end
        verify(clicks==75,"duplicate raid clicks")
        log("Raid clicks",clicks,"members, four stale releases rejected")
        stablePress(units,sw,emit,tick,click,verify,log)
        -- Exercise the installed prediction hook, including the last lookup
        -- between releasing a raid button and sending the cursor spell.
        do
            local H,book=DFUI_Libs.libpredict,DFUI_Libs.libspell.GetSpellInfo
            local enemy,aim,item,send=UnitCanAttack,SpellIsTargeting,CursorHasItem,SendAddonMessage
            local pressed,hits,packets=units.raid6,0,{}
            local cache=DFUI_PredictDB[GetRealmName()][hero.name].heals
            local old=cache["HealRank 2"]
            cache["HealRank 2"]={217}
            function DFUI_Libs.libspell:GetSpellInfo(n,kind)
                if n=="Heal" then return n,"Rank 2" end
                return book(self,n,kind)
            end
            SendAddonMessage=function(prefix,text,channel)
                if prefix=="HealComm" then table.insert(packets,text)
                else send(prefix,text,channel) end
            end
            cursor=function(u) aimed=units[u] hits=hits+1 return 3,nil,7 end
            local function fire()
                aimed=nil
                local b=R.units.raid6
                click(b,"OnMouseDown")
                click(b,"OnClick")
            end
            local function swap() units.raid6,units.raid7=units.raid7,units.raid6 end
            for _,action in ipairs({"swap","layout","cancel","item"}) do
                CastSpellByName("Heal")
                local changed
                UnitCanAttack=function(x,y)
                    local hostile=enemy(x,y)
                    if not changed and y=="raid6" then
                        changed=true
                        if action=="cancel" then SpellIsTargeting=noop
                        elseif action=="item" then CursorHasItem=function() return true end
                        else
                            swap()
                            if action=="layout" then R:Layout() end
                        end
                    end
                    return hostile
                end
                fire()
                UnitCanAttack,SpellIsTargeting,CursorHasItem=enemy,aim,item
                log("Raid cursor",action,pressed.name,aimed and aimed.name or "skip")
                verify(changed and not aimed and not R.boundCast,"cursor spell redirected during "..action)
                if units.raid6~=pressed then swap() R:Layout() end
                if action~="item" then emit("SPELLCAST_FAILED") end
            end
            -- Retry the still-pending cursor, without pressing the spell again.
            fire()
            verify(aimed==pressed and hits==1 and not R.boundCast,"cursor retry")
            emit("SPELLCAST_START","Heal",1900)
            verify(H:UnitGetIncomingHeals("raid6")==217 and H:UnitGetIncomingHeals("raid7")==0,"cursor heal recipient")
            emit("SPELLCAST_INTERRUPTED")
            verify(table.getn(packets)==2 and packets[1]=="Heal/"..pressed.name.."/217/1900/"
                and packets[2]=="Healstop" and H:UnitGetIncomingHeals("raid6")==0,"cursor heal broadcast")
            local report,failures=DFUI.ReportError,0
            DFUI.ReportError=function(_,where,err)
                if where=="Raid input" or where=="Raid cast" then failures=failures+1
                else report(DFUI,where,err) end
            end
            CastSpellByName("Heal")
            UnitCanAttack=function(x,y)
                if y=="raid6" then error("cursor query unavailable") end
                return enemy(x,y)
            end
            fire()
            UnitCanAttack=enemy
            emit("SPELLCAST_START","Heal",1900)
            emit("SPELLCAST_INTERRUPTED")
            verify(aimed==pressed and hits==2 and failures==1 and table.getn(packets)==2 and not R.boundCast,
                "failed cursor lookup blocked a valid spell or advertised the old target")
            local original=cursor
            cursor=function() error("cursor submission unavailable") end
            local recovered=pcall(fire)
            cursor,DFUI.ReportError=original,report
            verify(recovered and failures==2 and not R.boundCast,"cursor failure leaked a binding")
            local x,y,z=SpellTargetUnit("raid7")
            verify(x==3 and not y and z==7 and aimed==units.raid7 and hits==3,"unbound cursor forwarding")
            local drop,choose,delivered,selected=DropItemOnUnit,TargetUnit
            DropItemOnUnit=function(u) delivered=units[u] end
            TargetUnit=function(u) selected=units[u] end
            SpellIsTargeting=noop
            for _,carried in ipairs({true,false}) do
                local moved
                delivered,selected=nil,nil
                CursorHasItem=function()
                    if not moved then moved=true swap() end
                    return carried
                end
                fire()
                verify(moved and not delivered and not selected,"submitted an item or targeted the replacement player")
                swap()
                fire()
                verify((carried and delivered==pressed and not selected) or
                    (not carried and selected==pressed and not delivered),"lost item or target after a fresh click")
            end
            DropItemOnUnit,TargetUnit,CursorHasItem=drop,choose,item
            DFUI_Libs.libspell.GetSpellInfo,SendAddonMessage,cache["HealRank 2"]=book,send,old
        end
        SpellIsTargeting,cursor=noop,nil
        DFUI.Focus:ClearFocus()
        if sw then
            castBinding(units,click,verify,log)
            do
                -- Drive the installed sender hooks all the way to the client stub.
                -- A second spellbook read could change the binding after Raid's guard.
                local slots,ctrl,lookup,probe=DFUI_CharacterDB,IsControlKeyDown,GetSpellName,DFUI_Libs.libspell.GetSpellInfo
                local pressed,changed,actual,queryCount
                local over,option=units.mouseover,DFUI.tempDB.SuperWoW.mouseoverCast
                local slot={name="Heal",rank="Rank 2",index=11}
                local cache=DFUI_PredictDB[GetRealmName()][hero.name].heals
                local key=slot.name..slot.rank
                local previous,send,packets,count=cache[key],SendAddonMessage,{},0
                cache[key]={217}
                SendAddonMessage=function(prefix,text,channel)
                    if prefix=="HealComm" then table.insert(packets,channel.." "..text)
                    else send(prefix,text,channel) end
                end
                DFUI_CharacterDB={raidClicks={ctrl=slot}}
                IsControlKeyDown=function() return true end
                GetSpellName=function(i)
                    if i==slot.index then return slot.name,slot.rank end
                    return lookup(i,BOOKTYPE_SPELL)
                end
                local spell=slot.name.."("..slot.rank..")"
                local function swap()
                    units.raid6,units.raid7=units.raid7,units.raid6
                    R:Layout()
                end
                function DFUI_Libs.libspell:GetSpellInfo(n,book)
                    if n~=spell then return probe(self,n,book) end
                    queryCount=queryCount+1
                    if not changed then changed=true swap() end
                    return slot.name,slot.rank
                end
                rejected=function(name,unit)
                    assert(name==spell)
                    count=count+1
                    actual=units[unit]
                end
                pressed,queryCount=units.raid6,0
                local function fire()
                    local button=R.units.raid6
                    click(button,"OnMouseDown")
                    click(button,"OnClick")
                end
                fire()
                local wrong=actual~=pressed
                if changed then swap() end
                emit("SPELLCAST_START",slot.name,1900)
                local prediction=DFUI_Libs.libpredict
                local ranked=prediction:UnitGetIncomingHeals("raid6")==217 and prediction:UnitGetIncomingHeals("raid7")==0
                emit("SPELLCAST_INTERRUPTED")
                local cancelled=prediction:UnitGetIncomingHeals("raid6")==0 and table.getn(packets)==2
                    and packets[1]=="RAID Heal/"..pressed.name.."/217/1900/" and packets[2]=="RAID Healstop"
                cache[key],SendAddonMessage=previous,send
                actual=nil
                fire()
                local fresh=actual==units.raid6
                DFUI.tempDB.SuperWoW.mouseoverCast=true
                actual,units.mouseover=nil,units.raid7
                SlashCmdList.DFUICAST("ctrl")
                local pointer=actual==units.raid7
                local boundQueries=queryCount
                actual,changed=nil,true
                CastSpellByName(spell,"raid6")
                local normal=queryCount==boundQueries+1 and actual==units.raid6 and count==4 and not R.boundCast
                local refused=0
                local aim,enemy=UnitIsUnit,UnitCanAttack
                for _,check in ipairs({"healing","debuff"}) do
                    local intended=units.raid6
                    local function move()
                        if units.mouseover==intended then units.mouseover=units.raid7 end
                    end
                    UnitIsUnit=function(x,y)
                        local same=aim(x,y)
                        if check=="debuff" and x=="mouseover" and y=="target" then move() end
                        return same
                    end
                    UnitCanAttack=function(x,y)
                        local hostile=enemy(x,y)
                        if check=="healing" and y=="mouseover" then move() end
                        return hostile
                    end
                    actual,units.mouseover=nil,intended
                    SlashCmdList.DFUICAST("ctrl")
                    UnitIsUnit,UnitCanAttack=aim,enemy
                    if not actual and units.mouseover==units.raid7 and not R.boundCast then refused=refused+1 end
                    log("Raid recipient",check,intended.name,actual and actual.name or "skip")
                end
                verify(refused==2 and count==4,"input observers redirected a checked raid cast")
                actual,units.mouseover=nil,units.raid6
                SlashCmdList.DFUICAST("ctrl")
                verify(actual==units.raid6 and count==5 and not R.boundCast,"valid retry after a late rebind failed")
                local report,failures=DFUI.ReportError,0
                DFUI.ReportError=function(_,what,err)
                    if what=="Raid input" then failures=failures+1 else report(DFUI,what,err) end
                end
                UnitCanAttack=function(x,y)
                    if y=="mouseover" then error("input observation unavailable") end
                    return enemy(x,y)
                end
                actual=nil
                SlashCmdList.DFUICAST("ctrl")
                UnitCanAttack,DFUI.ReportError=enemy,report
                verify(failures==1 and actual==units.raid6 and count==6 and not R.boundCast,
                    "observer failure blocked or duplicated a valid cast")
                units.mouseover,DFUI.tempDB.SuperWoW.mouseoverCast=over,option
                rejected=nil
                DFUI_CharacterDB,IsControlKeyDown,GetSpellName,DFUI_Libs.libspell.GetSpellInfo=slots,ctrl,lookup,probe
                log("Raid sender guard","misdirected",not not wrong,"fresh",fresh,"mouse",pointer,"bound queries",boundQueries,"normal",normal)
                verify(ranked and cancelled,"lost bound rank, wrong recipient or missing Healstop")
                verify(not wrong and fresh and pointer and boundQueries==0 and normal,
                    "prediction spell lookup redirected a validated raid click or leaked its binding")
            end
            local previous=UnitExists
            local id="0x0000000000000000"
            function UnitExists(u)
                if u=="target" or u=="mouseover" then return true,id end
                return previous(u)
            end
            local D=DFUI_Libs.libdebuff
            units.mouseover=b
            a.poison=true
            select(a)
            D:CastEffect(id,hero.id,123,sting,nil,15)
            verify(not D.debuffsByGuid[id],"placeholder accepted for a debuff timer")
            verify(D:Slot("target",1)=="Poison" and not D:Slot("mouseover",1),
                "same-name mouseover inherited the target debuff through a placeholder")
            a.poison,units.mouseover,UnitExists=nil,nil,previous
            select(nil)
        end
        select(a)
        a.poison=true
        emit("UNIT_AURA","target")
        verify(targetIcon:IsShown() and targetIcon.icon:GetTexture()=="Poison","A debuff")
        local first=targetIcon.timerStart
        verify(first and targetIcon.timer:IsShown(),"missing known debuff timer")
        effect="No known duration"
        emit("UNIT_AURA","target")
        verify(targetIcon:IsShown() and not targetIcon.timerStart and not targetIcon.timer:IsShown()
            and not targetIcon.cooldown:IsShown(),"timer transferred to different debuff with same icon")
        effect=sting
        tick()
        emit("UNIT_AURA","target")
        verify(targetIcon.timerStart and first and targetIcon.timerStart>first,"new effect reused the previous application")
        local refreshed=targetIcon.timerStart
        a.poison=nil
        emit("UNIT_AURA","target")
        tick()
        a.poison=true
        emit("UNIT_AURA","target")
        verify(targetIcon.timerStart and refreshed and targetIcon.timerStart>refreshed,"dispel/reapply kept old timer")
        select(b)
        verify(not targetIcon:IsShown() and not targetIcon.timerStart,"retained A debuff on same-name B")
        select(a)
        verify(targetIcon:IsShown(),"lost debuff returning to A")
        a.poison=nil
        emit("UNIT_AURA","target")
        verify(not targetIcon:IsShown() and not targetIcon.timerStart and not targetIcon.timer:IsShown(),"A same-frame dispel")
        local C=DFUI_Libs.libcast
        local bar
        for _,f in ipairs(frames) do
            if rawget(f,"Bind") and f.parent==TargetFrame then
                assert(not bar,"duplicate target cast bar")
                bar=f
            end
        end
        assert(bar,"no target cast bar")
        local spell="Test100"
        if sw then
            emit("UNIT_CASTEVENT",a.id,hero.id,"START",100,2000)
        else
            local names={}
            for name,data in pairs(DFUI_Libs.spells) do
                if type(data.t)=="number" and data.t>=1500 then table.insert(names,name) end
            end
            table.sort(names)
            spell=assert(names[1],"missing local spell data")
            emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_BUFF",string.format(SPELLCASTOTHERSTART,a.name,spell))
        end
        verify(bar:IsShown() and bar.cast and bar.cast.name==spell,"A cast")
        select(b)
        verify(not bar:IsShown(),"retained A after switch")
        units.mouseover=a
        emit("UPDATE_MOUSEOVER_UNIT")
        if sw then
            emit("UNIT_CASTEVENT",b.id,hero.id,"CHANNEL",101,3000)
            emit("UNIT_CASTEVENT",a.id,hero.id,"FAIL",100,0)
            verify(bar.cast and bar.cast.key==b.id and bar.cast.channel,"B channel after A failed")
            emit("UNIT_CASTEVENT",b.id,hero.id,"FAIL",101,0)
            verify(not bar:IsShown() and not C.casts[b.id],"B channel cancel")
        else
            emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE",string.format(SPELLCASTOTHERSTART,b.name,spell))
            verify(not bar:IsShown(),"ambiguous NPC")
            units.mouseover=nil
            emit("UPDATE_MOUSEOVER_UNIT")
            emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE",string.format(SPELLCASTOTHERSTART,b.name,spell))
            verify(bar:IsShown() and bar.cast and bar.cast.estimated,"unambiguous stock estimate")
            emit("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLINTERRUPTSELFOTHER,b.name,spell))
            verify(not bar:IsShown(),"log interrupt")
            -- The target may exist before its name resolves. A log estimate
            -- drawn after resolution still belongs only to this selection.
            local name=a.name
            a.name=nil
            select(a)
            a.name=name
            emit("UNIT_NAME_UPDATE","target")
            emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE",string.format(SPELLCASTOTHERSTART,a.name,spell))
            verify(bar:IsShown() and bar.cast and bar.cast.estimated,"delayed name lost cast")
            select(b)
            verify(not bar:IsShown(),"delayed name transferred previous estimate to twin")
        end
        units.mouseover=nil
        select(nil)
        verify(not target:IsShown() and not bar:IsShown(),"target loss")
        local function startSelf()
            if sw then emit("UNIT_CASTEVENT",hero.id,tank.id,"START",100,2000)
            else emit("CHAT_MSG_SPELL_FRIENDLYPLAYER_BUFF",string.format(SPELLCASTOTHERSTART,hero.name,spell)) end
        end
        select(hero)
        startSelf()
        verify(bar:IsShown(),"test self cast not observed")
        if sw then emit("UNIT_CASTEVENT",b.id,hero.id,"START",101,2000) end
        emit("PLAYER_DEAD")
        verify(not bar:IsShown(),"self target cast survived death")
        if sw then
            verify(C.casts[b.id],"player death removed a different caster")
            emit("UNIT_CASTEVENT",b.id,hero.id,"FAIL",101,0)
        end
        startSelf()
        verify(not bar:IsShown(),"delayed self cast started on corpse")
        emit("PLAYER_ALIVE")
        select(nil)
        select(hero)
        verify(not bar:IsShown(),"self cast replayed after revival")
        startSelf()
        verify(bar:IsShown(),"fresh self cast blocked after revival")
        recv("Heal/Hero/300/2500/")
        waitPoll()
        verify(hp.predictAmount==300,"player prediction")
        emit("PLAYER_LEAVING_WORLD")
        verify(not bar:IsShown(),"target cast across world exit")
        startSelf()
        verify(not bar:IsShown(),"late cast while outside world")
        verify(not DFUI.activeScripts.HealPredictPoller and hp.predictAmount==0,"heal across zones")
        recv("Heal/Hero/300/2500/")
        verify(not DFUI_Libs.libpredict:HasAny(),"late heal while outside world")
        hero.hp,units.target=915,nil
        emit("PLAYER_ENTERING_WORLD")
        verify(hp.val==915 and hp.val_==915,"player health across zones without a delta event")
        verify(not target:IsShown(),"target across zones without a target event")
        tick()
        verify(hp.predictAmount==0,"previous zone heal on entry")
        log("Encounter",mode,"damage pulses",hits)
        if tonumber(arg[5]) then
            dofile("tests/p0_session.lua")(tonumber(arg[5]),log,emit,tick,frames,units,a,b,
                select,recv,bar,spell,sw,targetIcon)
        end
    end
end
