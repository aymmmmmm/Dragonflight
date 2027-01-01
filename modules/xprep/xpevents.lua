-- No polling the player's log or units on a frame timer.
local XP=DFUI.XPTracker
local FADE=.2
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
        local timed=s.visible and s.start and (s.open or (s.caption:IsShown() and XP.Net(s)>0))
        local shouldRun=s.retry or (s.visible and (s.verify or s.gainStart or timed or s.fade or (s.dirty and not s.fighting)))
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
        if s.open then XP.Draw(s) end
    end
    local function discardPrediction()
        if s.count+s.unknown+s.todo+s.missing==0 then return end
        s.ready,s.count,s.pending,s.todo,s.unknown,s.missing=0,0,0,0,0,0
        if s.open then XP.Draw(s) end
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
        if s.gainStart then
            XP.AnimateGain(s)
            if not s.gainStart then schedule() end
        end
        if s.fade then
            s.fade=s.fade-dt
            if s.fade<=0 then s.close() else s.panel:SetAlpha(s.fade/FADE) end
        elseif s.open and not s.pinned and MouseIsOver then
            -- 旧客户端切换窗口时可能漏发 OnLeave，只在悬停期间复核鼠标位置。
            s.checkMouse=s.checkMouse-dt
            if s.checkMouse<=0 then
                s.checkMouse=.1
                if not MouseIsOver(s.bar) then s.leaveBar() end
            end
        end
        if s.verify then
            s.verify=s.verify-dt
            if s.verify<=0 then
                if XP.VerifyKill(s,true) then XP.Estimate(s) XP.Draw(s) end
                schedule()
            end
        end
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
        if s.visible and (s.open or (s.caption:IsShown() and XP.Net(s)>0)) then
            s.timer=(s.timer or 0)+dt
            if s.timer>=1 then
                s.timer=0
                XP.Draw(s,true)
            end
        end
    end
    local function close()
        s.pinned,s.open,s.fade=false,false,nil
        if s.panel then s.panel:Hide() s.panel.placed=nil end
        schedule()
    end
    local function open()
        if not s.visible or not s.start or DFUI.Interaction and DFUI.Interaction.mode then
            s.pinned=false
            return
        end
        -- 旧版 pfQuest 或延迟可用的任务链接可能没有索引变更回调。
        if not s.open and not s.fighting and (s.unknown+s.missing>0 or not s.lookup and DFUI.MapQuestCompat.Log()) then
            s.invalidate()
        end
        s.open,s.fade,s.checkMouse=true,nil,.1
        if s.panel then s.panel:SetAlpha(1) end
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
            elseif IsShiftKeyDown and IsShiftKeyDown() and not s.fighting then
                s.pinned=true
                open()
            end
        end
    end
    s.bar:SetScript("OnMouseDown",s.click)
    s.caption:SetScript("OnShow",function() XP.Draw(s) schedule() end)
    s.caption:SetScript("OnHide",schedule)
    local inside=false
    function s.refreshText()
        local db=DFUI.tempDB.Xprep
        if db.showXpText and (inside or not db.hoverXP) then
            s.caption:Show()
        else
            s.caption:Hide()
        end
    end
    s.bar:SetScript("OnEnter",function()
        inside=true
        s.refreshText()
        open()
    end)
    function s.leaveBar()
        inside=false
        if s.open and not s.pinned then
            s.open,s.fade=false,FADE
            schedule()
        end
        s.refreshText()
    end
    s.bar:SetScript("OnLeave",s.leaveBar)
    s.bar:SetScript("OnHide",function()
        inside=false
        XP.StopGain(s)
        s.refreshText()
        close()
    end)
    s.close=close
    driver:SetScript("OnEvent",function()
        if event=="QUEST_LOG_UPDATE" then s.invalidate()
        elseif event=="CHAT_MSG_COMBAT_XP_GAIN" then
            if XP.RecordKill(s,nil,arg1) then XP.Estimate(s) XP.Draw(s) end
        elseif event=="PLAYER_TARGET_CHANGED" then
            if s.pair then XP.ClearPair(s) schedule() end
        elseif event=="PLAYER_REGEN_DISABLED" then
            s.fighting=true
            if s.dirty then discardPrediction() end
            if s.panel then s.panel.finish() XP.PanelMouse(s) end
            schedule()
        elseif event=="PLAYER_REGEN_ENABLED" then
            s.fighting=false
            if s.panel then XP.PanelMouse(s) end
            schedule()
        elseif event=="PLAYER_ENTERING_WORLD" then
            s.fighting=inCombat()
            XP.ResetKills(s)
            XP.RefreshModes()
            setup:UpdateXPBar(nil,true)
            s.invalidate()
            schedule()
        end
    end)
    function s.watch(watch)
        if watch then
            driver:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
            driver:RegisterEvent("PLAYER_TARGET_CHANGED")
            driver:RegisterEvent("QUEST_LOG_UPDATE")
            driver:RegisterEvent("PLAYER_REGEN_DISABLED")
            driver:RegisterEvent("PLAYER_REGEN_ENABLED")
            driver:RegisterEvent("PLAYER_ENTERING_WORLD")
            s.fighting=inCombat()
            s.invalidate()
        else
            XP.ResetKills(s)
            driver:UnregisterAllEvents()
            s.dirty,s.lookup=nil,nil
            s.ready,s.count,s.pending,s.todo,s.unknown,s.missing=0,0,0,0,0,0
            close()
        end
    end
end
