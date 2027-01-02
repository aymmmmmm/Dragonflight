setfenv(1, DFUI:GetEnv())
function DFUI.tools.ScaledSize(size)
    local scale = DFUI:GetTempDB("GUI-Dragonflight", "guiFontScale") or 1.0
    if scale < 0.5 then scale = 1.0 end
    return DFUI.Typography.GuiSize(size, scale)
end
local SS = DFUI.tools.ScaledSize
local Type = DFUI.Typography

-- 设置窗口和编辑模式的文字按角色表取字号、字效和颜色。
-- 这里另用设置里的界面字体和设置窗口字号缩放，登记后更换字体时可即时刷新。
function DFUI.tools.StyleText(fs, role, state, size)
    local spec = Type.style[role]
    fs:SetFont(DFUI.tools.GUIFont(), SS(size or spec.size), spec.effect == "outline" and "OUTLINE" or "")
    if spec.effect == "outline" then fs:SetShadowOffset(0, 0) else Type.Shadow(fs) end
    fs:SetTextColor(Type.Color(role, state))
    DFUI.tools.TrackFont(fs)
    return fs
end

function DFUI.tools.CreateText(parent, role, text, align)
    local fs = DFUI.tools.StyleText(parent:CreateFontString(nil, "OVERLAY"), role)
    fs:SetText(DFUI.L(text) or "")
    fs.align = align or "CENTER"
    return fs
end

-- Fit from the requested size on every refresh. Preserve the complete label
-- for hover, and keep menu IDs and free text separate from the caption.
function DFUI.tools.FitCaption(fs,width,path,size,flags)
    if not width or width<=0 then return end
    local text=fs:GetText()
    if not text then return end
    if fs.dfClipped and text==fs.dfClipped then text=fs.dfFullCaption end
    local fitted=Type.Fit(text,width,path,size,flags,math.min(size,10))
    fs:SetFont(path,fitted,flags)
    local visible=DFUI.TruncateToWidth(text,width,fs)
    if visible~=fs:GetText() then fs:SetText(visible) end
    if visible~=text then
        fs.dfFullCaption,fs.dfClipped=text,visible
    else
        fs.dfFullCaption,fs.dfClipped=nil,nil
    end
end

local function paintButton(b)
    if not b.dfRole then return end
    local state = b.dfOff and "disabled" or b.dfSelected and "selected" or b.dfHover and "hover" or nil
    b.dfTint(b.text, Type.Color(b.dfRole, state))
end

-- 指定按钮文字的角色和选中状态。悬停、禁用时的颜色由 CreateButton 按角色表维护。
function DFUI.tools.ButtonRole(b, role, selected)
    b.dfRole, b.dfBaseRole, b.dfSelected = role, role, selected and true or nil
    paintButton(b)
end

DFUI.tools.CATEGORY_FONT_SIZE = DFUI.Typography.section

-- 设置窗口保留用户选择的字体和缩放，标题的颜色、阴影、居中规则与游戏面板共用。
function DFUI.tools.CreatePanelTitle(parent, text, centerY)
    local title = parent:CreateFontString(nil, "OVERLAY")
    DFUI.StylePanelTitle(parent, title, nil, {
        font = DFUI.tools.GUIFont(), size = SS(DFUI.PANEL_TITLE_SIZE), centerY = centerY,
    })
    DFUI.tools.TrackFont(title)
    title:SetText(DFUI.L(text) or "")
    return title
end

function DFUI.tools.CreateGroupTitle(parent, text, inset)
    local title = DFUI.tools.CreateText(parent, "groupTitle", text)
    title:SetPoint("TOPLEFT", parent, "TOPLEFT", inset, -10)
    return title
end

function DFUI.tools.GradientLine(frame, anchor, yOffset, height, width)
    width = width or frame:GetWidth() - 10

    local left = frame:CreateTexture(nil, "OVERLAY")
    left:SetTexture("Interface\\Buttons\\WHITE8x8")
    if anchor == "TOP" then
        left:SetPoint("TOP", frame, "TOP", 0, yOffset -1)
        left:SetPoint("RIGHT", frame, "TOP", 0, yOffset -1)
    else
        left:SetPoint("BOTTOM", frame, "BOTTOM", 0, yOffset + 1)
        left:SetPoint("RIGHT", frame, "BOTTOM", 0, yOffset + 1)
    end
    left:SetWidth(width / 2)
    left:SetHeight(height or 2)
    left:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 0, 1, 0.82, 0, 1)

    local right = frame:CreateTexture(nil, "OVERLAY")
    right:SetTexture("Interface\\Buttons\\WHITE8x8")
    if anchor == "TOP" then
        right:SetPoint("TOP", frame, "TOP", 0, yOffset - 1)
        right:SetPoint("LEFT", frame, "TOP", 0, yOffset - 1)
    else
        right:SetPoint("BOTTOM", frame, "BOTTOM", 0, yOffset +1)
        right:SetPoint("LEFT", frame, "BOTTOM", 0, yOffset +1)
    end
    right:SetWidth(width / 2)
    right:SetHeight(height or 2)
    right:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 1, 1, 0.82, 0, 0)
end

function DFUI.tools.MoveFrame(f, dirX, dirY, time, dist)
    f.elapsed = 0
    f.totalMoveX = 0
    f.totalMoveY = 0
    f.targetMoveX = dist * dirX
    f.targetMoveY = dist * dirY

    f:SetScript("OnUpdate", function()
        this.elapsed = this.elapsed + arg1

        if this.elapsed >= time then
            local remainingX = this.targetMoveX - this.totalMoveX
            local remainingY = this.targetMoveY - this.totalMoveY

            if math.abs(remainingX) > 0.1 or math.abs(remainingY) > 0.1 then
                local currentX, currentY = this:GetCenter()
                this:ClearAllPoints()
                this:SetPoint("CENTER", UIParent, "BOTTOMLEFT", currentX + remainingX, currentY + remainingY)
            end

            this:SetScript("OnUpdate", nil)
        else
            local progress = this.elapsed / time
            local targetX = this.targetMoveX * progress
            local targetY = this.targetMoveY * progress

            local moveX = targetX - this.totalMoveX
            local moveY = targetY - this.totalMoveY

            this.totalMoveX = this.totalMoveX + moveX
            this.totalMoveY = this.totalMoveY + moveY

            local currentX, currentY = this:GetCenter()
            this:ClearAllPoints()
            this:SetPoint("CENTER", UIParent, "BOTTOMLEFT", currentX + moveX, currentY + moveY)
        end
    end)
