DFUI:NewDefaults("Xprep", {
    enabled = { true },
    xprepDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    xprepColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改经验/声望颜色", "不改变填充颜色。经验条按有无休息经验变色，声望条按声望等级变色。", nil},
    bgAlpha = {0.5, "slider", {0, 1, 0.1}, nil, "外观", 3, "调整经验和声望条的背景透明度", nil, nil},
    showXpBar = {true, "checkbox", nil, nil, "经验条", 4, "显示或隐藏经验条", "60 级时自动隐藏。", nil},
    showXpText = {true, "checkbox", nil, "showXpBar", "经验条", 5, "显示或隐藏经验条上的经验文字", "「仅悬停时显示」和「仅获得后显示」都不勾选时，文字始终显示。", nil},
    hoverXP = {true, "checkbox", nil, "showXpText", "经验条", 6, "悬停经验条时显示经验文字", nil, nil},
    showXpOnGain = {true, "checkbox", nil, "showXpText", "经验条", 7, "获得经验后显示经验值 5 秒", nil, nil},
    xpBarTextSize = {12, "slider", {8, 20, 1}, "showXpText", "经验条", 8, "调整经验条文字的字体大小", nil, nil},
    xpBarHeight = {12, "slider", {5, 20, 1}, "showXpBar", "经验条", 9, "调整经验条的高度", nil, nil},
    xpBarWidth = {400, "slider", {200, 700, 1}, "showXpBar", "经验条", 10, "调整经验条的宽度", nil, nil},
    xpBarAlpha = {1, "slider", {0.1, 1, 0.1}, "showXpBar", "经验条", 11, "调整经验条的透明度", nil, nil},
    barFont = {"BigNoodleTitling", "dropdown", {
        "FRIZQT__.TTF",
        "Expressway",
        "Homespun",
        "Hooge",
        "Myriad-Pro",
        "Prototype",
        "PT-Sans-Narrow-Bold",
        "PT-Sans-Narrow-Regular",
        "RobotoMono",
        "BigNoodleTitling",
        "Continuum",
        "DieDieDie"
    }, nil, "字体", 12, "更改经验和声望条使用的字体", nil, nil},
    showRepText = {true, "checkbox", nil, nil, "声望条", 13, "显示或隐藏声望条上的声望文字", "「仅悬停时显示」和「仅获得后显示」都不勾选时，文字始终显示。", nil},
    autoTrack = {true, "checkbox", nil, nil, "声望条", 14, "自动追踪获得声望的阵营", nil, nil},
    hoverRep = {true, "checkbox", nil, "showRepText", "声望条", 15, "悬停声望条时显示声望文字", nil, nil},
    showRepOnGain = {true, "checkbox", nil, "showRepText", "声望条", 16, "获得声望后显示声望值 5 秒", nil, nil},
    repBarTextSize = {11, "slider", {8, 20, 1}, "showRepText", "声望条", 17, "调整声望条文字的字体大小", nil, nil},
    repBarHeight = {10, "slider", {5, 20, 1}, nil, "声望条", 18, "调整声望条的高度", nil, nil},
    repBarWidth = {300, "slider", {200, 700, 1}, nil, "声望条", 19, "调整声望条的宽度", nil, nil},
    repBarAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "声望条", 20, "调整声望条的透明度", nil, nil},
})

local art = {
    fill = DFUI:GetInfoOrCons("tex").."xprep\\main.tga",
    edge = DFUI:GetInfoOrCons("tex").."xprep\\border_half.tga",
}
DFUI.XprepArt = art

-- The 512 x 32 half-frame has rails at y=6 and 24. Align their centers to the
-- fill edges and mirror at the center tick (x=509), skipping transparent padding.
function art.Layout(width, height)
    return width / 2 * 509 / (509 - 2.5), height * 32 / 18, height * 6 / 18
end

function art.Border(texture, right)
    texture:SetTexture(art.edge)
    local u = 509 / 512
    texture:SetTexCoord(right and u or 0, right and 0 or u, 0, 1)
