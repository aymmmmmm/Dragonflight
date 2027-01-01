-- 动作条和法术书按同一组原生按钮解析绑定。
DFUI.ActionBindingCommands = {
    ["ActionButton"] = "ACTIONBUTTON",
    ["MultiBarBottomLeftButton"] = "MULTIACTIONBAR1BUTTON",
    ["MultiBarBottomRightButton"] = "MULTIACTIONBAR2BUTTON",
    ["MultiBarRightButton"] = "MULTIACTIONBAR3BUTTON",
    ["MultiBarLeftButton"] = "MULTIACTIONBAR4BUTTON",
    ["BonusActionButton"] = "ACTIONBUTTON",
    ["ShapeshiftButton"] = "SHAPESHIFTBUTTON",
    ["PetActionButton"] = "BONUSACTIONBUTTON"
}

-- UiTextureAtlas 1979. The 46x45 frame starts at the 45x45 button's top left.
local frameArt={
    path=DFUI:GetInfoOrCons("tex").."actionbars\\frame-101.tga",
    normal={1/128,47/128,1/128,46/128},
    down={49/128,95/128,1/128,46/128},
    hover={1/128,47/128,48/128,93/128}
}
DFUI.ActionButtonArt=frameArt

DFUI.BarLayouts = {
    [1] = {rows = 1, cols = 12},
    [2] = {rows = 2, cols = 6},
    [3] = {rows = 3, cols = 4},
    [4] = {rows = 4, cols = 3},
    [5] = {rows = 6, cols = 2},
    [6] = {rows = 12, cols = 1}
}

DFUI:NewDefaults("Bars", {
    enabled = {true},
    movable = {true},
    barsDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", "对全部动作条、姿态条、宠物条和狮鹫装饰生效。", nil},
    barsColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改动作条颜色", "对全部动作条、姿态条、宠物条和狮鹫装饰生效。", nil},
    mainBarBG = {true, "checkbox", nil, nil, "主动作条", 3, "显示或隐藏主动作条背景", "关闭后，格子的底图和边框仍会显示。", nil},
    mainBarScale = {1, "slider", {0.5, 2, 0.1}, nil, "主动作条", 4, "调整主动作条的缩放", nil, nil},
    mainBarSpacing = {6, "slider", {0, 20, 1}, nil, "主动作条", 5, "调整主动作条按钮间距", nil, nil},
    mainBarAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "主动作条", 6, "调整主动作条的透明度", nil, nil},
    mainBarGrid = {1, "slider", {1, 6, 1}, nil, "主动作条", 7, "更改主动作条的网格布局", nil, nil},
    highlightColor = {{1, 0.82, 0}, "colour", nil, nil, "主动作条", 8, "更改动作按钮高亮颜色", "对全部动作条、姿态条和宠物条生效。", nil},
    multiBarOneShow = {false, "checkbox", nil, nil, "多功能条 1", 9, "显示或隐藏左下动作条", "在 HUD 中可单独设置此动作条的空按钮和战斗显隐。", nil},
    multiBarOneScale = {1, "slider", {0.2, 2, 0.1}, "multiBarOneShow", "多功能条 1", 10, "调整左下动作条的缩放", nil, nil},
    multiBarOneSpacing = {6, "slider", {0, 20, 1}, "multiBarOneShow", "多功能条 1", 11, "调整左下动作条按钮间距", nil, nil},
    multiBarOneAlpha = {1, "slider", {0.1, 1, 0.1}, "multiBarOneShow", "多功能条 1", 12, "调整左下动作条的透明度", nil, nil},
    multiBarOneGrid = {1, "slider", {1, 6, 1}, "multiBarOneShow", "多功能条 1", 13, "更改左下动作条的网格布局", nil, nil},
    multiBarTwoShow = {false, "checkbox", nil, nil, "多功能条 2", 14, "显示或隐藏右下动作条", "在 HUD 中可单独设置此动作条的空按钮和战斗显隐。", nil},
    multiBarTwoScale = {1, "slider", {0.2, 2, 0.1}, "multiBarTwoShow", "多功能条 2", 15, "调整右下动作条的缩放", nil, nil},
    multiBarTwoSpacing = {6, "slider", {0, 20, 1}, "multiBarTwoShow", "多功能条 2", 16, "调整右下动作条按钮间距", nil, nil},
    multiBarTwoAlpha = {1, "slider", {0.1, 1, 0.1}, "multiBarTwoShow", "多功能条 2", 17, "调整右下动作条的透明度", nil, nil},
    multiBarTwoGrid = {1, "slider", {1, 6, 1}, "multiBarTwoShow", "多功能条 2", 18, "更改右下动作条的网格布局", nil, nil},
    multiBarThreeShow = {false, "checkbox", nil, nil, "多功能条 3", 19, "显示或隐藏左侧动作条", "默认排在右侧动作条左边。在 HUD 中可单独设置此动作条的空按钮和战斗显隐。", nil},
    multiBarThreeScale = {0.8, "slider", {0.2, 2, 0.1}, "multiBarThreeShow", "多功能条 3", 20, "调整左侧动作条的缩放", nil, nil},
    multiBarThreeSpacing = {6, "slider", {0, 20, 1}, "multiBarThreeShow", "多功能条 3", 21, "调整左侧动作条按钮间距", nil, nil},
    multiBarThreeAlpha = {1, "slider", {0.1, 1, 0.1}, "multiBarThreeShow", "多功能条 3", 22, "调整左侧动作条的透明度", nil, nil},
    multiBarThreeGrid = {6, "slider", {1, 6, 1}, "multiBarThreeShow", "多功能条 3", 23, "更改左侧动作条的网格布局", nil, nil},
    multiBarFourShow = {true, "checkbox", nil, nil, "多功能条 4", 24, "显示或隐藏右侧动作条", "在 HUD 中可单独设置此动作条的空按钮和战斗显隐。", nil},
    multiBarFourScale = {0.8, "slider", {0.2, 2, 0.1}, "multiBarFourShow", "多功能条 4", 25, "调整右侧动作条的缩放", nil, nil},
    multiBarFourSpacing = {6, "slider", {0, 20, 1}, "multiBarFourShow", "多功能条 4", 26, "调整右侧动作条按钮间距", nil, nil},
    multiBarFourAlpha = {1, "slider", {0.1, 1, 0.1}, "multiBarFourShow", "多功能条 4", 27, "调整右侧动作条的透明度", nil, nil},
    multiBarFourGrid = {6, "slider", {1, 6, 1}, "multiBarFourShow", "多功能条 4", 28, "更改右侧动作条的网格布局", nil, nil},
    showGryphoon = {true, "checkbox", nil, nil, "主动作条装饰", 29, "显示或隐藏狮鹫/双足飞龙装饰", nil, nil},
    altGryphoon = {false, "checkbox", nil, "showGryphoon", "主动作条装饰", 30, "使用备选狮鹫/双足飞龙材质", nil, nil},
    flipGryphoon = {false, "checkbox", nil, "showGryphoon", "主动作条装饰", 31, "翻转狮鹫/双足飞龙材质", nil, nil},
    gryphoonScale = {1, "slider", {0.2, 2, 0.1}, "showGryphoon", "主动作条装饰", 32, "调整狮鹫/双足飞龙装饰的大小", nil, nil},
    gryphoonX = {-48, "slider", {-200, 200, 1}, "showGryphoon", "主动作条装饰", 33, "调整狮鹫/双足飞龙装饰的水平位置", "左右两侧对称移动，数值越大离动作条越远。", nil},
    gryphoonY = {10, "slider", {-200, 200, 1}, "showGryphoon", "主动作条装饰", 34, "调整狮鹫/双足飞龙装饰的垂直位置", nil, nil},
    gryphoonAlpha = {1, "slider", {0.1, 1, 0.1}, "showGryphoon", "主动作条装饰", 35, "调整狮鹫/双足飞龙装饰的透明度", nil, nil},
    pagingShow = {true, "checkbox", nil, nil, "主动作条翻页", 36, "显示或隐藏动作条翻页按钮", nil, nil},
    pagingSwap = {true, "checkbox", nil, "pagingShow", "主动作条翻页", 37, "交换翻页按钮的锚点", "不勾选时放在右侧。", nil},
    pagingX = {15, "slider", {0, 150, 1}, "pagingShow", "主动作条翻页", 38, "调整翻页按钮的水平位置", "数值越大，离主动作条越远。", nil},
    pagingScale = {0.9, "slider", {0.7, 1.8, 0.1}, "pagingShow", "主动作条翻页", 39, "调整翻页按钮的缩放", nil, nil},
    hotkeyFont = {"BigNoodleTitling", "dropdown", DFUI.tools.FontOptions(), nil, "文字设置", 40, "更改快捷键和宏的字体", nil, nil},
    hotkeyColour = {{1, 0.82, 0}, "colour", nil, "hotkeyShow", "文字设置", 41, "更改动作按钮上快捷键文字的颜色", nil, nil},
    hotkeyShow = {true, "checkbox", nil, nil, "文字设置", 42, "显示或隐藏动作按钮上的快捷键文字", nil, nil},
    hotkeyScale = {1.4, "slider", {0.5, 2, 0.1}, "hotkeyShow", "文字设置", 43, "调整动作按钮上快捷键文字的大小", nil, nil},
    hotkeyX = {0, "slider", {-50, 50, 1}, "hotkeyShow", "文字设置", 44, "调整快捷键文字的水平位置", nil, nil},
    hotkeyY = {-2, "slider", {-50, 50, 1}, "hotkeyShow", "文字设置", 45, "调整快捷键文字的垂直位置", nil, nil},
    macroColour = {{1, 1, 1}, "colour", nil, "macroShow", "文字设置", 46, "更改动作按钮上宏文字的颜色", nil, nil},
    macroShow = {true, "checkbox", nil, nil, "文字设置", 47, "显示或隐藏动作按钮上的宏文字", nil, nil},
    macroScale = {1.3, "slider", {0.5, 2, 0.1}, "macroShow", "文字设置", 48, "调整动作按钮上宏文字的大小", nil, nil},
    macroX = {0, "slider", {-50, 50, 1}, "macroShow", "文字设置", 49, "调整宏文字的水平位置", nil, nil},
    macroY = {2, "slider", {-50, 50, 1}, "macroShow", "文字设置", 50, "调整宏文字的垂直位置", nil, nil},
    petbarScale = {0.8, "slider", {0.2, 2, 0.1}, nil, "宠物条", 51, "调整宠物动作条的缩放", nil, nil},
    petbarSpacing = {6, "slider", {0, 20, 1}, nil, "宠物条", 52, "调整宠物动作条按钮间距", nil, nil},
    petbarAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "宠物条", 53, "调整宠物动作条的透明度", nil, nil},
    shapeshiftScale = {0.8, "slider", {0.2, 2, 0.1}, nil, "变形条", 54, "调整变形条的缩放", nil, nil},
    shapeshiftSpacing = {6, "slider", {0, 20, 1}, nil, "变形条", 55, "调整变形按钮间距", nil, nil},
    shapeshiftAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "变形条", 56, "调整变形条的透明度", nil, nil},
})