end

function DFUI.tools.CreateDFUIFrame(parent, w, h, gradPos, alpha, mouse, name)
    parent = parent or UIParent
    local f = CreateFrame("Frame", name, parent)
    f:SetWidth(w or 100)
    f:SetHeight(h or 100)
    f:EnableMouse(mouse or false)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = {left = 4, right = 4, top = 4, bottom = 4}
    })
    f:SetBackdropColor(0, 0, 0, alpha or 0.5)
    f:SetBackdropBorderColor(0.3, 0.3, 0.3, 0.8)
    DFUI.tools.GradientLine(f, gradPos or "TOP", -1, 3)
    return f
end

DFUI.tools.CreateDFUIFrameName = DFUI.tools.CreateDFUIFrame

function DFUI.tools.CreateFont(parent, size, text, colour, align)
    local font = parent:CreateFontString(nil, "OVERLAY")
    font:SetFont(DFUI.tools.GUIFont(), SS(size or Type.body), "")
    Type.Shadow(font)
    DFUI.tools.TrackFont(font)
    colour = colour or DFUI.Typography.white
    font:SetTextColor(colour[1], colour[2], colour[3])
    font:SetText(DFUI.L(text))
    font.align = align or "CENTER"
    return font
end

function DFUI.tools.CreateButton(parent, text, width, height, noBackdrop, textColor)
    local panel=not noBackdrop and DFUI.gui.SettingsSkin.Contains(parent)
    local btn = CreateFrame("Button", nil, parent or UIParent)
    btn:SetWidth(width or 140)
    btn:SetHeight(height or 30)
    if not noBackdrop and not panel then
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        btn:SetBackdropColor(0, 0, 0, .5)
        btn:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
    end

    local btnTxt = btn:CreateFontString(nil, "OVERLAY")
    btnTxt:SetFont(DFUI.tools.GUIFont(), SS(btn:GetHeight() < 22 and Type.dense or Type.body), "")
    Type.Shadow(btnTxt)
    DFUI.tools.TrackFont(btnTxt)
    btnTxt:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btnTxt:SetText(DFUI.L(text))
    btn.text = btnTxt
    if text and text~="" and DFUI.L(text)~=text then
        local path,size,flags=btnTxt:GetFont()
        if path then DFUI.tools.FitCaption(btnTxt,btn:GetWidth()-12,path,size,flags or "") end
    end

    -- 调用方直接给文字设色后，悬停颜色改由调用方负责，直到下次启用、禁用或指定角色。
    btn.dfTint = btnTxt.SetTextColor
    btnTxt.SetTextColor = function(self, red, green, blue, alpha)
        btn.dfRole = nil
        btn.dfTint(self, red, green, blue, alpha)
    end
    -- 供 DFUI.SetButtonRole 使用，两类按钮可用同一方式指定角色。
    btn.dfPaintLabel = function() DFUI.tools.ButtonRole(btn, btn.dfRole, btn.dfSelected) end
    DFUI.tools.ButtonRole(btn, textColor == Type.red and "danger" or "button")
    local custom = textColor and textColor ~= Type.red and textColor ~= Type.gold
    if custom then btnTxt:SetTextColor(textColor[1], textColor[2], textColor[3]) end

    -- 调用方会用 SetScript 设置提示，包一层以保留悬停变色。
    local setScript = btn.SetScript
    local hover = {OnEnter = true, OnLeave = false, OnHide = false}
    function btn:SetScript(event, fn)
        local over = hover[event]
        if over == nil then return setScript(self, event, fn) end
        setScript(self, event, function()
            btn.dfHover = over
            paintButton(btn)
            if fn then fn() end
            local tip=GameTooltip
            if tip and btn.dfLabelTip and not over then
                if tip.IsOwned and tip:IsOwned(btn) then tip:Hide() end
                btn.dfLabelTip=nil
            elseif tip and over and btnTxt.dfFullCaption and btnTxt:GetText()==btnTxt.dfClipped
                and tip.SetOwner and (not tip.IsOwned or not tip:IsOwned(btn)) then
                local x=(btn:GetLeft() or 0)+btn:GetWidth()/2
                tip:SetOwner(btn,x>DFUI:GetScreenSizeFor(btn)/2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
                tip:SetText(btnTxt.dfFullCaption,1,.82,0,1,true)
                tip:Show()
                btn.dfLabelTip=true
            end
        end)
    end
    for event in pairs(hover) do btn:SetScript(event, nil) end

    local origEnable = btn.Enable
    local origDisable = btn.Disable

    btn.Enable = function(self)
        origEnable(self)
        if self.PaintPanel then self:PaintPanel("") end
        self.dfOff = nil
        if custom then btnTxt:SetTextColor(textColor[1], textColor[2], textColor[3])
        else
            self.dfRole = self.dfBaseRole
            paintButton(self)
        end
    end

    btn.Disable = function(self)
        origDisable(self)
        if self.PaintPanel then self:PaintPanel("-disabled") end
        self.dfOff, self.dfHover, self.dfRole = true, nil, self.dfBaseRole
        paintButton(self)
    end

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    btn.dfHighlight = highlight
    highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    highlight:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -4)
    highlight:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 4)
    highlight:SetBlendMode("ADD")

    if panel then DFUI.gui.SettingsSkin.Button(btn,true) end
    return btn
