DFUI:NewDefaults("Menu", {
    enabled = { true },
})

DFUI:NewMod("Menu", 1, function()
    local skin, typeface = DFUI.gui.SettingsSkin, DFUI.Typography
    local menu = CreateFrame("Frame", nil, UIParent)
    menu:Hide()
    menu:SetWidth(204)
    menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    menu:SetFrameStrata("DIALOG")
    menu:SetToplevel(true)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)

    -- Leave the menu open if the editor or quick binding fails its readiness check.
    local function close()
        menu:Hide()
    end
    local function settings()
        close()
        if SlashCmdList["DFUI"] then SlashCmdList["DFUI"]() end
    end
    local function addons()
        close()
        if DFUI.addonFrame then DFUI.addonFrame:Show() end
    end
    local function bindings()
        close()
        KeyBindingFrame_LoadUI()
        ShowUIPanel(KeyBindingFrame)
    end
    local function macros()
        close()
        MacroFrame_LoadUI()
        ShowUIPanel(MacroFrame)
    end

    local groups = {
        {
            {"DFUI 设置", settings},
            {"编辑模式", function() DFUI.gui.Settings:Jump({action="editor"}) end},
            {"快捷绑定", function() DFUI.gui.Settings:Jump({action="binding"}) end},
            {"插件管理", addons},
        },
        {
            {"捐赠奖励", function() close() if ShopFrame_Toggle then ShopFrame_Toggle() end end},
        },
        {
            {"界面选项", function() close() ShowUIPanel(OptionsFrame) end},
            {"按键绑定", bindings},
            {"宏命令", macros},
        },
        {
            {"登出", function() close() Logout() end},
            {"退出游戏", function() close() Quit() end},
            {"继续游戏", close, true},
        },
    }

    local function divider(y)
        for _, side in ipairs({-1, 1}) do
            local line = menu:CreateTexture(nil, "OVERLAY")
            line:SetTexture("Interface\\Buttons\\WHITE8X8")
            line:SetWidth(73)
            line:SetHeight(1)
            line:SetPoint("CENTER", menu, "TOP", side * 43, -y)
            line:SetGradientAlpha("HORIZONTAL", .69, .57, .39, side < 0 and 0 or 1,
                .69, .57, .39, side < 0 and 1 or 0)
        end
        local diamond = menu:CreateTexture(nil, "OVERLAY")
        diamond:SetTexture(DFUI:GetInfoOrCons("tex").."gui\\settings\\thumb")
        diamond:SetVertexColor(1, .8, .46)
        diamond:SetWidth(7)
        diamond:SetHeight(7)
        diamond:SetPoint("CENTER", menu, "TOP", 0, -y)
    end

    -- The dropdown art has a 12px transparent margin on all sides (256 x 64).
    -- Trim all states alike so the visible edge also marks the click target.
    local function trim(t)
        t:SetTexCoord(12/256, 244/256, 12/64, 52/64)
    end
    local function highlightEdge(b, anchor, w, h)
        local edge = b:CreateTexture(nil, "HIGHLIGHT")
        edge:SetTexture("Interface\\Buttons\\WHITE8X8")
        edge:SetVertexColor(.98, .81, .4, .8)
        edge:SetWidth(w)
        edge:SetHeight(h)
        edge:SetPoint(anchor, b, anchor, 0, 0)
    end

    local function entry(spec, y)
        local b = T.CreateButton(menu, spec[1], 149, 25, true, typeface.gold)
        b:SetPoint("TOP", menu, "TOP", 0, -y)
        skin.Button(b, spec[3], true)
        if not spec[3] then
            trim(b.dfFace)
            local pressed = b:GetPushedTexture()
            trim(pressed)
            pressed:SetVertexColor(.68, .68, .68)
            trim(b.dfHighlight)
            b.dfHighlight:SetVertexColor(1, .72, .29)
            b.dfHighlight:SetAlpha(.65)
        end
        for _, side in ipairs({"TOP", "BOTTOM"}) do
            highlightEdge(b, side, b:GetWidth()-6, 1)
        end
        for _, side in ipairs({"LEFT", "RIGHT"}) do
            highlightEdge(b, side, 1, b:GetHeight()-6)
        end
        local function release()
            b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
            b.dfHighlight:SetAlpha(spec[3] and 1 or .65)
        end
        local function normal()
            b.text:SetTextColor(unpack(typeface.gold))
            release()
        end
        b:SetScript("OnEnter", function() b.text:SetTextColor(1, .94, .72) end)
        b:SetScript("OnLeave", normal)
        HookScript(b, "OnMouseDown", function()
            b.text:SetPoint("CENTER", b, "CENTER", 1, -1)
            b.dfHighlight:SetAlpha(.15)
        end)
        HookScript(b, "OnMouseUp", release)
        HookScript(b, "OnHide", normal)
        b:SetScript("OnClick", spec[2])
        return b
    end

    local title = T.CreatePanelTitle(menu, "游戏菜单", 11)
    local dismiss = T.CreateButton(menu, "", 18, 19, true)
    skin.WindowButton(dismiss, "exit")
    dismiss:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -3, -2)
    dismiss:SetScript("OnClick", close)

    local buttons, y = {}, 43
    for i, group in ipairs(groups) do
        if i > 1 then
            divider(y + 10)
            y = y + 20
        end
        for j, spec in ipairs(group) do
            if j > 1 then y = y + 4 end
            local b = entry(spec, y)
            table.insert(buttons, b)
            y = y + b:GetHeight()
        end
    end
    menu:SetHeight(y + 22)
    skin.Background(menu, menu)
    skin.Window(menu, menu, menu, nil, menu:GetHeight() - 42)

    menu:SetScript("OnShow", function()
        local font = T.GUIFont()
        local size = math.min(18, math.max(11, T.ScaledSize(typeface.dense)))
        title:SetFont(font, math.min(16, math.max(12, T.ScaledSize(typeface.body))), "")
        for _, b in ipairs(buttons) do
            b.text:SetFont(font, typeface.Fit(b.text:GetText(), b:GetWidth()-12, font, size, "", 11), "")
        end
        UpdateMicroButtons()
        PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN or "igMainMenuOpen")
    end)
    menu:SetScript("OnHide", function()
        UpdateMicroButtons()
        PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_CLOSE or "igMainMenuClose")
    end)

    DFUI.menuframe = menu
    KillFrame(GameMenuFrame)
    -- 通过取消按钮关闭选项窗口，未保存的改动随之还原。
    local function cancelOptions()
        if type(OptionsFrame) ~= "table" or not OptionsFrame:IsVisible() then return end
        OptionsFrameCancel:Click()
        return true
    end
    -- clicked 由微型菜单按钮传入，此时直接开关菜单。按 ESC 时按原生顺序逐级处理。
    _G.ToggleGameMenu = function(clicked)
        if clicked then
            cancelOptions()
            if menu:IsVisible() then close() return end
            CloseMenus()
            CloseAllWindows()
            menu:Show()
            return
        end
        if StaticPopup_EscapePressed() then return end
        if cancelOptions() then return end
        if menu:IsVisible() then close() return end
        if CloseMenus() then return end
        if SpellStopCasting and SpellStopCasting() then return end
        if SpellStopTargeting and SpellStopTargeting() then return end
        if CloseAllWindows() then return end
        if UnitExists("target") then ClearTarget() else menu:Show() end
    end

    local origShowUIPanel = ShowUIPanel
    _G.ShowUIPanel = function(frame, force)
        if frame ~= GameMenuFrame then return origShowUIPanel(frame, force) end
    end
end)
