DFUI:NewDefaults("GUI-Dragonflight", {
    enabled = {true},
    globalFont = {"BigNoodleTitling", "dropdown", {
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
    }, nil, "主屏幕", 1, "界面字体，更换后需重载UI（预览：巨龙时代 Dragonflight 123）", nil, nil},
    smallerFrame = {true, "checkbox", nil, nil, "主屏幕", 2, "更改主框架的缩放", nil, nil},
    sideView = {.3, "slider", {.1, .8, 0.1}, nil, "主屏幕", 3, "预览区背景不透明度", "", nil},
    homeMinMaxColor = {{1, .82, 0}, "colour", nil, nil, "主屏幕", 4, "更改关闭和最小化按钮的颜色", nil, nil},
    homeTimeColor = {{1, .82, 0}, "colour", nil, nil, "主屏幕", 5, "更改主屏幕时间的颜色", nil, nil},
    guiFontScale = {1.0, "slider", {0.7, 1.5, 0.1}, nil, "主屏幕", 6, "调整配置界面字体大小（需重载UI）", "", nil},
})

DFUI:NewMod("GUI-Dragonflight", 4, function()
    local Base = DFUI.gui.Base
    local Home = DFUI.gui.Home
    if not Base or not Base.mainFrame or not Home then
        DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 无法打开设置首页，请在「诊断」中查看加载错误。")
        return
    end
    local Setup = {
        frame = nil,
        button = nil,
        timeText = nil,
        dateText = nil,
        donateText = nil,
        closeBtn = nil,
        minBtn = nil,
        gamemenuBtn = nil,
        animRan = false,
        timeRan = false
    }

    function Setup:Panel()
        if not self.frame then
            self.frame = CreateFrame("Frame", "DFUI_SupportFrame", Base.scrollChildren[1])
            self.frame:SetWidth(100)
            self.frame:SetHeight(0)
            self.frame:SetPoint("CENTER", Base.scrollChildren[1], "BOTTOM", 2, 30)
            self.frame:EnableMouse(true)
            T.GradientLine(self.frame, "BOTTOM", 0)
            self.button = CreateFrame("Button", nil, self.frame)
            self.button:SetWidth(80)
            self.button:SetHeight(35)
            self.button:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
            -- self.button:SetScript("OnClick", function() Setup:Donate() end)

            self.timeText = DFUI.tools.CreateFont(Base.scrollChildren[1], 24, "")
            self.timeText:SetPoint("CENTER", Base.scrollChildren[1], "BOTTOM", 2, 90)
            self.timeText:SetAlpha(0)
            self.dateText = DFUI.tools.CreateText(Base.scrollChildren[1], "note")
            self.dateText:SetPoint("TOP", self.timeText, "BOTTOM", 0, -10)
            self.dateText:SetAlpha(0)
            self.frame:Hide()
            self.button:Hide()
        end
    end

    function Setup:Animate()
        if self.animRan then return end
        self.animRan = true

        if DFUI:GetTempDB("GUI-Dragonflight", "noDonation") then
            local animFrame = CreateFrame("Frame", nil, Base.scrollChildren[1])
            local script = function()
                if Home.logoStarted then
                    self.animComplete = true
                    animFrame:SetScript("OnUpdate", nil)
                end
            end
            animFrame:SetScript("OnUpdate", script)
            self:Time()
            return
        end

        self.animComplete = false

        local started = false
        local heightDone = false
        local buttonDone = false
        local time = 0
        local animFrame = CreateFrame("Frame", nil, Base.scrollChildren[1])

        local script = function()
            if (this.tick or 0) > GetTime() then return end
            this.tick = GetTime() + 0.01

            if not started and Home.logoStarted then
                started = true
                self.frame:Show()
            end

            if started and not heightDone then
                time = time + 0.01
                local h = time * 150
                if h >= 30 then
                    h = 30
                    heightDone = true
                    UIFrameFadeIn(self.button, 0.2, 0, 1)
                end
                self.frame:SetHeight(h)
            end

            if heightDone and not buttonDone then
                if self.button:GetAlpha() >= 1 then
                    buttonDone = true
                    animFrame:SetScript("OnUpdate", nil)
                    self.animComplete = true
                end
            end
        end

        animFrame:SetScript("OnUpdate", script)
        self:Time()
    end

    function Setup:Time()
        if self.timeRan then return end
        self.timeRan = true

        local fadedIn = false
        local fadeStarted = false
        local timeFrame = CreateFrame("Frame", nil, Base.scrollChildren[1])
        local lastUpdate = 0

        local script = function()
            if not Base.mainFrame:IsShown() then return end

            if not self.animComplete then
                return
            end

            DFUI.activeScripts["GUI TimeScript"] = true

            local now = GetTime()

            if not fadedIn then
                if now - lastUpdate < 0.1 then
                    return
                end
                lastUpdate = now

                local time = date("%H:%M")
                local dateStr = date("%d.%m.%Y")
                self.timeText:SetText(time)
                self.dateText:SetText(dateStr)

                if not fadeStarted then
                    UIFrameFadeIn(self.timeText, 0.3, 0, 1)
                    UIFrameFadeIn(self.dateText, 0.3, 0, 1)
                    fadeStarted = true
                elseif self.timeText:GetAlpha() >= 1 then
                    fadedIn = true
                    lastUpdate = now
                end
            else
                if now - lastUpdate < 10 then
                    return
                end
                lastUpdate = now

                local time = date("%H:%M")
                local dateStr = date("%d.%m.%Y")
                self.timeText:SetText(time)
                self.dateText:SetText(dateStr)
            end
        end

        timeFrame:SetScript("OnUpdate", script)
    end

    function Setup:Donate()
        -- if not self.donateText then
        --     self.donateText = DFUI.tools.CreateFont(Base.scrollChildren[1], 16, "greetings turtles =)\n\n\ni hope you like |cFFFFD700dragonflight:|r reloaded,\n\nI'm a solo basement developer working on this addon.\nif you want to support me,\nyou can send me a Giftcard or paysafecard to my email.\n\n\n|cFFFFD700guzruul.live @ gmail.com - Discord @Guzruul|r\n\n\notherwise - Enjoy |cFFFFD700Dragonflight:|r Reloaded.\n\n\nsafe travels,\n\nGuzruul")
        --     self.donateText:SetPoint("TOP", Base.scrollChildren[1], "TOP", 1, -50)
        --     self.donateText:Hide()
        -- end

        -- if self.donateText:IsShown() then
        --     self.donateText:Hide()
        --     Home.logoTex:Show()
        --     Home.logoText:Show()
        --     Home.leftLine:Show()
        --     Home.rightLine:Show()
        -- else
        --     self.donateText:Show()
        --     Home.logoTex:Hide()
        --     Home.logoText:Hide()
        --     Home.leftLine:Hide()
        --     Home.rightLine:Hide()
        -- end
    end

    local function reveal(frame)
        -- 清掉上次关闭/最小化留在 UIParent 淡出队列里的 Hide 回调。
        if frame.fadeInfo then
            frame.fadeInfo.finishedFunc = nil
            if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(frame) end
            frame.fadeInfo = nil
        end
        frame:SetAlpha(1)
        frame:Show()
    end

    local function closing(frame)
        return frame.fadeInfo and frame.fadeInfo.finishedFunc == frame.Hide
    end

    local function dismiss(frame)
        if not frame:IsShown() or closing(frame) then return end
        if not UIFrameFadeRemoveFrame then frame:Hide(); return end
        UIFrameFadeOut(frame, 0.3, frame:GetAlpha(), 0)
        frame.fadeInfo.finishedFunc = frame.Hide
        frame.fadeInfo.finishedArg1 = frame
    end

    function Base:OpenConfig(tab)
        if DFUI.Interaction and DFUI.Interaction.mode then return end
        if self.enableWorkspace and not self.workspace then
            DFUI.gui.Workspace:Attach(self,Setup,true)
        end
        reveal(self.mainFrame)
        reveal(self.titleFrame)
        Setup.minBtn.text:SetText(DFUI.L("最小化"))
        DFUI.gui.SettingsSkin.WindowButton(Setup.minBtn,"minicondense")
        self:ClampWindow()
        if tab then self:SelectTab(tab)
        elseif not self.workspace then
            DFUI.gui.Settings:RefreshConflicts(self.selectedTab)
            DFUI.gui.Samples:Tab(self.selectedTab)
        elseif self.workspace and self.workspace.reopen then self.workspace:Refresh() end
        if self.workspace then
            self.workspace.reopen=nil
            self.workspace:ArmEscape()
        end
    end

    function Setup:MinMaxClose()
        local function Toggle()
            if Base.titleFrame:IsShown() and Base.titleFrame:GetAlpha() > 0 and not closing(Base.titleFrame) then
                dismiss(Base.mainFrame)
                dismiss(Base.titleFrame)
            else
                Base:OpenConfig()
            end
        end

        local function MinMax()
            if Base.mainFrame:IsShown() and not closing(Base.mainFrame) and not closing(Base.titleFrame) then
                dismiss(Base.mainFrame)
                Setup.minBtn.text:SetText(DFUI.L("还原"))
                DFUI.gui.SettingsSkin.WindowButton(Setup.minBtn,"expand")
            else
                Base:OpenConfig()
            end
        end

        if not self.closeBtn then
            self.closeBtn = DFUI.tools.CreateButton(Base.titleFrame, "关闭", 56, 24, true, DFUI.Typography.gold)
            self.closeBtn:SetPoint("TOPRIGHT", Base.titleFrame, "TOPRIGHT", -3, -1)
            DFUI.gui.SettingsSkin.WindowButton(self.closeBtn,"exit")
            self.closeBtn:SetScript("OnClick", function()
                Toggle()
            end)
        end

        if not self.minBtn then
            self.minBtn = DFUI.tools.CreateButton(Base.titleFrame, "最小化", 72, 24, true, DFUI.Typography.gold)
            self.minBtn:SetPoint("RIGHT", self.closeBtn, "LEFT", -2, 0)
            DFUI.gui.SettingsSkin.WindowButton(self.minBtn,"minicondense")
            self.minBtn:SetScript("OnClick", function()
                MinMax()
            end)
        end

        _G["SLASH_DFUI1"] = "/dfui"
        _G.SlashCmdList["DFUI"] = function()
            Toggle()
        end
    end

    function Setup:GameMenuButton()
        if not self.gamemenuBtn then
            self.gamemenuBtn = CreateFrame("Button", "DFUIGameMenuButton", GameMenuFrame, "GameMenuButtonTemplate")
            self.gamemenuBtn:SetText("|cFFFFD100Dragonflight|r")
            self.gamemenuBtn:SetPoint("TOP", GameMenuFrame, "TOP", 0, -35)
            self.gamemenuBtn:SetHeight(30)
            self.gamemenuBtn:SetWidth(150)
            self.gamemenuBtn:SetScript("OnClick", function()
                HideUIPanel(GameMenuFrame)
                Base:OpenConfig()
            end)

            -- GameMenuButtonShop is a Turtle 1.18 addition (商城按钮); absent on 1.17.
            if GameMenuButtonShop then
                GameMenuButtonShop:ClearAllPoints()
                GameMenuButtonShop:SetPoint("TOP", self.gamemenuBtn, "BOTTOM", 0, -15)
            end

            GameMenuFrame:SetWidth(GameMenuFrame:GetWidth() + 10)
            GameMenuFrame:SetHeight(GameMenuFrame:GetHeight() + 60)
        end
    end

    function Setup:Run()
        Setup:Panel()
        Setup:Animate()
        Setup:Time()
        Setup:GameMenuButton()
        Setup:MinMaxClose()
    end

    Setup:Run()
    Base.homeControls = Setup

    DFUI.activeScripts["GUI TimeScript"] = false

    -- callbacks
    local callbacks = {}

    callbacks.homeTimeColor = function (value)
        Setup.timeText:SetTextColor(value[1], value[2], value[3])
    end

    callbacks.homeMinMaxColor = function (value)
        for _,b in ipairs({Setup.closeBtn,Setup.minBtn}) do
            b.dfHighlight:SetVertexColor(unpack(value))
            b.text:SetTextColor(unpack(value))
        end
        if Base.closeButton then Base.closeButton.text:SetTextColor(unpack(value)) end
    end
    callbacks.homeMinMaxColor(DFUI:GetTempDB("GUI-Dragonflight","homeMinMaxColor"))

    callbacks.smallerFrame = function (value)
        if Base.workspace then Base.workspace.zoom=nil end
        local x, y = Base.mainFrame:GetLeft(), Base.mainFrame:GetTop()
        local oldScale = Base.mainFrame:GetScale()

        local newScale = value and 0.85 or 1
        Base.mainFrame:SetScale(newScale)
        Base.titleFrame:SetScale(newScale)
        if x and y then
            Base.mainFrame:ClearAllPoints()
            Base.mainFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x * oldScale / newScale, y * oldScale / newScale)
        end
        Base:ClampWindow()
    end

    callbacks.sideView = function (value)
        if DFUI.gui.Samples.panel then
            DFUI.gui.Samples:StylePanel(DFUI.gui.Samples.panel,value)
        end
    end

    callbacks.guiFontScale = function(value)
        -- 字体缩放需重载UI生效，提前保存以便 /rl 后能读到新值
        DFUI:SaveTempDB()
    end

    callbacks.globalFont = function()
        DFUI.Typography.Sync()
        T.RefreshFonts()
    end

    -- execute callbacks
    DFUI:NewCallbacks("GUI-Dragonflight", callbacks)
end)
