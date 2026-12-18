
DFUI:NewDefaults("RangeIndicator", {
    enabled = { true },
    indicatorDark = {false, "checkbox", nil, nil, "外观", 1, "使用暗色替代红色", nil, nil},
    indicatorFade = {true, "checkbox", nil, nil, "外观", 2, "启用淡入/淡出动画", nil, nil},
    indicatorAlpha = {.5, "slider", {0, 1, 0.1}, nil, "外观", 3, "调整距离指示器透明度", nil, nil},
    indicatorSimple = {false, "checkbox", nil, nil, "外观", 4, "使用 X 标记代替图案", nil, nil},
})

DFUI:NewMod("RangeIndicator", 1, function()
    -- =================
    -- SETUP
    -- =================
    local Setup = {
        texpath = "Interface\\AddOns\\Dragonflight\\media\\tex\\actionbars\\",
        rangeIndicatorFrame = nil,
        rangeIndicatorUpdateTimer = 0,
        buttonTypes = {
            "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
            "MultiBarRightButton", "MultiBarLeftButton", "BonusActionButton",
        }
    }

    function Setup:KillBlizz()
        function _G.ActionButton_UpdateHotkeys() end
    end

    function Setup:CreateIndicatorTexture(button)
        if button.rangeIndicator then
            return
        end

        self.useSimple = DFUI:GetTempDB("RangeIndicator", "indicatorSimple")
        self.useDark = DFUI:GetTempDB("RangeIndicator", "indicatorDark")

        if self.useSimple then
            self.indicator = button:CreateFontString(nil, "OVERLAY")
            self.indicator:SetFont(DFUI.Typography.face, 12, "OUTLINE")
            self.indicator:SetText("●")
            if self.useDark then
                self.indicator:SetTextColor(0, 0, 0)
            else
                self.indicator:SetTextColor(1, 0.2, 0.2)
            end
            self.indicator:SetPoint("TOPRIGHT", button, "TOPRIGHT", -0, 3)
        else
            self.indicator = button:CreateTexture(nil, "OVERLAY")
            self.indicator:SetTexture(self.texpath .. "indicator_.tga")
            if self.useDark then
                self.indicator:SetVertexColor(0, 0, 0)
            else
                self.indicator:SetVertexColor(1, 0, 0)
            end
            self.indicator:SetAllPoints(button)
            self.indicator:SetPoint("CENTER", button, "CENTER", -0, -0)
        end

        self.indicator:Hide()
        self.indicator.showing = false
        self.indicator.useFade = true
        self.indicator.isSimple = self.useSimple

        button.rangeIndicator = self.indicator
    end

    function Setup:UpdateIndicatorVisibility(button, attackable, alpha)
        if not button.rangeIndicator then
            return
        end

        local slot = attackable and button:IsVisible() and ActionButton_GetPagedID(button)
        local inRange = not slot or slot == 0 or IsActionInRange(slot) ~= 0

        if inRange and button.rangeIndicator.showing then
            if button.rangeIndicator.useFade then
                UIFrameFadeOut(button.rangeIndicator, 0.2, alpha, 0)
            else
                button.rangeIndicator:Hide()
            end
            button.rangeIndicator.showing = false
        elseif not inRange and not button.rangeIndicator.showing then
            if button.rangeIndicator.useFade then
                UIFrameFadeIn(button.rangeIndicator, 0.2, 0, alpha)
            else
                button.rangeIndicator:SetAlpha(alpha)
                button.rangeIndicator:Show()
            end
            button.rangeIndicator.showing = true
        end
    end

    function Setup:RefreshRange()
        local attackable = UnitExists("target") and UnitCanAttack("player", "target")
        -- Clear the old marks once on target loss, then skip the button loop.
        if not attackable and not self.hadTarget then return end
        self.hadTarget = attackable
        local alpha = DFUI.tempDB.RangeIndicator.indicatorAlpha
        for _,button in ipairs(self:GetCachedButtons()) do
            self:UpdateIndicatorVisibility(button, attackable, alpha)
        end
    end

    -- Cache button references to avoid repeated getglobal + string concat
    Setup._cachedButtons = nil
    function Setup:GetCachedButtons()
        if not self._cachedButtons then
            self._cachedButtons = {}
            for _, buttonType in ipairs(self.buttonTypes) do
                local i = 1
                while true do
                    local button = getglobal(buttonType .. i)
                    if not button then break end
                    table.insert(self._cachedButtons, button)
                    i = i + 1
                end
            end
        end
        return self._cachedButtons
    end

    function Setup:ProcessAllButtons(func)
        for _, button in ipairs(self:GetCachedButtons()) do
            func(self, button)
        end
    end

    function Setup:RangeIndicator()
        self:ProcessAllButtons(self.CreateIndicatorTexture)
    end

    -- =================
    -- INIT
    -- =================
    function Setup:Run()
        self:KillBlizz()
        self:RangeIndicator()
    end

    Setup:Run()

    -- =================
    -- CALLBACKS
    -- =================
    local callbacks = {}

    callbacks.indicatorAlpha = function(value)
        Setup:ProcessAllButtons(function(self, button)
            if button.rangeIndicator then
                button.rangeIndicator:SetAlpha(value)
            end
        end)
    end

    callbacks.indicatorDark = function(value)
        Setup:ProcessAllButtons(function(self, button)
            if button.rangeIndicator then
                if button.rangeIndicator.isSimple then
                    button.rangeIndicator:SetTextColor(value and 0 or 1, value and 0 or 0.2, value and 0 or 0.2)
                else
                    button.rangeIndicator:SetVertexColor(value and 0 or 1, 0, 0)
                end
            end
        end)
    end

    callbacks.indicatorFade = function(value)
        Setup:ProcessAllButtons(function(self, button)
            if button.rangeIndicator then
                button.rangeIndicator.useFade = value
            end
        end)
    end

    callbacks.indicatorSimple = function(value)
        Setup:ProcessAllButtons(function(self, button)
            if button.rangeIndicator then
                button.rangeIndicator:Hide()
                button.rangeIndicator = nil
            end
        end)
        Setup:ProcessAllButtons(Setup.CreateIndicatorTexture)
    end

    -- =================
    -- EVENT
    -- =================
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    f:RegisterEvent("SPELLS_CHANGED")
    f:SetScript("OnEvent", function()
        -- Slots and spells can change range without a target change.
        -- Keep the periodic movement check independent of incoming events.
        Setup:RefreshRange()
    end)

    local updateTimer = 0
    f:SetScript("OnUpdate", function()
        updateTimer = updateTimer + arg1
        if updateTimer >= 0.1 then
            Setup:RefreshRange()
            updateTimer = 0
            DFUI.activeScripts["RangeIndicatorScript"] = true
        else
            DFUI.activeScripts["RangeIndicatorScript"] = false
        end
    end)

    DFUI.activeScripts["RangeIndicatorScript"] = false

    DFUI:NewCallbacks("RangeIndicator", callbacks)
end)