end

function DFUI.tools.CreateIndiCheckbox(parent, name, text)
    local checkbox = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
    checkbox:SetWidth(20)
    checkbox:SetHeight(20)

    local label = DFUI.tools.StyleText(checkbox:CreateFontString(nil, "BACKGROUND"), "check")
    label:SetPoint("LEFT", checkbox, "RIGHT", 5, 0)
    label:SetText(DFUI.L(text) or "")
    checkbox.label = label

    checkbox:SetChecked(false)
    if DFUI.gui.SettingsSkin.Contains(parent) then DFUI.gui.SettingsSkin.Checkbox(checkbox) end

    local origEnable = checkbox.Enable
    local origDisable = checkbox.Disable

    checkbox.Enable = function(self)
        origEnable(self)
        self.label:SetTextColor(Type.Color("check"))
    end

    checkbox.Disable = function(self)
        origDisable(self)
        self.label:SetTextColor(Type.Color("check", "disabled"))
    end

    return checkbox
end

-- Dependency changes can disable a row between mouse-down and release.
-- The original client does not expose a native disabled state on all sliders.
local function locked(w)
    return w.isDisabled or w.dfExternal or w.dfChoiceDisabled or w.dfParentOff
end
DFUI.tools.ControlDisabled=locked

-- Wheel always navigates unless the user holds Shift over an active value.
local function sliderWheel(slider, step)
    slider.dfStep=step
    if DFUI.gui.SettingsSkin.Contains(slider) then DFUI.gui.SettingsSkin.Slider(slider) end
    function slider:StepValue(direction)
        if locked(self) then return end
        local low, high = self:GetMinMaxValues()
        self:SetValue(math.max(low, math.min(high, self:GetValue() + direction * step)))
    end
    slider:EnableMouseWheel(true)
    slider:SetScript("OnMouseWheel", function()
        local base = DFUI.gui.Base
        if locked(this) or not IsShiftKeyDown() then
            if base then base:ScrollByWheel(arg1) end
            return
        end
        this:StepValue(arg1 > 0 and 1 or -1)
    end)
end

local function sliderFormat(step)
    return step >= 1 and "%d" or step < .1 and "%.2f" or "%.1f"
end

function DFUI.tools.CreateIndiSlider(parent, name, text, minVal, maxVal, step)
    local slider = CreateFrame("Slider", name, parent)
    slider:SetWidth(136)
    slider:SetHeight(24)
    slider:SetOrientation("HORIZONTAL")
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 }
    })

    slider:SetMinMaxValues(minVal or 0, maxVal or 5)
    slider:SetValueStep(step or 0.1)

    local label = DFUI.Typography.New(slider, nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, -0)
    label:SetText(DFUI.L(text) or "")
    DFUI.tools.StyleText(label, "body")
    slider.label = label

    local valueText = DFUI.Typography.New(slider, nil, "OVERLAY", "GameFontNormal")
    valueText:SetPoint("LEFT", slider, "RIGHT", 1, -0)
    DFUI.tools.StyleText(valueText, "value")
    slider.valueText = valueText

    slider:SetValue(minVal or 0)
    local fmt = sliderFormat(step or .1)
    slider.updateValueText = function()
        valueText:SetText(string.format(fmt, slider:GetValue()))
    end
    slider.updateValueText()
    slider:SetScript("OnValueChanged", slider.updateValueText)
    sliderWheel(slider, step or .1)

    -- Some clients expose only EnableMouse on sliders. Use the same path in
    -- both directions and keep the Shift-wheel handler in sync with dragging.
    local origEnable, origDisable = slider.Enable, slider.Disable
    local nativeToggle = type(origEnable) == "function" and type(origDisable) == "function"

    slider.Enable = function(self)
        self.isDisabled = false
        if nativeToggle then origEnable(self) else self:EnableMouse(true) end
        self.label:SetTextColor(Type.Color("body"))
        self.valueText:SetTextColor(Type.Color("value"))
    end

    slider.Disable = function(self)
        self.isDisabled = true
        if nativeToggle then origDisable(self) else self:EnableMouse(false) end
        self.label:SetTextColor(Type.Color("body", "disabled"))
        self.valueText:SetTextColor(Type.Color("value", "disabled"))
    end

    return slider
end

-- The dismiss layer exists only while a list is open. Its buttons use the
-- owner's scale and cannot be clipped by the settings ScrollFrame.
local openList, dismiss
function DFUI.tools.DropDownOpen() return openList~=nil end
function DFUI.tools.CloseDropDown()
    if openList then openList:Hide() end
end

local function choiceButton(parent,text,width,height)
    local settings=DFUI.gui.SettingsSkin.Contains(parent)
    local b=DFUI.tools.CreateButton(parent,text,width,height,settings)
    DFUI.tools.ButtonRole(b,"value")
    if settings then DFUI.gui.SettingsSkin.Button(b,false) end
    return b
end

