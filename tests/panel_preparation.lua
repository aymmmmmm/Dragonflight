-- Run one fixture per Lua 5.0 process. Use the real constructors up to first open.
local case = assert(arg[2])
local function fixture(file, marker, check)
    local f = assert(io.open("tests/ui_"..file..".lua"))
    local src = f:read("*a")
    f:close()
    local stop = assert(string.find(src, "\n"..marker, 1, true))
    local init = string.sub(src, 1, stop-1)
    assert(loadstring(init.."\n"..check, file))()
    io.write("PASS: panel preparation ",case,"\n")
end

function world(e)
    event,this=e,DFUI
    DFUI:GetScript("OnEvent")()
    event=nil
end
function framesElapsed(n,dt)
    for i=1,n do
        local step=DFUI:GetScript("OnUpdate")
        if not step then break end
        this,arg1=DFUI,dt or .016
        step()
    end
end
function beginPrep()
    assert(not DFUI:GetScript("OnUpdate"))
    function geterrorhandler() return error end
    world("PLAYER_ENTERING_WORLD")
    assert(DFUI:GetScript("OnUpdate"))
end
function finishPrep()
    framesElapsed(800)
    assert(not DFUI:GetScript("OnUpdate"))
end

if case=="idle" then
    fixture("talents","-- First manual open",[[
        local count,spent=0,0
        function debugprofilestop() return spent end
        DFUI:PreparePanel(function() count=count+1 spent=spent+1 end)
        beginPrep()
        framesElapsed(180)
        assert(not BLF_TalentFrame and count==0)
        world("PLAYER_LEAVING_WORLD")
        assert(not DFUI:GetScript("OnUpdate"))
        beginPrep()
        UnitAffectingCombat=function() return true end
        framesElapsed(400)
        UnitAffectingCombat=noop
        GetFramerate=function() return 30 end
        framesElapsed(120)
        GetFramerate=function() return 60 end
        framesElapsed(60,.05)
        IsMouselooking=function() return true end
        framesElapsed(60)
        assert(not BLF_TalentFrame and count==0)
        IsMouselooking=noop
        for i=1,80 do
            framesElapsed(1)
            if count>0 then break end
        end
        assert(count==1 and BLF_TalentFrame and not BLF_TalentFrame:IsVisible())
        framesElapsed(12)
        assert(count==1,"slow background work must back off")
        framesElapsed(120)
        assert(not DFUI_CUR_PROFILE.TalentPlans)
        framesElapsed(3000)
        assert(not DFUI:GetScript("OnUpdate"))
    ]])
elseif case=="talents" or case=="partial" then
    fixture("talents","-- First manual open",[[
        DFUI_CUR_PROFILE.TalentFrameSmall=false
        local failed
        if arg[2]=="talents" then
            local create=CreateFrame
            function CreateFrame(kind,name,parent)
                local t=create(kind,name,parent)
                local bind=t.SetTexture
                function t:SetTexture(path)
                    if path=="icon5" and not failed then failed=self return 0 end
                    return bind(self,path)
                end
                return t
            end
        end
        beginPrep()
        if arg[2]=="partial" then framesElapsed(257) else finishPrep() end
        assert(DFUI_CUR_PROFILE.TalentFrameSmall==false)
        local shell=assert(BLF_TalentFrame)
        assert(not shell:IsVisible() and not DFUI_CUR_PROFILE.TalentPlans)
        if arg[2]=="talents" then
            assert(failed and failed.tex=="Interface\\Icons\\INV_Misc_QuestionMark")
        end
        ToggleTalentFrame()
        assert(shell==BLF_TalentFrame and shell:IsVisible())
        if failed then assert(failed.tex=="icon5","a failed preloaded icon did not recover on open") end
        if arg[2]=="partial" then
            assert(not DFUI_CUR_PROFILE.TalentPlans)
            ToggleTalentFrame()
            framesElapsed(1)
            assert(not shell:IsVisible() and not DFUI_CUR_PROFILE.TalentPlans)
            ToggleTalentFrame()
            framesElapsed(20)
        end
        assert(DFUI_CUR_PROFILE.TalentPlans)
        local nodes=0
        for _,b in ipairs(frames) do if b.rankText then nodes=nodes+1 end end
        assert(nodes==15)
        local count=table.getn(frames)
        finishPrep()
        ToggleTalentFrame()
        ToggleTalentFrame()
        assert(table.getn(frames)==count)
    ]])
