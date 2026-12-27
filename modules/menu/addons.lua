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

        ROW_HEIGHT = 25,
        VISIBLE_ROWS = 16,
        WIDTH = 544,
    }

    local skin = DFUI.gui.SettingsSkin
    local gold = DFUI.Typography.gold
    -- All x coordinates are relative to the same list origin, including the
    -- checkbox and its 5px label gap. Reserve the right gutter for scrolling.
    local columns = {
        {title="插件", x=25, width=185},
        {title="作者", x=220, width=112},
        {title="版本", x=342, width=76},
        {title="状态", x=428, width=116},
    }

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
            item.status:SetText(DFUI.L(enabled and "重载后启用" or "重载后禁用"))
            item.status:SetTextColor(1, .6, .2)
        elseif loaded then
            item.status:SetText(DFUI.L(enabled and "已加载" or "已禁用，仍在运行"))
            item.status:SetTextColor(.4, 1, .4)
        else
            item.status:SetText(DFUI.L(enabled and "已启用，尚未加载" or "已禁用"))
            item.status:SetTextColor(.78, .74, .65)
        end
        local font = DFUI.tools.GUIFont()
        item.status:SetFont(font, DFUI.Typography.Fit(item.status:GetText(), columns[4].width, font,
            DFUI.tools.ScaledSize(12), "", 11), "")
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
        local frame = CreateFrame("Frame", "DFUIAddonFrame", UIParent)
        self.frame = frame
        frame:Hide()
        frame.dfSettingsRoot = true
        -- 按最小可读字号预留完整状态，保持插件、作者、版本列和滚动条间距。
        local font=DFUI.tools.GUIFont()
        local status=columns[4]
        for _,key in ipairs({"已启用，尚未加载","已禁用，仍在运行","重载后启用","重载后禁用","已加载","已禁用"}) do
            status.width=math.max(status.width,math.ceil(DFUI.MeasureWidth(DFUI.L(key),font,11,"")))
        end
        self.WIDTH=status.x+status.width
        frame:SetWidth(self.WIDTH+56)
        frame:SetHeight(510)
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        frame:SetFrameStrata("DIALOG")
        frame:SetToplevel(true)
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        tinsert(UISpecialFrames, frame:GetName())
        skin.Background(frame, frame)
        skin.Window(frame, frame, frame, nil, frame:GetHeight()-76)
        local title = DFUI.tools.CreatePanelTitle(frame, "插件管理", 11)
        title:SetFont(DFUI.tools.GUIFont(), math.min(16, DFUI.tools.ScaledSize(16)), "")

        local closeBtn = DFUI.tools.CreateButton(frame, "", 18, 19, true)
        skin.WindowButton(closeBtn, "exit")
        closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -2)
        closeBtn:SetScript("OnClick", function() frame:Hide() end)

        local reloadWidth=math.max(110,math.ceil(DFUI.MeasureWidth(DFUI.L("重载界面"),font,10,""))+12)
        self.reloadBtn = DFUI.tools.CreateButton(frame, "重载界面", reloadWidth, 25, true, gold)
        skin.Button(self.reloadBtn, true, true)
        self.reloadBtn:SetPoint("BOTTOM", frame, "BOTTOM", 0, 9)
        self.reloadBtn:SetScript("OnClick", function() ReloadUI() end)
        self.reloadBtn:Disable()

        local left = 20
        for _, col in ipairs(columns) do
            local header = DFUI.tools.CreateFont(frame, DFUI.Typography.dense, col.title, gold)
            header:SetPoint("LEFT", frame, "TOPLEFT", left+col.x, -46)
        end
        skin.Divider(frame, left, 59)
        self.scroll = CreateFrame("ScrollFrame", nil, frame)
        self.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", left, -62)
        self.scroll:SetWidth(self.WIDTH)
        self.scroll:SetHeight(self.ROW_HEIGHT * self.VISIBLE_ROWS)
        self.scroll:EnableMouseWheel(true)
        self.scroll:SetScript("OnMouseWheel", function()
            local start = self.target or self.scroll:GetVerticalScroll()
            self.target = math.max(0, math.min(self.scrollRange, start - arg1 * self.ROW_HEIGHT * 4))
            self.scroll:SetScript("OnUpdate", self.animate)
        end)
        self.animate = function()
            local delta = self.target - self.current
            if math.abs(delta)<1 then self:ScrollTo(self.target)
            else self:ScrollTo(self.current+delta*math.min(1, (arg1 or .016)*16), true) end
        end
        self.bar = DFUI.CreateMinimalScrollbar(frame, self.scroll, {
            slim=true, scale=.8, xOffset=21, topInset=4, botInset=4,
            onScrollDelta=function(d) self:ScrollTo(self.scroll:GetVerticalScroll()+d*self.ROW_HEIGHT) end,
            onScrollAbs=function(r) self:ScrollTo(r*self.scrollRange) end,
        })

        local content = CreateFrame("Frame", nil, self.scroll)
        content:SetWidth(self.WIDTH)
        content:SetHeight(1)
        content:RegisterEvent("ADDON_LOADED")
        content:RegisterEvent("PLAYER_ENTERING_WORLD")
        self.scroll:SetScrollChild(content)
        self.content = content

        content:SetScript("OnEvent", function()
            self:PopulateList()
        end)

        frame:SetScript("OnShow", function() self:PopulateList() end)
        DFUI.addonFrame = self.frame
    end

    function Setup:PopulateList()
        local totalAddons = GetNumAddOns()

        for i = 1, totalAddons do
            local name, title, _, enabled = GetAddOnInfo(i)
            if self.initial[i] == nil then self.initial[i] = enabled and enabled ~= 0 or false end
            if not self.list[i] then
                local author = GetAddOnMetadata(name, "Author")
                local version = GetAddOnMetadata(name, "Version")
                if not author or author == "" then author = "未知" end
                if not version or version == "" or version == "N/A" then version = "未知" end
                local row = CreateFrame("Frame", nil, self.content)
                row:SetWidth(self.WIDTH)
                row:SetHeight(self.ROW_HEIGHT)
                row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(i-1) * self.ROW_HEIGHT)

                local displayTitle = self:ColorDragonflightText(title or name)
                local checkbox = DFUI.tools.CreateIndiCheckbox(row, nil, displayTitle)
                checkbox:SetPoint("LEFT", row, "LEFT", 0, 0)
                DFUI.tools.StyleText(checkbox.label, "rowMain")
                checkbox:SetID(i)
                local shortTitle = DFUI.TruncateToWidth(plain(displayTitle), columns[1].width, checkbox.label)
                if shortTitle ~= plain(displayTitle) then checkbox.label:SetText(shortTitle) end
                row:EnableMouse(true)
                local hover = row:CreateTexture(nil,"BACKGROUND")
                hover:SetAllPoints(row)
                hover:SetTexture(1,.82,0,.09)
                hover:Hide()
                local function enter()
                    hover:Show()
                    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
                    GameTooltip:SetText(displayTitle)
                    GameTooltip:AddLine(DFUI.L("作者：") .. author)
                    GameTooltip:AddLine(DFUI.L("版本：") .. version)
                    GameTooltip:Show()
                end
                local function leave() hover:Hide() GameTooltip:Hide() end
                row:SetScript("OnEnter",enter)
                row:SetScript("OnLeave",leave)
                checkbox:SetScript("OnEnter",enter)
                checkbox:SetScript("OnLeave",leave)
                row:SetScript("OnHide",function()
                    hover:Hide()
                    if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
                end)
                checkbox:SetScript("OnClick", function()
                    local id = checkbox:GetID()
                    local checked = checkbox:GetChecked() and true or false
                    if checked then EnableAddOn(id) else DisableAddOn(id) end
                    if checked == Setup.initial[id] then Setup.pending[id] = nil
                    else Setup.pending[id] = checked end
                    Setup:RefreshState(id)
                    if next(Setup.pending) then Setup.reloadBtn:Enable() else Setup.reloadBtn:Disable() end
                end)

                local function cell(col, value)
                    local text = DFUI.tools.StyleText(row:CreateFontString(nil, "OVERLAY"), "rowSub")
                    text:SetPoint("LEFT", row, "LEFT", col.x, 0)
                    text:SetText(DFUI.TruncateToWidth(plain(value), col.width, text))
                    return text
                end
                local authorText = cell(columns[2], author)
                local versionText = cell(columns[3], version)
                local status = cell(columns[4], "")
                self.list[i] = {row = row, checkbox = checkbox, version = versionText, author = authorText, status = status}
            end

            self:RefreshState(i)
        end
        local total = math.max(totalAddons, self.VISIBLE_ROWS)
        self.content:SetHeight(total * self.ROW_HEIGHT)
        self.scrollRange = (total-self.VISIBLE_ROWS) * self.ROW_HEIGHT
        if self.scrollRange > 0 then self.bar:Show() else self.bar:Hide() end
        self:ScrollTo(self.scroll:GetVerticalScroll())
    end

    function Setup:ScrollTo(offset, animating)
        if not animating then
            self.target = nil
            self.scroll:SetScript("OnUpdate", nil)
        end
        local value = math.max(0, math.min(offset, self.scrollRange))
        self.current = value
        self.scroll:SetVerticalScroll(value)
        local count = GetNumAddOns()
        self.bar.UpdateThumb(value, self.scrollRange, self.VISIBLE_ROWS, count)
        local first = floor(value / self.ROW_HEIGHT) + 1
        local last = math.ceil(value / self.ROW_HEIGHT) + self.VISIBLE_ROWS
        for i, item in ipairs(self.list) do
            if i >= first and i <= last and i <= count then item.row:Show()
            else item.row:Hide() end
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