local function attachChoices(btn, items, choose)
    local rowHeight = math.max(24, SS(Type.body) + 9)
    local popup = CreateFrame("Frame", nil, UIParent)
    btn.popup = popup
    btn.dfSettingsPopup=DFUI.gui.SettingsSkin.Contains(btn)
    btn.dfItems=items
    popup:Hide()
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:EnableMouseWheel(true)
    if btn.dfSettingsPopup then
        DFUI.gui.SettingsSkin.Inset(popup,.06)
    else
        local bg = popup:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetAllPoints(popup)
        bg:SetVertexColor(.055, .045, .03, .98)
    end
    local entries, offset, visible = {}, 0, 0
    local count = table.getn(items)
    local function mark(entry,selected)
        DFUI.tools.ButtonRole(entry,"option",selected)
        if btn.isItemEnabled then
            local enabled=btn.isItemEnabled(entry.itemText)
            if enabled then entry:Enable() else entry:Disable() end
            entry:SetAlpha(enabled and 1 or .55)
        end
        DFUI.gui.SettingsSkin.MarkChoice(entry,selected)
    end
    -- Step buttons and popup entries share one commit path.
    local function selectItem(value)
        if locked(btn) or (btn.isItemEnabled and not btn.isItemEnabled(value)) then return end
        if btn.isItemChecked then
            choose(value)
            for _,entry in ipairs(entries) do mark(entry,btn.isItemChecked(entry.itemText)) end
            return
        end
        DFUI.tools.CloseDropDown()
        btn.text:SetText(value)
        choose(value)
        -- A borrowed menu can replace the item text with a longer caption.
        if btn.dfFitChoice then DFUI.gui.SettingsSkin.ChoiceLabel(btn,btn.text:GetText()) end
    end
    local enable,disable=btn.Enable,btn.Disable
    function btn:Enable()
        self.dfChoiceDisabled=nil
        enable(self)
        if self.dfMenuArrow then self.dfMenuArrow:SetAlpha(1) end
        DFUI.gui.SettingsSkin.UpdateSteps(self)
    end
    function btn:Disable()
        self.dfChoiceDisabled=true
        disable(self)
        if self.dfMenuArrow then self.dfMenuArrow:SetAlpha(.45) end
        popup:Hide()
        DFUI.gui.SettingsSkin.UpdateSteps(self)
    end
    function btn:StepChoice(delta)
        if count<2 or locked(self) then return end
        local selected=self.selectedValue or self.text:GetText()
        for i,item in ipairs(items) do
            if item==selected then
                selectItem(items[math.mod(i-1+delta+count,count)+1])
                return
            end
        end
    end
    local matches, head = {}, 0
    local prev,nextPage,range,hovered
    local function clearPreview()
        if hovered then
            hovered=nil
            if btn.onChoiceHover then btn.onChoiceHover(nil) end
        end
    end
    local function showPage(first)
        local n=table.getn(matches)
        -- In the original client hiding a filtered row need not fire OnLeave.
        clearPreview()
        offset=math.max(0,math.min(n-visible,first))
        for _,entry in ipairs(entries) do entry:Hide() end
        for i=1,math.min(visible,n-offset) do
            local entry=matches[offset+i]
            entry:ClearAllPoints()
            entry:SetPoint("TOP",popup,"TOP",0,-4-head-(i-1)*rowHeight)
            entry:Show()
        end
        if popup.empty then
            if n==0 then popup.empty:Show() else popup.empty:Hide() end
        end
        local overflow=n>visible
        popup:SetHeight(head+math.max(1,math.min(n,visible))*rowHeight+(overflow and 36 or 8))
        if overflow then
            if offset>0 then prev:Enable() else prev:Disable() end
            if offset+visible<n then nextPage:Enable() else nextPage:Disable() end
            prev:SetAlpha(offset>0 and 1 or .5)
            nextPage:SetAlpha(offset+visible<n and 1 or .5)
            local caption=(offset+1).."–"..(offset+visible).." / "..n
            local path=DFUI.tools.GUIFont()
            local size=Type.Fit(caption,popup:GetWidth()-86,path,SS(Type.dense),"",10)
            range:SetFont(path,size,"")
            range:SetText(caption)
            range:Show() prev:Show() nextPage:Show()
        else
            if range then range:Hide() end
            prev:Hide() nextPage:Hide()
        end
    end
    local function filter(first)
        local word=popup.query and string.lower(popup.query:GetText() or "") or ""
        matches={}
        for _,entry in ipairs(entries) do
            local full=entry.text.dfFullCaption or entry.text:GetText() or ""
            if word=="" or string.find(string.lower(entry.itemText),word,1,true) or string.find(string.lower(full),word,1,true) then
                table.insert(matches,entry)
            end
        end
        showPage(first or 0)
    end
    local function wheel()
        if offset==0 and arg1>0 or offset+visible>=table.getn(matches) and arg1<0 then return end
        showPage(offset - arg1)
    end
    popup:SetScript("OnMouseWheel", wheel)
    local width = btn:GetWidth()
    for i, item in ipairs(items) do
        local entry = DFUI.tools.CreateButton(popup, item, width, rowHeight-2, true)
        DFUI.tools.ButtonRole(entry, "option")
        if btn.dfSettingsPopup then DFUI.gui.SettingsSkin.MenuEntry(entry) end
        entries[i] = entry
        entry.itemText = item
        width = math.max(width, (entry.text:GetStringWidth() or 0) + 24)
        entry:EnableMouseWheel(true)
        entry:SetScript("OnMouseWheel", wheel)
        entry:SetScript("OnClick", function()
            if openList==popup and this:IsShown() and not this.dfOff then selectItem(this.itemText) end
        end)
    end
    function btn:SetChoiceHover(callback)
        clearPreview()
        self.onChoiceHover=callback
        if self.dfPreviewHooks then return end
        self.dfPreviewHooks=true
        local function hook(entry,index)
            DFUI.env.HookScript(entry,"OnEnter",function()
                if openList==popup and entry:IsShown() and not entry.dfOff and btn.onChoiceHover then
                    hovered=entry
                    btn.onChoiceHover(entry.itemText,index)
                end
            end)
            DFUI.env.HookScript(entry,"OnLeave",function() if hovered==entry then clearPreview() end end)
        end
        for i,entry in ipairs(entries) do hook(entry,i) end
    end
    popup:SetWidth(width)
    for _, entry in ipairs(entries) do entry:SetWidth(width - 6) end
    prev = DFUI.tools.CreateButton(popup, "<", 36, 26)
    nextPage = DFUI.tools.CreateButton(popup, ">", 36, 26)
    prev:SetPoint("BOTTOMLEFT", popup, "BOTTOMLEFT", 3, 2)
    nextPage:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -3, 2)
    prev:SetScript("OnClick", function() if not prev.dfOff then showPage(offset-visible) end end)
    nextPage:SetScript("OnClick", function() if not nextPage.dfOff then showPage(offset+visible) end end)
    popup:SetScript("OnHide", function()
        clearPreview()
        for _,entry in ipairs(entries) do entry:Hide() end
        DFUI.gui.SettingsSkin.MenuOpen(btn,false)
        if popup.query then popup.query:ClearFocus() end
        if openList == popup then
            openList = nil
            dismiss:Hide()
        end
    end)
    btn:SetScript("OnHide", function() popup:Hide() end)
    btn:SetScript("OnClick", function()
        if openList == popup then popup:Hide() return end
        DFUI.tools.CloseDropDown()
        if count == 0 or locked(btn) then return end
        local screenW,screenH=DFUI:GetScreenSizeFor(btn)
        local below,above=(btn:GetBottom() or 0)-3,screenH-(btn:GetTop() or 0)-3
        rowHeight=math.max(24,SS(Type.body)+9)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
        -- Localize displayed choices on open, keeping the stored item IDs stable.
        if btn.choiceLabel or btn.dfWorkspace or btn.selectedValue or btn.isItemEnabled then
            local listWidth = math.max(btn:GetWidth(),btn.searchGroups and 238 or 176)
            for i, entry in ipairs(entries) do
                entry:SetHeight(rowHeight-2)
                entry.text.dfFullCaption,entry.text.dfClipped=nil,nil
                entry.text:SetText(btn.choiceLabel and btn.choiceLabel(items[i],i) or items[i])
                if btn.dfMenuFont then
                    entry.text:SetFont(btn.dfMenuFont,DFUI.tools.ScaledSize(13),"")
                elseif btn.dfWorkspace then
                    DFUI.gui.Workspace:Font(entry.text,13)
                elseif btn.dfSettingsPopup then
                    entry.text:SetFont(DFUI.tools.GUIFont(),SS(Type.style.option.size),"")
                end
                local selected=items[i]==(btn.selectedValue or btn.text:GetText())
                if btn.isItemChecked then selected=btn.isItemChecked(items[i]) end
                mark(entry,selected)
                local needed=DFUI.MeasureWidth(entry.text:GetText(),entry.text)
                listWidth=math.max(listWidth,math.ceil(needed)+(entry.dfMenuCheck and 46 or 24))
            end
            listWidth=math.min(listWidth,screenW-16,math.max(560,btn:GetWidth()))
            popup:SetWidth(listWidth)
            for _,entry in ipairs(entries) do
                entry:SetWidth(listWidth-6)
                local room=listWidth-(entry.dfMenuCheck and 44 or 22)
                local full=entry.text:GetText()
                local shown=DFUI.TruncateToWidth(full,room,entry.text)
                if shown~=full then
                    entry.text.dfFullCaption,entry.text.dfClipped=full,shown
                    entry.text:SetText(shown)
                end
            end
        end
        if not dismiss then
            dismiss = CreateFrame("Frame", "DFUIChoiceDismiss", UIParent)
            dismiss:SetFrameStrata("FULLSCREEN")
            dismiss:SetAllPoints(UIParent)
            dismiss:EnableMouse(true)
            dismiss:SetScript("OnMouseDown", DFUI.tools.CloseDropDown)
            dismiss:SetScript("OnHide", DFUI.tools.CloseDropDown)
            if not (DFUI.gui.Base and DFUI.gui.Base.workspace) then table.insert(UISpecialFrames, "DFUIChoiceDismiss") end
        end
        if popup.topicToggle then
            head=popup.topicToggle:GetHeight()+2
            popup.topicToggle:SetWidth(popup:GetWidth()-6)
        elseif btn.searchGroups then
            head=36
            if not popup.query then
                local t=DFUI.tools
                local q=t.CreateEditBox(popup,100,28,false,false,64)
                popup.query=q
                popup.queryTitle=t.CreateText(popup,"body","筛选")
                popup.queryTitle:SetPoint("LEFT",popup,"TOPLEFT",12,-20)
                popup.empty=t.CreateText(popup,"note","没有匹配组")
                popup.empty:SetPoint("TOP",popup,"TOP",0,-44)
                q:SetScript("OnTextChanged",function() if openList==popup then filter() end end)
                q:SetScript("OnEscapePressed",function() popup:Hide() end)
                q:SetScript("OnEnterPressed",function()
                    if openList~=popup then return end
                    -- Opening centres the current group. An empty Enter must
                    -- not jump to the unrelated group at the top of the list.
                    if q:GetText()=="" and btn.selectedValue then
                        for i=offset+1,math.min(offset+visible,table.getn(matches)) do
                            if matches[i].itemText==btn.selectedValue then
                                popup:Hide()
                                return
                            end
                        end
                    end
                    local entry=matches[offset+1]
                    if entry and not entry.dfOff then selectItem(entry.itemText) end
                end)
            end
            local title=popup.queryTitle
            DFUI.gui.Workspace:Font(title,13,105)
            local left=math.ceil(DFUI.MeasureWidth(title:GetText(),title))+24
            popup.query:ClearAllPoints()
            popup.query:SetPoint("TOPLEFT",popup,"TOPLEFT",left,-6)
            popup.query:SetWidth(popup:GetWidth()-left-12)
            DFUI.gui.Workspace:Font(popup.query,13)
            DFUI.gui.Workspace:Font(popup.empty,13,popup:GetWidth()-16)
            popup.query:SetText("")
        end
        local wanted = count * rowHeight + head + 8
        local up = below < wanted and above > below
        local room = up and above or below
        visible = count
        if room < wanted then
            visible = math.max(1, math.floor((room-head-36)/rowHeight))
            if not range then
                range=DFUI.tools.CreateText(popup,"note","")
                range:SetPoint("BOTTOM",popup,"BOTTOM",0,9)
                if btn.dfSettingsPopup then
                    DFUI.gui.SettingsSkin.Button(prev,false)
                    DFUI.gui.SettingsSkin.Button(nextPage,false)
                end
            end
        end
        popup:ClearAllPoints()
        popup:SetScale(btn:GetEffectiveScale()/UIParent:GetEffectiveScale())
        local center=(btn:GetLeft() or 0)+btn:GetWidth()/2
        local edge=popup:GetWidth()/2+8
        local dx=math.max(edge,math.min(center,screenW-edge))-center
        if up then popup:SetPoint("BOTTOM",btn,"TOP",dx,2)
        else popup:SetPoint("TOP",btn,"BOTTOM",dx,-2) end
        local first = 0
        for i, item in ipairs(items) do
            if item == (btn.selectedValue or btn.text:GetText()) then first = i-1 break end
        end
        filter(first-math.floor(visible/2))
        openList = popup
        DFUI.gui.SettingsSkin.MenuOpen(btn,true)
        dismiss:Show()
        popup:Show()
        if popup.query then popup.query:SetFocus() end
    end)