elseif case=="bags" or case=="early" or case=="external" then
    fixture("inventory","ToggleBackpack() I:Refresh()",[[
        beginPrep()
        if arg[2]=="external" then
            Bagshui={}
            finishPrep()
            assert(not I.pack and not DFUIInventory)
            return
        end
        if arg[2]=="early" then framesElapsed(251) else finishPrep() end
        local w=assert(DFUIInventory)
        assert(not w:IsShown() and not w.generation)
        local first=w.buttons.Bag1Item1
        if arg[2]=="bags" then assert(first and not first:IsShown()) end
        ToggleBackpack() I:Refresh()
        if arg[2]=="bags" then
            assert(DFUI:GetScript("OnUpdate") and not first.record)
            framesElapsed(1)
            assert(first.record and first:IsShown())
        end
        finishPrep()
        assert(I.pack==w and w:IsShown() and w.buttons.Bag1Item1.record)
        assert(not first or w.buttons.Bag1Item1==first)
    ]])
elseif case=="book" then
    fixture("panels","showBook()",[[
        scanner.NumLines=function() return 2 end
        beginPrep()
        finishPrep()
        assert(actions==120 and scans==120 and not sb:IsShown())
        scans,actions=0,0
        showBook()
        assert(scans==0 and actions==0)
        sb:Hide()
        send(sb,"ACTIONBAR_SLOT_CHANGED",61)
        showBook()
        assert(actions==1 and scans==0)
        sb:Hide()
        send(sb,"SPELLS_CHANGED")
        showBook()
        assert(actions==1 and scans==0)
        framesElapsed(2)
        assert(sb.spellButtons[1]:IsShown() and not sb.spellButtons[1].bindKey:IsShown())
        framesElapsed(32)
        assert(actions==121 and scans==120 and sb.actionBindMap.Slot61=="MULTIACTIONBAR1BUTTON1")
    ]])
elseif case=="long-load" then
    fixture("panels","showBook()",[[
        beginPrep()
        framesElapsed(1,46)
        framesElapsed(245)
        assert(actions==0 and scans==0 and DFUI:GetScript("OnUpdate"))
        finishPrep()
        assert(actions==120 and scans==120)
    ]])
elseif case=="rewarm" or case=="rewarm-native" then
    fixture("panels","showBook()",[[
        if arg[2]=="rewarm-native" then IsSpellPassive=function() return false end end
        scanner.NumLines=function() return 2 end
        beginPrep() finishPrep()
        showBook() sb:Hide()
        local old=sb.CreateDynamicTabs
        local tabs=0
        function sb:CreateDynamicTabs(flag) tabs=tabs+1 return old(self,flag) end
        actions,scans=0,0
        for i=1,20 do send(sb,"SPELLS_CHANGED") end
        assert(tabs==0)
        UnitAffectingCombat=function() return true end
        framesElapsed(100)
        assert(actions==0 and scans==0)
        UnitAffectingCombat=noop
        finishPrep()
        assert(actions==120 and scans==(IsSpellPassive and 0 or 120))
        actions,scans=0,0
        showBook()
        assert(actions==0 and scans==0 and sb.spellButtons[1].spellName=="Cooking")
        sb:Hide()
        world("PLAYER_LEAVING_WORLD") world("PLAYER_ENTERING_WORLD")
        send(sb,"PLAYER_ENTERING_WORLD")
        framesElapsed(1,5) framesElapsed(200)
        assert(actions==0 and scans==0)
        finishPrep()
        actions,scans=0,0
        showBook()
        assert(actions==0 and scans==0 and sb.spellButtons[1].spellName=="Cooking")
    ]])
elseif case=="gear" then
    fixture("character","openCharacter()",[[
        local original,scans=tip.SetInventoryItem,0
        function tip:SetInventoryItem(u,id) scans=scans+1 original(self,u,id) end
        beginPrep()
        finishPrep()
        assert(scans>0 and E:GearMatches())
        local originalLink=worn[1]
        worn[1]=key(200)
        assert(not E:GearMatches())
        worn[1]=originalLink
        scans=0
        openCharacter()
        assert(scans==0)
        CharacterFrame:Hide()
        event="UNIT_INVENTORY_CHANGED" call(pane,"OnEvent","player") event=nil
        assert(not E.bonuses and scans==0)
        openCharacter()
        assert(scans>0)
    ]])