end

local function resize(bar, left, right, width, height)
    bar:SetWidth(width)
    bar:SetHeight(height)
    local half, h, top = art.Layout(width, height)
    left:ClearAllPoints()
    right:ClearAllPoints()
    left:SetPoint("TOPRIGHT", bar, "TOP", 0, top)
    right:SetPoint("TOPLEFT", bar, "TOP", 0, top)
    left:SetWidth(half)
    right:SetWidth(half)
    left:SetHeight(h)
    right:SetHeight(h)
end

DFUI:NewMod("Xprep", 1, function()
    local f2 = CreateFrame("Frame")
    f2:RegisterEvent("PLAYER_ENTERING_WORLD")
    f2:SetScript("OnEvent", function()
        f2:UnregisterEvent("PLAYER_ENTERING_WORLD")

        local Setup = {
            fontpath = DFUI:GetInfoOrCons("font"),

            xpBar = nil,
            xpBarBg = nil,
            xpBarLeftBorder = nil,
            xpBarRightBorder = nil,
            xpBarText = nil,

            repBar = nil,
            repBarBg = nil,
            repBarLeftBorder = nil,
            repBarRightBorder = nil,
            repBarText = nil,

            colors = {
                dark = { 0.2, 0.2, 0.2 },
                light = { 1, 1, 1 },
            },
        }

        -- 悬停和获得后的五秒显示可以重叠。任一状态结束时重新判断，不能直接隐藏。
        local function BindText(bar, text, driver, master, hover, gain, scriptName)
            local inside, remaining = false, 0
            local function display()
                local hoverOnly = DFUI:GetTempDB("Xprep", hover)
                local timed = DFUI:GetTempDB("Xprep", gain)
                if DFUI:GetTempDB("Xprep", master) and
                    ((not hoverOnly and not timed) or (hoverOnly and inside) or (timed and remaining > 0)) then
                    text:Show()
                else
                    text:Hide()
                end
            end
            local function stop()
                remaining = 0
                driver:SetScript("OnUpdate", nil)
                DFUI.activeScripts[scriptName] = false
            end
            local function tick()
                remaining = remaining - arg1
                if remaining <= 0 then
                    stop()
                    display()
                end
            end
            bar:SetScript("OnEnter", function() inside = true display() end)
            bar:SetScript("OnLeave", function() inside = false display() end)
            bar:SetScript("OnHide", function() inside = false stop() display() end)
            return function(gained, reset)
                if reset or not bar:IsShown() or not DFUI:GetTempDB("Xprep", master)
                    or not DFUI:GetTempDB("Xprep", gain) then
                    stop()
                elseif gained then
                    remaining = 5
                    driver:SetScript("OnUpdate", tick)
                    DFUI.activeScripts[scriptName] = true
                end
                display()
            end
        end

        function Setup:BlizzardBars()
            KillFrame(MainMenuBarPerformanceBarFrame)
            KillFrame(MainMenuExpBar)
            KillFrame(ReputationWatchBar)
            -- 原生声望条刷新时会再次 Show 满级条，替换 Show 使其保持隐藏。
            if MainMenuBarMaxLevelBar then
                KillFrame(MainMenuBarMaxLevelBar)
                MainMenuBarMaxLevelBar.Show = function() end
            end
        end

        function Setup:XPBar()
            self.xpBar = CreateFrame("StatusBar", "DFUI_XPBar", UIParent)
            self.xpBar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 25)
            self.xpBar:SetStatusBarTexture(art.fill)
            self.xpBar:SetStatusBarColor(0.58, 0, 0.55)
            self.xpBar:EnableMouse(true)

            self.xpBarBg = self.xpBar:CreateTexture(nil, "BACKGROUND")
            self.xpBarBg:SetAllPoints(self.xpBar)
            self.xpBarBg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
            self.xpBarBg:SetVertexColor(0.1, 0.1, 0.1, 0.8)

            -- 刚获得段和休息奖励段接在填充后面，三段互不重叠。放在 BORDER 层，边框和文字仍在最上面。
            self.xpBarGain = self.xpBar:CreateTexture(nil, "BORDER")
            self.xpBarGain:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
            self.xpBarGain:Hide()
            self.xpBarRest = self.xpBar:CreateTexture(nil, "BORDER")
            self.xpBarRest:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
            self.xpBarRest:SetVertexColor(0.18, 0.54, 0.94, 0.65)
            self.xpBarRest:Hide()

            self.xpBarLeftBorder = self.xpBar:CreateTexture(nil, "OVERLAY")
            self.xpBarRightBorder = self.xpBar:CreateTexture(nil, "OVERLAY")
            art.Border(self.xpBarLeftBorder, false)
            art.Border(self.xpBarRightBorder, true)
            resize(self.xpBar, self.xpBarLeftBorder, self.xpBarRightBorder,
                DFUI:GetTempDB("Xprep", "xpBarWidth"), DFUI:GetTempDB("Xprep", "xpBarHeight"))
        end

        function Setup:XpBarText()
            self.xpBarText = self.xpBar:CreateFontString(nil, "OVERLAY")
            self.xpBarText:SetPoint("CENTER", self.xpBar, "CENTER", 0, 1)
            self.xpBarText:SetFont(DFUI.Typography.face, 10, "OUTLINE")
            self.xpBarText:Hide()
        end

        -- 把一段贴图放到经验条上 from 到 to 之间，宽度不足 1 像素时隐藏。
        local function segment(tex, bar, from, to, maxXP)
            local width = DFUI:GetTempDB("Xprep", "xpBarWidth")
            local x, w = width * from / maxXP, width * (to - from) / maxXP
            if w < 1 then tex:Hide() return end
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", bar, "TOPLEFT", x, 0)
            tex:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, 0)
            tex:SetWidth(w)
            tex:Show()
        end

        -- 刚获得段显示 5 秒。期间再次获得经验时，从第一笔之前的经验算起并重新计时。
        local gainFrom, gainUntil, lastXP, lastMax
        local gainTimer = CreateFrame("Frame")
        local function stopGain()
            gainFrom, gainUntil = nil, nil
            gainTimer:SetScript("OnUpdate", nil)
            DFUI.activeScripts["XpGainSegmentScript"] = false
        end
        local function gainTick()
            if not gainUntil or GetTime() >= gainUntil then
                stopGain()
                Setup:UpdateXPBar()
            end
        end

        -- level：升级事件带来的新等级，此时 UnitLevel 可能还是旧值
        -- gained：本次由获得经验的事件触发
        function Setup:UpdateXPBar(level, gained)
            local currXP = UnitXP("player")
            local maxXP = UnitXPMax("player")
            local playerLevel = level or UnitLevel("player")
            local restXP = GetXPExhaustion()

            -- 升级后经验上限变化，上一级的起点不再有意义。
            if gainFrom and (level or lastMax ~= maxXP or currXP <= gainFrom or GetTime() >= gainUntil) then stopGain() end
            if gained and lastXP and lastMax == maxXP and currXP > lastXP then
                gainFrom = gainFrom or lastXP
                gainUntil = GetTime() + 5
                gainTimer:SetScript("OnUpdate", gainTick)
                DFUI.activeScripts["XpGainSegmentScript"] = true
            end
            -- 休息经验与尺寸重绘可能先读到新经验，不能吃掉随后的获得事件。
            if gained or level or lastMax ~= maxXP then lastXP, lastMax = currXP, maxXP end

            if playerLevel >= 60 or not DFUI:GetTempDB("Xprep", "showXpBar") then
                self.xpBar:Hide()
            else
                self.xpBar:Show()
            end

            if maxXP == 0 then maxXP = 1 end
            self.xpBar:SetMinMaxValues(0, maxXP)
            -- 有刚获得段时，填充只画到获得之前的经验，后面由刚获得段接上。
            self.xpBar:SetValue(gainFrom or currXP)

            local r, g, b = 0.85, 0.4, 0.85
            if restXP and restXP > 0 then r, g, b = 0.2, 0.5, 0.9 end
            self.xpBar:SetStatusBarColor(r, g, b)

            if gainFrom then
                self.xpBarGain:SetVertexColor(r + (1 - r) * 0.44, g + (1 - g) * 0.44, b + (1 - b) * 0.44)
                segment(self.xpBarGain, self.xpBar, gainFrom, math.min(currXP, maxXP), maxXP)
            else
                self.xpBarGain:Hide()
            end
            -- 休息奖励段从当前经验画到休息经验用完的位置，最多画到条的末端。
            if restXP and restXP > 0 and currXP < maxXP then
                segment(self.xpBarRest, self.xpBar, currXP, math.min(currXP + restXP, maxXP), maxXP)
            else
                self.xpBarRest:Hide()
            end

            if self.xpBarText then
                local currPercent = math.floor((currXP / maxXP) * 100)
                local restPercent = 0
                if restXP and maxXP > 0 then
                    restPercent = math.floor((restXP / maxXP) * 100)
                end

                local restColor = '|cff999999'
                if restPercent > 0 then
                    restColor = '|cff80ccff'
                end

                self.xpBarText:SetText(currXP .. ' / ' .. maxXP .. ' - ' .. currPercent .. '% - ' .. restColor .. restPercent .. '% rested|r')
            end
        end

        function Setup:RepBar()
            self.repBar = CreateFrame("StatusBar", "DFUI_RepBar", UIParent)
            self.repBar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 5)
            self.repBar:SetStatusBarTexture(art.fill)
            self.repBar:SetStatusBarColor(0, 0.6, 0.1)
            self.repBar:EnableMouse(true)

            self.repBarBg = self.repBar:CreateTexture(nil, "BACKGROUND")
            self.repBarBg:SetAllPoints(self.repBar)
            self.repBarBg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
            self.repBarBg:SetVertexColor(0.1, 0.1, 0.1, 0.8)

            self.repBarLeftBorder = self.repBar:CreateTexture(nil, "OVERLAY")
            self.repBarRightBorder = self.repBar:CreateTexture(nil, "OVERLAY")
            art.Border(self.repBarLeftBorder, false)
            art.Border(self.repBarRightBorder, true)
            resize(self.repBar, self.repBarLeftBorder, self.repBarRightBorder,
                DFUI:GetTempDB("Xprep", "repBarWidth"), DFUI:GetTempDB("Xprep", "repBarHeight"))
        end

        function Setup:UpdateRepBar(trackedGain)
            local name, standing, min, max, value = GetWatchedFactionInfo()
            local changed = name ~= self.watchedFaction
            local gained = name and (name == trackedGain or
                (not changed and self.watchedValue and value > self.watchedValue))
            self.watchedFaction, self.watchedValue = name, value

            if name then
                self.repBar:Show()
                if max == min then max = min + 1 end
                self.repBar:SetMinMaxValues(min, max)
                self.repBar:SetValue(value)

                if standing == 1 then
                    -- hated - red
                    self.repBar:SetStatusBarColor(0.8, 0, 0)
                elseif standing == 2 then
                    -- hostile - red
                    self.repBar:SetStatusBarColor(0.8, 0, 0)
                elseif standing == 3 then
                    -- unfriendly - orange
                    self.repBar:SetStatusBarColor(0.8, 0.3, 0)
                elseif standing == 4 then
                    -- neutral - yellow
                    self.repBar:SetStatusBarColor(1, 0.82, 0)
                elseif standing == 5 then
                    -- friendly - light green
                    self.repBar:SetStatusBarColor(0.0, 0.6, 0.1)
                elseif standing == 6 then
                    -- honored - green
                    self.repBar:SetStatusBarColor(0, 0.7, 0.1)
                elseif standing == 7 then
                    -- revered - dark green
                    self.repBar:SetStatusBarColor(0, 0.8, 0.1)
                elseif standing == 8 then
                    -- exalted - teal
                    self.repBar:SetStatusBarColor(0, 0.8, 0.5)
                end

                local standingText = getglobal("FACTION_STANDING_LABEL"..standing)
                self.repBarText:SetText(name .. " - " .. standingText .. " - " .. (value-min) .. "/" .. (max-min))
            else
                self.repBar:Hide()
            end
            self.refreshRep(gained, changed and not gained)
        end

        local f = CreateFrame("Frame")
        function Setup:Run()
            Setup:BlizzardBars()
            Setup:XPBar()
            Setup:XpBarText()
            Setup:RepBar()
            -- 先创建文字再注册回调，字号、字体和悬停不再依赖 pairs 的顺序。
            self.repBarText = self.repBar:CreateFontString(nil, "OVERLAY")
            self.repBarText:SetPoint("CENTER", self.repBar, "CENTER", 0, 1)
            self.repBarText:SetFont(DFUI.Typography.face, 10, "OUTLINE")
            self.refreshXP = BindText(self.xpBar, self.xpBarText, f,
                "showXpText", "hoverXP", "showXpOnGain", "XpGainTimerScript")
            -- 进入世界的事件已注销，复用该帧作为独立的声望计时器。
            self.refreshRep = BindText(self.repBar, self.repBarText, f2,
                "showRepText", "hoverRep", "showRepOnGain", "RepGainTimerScript")
            self:UpdateRepBar()
        end

        Setup:Run()

        -- expose
        DFUI.xpBar = Setup.xpBar
        DFUI.repBar = Setup.repBar

        -- callbacks
        local callbacks = {}

        callbacks.showXpBar = function()
            Setup:UpdateXPBar()
            Setup.refreshXP()
        end

        callbacks.xprepDarkMode = function(value)
            local intensity = DFUI:GetTempDB("Xprep", "xprepDarkMode") or 0
            local xprepColor = DFUI:GetTempDB("Xprep", "xprepColor")
            local r, g, b = xprepColor[1] * (1 - intensity), xprepColor[2] * (1 - intensity), xprepColor[3] * (1 - intensity)
            local color = value and {r, g, b} or {1, 1, 1}

            if Setup.xpBarLeftBorder then
                Setup.xpBarLeftBorder:SetVertexColor(color[1], color[2], color[3])
            end
            if Setup.xpBarRightBorder then
                Setup.xpBarRightBorder:SetVertexColor(color[1], color[2], color[3])
            end

            if Setup.repBarLeftBorder then
                Setup.repBarLeftBorder:SetVertexColor(color[1], color[2], color[3])
            end
            if Setup.repBarRightBorder then
                Setup.repBarRightBorder:SetVertexColor(color[1], color[2], color[3])
            end
        end

        callbacks.xprepColor = function(value)
            local intensity = DFUI:GetTempDB("Xprep", "xprepDarkMode") or 0
            local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

            if Setup.xpBarLeftBorder then
                Setup.xpBarLeftBorder:SetVertexColor(r, g, b)
            end
            if Setup.xpBarRightBorder then
                Setup.xpBarRightBorder:SetVertexColor(r, g, b)
            end

            if Setup.repBarLeftBorder then
                Setup.repBarLeftBorder:SetVertexColor(r, g, b)
            end
            if Setup.repBarRightBorder then
                Setup.repBarRightBorder:SetVertexColor(r, g, b)
            end
        end

        callbacks.barFont = function(value)
            local fontPath = GetFontPath(value)

            if Setup.xpBarText then
                local _, size = Setup.xpBarText:GetFont()
                size = size or 10
                Setup.xpBarText:SetFont(fontPath, size, "OUTLINE")
            end
            if Setup.repBarText then
                local _, size = Setup.repBarText:GetFont()
                size = size or 10
                Setup.repBarText:SetFont(fontPath, size, "OUTLINE")
            end
        end

        callbacks.xpBarWidth = function()
            resize(Setup.xpBar, Setup.xpBarLeftBorder, Setup.xpBarRightBorder,
                DFUI:GetTempDB("Xprep", "xpBarWidth"), DFUI:GetTempDB("Xprep", "xpBarHeight"))
            Setup:UpdateXPBar()
        end
        callbacks.xpBarHeight = callbacks.xpBarWidth

        callbacks.xpBarAlpha = function(value)
            Setup.xpBar:SetAlpha(value)
        end

        callbacks.hoverXP = function() Setup.refreshXP() end
        callbacks.showXpOnGain = callbacks.hoverXP
        callbacks.showXpText = callbacks.hoverXP

        callbacks.xpBarTextSize = function(value)
            if Setup.xpBarText then
                local fontValue = DFUI:GetTempDB("Xprep", "barFont")
                local fontPath = GetFontPath(fontValue)
                Setup.xpBarText:SetFont(fontPath, value, "OUTLINE")
            end
        end

        callbacks.repBarWidth = function()
            resize(Setup.repBar, Setup.repBarLeftBorder, Setup.repBarRightBorder,
                DFUI:GetTempDB("Xprep", "repBarWidth"), DFUI:GetTempDB("Xprep", "repBarHeight"))
        end
        callbacks.repBarHeight = callbacks.repBarWidth

        callbacks.repBarAlpha = function(value)
            Setup.repBar:SetAlpha(value)
        end

        callbacks.showRepText = function() Setup.refreshRep() end
        callbacks.showRepOnGain = callbacks.showRepText
        callbacks.hoverRep = callbacks.showRepText

        callbacks.repBarTextSize = function(value)
            if Setup.repBarText then
                local fontValue = DFUI:GetTempDB("Xprep", "barFont")
                local fontPath = GetFontPath(fontValue)
                Setup.repBarText:SetFont(fontPath, value, "OUTLINE")
            end
        end

        -- 仅自动追踪时处理聊天消息。手动追踪的声望增长由 UPDATE_FACTION 判断。
        local repPattern = FACTION_STANDING_INCREASED
        if repPattern and repPattern ~= "" then
            repPattern = string.gsub(repPattern, "([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
            repPattern = string.gsub(repPattern, "%%d", "%%d+")
            repPattern = string.gsub(repPattern, "%%s", "(.+)")
        end
        callbacks.autoTrack = function(value)
            if value and repPattern and repPattern ~= "" then
                f:RegisterEvent("CHAT_MSG_COMBAT_FACTION_CHANGE")
            else
                f:UnregisterEvent("CHAT_MSG_COMBAT_FACTION_CHANGE")
            end
        end

        local function TrackGain(message)
            if type(message) ~= "string" then return end
            local _, _, factionName = string.find(message, repPattern)
            if not factionName then return end
            for i = 1, GetNumFactions() do
                if GetFactionInfo(i) == factionName then
                    SetWatchedFactionIndex(i)
                    Setup:UpdateRepBar(factionName)
                    return
                end
            end
        end

        callbacks.bgAlpha = function(value)
            if Setup.xpBarBg then
                Setup.xpBarBg:SetVertexColor(0.1, 0.1, 0.1, value)
            end
            if Setup.repBarBg then
                Setup.repBarBg:SetVertexColor(0.1, 0.1, 0.1, value)
            end
        end

        f:RegisterEvent("PLAYER_XP_UPDATE")
        f:RegisterEvent("PLAYER_LEVEL_UP")
        f:RegisterEvent("UPDATE_FACTION")
        f:RegisterEvent("UPDATE_EXHAUSTION")
        f:SetScript("OnEvent", function()
            if event == "UPDATE_FACTION" then
                Setup:UpdateRepBar()
            elseif event == "CHAT_MSG_COMBAT_FACTION_CHANGE" then
                TrackGain(arg1)
            else
                Setup:UpdateXPBar(event == "PLAYER_LEVEL_UP" and arg1 or nil, event == "PLAYER_XP_UPDATE")
                if event == "PLAYER_XP_UPDATE" then Setup.refreshXP(true) end
            end
        end)

        Setup:UpdateXPBar()
        DFUI:NewCallbacks("Xprep", callbacks)
    end)
end)
