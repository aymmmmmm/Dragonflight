DFUI:NewDefaults("Menu", {
    enabled = { true },
})

DFUI:NewMod("Menu", 1, function()
    local Setup = {
        menuframe = nil,
        w = 200,
        h = 360,
        gap = 0,
        space = 15,
        btnw = 120,
        btnh = 30,
    }

    function Setup:KillBlizz()
        KillFrame(GameMenuFrame)

        _G.ToggleGameMenu = function()
            if StaticPopup_EscapePressed() then
                return
            elseif Setup.menuframe:IsVisible() then
                Setup.menuframe:Hide()
            else
                local closedMenus = CloseMenus()
                local closedWindows = CloseAllWindows()
                if not (closedMenus or closedWindows) then
                    if UnitExists("target") then
                        ClearTarget()
                    else
                        Setup.menuframe:Show()
                    end
                end
            end
        end

        local origShowUIPanel = ShowUIPanel
        _G.ShowUIPanel = function(frame, force)
            if frame == GameMenuFrame then
                return
            end
            return origShowUIPanel(frame, force)
        end

    end

    function Setup:MenuFrame()
        if not self.menuframe then
            self.menuframe = T.CreateDFUIFrame(nil, self.w, self.h)
            self.menuframe:SetPoint("CENTER", 0,0)
            self.menuframe:EnableMouse(true)
            self.menuframe:Hide()

          self.menuframe:SetScript("OnShow", function()
    UpdateMicroButtons()

    if SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPEN)
    else
        PlaySound("igMainMenuOpen")
    end
end)

self.menuframe:SetScript("OnHide", function()
    UpdateMicroButtons()

    if SOUNDKIT and SOUNDKIT.IG_MAINMENU_CLOSE then
        PlaySound(SOUNDKIT.IG_MAINMENU_CLOSE)
    else
        PlaySound("igMainMenuClose")
    end
end)


            local drBtn = DFUI.tools.CreateButton(self.menuframe, "|cFFFFD100DFUI|r", self.btnw, self.btnh)
            drBtn:SetPoint("TOP", self.menuframe, "TOP", 0, -self.space)
            drBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                if _G.SlashCmdList["DFUI"] then _G.SlashCmdList["DFUI"]() end

            end)

            local addonsBtn = DFUI.tools.CreateButton(self.menuframe, "插件管理", self.btnw, self.btnh)
            addonsBtn:SetPoint("TOP", drBtn, "BOTTOM", 0, -self.gap)
            addonsBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                if DFUI.addonFrame then
                    DFUI.addonFrame:Show()
                end
            end)

            local donationBtn = DFUI.tools.CreateButton(self.menuframe, "|cFFFFD100捐赠奖励", self.btnw, self.btnh)
            donationBtn:SetPoint("TOP", addonsBtn, "BOTTOM", 0, -self.space)
            donationBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                 ShopFrame_Toggle()
            end)

            local optionsBtn = DFUI.tools.CreateButton(self.menuframe, "界面选项", self.btnw, self.btnh)
            optionsBtn:SetPoint("TOP", donationBtn, "BOTTOM", 0, -self.space)
            optionsBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                ShowUIPanel(OptionsFrame)
            end)

            local keyBtn = DFUI.tools.CreateButton(self.menuframe, "按键绑定", self.btnw, self.btnh)
            keyBtn:SetPoint("TOP", optionsBtn, "BOTTOM", 0, -self.space)
            keyBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                KeyBindingFrame_LoadUI()
                ShowUIPanel(KeyBindingFrame)
            end)

            local macroBtn = DFUI.tools.CreateButton(self.menuframe, "宏命令", self.btnw, self.btnh)
            macroBtn:SetPoint("TOP", keyBtn, "BOTTOM", 0, -self.gap)
            macroBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                MacroFrame_LoadUI()
                ShowUIPanel(MacroFrame)
            end)

            local logBtn = DFUI.tools.CreateButton(self.menuframe, "登出", self.btnw, self.btnh)
            logBtn:SetPoint("TOP", macroBtn, "BOTTOM", 0, -self.space)
            logBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                Logout()
            end)

            local exitBtn = DFUI.tools.CreateButton(self.menuframe, "退出游戏", self.btnw, self.btnh)
            exitBtn:SetPoint("TOP", logBtn, "BOTTOM", 0, -self.gap)
            exitBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
                Quit()
            end)

            local resumeBtn = DFUI.tools.CreateButton(self.menuframe, "继续游戏", self.btnw, self.btnh)
            resumeBtn:SetPoint("TOP", exitBtn, "BOTTOM", 0, -self.gap)
            resumeBtn:SetScript("OnClick", function()
                self.menuframe:Hide()
            end)
        end
    end

    function Setup:Run()
        self:KillBlizz()
        self:MenuFrame()
    end

    Setup:Run()

    -- expose
    DFUI.menuframe = Setup.menuframe
end)
