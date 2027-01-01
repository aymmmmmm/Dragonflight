DFUI:NewDefaults("Ui", {
    enabled = {true},
    hideErrorMessage = {false, "checkbox", nil, nil, "界面调整", 1, "隐藏顶部UI错误消息(例如'法术尚未准备好')", nil, nil},
    controlWarn = {true, "checkbox", nil, nil, "界面调整", 6, "失控时显示蓝色侧边", "需要客户端支持 HasFullControl。乘坐航线、死亡或状态未知时不显示。"},
    lowHpWarn = {true, "checkbox", nil, nil, "界面调整", 2, "低血量时显示红色边框", nil, nil},
    lowHpThreshold = {70, "slider", {5, 95, 5}, "lowHpWarn", "界面调整", 3, "低血量警告的生命值阈值", nil, nil},
    cameraDistanceFactor = {3, "slider", {1, 5, 1}, nil, "界面调整", 4, "扩展最大镜头距离", nil, nil},
    showPlates = {false, "checkbox", nil, nil, "姓名板显隐", 5, "仅在战斗中显示姓名板", nil, nil},
})

DFUI:NewMod("Ui", 5, function()
    -- locals
    local U=DFUI_Libs.libunitscan
    local UnitHealth = UnitHealth
    local UnitHealthMax = UnitHealthMax
    local GetTime = GetTime
    local sin = math.sin

    -- (面板美化代码已迁移到 modules/panels/)

    -- optionsframe
    do
        local f = CreateFrame("Frame")
        f:RegisterEvent("PLAYER_ENTERING_WORLD")
        f:SetScript("OnEvent", function ()
            if not UIOptionsFrame then return end
            UIOptionsFrame:SetParent(UIParent)
            UIOptionsFrame:SetWidth(1024)
            UIOptionsFrame:SetHeight(700)
            UIOptionsFrame:SetFrameStrata("DIALOG")
            UIOptionsFrame:ClearAllPoints()
            UIOptionsFrame:SetPoint("CENTER", 0, 0)
            UIOptionsFrameTab1:SetFrameLevel(10)
            UIOptionsFrameTab2:SetFrameLevel(10)
            UIOptionsFrameDefaults:SetFrameLevel(10)
            UIOptionsFrameCancel:SetFrameLevel(10)
            UIOptionsFrameOkay:SetFrameLevel(10)
            UIOptionsFrame:SetHitRectInsets(0,0,0,50)
        end)

    end

    -- timer frame
    do
        DFUI.Tweaks:After(_G,"UIParent_ManageFramePositions",function()
            local timerPos = DFUI_FRAMEPOS and DFUI_FRAMEPOS['QuestTimerFrame']
            if not (timerPos and DFUI:ApplyFramePos(QuestTimerFrame, timerPos)) then
                QuestTimerFrame:ClearAllPoints()
                QuestTimerFrame:SetPoint('TOPRIGHT', Minimap, 'BOTTOMLEFT', -20, 40)
            end
        end)
        QuestTimerFrame:Show()
    end

    -- callbacks
    local callbacks = {}

    callbacks.hideErrorMessage = function (value)
        if value then
            UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
        else
            UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
        end
    end

    local control
    callbacks.controlWarn=function(value)
        if control then
            control:Hide()
            control:UnregisterAllEvents()
            control:SetScript("OnUpdate",nil)
        end
        if not value or type(HasFullControl)~="function" then return end
        if not control then
            control=CreateFrame("Frame",nil,UIParent)
            DFUI.controlWarnFrame=control
            control:SetFrameStrata("BACKGROUND")
            control:SetAllPoints(UIParent)
            control:EnableMouse(false)
            control.edges={}
            for i,side in ipairs({"LEFT","RIGHT"}) do
                local edge=control:CreateTexture(nil,"BACKGROUND")
                edge:SetTexture("Interface\\Buttons\\WHITE8X8")
                edge:SetPoint("TOP"..side,control,"TOP"..side,0,0)
                edge:SetPoint("BOTTOM"..side,control,"BOTTOM"..side,0,0)
                edge:SetWidth(48)
                edge:SetGradientAlpha("HORIZONTAL",.18,.55,1,i==1 and .75 or 0,.18,.55,1,i==1 and 0 or .75)
                edge:Hide()
                control.edges[i]=edge
            end
        end
        local nextCheck=0
        local function check()
            local ok,full=pcall(HasFullControl)
            local lost=ok and full==false and not UnitIsDeadOrGhost("player")
                and not (UnitOnTaxi and UnitOnTaxi("player"))
            if control.lost~=lost then
                control.lost=lost
                for _,edge in ipairs(control.edges) do if lost then edge:Show() else edge:Hide() end end
            end
            nextCheck=GetTime()+.1
        end
        control:RegisterEvent("PLAYER_LEAVING_WORLD")
        control:RegisterEvent("PLAYER_ENTERING_WORLD")
        control:SetScript("OnEvent",function()
            if event=="PLAYER_LEAVING_WORLD" then control:Hide() else check() control:Show() end
        end)
        control:SetScript("OnUpdate",function() if GetTime()>=nextCheck then check() end end)
        check()
        control:Show()
    end

    callbacks.lowHpWarn = function(value)
        if not DFUI.lowHpWarnFrame then
            local frame = CreateFrame("Frame", "DFUI_LowHpWarnFrame", UIParent)
            frame:SetFrameStrata("BACKGROUND")
            frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
            frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
            frame:Hide()

            local top = frame:CreateTexture(nil, "BACKGROUND")
            top:SetTexture("Interface\\Buttons\\WHITE8X8")
            top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
            top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
            top:SetHeight(64)
            top:SetGradientAlpha("VERTICAL", 1, 0, 0, 0, 1, 0, 0, 0.7)

            local bottom = frame:CreateTexture(nil, "BACKGROUND")
            bottom:SetTexture("Interface\\Buttons\\WHITE8X8")
            bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
            bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            bottom:SetHeight(64)
            bottom:SetGradientAlpha("VERTICAL", 1, 0, 0, 0.7, 1, 0, 0, 0)

            local left = frame:CreateTexture(nil, "BACKGROUND")
            left:SetTexture("Interface\\Buttons\\WHITE8X8")
            left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
            left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
            left:SetWidth(64)
            left:SetGradientAlpha("HORIZONTAL", 1, 0, 0, 0.7, 1, 0, 0, 0)

            local right = frame:CreateTexture(nil, "BACKGROUND")
            right:SetTexture("Interface\\Buttons\\WHITE8X8")
            right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
            right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            right:SetWidth(64)
            right:SetGradientAlpha("HORIZONTAL", 1, 0, 0, 0, 1, 0, 0, 0.7)

            -- store
            frame.textures = {top, bottom, left, right}
            frame.pulseTime = 0
            frame.baseAlpha = 0.1

            DFUI.lowHpWarnFrame = frame

            local healthCheckFrame = CreateFrame("Frame")
            local function percent()
                local maxHP = UnitHealthMax("player")
                if not maxHP or maxHP <= 0 or UnitIsDeadOrGhost("player") then return end
                local hp = UnitHealth("player")
                if hp then return hp / maxHP * 100 end
            end
            local function hideWarning()
                if frame:IsShown() then frame:Hide() end
                if frame.pulseTime~=0 then frame.pulseTime=0 end
                if DFUI.activeScripts["LowHpWarnScript"] then DFUI.activeScripts["LowHpWarnScript"]=false end
            end
            local function reset()
                healthCheckFrame.minimum, healthCheckFrame.tick = nil, nil
                hideWarning()
            end
            healthCheckFrame.reset = reset
            healthCheckFrame:SetScript("OnEvent", function()
                if event=="PLAYER_LEAVING_WORLD" then
                    healthCheckFrame.away=true
                    healthCheckFrame:SetScript("OnUpdate",nil)
                    reset()
                    return
                elseif event=="PLAYER_ENTERING_WORLD" then
                    healthCheckFrame.away=nil
                    healthCheckFrame:SetScript("OnUpdate",healthCheckFrame.updateFunc)
                elseif healthCheckFrame.away then return
                elseif event~="PLAYER_DEAD" and event~="PLAYER_ALIVE" and event~="PLAYER_UNGHOST"
                    and arg1~="player" and not (arg1 and UnitIsUnit(arg1,"player")) then return end
                U.PlayerLife(healthCheckFrame,event)
                healthCheckFrame.died=U.PendingDeath(healthCheckFrame,"player")
                if healthCheckFrame.died then reset() return end
                local hp = percent()
                if not hp then reset() return end
                -- 两次绘制间可能多次掉血和回血。报警取最低点，真实血条仍显示最终值。
                if hp <= DFUI:GetTempDB("Ui", "lowHpThreshold") then
                    healthCheckFrame.minimum = math.min(hp, healthCheckFrame.minimum or hp)
                    healthCheckFrame.tick = nil
                end
            end)
            local updateFunc = function()
                if this.died then return end
                local now=GetTime()
                if (this.tick or 0)>now then return end
                this.tick=now+0.01

                local healthPercent = percent()
                if not healthPercent then reset() return end
                if this.minimum then
                    healthPercent = math.min(healthPercent, this.minimum)
                    this.minimum = nil
                end
                local threshold = DFUI:GetTempDB("Ui", "lowHpThreshold")
                if healthPercent <= threshold and threshold > 0 then
                    if not frame:IsShown() then frame:Show() end
                    if not DFUI.activeScripts["LowHpWarnScript"] then DFUI.activeScripts["LowHpWarnScript"]=true end

                    -- calculate alpha
                    -- at threshold: alpha = 0.1, at 0% hp: alpha = 1.0
                    local alphaMultiplier = (threshold - healthPercent) / threshold
                    alphaMultiplier = math.max(0, math.min(1, alphaMultiplier))
                    local baseAlpha = 0.1 + (0.9 * alphaMultiplier)

                    -- calculate pulse speed
                    -- lower health = faster pulsing
                    local pulseSpeed = 1 + (7 * alphaMultiplier)

                    -- update pulse time
                    frame.pulseTime = frame.pulseTime + (arg1 * pulseSpeed)

                    -- calculate pulse factor using sine wave
                    local pulseFactor = (sin(frame.pulseTime) + 1) / 2 -- normalized to 0-1

                    -- apply pulsing to alpha
                    local finalAlpha = baseAlpha * (0.3 + 0.7 * pulseFactor) -- pulse between 30% and 100% of base alpha

                    -- update
                    for i = 1, 4 do
                        local texture = frame.textures[i]
                        if i == 1 then
                            texture:SetGradientAlpha("VERTICAL", 1, 0, 0, 0, 1, 0, 0, 0.7 * finalAlpha)
                        elseif i == 2 then
                            texture:SetGradientAlpha("VERTICAL", 1, 0, 0, 0.7 * finalAlpha, 1, 0, 0, 0)
                        elseif i == 3 then
                            texture:SetGradientAlpha("HORIZONTAL", 1, 0, 0, 0.7 * finalAlpha, 1, 0, 0, 0)
                        else
                            texture:SetGradientAlpha("HORIZONTAL", 1, 0, 0, 0, 1, 0, 0, 0.7 * finalAlpha)
                        end
                    end
                else
                    hideWarning()
                end
            end

            healthCheckFrame.updateFunc = updateFunc

            DFUI.healthCheckFrame = healthCheckFrame
        end

        local check = DFUI.healthCheckFrame
        if value then
            if not check.enabled then
                check:RegisterEvent("UNIT_HEALTH")
                check:RegisterEvent("UNIT_MAXHEALTH")
                check:RegisterEvent("UNIT_FLAGS")
                check:RegisterEvent("PLAYER_DEAD")
                check:RegisterEvent("PLAYER_ALIVE")
                check:RegisterEvent("PLAYER_UNGHOST")
                check:RegisterEvent("PLAYER_ENTERING_WORLD")
                check:RegisterEvent("PLAYER_LEAVING_WORLD")
                check:SetScript("OnUpdate", check.updateFunc)
                check.enabled = true
            end
        else
            check:UnregisterAllEvents()
            check:SetScript("OnUpdate", nil)
            check.away,check.died,check.deathHP=nil,nil,nil
            check.enabled = nil
            check.reset()
        end
    end

    callbacks.lowHpThreshold = function(value)
        if DFUI.lowHpWarnFrame and DFUI.lowHpWarnFrame:IsShown() then
            DFUI.healthCheckFrame.tick = 0
        end
    end

    callbacks.cameraDistanceFactor = function(value)
        SetCVar("CameraDistanceMaxFactor", value)
    end

    DFUI.activeScripts["LowHpWarnScript"] = false

    -- execute  callbacks
    DFUI:NewCallbacks("Ui", callbacks)
    -- NewCallbacks immediately applies the initial value. Let other addons
    -- establish ownership before changing the client's plate visibility.
    DFUI.Tweaks:Login(function()
        DFUI:NewCallbacks("Ui",{showPlates=function()
            DFUI_Libs.libnameplate:WatchVisibility()
        end})
    end)
end)
