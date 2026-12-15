DFUI:NewDefaults("Addons", {
    enabled = { true },
})

DFUI:NewMod("Addons", 1, function()
    local Setup = {
        frame = nil,
        scroll = nil,
        list = {},
        -- 初始启用状态与待重载的选择分开，按需加载不能等同于禁用。
        initial = {},
        pending = {},

        targetScroll = 0,
        currentScroll = 0,
        isScrolling = false,
        scrollRange = 0,
        updateFrame = nil,

        reloadBtn = nil,

        FRAME_BORDER = 25,
        ROW_HEIGHT = 25,
        ROW_SPACING = 0,
        HEADER_HEIGHT = 20,
        BUTTON_HEIGHT = 25,
        CHECKBOX_OFFSET = 0,
        COLUMN_SPACING = 12,
        SCROLL_STEP = 120,
        HEADER_TOP_OFFSET = 45,
        CONTENT_TOP_OFFSET = 90,

        ADDON_COL_WIDTH = 174,
        AUTHOR_COL_WIDTH = 100,
        VERSION_COL_WIDTH = 80,
        STATUS_COL_WIDTH = 160,
    }

    function Setup:GetVersionColor(version)
        if not version or version == "" or version == "N/A" then
            return {1, 0, 0}
        end
        local firstChar = string.sub(version, 1, 1)
        if firstChar >= "0" and firstChar <= "9" then
            return {1, 1, 1}
        end
        return {1, 0, 0}
    end

    local function plain(text)
        local value = string.gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")
        return (string.gsub(value, "|r", ""))
    end

    function Setup:RefreshState(i)
        local item = self.list[i]
        local pending = self.pending[i]
        local enabled = self.initial[i]
        if pending ~= nil then enabled = pending end
        item.checkbox:SetChecked(enabled)
        local loaded = IsAddOnLoaded(i)
        if pending ~= nil then
            item.status:SetText(enabled and "重载后启用" or "重载后禁用")
            item.status:SetTextColor(1, .82, 0)
        elseif loaded then
            item.status:SetText(enabled and "已加载" or "已禁用，仍在运行")
            item.status:SetTextColor(.5, 1, .5)
        else
            item.status:SetText(enabled and "已启用，尚未加载" or "已禁用")
            item.status:SetTextColor(.8, .8, .8)
        end
    end

    function Setup:ColorDragonflightText(text)
        if not text then return text end
        local pos = string.find(text, "Dragonflight:")
        if pos then
            local before = string.sub(text, 1, pos - 1)
            local after = string.sub(text, pos + 13)
            return before .. "|cffffd100Dragonflight:|r" .. after
        end
        return text
    end

    function Setup:CreateFrame()
        if self.frame then return end
        self.frame = DFUI.tools.CreateDFUIFrameName(nil, 600, 530, nil, nil, nil, "DFUIAddonFrame")
        self.frame:SetPoint("CENTER", 0, 0)
        self.frame:SetFrameStrata("DIALOG")
        tinsert(UISpecialFrames, self.frame:GetName())
        self.frame:Hide()

        DFUI.tools.CreatePanelTitle(self.frame, "插件管理", 21)

        local closeBtn = DFUI.tools.CreateButton(self.frame, "关闭", 40, 20, 1)
        closeBtn:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -5, -5)
        closeBtn:SetScript("OnClick", function() self.frame:Hide() end)

        self.reloadBtn = DFUI.tools.CreateButton(self.frame, "重载界面", 100, self.BUTTON_HEIGHT, nil, {1,0,0})
        self.reloadBtn:SetPoint("BOTTOM", self.frame, "BOTTOM", 0, 10)
        self.reloadBtn:SetScript("OnClick", function() ReloadUI() end)
        self.reloadBtn:Disable()

        local addonHeader = DFUI.tools.CreateCategoryHeader(self.frame, "插件", false, self.ADDON_COL_WIDTH, self.HEADER_HEIGHT, 12)
        addonHeader:SetPoint("TOPLEFT", self.frame, "TOPLEFT", self.FRAME_BORDER, -self.HEADER_TOP_OFFSET)

        local authorHeader = DFUI.tools.CreateCategoryHeader(self.frame, "作者", false, self.AUTHOR_COL_WIDTH, self.HEADER_HEIGHT, 12)
        authorHeader:SetPoint("LEFT", addonHeader, "RIGHT", self.COLUMN_SPACING, 0)

        local versionHeader = DFUI.tools.CreateCategoryHeader(self.frame, "版本", false, self.VERSION_COL_WIDTH, self.HEADER_HEIGHT, 12)
        versionHeader:SetPoint("LEFT", authorHeader, "RIGHT", self.COLUMN_SPACING, 0)

        local statusHeader = DFUI.tools.CreateCategoryHeader(self.frame, "状态", false, self.STATUS_COL_WIDTH, self.HEADER_HEIGHT, 12)
        statusHeader:SetPoint("LEFT", versionHeader, "RIGHT", self.COLUMN_SPACING, 0)

        self.scroll = CreateFrame("ScrollFrame", nil, self.frame)
        self.scroll:SetPoint("TOPLEFT", self.frame, "TOPLEFT", self.FRAME_BORDER, -self.CONTENT_TOP_OFFSET)
        self.scroll:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -self.FRAME_BORDER, 45)
        self.scroll:EnableMouseWheel(true)
        self.scroll:SetScript("OnMouseWheel", function()
            local delta = arg1 * self.SCROLL_STEP
            self.targetScroll = self.scroll:GetVerticalScroll() - delta
            self.scrollRange = self.scroll:GetVerticalScrollRange()
            if self.targetScroll < 0 then self.targetScroll = 0 end
            if self.targetScroll > self.scrollRange then self.targetScroll = self.scrollRange end
            self:StartSmoothScroll()
        end)

        local content = CreateFrame("Frame", nil, self.scroll)
        content:SetWidth(550)
        local totalAddons = GetNumAddOns()
        content:SetHeight(totalAddons * self.ROW_HEIGHT + 26)
        content:RegisterEvent("ADDON_LOADED")
        content:RegisterEvent("PLAYER_ENTERING_WORLD")
        self.scroll:SetScrollChild(content)
        self.content = content

        content:SetScript("OnEvent", function()
            self:PopulateList()
        end)

        self.scroll:SetScript("OnVerticalScroll", function()
            self:ShowVisibleRange()
        end)

        self:InitSmoothScroll()

        DFUI.addonFrame = self.frame
    end

    function Setup:PopulateList()
        local totalAddons = GetNumAddOns()

        for i = 1, totalAddons do
            local name, title, _, enabled = GetAddOnInfo(i)
            if self.initial[i] == nil then self.initial[i] = enabled and enabled ~= 0 or false end
            local author = GetAddOnMetadata(name, "Author")
            local version = GetAddOnMetadata(name, "Version")

            if not self.list[i] then
                local row = CreateFrame("Frame", nil, self.content)
                row:SetWidth(550)
                row:SetHeight(self.ROW_HEIGHT)
                row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(i-1) * self.ROW_HEIGHT)

                local displayTitle = self:ColorDragonflightText(title or name)
                local checkbox = DFUI.tools.CreateIndiCheckbox(row, nil, displayTitle)
                checkbox:SetPoint("LEFT", row, "LEFT", self.CHECKBOX_OFFSET, 0)
                checkbox:SetID(i)
                local shortTitle = DFUI.TruncateToWidth(plain(displayTitle), self.ADDON_COL_WIDTH - 26, checkbox.label)
                if shortTitle ~= plain(displayTitle) then checkbox.label:SetText(shortTitle) end
                row:EnableMouse(true)
                row:SetScript("OnEnter", function()
                    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
                    GameTooltip:SetText(displayTitle)
                    GameTooltip:AddLine("作者：" .. (author or "未知"))
                    GameTooltip:AddLine("版本：" .. (version or "未知"))
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function() GameTooltip:Hide() end)
                checkbox:SetScript("OnClick", function()
                    local id = checkbox:GetID()
                    local checked = checkbox:GetChecked() and true or false
                    if checked then EnableAddOn(id) else DisableAddOn(id) end
                    if checked == Setup.initial[id] then Setup.pending[id] = nil
                    else Setup.pending[id] = checked end
                    Setup:RefreshState(id)
                    if next(Setup.pending) then Setup.reloadBtn:Enable() else Setup.reloadBtn:Disable() end
                end)

                local authorText = DFUI.tools.CreateFont(row, 12, "", {0.7, 0.7, 0.7})
                authorText:SetText(DFUI.TruncateToWidth(plain(author or "未知"), self.AUTHOR_COL_WIDTH, authorText))
                authorText:SetPoint("LEFT", row, "LEFT", self.CHECKBOX_OFFSET + self.ADDON_COL_WIDTH + self.COLUMN_SPACING, 0)

                local displayVersion = version or "N/A"
                local versionText = DFUI.tools.CreateFont(row, 12, displayVersion, self:GetVersionColor(displayVersion))
                versionText:SetText(DFUI.TruncateToWidth(plain(displayVersion), self.VERSION_COL_WIDTH, versionText))
                versionText:SetPoint("LEFT", row, "LEFT", self.CHECKBOX_OFFSET + self.ADDON_COL_WIDTH + self.AUTHOR_COL_WIDTH + (self.COLUMN_SPACING * 2), 0)

                local status = DFUI.tools.CreateFont(row, 12, "")
                status:SetPoint("LEFT", row, "LEFT", self.CHECKBOX_OFFSET + self.ADDON_COL_WIDTH + self.AUTHOR_COL_WIDTH + self.VERSION_COL_WIDTH + (self.COLUMN_SPACING * 3), 0)

                self.list[i] = {row = row, checkbox = checkbox, version = versionText, author = authorText, status = status}
            end

            self:RefreshState(i)
        end
        self:ShowVisibleRange()
    end

    function Setup:ShowVisibleRange()
        local range = floor(self.scroll:GetHeight() / self.ROW_HEIGHT) + 1
        local top = floor(self.scroll:GetVerticalScroll() / self.ROW_HEIGHT)
        if top < 1 then top = 1 end
        local bottom = top + range

        for i = 1, GetNumAddOns() do
            if self.list[i] then
                if i >= top and i <= bottom then
                    self.list[i].row:Show()
                else
                    self.list[i].row:Hide()
                end
            end
        end
    end

    function Setup:StartSmoothScroll()
        if not self.isScrolling then
            self.currentScroll = self.scroll:GetVerticalScroll()
            self.isScrolling = true
        end
    end

    function Setup:InitSmoothScroll()
        if not self.updateFrame then
            self.updateFrame = CreateFrame("Frame")
            self.updateFrame:SetScript("OnUpdate", function()
                if self.isScrolling then
                    local diff = self.targetScroll - self.currentScroll
                    if diff > -0.5 and diff < 0.5 then
                        self.currentScroll = self.targetScroll
                        self.scroll:SetVerticalScroll(self.currentScroll)
                        self.isScrolling = false
                    else
                        self.currentScroll = self.currentScroll + diff * 0.1
                        self.scroll:SetVerticalScroll(self.currentScroll)
                    end
                end
            end)
        end
    end

    function Setup:Run()
        self:CreateFrame()
        self:PopulateList()
    end

    Setup:Run()

    local callbacks = {}

    DFUI:NewCallbacks("Addons", callbacks)
end)
