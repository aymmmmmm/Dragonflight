DFUI:NewDefaults("Gui-base", {
    enabled = {true},
})

DFUI:NewMod("Gui-base", 2, function()
    local GetTime = GetTime
    local GetFramerate = GetFramerate
    local skin = DFUI.gui.SettingsSkin

    local Setup = {
        font = DFUI:GetInfoOrCons("font"),
        path = DFUI:GetInfoOrCons("media"),

        CONSTANTS = {
            MAIN_FRAME_WIDTH = 932,
            FOLDED_WIDTH = 702,
            MAIN_FRAME_HEIGHT = 618,
            TAB_FRAME_WIDTH = 218,
            TITLE_FRAME_HEIGHT = 64,
            SUB_FRAME_HEIGHT = 42,
            TAB_BUTTON_HEIGHT = 22,
            TAB_BUTTON_WIDTH = 199,

            TITLE_FONT_SIZE = DFUI.Typography.style.windowTitle.size,
            TAB_FONT_SIZE = 13,

            SCROLL_SPEED = 15,
            SCROLL_STEP_SIZE = 250,
        },

        mainFrame = nil,
        tabFrame = nil,
        titleFrame = nil,
        subFrame = nil,
        scrollFrame = nil,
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

        tabs = {
            [1] = "首页",
            [2] = "信息",
            [3] = "档案",
            [4] = "模块",
            [5] = "团队框体",

            [6] = "SuperWoW",
            [7] = "动作条",
            [8] = "背包",
            [9] = "施法与姓名板",
            [10] = "聊天",
            [11] = "界面",
            [12] = "微型菜单",
            [13] = "地图",
            [14] = "单位框体",
            [15] = "经验/声望",
            [16] = "诊断",
            [17] = "辅助功能",
        }
    }

    -- Only generated lists can reflow to 920. Keep the full 1150 for the
    -- wide canvases and fixed-size tools. Never rescale the live preview alone.
    function Setup:FitContent(folded)
        if self.workspace then return end
        local c=self.CONSTANTS
        local width=folded and c.FOLDED_WIDTH or c.MAIN_FRAME_WIDTH
        if width==self.mainFrame:GetWidth() then return end
        self.mainFrame:SetWidth(width)
        self.titleFrame:SetWidth(width+c.TAB_FRAME_WIDTH)
        self.subFrame:SetWidth(self.titleFrame:GetWidth()-20)
        self:ClampWindow()
        local settings=DFUI.gui.Settings
        if settings.panel and settings.panel:IsShown() then
            settings:SizeResults()
            if not settings.confirm:IsShown() then settings:Draw() end
        end
    end

    function Setup:StopWindowDrag()
        local main=self.mainFrame
        local left,bottom=main:GetLeft(),main:GetBottom()
        main:StopMovingOrSizing()
        self:ClampWindow(left,bottom)
    end

    function Setup:ClampWindow(left,bottom)
        if self.workspace then return self.workspace:Clamp(left,bottom) end
        local main, title, c = self.mainFrame, self.titleFrame, self.CONSTANTS
        local w,h = DFUI:GetScreenSizeFor(UIParent)
        local preferred = DFUI:GetTempDB("GUI-Dragonflight","smallerFrame") and .85 or 1
        -- The title is a separate UIParent child, but the navigation and footer
        -- extend beyond the main frame. Fit all four before clamping a drag.
        local width=main:GetWidth()
        local scale = math.min(preferred, (w-8)/(width+c.TAB_FRAME_WIDTH),
            (h-12)/(c.MAIN_FRAME_HEIGHT+c.TITLE_FRAME_HEIGHT+c.SUB_FRAME_HEIGHT))
        if main:GetScale() ~= scale then main:SetScale(scale) end
        if title:GetScale() ~= scale then title:SetScale(scale) end
        local currentX,currentY=main:GetLeft(),main:GetBottom()
        if not left or not bottom then left,bottom=currentX,currentY end
        if not left or not bottom then return end
        w,h = w/scale,h/scale
        local x = math.max(c.TAB_FRAME_WIDTH+4, math.min(w-width-4, left))
        local y = math.max(c.SUB_FRAME_HEIGHT+6, math.min(h-c.TITLE_FRAME_HEIGHT-c.MAIN_FRAME_HEIGHT-6, bottom))
        if x ~= currentX or y ~= currentY then
            main:ClearAllPoints()
            main:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        end
    end

    function Setup:MainFrame()
        if not self.mainFrame then
            self.mainFrame = CreateFrame("Frame", "DFUIMainFrame", UIParent)
            self.mainFrame.dfSettingsRoot = true
            self.mainFrame:SetPoint("CENTER", UIParent, "CENTER", self.CONSTANTS.TAB_FRAME_WIDTH/2, -11)
            self.mainFrame:SetHeight(self.CONSTANTS.MAIN_FRAME_HEIGHT)
            self.mainFrame:SetWidth(self.CONSTANTS.MAIN_FRAME_WIDTH)
            self.mainFrame:SetFrameStrata("DIALOG")
            self.mainFrame:SetClampedToScreen(true)
            self.mainFrame:SetToplevel(true)
            self.mainFrame:EnableMouse(true)
            self.mainFrame:SetMovable(true)
            self.mainFrame:SetScript("OnMouseDown", function() this:StartMoving() end)
            self.mainFrame:SetScript("OnMouseUp", function() self:StopWindowDrag() end)
            self.mainFrame:SetScript("OnHide", function()
                if self.workspace then self.workspace:Closing() end
                DFUI.gui.Settings:LeavePlate()
                DFUI.gui.Settings:Dismiss()
                DFUI.gui.Samples:Close()
                DFUI.tools.CloseDropDown()
                self:StopScroll()
            end)

            tinsert(UISpecialFrames, self.mainFrame:GetName())

            -- Wrap the content, sidebar and footer without moving the scroll child.
            local frame = CreateFrame("Frame", nil, self.mainFrame)
            self.frameArt = frame
            frame:SetFrameLevel(self.mainFrame:GetFrameLevel())
            frame:SetPoint("TOPLEFT",self.mainFrame,"TOPLEFT",-self.CONSTANTS.TAB_FRAME_WIDTH,0)
            frame:SetPoint("BOTTOMRIGHT",self.mainFrame,"BOTTOMRIGHT",0,-self.CONSTANTS.SUB_FRAME_HEIGHT)
            self.leftTex=skin.Background(self.mainFrame,frame)
        end
    end

    function Setup:TabFrame()
        if not self.tabFrame then
            self.tabFrame = CreateFrame("Frame", "DFUITabFrame", self.mainFrame)
            self.tabFrame:SetPoint("RIGHT", self.mainFrame, "LEFT", 0, 0)
            self.tabFrame:SetHeight(self.mainFrame:GetHeight())
            self.tabFrame:SetWidth(self.CONSTANTS.TAB_FRAME_WIDTH)
        end
    end

    function Setup:TitleFrame()
        if not self.titleFrame then
            self.titleFrame = CreateFrame("Frame", "DFUITitleFrame", UIParent)
            self.titleFrame.dfSettingsRoot = true
            self.titleFrame:SetPoint("BOTTOMRIGHT", self.mainFrame, "TOPRIGHT", 0, 0)
            self.titleFrame:SetHeight(self.CONSTANTS.TITLE_FRAME_HEIGHT)
            self.titleFrame:SetWidth(self.mainFrame:GetWidth() + self.CONSTANTS.TAB_FRAME_WIDTH)
            self.titleFrame:SetFrameStrata("DIALOG")
            self.titleFrame:SetClampedToScreen(true)
            self.titleFrame:SetToplevel(true)
            self.titleFill=skin.Background(self.titleFrame,self.titleFrame)
            skin.Window(self,self.titleFrame,self.frameArt,self.tabFrame,self.CONSTANTS.MAIN_FRAME_HEIGHT)
            self.titleFrame:EnableMouse(true)
            self.titleFrame:SetScript("OnMouseDown",function() self.mainFrame:StartMoving() end)
            self.titleFrame:SetScript("OnMouseUp",function() self:StopWindowDrag() end)

            tinsert(UISpecialFrames, self.titleFrame:GetName())
        end
    end

    function Setup:TitleText()
        if not self.dragonText then
            self.dragonText = self.titleFrame:CreateFontString(nil, "OVERLAY")
            self.dragonText:SetFont(DFUI.tools.GUIFont(), math.min(18,DFUI.tools.ScaledSize(self.CONSTANTS.TITLE_FONT_SIZE)), "")
            DFUI.Typography.Shadow(self.dragonText)
            DFUI.tools.TrackFont(self.dragonText)
            self.dragonText:SetTextColor(1, .82, 0, 1)
            self.dragonText:SetPoint("CENTER", self.titleFrame, "TOP", 0, -12)
            self.dragonText:SetText("DFUI 设置")
        end
    end

    function Setup:SubFrame()
        if not self.subFrame then
            self.subFrame = CreateFrame("Frame", "DFUISubFrame", self.mainFrame)
            self.subFrame:SetPoint("TOPRIGHT", self.mainFrame, "BOTTOMRIGHT", -10, 0)
            self.subFrame:SetHeight(self.CONSTANTS.SUB_FRAME_HEIGHT)
            self.subFrame:SetWidth(self.titleFrame:GetWidth()-20)

            self.profileText=T.CreateFont(self.subFrame,13,"",DFUI.Typography.gold)
            self.profileText:SetPoint("LEFT", self.subFrame, "LEFT", 10, 0)

            local lastName,lastWidth,lastFont,lastSize
            local function updateProfile()
                local profileName=DFUI_CUR_PROFILE[UnitName("player")] or "Default"
                local width=math.min(256,self.subFrame:GetWidth()*.3)
                local font,size=self.profileText:GetFont()
                if lastName==profileName and lastWidth==width and lastFont==font and lastSize==size then return end
                lastName,lastWidth,lastFont,lastSize=profileName,width,font,size
                local prefix="当前档案  "
                local name=DFUI.TruncateToWidth(profileName,width-DFUI.MeasureWidth(prefix,self.profileText),self.profileText)
                self.profileText:SetText(prefix.."|cffffffff"..name.."|r")
            end
            updateProfile()

            self.fpsText=T.CreateFont(self.subFrame,12,"",DFUI.Typography.hint)
            local close=T.CreateButton(self.subFrame,"关闭",96,22,true,DFUI.Typography.gold)
            skin.Button(close,true)
            close:SetPoint("BOTTOMRIGHT",self.subFrame,"BOTTOMRIGHT",-6,16)
            close:SetScript("OnClick",function() self.mainFrame:Hide() self.titleFrame:Hide() end)
            self.closeButton=close

            local reload=T.CreateButton(self.subFrame,"重载",96,22,true,DFUI.Typography.gold)
            skin.Button(reload,true)
            reload:SetPoint("RIGHT",close,"LEFT",-8,0)
            reload:SetScript("OnClick",function() ReloadUI() end)
            self.reloadBtn=reload
            self.fpsText:SetPoint("RIGHT",reload,"LEFT",-20,0)

            self.subFrame:SetScript("OnUpdate", function()
                if (this.fpsTimer or 0) > GetTime() then return end
                this.fpsTimer = GetTime() + 0.5
                DFUI.activeScripts["GUI SubFrame"] = true
                self.fpsText:SetText(format("%.0f FPS",GetFramerate()))
                updateProfile()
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
            tabScroll:SetPoint("TOPLEFT", self.tabFrame, "TOPLEFT", 18, -12)
            tabScroll:SetPoint("BOTTOMRIGHT", self.tabFrame, "BOTTOMRIGHT", -1, 8)
            tabScroll:EnableMouseWheel(true)

            local tabChild = CreateFrame("Frame", "DFUITabScrollChild", tabScroll)
            tabChild:SetWidth(self.CONSTANTS.TAB_BUTTON_WIDTH)
            self.tabScroll = tabScroll
            self.tabChild = tabChild

            -- 细滚动条（贴右边缘，不遮挡按钮）
            local tabSlider = CreateFrame("Slider", "DFUITabSlider", tabScroll)
            tabSlider:SetPoint("TOPRIGHT", tabScroll, "TOPRIGHT", 0, 0)
            tabSlider:SetPoint("BOTTOMRIGHT", tabScroll, "BOTTOMRIGHT", 0, 0)
            tabSlider:SetWidth(8)
            tabSlider:SetOrientation("VERTICAL")
            tabSlider:SetMinMaxValues(0, 0)
            tabSlider:SetValue(0)
            skin.Scrollbar(tabSlider,40)
            tabSlider:Hide()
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

            local groups={[1]="常用",[5]="界面与功能",[16]="其他"}
            local y,index=0,0
            for i = 1, table.getn(Setup.tabs) do
                if groups[i] then
                    index=index+1
                    if index>1 then y=y+20 end
                    local h=skin.Group(tabChild,self.CONSTANTS.TAB_BUTTON_WIDTH,30)
                    h:SetPoint("TOPLEFT",tabChild,"TOPLEFT",0,-y)
                    skin.Category(h,index,true)
                    local label=T.CreateFont(h,14,groups[i])
                    label:SetPoint("LEFT",h,"LEFT",20,-1)
                    y=y+32
                end
                local tab = CreateFrame("Button", "DFUITab" .. i, tabChild)
                tab:SetHeight(self.CONSTANTS.TAB_BUTTON_HEIGHT)
                tab:SetWidth(self.CONSTANTS.TAB_BUTTON_WIDTH)

                tab:SetPoint("TOP", tabChild, "TOP", 0, -y)
                y=y+self.CONSTANTS.TAB_BUTTON_HEIGHT
                tab.dfHighlight=tab:CreateTexture(nil,"HIGHLIGHT")
                skin.Navigation(tab)
                tab.highlight=tab.marker

                local text = tab:CreateFontString(nil, "OVERLAY")
                local size=DFUI.tools.ScaledSize(self.CONSTANTS.TAB_FONT_SIZE)
                size=DFUI.Typography.Fit(Setup.tabs[i],self.CONSTANTS.TAB_BUTTON_WIDTH-40,DFUI.tools.GUIFont(),math.max(11,size),"",10)
                text:SetFont(DFUI.tools.GUIFont(),size,"")
                DFUI.Typography.Shadow(text)
                DFUI.tools.TrackFont(text)
                text:SetTextColor(1, .82, 0, 1)
                text:SetPoint("LEFT", tab, "LEFT",36,1)
                tab:SetFontString(text)
                tab.label=text
                tab:SetText(Setup.tabs[i])

                local tabIndex = i
                tab:SetScript("OnClick", function()
                    self:SelectTab(tabIndex)
                end)

                tab:SetScript("OnEnter", function()
                    DFUI.gui.Settings:TabHint(tabIndex,tab)
                end)

                tab:SetScript("OnLeave", function()
                    if GameTooltip:IsOwned(tab) then GameTooltip:Hide() end
                end)

                self.tabButtons[i] = tab
            end
            tabChild:SetHeight(y)
            tabScroll:SetScrollChild(tabChild)
            self.tabButtons[6]:Disable()
            self.tabButtons[6]:GetFontString():SetTextColor(.5, .5, .5, 1)
            self.tabsCreated = true
        end
    end

    function Setup:StopScroll()
        self.isScrolling = false
        DFUI.activeScripts["GUI SmoothScroll"] = false
    end

    function Setup:SetScrollPosition(position)
        if position~=self.scrollFrame:GetVerticalScroll() then DFUI.tools.CloseHelp() end
        local value = math.max(0, math.min(self.scrollRange, position))
        self.currentScroll = value
        self.scrollFrame:SetVerticalScroll(value)
        self.updatingSlider = true
        self.slider:SetValue(value)
        skin.ScrollPosition(self.slider,value,self.scrollRange)
        self.updatingSlider = false
    end

    -- Content may shrink while a smooth wheel scroll is in progress. Snap both
    -- the thumb and the target to the new range before the next animation tick.
    function Setup:SyncScrollRange(position)
        self:StopScroll()
        local w=self.workspace
        local measured=w and w.v2 and w.content:IsShown() and w.listRange
        self.scrollRange = measured or math.max(0, self.scrollFrame:GetVerticalScrollRange())
        self.updatingSlider = true
        self.slider:SetMinMaxValues(0, self.scrollRange)
        self:SetScrollPosition(position)
        self.targetScroll = self.currentScroll
        -- Changing a category or the preview height can add or remove scrolling.
        local settings=DFUI.gui.Settings
        if not self.workspace and self.slider.dfThumb then
            local view=self.scrollFrame:GetHeight()
            if view>64 then
                local length=(view-22)*view/(view+self.scrollRange)
                self.slider.dfThumb:SetHeight(math.max(16,length-16))
            end
        end
        if (measured and not w.sheet and self.scrollFrame:IsShown()) or (not self.workspace and settings.topicPage) then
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
        DFUI.tools.CloseHelp()
        if self.workspace then return self.workspace:Tab(tabIndex) end
        DFUI.gui.Settings:LeavePlate()
        DFUI.gui.Settings:Dismiss()
        DFUI.tools.CloseDropDown()
        self:StopScroll()
        self.scrollPositions[self.selectedTab] = self.scrollFrame:GetVerticalScroll()
        for i = 1, table.getn(self.tabs) do
            local tab=self.tabButtons[i]
            tab.highlight:Hide()
            tab.label:SetTextColor(unpack(i==6 and not tab:IsEnabled() and DFUI.Typography.disabled or DFUI.Typography.gold))
        end
        self.tabButtons[tabIndex].highlight:Show()
        self.tabButtons[tabIndex].label:SetTextColor(1, 1, 1)
        self.selectedTab = tabIndex
        self.panelTitle:SetText(tabIndex == 4 and "模块管理" or self.tabs[tabIndex])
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
        if self.wheelHint then
            if tabIndex >= 5 and tabIndex <= 15 then self.wheelHint:Show() else self.wheelHint:Hide() end
        end
    end

    function Setup:Panels()

        if not self.panelsCreated then

            self.scrollFrame = CreateFrame("ScrollFrame", "DFUIScrollFrame", self.mainFrame)
            self.scrollFrame:SetPoint("TOPLEFT", self.mainFrame, "TOPLEFT", 10, -60)
            self.scrollFrame:SetPoint("BOTTOMRIGHT", self.mainFrame, "BOTTOMRIGHT", -54, 28)
            self.scrollFrame:EnableMouseWheel(true)

            self.scrollFrame:SetScript("OnMouseWheel", function()
                self:ScrollByWheel(arg1)
            end)

            self.slider = CreateFrame("Slider", "DFUISlider", self.mainFrame)
            self.slider:SetPoint("RIGHT", self.scrollFrame, "RIGHT", 14, 0)
            self.slider:SetPoint("TOP", self.scrollFrame, "TOP", 0, -19)
            self.slider:SetPoint("BOTTOM", self.scrollFrame, "BOTTOM", 0, 19)
            self.slider:SetWidth(16)
            self.slider:SetOrientation("VERTICAL")
            self.slider:SetMinMaxValues(0, 2000)
            self.slider:SetValue(0)
            self.slider:SetValueStep(10)
            self.slider:Hide()

            skin.Scrollbar(self.slider,44,self)

            self.slider:SetScript("OnValueChanged", function()
                if self.updatingSlider then return end
                self:StopScroll()
                T.CloseHelp()
                self.currentScroll = this:GetValue()
                skin.ScrollPosition(this,self.currentScroll,self.scrollRange)
                self.scrollFrame:SetVerticalScroll(self.currentScroll)
            end)

            self.scrollFrame:SetScript("OnScrollRangeChanged", function()
                self:SyncScrollRange(this:GetVerticalScroll())
            end)

            for i = 1, table.getn(self.tabs) do
                local scrollChild = CreateFrame("Frame", "DFUIScrollChild" .. i, self.scrollFrame)
                scrollChild:SetWidth(800)

                if i == 1 then
                    scrollChild:SetHeight(self.CONSTANTS.MAIN_FRAME_HEIGHT-88)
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
                scrollChild:SetScript("OnMouseUp", function() self:StopWindowDrag() end)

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
            self.panelTitle = T.CreateFont(self.frameArt,21,"")
            self.panelTitle:SetPoint("LEFT",self.mainFrame,"TOPLEFT",23,-33)
            self.pageHelp=T.HelpButton(self.mainFrame,nil,function()
                return self.panelTitle:GetText(),(GetLocale()=="zhCN" or GetLocale()=="zhTW") and
                    "悬停设置名称或控件，查看效果、当前值和默认值。点击信息图标可固定说明，再次点击或按 Esc 收起。灰色选项可查看启用条件，搜索也能匹配说明。"
                    or "Hover over a setting to see its effect, current value and default. Click an icon to pin its help. Click again or press Esc to close. Search includes descriptions."
            end,"page")
            self.pageHelp:SetPoint("LEFT",self.panelTitle,"RIGHT",5,0)
            self.divider=skin.Divider(self.frameArt,self.CONSTANTS.TAB_FRAME_WIDTH+23,56,41)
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
        local hint = DFUI.tools.CreateFont(self.subFrame, DFUI.Typography.style.note.size,
            GetLocale() == "zhCN" and "滚轮翻页，Shift + 滚轮调值" or "Scroll page · Shift + wheel adjusts values",
            DFUI.Typography.hint, "RIGHT")
        hint:SetPoint("CENTER", self.subFrame, "CENTER", 0, 0)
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
