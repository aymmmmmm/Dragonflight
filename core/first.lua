setfenv(1, DFUI:GetEnv())

local Setup = {
    welcomeConfig = {
        width = 450,
        height = 400,
        timerDuration = 10,
        barWidth = 200,
        barHeight = 3,
        fadeTime = 0.4,
    },

    patchConfig = {
        width = 400,
        height = 210,
        timerDuration = 10,
        barWidth = 200,
        barHeight = 3,
        title = "|cFFFF0000Important Patch Warning|r",
        text = "Patch 2.0.11 implemented the pvp icon natively.\n\nDo not place the 'TargetingFrame' folder into\nyour WoW/Interface/ dir anymore.\nDeactivate module for Blizzard default.",
        additionalText = "",
        version = "2.0.0",
    },

    welcomeFrame = nil,
}

-- 预设值可能是颜色等表，按内容比较。
local function SameValue(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for key, value in pairs(a) do
        if not SameValue(value, b[key]) then return false end
    end
    for key in pairs(b) do
        if a[key] == nil then return false end
    end
    return true
end

function Setup:TempDBForSwitching(isDarkMode)
    local src = isDarkMode and DFUI.profiles.darkMode or DFUI.profiles.lightMode
    local other = isDarkMode and DFUI.profiles.lightMode or DFUI.profiles.darkMode
    if not src or not other then return end

    -- 档案由账号内角色共用，只写入两份预设取值不同的主题键，其余设置保持当前值。
    -- 预设中没有默认值声明的键已停用，不写入。
    for moduleName, moduleTable in pairs(src) do
        local defaults = DFUI.defaults[moduleName]
        if defaults and DFUI.tempDB[moduleName] then
            local otherTable = other[moduleName] or {}
            for key, value in pairs(moduleTable) do
                if defaults[key] and not SameValue(value, otherTable[key]) then
                    DFUI.tempDB[moduleName][key] = value
                end
            end
        end
    end

    DFUI:TriggerAllCallbacks()
    if DFUI.gui.Base then
        DFUI.gui.Base:UpdateHandler()
    end
end

function Setup:WelcomePage()
    if not self.welcomeFrame then
        self.welcomeFrame = CreateFrame("Frame", "DFUI_WelcomeFrame", UIParent)
    end
    self.welcomeFrame:SetWidth(self.welcomeConfig.width)
    self.welcomeFrame:SetHeight(self.welcomeConfig.height)
    self.welcomeFrame:SetPoint("CENTER", 0, 0)
    self.welcomeFrame:SetFrameStrata("TOOLTIP")
    self.welcomeFrame:SetToplevel(true)
    self.welcomeFrame:SetBackdrop{
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    }
    self.welcomeFrame:EnableMouse(true)

    T.GradientLine(self.welcomeFrame, "TOP", 1)
    T.GradientLine(self.welcomeFrame, "TOP", -60, nil, 200)
    T.GradientLine(self.welcomeFrame, "TOP", -290, nil, 200)
    T.GradientLine(self.welcomeFrame, "BOTTOM", -1, 3)

    local title = DFUI.tools.CreateText(self.welcomeFrame, "windowTitle", "欢迎使用 巨龙时代")
    title:SetPoint("TOP", 0, -25)

    local text = DFUI.tools.CreateText(self.welcomeFrame, "body", "输入 |cFFFFD700/dfui|r 打开设置。\n按 Ctrl+Shift+Alt 进入编辑模式。\n\n遇到问题时，可暂时停用其他插件，\n检查问题是否仍然出现。\n\n输入 |cFFFFD700/dfbug|r 查看错误记录。\n反馈时请附上操作步骤和错误提示。")
    text:SetPoint("TOP", title, "BOTTOM", 0, -40)
    text:SetWidth(380)

    local okBtn = DFUI.tools.CreateButton(self.welcomeFrame, "确定", 65, 27)
    okBtn:SetPoint("BOTTOM", 0, 60)
    okBtn:Disable()

    local menuBtn = DFUI.tools.CreateButton(self.welcomeFrame, "菜单", 65, 27)
    menuBtn:SetPoint("TOP", okBtn, "BOTTOM", 0, -10)
    menuBtn:Disable()

    local lightBtn = DFUI.tools.CreateButton(self.welcomeFrame, "浅色模式", 50, 24, true)
    lightBtn:SetPoint("RIGHT", okBtn, "LEFT", -15, -13)
    lightBtn:SetScript("OnClick", function()
        Setup:TempDBForSwitching(false)
    end)

    local darkBtn = DFUI.tools.CreateButton(self.welcomeFrame, "深色模式", 50, 24, true)
    darkBtn:SetPoint("LEFT", okBtn, "RIGHT", 15, -13)
    darkBtn:SetScript("OnClick", function()
        Setup:TempDBForSwitching(true)
    end)

    menuBtn:SetScript("OnClick", function()
        UIFrameFadeOut(self.welcomeFrame, self.welcomeConfig.fadeTime, 1, 0)
        local hideTimer = 0
        self.welcomeFrame:SetScript("OnUpdate", function()
            hideTimer = hideTimer + arg1
            if hideTimer >= self.welcomeConfig.fadeTime then
                self.welcomeFrame:Hide()
                self.welcomeFrame:SetScript("OnUpdate", nil)
                if _G.SlashCmdList["DFUI"] then _G.SlashCmdList["DFUI"]() end
            end
        end)
        local char = UnitName("player")
        DFUI_CUR_PROFILE[char .. "_firstRun"] = true
    end)

    okBtn:SetScript("OnClick", function()
        UIFrameFadeOut(self.welcomeFrame, self.welcomeConfig.fadeTime, 1, 0)
        local hideTimer = 0
        self.welcomeFrame:SetScript("OnUpdate", function()
            hideTimer = hideTimer + arg1
            if hideTimer >= self.welcomeConfig.fadeTime then
                self.welcomeFrame:Hide()
                self.welcomeFrame:SetScript("OnUpdate", nil)
            end
        end)
        local char = UnitName("player")
        DFUI_CUR_PROFILE[char .. "_firstRun"] = true
    end)

    local barWidth = self.welcomeConfig.barWidth
    local barHeight = self.welcomeConfig.barHeight
    local timerBar = self.welcomeFrame:CreateTexture(nil, "OVERLAY")
    timerBar:SetTexture("Interface\\Buttons\\WHITE8x8")
    timerBar:SetVertexColor(1, 0.82, 0)
    timerBar:SetPoint("BOTTOM", self.welcomeFrame, "BOTTOM", 0, 5)
    timerBar:SetWidth(barWidth)
    timerBar:SetHeight(barHeight)

    local elapsed = 0
    self.welcomeFrame:SetScript("OnUpdate", function()
        elapsed = elapsed + arg1
        if elapsed >= self.welcomeConfig.timerDuration then
            okBtn:Enable()
            menuBtn:Enable()
            timerBar:Hide()
            self.welcomeFrame:SetScript("OnUpdate", nil)
            DFUI.activeScripts["WelcomePageScript"] = false
        else
            timerBar:SetWidth(barWidth * (1 - elapsed / self.welcomeConfig.timerDuration))
            DFUI.activeScripts["WelcomePageScript"] = true
        end
    end)
end

function Setup:PatchWarning()
    local patchFrame = CreateFrame("Frame", "DFUI_WelcomeFrame", UIParent)
    patchFrame:SetWidth(self.patchConfig.width)
    patchFrame:SetHeight(self.patchConfig.height)
    patchFrame:SetPoint("TOP", 0, -5)
    patchFrame:SetBackdrop{ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background"}
    patchFrame:EnableMouse(true)

    T.GradientLine(patchFrame, "TOP", -0)
    T.GradientLine(patchFrame, "BOTTOM", 0)

    local title = DFUI.tools.CreateText(patchFrame, "windowTitle", self.patchConfig.title)
    title:SetPoint("TOP", 0, -20)

    local fullText = self.patchConfig.text
    if self.patchConfig.additionalText ~= "" then
        fullText = fullText .. "\n\n|cFFFF0000" .. self.patchConfig.additionalText .. "|r"
    end

    local text = DFUI.tools.CreateText(patchFrame, "body", fullText)
    text:SetPoint("TOP", title, "BOTTOM", 0, -16)
    text:SetWidth(380)

    local okBtn = DFUI.tools.CreateButton(patchFrame, "确定", 120, 24)
    okBtn:SetPoint("BOTTOM", 0, 20)
    okBtn:Disable()

    okBtn:SetScript("OnClick", function()
        patchFrame:Hide()
        DFUI:SetTempDBNoCallback("Generic", "patchWarnVersion", self.patchConfig.version)
    end)

    local barWidth = self.patchConfig.barWidth
    local barHeight = self.patchConfig.barHeight
    local timerBar = patchFrame:CreateTexture(nil, "OVERLAY")
    timerBar:SetTexture("Interface\\Buttons\\WHITE8x8")
    timerBar:SetVertexColor(1, 0.82, 0)
    timerBar:SetPoint("BOTTOM", okBtn, "TOP", 0, 10)
    timerBar:SetWidth(barWidth)
    timerBar:SetHeight(barHeight)

    local elapsed = 0
    patchFrame:SetScript("OnUpdate", function()
        elapsed = elapsed + arg1
        if elapsed >= self.patchConfig.timerDuration then
            okBtn:Enable()
            timerBar:Hide()
            patchFrame:SetScript("OnUpdate", nil)
            DFUI.activeScripts["PatchWarningScript"] = false
        else
            timerBar:SetWidth(barWidth * (1 - elapsed / self.patchConfig.timerDuration))
            DFUI.activeScripts["PatchWarningScript"] = true
        end
    end)
end

DFUI.activeScripts["WelcomePageScript"] = false
DFUI.activeScripts["PatchWarningScript"] = false

-- init
local f = CreateFrame("Frame")
f:RegisterEvent("VARIABLES_LOADED")
f:SetScript("OnEvent", function()
    local char = UnitName("player")
    if not DFUI_CUR_PROFILE[char .. "_firstRun"] then
        Setup:WelcomePage()
    end

    -- local seenVersion = DFUI:GetTempValue("Generic", "patchWarnVersion")
    -- if seenVersion ~= Setup.patchConfig.version then
    --     -- Setup:PatchWarning()
    -- end
end)
