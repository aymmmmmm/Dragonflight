-- No polling the player's log or units on a frame timer. The only timed
-- work is coalescing changes, settling a level transition, and visible time.
local XP=DFUI.XPTracker
local function inCombat()
    return UnitAffectingCombat and UnitAffectingCombat("player")
end

function XP.Attach(setup)
    local s=setup.xp
    local driver=CreateFrame("Frame")
    s.driver=driver
    s.fighting=inCombat()
    local tick
    local function schedule()
        local timed=s.visible and s.start and (s.open or (s.caption:IsShown() and s.earned>0))
        local shouldRun=s.retry or (s.visible and (timed or (s.dirty and not s.fighting)))
        if shouldRun and not s.running then
            s.running=true
            driver:SetScript("OnUpdate",tick)
        elseif not shouldRun and s.running then
            s.running=false
            driver:SetScript("OnUpdate",nil)
        end
    end
    s.schedule=schedule

    local function quests()
        s.dirty=nil
        local ready,count,pending,todo,unknown,missing,lookup=DFUI.XPQuestTotals()
        s.lookup=lookup
        if s.ready==ready and s.count==count and s.pending==pending and s.todo==todo
            and s.unknown==unknown and s.missing==missing then return end
        s.ready,s.count,s.pending,s.todo,s.unknown,s.missing=ready,count,pending,todo,unknown,missing
        if s.visible and s.start then XP.Paint(s) XP.Draw(s) end
    end
    local function discardPrediction()
        if s.count+s.unknown==0 then return end
        s.ready,s.count,s.pending,s.todo,s.unknown,s.missing=0,0,0,0,0,0
        if s.visible and s.start then XP.Paint(s) XP.Draw(s) end
    end
    function s.invalidate()
        if not s.visible or s.dirty then return end
        s.dirty=.15
        if s.fighting then discardPrediction() end
        schedule()
    end
    -- pfQuest 可在原生事件之后才补齐 ID。这里只比较索引，沿用原有的合并和脱战刷新。
    DFUI.MapQuestCompat.BindJournal(function()
        if s.visible and not s.dirty and s.lookup and DFUI.Tweaks:ChangedJournalIDs(s.lookup) then
            s.invalidate()
        end
    end)
    tick=function()
        local dt=arg1
        if s.retry then
            s.retry=s.retry-dt
            if s.retry<=0 then
                s.retry=nil
                setup:UpdateXPBar(nil,true,s.attempt==5 and "resample" or "wait")
            end
        end
        if s.dirty and not s.fighting then
            s.dirty=s.dirty-dt
            if s.dirty<=0 then
                if inCombat() then s.fighting=true else quests() end
                schedule()
            end
        end
        if s.visible and (s.open or (s.caption:IsShown() and s.earned>0)) then
            s.timer=(s.timer or 0)+dt
            if s.timer>=1 then
                s.timer=0
                XP.Draw(s,true)
            end
        end
    end
    local function close()
        s.pinned,s.open=false,false
        if s.panel then s.panel:Hide() s.panel.placed=nil end
        schedule()
    end
    local function open()
        if not s.visible or not s.start or DFUI.Interaction and DFUI.Interaction.mode then
            s.pinned=false
            return
        end
        s.open=true
        XP.Draw(s)
        schedule()
    end
    local function settings()
        if s.fighting or inCombat() then return end
        local base=DFUI.gui and DFUI.gui.Base
        if base and base.OpenConfig then close() base:OpenConfig(15) end
    end
    function s.click()
        if arg1=="RightButton" then settings()
        elseif arg1=="LeftButton" and this==s.bar then
            if s.pinned then close()
            else s.pinned=true open() end
        end
    end
    s.bar:SetScript("OnMouseDown",s.click)
    s.caption:SetScript("OnShow",function() XP.Draw(s) schedule() end)
    s.caption:SetScript("OnHide",schedule)
    s.enter=open
    s.leave=function() if not s.pinned then close() end end
    s.close=close
    driver:SetScript("OnEvent",function()
        if event=="QUEST_LOG_UPDATE" then s.invalidate()
        elseif event=="PLAYER_REGEN_DISABLED" then
            s.fighting=true
            if s.dirty then discardPrediction() end
            if s.panel then s.panel.finish() s.panel:EnableMouse(false) end
            schedule()
        elseif event=="PLAYER_REGEN_ENABLED" then
            s.fighting=false
            if s.panel and s.pinned then s.panel:EnableMouse(true) end
            schedule()
        elseif event=="PLAYER_ENTERING_WORLD" then
            s.fighting=inCombat()
            setup:UpdateXPBar(nil,true)
            s.invalidate()
            schedule()
        end
    end)
    function s.watch(watch)
        if watch then
            driver:RegisterEvent("QUEST_LOG_UPDATE")
            driver:RegisterEvent("PLAYER_REGEN_DISABLED")
            driver:RegisterEvent("PLAYER_REGEN_ENABLED")
            driver:RegisterEvent("PLAYER_ENTERING_WORLD")
            s.fighting=inCombat()
            s.invalidate()
        else
            driver:UnregisterAllEvents()
            s.dirty,s.lookup=nil,nil
            s.ready,s.count,s.pending,s.todo,s.unknown,s.missing=0,0,0,0,0,0
            close()
        end
    end
end