elseif case=="instant-bags" then
    fixture("inventory","ToggleBackpack() I:Refresh()",[[
        for i=1,4 do sizes[i]=16 end
        local function count()
            local n=0
            for _,b in pairs(I.pack.buttons) do
                if b.record and b:IsShown() then n=n+1 end
            end
            return n
        end
        beginPrep()
        ToggleBackpack() I:Refresh()
        assert(I:Shown() and count()==0)
        framesElapsed(1)
        assert(count()==8)
        local first=I.pack.buttons.Bag1Item1
        ToggleBackpack()
        framesElapsed(1)
        assert(not I:Shown() and count()==8)
        ToggleBackpack() I:Refresh()
        UnitAffectingCombat=function() return true end
        framesElapsed(1)
        assert(count()==11)
        UnitAffectingCombat=noop
        sizes[4]=10
        I:Event("BAG_UPDATE") I:Refresh()
        framesElapsed(10)
        assert(count()==74 and I.pack.buttons.Bag1Item1==first and not I.pack.buttons.Bag5Item11)
        assert(I.pack.buttons.Bag5Item10.generation==I.pack.generation)
        finishPrep()
    ]])
elseif case=="instant-talents" or case=="combat-talents" then
    fixture("talents","-- First manual open",[[
        for i=1,20 do grid[i]={math.ceil(i/4),math.mod(i-1,4)+1} end
        GetNumTalents=function() return 20 end
        local errors=0
        SetPortraitToTexture=function()
            errors=errors+1
            error("mask unavailable")
        end
        local function nodes()
            local n=0
            for _,b in ipairs(frames) do if b.rankText then n=n+1 end end
            return n
        end
        beginPrep()
        ToggleTalentFrame()
        assert(BLF_TalentFrame:IsVisible() and nodes()==0 and not DFUI_CUR_PROFILE.TalentPlans)
        framesElapsed(3)
        assert(nodes()==0)
        framesElapsed(1,.05)
        assert(nodes()==3)
        for _,b in ipairs(frames) do
            if b.rankText then assert(b.pending and b.icon.tex) end
        end
        if arg[2]=="combat-talents" then
            local listener
            for _,f in ipairs(frames) do
                if rawget(f,"CHARACTER_POINTS_CHANGED") then listener=f end
            end
            local function combat(e)
                assert(rawget(listener,e))
                event=e
                fire(listener,"OnEvent")
                event=nil
            end
            UnitAffectingCombat=function() return true end
            combat("PLAYER_REGEN_DISABLED")
            assert(BLF_TalentFrame:IsVisible())
            ToggleTalentFrame()
            assert(not BLF_TalentFrame:IsVisible())
            ToggleTalentFrame()
            framesElapsed(30)
            assert(BLF_TalentFrame:IsVisible() and nodes()==60 and DFUI_CUR_PROFILE.TalentPlans)
            UnitAffectingCombat=noop
            combat("PLAYER_REGEN_ENABLED")
        end
        framesElapsed(12)
        assert(nodes()==60 and DFUI_CUR_PROFILE.TalentPlans and BLF_TalentFrame.pointsLeft.content=="8")
        assert(errors==3)
        local headers=0
        for _,t in ipairs(frames) do
            if t.w==32 and t.h==32 and t.tex and string.find(t.tex,"^icon") then
                assert(t.uv[1]==4/64 and t.uv[2]==60/64)
                headers=headers+1
            end
        end
        assert(headers==3)
        for _,b in ipairs(frames) do
            if b.rankText then assert(not b.pending and b.nodeState) end
        end
        finishPrep()
    ]])
elseif case=="instant-book" then
    fixture("panels","showBook()",[[
        scanner.NumLines=function() return 2 end
        beginPrep()
        actions,scans=0,0
        showBook()
        assert(sb:IsShown() and actions==0 and scans==0)
        framesElapsed(2)
        assert(actions==0 and scans==16 and sb.spellButtons[1].spellName=="Cooking")
        sb:Hide()
        framesElapsed(2)
        assert(actions+scans==16 and not sb:IsShown())
        showBook()
        framesElapsed(33)
        assert(actions==120 and scans==120 and sb.spellButtons[1].spellName=="Cooking")
        finishPrep()
    ]])
elseif case=="book-churn" then
    fixture("panels","showBook()",[[
        scanner.NumLines=function() return 2 end
        beginPrep()
        showBook()
        for i=1,30 do
            send(sb,"UPDATE_SHAPESHIFT_FORM")
            framesElapsed(1)
        end
        framesElapsed(1)
        assert(sb.spellButtons[1].spellName=="Cooking" and scans==120)
        finishPrep()
    ]])
