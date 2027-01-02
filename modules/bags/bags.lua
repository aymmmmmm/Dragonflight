DFUI:NewDefaults("Bags", {
    enabled = {true},
    bagDarkMode = {0, "slider", {0, 1, 0.1}, "showBags", "外观", 1, "调整深色模式强度", nil, nil},
    bagColor = {{1, 1, 1}, "colour", nil, nil, "外观", 3, "更改背包颜色", nil, nil},
    showBags = {true, "checkbox", nil, nil, "外观", 4, "显示或隐藏背包框架", nil, nil},
    hoverShow = {false, "checkbox", nil, "showBags", "背包基础", 5, "鼠标悬停时显示或隐藏背包", nil, nil},
    toggleBags = {true, "checkbox", nil, "showBags", "背包基础", 6, "显示随身附加背包", nil, nil},
    showToggle = {true, "checkbox", nil, "showBags", "背包基础", 7, "显示或隐藏背包切换按钮", nil, nil},
    bagScale = {1.5, "slider", {0.5, 2.5, 0.1}, "showBags", "背包基础", 8, "调整主背包的缩放", nil, nil},
    bagAlpha = {1, "slider", {0.1, 1, 0.1}, "showBags", "背包基础", 9, "调整所有背包的透明度", nil, nil},
})

-- The settings canvas also uses these regions when the bag bar is disabled.
local bagArt = {iconSize=22, slotSize=30.5, path=DFUI:GetInfoOrCons("tex").."bags\\"}
DFUI.BagButtonArt = bagArt

-- 10.1 bag-main-2x 和 bag-main-highlight-2x 均为 96×96。
function bagArt.Main(region, highlight)
    local x = highlight and 99 or 1
    region:SetTexCoord(x/512, (x+96)/512, 1/128, 97/128)
end

-- 原版图标已含金边。仅自定义着色时叠加染色层。
function bagArt.TintMain(border, r, g, b)
    border:SetVertexColor(r, g, b)
    if r == 1 and g == 1 and b == 1 then border:Hide() else border:Show() end
end

function bagArt.Slot(region, x, y, centerX, centerY)
    region:SetTexCoord(x/512, (x+61)/512, y/128, (y+61)/128)
    return (30.5-centerX)/2, (centerY-30.5)/2
end

bagArt.Portrait = DFUI.ItemArt.Portrait