end

function DFUI.tools.CreateIndiDropDown(parent, text, items, width, height, onSelect)
    local btn = choiceButton(parent, text or items[1], width or 120, height or 25)
    btn.selectedValue = items[1]
    attachChoices(btn, items, function(value)
        btn.selectedValue = value
        if onSelect then onSelect(value) end
    end)

    return btn
end

function DFUI.tools.CreateEditBox(parent, width, height, letters, numbers, max)
    local box = CreateFrame("EditBox", nil, parent or UIParent)
    box:SetWidth(width or 100)
    box:SetHeight(height or 20)
    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        insets = { left = -5, right = -5, top = 0, bottom = 0 }
    })
    box:SetBackdropColor(0, 0, 0, 0.8)
    box:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
    Type.SearchInput(box, DFUI.tools.GUIFont(), SS(Type.style.input.size))
    DFUI.tools.TrackFont(box)
    box:SetTextInsets(5, 5, 5, 5)
    box:SetAutoFocus(false)
    box:SetMaxLetters(max or 33)

    box:SetScript("OnEscapePressed", function()
        this:SetText("")
        this:ClearFocus()
        this:Hide()
    end)

    box:SetScript("OnEnterPressed", function()
        this:ClearFocus()
    end)

    if letters then
        box:SetScript("OnChar", function()
            if not string.find(arg1, "[a-zA-Z]") then
                this:SetText(string.gsub(this:GetText(), "[^a-zA-Z]", ""))
            end
        end)
    elseif numbers then
        box:SetScript("OnChar", function()
            if not string.find(arg1, "[0-9]") then
                this:SetText(string.gsub(this:GetText(), "[^0-9]", ""))
            end
        end)
    end

    return box