elseif case=="native-book" then
    fixture("panels","showBook()",[[
        IsSpellPassive=function() return false end
        beginPrep()
        actions,scans=0,0
        showBook()
        assert(sb.spellButtons[1].spellName=="Cooking" and actions==0 and scans==0)
        framesElapsed(16)
        assert(actions==120 and scans==0 and sb.actionBindMap.Slot61=="MULTIACTIONBAR1BUTTON1")
        actions=0
        send(sb,"PLAYER_ENTERING_WORLD")
        assert(actions==0 and not sb.actionButtons and not sb.actionBindMap.Slot61)
        assert(sb.spellButtons[1]:IsShown() and not sb.spellButtons[1].bindKey:IsShown())
        framesElapsed(16)
        assert(actions==120 and sb.actionBindMap.Slot61=="MULTIACTIONBAR1BUTTON1")
        finishPrep()
    ]])
elseif case=="instant-gear" then
    fixture("character","openCharacter()",[[
        local original,scans=tip.SetInventoryItem,0
        function tip:SetInventoryItem(u,id) scans=scans+1 original(self,u,id) end
        beginPrep()
        E.bonuses=nil
        openCharacter()
        assert(pane:IsVisible() and scans==0 and not E.bonuses)
        framesElapsed(1)
        assert(not E.bonuses)
        event="UNIT_INVENTORY_CHANGED" call(pane,"OnEvent","player") event=nil
        framesElapsed(5)
        assert(scans>0 and E:GearMatches())
        finishPrep()
    ]])
elseif case=="ticks" then
    fixture("talents","-- First manual open",[[
        local time,n=0,0
        function debugprofilestop() return time*2918000 end
        beginPrep()
        for i=1,20 do time=time+16 framesElapsed(1) end
        local a=CreateFrame()
        local function work() time=time+.8 n=n+1 return n==4 end
        assert(DFUI:StagePanel(a,work))
        framesElapsed(1)
        assert(n==2)
        framesElapsed(1)
        assert(n==4 and not BLF_TalentFrame)
        framesElapsed(460,.1)
        assert(not DFUI:GetScript("OnUpdate"))
        n=0
        assert(DFUI:StagePanel(a,work))
        framesElapsed(1)
        assert(n==2)
        framesElapsed(3)
        assert(n==4 and not DFUI:GetScript("OnUpdate"))
        world("PLAYER_LEAVING_WORLD")
        assert(not DFUI:StagePanel(a,work))
    ]])
elseif case=="replace" then
    fixture("talents","-- First manual open",[[
        beginPrep()
        local a,b=CreateFrame(),CreateFrame()
        local trace=""
        local function replacement() trace=trace.."N" return true end
        local function stale()
            trace=trace.."O"
            if trace=="O" then DFUI:StagePanel(a,replacement) end
        end
        DFUI:StagePanel(a,stale)
        DFUI:StagePanel(b,function() trace=trace.."B" return true end)
        framesElapsed(3)
        assert(trace=="OBN","superseded panel work resumed: "..trace)
        finishPrep()
    ]])
elseif case=="priority" then
    fixture("talents","-- First manual open",[[
        local first,second,time=0,0,0
        function debugprofilestop() return time end
        beginPrep()
        local a,b=CreateFrame(),CreateFrame()
        assert(DFUI:StagePanel(a,function() first=first+1 time=time+.8 return first>=4 end))
        assert(DFUI:StagePanel(b,function() second=second+1 return true end))
        framesElapsed(1)
        assert(first==2 and second==0)
        framesElapsed(1)
        assert(first==2 and second==1)
        framesElapsed(1)
        assert(first==4 and not BLF_TalentFrame)
        finishPrep()
    ]])
elseif case=="social" then
    fixture("social",'call(FriendsFrame,"OnShow")',[[
        local get,reads=GetFriendInfo,0
        function GetFriendInfo(i) reads=reads+1 return get(i) end
        assert(not DFUI_FriendRow1 and not DFUI_WhoRow1 and not DFUI_GuildRow1)
        call(FriendsFrame,"OnShow")
        tick()
        assert(reads==GetNumFriends() and DFUI_FriendRow1.name=="Friend1")
    ]])
else error(case) end