-- The artwork is a mirrored pair anchored to the live button grid. HUD
-- drafts and the regular settings callbacks share the same geometry.
function DFUI:LayoutGryphons(scale,x,y,alpha)
    local left,right=DFUI_LeftGryphon,DFUI_RightGryphon
    if not left or not right or not self.actionBarFrame then return end
    local size=180*scale
    left:SetWidth(size) left:SetHeight(size)
    right:SetWidth(size) right:SetHeight(size)
    left:ClearAllPoints()
    right:ClearAllPoints()
    left:SetPoint("RIGHT",self.actionBarFrame,"LEFT",-x,y)
    right:SetPoint("LEFT",self.actionBarFrame,"RIGHT",x,y)
    left:SetAlpha(alpha) right:SetAlpha(alpha)
end

DFUI:NewMod("Bars", 1, function()
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        f:UnregisterEvent("PLAYER_ENTERING_WORLD")

        local Setup = {
            texpath = DFUI:GetInfoOrCons("tex").."actionbars\\",
            fontpath = DFUI:GetInfoOrCons("font"),

            mainBar = nil,
            actionBarFrame = nil,
            newPetBar = nil,
            newShapeshiftBar = nil,
            pagingContainer = nil,
            actionBarBGleft = nil,
            actionBarBGright = nil,
            gryphonContainer = nil,
            leftGryphon = nil,
            rightGryphon = nil,

            buttonTypes = {
                "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
                "MultiBarRightButton", "MultiBarLeftButton", "BonusActionButton",
                "ShapeshiftButton", "PetActionButton"
            },

            layouts = DFUI.BarLayouts,
            hightlightColor = {1, 0.82, 0}
        }

        -- ✅ PATCH: Immersion compat helper (não força alpha quando Immersion estiver ativo)
        local _IsAddOnLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
        local function DFUI_IsImmersionLoaded()
            return _IsAddOnLoaded and _IsAddOnLoaded("Immersion")
        end

        function Setup:HideBlizzard()
            HideFrameTextures(MainMenuBar)
            HideFrameTextures(MainMenuBarArtFrame)
            HideFrameTextures(PetActionBarFrame)

            MainMenuBar:EnableMouse(false)
            MainMenuBarArtFrame:EnableMouse(false)
            PetActionBarFrame:EnableMouse(false)

            KillFrame(_G.ExhaustionTick)
            -- 原生声望条刷新时会再次 Show 满级条，替换 Show 使其保持隐藏。
            if MainMenuBarMaxLevelBar then
                KillFrame(MainMenuBarMaxLevelBar)
                MainMenuBarMaxLevelBar.Show = function() end
            end

            SlidingActionBarTexture0:SetTexture(nil)
            SlidingActionBarTexture1:SetTexture(nil)

            BonusActionBarTexture0:Hide()
            BonusActionBarTexture1:Hide()

            ShapeshiftBarLeft:Hide()
            ShapeshiftBarMiddle:Hide()
            ShapeshiftBarRight:Hide()
            ShapeshiftBarLeft:SetAlpha(0)
            ShapeshiftBarMiddle:SetAlpha(0)
            ShapeshiftBarRight:SetAlpha(0)

            for i = 1, 10 do
                local button = _G["ShapeshiftButton"..i]
                if button then
                    local name = button:GetName()
                    local background = _G[name.."Background"]
                    local normalTexture = _G[name.."NormalTexture"]
                    if background then background:Hide() end
                    if normalTexture then normalTexture:Hide() end
                end
            end
        end

        function Setup:MainBarFrames()
            UIPARENT_MANAGED_FRAME_POSITIONS["MultiBarBottomLeft"] = nil

            self.mainBar = CreateFrame("Frame", "DFUI_MainBar", UIParent)
            self.mainBar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 55)
            self.mainBar:SetHeight(45)
            self.mainBar:SetWidth(500)
            self.mainBar:SetClampedToScreen(true)
            self.mainBar:SetFrameStrata("LOW")
            self.mainBar:SetFrameLevel(1)

            ActionButton1:ClearAllPoints()
            ActionButton1:SetPoint("BOTTOMLEFT", self.mainBar, "BOTTOMLEFT", 0, 0)

            BonusActionButton1:ClearAllPoints()
            BonusActionButton1:SetPoint("BOTTOMLEFT", self.mainBar, "BOTTOMLEFT", 0, 0)

            self.actionBarFrame = CreateFrame("Frame", "DFUI_ActionBar", UIParent)
            -- 多行时第 1 个在底行，第 12 个在顶行；装饰与后续动作条跟随完整网格。
            self.actionBarFrame:SetAllPoints(self.mainBar)
            self.actionBarFrame:SetFrameStrata("LOW")
            self.actionBarFrame:SetFrameLevel(2)
        end

        function Setup:RepositionBars()
            local function RepositionBars()
                local movable = DFUI:GetTempDB("Bars", "movable")
                if movable ~= true then return end

                -- 原生界面每次进入世界都会用游戏保存的开关覆盖 SHOW_MULTI_ACTIONBAR_*，
                -- 动作条的显隐由 DFUI 设置决定，定位也只读这些设置。
                local bottomLeftState = DFUI:GetTempDB("Bars", "multiBarOneShow")
                local bottomRightState = DFUI:GetTempDB("Bars", "multiBarTwoShow")

                if not (DFUI_FRAMEPOS and DFUI_FRAMEPOS["MultiBarBottomRight"]) then
                    MultiBarBottomRight:ClearAllPoints()
                    if bottomLeftState then
                        MultiBarBottomRight:SetPoint("BOTTOM", MultiBarBottomLeft, "TOP", 0, 10)
                    else
                        MultiBarBottomRight:SetPoint("BOTTOM", self.actionBarFrame, "TOP", 0, 10)
                    end
                end

                if self.newPetBar and not (DFUI_FRAMEPOS and DFUI_FRAMEPOS["DFUI_PetBar"]) then
                    self.newPetBar:ClearAllPoints()
                    if bottomLeftState and bottomRightState then
                        self.newPetBar:SetPoint("BOTTOM", MultiBarBottomRight, "TOP", 0, 9)
                    elseif bottomLeftState then
                        self.newPetBar:SetPoint("BOTTOM", MultiBarBottomLeft, "TOP", 0, 9)
                    elseif bottomRightState then
                        self.newPetBar:SetPoint("BOTTOM", MultiBarBottomRight, "TOP", 0, 9)
                    else
                        self.newPetBar:SetPoint("BOTTOM", self.actionBarFrame, "TOP", 0, 9)
                    end
                end

                if self.newShapeshiftBar and not (DFUI_FRAMEPOS and DFUI_FRAMEPOS["DFUI_ShapeshiftBar"]) then
                    self.newShapeshiftBar:ClearAllPoints()
                    self.newShapeshiftBar:SetPoint("BOTTOM", self.newPetBar, "TOP", 0, 9)
                end
            end

            -- 本函数会被多个回调反复调用，事件框体只创建一次。
            if not self.barPositionFrame then
                local updateTimer = 0
                local barPositionFrame = CreateFrame("Frame")
                self.barPositionFrame = barPositionFrame
                barPositionFrame:RegisterEvent("CVAR_UPDATE")
                barPositionFrame:SetScript("OnEvent", function()
                    updateTimer = 1
                    barPositionFrame:SetScript("OnUpdate", function()
                        updateTimer = updateTimer - arg1
                        if updateTimer <= 0 then
                            RepositionBars()
                            barPositionFrame:SetScript("OnUpdate", nil)
                            DFUI.activeScripts["BarRepositionScript"] = false
                        else
                            DFUI.activeScripts["BarRepositionScript"] = true
                        end
                    end)
                end)
            end

            RepositionBars()
        end

        function Setup:MainBarBackground()
            self.actionBarBGleft = self.actionBarFrame:CreateTexture("DFUI_ActionBarLeftTexture", "BACKGROUND")
            self.actionBarBGleft:SetTexture(self.texpath .. "HDActionBar.tga")
            self.actionBarBGleft:SetPoint("LEFT", self.actionBarFrame, "LEFT", -6, 0)
            self.actionBarBGleft:SetPoint("RIGHT", self.actionBarFrame, "CENTER", 0, 0)
            self.actionBarBGleft:SetPoint("TOP", self.actionBarFrame, "TOP", 0, 14)
            self.actionBarBGleft:SetPoint("BOTTOM", self.actionBarFrame, "BOTTOM", 0, -14)

            self.actionBarBGright = self.actionBarFrame:CreateTexture("DFUI_ActionBarRightTexture", "BACKGROUND")
            self.actionBarBGright:SetTexture(self.texpath .. "HDActionBar.tga")
            self.actionBarBGright:SetPoint("LEFT", self.actionBarFrame, "CENTER", 0, 0)
            self.actionBarBGright:SetPoint("RIGHT", self.actionBarFrame, "RIGHT", 6, 0)
            self.actionBarBGright:SetPoint("TOP", self.actionBarFrame, "TOP", 0, 14)
            self.actionBarBGright:SetPoint("BOTTOM", self.actionBarFrame, "BOTTOM", 0, -14)
            self.actionBarBGright:SetTexCoord(1, 0, 0, 1)

        end

        local hasFrame=DFUI.HUDTextureReady(frameArt.path)
        local function setRim(region)
            if hasFrame then
                region:SetTexture(frameArt.path)
                region:SetTexCoord(unpack(frameArt.normal))
            else
                region:SetTexture(Setup.texpath.."border.blp")
            end
        end

        function Setup:ButtonBackgroundsAndBorders()
            local buttonBgTexture = self.texpath .. "HDActionBarBtn.tga"

            for i = 1, 12 do
                local bgTexture = self.actionBarFrame:CreateTexture("DFUI_ActionButtonBg" .. i, "BORDER")
                bgTexture:SetTexture(buttonBgTexture)
                bgTexture:SetPoint("CENTER", _G["ActionButton" .. i], "CENTER", 0, 0)
                bgTexture:SetWidth(ActionButton1:GetWidth() + 5)
                bgTexture:SetHeight(ActionButton1:GetHeight() + 5)

                local borderTex = self.actionBarFrame:CreateTexture("DFUI_ActionButtonBorder" .. i, "BORDER")
                setRim(borderTex)
                -- 空按钮隐藏时保留底框，显示时与按钮的前景边框对齐。
                borderTex:SetAllPoints(_G["ActionButton" .. i].DFUI_BorderOverlay)
            end
        end

        -- 普通技能和物品使用同一内裁。空槽、宏、自定义路径和宠物指令保留完整图。
        local function updateIcon(button, kind, index)
            if not button or not button.DFUI_BorderOverlay or button.inTransition then return end
            local hud=DFUI.hudBars
            local slot=hud and hud.buttons[button]
            if slot and (slot.bar.empty~=1 or slot.masked) then hud:Slot(slot) end
            local icon = _G[button:GetName() .. "Icon"]
            if not icon then return end
            local path = icon:GetTexture()
            local crop = icon:IsShown() and type(path) == "string"
                and string.lower(string.sub(path, 1, 16)) == "interface\\icons\\"
            if crop and kind == "PetActionButton" then
                local _, _, _, token = GetPetActionInfo(index)
                crop = not token
            elseif crop and kind ~= "ShapeshiftButton" then
                local slot = ActionButton_GetPagedID(button)
                crop = slot and slot > 0 and not GetActionText(slot)
            end
            if crop then
                DFUI.ItemArt.Icon(icon)
                button.dfuiCroppedIcon = true
            elseif button.dfuiCroppedIcon then
                icon:SetTexCoord(0, 1, 0, 1)
                button.dfuiCroppedIcon = nil
            end
        end

        function Setup:ButtonBorderHighlight()
            local highlightTexture = self.texpath .. "uiactionbariconframehighlight.tga"

            for _, buttonType in ipairs(self.buttonTypes) do
                for i = 1, 12 do
                    local button = _G[buttonType .. i]
                    if button and not button.DFUI_BorderOverlay then
                        -- 只取原生 Quickslot 的中心，去掉偏下的灰边。
                        -- 空槽保留暗底，切换为 Quickslot2 时中心透明。
                        -- 宠物按钮的普通层叫 NormalTexture2，切换技能时原生会替换其贴图。
                        if buttonType ~= "ShapeshiftButton" then
                            local normal = buttonType == "PetActionButton" and button:GetNormalTexture()
                                or _G[button:GetName() .. "NormalTexture"]
                            if normal then
                                normal:ClearAllPoints()
                                normal:SetAllPoints(button)
                                normal:SetTexCoord(20/64, 44/64, 20/64, 44/64)
                            end
                        end

                        local overlayName = button:GetName() .. "DFUI_BorderOverlay"
                        local overlay = button:CreateTexture(overlayName, "OVERLAY")
                        setRim(overlay)
                        button.DFUI_BorderOverlay = overlay
                        button:SetHighlightTexture(hasFrame and frameArt.path or highlightTexture)
                        local highlight = button:GetHighlightTexture()
                        if hasFrame then
                            overlay:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
                            overlay:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", button:GetWidth()/45, 0)
                            highlight:ClearAllPoints()
                            highlight:SetAllPoints(overlay)
                            highlight:SetTexCoord(unpack(frameArt.hover))
                            highlight:SetBlendMode("BLEND")
                            local pushed=button:GetPushedTexture()
                            if pushed then
                                pushed:SetTexture(frameArt.path)
                                pushed:ClearAllPoints()
                                pushed:SetAllPoints(overlay)
                                pushed:SetTexCoord(unpack(frameArt.down))
                                pushed:SetBlendMode("BLEND")
                            end
                        else
                            overlay:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
                            overlay:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
                            overlay:SetVertexColor(0.9, 0.9, 0.9, 1)
                            highlight:SetAllPoints(button)
                            highlight:SetBlendMode("ADD")
                        end
                        overlay:Show()
                        updateIcon(button, buttonType, i)
                    end
                end
            end
            hooksecurefunc("ActionButton_Update", function() updateIcon(this) end, true)
            hooksecurefunc("ShapeshiftBar_UpdateState", function()
                for i = 1, 10 do updateIcon(_G["ShapeshiftButton" .. i], "ShapeshiftButton", i) end
            end, true)
            hooksecurefunc("PetActionBar_Update", function()
                for i = 1, NUM_PET_ACTION_SLOTS or 10 do updateIcon(_G["PetActionButton" .. i], "PetActionButton", i) end
            end, true)
        end

        function Setup:PositionMultiBars()
            MultiBarBottomLeft:ClearAllPoints()
            MultiBarBottomLeft:SetPoint("BOTTOM", self.actionBarFrame, "TOP", 0, 12)
            MultiBarBottomLeft:SetClampedToScreen(true)
            MultiBarBottomLeft:SetFrameStrata("LOW")
            MultiBarBottomLeft:SetFrameLevel(1)

            MultiBarBottomRight:ClearAllPoints()
            MultiBarBottomRight:SetPoint("BOTTOM", MultiBarBottomLeft, "TOP", 0, 10)
            MultiBarBottomRight:SetClampedToScreen(true)
            MultiBarBottomRight:SetFrameStrata("LOW")
            MultiBarBottomRight:SetFrameLevel(1)

            MultiBarRight:ClearAllPoints()
            MultiBarRight:SetPoint("RIGHT", UIParent, "RIGHT", -15, -50)
            MultiBarRight:SetClampedToScreen(true)
            MultiBarRight:SetFrameStrata("LOW")
            MultiBarRight:SetFrameLevel(1)

            MultiBarLeft:SetClampedToScreen(true)
            MultiBarLeft:SetFrameStrata("LOW")
            MultiBarLeft:SetFrameLevel(1)
        end

        function Setup:PetBar()
            self.newPetBar = CreateFrame("Frame", "DFUI_PetBar", UIParent)
            self.newPetBar:SetPoint("BOTTOM", self.actionBarFrame, "TOP", 0, 8)
            self.newPetBar:SetHeight(36)
            self.newPetBar:SetWidth(360)
            self.newPetBar:SetFrameStrata("LOW")
            self.newPetBar:SetFrameLevel(1)

            for i = 1, 10 do
                local button = _G["PetActionButton"..i]
                button:SetParent(self.newPetBar)
                button:ClearAllPoints()
                button:SetPoint("LEFT", self.newPetBar, "LEFT", (i-1)*36, 0)
            end
        end

        function Setup:ShapeshiftBar()
            self.newShapeshiftBar = CreateFrame("Frame", "DFUI_ShapeshiftBar", UIParent)
            self.newShapeshiftBar:SetPoint("BOTTOM", self.newPetBar, "TOP", 0, 8)
            self.newShapeshiftBar:SetHeight(36)
            self.newShapeshiftBar:SetWidth(360)
            self.newShapeshiftBar:SetFrameStrata("LOW")
            self.newShapeshiftBar:SetFrameLevel(1)

            local numButtons = 0
            for j = 1, 10 do
                if GetShapeshiftFormInfo(j) then numButtons = numButtons + 1 end
            end
            local totalWidth = numButtons * 43
            local startOffset = (360 - totalWidth) / 2

            for i = 1, 10 do
                local button = _G["ShapeshiftButton"..i]
                button:SetParent(self.newShapeshiftBar)
                button:ClearAllPoints()
                button:SetPoint("LEFT", self.newShapeshiftBar, "LEFT", startOffset + (i-1)*43, 0)
            end
        end

        function Setup:BonusBarWatcher()
            local bonusBarWatcher = CreateFrame("Frame")
            bonusBarWatcher:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
            bonusBarWatcher:SetScript("OnEvent", function()
                local bonusBarActive = GetBonusBarOffset() > 0
                local alpha = DFUI:GetTempDB("Bars", "mainBarAlpha")
                for i = 1, 12 do
                    if bonusBarActive then
                        _G["ActionButton"..i]:SetAlpha(0)
                        _G["ActionButton"..i]:EnableMouse(false)
                    else
                        -- ✅ PATCH: não forçar alpha quando Immersion estiver carregado
                        if not DFUI_IsImmersionLoaded() then
                            _G["ActionButton"..i]:SetAlpha(alpha)
                        end
                        _G["ActionButton"..i]:EnableMouse(true)
                    end
                end
                if DFUI.hudBars then DFUI.hudBars:MainButtons() end
            end)
        end

        function Setup:PagingButtons()
            self.pagingContainer = CreateFrame("Frame", "DFUI_PagingContainer", UIParent)
            self.pagingContainer:SetWidth(ActionBarUpButton:GetWidth())
            self.pagingContainer:SetHeight(65)
            self.pagingContainer:SetPoint("LEFT", ActionButton12, "RIGHT", 15, -1)
            self.pagingContainer:SetFrameStrata("MEDIUM")
            self.pagingContainer:SetFrameLevel(5)

            ActionBarUpButton:SetNormalTexture(self.texpath.. "page_up_normal.tga")
            ActionBarUpButton:SetPushedTexture(self.texpath.. "page_up_pushed.tga")
            ActionBarUpButton:SetHighlightTexture(self.texpath.. "page_up_highlight.tga")

            ActionBarDownButton:SetNormalTexture(self.texpath.. "page_down_normal.tga")
            ActionBarDownButton:SetPushedTexture(self.texpath.. "page_down_pushed.tga")
            ActionBarDownButton:SetHighlightTexture(self.texpath.. "page_down_highlight.tga")

            -- 箭头与页码同属翻页容器，一起缩放。除以默认缩放 0.9，默认大小仍为 25。
            local arrow = 25 / DFUI.defaults.Bars.pagingScale[1]
            ActionBarUpButton:SetParent(self.pagingContainer)
            ActionBarDownButton:SetParent(self.pagingContainer)
            ActionBarUpButton:ClearAllPoints()
            ActionBarUpButton:SetPoint("TOP", self.pagingContainer, "TOP", -1, 0)
            ActionBarUpButton:SetFrameStrata("MEDIUM")
            ActionBarUpButton:SetFrameLevel(6)
            ActionBarUpButton:SetHeight(arrow)
            ActionBarUpButton:SetWidth(arrow)

            MainMenuBarPageNumber:ClearAllPoints()
            MainMenuBarPageNumber:SetParent(self.pagingContainer)
            MainMenuBarPageNumber:SetPoint("CENTER", self.pagingContainer, "CENTER", -1, 1)

            ActionBarDownButton:ClearAllPoints()
            ActionBarDownButton:SetPoint("BOTTOM", self.pagingContainer, "BOTTOM", 1, 0)
            ActionBarDownButton:SetFrameStrata("MEDIUM")
            ActionBarDownButton:SetFrameLevel(6)
            ActionBarDownButton:SetHeight(arrow)
            ActionBarDownButton:SetWidth(arrow)
        end

        function Setup:HotkeyMacroText()
            -- 首次创建时直接应用档案，避免先写默认样式再逐项遍历所有按钮。
            local d = DFUI.tempDB.Bars
            local font = GetFontPath(d.hotkeyFont)
            local kr, kg, kb = unpack(d.hotkeyColour)
            local mr, mg, mb = unpack(d.macroColour)

            local commandMap = DFUI.ActionBindingCommands

            local function UpdateHotkeys()
                for _, buttonType in ipairs(Setup.buttonTypes) do
                    for i = 1, 12 do
                        local button = _G[buttonType .. i]
                        if button and button.DFUI_KeybindText then
                            local key1 = GetBindingKey(commandMap[buttonType] .. i)
                            if key1 then
                                key1 = string.gsub(key1, "BUTTON", "M")
                                key1 = string.gsub(key1, "SHIFT%-", "S-")
                                key1 = string.gsub(key1, "CTRL%-", "C-")
                                key1 = string.gsub(key1, "ALT%-", "A-")
                                key1 = string.gsub(key1, "SPACE", "SP")
                                key1 = string.gsub(key1, "NUMPAD", "NP-")
                                key1 = string.gsub(key1, "MOUSEWHEELUP", "MWU")
                                key1 = string.gsub(key1, "MOUSEWHEELDOWN", "MWD")
                                button.DFUI_KeybindText:SetText(key1)
                            else
                                button.DFUI_KeybindText:SetText("")
                            end
                        end
                    end
                end
            end

            for _, buttonType in ipairs(Setup.buttonTypes) do
                for i = 1, 12 do
                    local button = _G[buttonType .. i]
                    if button then
                        local hotkey = _G[button:GetName() .. "HotKey"]
                        if hotkey then
                            hotkey:Hide()
                        end

                        local keybindText = button:CreateFontString(button:GetName() .. "DFUI_KeybindText", "OVERLAY")
                        keybindText:SetPoint("BOTTOM", button, "BOTTOM", d.hotkeyX, d.hotkeyY)
                        keybindText:SetFont(font, 10 * d.hotkeyScale, "OUTLINE")
                        keybindText:SetTextColor(kr, kg, kb)
                        if d.hotkeyShow then keybindText:Show() else keybindText:Hide() end
                        button.DFUI_KeybindText = keybindText

                        local macroName = _G[button:GetName() .. "Name"]
                        if macroName then
                            macroName:ClearAllPoints()
                            macroName:SetPoint("TOP", button, "TOP", d.macroX, d.macroY)
                            macroName:SetFont(font, 9 * d.macroScale, "OUTLINE")
                            macroName:SetTextColor(mr, mg, mb)
                            if d.macroShow then macroName:Show() else macroName:Hide() end
                        end
                    end
                end
            end

            if not self.hotkeyBindingFrame then
                self.hotkeyBindingFrame = CreateFrame("Frame", "DFUI_HotkeyBinding")
                self.hotkeyBindingFrame:RegisterEvent("UPDATE_BINDINGS")
                self.hotkeyBindingFrame:SetScript("OnEvent", function()
                    UpdateHotkeys()
                end)
            end

            UpdateHotkeys()
        end

        local function wingArt(flip,alt)
            local alliance=UnitFactionGroup("player")=="Alliance"
            local file=alliance and "GryphonNew" or "WyvernNew"
            if alt then file=alliance and "altGyph" or "altWyv" end
            local path=Setup.texpath..file..".tga"
            Setup.leftGryphon:SetTexture(path)
            Setup.rightGryphon:SetTexture(path)
            Setup.leftGryphon:SetTexCoord(flip and 1 or 0,flip and 0 or 1,0,1)
            Setup.rightGryphon:SetTexCoord(flip and 0 or 1,flip and 1 or 0,0,1)
        end

        function Setup:Gryphoons()
            self.gryphonContainer = CreateFrame("Frame", "DFUI_GryphonContainer", UIParent)
            self.gryphonContainer:SetFrameStrata("LOW")
            self.gryphonContainer:SetFrameLevel(3)
            self.gryphonContainer:SetAllPoints(self.actionBarFrame)

            self.leftGryphon = self.gryphonContainer:CreateTexture("DFUI_LeftGryphon", "OVERLAY")
            self.rightGryphon = self.gryphonContainer:CreateTexture("DFUI_RightGryphon", "OVERLAY")

            self.leftGryphon:SetPoint("RIGHT", self.actionBarFrame, "LEFT", 45, 10)
            self.rightGryphon:SetPoint("LEFT", self.actionBarFrame, "RIGHT", -45, 10)

            local b=DFUI.tempDB.Bars
            wingArt(b.flipGryphoon,b.altGryphoon)
        end

        function Setup:Run()
            self:HideBlizzard()
            self:MainBarFrames()
            self:PositionMultiBars()
            self:PetBar()
            self:ShapeshiftBar()
            self:BonusBarWatcher()
            self:ButtonBorderHighlight()
            self:PagingButtons()
            self:MainBarBackground()
            self:ButtonBackgroundsAndBorders()
            self:HotkeyMacroText()
            self:Gryphoons()
        end

        Setup:Run()

        -- expose
        DFUI.mainBar = Setup.mainBar
        DFUI.actionBarFrame = Setup.actionBarFrame
        DFUI.newPetBar = Setup.newPetBar
        DFUI.newShapeshiftBar = Setup.newShapeshiftBar
        DFUI.pagingContainer = Setup.pagingContainer
        DFUI.actionBarBGleft = Setup.actionBarBGleft
        DFUI.actionBarBGright = Setup.actionBarBGright

        -- callbacks
        local callbacks = {}
        -- NewCallbacks 同步回放每个设置。只合并这次回放，之后保留即时刷新。
        local registering = true
        local helpers = {
            iterateButtons = function(callback)
                for _, buttonType in ipairs(Setup.buttonTypes) do
                    for i = 1, 12 do
                        local button = _G[buttonType .. i]
                        if button then
                            callback(button, buttonType, i)
                        end
                    end
                end
            end,

            setSpacing = function(buttonPrefix, spacing, direction, maxButtons)
                maxButtons = maxButtons or 12
                for i = 2, maxButtons do
                    local button = _G[buttonPrefix .. i]
                    if button then
                        button:ClearAllPoints()
                        if direction == 'vertical' then
                            button:SetPoint('TOP', _G[buttonPrefix .. (i-1)], 'BOTTOM', 0, -spacing)
                        else
                            button:SetPoint('LEFT', _G[buttonPrefix .. (i-1)], 'RIGHT', spacing, 0)
                        end
                    end
                end
            end
        }

        -- 各回调触发时 tempDB 已更新。总是按同一份配置排版，不依赖 pairs 的执行顺序。
        -- 编辑草稿与正式设置共用同一排版函数，预览不触发配置回调。
        DFUI.PreviewBarLayout = {}
        local function bindGrid(key, frame, prefix, reverse)
            local isMain = key == "mainBar"
            local function arrange(scale, spacing, grid, preview)
                if not frame or not _G[prefix .. 1] then return end
                local layout = Setup.layouts[math.max(1, math.min(6, math.floor(grid + .5)))]
                local step = _G[prefix .. 1]:GetWidth() + spacing
                frame:SetScale(scale)
                frame:SetWidth(step * layout.cols - spacing)
                frame:SetHeight(step * layout.rows - spacing)
                if isMain then
                    DFUI.actionBarFrame:SetScale(scale)
                    local bg=DFUI.tempDB.Bars.mainBarBG
                    if preview and DFUI.hudBars then bg=DFUI.hudBars.draft.mainBarBG end
                    if DFUI.hudBars then DFUI.hudBars.grid=grid end
                    callbacks.mainBarBG(bg,grid)
                end
                local function place(button, x, y)
                    if not button then return end
                    -- 主条按钮仍由暴雪框体持有，其他四条按钮继承父框缩放。
                    if isMain then button:SetScale(scale) end
                    button:ClearAllPoints()
                    button:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, y)
                end
                for i = 1, 12 do
                    local index = reverse and (12 - i) or (i - 1)
                    local x = math.mod(index, layout.cols) * step
                    local y = math.floor(index / layout.cols) * step
                    place(_G[prefix .. i], x, y)
                    if isMain then place(_G["BonusActionButton" .. i], x, y) end
                end
            end
            local function layoutBar()
                arrange(DFUI:GetTempDB("Bars", key.."Scale"), DFUI:GetTempDB("Bars", key.."Spacing"),
                    DFUI:GetTempDB("Bars", key.."Grid"))
            end
            if frame then
                DFUI.PreviewBarLayout[frame]=function(scale, spacing, grid) arrange(scale, spacing, grid, true) end
            end
            local function resize()
                if not registering then layoutBar() end
            end
            callbacks[key .. "Grid"] = layoutBar
            callbacks[key .. "Scale"] = resize
            callbacks[key .. "Spacing"] = resize
            if not isMain then
                callbacks[key .. "Alpha"] = function(value)
                    if frame then frame:SetAlpha(value) end
                end
            end
        end
        bindGrid("mainBar", DFUI.mainBar, "ActionButton")
        bindGrid("multiBarOne", MultiBarBottomLeft, "MultiBarBottomLeftButton")
        bindGrid("multiBarTwo", MultiBarBottomRight, "MultiBarBottomRightButton")
        bindGrid("multiBarThree", MultiBarLeft, "MultiBarLeftButton", true)
        bindGrid("multiBarFour", MultiBarRight, "MultiBarRightButton", true)

        local function layoutGryphons()
            local b=DFUI.tempDB.Bars
            DFUI:LayoutGryphons(b.gryphoonScale,b.gryphoonX,b.gryphoonY,b.gryphoonAlpha)
        end
        callbacks.gryphoonScale = layoutGryphons
        callbacks.gryphoonX = layoutGryphons
        callbacks.gryphoonY = layoutGryphons
        callbacks.gryphoonAlpha = layoutGryphons

        callbacks.showGryphoon = function(value)
            if DFUI.Presets and DFUI.Presets:State().plainBar then value=false end
            local leftGryphon = _G["DFUI_LeftGryphon"]
            local rightGryphon = _G["DFUI_RightGryphon"]

            if leftGryphon then
                if value then
                    leftGryphon:Show()
                else
                    leftGryphon:Hide()
                end
            end

            if rightGryphon then
                if value then
                    rightGryphon:Show()
                else
                    rightGryphon:Hide()
                end
            end
        end

        callbacks.barsDarkMode = function(value)
            callbacks.barsColor(DFUI.tempDB.Bars.barsColor,value)
        end

        callbacks.barsColor = function(value,intensity)
            intensity=intensity or DFUI.tempDB.Bars.barsDarkMode
            local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

            local leftGryphon = _G["DFUI_LeftGryphon"]
            local rightGryphon = _G["DFUI_RightGryphon"]
            if leftGryphon then leftGryphon:SetVertexColor(r, g, b) end
            if rightGryphon then rightGryphon:SetVertexColor(r, g, b) end

            local leftTexture = _G["DFUI_ActionBarLeftTexture"]
            local rightTexture = _G["DFUI_ActionBarRightTexture"]
            if leftTexture then leftTexture:SetVertexColor(r, g, b) end
            if rightTexture then rightTexture:SetVertexColor(r, g, b) end

            for i = 1, 12 do
                local borderTex = _G["DFUI_ActionButtonBorder" .. i]
                if borderTex then borderTex:SetVertexColor(r, g, b) end
            end

            for _, buttonType in ipairs(Setup.buttonTypes) do
                for i = 1, 12 do
                    local button = _G[buttonType .. i]
                    if button then
                        local overlay = _G[button:GetName() .. "DFUI_BorderOverlay"]
                        if overlay then overlay:SetVertexColor(r, g, b) end
                    end
                end
            end
        end

        callbacks.pagingShow = function(value,fromHUD)
            if not fromHUD and DFUI.hudBars then
                DFUI.hudBars.draft.pagingShow=value
                if DFUI.hudBars.main.hidden then value=false end
            end
            if DFUI.pagingContainer then
                if value then
                    DFUI.pagingContainer:Show()
                    ActionBarUpButton:Show()
                    ActionBarDownButton:Show()
                    MainMenuBarPageNumber:Show()
                else
                    DFUI.pagingContainer:Hide()
                    ActionBarUpButton:Hide()
                    ActionBarDownButton:Hide()
                    MainMenuBarPageNumber:Hide()
                end
            end
        end

        callbacks.pagingScale = function(value)
            DFUI.pagingContainer:SetScale(value)
        end

        local function updateTextButtons(callback)
            if not registering then helpers.iterateButtons(callback) end
        end

        callbacks.hotkeyColour = function(value)
            local r, g, b = unpack(value)
            updateTextButtons(function(button)
                if button.DFUI_KeybindText then
                    button.DFUI_KeybindText:SetTextColor(r, g, b)
                end
            end)
        end

        callbacks.hotkeyShow = function(value)
            updateTextButtons(function(button)
                if button.DFUI_KeybindText then
                    if value then
                        button.DFUI_KeybindText:Show()
                    else
                        button.DFUI_KeybindText:Hide()
                    end
                end
            end)
        end

        callbacks.hotkeyScale = function(value)
            local fontPath = GetFontPath(DFUI:GetTempDB('Bars', 'hotkeyFont'))
            updateTextButtons(function(button)
                if button.DFUI_KeybindText then
                    button.DFUI_KeybindText:SetFont(fontPath, 10 * value, 'OUTLINE')
                end
            end)
        end

        callbacks.hotkeyX = function(value,yOffset)
            yOffset=yOffset or DFUI.tempDB.Bars.hotkeyY
            updateTextButtons(function(button)
                if button.DFUI_KeybindText then
                    button.DFUI_KeybindText:ClearAllPoints()
                    button.DFUI_KeybindText:SetPoint('BOTTOM', button, 'BOTTOM', value, yOffset)
                end
            end)
        end

        callbacks.hotkeyY = function(value)
            local xOffset = DFUI.tempDB['Bars']['hotkeyX']
            updateTextButtons(function(button)
                if button.DFUI_KeybindText then
                    button.DFUI_KeybindText:ClearAllPoints()
                    button.DFUI_KeybindText:SetPoint('BOTTOM', button, 'BOTTOM', xOffset, value)
                end
            end)
        end

        callbacks.macroColour = function(value)
            local r, g, b = unpack(value)
            updateTextButtons(function(button)
                local macroName = _G[button:GetName() .. 'Name']
                if macroName then
                    macroName:SetTextColor(r, g, b)
                end
            end)
        end

        callbacks.macroShow = function(value)
            updateTextButtons(function(button)
                local macroName = _G[button:GetName() .. 'Name']
                if macroName then
                    if value then
                        macroName:Show()
                    else
                        macroName:Hide()
                    end
                end
            end)
        end

        callbacks.macroScale = function(value)
            local fontPath = GetFontPath(DFUI:GetTempDB('Bars', 'hotkeyFont'))
            updateTextButtons(function(button)
                local macroName = _G[button:GetName() .. 'Name']
                if macroName then
                    macroName:SetFont(fontPath, 9 * value, 'OUTLINE')
                end
            end)
        end

        callbacks.macroX = function(value,yOffset)
            yOffset=yOffset or DFUI.tempDB.Bars.macroY
            updateTextButtons(function(button)
                local macroName = _G[button:GetName() .. 'Name']
                if macroName then
                    macroName:ClearAllPoints()
                    macroName:SetPoint('TOP', button, 'TOP', value, yOffset)
                end
            end)
        end

        callbacks.macroY = function(value)
            local xOffset = DFUI.tempDB['Bars']['macroX']
            updateTextButtons(function(button)
                local macroName = _G[button:GetName() .. 'Name']
                if macroName then
                    macroName:ClearAllPoints()
                    macroName:SetPoint('TOP', button, 'TOP', xOffset, value)
                end
            end)
        end

        local function shortLayout(frame, prefix)
            if not frame or not _G[prefix.."1"] then return end
            DFUI.PreviewBarLayout[frame]=function(scale, gap, _, cols)
                frame:SetScale(scale)
                if not cols or cols>=10 then
                    helpers.setSpacing(prefix, gap, "horizontal", 10)
                    return
                end
                local first=_G[prefix.."1"]
                for i=2,10 do
                    local b=_G[prefix..i]
                    if b then
                        b:ClearAllPoints()
                        b:SetPoint("TOPLEFT",first,"TOPLEFT",math.mod(i-1,cols)*(first:GetWidth()+gap),
                            -math.floor((i-1)/cols)*(first:GetHeight()+gap))
                    end
                end
            end
        end
        shortLayout(DFUI.newPetBar,"PetActionButton")
        shortLayout(DFUI.newShapeshiftBar,"ShapeshiftButton")
        callbacks.petbarScale = function(value)
            if DFUI.newPetBar then
                DFUI.newPetBar:SetScale(value)
            end
        end

        callbacks.shapeshiftScale = function(value)
            if DFUI.newShapeshiftBar then
                DFUI.newShapeshiftBar:SetScale(value)
            end
        end

        local function shortSpacing(frame,prefix,value)
            local editor=type(DFUI.Interaction)=="table" and DFUI.Interaction.editor
            local cols=frame and editor and editor.SavedColumns and editor:SavedColumns(frame:GetName())
            if cols and DFUI.PreviewBarLayout[frame] then
                DFUI.PreviewBarLayout[frame](frame:GetScale(),value,nil,cols)
            else
                helpers.setSpacing(prefix,value,"horizontal",10)
            end
        end
        callbacks.petbarSpacing = function(value)
            shortSpacing(DFUI.newPetBar,"PetActionButton",value)
        end

        callbacks.petbarAlpha = function(value)
            if DFUI.newPetBar then
                DFUI.newPetBar:SetAlpha(value)
            end
        end

        callbacks.shapeshiftSpacing = function(value)
            shortSpacing(DFUI.newShapeshiftBar,"ShapeshiftButton",value)
        end

        callbacks.shapeshiftAlpha = function(value)
            if DFUI.newShapeshiftBar then
                DFUI.newShapeshiftBar:SetAlpha(value)
            end
        end

        callbacks.flipGryphoon=function(value) wingArt(value,DFUI.tempDB.Bars.altGryphoon) end
        callbacks.altGryphoon=function(value) wingArt(DFUI.tempDB.Bars.flipGryphoon,value) end

        callbacks.pagingX = function(value,draft)
            if DFUI.pagingContainer then
                local isSwapped = (draft or DFUI.tempDB.Bars).pagingSwap
                DFUI.pagingContainer:ClearAllPoints()
                if isSwapped then
                    DFUI.pagingContainer:SetPoint("RIGHT", ActionButton1, "LEFT", -value, -1)
                else
                    DFUI.pagingContainer:SetPoint("LEFT", ActionButton12, "RIGHT", value, -1)
                end
            end
        end

        -- 换边与距离共用一处定位，登录回放的先后顺序不影响已保存的距离。
        callbacks.pagingSwap = function()
            callbacks.pagingX(DFUI:GetTempDB("Bars", "pagingX"))
        end

        callbacks.mainBarAlpha = function(value)
            DFUI.mainBar:SetAlpha(value)
            DFUI.actionBarFrame:SetAlpha(value)

            -- 姿态条激活时主条按钮由 BonusBarWatcher 隐藏，离开姿态时再按设置恢复。
            local bonusBarActive = GetBonusBarOffset and GetBonusBarOffset() > 0
            for i = 1, 12 do
                if not bonusBarActive then
                    _G["ActionButton"..i]:SetAlpha(value)
                end

                local bonusButton = _G["BonusActionButton"..i]
                bonusButton:SetAlpha(value)
            end
            if DFUI.hudBars then DFUI.hudBars:MainButtons() end
        end

        callbacks.mainBarBG = function(value,grid)
            local gridLayout = grid or DFUI.tempDB.Bars.mainBarGrid
            local layoutIndex = math.floor(gridLayout + 0.5)
            local showBG = value and layoutIndex == 1

            if DFUI.actionBarBGleft then
                if showBG then
                    DFUI.actionBarBGleft:Show()
                else
                    DFUI.actionBarBGleft:Hide()
                end
            end

            if DFUI.actionBarBGright then
                if showBG then
                    DFUI.actionBarBGright:Show()
                else
                    DFUI.actionBarBGright:Hide()
                end
            end
        end

        callbacks.hotkeyFont = function(value,d)
            d=d or DFUI.tempDB.Bars
            local fontPath = GetFontPath(value)
            updateTextButtons(function(button, buttonType, i)
                if button.DFUI_KeybindText then
                    button.DFUI_KeybindText:SetFont(fontPath, 10 * d.hotkeyScale, 'OUTLINE')
                end
                local macroName = _G[buttonType .. i .. 'Name']
                if macroName then
                    macroName:SetFont(fontPath, 9 * d.macroScale, 'OUTLINE')
                end
            end)
        end

        callbacks.multiBarOneShow = function(value)
            if value then
                MultiBarBottomLeft:Show()
                _G["SHOW_MULTI_ACTIONBAR_1"] = 1
                Setup:RepositionBars()
            else
                MultiBarBottomLeft:Hide()
                _G["SHOW_MULTI_ACTIONBAR_1"] = nil
                Setup:RepositionBars()
            end
            if not registering and DFUI.hudBars then DFUI.hudBars:UpdateVisibility() end
        end

        callbacks.multiBarTwoShow = function(value)
            if value then
                MultiBarBottomRight:Show()
                _G["SHOW_MULTI_ACTIONBAR_2"] = 1
                Setup:RepositionBars()
            else
                MultiBarBottomRight:Hide()
                _G["SHOW_MULTI_ACTIONBAR_2"] = nil
                Setup:RepositionBars()
            end
            if not registering and DFUI.hudBars then DFUI.hudBars:UpdateVisibility() end
        end

        callbacks.multiBarThreeShow = function(value)
            if value then
                MultiBarLeft:Show()
                _G["SHOW_MULTI_ACTIONBAR_3"] = 1
            else
                MultiBarLeft:Hide()
                _G["SHOW_MULTI_ACTIONBAR_3"] = nil
            end
            if not registering and DFUI.hudBars then DFUI.hudBars:UpdateVisibility() end
        end

        callbacks.multiBarFourShow = function(value)
            if value then
                MultiBarRight:Show()
                _G["SHOW_MULTI_ACTIONBAR_4"] = 1
            else
                MultiBarRight:Hide()
                _G["SHOW_MULTI_ACTIONBAR_4"] = nil
            end
            if not registering and DFUI.hudBars then DFUI.hudBars:UpdateVisibility() end
        end

        callbacks.highlightColor = function(value)
            Setup.hightlightColor = value
            helpers.iterateButtons(function(button)
                local highlight = button:GetHighlightTexture()
                if highlight then
                    highlight:SetVertexColor(unpack(value))
                end
            end)
        end

        DFUI.activeScripts["BarRepositionScript"] = false

        -- execute callbacks
        DFUI:NewCallbacks("Bars", callbacks)
        registering = false

        -- Native main/bonus buttons are not children of DFUI_MainBar. Mask
        -- only their presentation and hit area, never their action or binding.
        local control={bars={},buttons={},draft={}}
        local function addBar(id,prefix,setting,max)
            local bar={id=id,frame=_G[id],setting=setting,buttons={},max=max or 12,countKey="HUD."..id..".buttons"}
            table.insert(control.bars,bar)
            local function collect(kind)
                for i=1,bar.max do
                    local b=_G[kind..i]
                    if b and b.DFUI_BorderOverlay then
                        local slot={button=b,kind=kind,index=i,bar=bar}
                        control.buttons[b]=slot
                        table.insert(bar.buttons,slot)
                    end
                end
            end
            collect(prefix)
            if id=="DFUI_MainBar" then
                control.main=bar
                collect("BonusActionButton")
            end
        end
        addBar("DFUI_MainBar","ActionButton")
        addBar("MultiBarBottomLeft","MultiBarBottomLeftButton","multiBarOneShow")
        addBar("MultiBarBottomRight","MultiBarBottomRightButton","multiBarTwoShow")
        addBar("MultiBarLeft","MultiBarLeftButton","multiBarThreeShow")
        addBar("MultiBarRight","MultiBarRightButton","multiBarFourShow")
        addBar("DFUI_PetBar","PetActionButton",nil,10)
        addBar("DFUI_ShapeshiftBar","ShapeshiftButton",nil,10)
        local function display(region,on)
            if not region then return end
            if on then region:Show() else region:Hide() end
        end
        local function mask(slot,on)
            local b=slot.button
            if on then
                if not slot.masked then
                    slot.alpha=b:GetAlpha()
                    slot.mouse=not b.IsMouseEnabled or b:IsMouseEnabled()
                    slot.masked=true
                end
                b:SetAlpha(0)
                b:EnableMouse(false)
            elseif slot.masked then
                slot.masked=nil
                local normal=slot.kind=="ActionButton"
                local inactive=normal and GetBonusBarOffset and GetBonusBarOffset()>0
                local alpha=slot.alpha or 1
                if slot.bar==control.main and not DFUI_IsImmersionLoaded() then
                    alpha=DFUI.hudParts.active and control.draft.mainBarAlpha or DFUI.tempDB.Bars.mainBarAlpha
                end
                b:SetAlpha(inactive and 0 or alpha)
                b:EnableMouse(not inactive and (normal or slot.mouse) and true or false)
            end
        end
        local function occupied(s)
            if s.kind=="PetActionButton" then return GetPetActionInfo(s.index) end
            if s.kind=="ShapeshiftButton" then return GetShapeshiftFormInfo(s.index) end
            local slot=ActionButton_GetPagedID(s.button)
            return slot and slot>0 and HasAction(slot)
        end
        function control:Slot(s)
            if not s then return end
            local bar,b,i=s.bar,s.button,s.index
            local main=bar==self.main
            local cut=i>bar.limit
            mask(s,cut or main and bar.hidden)
            local hide=bar.empty==3 and not occupied(s)
            if hide or s.blank then
                local normal=b:GetNormalTexture()
                if normal then
                    if not s.blank then s.normalAlpha=normal:GetAlpha() end
                    normal:SetAlpha(hide and 0 or s.normalAlpha or 1)
                end
                display(b.DFUI_BorderOverlay,not hide)
                s.blank=hide
            end
            if main then
                local bonus=GetBonusBarOffset and GetBonusBarOffset()>0
                if (s.kind=="BonusActionButton")== (bonus or false) then
                    display(_G["DFUI_ActionButtonBg"..i],not cut and not hide)
                    display(_G["DFUI_ActionButtonBorder"..i],not cut and not hide)
                end
            elseif bar.empty==2 and not cut then
                -- A backdrop under a hidden native button keeps SHOWGRID's
                -- reference count and the native drag/drop handlers intact.
                if not s.back then
                    s.back=bar.frame:CreateTexture(nil,"BACKGROUND")
                    s.back:SetAllPoints(b)
                    s.rim=bar.frame:CreateTexture(nil,"BORDER")
                    s.rim:SetAllPoints(b.DFUI_BorderOverlay)
                    s.back:SetTexture(Setup.texpath.."HDActionBarBtn.tga")
                    setRim(s.rim)
                end
                local available=s.kind~="ShapeshiftButton" or not GetNumShapeshiftForms or i<=GetNumShapeshiftForms()
                if s.kind=="PetActionButton" and UnitExists and not UnitExists("pet") then available=false end
                display(s.back,available)
                display(s.rim,available)
            elseif s.back then
                s.back:Hide()
                s.rim:Hide()
            end
        end
        function control:Visible(bar)
            local mode=bar.mode
            if bar.setting and not self.draft[bar.setting] then return false end
            return mode==1 or mode==2 and self.combat or mode==3 and not self.combat
        end
        function control:Visibility(force)
            for _,bar in ipairs(self.bars) do
                local hidden=not self:Visible(bar)
                if force or hidden~=bar.hidden then
                    if bar.setting or hidden or bar.hidden then display(bar.frame,not hidden) end
                    if bar==self.main then
                        display(Setup.actionBarFrame,not hidden)
                        display(Setup.gryphonContainer,not hidden)
                        callbacks.pagingShow(self.draft.pagingShow and not hidden,true)
                        if hidden or bar.hidden then
                            for _,s in ipairs(bar.buttons) do mask(s,hidden or s.index>bar.limit) end
                        end
                    end
                    bar.hidden=hidden
                end
            end
        end
        function control:MainButtons()
            local bar=self.main
            if bar.hidden or bar.limit<12 or bar.empty~=1 then
                for _,s in ipairs(bar.buttons) do self:Slot(s) end
            end
        end
        local previewKeys={"mainBarBG","pagingShow","altGryphoon","flipGryphoon","multiBarOneShow",
            "multiBarTwoShow","multiBarThreeShow","multiBarFourShow","hotkeyShow","macroShow",
            "highlightColor","hotkeyColour","macroColour","barsColor","barsDarkMode","hotkeyFont",
            "macroScale","hotkeyScale","pagingScale","hotkeyX","hotkeyY","macroX","macroY","pagingSwap","pagingX",
            "mainBarAlpha","petbarAlpha","shapeshiftAlpha","multiBarOneAlpha","multiBarTwoAlpha","multiBarThreeAlpha","multiBarFourAlpha"}
        function control:Refresh(force,panel,range)
            local d=self.draft
            local changed={}
            local countKey=range and range.entry and range.entry.hud and range.entry.k=="buttons" and range.id
            if countKey or self.countKey then force=true end
            self.countKey=countKey
            for _,k in ipairs(previewKeys) do
                local id="Bars."..k
                local v
                if panel then v=panel[id] end
                if v==nil then v=DFUI.tempDB.Bars[k] end
                if range and range.id==id then v=range.current
                elseif range and range.entry and range.entry.colorID==id then
                    v={unpack(v)}
                    v[range.entry.channel]=range.current/255
                end
                if d[k]~=v then d[k]=v changed[k]=true end
            end
            if not (force or next(changed)) then return end
            if changed.altGryphoon or changed.flipGryphoon then wingArt(d.flipGryphoon,d.altGryphoon) end
            if force then
                for _,bar in ipairs(self.bars) do
                    bar.mode=DFUI.hudParts:Option(bar.id,"visibility")
                    bar.empty=DFUI.hudParts:Option(bar.id,"empty")
                    bar.limit=bar.countKey==countKey and range.current or DFUI.hudParts:Option(bar.id,"buttons",bar.max)
                    for _,s in ipairs(bar.buttons) do self:Slot(s) end
                end
            end
            if force or changed.mainBarBG then callbacks.mainBarBG(d.mainBarBG,self.grid) end
            if changed.pagingX or changed.pagingSwap then callbacks.pagingX(d.pagingX,d) end
            for k in pairs(changed) do
                if string.find(k,"Alpha$") then callbacks[k](d[k]) end
            end
            for _,key in ipairs({"hotkeyShow","macroShow","highlightColor","hotkeyColour","macroColour","pagingScale"}) do
                if changed[key] then callbacks[key](d[key]) end
            end
            if changed.hotkeyX or changed.hotkeyY then callbacks.hotkeyX(d.hotkeyX,d.hotkeyY) end
            if changed.macroX or changed.macroY then callbacks.macroX(d.macroX,d.macroY) end
            if changed.hotkeyFont or changed.hotkeyScale or changed.macroScale then
                callbacks.hotkeyFont(d.hotkeyFont,d)
            end
            if changed.barsDarkMode or changed.barsColor then callbacks.barsColor(d.barsColor,d.barsDarkMode) end
            if force or changed.pagingShow or changed.multiBarOneShow or changed.multiBarTwoShow
                or changed.multiBarThreeShow or changed.multiBarFourShow then self:Visibility(true) end
        end
        function control:UpdateVisibility()
            for _,bar in ipairs(self.bars) do
                if bar.setting then self.draft[bar.setting]=DFUI.tempDB.Bars[bar.setting] end
            end
            self.draft.pagingShow=DFUI.tempDB.Bars.pagingShow
            self:Visibility(true)
        end
        control.combat=UnitAffectingCombat and UnitAffectingCombat("player")
        -- NewCallbacks and Setup already painted the Dragonflight defaults.
        for _,key in ipairs(previewKeys) do control.draft[key]=DFUI.tempDB.Bars[key] end
        DFUI.hudBars=control
        control:Refresh(true)
        f:RegisterEvent("PLAYER_ENTERING_WORLD")
        f:RegisterEvent("PLAYER_REGEN_DISABLED")
        f:RegisterEvent("PLAYER_REGEN_ENABLED")
        f:SetScript("OnEvent",function()
            if event=="PLAYER_ENTERING_WORLD" then
                control.combat=UnitAffectingCombat and UnitAffectingCombat("player")
                control:Visibility(true)
            else
                control.combat=event=="PLAYER_REGEN_DISABLED"
                control:Visibility()
            end
        end)
        if MultiActionBar_Update then
            hooksecurefunc("MultiActionBar_Update",function() control:Visibility(true) end,true)
        end

        -- Keep the native binding update and its return values. Only hide
        -- the duplicate label on buttons that received our own key text.
        hooksecurefunc("ActionButton_UpdateHotkeys", function(button)
            local b = type(button) == "table" and button or this
            if not b or not b.DFUI_KeybindText or not b:GetName() then return end
            local hotkey = _G[b:GetName() .. "HotKey"]
            if hotkey then hotkey:Hide() end
        end, true)
        DFUI.ActionProfiles.WatchTalents()

        _G["MultiActionBar_Update"] = function() end

        local checkboxes = {33, 34, 35, 36}
        for i = 1, 4 do
            local checkbox = _G["UIOptionsFrameCheckButton" .. checkboxes[i]]
            if checkbox then
                checkbox:Hide()
            end
        end
    end)
end)
