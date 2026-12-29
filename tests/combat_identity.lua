-- Standalone Lua 5.0.3: tests/combat_identity.lua zhCN enhanced Dragonflight.toc
-- Reuse the battle fixture's injected-unit hook, without writing a TOC or profile.
local locale,mode,toc=arg[1],arg[2],arg[3]
assert(locale=="zhCN" or locale=="enUS")
arg[2],arg[3],arg[4],arg[5]="battle",mode,toc,"shuffle"
local function probe(sw,log,emit,tick,frames,units,hero,select)
    if not GetTalentTabInfo then function GetTalentTabInfo() end end
    local C,U=DFUI_Libs.libcast,DFUI_Libs.libunitscan
    local bar
    for _,f in ipairs(frames) do if rawget(f,"Bind") and f.parent==TargetFrame then bar=f end end
    local a={name="Twin",id="0x00000000000000AA",hp=70,npc=true}
    local b={name="Twin",id="0x00000000000000BB",hp=60,npc=true}
    local ally={name="Friend",id="0x00000000000000CC",hp=80}
    if sw then units[a.id],units[b.id],units[ally.id]=a,b,ally end
    select(a)
    if sw then
        local exists,fallback=UnitExists,UnitGUID
        local function gap()
            UnitGUID=nil
            function UnitExists(u) if u=="target" then return true end return exists(u) end
        end
        local function recover() UnitExists,UnitGUID=exists,fallback tick(.016) end
        local function cast(kind,id)
            emit("UNIT_CASTEVENT",a.id,hero.id,kind,id or 100,kind=="FAIL" and 0 or 2000)
            return C.casts[a.id]
        end
        gap()
        local first=cast("START")
        assert(first and not bar.cast)
        recover()
        assert(bar.cast==first and bar:IsShown())
        gap()
        emit("UNIT_HEALTH","target")
        assert(not bar.cast)
        recover()
        assert(bar.cast==first)
        select(b)
        gap()
        select(a)
        recover()
        assert(bar.cast==first)
        gap()
        cast("FAIL")
        recover()
        assert(not bar.cast)
        gap()
        cast("START")
        select(b)
        recover()
        assert(not bar.cast)
        cast("FAIL")
        select(a)
        gap()
        cast("START")
        a.dead=true
        emit("UNIT_FLAGS","target")
        a.dead=nil
        recover()
        emit("UNIT_HEALTH","target")
        assert(not bar.cast,"pre-death cast revived")
        cast("FAIL")
        gap()
        cast("START")
        local fresh=cast("START",101)
        cast("FAIL")
        recover()
        assert(bar.cast==fresh)
        cast("FAIL",101)
        assert(not bar.cast)
        gap()
        cast("START")
        tick(2.1)
        recover()
        assert(not bar.cast)
    else
        local spell=locale=="zhCN" and "寒冰箭" or "Frostbolt"
        local function start(source,mob)
            emit("CHAT_MSG_SPELL_"..source,string.format(SPELLCASTOTHERSTART,mob.name,spell))
        end
        start("HOSTILEPLAYER_DAMAGE",a)
        assert(not bar.cast)
        start("CREATURE_VS_CREATURE_BUFF",a)
        assert(bar.cast)
        emit("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLINTERRUPTSELFOTHER,a.name,spell))
        assert(not bar.cast)
        C:Log(string.format(SPELLCASTOTHERSTART,a.name,spell))
        assert(bar.cast,"source-less estimate dropped")
        C:Clear(bar.cast.key)
        units.mouseover={name=a.name,hp=70}
        emit("UPDATE_MOUSEOVER_UNIT")
        units.mouseover=nil
        emit("UPDATE_MOUSEOVER_UNIT")
        for _,e in ipairs({"RAID_ROSTER_UPDATE","PARTY_MEMBERS_CHANGED","FRIENDLIST_UPDATE","GUILD_ROSTER_UPDATE"}) do
            emit(e)
            tick(.016)
            assert(not U:Unique(a.name))
            start("HOSTILEPLAYER_DAMAGE",a)
            assert(not bar.cast)
        end
        select(ally)
        start("CREATURE_VS_CREATURE_DAMAGE",ally)
        assert(not bar.cast)
        start("FRIENDLYPLAYER_BUFF",ally)
        assert(bar.cast)
        C:Clear(bar.cast.key)
    end
    units.party1=ally
    emit("PARTY_MEMBERS_CHANGED")
    local scanner=DFUI_Libs.libtipscan:GetScanner("dfui_focus")
    local sting=locale=="zhCN" and "毒蛇钉刺" or "Serpent Sting"
    local ready,calls=true,0
    function scanner:GetLine() calls=calls+1 if ready then return sting end end
    DFUI:SetTempDB("Focus","focusShowDebuffs",true)
    local f=DFUI.Focus
    f:SetFocusUnit("party1")
    local icon=DFUIFocusFrame._dfDebuffs[1]
    local function poison(on) ally.poison=on emit("UNIT_AURA","party1") end
    poison(true)
    assert(icon.timer:IsShown())
    tick(5)
    ready=nil
    emit("UNIT_AURA","party1")
    assert(not icon.timer:IsShown())
    ready=true
    tick(.21)
    assert(icon.timer:IsShown())
    f:SetFocusUnit("party1")
    tick(10.0)
    assert(icon:IsShown() and not icon.timer:IsShown(),"reselection restarted the timer")
    poison(nil)
    ready=nil
    poison(true)
    assert(icon:IsShown() and not icon.timer:IsShown())
    ready=true
    tick(.21)
    assert(icon.timer:IsShown())
    tick(15)
    assert(not icon.timer:IsShown())
    poison(nil)
    calls,ready=0,nil
    poison(true)
    for i=1,25 do tick(.21) end
    assert(calls<=6 and not icon.timer:IsShown(),"unbounded tooltip reads")
    ready=true
    emit("UNIT_AURA","party1")
    assert(icon.timer:IsShown())
    tick(10.1)
    assert(not icon.timer:IsShown(),"late tooltip restarted the timer")
    poison(nil)
    assert(not icon:IsShown())
    log("PASS: cast identity, interrupts, target changes, late focus debuff identity",locale,mode)
end
local run=dofile
function dofile(path)
    if path=="tests/p0_shuffle.lua" then dofile=run return probe end
    return run(path)
end
run("tests/p0_boot.lua")