end

function DFUI.tools.CreateCategoryHeader(parent, categoryName, noBG, width, height)
    local categoryBg = CreateFrame("Frame", nil, parent)
    categoryBg:SetWidth(width or 180)
    categoryBg:SetHeight(height or 25)

    if not noBG then
        categoryBg:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        categoryBg:SetBackdropColor(0.1, 0.1, 0.1, 0.6)
        categoryBg:SetBackdropBorderColor(0.1, 0.1, 0.1, 0.5)
    end

    local categoryTitle = DFUI.tools.CreateText(categoryBg, "groupTitle")
    categoryTitle:SetPoint("CENTER", categoryBg, "CENTER", 0, 1)
    local words = string.gfind(categoryName, "%S+")
    local capitalizedWords = {}
    for word in words do
        table.insert(capitalizedWords, string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2))
    end
    if DFUI.L(categoryName)~=categoryName or GetLocale() == "zhCN" then
        categoryTitle:SetText(DFUI.L(categoryName))
    else
        categoryTitle:SetText(table.concat(capitalizedWords, " "))
    end

    return categoryBg
end

function DFUI.tools.CreateCheckbox(parent, name, moduleName, key, noCall)
    local checkbox = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
    checkbox:SetWidth(20)
    checkbox:SetHeight(20)

    -- The module grid supplies its own localized name. Settings rows already
    -- have a separate description and need no generated key label.
    if key == "enabled" then
        local label = DFUI.tools.CreateText(checkbox, "check", "", "LEFT")
        label:SetPoint("LEFT", checkbox, "RIGHT", 5, 0)
        checkbox.label = label
    end

    local currentValue = DFUI:ControlValue(moduleName, key)
    checkbox:SetChecked(currentValue)
    if DFUI.gui.SettingsSkin.Contains(parent) then DFUI.gui.SettingsSkin.Checkbox(checkbox) end

    checkbox:SetScript("OnClick", function()
        if locked(this) then
            this:SetChecked(DFUI:ControlValue(moduleName,key))
            return
        end
        local isChecked = this:GetChecked()
        if DFUI.gui.Settings:GuardChoice(moduleName,key,isChecked and true or false) then return end
        if noCall then
            DFUI.gui.Settings:Write(moduleName, key, isChecked and true or false, true)
        else
            DFUI.gui.Settings:Write(moduleName, key, isChecked and true or false)
        end
    end)

    return checkbox
end

