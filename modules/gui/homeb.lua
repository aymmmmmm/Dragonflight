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
    local Setup = {}
    function Setup:Panel()
        local panel=Base.scrollChildren[1]
        local work,skin=DFUI.gui.Workspace,DFUI.gui.SettingsSkin
        local hint=DFUI.Typography.hint
        skin.Divider(panel,8,10)
        work:PageText(panel,"Dragonflight UI",170,58,20,280)
        work:PageText(panel,DFUI.L("版本").."  "..tostring(DFUI:GetInfoOrCons("version")),170,102,13,280,hint)
        local info=work:PageButton(panel,"信息",0,0,144,function() Base:SelectTab(2) end)
        info:ClearAllPoints()
        info:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-12,-81)
        skin.Divider(panel,8,190)
        work:PageText(panel,"本地时间",10,205,14,420)
        self.timeText=work:PageText(panel,"",26,253,20,200)
        self.timeText:SetTextColor(unpack(DFUI:GetTempDB("GUI-Dragonflight","homeTimeColor")))
        self.dateText=work:PageText(panel,"",250,259,13,300,hint)
        panel.layoutSettings=function(width) panel:SetWidth(width) panel:SetHeight(312) end
        local timer=CreateFrame("Frame",nil,panel)
        local function update()
            Setup.timeText:SetText(date("%H:%M"))
            Setup.dateText:SetText(date("%d.%m.%Y"))
            timer.nextTick=GetTime()+10
            DFUI.activeScripts["GUI TimeScript"]=true
        end
        timer:SetScript("OnShow",update)
        timer:SetScript("OnHide",function() DFUI.activeScripts["GUI TimeScript"]=false end)
        timer:SetScript("OnUpdate",function()
            if GetTime()>=(timer.nextTick or 0) then update() end
        end)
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
            self.gamemenuBtn:SetText("|cFFffd100Dragonflight|r")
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
