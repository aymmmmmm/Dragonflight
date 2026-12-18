setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

DFUI:NewDefaults("Macros", {
    enabled = {true},
})

DFUI:NewMod("Macros", 5, function()
    local skinned = false

    -- 通用纹理隐藏：保留图标/头像/高亮
    local function HideBlizzardTextures(frame)
        if not frame then return end
        local regions = {frame:GetRegions()}
        for i = 1, table.getn(regions) do
            local region = regions[i]
            if region:GetObjectType() == "Texture" then
                local name = region:GetName()
                local texture = region:GetTexture()
                local skip = false
                if name then
                    if string.find(name, "Icon") or string.find(name, "Portrait") or string.find(name, "Check") or string.find(name, "Highlight") then
                        skip = true
                    end
                end
                if texture and (string.find(texture, "Icon") or string.find(texture, "Portrait") or string.find(texture, "StatusBar")) then
                    skip = true
                end
                if not skip then
                    region:Hide()
                end
            end
        end
    end

    -- SuperMacro can save an icon index where the Turtle client expects a filename.
    -- Resolve against the native icon list, not the spellbook-augmented popup list.
    local missingIcon = "Interface\\Icons\\INV_Misc_QuestionMark"
    local function resolveIcon(texture)
        if not texture or texture=="" then return missingIcon end
        local key = string.lower(tostring(texture))
        key = string.gsub(key, "^interface[\\/]icons[\\/]", "")
        key = string.gsub(key, "%.blp$", "")
        if string.find(key, "^%d+$") then
            local index = tonumber(key)
            if not GetMacroIconInfo or not GetNumMacroIcons or index<1 or index>GetNumMacroIcons() then
                return missingIcon
            end
            texture = GetMacroIconInfo(index)
        end
        if type(texture)~="string" or texture=="" then return missingIcon end
        if not string.find(texture, "[\\/]") then return "Interface\\Icons\\"..texture end
        return texture
    end

    local function showIcon(icon, path)
        -- On a failed texture load the normal texture can still be the previous macro.
        if icon:GetTexture()~=path and not DFUI.TrySetTexture(icon,path) then
            icon:SetTexture(nil)
            path = missingIcon
            icon:SetTexture(path)
        end
        icon:Show()
        return path
    end

    -- Blizzard_MacroUI owns the normal texture, selection, drag and click
    -- scripts. Keep the disabled slot below it and the rim above it.
    local function skinSlot(button)
        if not button or button.dfMacroRim then return end
        local icon = getglobal(button:GetName().."Icon")
        if not icon then return end
        for _, part in ipairs({button:GetRegions()}) do
            if part:GetObjectType()=="Texture" and part~=icon then
                local path = part:GetTexture()
                if type(path)=="string" and string.find(string.lower(path),"ui-emptyslot",1,true) then
                    part:Hide()
                end
            end
        end
        local empty = button:CreateTexture(nil, "BACKGROUND")
        empty:SetAllPoints(button)
        empty:SetTexture(TEX.."bags\\empty.tga")
        icon:ClearAllPoints()
        icon:SetAllPoints(button)
        icon:SetDrawLayer("ARTWORK")
        DFUI.ItemArt.Icon(icon)
        local rim = button:CreateTexture(nil, "OVERLAY")
        rim:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
        rim:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
        DFUI.ItemArt.Border(rim)
        button.dfMacroRim = rim
        local highlight = button:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints(rim)
        highlight:SetTexture(TEX.."actionbars\\uiactionbariconframehighlight.tga")
        highlight:SetBlendMode("ADD")
        button:SetHighlightTexture(highlight)
    end

    local function skinChoices()
        -- Patch 9 creates the buttons during the first native popup update.
        for i=1,NUM_MACRO_ICONS_SHOWN or 20 do
            skinSlot(getglobal("MacroPopupButton"..i))
        end
    end

    local SkinMacroPopupFrame

    local function SkinMacroFrame()
        if skinned or not MacroFrame then return end
        skinned = true

        HideBlizzardTextures(MacroFrame)

        if MacroFrameCloseButton then MacroFrameCloseButton:Hide() end
        -- 隐藏原生 Tab，下面用 DFUI 风格 Tab 替代（原生 Tab 显示出来会有不可见 hit area 压住整个面板交互）
        if MacroFrameTab then MacroFrameTab:Hide() end
        if MacroFrameTab1 then MacroFrameTab1:Hide() end
        if MacroFrameTab2 then MacroFrameTab2:Hide() end

        local customBg = DFUI.CreatePaperDollFrame("DFUI_MacroBg", MacroFrame, 384, 512, 2, -1)
        customBg:SetPoint("TOPLEFT", MacroFrame, "TOPLEFT", 12, -12)
        -- 底边避开原生框体的留白，保留新建、编辑、删除和退出按钮。
        customBg:SetPoint("BOTTOMRIGHT", MacroFrame, "BOTTOMRIGHT", -32, 75)
        customBg.Bg:SetDrawLayer("BACKGROUND", -5)

        -- 原生宏标题没有控件名，用客户端本地化文本识别。
        for _, region in ipairs({MacroFrame:GetRegions()}) do
            if CREATE_MACROS and region:GetObjectType() == "FontString" and region:GetText() == CREATE_MACROS then
                DFUI.StylePanelTitle(customBg, region)
                break
            end
        end

        if MacroFramePortrait then
            MacroFramePortrait:Hide()
        end

        local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(MacroFrame) end)
        closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
        closeButton:SetWidth(20)
        closeButton:SetHeight(20)
        closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

        local limit = MAX_MACROS or 18
        local count = customBg:CreateFontString(nil, "OVERLAY")
        count:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", -14, -38)
        count:SetFont(DFUI.Typography.face, DFUI.Typography.body, "")
        count:SetTextColor(unpack(DFUI.Typography.gold))
        DFUI.Typography.Shadow(count)
        for i=1,limit do
            local button = getglobal("MacroButton"..i)
            if button then
                skinSlot(button)
                local col, row = math.mod(i-1,6), math.floor((i-1)/6)
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", MacroFrame, "TOPLEFT", 42+49*col, -76-51*row)
                local name = getglobal("MacroButton"..i.."Name")
                if name then
                    name:ClearAllPoints()
                    name:SetPoint("TOP", button, "BOTTOM", 0, -1)
                    name:SetWidth(47)
                    name:SetHeight(13)
                    name:SetFont(DFUI.Typography.face, 11, "")
                    DFUI.Typography.Shadow(name)
                end
            end
        end
        skinSlot(MacroFrameSelectedMacroButton)
        -- Keep the native anchor, but don't paint a second empty slot under the detail icon.
        if MacroFrameSelectedMacroBackground then MacroFrameSelectedMacroBackground:SetAlpha(0) end

        customBg.tabStyle = "top"
        local function syncTabs()
            local index = MacroFrame.macroBase==0 and 1 or 2
            local editing = MacroPopupFrame and MacroPopupFrame:IsShown()
            for i, tab in ipairs(customBg.Tabs) do
                if editing then tab:Disable() else tab:Enable() end
                tab:SetSelected(i==index)
                if i==index then customBg.selectedTab=tab end
            end
        end
        local function switch(tab)
            if tab and not (MacroPopupFrame and MacroPopupFrame:IsShown()) then tab:Click() end
            syncTabs()
        end
        local personal = UnitName("player")
        local personalTitle = "个人宏"
        if personal then
            personalTitle = CHARACTER_SPECIFIC_MACROS and string.format(CHARACTER_SPECIFIC_MACROS,personal) or (personal.."的宏")
        end
        customBg:AddTab(GENERAL_MACROS or "通用宏", function() switch(MacroFrameTab1) end, 76)
        customBg:AddTab(personalTitle, function() switch(MacroFrameTab2) end, 126)

        local function refresh()
            local account, personal = GetNumMacros()
            local base = MacroFrame.macroBase or 0
            local used = base==0 and account or personal
            count:SetText(used.." / "..limit)
            for i=1,limit do
                local icon = getglobal("MacroButton"..i.."Icon")
                if icon then
                    if i<=used then
                        local name, texture = GetMacroInfo(base+i)
                        local label = getglobal("MacroButton"..i.."Name")
                        if label and name then
                            label:SetText(DFUI.TruncateToWidth(name, label:GetWidth(), label))
                        end
                        texture = showIcon(icon, resolveIcon(texture))
                        if MacroFrame.selectedMacro==base+i and MacroFrameSelectedMacroButtonIcon then
                            showIcon(MacroFrameSelectedMacroButtonIcon, texture)
                            if MacroPopupFrame then
                                MacroPopupFrame.selectedIconTexture = string.gsub(string.upper(texture), "^INTERFACE[\\/]ICONS[\\/]", "")
                            end
                        end
                    else
                        icon:Hide()
                    end
                end
            end
            syncTabs()
        end
        hooksecurefunc("MacroFrame_Update", refresh, true)

        -- Keep the editor and its controls above the inset.
        local boostLvl = MacroFrame:GetFrameLevel() + 5
        local boostList = {
            MacroNewButton, MacroEditButton, MacroDeleteButton, MacroExitButton,
            MacroFrameText, MacroFrameScrollFrame, MacroFrameScrollFrameScrollBar,
        }
        for i = 1, table.getn(boostList) do
            local btn = boostList[i]
            if btn and btn.SetFrameLevel then btn:SetFrameLevel(boostLvl) end
        end

        DFUI.SkinActionButtons(MacroNewButton, MacroEditButton, MacroDeleteButton, MacroExitButton)
        if MacroFrameTextBackground then
            MacroFrameTextBackground:SetBackdrop(nil)
            -- Keep the inset above the stone panel and below the text and its counter.
            local inset = DFUI.CreateRetailInset(MacroFrameTextBackground, {anchors={2,-2,-2,2},levelOffset=0})
            local counter = MacroFrameCharLimitText and MacroFrameCharLimitText:GetParent()
            if counter and counter~=MacroFrame then counter:SetFrameLevel(boostLvl) end
            inset:Show()
        end
        DFUI.AttachMinimalScrolls(MacroFrame, {
            {sf="MacroFrameScrollFrame", sb="MacroFrameScrollFrameScrollBar", xOffset=0},
        })
        CenterFrame(MacroFrame)
        HookScript(MacroFrame, "OnShow", function()
            customBg:Show()
            syncTabs()
        end)
        if MacroFrame:IsShown() then refresh() end
        if MacroPopupFrame then
            HookScript(MacroPopupFrame, "OnShow", syncTabs)
            HookScript(MacroPopupFrame, "OnHide", syncTabs)
        end

        SkinMacroPopupFrame()
    end

    local popupSkinned = false
    SkinMacroPopupFrame = function()
        if popupSkinned or not MacroPopupFrame then return end
        popupSkinned = true

        HideBlizzardTextures(MacroPopupFrame)
        DFUI.SkinActionButtons(MacroPopupOkayButton, MacroPopupCancelButton)
        if MacroPopupFrameCloseButton then MacroPopupFrameCloseButton:Hide() end
        if MacroPopupFramePortrait then MacroPopupFramePortrait:Hide() end

        -- 顶边向上扩展，给标题留出独立空间，原生名字提示仍位于 y=-21。
        local popupBg = DFUI.CreatePaperDollFrame("DFUI_MacroPopupBg", MacroPopupFrame, 290, 340, 2, -1)
        popupBg:SetPoint("TOPLEFT", MacroPopupFrame, "TOPLEFT", 12, 5)
        -- The client anchors Search, OK and Cancel 13px above the bottom.
        popupBg:SetPoint("BOTTOMRIGHT", MacroPopupFrame, "BOTTOMRIGHT", -6, 5)
        popupBg.Bg:SetDrawLayer("BACKGROUND", -5)
        local title = popupBg:CreateFontString(nil, "OVERLAY")
        DFUI.StylePanelTitle(popupBg, title)
        if MacroPopupFrameSearchBox then
            -- The default 108px box touches the OK button at x=128.
            MacroPopupFrameSearchBox:SetWidth(100)
        end

        -- 红色关闭按钮
        local closeBtn = DFUI.CreateRedButton(popupBg, "close", function()
            MacroPopupCancelButton:Click()
        end)
        closeBtn:SetPoint("TOPRIGHT", popupBg, "TOPRIGHT", 0, -1)
        closeBtn:SetWidth(20)
        closeBtn:SetHeight(20)
        closeBtn:SetFrameLevel(popupBg:GetFrameLevel() + 3)

        local function showPicker()
            local new = MacroPopupFrame.mode=="new"
            title:SetText(GetLocale()=="zhCN" and (new and "创建宏" or "编辑宏")
                or (new and "Create Macro" or "Edit Macro"))
            skinChoices()
            popupBg:Show()
        end

        local boostLvl = MacroPopupFrame:GetFrameLevel() + 5
        local boostList = {
            MacroPopupOkayButton, MacroPopupCancelButton,
            MacroPopupEditBox, MacroPopupScrollFrame, MacroPopupScrollFrameScrollBar, MacroPopupFrameSearchBox,
        }
        for i = 1, table.getn(boostList) do
            local w = boostList[i]
            if w and w.SetFrameLevel then w:SetFrameLevel(boostLvl) end
        end

        HookScript(MacroPopupFrame, "OnShow", showPicker)
        HookScript(MacroPopupFrame, "OnHide", function() popupBg:Hide() end)
        if MacroPopupFrame:IsShown() then showPicker() else popupBg:Hide() end
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent", function()
        if arg1 == "Blizzard_MacroUI" then
            SkinMacroFrame()
        end
    end)

    if MacroFrame then
        SkinMacroFrame()
    end

    local callbacks = {}
    DFUI:NewCallbacks("Macros", callbacks)
end)