function DFUI.tools.CreateSlider(parent, name, moduleName, key, minVal, maxVal, step, noCall)
    local slider = CreateFrame("Slider", name, parent)
    slider:SetWidth(136)
    slider:SetHeight(24)
    slider:SetOrientation("HORIZONTAL")
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 }
    })

    slider:SetMinMaxValues(minVal or 0, maxVal or 5)
    if step then slider:SetValueStep(step) end

    step = step or .1
    local fmt = sliderFormat(step)

    local valueText = DFUI.Typography.New(slider, nil, "OVERLAY", "GameFontNormal")
    valueText:SetPoint("LEFT", slider, "RIGHT", 1, -0)
    DFUI.tools.StyleText(valueText, "value")
    slider.valueText = valueText

    slider.moduleName = moduleName
    slider.configKey = key

    function slider:RefreshValue(value)
        self.syncing = true
        self:SetValue(value)
        self.syncing = nil
        DFUI.gui.SettingsSkin.UpdateSteps(self)
        valueText:SetText(DFUI.gui.Settings:DisplayValue(moduleName,key,value) or string.format(fmt, value))
    end
    local record=DFUI.gui.Settings.entries[moduleName.."."..key]
    local function current()
        if record and record.extension then return record.native or record.extension[3] end
        return DFUI:GetTempDB(moduleName,key)
    end
    slider:RefreshValue(current())
    slider:SetScript("OnValueChanged", function()
        if this.syncing then return end
        if locked(this) then
            this:RefreshValue(current())
            return
        end
        DFUI.gui.SettingsSkin.UpdateSteps(this)
        local ticks = math.floor((this:GetValue() - minVal) / step + .5)
        local value = math.min(maxVal, math.max(minVal, minVal + ticks * step))
        value = tonumber(string.format("%.6f", value))
        valueText:SetText(DFUI.gui.Settings:DisplayValue(moduleName,key,value) or string.format(fmt, value))
        if noCall then
            DFUI.gui.Settings:Write(moduleName, key, value, true)
        else
            DFUI.gui.Settings:Write(moduleName, key, value)
        end
    end)
    sliderWheel(slider, step)
    return slider
end

function DFUI.tools.CreateColour(parent, name, moduleName, key)

    local BASIC_COLORS = {
        -- red variants
        {1.0, 0.0, 0.0},      -- red
        {1.0, 0.6, 0.6},      -- light red
        {0.8, 0.0, 0.2},      -- exotic red
        -- white variants
        {1.0, 1.0, 1.0},      -- white
        {0.9, 0.9, 0.9},      -- light white (gray)
        {1.0, 0.95, 0.9},     -- exotic white (ivory)
        -- blue variants
        {0.0, 0.0, 1.0},      -- blue
        {0.6, 0.6, 1.0},      -- light blue
        {0.0, 0.2, 0.8},      -- exotic blue (deep)
        -- yellow variants
        {1.0, 1.0, 0.0},      -- yellow
        {1.0, 1.0, 0.6},      -- light yellow
        {0.8, 0.8, 0.0},      -- exotic yellow (mustard)
        -- magenta variants
        {1.0, 0.0, 1.0},      -- magenta
        {1.0, 0.6, 1.0},      -- light magenta
        {0.7, 0.0, 0.7},      -- exotic magenta (deep pink)
        -- cyan variants
        {0.0, 1.0, 1.0},      -- cyan
        {0.6, 1.0, 1.0},      -- light cyan
        {0.0, 0.7, 0.7},      -- exotic cyan (teal)
        -- orange variants
        {1.0, 0.5, 0.0},      -- orange
        {1.0, 0.75, 0.4},     -- light orange
        {0.8, 0.3, 0.0},      -- exotic orange (burnt)
        -- purple variants
        {0.5, 0.0, 1.0},      -- purple
        {0.8, 0.6, 1.0},      -- light purple
        {0.4, 0.0, 0.6},      -- exotic purple (violet)
        -- teal variants
        {0.0, 0.5, 0.5},      -- teal
        {0.4, 0.8, 0.8},      -- light teal
        {0.0, 0.4, 0.6},      -- exotic teal (deep sea)
        -- gold variants
        {1.0, 0.82, 0.0},     -- gold
        {1.0, 0.9, 0.5},      -- light gold
        {0.8, 0.65, 0.0},     -- exotic gold (bronze)
    }

    local COLOR_COUNT = 30

    local slider = CreateFrame("Slider", name, parent)
    slider:SetWidth(136)
    slider:SetHeight(24)
    slider:SetOrientation("HORIZONTAL")
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 }
    })

    slider:SetMinMaxValues(1, COLOR_COUNT)
    slider:SetValueStep(1)

    local valueText = DFUI.Typography.New(slider, nil, "OVERLAY", "GameFontNormal")
    valueText:SetPoint("LEFT", slider, "RIGHT", 1, -0)
    DFUI.tools.StyleText(valueText, "value")
    slider.valueText = valueText

    slider.moduleName = moduleName
    slider.configKey = key

    local colorSwatch = slider:CreateTexture(nil, "ARTWORK")
    slider.swatch=colorSwatch
    colorSwatch:SetWidth(20)
    colorSwatch:SetHeight(20)
    colorSwatch:SetPoint("LEFT", valueText, "RIGHT", 5, 0)
    colorSwatch:SetTexture("Interface\\ChatFrame\\ChatFrameColorSwatch")

    function slider:RefreshValue(rgb)
        local selected = 1
        rgb = rgb or BASIC_COLORS[1]
        for i = 1, COLOR_COUNT do
            local c = BASIC_COLORS[i]
            if c[1] == rgb[1] and c[2] == rgb[2] and c[3] == rgb[3] then
                selected = i
                break
            end
        end
        self.syncing = true
        self:SetValue(selected)
        self.syncing = nil
        DFUI.gui.SettingsSkin.UpdateSteps(self)
        colorSwatch:SetVertexColor(rgb[1], rgb[2], rgb[3])
        if self.dfChip then self.dfChip.fill:SetVertexColor(rgb[1],rgb[2],rgb[3]) end
        valueText:SetText(selected)
    end
    slider:RefreshValue(DFUI:GetTempDB(moduleName, key))
    slider:SetScript("OnValueChanged", function()
        if this.syncing then return end
        if locked(this) then
            this:RefreshValue(DFUI:GetTempDB(moduleName,key))
            return
        end
        DFUI.gui.SettingsSkin.UpdateSteps(this)
        local index = math.min(COLOR_COUNT, math.max(1, math.floor(this:GetValue() + .5)))
        local c = BASIC_COLORS[index]
        valueText:SetText(index)
        colorSwatch:SetVertexColor(c[1], c[2], c[3])
        if this.dfChip then this.dfChip.fill:SetVertexColor(unpack(c)) end
        DFUI.gui.Settings:Write(moduleName, key, {c[1], c[2], c[3]})
    end)
    sliderWheel(slider, 1)
    return slider