DFUI:NewMod("Bags", 1, function()
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        f:UnregisterEvent("PLAYER_ENTERING_WORLD")
        local inv=DFUI.Inventory
        if not inv:External() and inv:SavedOwner(inv:CharacterKey())==false then
            inv:Message("无法核对背包保护记录，已保留原生背包并暂停整理与卖灰。")
            return
        end

        local Setup = {
            texpath = bagArt.path,
            fontpath = DFUI:GetInfoOrCons("font"),

            bagToggleButton = nil,

            appearance = {
                scale = 1.5,
                alpha = 1.0,
                bagDarkMode = false,
            },

            iconSize = bagArt.iconSize,
            slotSize = bagArt.slotSize,
        }

        function Setup:MainBag()
            local texture = self.texpath .. "bagslots2x.blp"

            MainMenuBarBackpackButton:ClearAllPoints()
            MainMenuBarBackpackButton:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -5, 36)
            MainMenuBarBackpackButton:SetClampedToScreen(true)

            MainMenuBarBackpackButton:SetScale(DFUI:GetTempDB("Bags", "bagScale"))
            SetItemButtonTexture(MainMenuBarBackpackButton, texture)
            bagArt.Main(MainMenuBarBackpackButtonIconTexture)
            MainMenuBarBackpackButton:SetHighlightTexture(texture)
            MainMenuBarBackpackButton:SetPushedTexture(texture)
            bagArt.Main(MainMenuBarBackpackButton:GetHighlightTexture(), true)
            bagArt.Main(MainMenuBarBackpackButton:GetPushedTexture(), true)
            MainMenuBarBackpackButton:GetHighlightTexture():SetAlpha(.4)
            MainMenuBarBackpackButton:GetPushedTexture():SetAlpha(.55)
            if MainMenuBarBackpackButton.SetCheckedTexture then
                MainMenuBarBackpackButton:SetCheckedTexture(texture)
                local checked = MainMenuBarBackpackButton:GetCheckedTexture()
                if checked then
                    bagArt.Main(checked, true)
                    checked:SetAlpha(.7)
                end
            end

            MainMenuBarBackpackButtonNormalTexture:Hide()
            MainMenuBarBackpackButtonNormalTexture:SetTexture()

            if not MainMenuBarBackpackButton.Border then
                local cutout = self.texpath .. "bagslotCutout"
                local border = MainMenuBarBackpackButton:CreateTexture("DragonflightUIBigBagBorder")
                border:SetTexture(cutout)
                border:SetWidth(30)
                border:SetHeight(30)
                border:SetPoint("TOPLEFT", MainMenuBarBackpackButton, "TOPLEFT", 0, 0)
                border:SetPoint("BOTTOMRIGHT", MainMenuBarBackpackButton, "BOTTOMRIGHT", 0, 0)
                MainMenuBarBackpackButton.Border = border
            end
        end

        -- bagslots2x 的 61×61 裁片以半尺寸显示，图案圆心受右下留白影响。
        -- 包位内圈 (28.5,28.5)，钥匙圈 (28,28.5)，高亮 (28,28)。
        function Setup:SlotArt(region, x, y, centerX, centerY)
            region:SetTexture(self.texpath .. "bagslots2x")
            local dx,dy = bagArt.Slot(region, x, y, centerX, centerY)
            region:SetWidth(self.slotSize)
            region:SetHeight(self.slotSize)
            region:ClearAllPoints()
            region:SetPoint("CENTER", dx, dy)
        end

        function Setup:SlotIcon(icon, path)
            if not icon then return end
            local size = path and bagArt.Portrait(icon, path, self.iconSize) or self.iconSize
            icon:ClearAllPoints()
            icon:SetPoint("CENTER", 0, 0)
            icon:SetWidth(size)
            icon:SetHeight(size)
            icon:SetDrawLayer("ARTWORK", 2)
        end

        function Setup:SmallBags()
            CharacterBag0Slot:SetPoint("RIGHT", MainMenuBarBackpackButton, "LEFT", -16, 0)

            for i = 1, 3 do
                local gap = 0
                _G["CharacterBag" .. i .. "Slot"]:SetPoint("RIGHT", _G["CharacterBag" .. (i - 1) .. "Slot"], "LEFT", -gap, 0)
            end

            for i = 0, 3 do
                local slot = _G["CharacterBag" .. i .. "Slot"]
                slot:SetScale(1)
                slot:SetWidth(30)
                slot:SetHeight(30)
                -- Stock updates the text and visibility, not its layer. Bank
                -- slots and other addons also use isBag and own their labels.
                local count = _G["CharacterBag" .. i .. "SlotCount"]
                if count then count:SetDrawLayer("ARTWORK") end
                local normal = slot:GetNormalTexture()
                self:SlotArt(normal, 295, 64, 28.5, 28.5)
                normal:SetDrawLayer("BACKGROUND", 0)

                local highlight = slot:GetHighlightTexture()
                highlight:SetBlendMode("ADD")
                highlight:SetAlpha(.4)
                self:SlotArt(highlight, 358, 1, 28, 28)

                local checked = slot:GetCheckedTexture()
                if checked then
                    checked:SetAlpha(.7)
                    self:SlotArt(checked, 358, 1, 28, 28)
                end

                local pushed = slot:GetPushedTexture()
                self:SlotArt(pushed, 295, 64, 28.5, 28.5)
                pushed:SetDrawLayer("BORDER", 1)
                self:SlotIcon(_G["CharacterBag" .. i .. "SlotIconTexture"])

                if not slot.Border then
                    local border = slot:CreateTexture("DragonflightUIBagBorder" .. i, "OVERLAY")
                    self:SlotArt(border, 295, 1, 28.5, 28.5)
                    slot.Border = border
                end
            end
        end

        function Setup:KeyRing()
            if not KeyRingButton then return end
            KeyRingButton:SetWidth(30)
            KeyRingButton:SetHeight(30)
            KeyRingButton:ClearAllPoints()
            KeyRingButton:SetPoint("RIGHT", CharacterBag3Slot, "LEFT", 0, 0)
            KeyRingButton:SetScale(1)

            local normal = KeyRingButton:GetNormalTexture()
            self:SlotArt(normal, 421, 1, 28, 28.5)
            normal:SetDrawLayer("BORDER", 1)
            self:SlotArt(KeyRingButton:GetHighlightTexture(), 358, 1, 28, 28)

            local pushed = KeyRingButton:GetPushedTexture()
            self:SlotArt(pushed, 358, 1, 28, 28)
            pushed:SetDrawLayer("OVERLAY", 7)

            if not KeyRingButton.Icon then
                local icon = KeyRingButton:CreateTexture("KeyRingIconTexture")
                self:SlotIcon(icon, self.texpath .. "KeyRing-Bag-Icon")
                KeyRingButton.Icon = icon
            end

            if not KeyRingButton.Border then
                local border = KeyRingButton:CreateTexture("KeyRingBorder", "OVERLAY")
                self:SlotArt(border, 358, 64, 28, 28.5)
                KeyRingButton.Border = border
            end
        end

        function Setup:BagToggleButton()
            local bagToggleButton = CreateFrame("Button", "DFUIBagToggleButton", UIParent)
            bagToggleButton:SetWidth(28)
            bagToggleButton:SetHeight(17)
            bagToggleButton:SetScale(0.8)
            bagToggleButton:ClearAllPoints()
            bagToggleButton:SetPoint("RIGHT", MainMenuBarBackpackButton, "LEFT", 9, 0)

            local expandTexture = self.texpath .. "expand"
            bagToggleButton:SetNormalTexture(expandTexture)
            bagToggleButton:SetPushedTexture(expandTexture)
            bagToggleButton:SetHighlightTexture(expandTexture)

            bagToggleButton:GetNormalTexture():SetTexCoord(0, 1, 0, 1)
            bagToggleButton:GetHighlightTexture():SetTexCoord(0, 1, 0, 1)
            bagToggleButton:GetPushedTexture():SetTexCoord(0, 1, 0, 1)

            DFUI.bagToggleButton = bagToggleButton
            bagToggleButton:SetScript("OnClick", function()
                DFUI.Inventory:ToggleBagBar()
            end)
        end

        function Setup:UpdateBagSlotIcons()
            for i = 0, 3 do
                local iconTexture = _G["CharacterBag" .. i .. "SlotIconTexture"]
                local bagID = i + 1
                local texture = GetInventoryItemTexture("player", ContainerIDToInventoryID(bagID))

                if iconTexture then
                    if texture then
                        self:SlotIcon(iconTexture, texture)
                        iconTexture:Show()
                    else
                        iconTexture:Hide()
                    end
                end
            end
        end

        function Setup:UpdateKeyRingButtonVisibility()
            local toggleBagsValue = DFUI:GetTempDB("Bags", "toggleBags")
            local showBagsValue = DFUI:GetTempDB("Bags", "showBags")

            if KeyRingButton then
                if not toggleBagsValue or not showBagsValue or not HasKey() then
                    KeyRingButton:Hide()
                else
                    KeyRingButton:Show()
                end
            end
        end

        function Setup:KeyRingHook()
            hooksecurefunc("MainMenuBar_UpdateKeyRing", function()
                Setup:UpdateKeyRingButtonVisibility()
            end, true)
        end

        function Setup:Run()
            self:MainBag()
            self:SmallBags()
            self:KeyRing()
            self:BagToggleButton()
            self:UpdateBagSlotIcons()
            self:UpdateKeyRingButtonVisibility()
            self:KeyRingHook()
        end

        Setup:Run()

        local callbacks = {}

        callbacks.bagDarkMode = function(value)
            local intensity = DFUI:GetTempDB("Bags", "bagDarkMode")
            local bagColor = DFUI:GetTempDB("Bags", "bagColor")
            local r, g, b = bagColor[1] * (1 - intensity), bagColor[2] * (1 - intensity), bagColor[3] * (1 - intensity)
            local color = value and {r, g, b} or {1, 1, 1}

            bagArt.TintMain(MainMenuBarBackpackButton.Border, color[1], color[2], color[3])

            for i = 0, 3 do
                local slot = _G["CharacterBag" .. i .. "Slot"]
                slot.Border:SetVertexColor(color[1], color[2], color[3])
                local normal = slot:GetNormalTexture()
                normal:SetVertexColor(color[1], color[2], color[3])
                local pushed = slot:GetPushedTexture()
                pushed:SetVertexColor(color[1], color[2], color[3])
            end

            if DFUI.bagToggleButton then
                DFUI.bagToggleButton:GetNormalTexture():SetVertexColor(color[1], color[2], color[3])
                DFUI.bagToggleButton:GetHighlightTexture():SetVertexColor(color[1], color[2], color[3])
                DFUI.bagToggleButton:GetPushedTexture():SetVertexColor(color[1], color[2], color[3])
            end

            if KeyRingButton then
                KeyRingButton.Border:SetVertexColor(color[1], color[2], color[3])
                local normal = KeyRingButton:GetNormalTexture()
                normal:SetVertexColor(color[1], color[2], color[3])
                local pushed = KeyRingButton:GetPushedTexture()
                pushed:SetVertexColor(color[1], color[2], color[3])
            end
        end

        callbacks.bagColor = function(value)
            local intensity = DFUI:GetTempDB("Bags", "bagDarkMode")
            local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

            bagArt.TintMain(MainMenuBarBackpackButton.Border, r, g, b)

            for i = 0, 3 do
                local slot = _G["CharacterBag" .. i .. "Slot"]
                slot.Border:SetVertexColor(r, g, b)
                slot:GetNormalTexture():SetVertexColor(r, g, b)
                slot:GetPushedTexture():SetVertexColor(r, g, b)
            end

            if DFUI.bagToggleButton then
                DFUI.bagToggleButton:GetNormalTexture():SetVertexColor(r, g, b)
                DFUI.bagToggleButton:GetHighlightTexture():SetVertexColor(r, g, b)
                DFUI.bagToggleButton:GetPushedTexture():SetVertexColor(r, g, b)
            end

            if KeyRingButton then
                KeyRingButton.Border:SetVertexColor(r, g, b)
                KeyRingButton:GetNormalTexture():SetVertexColor(r, g, b)
                KeyRingButton:GetPushedTexture():SetVertexColor(r, g, b)
            end
        end

        callbacks.toggleBags = function(value)
            if DFUI.Inventory:Shown() then DFUI.Inventory.dirty=true end
            -- show/hide only if bags not hidden
            local bagHideValue = DFUI:GetTempDB("Bags", "showBags")

            for i = 0, 3 do
                local slot = _G["CharacterBag" .. i .. "Slot"]
                if value and bagHideValue then
                    slot:Show()
                else
                    slot:Hide()
                end
            end

            -- KeyRingButton
            if KeyRingButton then
                if value and bagHideValue then
                    if HasKey() then
                        KeyRingButton:Show()
                    else
                        KeyRingButton:Hide()
                    end
                else
                    KeyRingButton:Hide()
                end
            end

            -- update
            if value then
                -- normal
                DFUI.bagToggleButton:GetNormalTexture():SetTexCoord(0, 1, 0, 1)
                DFUI.bagToggleButton:GetHighlightTexture():SetTexCoord(0, 1, 0, 1)
                DFUI.bagToggleButton:GetPushedTexture():SetTexCoord(0, 1, 0, 1)
            else
                -- flipped
                DFUI.bagToggleButton:GetNormalTexture():SetTexCoord(1, 0, 0, 1)
                DFUI.bagToggleButton:GetHighlightTexture():SetTexCoord(1, 0, 0, 1)
                DFUI.bagToggleButton:GetPushedTexture():SetTexCoord(1, 0, 0, 1)
            end
        end

        callbacks.bagScale = function(value)
            if DFUI.Inventory:Shown() then DFUI.Inventory.dirty=true end
            MainMenuBarBackpackButton:SetScale(value)
            DFUI.bagToggleButton:SetScale(value / 1.8)
        end

        callbacks.bagAlpha = function(value)
            MainMenuBarBackpackButton:SetAlpha(value)

            for i = 0, 3 do
                _G["CharacterBag" .. i .. "Slot"]:SetAlpha(value)
            end

            if KeyRingButton then
                KeyRingButton:SetAlpha(value)
            end

            DFUI.bagToggleButton:SetAlpha(value)
        end

        callbacks.showBags = function (value)
            if DFUI.Inventory:Shown() then DFUI.Inventory.dirty=true end
            if value then
                MainMenuBarBackpackButton:Show()
                Setup:UpdateBagSlotIcons()
                callbacks.showToggle(DFUI:GetTempDB("Bags", "showToggle"))

                local toggleBagsValue = DFUI:GetTempDB("Bags", "toggleBags")
                if toggleBagsValue then
                    for i = 0, 3 do
                        _G["CharacterBag" .. i .. "Slot"]:Show()
                    end

                    if KeyRingButton then
                        if HasKey() then
                            KeyRingButton:Show()
                        else
                            KeyRingButton:Hide()
                        end
                    end

                else
                    -- keep character bags hidden if toggleBags is false
                    for i = 0, 3 do
                        _G["CharacterBag" .. i .. "Slot"]:Hide()
                    end

                    if KeyRingButton then
                        KeyRingButton:Hide()
                    end
                end

                callbacks.bagAlpha(DFUI:GetTempDB("Bags", "bagAlpha"))
            else
                MainMenuBarBackpackButton:Hide()

                for i = 0, 3 do
                    _G["CharacterBag" .. i .. "Slot"]:Hide()
                end

                if KeyRingButton then
                    KeyRingButton:Hide()
                end
                DFUI.bagToggleButton:Hide()
            end
        end

        callbacks.showToggle = function(value)
            if value and DFUI:GetTempDB("Bags", "showBags") then
                DFUI.bagToggleButton:Show()
            else
                DFUI.bagToggleButton:Hide()
            end
        end

        -- Treat all bag buttons as one hover region. Defer the fade across gaps.
        local fadeTimer=CreateFrame("Frame")
        fadeTimer:Hide()
        -- The binding overlay receives mouse events instead of the bag bar.
        -- Pause only our own hover fade. Never expand collapsed or hidden slots.
        local bindingPreview
        function DFUI.SetBagBindingMode(active)
            if active then
                if not DFUI:GetTempDB("Bags","hoverShow") or not DFUI:GetTempDB("Bags","showBags") then return end
                bindingPreview=true
                fadeTimer:Hide()
                local function reveal(button)
                    if not button or not button:IsVisible() then return end
                    if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(button) end
                    button:SetAlpha(1)
                end
                reveal(MainMenuBarBackpackButton)
                for i=0,3 do reveal(_G["CharacterBag"..i.."Slot"]) end
                reveal(KeyRingButton)
            elseif bindingPreview then
                bindingPreview=nil
                callbacks.hoverShow(DFUI:GetTempDB("Bags","hoverShow"))
            end
        end
        local fading={}
        local function bindFade(button,script,handler)
            local hooks=fading[button]
            local link=hooks and hooks[script]
            if not link then
                if not handler then return end
                hooks=hooks or {}
                fading[button]=hooks
                link={original=button:GetScript(script)}
                hooks[script]=link
                HookScript(button,script,function()
                    if link.handler then link.handler() end
                end)
                link.wrapper=button:GetScript(script)
            end
            -- A later addon may have wrapped us. Leave its script installed
            -- and only deactivate our own part of the chain.
            link.handler=handler
            if not handler and button:GetScript(script)==link.wrapper then
                button:SetScript(script,link.original)
                hooks[script]=nil
            end
        end
        callbacks.hoverShow = function(value)
            fadeTimer:Hide()
            fadeTimer:SetScript("OnUpdate",nil)
            local enter,leave
            if value then
                local function FadeIn(frame)
                    UIFrameFadeIn(frame, .16, frame:GetAlpha() or 0, 1)
                end
                local function FadeOut(frame)
                    UIFrameFadeOut(frame, .25, frame:GetAlpha() or 1, 0)
                end

                local inside=false
                local function OnEnter()
                    fadeTimer:Hide()
                    if inside then return end
                    inside=true
                    FadeIn(MainMenuBarBackpackButton)
                    local toggleBags = DFUI:GetTempDB("Bags", "toggleBags")
                    for i = 0, 3 do
                        local slot = _G["CharacterBag" .. i .. "Slot"]
                        if toggleBags then FadeIn(slot) else slot:SetAlpha(0) end
                    end
                    if KeyRingButton then
                        if toggleBags and HasKey() then FadeIn(KeyRingButton) else KeyRingButton:SetAlpha(0) end
                    end
                    if DFUI.bagToggleButton and DFUI:GetTempDB("Bags", "showToggle") then FadeIn(DFUI.bagToggleButton) end
                end

                local function OnLeave()
                    if bindingPreview then return end
                    fadeTimer.untilTime=GetTime()+.14
                    fadeTimer:Show()
                end
                fadeTimer:SetScript("OnUpdate",function()
                    if GetTime()<fadeTimer.untilTime then return end
                    fadeTimer:Hide()
                    inside=false
                    FadeOut(MainMenuBarBackpackButton)
                    local toggleBags = DFUI:GetTempDB("Bags", "toggleBags")
                    for i = 0, 3 do
                        local slot = _G["CharacterBag" .. i .. "Slot"]
                        if toggleBags then FadeOut(slot) else slot:SetAlpha(0) end
                    end
                    if KeyRingButton then
                        if toggleBags and HasKey() then FadeOut(KeyRingButton) else KeyRingButton:SetAlpha(0) end
                    end
                    if DFUI.bagToggleButton and DFUI:GetTempDB("Bags", "showToggle") then FadeOut(DFUI.bagToggleButton) end
                end)

                enter,leave=OnEnter,OnLeave
                OnLeave()
            else
                callbacks.bagAlpha(DFUI:GetTempDB("Bags", "bagAlpha"))
                callbacks.toggleBags(DFUI:GetTempDB("Bags", "toggleBags"))
            end
            local function apply(button)
                if not button then return end
                bindFade(button,"OnEnter",enter)
                bindFade(button,"OnLeave",leave)
            end
            apply(MainMenuBarBackpackButton)
            for i=0,3 do apply(_G["CharacterBag"..i.."Slot"]) end
            apply(KeyRingButton)
            apply(DFUI.bagToggleButton)
        end

        -- Inventory owns its hover once. Toggling fade leaves the original
        -- hints and the inventory callbacks underneath it intact.
        if not inv:External() then
            inv:HookBagBar(MainMenuBarBackpackButton,0)
            for i=0,3 do inv:HookBagBar(_G["CharacterBag"..i.."Slot"],i+1) end
        end

        local f2 = CreateFrame("Frame")
        f2:Hide()
        f2:RegisterEvent("BAG_UPDATE")
        f2:SetScript("OnEvent", function() f2:Show() end)
        f2:SetScript("OnUpdate", function()
            f2:Hide()
            if MainMenuBarBackpackButton:IsShown() then
                Setup:UpdateBagSlotIcons()
            end
            Setup:UpdateKeyRingButtonVisibility()
        end)

        -- execute callbacks
        DFUI:NewCallbacks("Bags", callbacks)
        DFUI.Inventory:Init()
    end)
end)
