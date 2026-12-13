DFUI:NewDefaults("Gui-base", {
    enabled = {true},
})

DFUI:NewMod("Gui-base", 2, function()
    local GetTime = GetTime
    local GetFramerate = GetFramerate

    local Setup = {
        font = DFUI:GetInfoOrCons("font"),
        path = DFUI:GetInfoOrCons("media"),

        CONSTANTS = {
            MAIN_FRAME_WIDTH = 900,
            MAIN_FRAME_HEIGHT = 600,
            TAB_FRAME_WIDTH = 130,
            TITLE_FRAME_HEIGHT = 30,
            SUB_FRAME_HEIGHT = 30,
            SUB_FRAME_WIDTH = 400,
            TAB_BUTTON_HEIGHT = 30,
            TAB_BUTTON_WIDTH = 120,

            LEFT_PANEL_RATIO = 1.5,
            RIGHT_PANEL_RATIO = 3,
            BACKGROUND_ALPHA = 0.8,
            RIGHT_TEX_DIMMED_ALPHA = 0.4,

            TAB_VERTICAL_SPACING = 35,
            TAB_GROUP_SEPARATOR = 20,
            TITLE_FRAME_OFFSET = 200,
            SUB_FRAME_OFFSET = 20,

            FADE_DURATION = 0.2,

            TITLE_FONT_SIZE = 16,
            TAB_FONT_SIZE = 14,

            SCROLL_SPEED = 15,
            SCROLL_STEP_SIZE = 250,
        },

        mainFrame = nil,
        tabFrame = nil,
        titleFrame = nil,
        subFrame = nil,
        scrollFrame = nil,
        rightTex = nil,
        selectedTab = 1,
        tabButtons = {},
        fadeFrame = nil,
        slider = nil,
        scrollChildren = {},
        panelTitle = nil,
        eventFrame = nil,
        reloadFrame = nil,
        reloadFont = nil,
        reloadBtn = nil,

        targetScroll = 0,
        currentScroll = 0,
        isScrolling = false,
        scrollRange = 0,
        scrollPositions = {},

        fadeTargetAlpha = 0,
        fadeCurrentAlpha = 0,
        fadeStartTime = 0,
        panelFading = false,

        tabs = {
            [1] = "首页",
            [2] = "信息",
            [3] = "档案",
            [4] = "模块",
            [5] = "团队框架",

            [6] = "SuperWoW",
            [7] = "动作条",
            [8] = "背包",
            [9] = "施法与姓名板",
            [10] = "聊天",
            [11] = "界面",
            [12] = "微型菜单",
            [13] = "地图",
            [14] = "单位框架",
            [15] = "经验/声望",
            [16] = "诊断",
            [17] = "辅助功能",
        }
    }

    function Setup:ClampWindow()
        if self.workspace then return self.workspace:Clamp() end
        local main, title, c = self.mainFrame, self.titleFrame, self.CONSTANTS
        local w,h = DFUI:GetScreenSizeFor(UIParent)
        local preferred = DFUI:GetTempDB("GUI-Dragonflight","smallerFrame") and .85 or 1
        -- The title is a separate UIParent child, but the navigation and footer
        -- extend beyond the main frame. Fit all four before clamping a drag.
        local scale = math.min(preferred, (w-8)/(c.MAIN_FRAME_WIDTH+c.TAB_FRAME_WIDTH),
            (h-12)/(c.MAIN_FRAME_HEIGHT+c.TITLE_FRAME_HEIGHT+c.SUB_FRAME_HEIGHT))
        if main:GetScale() ~= scale then main:SetScale(scale) end
        if title:GetScale() ~= scale then title:SetScale(scale) end
        local left, bottom = main:GetLeft(), main:GetBottom()
        if not left or not bottom then return end
        w,h = w/scale,h/scale
        local x = math.max(c.TAB_FRAME_WIDTH+4, math.min(w-c.MAIN_FRAME_WIDTH-4, left))
        local y = math.max(c.SUB_FRAME_HEIGHT+6, math.min(h-c.TITLE_FRAME_HEIGHT-c.MAIN_FRAME_HEIGHT-6, bottom))
        if x ~= left or y ~= bottom then
            main:ClearAllPoints()
            main:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        end
    end

    function Setup:MainFrame()
        if not self.mainFrame then
            self.mainFrame = CreateFrame("Frame", "DFUIMainFrame", UIParent)
            self.mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
            self.mainFrame:SetHeight(self.CONSTANTS.MAIN_FRAME_HEIGHT)
            self.mainFrame:SetWidth(self.CONSTANTS.MAIN_FRAME_WIDTH)
            self.mainFrame:SetFrameStrata("DIALOG")
            self.mainFrame:SetClampedToScreen(true)
            self.mainFrame:SetToplevel(true)
            self.mainFrame:EnableMouse(true)
            self.mainFrame:SetMovable(true)
            self.mainFrame:SetScript("OnMouseDown", function() this:StartMoving() end)
            self.mainFrame:SetScript("OnMouseUp", function() this:StopMovingOrSizing() self:ClampWindow() end)
            self.mainFrame:SetScript("OnHide", function()
                if self.workspace then self.workspace:Closing() end
                DFUI.gui.Settings:LeavePlate()
                DFUI.gui.Settings:Dismiss()
                DFUI.gui.Samples:Close()
                DFUI.tools.CloseDropDown()
                self:StopScroll()
                self.panelFading = false
                DFUI.activeScripts["GUI PanelFade"] = false
            end)

            tinsert(UISpecialFrames, self.mainFrame:GetName())

            local leftTex = self.mainFrame:CreateTexture(nil, "BACKGROUND")
            self.leftTex = leftTex
            leftTex:SetTexture("Interface\\Buttons\\WHITE8X8")
            leftTex:SetPoint("TOPLEFT", self.mainFrame, "TOPLEFT", 0, 0)
            leftTex:SetWidth(self.mainFrame:GetWidth() / self.CONSTANTS.LEFT_PANEL_RATIO)
            leftTex:SetHeight(self.mainFrame:GetHeight())
            leftTex:SetVertexColor(0, 0, 0, self.CONSTANTS.BACKGROUND_ALPHA)

            self.rightTex = self.mainFrame:CreateTexture(nil, "BACKGROUND")
            self.rightTex:SetTexture("Interface\\Buttons\\WHITE8X8")
            self.rightTex:SetPoint("TOPRIGHT", self.mainFrame, "TOPRIGHT", 0, 0)
            self.rightTex:SetWidth(self.mainFrame:GetWidth() / self.CONSTANTS.RIGHT_PANEL_RATIO)
            self.rightTex:SetHeight(self.mainFrame:GetHeight())
            self.rightTex:SetVertexColor(0, 0, 0, self.CONSTANTS.BACKGROUND_ALPHA)

            T.GradientLine(self.mainFrame, "TOP", 3)
            T.GradientLine(self.mainFrame, "BOTTOM", -3)
        end
    end

    function Setup:TabFrame()
        if not self.tabFrame then
            self.tabFrame = CreateFrame("Frame", "DFUITabFrame", self.mainFrame)
            self.tabFrame:SetPoint("RIGHT", self.mainFrame, "LEFT", 0, 0)
            self.tabFrame:SetHeight(self.mainFrame:GetHeight() - self.CONSTANTS.TITLE_FRAME_HEIGHT)
            self.tabFrame:SetWidth(self.CONSTANTS.TAB_FRAME_WIDTH)

            local tex = self.tabFrame:CreateTexture(nil, "BACKGROUND")
            tex:SetTexture("Interface\\Buttons\\WHITE8X8")
            tex:SetAllPoints(self.tabFrame)
            tex:SetVertexColor(0, 0, 0, self.CONSTANTS.BACKGROUND_ALPHA)
        end
    end

    function Setup:TitleFrame()
        if not self.titleFrame then
            self.titleFrame = CreateFrame("Frame", "DFUITitleFrame", UIParent)
            self.titleFrame:SetPoint("BOTTOM", self.mainFrame, "TOP", 0, 2)
            self.titleFrame:SetHeight(self.CONSTANTS.TITLE_FRAME_HEIGHT)
            self.titleFrame:SetWidth(self.mainFrame:GetWidth() - self.CONSTANTS.TITLE_FRAME_OFFSET)
            self.titleFrame:SetFrameStrata("DIALOG")
            self.titleFrame:SetClampedToScreen(true)
            self.titleFrame:SetToplevel(true)
            local tex = self.titleFrame:CreateTexture(nil, "BACKGROUND")
            tex:SetTexture("Interface\\Buttons\\WHITE8X8")
            tex:SetAllPoints(self.titleFrame)
            tex:SetVertexColor(0, 0, 0, self.CONSTANTS.BACKGROUND_ALPHA)

            tinsert(UISpecialFrames, self.titleFrame:GetName())
        end
    end

    function Setup:TitleText()
        if not self.dragonText then
            self.dragonText = self.titleFrame:CreateFontString(nil, "OVERLAY")
            self.dragonText:SetFont(DFUI.tools.GUIFont(), DFUI.tools.ScaledSize(self.CONSTANTS.TITLE_FONT_SIZE), "OUTLINE")
            DFUI.tools.TrackFont(self.dragonText)
            self.dragonText:SetTextColor(1, .82, 0, 1)
            self.dragonText:SetPoint("LEFT", self.titleFrame, "LEFT", 30, 0)
            self.dragonText:SetText("巨龙时代")
        end
    end

    function Setup:SubFrame()
        if not self.subFrame then
            self.subFrame = CreateFrame("Frame", "DFUISubFrame", self.mainFrame)
            self.subFrame:SetPoint("TOPRIGHT", self.mainFrame, "BOTTOMRIGHT", -self.CONSTANTS.SUB_FRAME_OFFSET, -2)
            self.subFrame:SetHeight(self.CONSTANTS.SUB_FRAME_HEIGHT)
            self.subFrame:SetWidth(self.CONSTANTS.SUB_FRAME_WIDTH)

            local tex = self.subFrame:CreateTexture(nil, "BACKGROUND")
            tex:SetTexture("Interface\\Buttons\\WHITE8X8")
            tex:SetAllPoints(self.subFrame)
            tex:SetVertexColor(0, 0, 0, self.CONSTANTS.BACKGROUND_ALPHA)

            self.profileText = self.subFrame:CreateFontString(nil, "OVERLAY")
            self.profileText:SetFont(DFUI.tools.GUIFont(), DFUI.tools.ScaledSize(14), "OUTLINE")
            DFUI.tools.TrackFont(self.profileText)
            self.profileText:SetTextColor(1, .82, 0, 1)
            self.profileText:SetPoint("LEFT", self.subFrame, "LEFT", 10, 0)

            local charName = UnitName("player")
            local profileName = DFUI_CUR_PROFILE[charName] or "Default"
            self.profileText:SetText("档案:   |cffffffff" .. profileName .. "|r")

            self.fpsText = self.subFrame:CreateFontString(nil, "OVERLAY")
            self.fpsText:SetFont(DFUI.tools.GUIFont(), DFUI.tools.ScaledSize(14), "OUTLINE")
            DFUI.tools.TrackFont(self.fpsText)
            self.fpsText:SetTextColor(1, .82, 0, 1)
            self.fpsText:SetPoint("RIGHT", self.subFrame, "RIGHT", -10, 0)

            self.subFrame:SetScript("OnUpdate", function()
                if (this.fpsTimer or 0) > GetTime() then return end
                this.fpsTimer = GetTime() + 0.5
                DFUI.activeScripts["GUI SubFrame"] = true
                self.fpsText:SetText("帧率: |cffffffff" .. format("%.1f", GetFramerate()) .. "|r")
                self.profileText:SetText("档案:   |cffffffff" .. (DFUI_CUR_PROFILE[UnitName("player")] or "Default") .. "|r")
            end)

            self.subFrame:SetScript("OnShow", function()
                DFUI.activeScripts["GUI SubFrame"] = true
            end)

            self.subFrame:SetScript("OnHide", function()
                DFUI.activeScripts["GUI SubFrame"] = false
            end)
        end
    end

    function Setup:TabButtons()
        if not self.tabsCreated then
            -- tab 按钮滚动容器（tab 数量超出 tabFrame 高度时可滚动）
            local tabScroll = CreateFrame("ScrollFrame", "DFUITabScroll", self.tabFrame)
            tabScroll:SetPoint("TOPLEFT", self.tabFrame, "TOPLEFT", 0, 0)
            tabScroll:SetPoint("BOTTOMRIGHT", self.tabFrame, "BOTTOMRIGHT", 0, 0)
            tabScroll:EnableMouseWheel(true)

            local tabChild = CreateFrame("Frame", "DFUITabScrollChild", tabScroll)
            tabChild:SetWidth(self.CONSTANTS.TAB_FRAME_WIDTH)
            tabChild:SetHeight(20 + table.getn(Setup.tabs) * self.CONSTANTS.TAB_VERTICAL_SPACING)
            tabScroll:SetScrollChild(tabChild)
            self.tabScroll = tabScroll
            self.tabChild = tabChild

            -- 细滚动条（贴右边缘，不遮挡按钮）
            local tabSlider = CreateFrame("Slider", "DFUITabSlider", tabScroll)
            tabSlider:SetPoint("TOPRIGHT", tabScroll, "TOPRIGHT", 0, 0)
            tabSlider:SetPoint("BOTTOMRIGHT", tabScroll, "BOTTOMRIGHT", 0, 0)
            tabSlider:SetWidth(4)
            tabSlider:SetOrientation("VERTICAL")
            tabSlider:SetMinMaxValues(0, 0)
            tabSlider:SetValue(0)
            local sthumb = tabSlider:CreateTexture(nil, "OVERLAY")
            sthumb:SetTexture("Interface\\Buttons\\WHITE8X8")
            sthumb:SetWidth(4)
            sthumb:SetHeight(40)
            sthumb:SetVertexColor(1, .82, 0)
            tabSlider:SetThumbTexture(sthumb)
            self.tabSlider = tabSlider

            tabSlider:SetScript("OnValueChanged", function()
                tabScroll:SetVerticalScroll(this:GetValue())
            end)
            tabScroll:SetScript("OnMouseWheel", function()
                local max = this:GetVerticalScrollRange()
                local new = this:GetVerticalScroll() - arg1 * 30
                if new < 0 then new = 0 end
                if new > max then new = max end
                this:SetVerticalScroll(new)
                tabSlider:SetValue(new)
            end)
            tabScroll:SetScript("OnScrollRangeChanged", function()
                local range = this:GetVerticalScrollRange()
                tabSlider:SetMinMaxValues(0, range)
                if range <= 0 then tabSlider:Hide() else tabSlider:Show() end
            end)

            for i = 1, table.getn(Setup.tabs) do
                local tab = CreateFrame("Button", "DFUITab" .. i, tabChild)
                tab:SetHeight(self.CONSTANTS.TAB_BUTTON_HEIGHT)
                tab:SetWidth(self.CONSTANTS.TAB_BUTTON_WIDTH)

                local yOffset = -10 - (i - 1) * self.CONSTANTS.TAB_VERTICAL_SPACING
                tab:SetPoint("TOP", tabChild, "TOP", 0, yOffset)

                local highlight = tab:CreateTexture(nil, "OVERLAY")
                highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
                highlight:SetAllPoints(tab)
                highlight:SetBlendMode("ADD")
                highlight:Hide()
                tab.highlight = highlight

                local text = tab:CreateFontString(nil, "OVERLAY")
                local size=DFUI.tools.ScaledSize(self.CONSTANTS.TAB_FONT_SIZE)
                size=DFUI.Typography.Fit(Setup.tabs[i],self.CONSTANTS.TAB_BUTTON_WIDTH-10,DFUI.tools.GUIFont(),size,"OUTLINE",10)
                text:SetFont(DFUI.tools.GUIFont(),size,"OUTLINE")
                DFUI.tools.TrackFont(text)
                text:SetTextColor(.7, .7, .7, 1)
                text:SetPoint("CENTER", tab, "CENTER")
                tab:SetFontString(text)
                tab:SetText(Setup.tabs[i])

                local tabIndex = i
                tab:SetScript("OnClick", function()
                    self:SelectTab(tabIndex)
                end)

                tab:SetScript("OnEnter", function()
                    DFUI.gui.Settings:TabHint(tabIndex,tab)
                    if tabIndex ~= self.selectedTab then
                        tab.highlight:Show()
                    end
                end)

                tab:SetScript("OnLeave", function()
                    if GameTooltip:IsOwned(tab) then GameTooltip:Hide() end
                    if tabIndex ~= self.selectedTab then
                        tab.highlight:Hide()
                    end
                end)

                self.tabButtons[i] = tab
            end
            self.tabButtons[6]:Disable()
            self.tabButtons[6]:GetFontString():SetTextColor(.4, .4, .4, 1)
            self.tabsCreated = true
        end
    end

    function Setup:StopScroll()
        self.isScrolling = false
        DFUI.activeScripts["GUI SmoothScroll"] = false
    end

    function Setup:SetScrollPosition(position)
        local value = math.max(0, math.min(self.scrollRange, position))
        self.currentScroll = value
        self.scrollFrame:SetVerticalScroll(value)
        self.updatingSlider = true
        self.slider:SetValue(value)
        self.updatingSlider = false
    end

    -- Content may shrink while a smooth wheel scroll is in progress. Snap both
    -- the thumb and the target to the new range before the next animation tick.
    function Setup:SyncScrollRange(position)
        self:StopScroll()
        self.scrollRange = math.max(0, self.scrollFrame:GetVerticalScrollRange())
        self.updatingSlider = true
        self.slider:SetMinMaxValues(0, self.scrollRange)
        self:SetScrollPosition(position)
        self.targetScroll = self.currentScroll
        -- Changing a category or the preview height can add or remove scrolling.
        local settings=DFUI.gui.Settings
        if not self.workspace and settings.topicPage then
            if self.scrollRange>0 then self.slider:Show() else self.slider:Hide() end
        end
    end

    function Setup:ScrollByWheel(delta)
        if self.scrollRange==0 then return end
        local pos = self.isScrolling and self.targetScroll or self.scrollFrame:GetVerticalScroll()
        self.targetScroll = math.max(0, math.min(self.scrollRange, pos - delta * self.CONSTANTS.SCROLL_STEP_SIZE))
        self:SmoothScroll()
    end

    function Setup:SelectTab(tabIndex)
        if self.workspace then return self.workspace:Tab(tabIndex) end
        DFUI.gui.Settings:LeavePlate()
        DFUI.gui.Settings:Dismiss()
        DFUI.tools.CloseDropDown()
        self:StopScroll()
        self.scrollPositions[self.selectedTab] = self.scrollFrame:GetVerticalScroll()
        for i = 1, table.getn(self.tabs) do
            self.tabButtons[i].highlight:Hide()
        end
        self.tabButtons[tabIndex].highlight:Show()
        self.selectedTab = tabIndex
        DFUI.gui.Settings:ShowTopics(tabIndex)
        DFUI.gui.Settings:RefreshConflicts(tabIndex)
        for i = 1, table.getn(self.tabs) do
            if self.scrollChildren[i] then
                self.scrollChildren[i]:Hide()
            end
        end


        if self.scrollChildren[tabIndex] then
            self.scrollChildren[tabIndex]:Show()
        end

        self.scrollFrame:SetScrollChild(self.scrollChildren[tabIndex])

        self.scrollFrame:Show()
        DFUI.gui.Samples:Tab(tabIndex)
        self:SyncScrollRange(self.scrollPositions[tabIndex] or 0)
        if not DFUI.gui.Settings.topicPage then
            if tabIndex==1 or tabIndex==3 then self.slider:Hide() else self.slider:Show() end
        end
        if tabIndex ~= 1 then
            self.panelTitle:SetText(tabIndex == 4 and "模块管理" or self.tabs[tabIndex])
        else
            self.panelTitle:SetText("")
        end

        if self.wheelHint then
            if tabIndex >= 5 and tabIndex <= 15 then self.wheelHint:Show() else self.wheelHint:Hide() end
        end
        self.fadeTargetAlpha = self.CONSTANTS.BACKGROUND_ALPHA
        self.fadeCurrentAlpha = self.rightTex:GetAlpha()
        self.fadeStartTime = GetTime()
        self.panelFading = true
        DFUI.activeScripts["GUI PanelFade"] = true
    end

    function Setup:Panels()

        if not self.panelsCreated then

            self.scrollFrame = CreateFrame("ScrollFrame", "DFUIScrollFrame", self.mainFrame)
            self.scrollFrame:SetPoint("TOPLEFT", self.mainFrame, "TOPLEFT", 10, -60)
            self.scrollFrame:SetPoint("BOTTOMRIGHT", self.mainFrame, "BOTTOMRIGHT", -30, 10)
            self.scrollFrame:EnableMouseWheel(true)

            self.scrollFrame:SetScript("OnMouseWheel", function()
                self:ScrollByWheel(arg1)
            end)

            self.slider = CreateFrame("Slider", "DFUISlider", self.mainFrame)
            self.slider:SetPoint("RIGHT", self.scrollFrame, "RIGHT", 30, 0)
            self.slider:SetPoint("TOP", self.scrollFrame, "TOP", 0, 0)
            self.slider:SetPoint("BOTTOM", self.scrollFrame, "BOTTOM", 0, 0)
            self.slider:SetWidth(16)
            self.slider:SetOrientation("VERTICAL")
            self.slider:SetMinMaxValues(0, 2000)
            self.slider:SetValue(0)
            self.slider:SetValueStep(10)
            self.slider:Hide()

            local thumb = self.slider:CreateTexture(nil, "OVERLAY")
            thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
            thumb:SetWidth(4)
            thumb:SetHeight(16)
            thumb:SetVertexColor(1, .82, 0)
            self.slider:SetThumbTexture(thumb)

            self.slider:SetScript("OnMouseDown", function() self:StopScroll() end)
            self.slider:SetScript("OnValueChanged", function()
                if self.updatingSlider then return end
                self:StopScroll()
                self.currentScroll = this:GetValue()
                self.scrollFrame:SetVerticalScroll(self.currentScroll)
            end)

            self.scrollFrame:SetScript("OnScrollRangeChanged", function()
                self:SyncScrollRange(this:GetVerticalScroll())
            end)

            for i = 1, table.getn(self.tabs) do
                local scrollChild = CreateFrame("Frame", "DFUIScrollChild" .. i, self.scrollFrame)
                scrollChild:SetWidth(800)

                if i == 1 then
                    -- Home is one viewport, inset 60 at the top and 10 at the bottom.
                    scrollChild:SetHeight(self.CONSTANTS.MAIN_FRAME_HEIGHT-70)
                elseif i == 2 then
                    scrollChild:SetHeight(1800)
                elseif i == 6 then
                    scrollChild:SetHeight(3500)
                elseif i == 16 then
                    scrollChild:SetHeight(1500)
                else
                    scrollChild:SetHeight(1000)
                end

                scrollChild:EnableMouse(true)
                scrollChild:SetScript("OnMouseDown", function() self.mainFrame:StartMoving() end)
                scrollChild:SetScript("OnMouseUp", function() self.mainFrame:StopMovingOrSizing() self:ClampWindow() end)

                self.scrollChildren[i] = scrollChild
            end


            self.panelsCreated = true
        end
    end

    function Setup:SmoothScroll()
        if not self.isScrolling then
            self.currentScroll = self.scrollFrame:GetVerticalScroll()
            self.isScrolling = true
            DFUI.activeScripts["GUI SmoothScroll"] = true
        end
    end

    function Setup:PanelTitles()
        if not self.panelTitle then
            self.panelTitle = DFUI.tools.CreatePanelTitle(self.mainFrame, "", 42)
        end
    end

    function Setup:InitScrollHandler()
        if not self.fadeFrame then
            self.fadeFrame = CreateFrame("Frame")

            self.fadeFrame:SetScript("OnUpdate", function()
                if self.isScrolling then
                    local diff = self.targetScroll - self.currentScroll
                    if diff > -0.5 and diff < 0.5 then
                        self.currentScroll = self.targetScroll
                        self:SetScrollPosition(self.currentScroll)
                        self.isScrolling = false
                        DFUI.activeScripts["GUI SmoothScroll"] = false
                    else
                        self.currentScroll = self.currentScroll + diff * 0.1
                        self:SetScrollPosition(self.currentScroll)
                    end
                end

                if self.panelFading then
                    local elapsed = GetTime() - self.fadeStartTime
                    if elapsed >= 0.3 then
                        self.rightTex:SetVertexColor(0, 0, 0, self.fadeTargetAlpha)
                        self.panelFading = false
                        DFUI.activeScripts["GUI PanelFade"] = false
                    else
                        local progress = elapsed / 0.3
                        local newAlpha = self.fadeCurrentAlpha + (self.fadeTargetAlpha - self.fadeCurrentAlpha) * progress
                        self.rightTex:SetVertexColor(0, 0, 0, newAlpha)
                    end
                end
            end)
        end
    end

    function Setup:Run()

        Setup:MainFrame()
        Setup:TabFrame()
        Setup:TitleFrame()
        Setup:SubFrame()

        Setup:TitleText()
        Setup:TabButtons()
        Setup:Panels()
        Setup:PanelTitles()
        local hint = DFUI.tools.CreateFont(self.mainFrame, 11,
            GetLocale() == "zhCN" and "滚轮翻页，Shift + 滚轮调值" or "Scroll page · Shift + wheel adjusts values",
            {.8,.78,.72}, "RIGHT")
        hint:SetPoint("TOPRIGHT", self.mainFrame, "TOPRIGHT", -22, -14)
        self.wheelHint = hint

        Setup:InitScrollHandler()

        Setup:SelectTab(1)
    end

    Setup:Run()

    --=================
    -- EXPOSE
    --=================
    DFUI.gui.Base = Setup
    DFUI.gui.Settings:Init(Setup)
    DFUI.gui.Samples:Init(Setup)
    DFUISetup = Setup -- Need to move this to .gui

    Setup.mainFrame:Hide()
    Setup.titleFrame:Hide()
end)