end

function DFUI.tools.CreateDropDown(parent, name, moduleName, key, items, noCall, h, w)
    local settings=DFUI.gui.Settings
    local record=moduleName=="Loot" and settings.entries[moduleName.."."..key]
    local value = DFUI.tools.FontChoice(record and settings:Values(record) or DFUI:GetTempDB(moduleName,key), key)
    local btn = choiceButton(parent, value, w, h)
    if DFUI.tools.FontNote(value, key) then
        btn:SetScript("OnEnter", function()
            GameTooltip:SetOwner(btn,"ANCHOR_RIGHT")
            GameTooltip:SetText(DFUI.tools.FontNote(DFUI:GetTempDB(moduleName,key), key))
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    if name then
        local label = DFUI.tools.CreateText(parent, "body", name)
        label:SetPoint("RIGHT", btn, "LEFT", -5, 0)
    end
    btn.dfSettingChoices=true
    btn.choiceLabel=function(v) return DFUI.gui.Settings:DisplayValue(moduleName,key,v) or v end
    function btn:RefreshChoice(v)
        self.selectedValue=DFUI.tools.FontChoice(v,key)
        local label=self.choiceLabel(self.selectedValue)
        if self.dfSteps and not self.dfWorkspace then
            DFUI.gui.SettingsSkin.ChoiceLabel(self,label)
        else self.text:SetText(label) end
        DFUI.gui.SettingsSkin.UpdateSteps(self)
    end
    btn:RefreshChoice(value)
    attachChoices(btn, DFUI.tools.FontChoices(items, key), function(choice)
        if DFUI.gui.Settings:GuardChoice(moduleName,key,choice) then return end
        btn:RefreshChoice(choice)
        if noCall then
            DFUI.gui.Settings:Write(moduleName, key, choice, true)
        else
            DFUI.gui.Settings:Write(moduleName, key, choice)
        end
    end)
    return btn
end

function DFUI.tools.CreateGrid(parent, rowSpacing, lineSpacing)
    local grid = {
        gridRows = {},
        yOffsets = {},
        ROW_SPACING = rowSpacing or 33,
        LINE_SPACING = lineSpacing or 20,
    }

    function grid:Init()
        local columnWidth = (parent:GetWidth() - 5*self.ROW_SPACING) / 6
        for i = 1, 6 do
            local frame = CreateFrame("Frame", nil, parent)
            local xPos = (i-1) * (columnWidth + self.ROW_SPACING)
            frame:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, 0)
            frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", xPos + columnWidth - parent:GetWidth(), 0)
            self.gridRows[i] = frame
            self.yOffsets[i] = -10
        end
    end

    function grid:AddElement(row, line, element)
        if line then
            element:SetParent(self.gridRows[row])
            local yPos = -10 - (line - 1) * self.LINE_SPACING
            if element.align == "LEFT" then
                element:SetPoint("TOPLEFT", self.gridRows[row], "TOPLEFT", 0, yPos)
            elseif element.align == "RIGHT" then
                element:SetPoint("TOPRIGHT", self.gridRows[row], "TOPRIGHT", 0, yPos)
            else
                element:SetPoint("TOP", self.gridRows[row], "TOP", 0, yPos)
            end
        else
            element:SetParent(self.gridRows[row])
            if element.align == "LEFT" then
                element:SetPoint("TOPLEFT", self.gridRows[row], "TOPLEFT", 0, self.yOffsets[row])
            elseif element.align == "RIGHT" then
                element:SetPoint("TOPRIGHT", self.gridRows[row], "TOPRIGHT", 0, self.yOffsets[row])
            else
                element:SetPoint("TOP", self.gridRows[row], "TOP", 0, self.yOffsets[row])
            end
            self.yOffsets[row] = self.yOffsets[row] - 30
        end
    end

    function grid:AddSpace(row, pixels)
        self.yOffsets[row] = self.yOffsets[row] - pixels
    end

    return grid
end

function DFUI.tools.CreateFontWarner(parent, size, text, colour, pulse, time)
    local fontString = parent:CreateFontString(nil, "OVERLAY")
    fontString:SetFont(DFUI.tools.GUIFont(), SS(size or Type.style.alert.size), "OUTLINE")
    DFUI.tools.TrackFont(fontString)

    colour = colour or Type.style.alert.color
    fontString:SetTextColor(colour[1], colour[2], colour[3])

    fontString:SetText(text)

    if pulse or time then
        local frame = CreateFrame("Frame")
        frame.elapsed = 0
        frame.totalTime = time or 0
        frame.direction = -1
        frame.alpha = 1

        frame:SetScript("OnUpdate", function()
            if not fontString:IsVisible() then
                this:SetScript("OnUpdate", nil)
                DFUI.activeScripts["GUI WarnerPulse"] = false
                return
            end

            this.elapsed = this.elapsed + arg1
            this.alpha = this.alpha + this.direction * arg1 * 2

            if this.alpha <= 0.3 then
                this.alpha = 0.3
                this.direction = 1
            elseif this.alpha >= 1 then
                this.alpha = 1
                this.direction = -1
            end

            fontString:SetAlpha(this.alpha)

            if this.totalTime > 0 and this.elapsed >= this.totalTime then
                fontString:Hide()
                this:SetScript("OnUpdate", nil)
                DFUI.activeScripts["GUI WarnerPulse"] = false
            end
        end)
        DFUI.activeScripts["GUI WarnerPulse"] = true
    end

    return fontString
end

DFUI.activeScripts["GUI WarnerPulse"] = false
