DFUI:NewDefaults("Gui-home", {
    enabled = {true},

})

DFUI:NewMod("Gui-home", 3, function()
    --=================
    -- SETUP
    --=================
    local Base = DFUI.gui.Base
    local Setup = {
        PULSE_UPDATE_INTERVAL = 0.005,
        HOME_FADE_TIME = 0.1,
        HOME_STAY_TIME = 0.3,
        HOME_PAUSE_TIME = 0.01,
        HOME_TEXTS = {"巨龙时代", "UI"},

        HOME_PULSE_SPEED = 1.3,
        HOME_MIN_ALPHA = 0.5,
        HOME_MAX_ALPHA = 1.0,

        logoTex = nil,
        logoText = nil,
        logoStarted = false,
    }

    function Setup:Logo()
        local panel = Base.scrollChildren[1]
        local frame = CreateFrame("Frame", nil, panel)
        frame:SetWidth(128)
        frame:SetHeight(128)
        frame:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -36)

        Setup.logoText = DFUI.tools.CreateFont(frame, 14, Setup.HOME_TEXTS[1], DFUI.Typography.white, "CENTER")
        Setup.logoText:SetPoint("CENTER", frame, "CENTER", 0, 0)
        Setup.logoText:SetTextColor(1, 1, 1, 0)

        Setup.logoTex = frame:CreateTexture()
        Setup.logoTex:SetAllPoints(frame)
        Setup.logoTex:SetTexture(DFUI:GetInfoOrCons("tex") .. "gui\\dfui_logo")
        Setup.logoTex:SetAlpha(0)

        local accumulatedTime = 0
        local cur = 1
        local phase = "fadein"
        local logo = false
        local done = false
        local pulseTime = 0
        local wasVisible = Base.mainFrame:IsShown() and Base.selectedTab == 1
        DFUI.activeScripts["GUI HomeAnimation"] = wasVisible

        local updateScript = function()
            if (this.tick or 0) > GetTime() then return end
            this.tick = GetTime() + Setup.PULSE_UPDATE_INTERVAL

            local isVisible = Base.mainFrame:IsShown() and Base.selectedTab == 1

            if isVisible ~= wasVisible then
                DFUI.activeScripts["GUI HomeAnimation"] = isVisible
                wasVisible = isVisible
            end

            if not isVisible then return end

            accumulatedTime = accumulatedTime + Setup.PULSE_UPDATE_INTERVAL
            local t = accumulatedTime

            if logo then
                if not done then
                    local a = t / Setup.HOME_FADE_TIME
                    if a >= 1 then
                        a = 1
                        done = true
                        pulseTime = accumulatedTime
                    end
                    Setup.logoTex:SetAlpha(a)
                else
                    local pt = accumulatedTime - pulseTime
                    local p = (math.sin(pt * math.pi * 2 * Setup.HOME_PULSE_SPEED + math.pi/2) + 1) / 2
                    Setup.logoTex:SetAlpha(Setup.HOME_MIN_ALPHA + p * (Setup.HOME_MAX_ALPHA - Setup.HOME_MIN_ALPHA))
                end

            else
                if phase == "fadein" then
                    local a = t / Setup.HOME_FADE_TIME
                    if a >= 1 then
                        a = 1
                        phase = "stay"
                        accumulatedTime = 0
                    end
                    if cur == 1 then
                        Setup.logoText:SetTextColor(1, .82, 0, a)
                    else
                        Setup.logoText:SetTextColor(1, 1, 1, a)
                    end
                elseif phase == "stay" then
                    if t >= Setup.HOME_STAY_TIME then
                        phase = "fadeout"
                        accumulatedTime = 0
                    end
                elseif phase == "fadeout" then
                    local a = 1 - (t / Setup.HOME_FADE_TIME)
                    if a <= 0 then
                        a = 0
                        phase = "pause"
                        accumulatedTime = 0
                    end
                    if cur == 1 then
                        Setup.logoText:SetTextColor(1, .82, 0, a)
                    else
                        Setup.logoText:SetTextColor(1, 1, 1, a)
                    end
                elseif phase == "pause" then
                    if t >= Setup.HOME_PAUSE_TIME then
                        cur = cur + 1
                        if cur > table.getn(Setup.HOME_TEXTS) then
                            Setup.logoText:Hide()
                            logo = true
                            Setup.logoStarted = true
                            accumulatedTime = 0
                        else
                            Setup.logoText:SetText(Setup.HOME_TEXTS[cur])
                            phase = "fadein"
                            accumulatedTime = 0
                        end
                    end
                end
            end
        end

        local animationFrame = CreateFrame("Frame",nil,panel)
        animationFrame:SetScript("OnHide",function()
            wasVisible=false
            DFUI.activeScripts["GUI HomeAnimation"]=false
        end)
        animationFrame:SetScript("OnUpdate", updateScript)

    end

    Setup:Logo()
    DFUI.gui.Home = Setup
end)