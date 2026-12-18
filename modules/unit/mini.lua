DFUI:NewDefaults("Mini", {
    enabled = {true},
    miniDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    miniColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改迷你框架颜色", nil, nil},
    petFrameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 3, "调整宠物框架大小", nil, nil},
    totFrameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 4, "调整目标的目标框架大小", nil, nil},
    partyFrameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 5, "调整队伍框架大小", nil, nil},
    miniTextShow = {true, "checkbox", nil, nil, "文字", 6, "显示宠物/目标的目标/队伍生命值和法力值文字", "队伍成员显示生命值。宠物与「目标的目标」同时显示生命值和资源值。", nil},
    frameFont = {"FRIZQT__.TTF", "dropdown", {
        "FRIZQT__.TTF",
        "Expressway",
        "Homespun",
        "Hooge",
        "Myriad-Pro",
        "Prototype",
        "PT-Sans-Narrow-Bold",
        "PT-Sans-Narrow-Regular",
        "RobotoMono",
        "BigNoodleTitling",
        "Continuum",
        "DieDieDie"
    }, nil, "文字", 7, "更改所有小型框架使用的字体", nil, nil},
    noPetPercent = {true, "checkbox", nil, "miniTextShow", "宠物文字", 8, "隐藏宠物生命值和法力值百分比文字", nil, nil},
    miniPetTextMaxShow = {true, "checkbox", nil, "miniTextShow", "宠物文字", 9, "显示宠物最大生命值和法力值文字", nil, nil},
    noTotPercent = {true, "checkbox", nil, "miniTextShow", "目标的目标文字", 10, "隐藏目标的目标生命值和法力值百分比文字", nil, nil},
    miniTotTextMaxShow = {true, "checkbox", nil, "miniTextShow", "目标的目标文字", 11, "显示目标的目标最大生命值和法力值文字", nil, nil},
    noPartyPercent = {true, "checkbox", nil, "miniTextShow", "队伍文字", 12, "隐藏队伍生命值和法力值百分比文字", nil, nil},
    miniPartyTextMaxShow = {true, "checkbox", nil, "miniTextShow", "队伍文字", 13, "显示队伍最大生命值和法力值文字", nil, nil},
    colorReaction = {true, "checkbox", nil, nil, "生命值条", 14, "根据目标的目标反应着色生命值条", nil, nil},
    colorClass = {false, "checkbox", nil, nil, "生命值条", 15, "根据职业着色目标的目标和队伍生命值条", nil, nil},
    enablePulse = {true, "checkbox", nil, nil, "生命值条", 16, "启用所有迷你框架低血量脉冲动画", nil, nil},
    pulseColor = {{1, 1, 1}, "colour", nil, "enablePulse", "生命值条", 17, "所有迷你框架脉冲动画颜色", nil, nil},
    enableCutout = {true, "checkbox", nil, nil, "生命值条", 18, "在迷你框架显示生命值损失动画", nil, nil},
    cutoutColor = {{1, 0, 0}, "colour", nil, "enableCutout", "生命值条", 19, "迷你框架生命值损失动画颜色", nil, nil},
})

DFUI:NewMod("Mini", 1, function()
    local mini = DFUI.Typography.mini
    local configCache = {
        noPetPercent = DFUI:GetTempDB("Mini", "noPetPercent"),
        miniPetTextMaxShow = nil,
        noTotPercent = DFUI:GetTempDB("Mini", "noTotPercent"),
        miniTotTextMaxShow = nil,
        noPartyPercent = nil,
        miniPartyTextMaxShow = nil,
        lastUpdate = 0
    }

    -- setup
    local Setup = {
        path = "Interface\\AddOns\\Dragonflight\\media\\tex\\unitframes\\",
        healthPercentText = nil,
        healthValueText = nil,
        manaPercentText = nil,
        manaValueText = nil,
        partyHealthPercentTexts = {},
        partyCustomBorders = {},
        totHealthPercentText = nil,
        totHealthValueText = nil,
        totManaPercentText = nil,
        totManaValueText = nil,
        petHealthBar = nil,
        petManaBar = nil,
        totHealthBar = nil,
        totManaBar = nil,
        partyHealthBars = {},
        partyManaBars = {},
        framesState = {
            colorReaction = false,
            colorClass = false,
        },
        UpdatePetTexts = nil,
    }

    function Setup:KillBlizz()

        -- Hard-disable vanilla pet bars/texts so they can never reappear under DFUI
        if PetFrameHealthBar then
            PetFrameHealthBar:Hide()
            PetFrameHealthBar.Show = function() end
        end
        if PetFrameManaBar then
            PetFrameManaBar:Hide()
            PetFrameManaBar.Show = function() end
        end

        -- Vanilla pet health texts (optional, but prevents pop-back / overlap)
        if PetFrameHealthBarText then
            PetFrameHealthBarText:Hide()
            PetFrameHealthBarText.Show = function() end
        end
        if PetFrameHealthBarTextLeft then
            PetFrameHealthBarTextLeft:Hide()
            PetFrameHealthBarTextLeft.Show = function() end
        end
        if PetFrameHealthBarTextRight then
            PetFrameHealthBarTextRight:Hide()
            PetFrameHealthBarTextRight.Show = function() end
        end

        -- Vanilla pet mana texts (optional, but prevents pop-back / overlap)
        if PetFrameManaBarText then
            PetFrameManaBarText:Hide()
            PetFrameManaBarText.Show = function() end
        end
        if PetFrameManaBarTextLeft then
            PetFrameManaBarTextLeft:Hide()
            PetFrameManaBarTextLeft.Show = function() end
        end
        if PetFrameManaBarTextRight then
            PetFrameManaBarTextRight:Hide()
            PetFrameManaBarTextRight.Show = function() end
        end
        TargetofTargetHealthBar:Hide()
        TargetofTargetManaBar:Hide()

        for i = 1, 4 do
            local healthBar = _G['PartyMemberFrame' .. i .. 'HealthBar']
            local manaBar = _G['PartyMemberFrame' .. i .. 'ManaBar']
            local borderTexture = _G['PartyMemberFrame' .. i .. 'Texture']
            if healthBar then healthBar:Hide() end
            if manaBar then manaBar:Hide() end
            if borderTexture then borderTexture:SetAlpha(0) end
        end
    end

    function Setup:PetFrameTexts()
        self.healthPercentText = self.petHealthBar:CreateFontString(nil, "OVERLAY")
        self.healthPercentText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.healthPercentText:SetPoint("LEFT", 3, 0)
        self.healthPercentText:SetTextColor(1, 1, 1)
        self.healthValueText = self.petHealthBar:CreateFontString(nil, "OVERLAY")
        self.healthValueText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.healthValueText:SetPoint("RIGHT", -5, 0)
        self.healthValueText:SetTextColor(1, 1, 1)
        self.manaPercentText = self.petManaBar:CreateFontString(nil, "OVERLAY")
        self.manaPercentText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.manaPercentText:SetPoint("LEFT", 3, 0)
        self.manaPercentText:SetTextColor(1, 1, 1)
        self.manaValueText = self.petManaBar:CreateFontString(nil, "OVERLAY")
        self.manaValueText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.manaValueText:SetPoint("RIGHT", -5, 0)
        self.manaValueText:SetTextColor(1, 1, 1)
    end

    function Setup:PetFrameSetup()
        self.petHealthBar = CreateStatusBar(PetFrame, 69, 19)
        self.petHealthBar:SetPoint('CENTER', PetFrame, 'CENTER', 15, 3)
        self.petHealthBar:SetTextures(self.path .. 'healthDF2.tga')
        self.petHealthBar:SetFillColor(0, 1, 0)
        self.petHealthBar.max = 100

        self.petManaBar = CreateStatusBar(PetFrame, 69, 7)
        self.petManaBar:SetPoint('CENTER', PetFrame, 'CENTER', 15, -7)
        self.petManaBar:SetTextures(self.path .. 'UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp')
        self.petManaBar:SetFillColor(0, 0, 1)
        self.petManaBar.max = 100

        local petEventFrame = CreateFrame('Frame')
        petEventFrame:RegisterEvent('UNIT_HEALTH')
        petEventFrame:RegisterEvent('UNIT_MANA')
        petEventFrame:RegisterEvent('UNIT_ENERGY')
        petEventFrame:RegisterEvent('UNIT_RAGE')
        petEventFrame:RegisterEvent('UNIT_FOCUS')
        petEventFrame:SetScript('OnEvent', function()
            if arg1 == 'pet' and UnitExists('pet') then
                local health, maxHealth = UnitHealth('pet'), UnitHealthMax('pet')
                local mana, maxMana = UnitMana('pet'), UnitManaMax('pet')
                Setup.petHealthBar.max = maxHealth
                Setup.petHealthBar:SetValue(health)
                if maxMana > 0 then
                    Setup.petManaBar:Show()
                    Setup.petManaBar.max = maxMana
                    Setup.petManaBar:SetValue(mana > 0 and mana or 0.001)
                else
                    Setup.petManaBar:Hide()
                end
            end
        end)

        -- pet.blp 的内孔中心在 (24.5,24)，原生边框顶部向下偏 2。
        PetFrameTexture:SetTexture(self.path .. "pet")
        PetFrameTexture:SetTexCoord(0, 1, 0, 1)
        PetFrameTexture:SetDrawLayer("BACKGROUND")
        if PetPortrait then
            PetPortrait:ClearAllPoints()
            PetPortrait:SetPoint("CENTER", PetFrameTexture, "TOPLEFT", 24.5, -24)
            PetPortrait:SetWidth(36)
            PetPortrait:SetHeight(36)
        end
        local new_PetFrame_Update = _G.PetFrame_Update
        _G.PetFrame_Update = function()
            new_PetFrame_Update()
            PetFrameHealthBar:SetWidth(0)
            PetFrameHealthBar:SetHeight(0)
            PetFrameHealthBar:SetAlpha(0)
            PetFrameHealthBar:Hide()
            PetFrameManaBar:SetWidth(0)
            PetFrameManaBar:SetHeight(0)
            PetFrameManaBar:SetAlpha(0)
            PetFrameManaBar:Hide()
            PetFrameTexture:SetTexture(Setup.path .. "pet")
            PetFrameTexture:SetTexCoord(0, 1, 0, 1)
            if not DFUI_FRAMEPOS or not DFUI_FRAMEPOS["PetFrame"] then
                PetFrame:ClearAllPoints()
                PetFrame:SetPoint("BOTTOM", PlayerFrame, -10, -30)
            end
            PetName:ClearAllPoints()
            PetName:SetPoint("CENTER", PetFrame, "CENTER", 5, 16)

            if UnitExists('pet') then
                local health, maxHealth = UnitHealth('pet'), UnitHealthMax('pet')
                local mana, maxMana = UnitMana('pet'), UnitManaMax('pet')
                Setup.petHealthBar.max = maxHealth
                Setup.petHealthBar:SetValue(health)
                Setup.petManaBar.max = maxMana
                Setup.petManaBar:SetValue(mana > 0 and mana or 0.001)

                local r, g, b = GetPowerColor(UnitPowerType('pet'))
                Setup.petManaBar:SetFillColor(r, g, b)
            end

            Setup.UpdatePetTexts()
        end
    end

    function Setup:TargetOfTargetSetup()
        self.totHealthBar = CreateStatusBar(TargetofTargetFrame, 60, 13)
        self.totHealthBar:SetPoint('LEFT', TargetofTargetFrame, 'LEFT', 40, 1)
        self.totHealthBar:SetTextures(self.path .. 'healthDF2.tga')
        self.totHealthBar:SetFillColor(0, 1, 0)
        self.totHealthBar.max = 100

        self.totManaBar = CreateStatusBar(TargetofTargetFrame, 60, 7)
        self.totManaBar:SetPoint('TOPLEFT', self.totHealthBar, 'BOTTOMLEFT', 0, 1)
        self.totManaBar:SetTextures(self.path .. 'UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp')
        self.totManaBar:SetFillColor(0, 0, 1)
        self.totManaBar.max = 100

        TargetofTargetTexture:SetTexture(self.path .. "pet")

        -- mana/rage hook
        hooksecurefunc("TargetofTarget_Update", function()
            TargetofTargetHealthBar:Hide()
            TargetofTargetManaBar:Hide()
            if UnitExists('targettarget') then
                local health, maxHealth, status = GetUnitRealHealth('targettarget')
                local mana, maxMana = UnitMana('targettarget'), UnitManaMax('targettarget')
                if status == "none" or maxHealth <= 0 then
                    Setup.totHealthBar:Hide()
                    Setup.totManaBar:Hide()
                    Setup:UpdateTargetOfTargetTexts()
                    return
                end
                Setup.totHealthBar:Show()
                Setup.totHealthBar.max = maxHealth
                Setup.totHealthBar.val_ = health
                Setup.totHealthBar:SetValue(health > 0 and health or 0.001)
                if maxMana > 0 then
                    Setup.totManaBar:Show()
                    Setup.totManaBar.max = maxMana
                    Setup.totManaBar.val_ = mana
                    Setup.totManaBar:SetValue(mana > 0 and mana or 0.001)
                else
                    Setup.totManaBar:Hide()
                end

                local r, g, b = GetPowerColor(UnitPowerType('targettarget'))
                Setup.totManaBar:SetFillColor(r, g, b)
            end
            Setup:UpdateTargetOfTargetTexts()
        end)

        TargetofTargetTexture:SetTexCoord(0, 1, 0, 1)
        -- 128×64 等比缩到 112×56，内孔中心 (21.94,22) 对齐原生头像。
        TargetofTargetTexture:ClearAllPoints()
        TargetofTargetTexture:SetWidth(112)
        TargetofTargetTexture:SetHeight(56)
        TargetofTargetTexture:SetPoint("TOPLEFT", TargetofTargetFrame, "TOPLEFT", .5, -1)
        TargetofTargetFrame:ClearAllPoints()
        TargetofTargetFrame:SetPoint("TOPLEFT", TargetFrame, "BOTTOM", 0, 20)
        TargetofTargetPortrait:SetHeight(32)
        TargetofTargetPortrait:SetWidth(32)
        TargetofTargetFrameDebuff1:ClearAllPoints()
        TargetofTargetFrameDebuff1:SetPoint("TOPLEFT", TargetofTargetFrame, "BOTTOMLEFT", 40, 5)
        TargetofTargetBackground:ClearAllPoints()
        TargetofTargetBackground:SetWidth(60)
        TargetofTargetBackground:SetPoint("LEFT", TargetofTargetFrame, "LEFT", 40, -2)

        TargetofTargetFrame.name:SetPoint("TOPLEFT", TargetofTargetFrame, "TOPLEFT", 40, 25)
    end

    function Setup:TargetOfTargetTexts()
        local textFrame = CreateFrame('Frame', nil, TargetofTargetFrame)
        textFrame:SetFrameLevel(TargetofTargetFrame:GetFrameLevel() + 10)
        textFrame:SetAllPoints(TargetofTargetFrame)

        self.totHealthPercentText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totHealthPercentText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.totHealthPercentText:SetPoint('LEFT', self.totHealthBar, 'LEFT', 3, 0)
        self.totHealthPercentText:SetTextColor(1, 1, 1)
        self.totHealthValueText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totHealthValueText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.totHealthValueText:SetPoint('RIGHT', self.totHealthBar, 'RIGHT', -5, 0)
        self.totHealthValueText:SetTextColor(1, 1, 1)
        self.totManaPercentText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totManaPercentText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.totManaPercentText:SetPoint('LEFT', self.totManaBar, 'LEFT', 3, 0)
        self.totManaPercentText:SetTextColor(1, 1, 1)
        self.totManaValueText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totManaValueText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.totManaValueText:SetPoint('RIGHT', self.totManaBar, 'RIGHT', -5, 0)
        self.totManaValueText:SetTextColor(1, 1, 1)
    end

    function Setup:PartyFramesSetup()
        PartyMemberFrame1:ClearAllPoints()
        PartyMemberFrame1:SetPoint("LEFT", UIParent, "LEFT", 10, 220)
        for i = 1, 4 do
            local frame = _G["PartyMemberFrame" .. i]
            local name = _G["PartyMemberFrame" .. i .. "Name"]
            local healthBar = _G["PartyMemberFrame" .. i .. "HealthBar"]
            local manaBar = _G["PartyMemberFrame" .. i .. "ManaBar"]


            local customBorder = frame:CreateTexture(nil, "OVERLAY")
            customBorder:SetTexture(self.path .. "pet")
            customBorder:SetDrawLayer("BORDER", 1)
            customBorder:SetPoint("CENTER", frame, 0, 0)
            customBorder:SetWidth(128)
            customBorder:SetHeight(64)
            self.partyCustomBorders[i] = customBorder

            local portrait = _G["PartyMemberFrame" .. i .. "Portrait"]
            if portrait then
                portrait:SetHeight(35)
                portrait:SetWidth(35)
                portrait:SetDrawLayer("BACKGROUND",1)
                portrait:ClearAllPoints()
                portrait:SetPoint("CENTER", frame, -40, 8.25)
            end

            if name and frame then
                name:ClearAllPoints()
                name:SetPoint("CENTER", frame, "CENTER", 6, 23)
                name:SetDrawLayer("BORDER", 2)
            end

            if healthBar and manaBar and frame then
                healthBar:Hide()
                manaBar:Hide()

                -- PartyMemberFrame 在某些状态下 GetFrameLevel() 为 0, 直接减 1 会触发
                -- 引擎硬错误 (Passed negative frame level), 而这一步报错会让整个 Mini
                -- 模块从这里中止(core.lua 用 pcall 包住模块闭包)。先把父框抬到 >=1 再
                -- 取 level-1: 既保住"条压在框体贴图之下"的原意, 也不会和父框同层
                -- (同 strata 同 level 跨 frame 绘制顺序随机互盖)。
                local baseLevel = frame:GetFrameLevel()
                if baseLevel < 1 then
                    frame:SetFrameLevel(1)
                    baseLevel = 1
                end

                self.partyHealthBars[i] = CreateStatusBar(frame, 69, 18)
                self.partyHealthBars[i]:SetPoint('CENTER', frame, 'CENTER', 15, 10)
                self.partyHealthBars[i]:SetFrameLevel(baseLevel - 1)
                self.partyHealthBars[i]:SetTextures(self.path .. 'healthDF2.tga')
                self.partyHealthBars[i]:SetFillColor(0, 1, 0)
                self.partyHealthBars[i].max = 100
                DFUI.predictBars['party' .. i] = self.partyHealthBars[i]

                self.partyManaBars[i] = CreateStatusBar(frame, 69, 7)
                self.partyManaBars[i]:SetPoint('CENTER', frame, 'CENTER', 15, 0.5)
                self.partyManaBars[i]:SetFrameLevel(baseLevel - 1)
                self.partyManaBars[i]:SetTextures(self.path .. 'UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp')
                self.partyManaBars[i]:SetFillColor(0, 0, 1)
                self.partyManaBars[i].max = 100

                local healthBg = self.partyHealthBars[i]:CreateTexture(nil, 'BACKGROUND')
                healthBg:SetTexture('Interface\\Buttons\\WHITE8X8')
                healthBg:SetVertexColor(0, 0, 0, 0.3)
                healthBg:SetAllPoints()

                local manaBg = self.partyManaBars[i]:CreateTexture(nil, 'BACKGROUND')
                manaBg:SetTexture('Interface\\Buttons\\WHITE8X8')
                manaBg:SetVertexColor(0, 0, 0, 0.3)
                manaBg:SetAllPoints()

                local partyHealthText = self.partyHealthBars[i]:CreateFontString(nil, "OVERLAY")
                partyHealthText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
                partyHealthText:SetPoint("CENTER", 0, 0)
                partyHealthText:SetTextColor(1, 1, 1)
                self.partyHealthPercentTexts[i] = partyHealthText

                local offlineBg = frame:CreateTexture(nil, 'BACKGROUND')
                offlineBg:SetTexture('Interface\\Buttons\\WHITE8X8')
                offlineBg:SetVertexColor(0, 0, 0, 0.5)
                offlineBg:SetPoint('CENTER', frame, 'CENTER', 15, 5.25)
                offlineBg:SetWidth(69)
                offlineBg:SetHeight(25)
                offlineBg:Hide()
                self.partyOfflineBgs = self.partyOfflineBgs or {}
                self.partyOfflineBgs[i] = offlineBg

                local offlineText = frame:CreateFontString(nil, 'OVERLAY')
                offlineText:SetFont('Fonts\\FRIZQT__.TTF', 10, 'OUTLINE')
                offlineText:SetPoint('CENTER', frame, 'CENTER', 15, 5.25)
                offlineText:SetTextColor(0.7, 0.7, 0.7)
                offlineText:SetText(FRIENDS_LIST_OFFLINE or (GetLocale() == "zhCN" and "离线" or "Offline"))
                offlineText:Hide()
                self.partyOfflineTexts = self.partyOfflineTexts or {}
                self.partyOfflineTexts[i] = offlineText
            end
        end
    end

    local fontPath = GetFontPath(DFUI:GetTempDB("Mini", "frameFont"))
    local function miniBar(bar, value, percent, current, maximum, hide, showMax, percentOnly, size, width, height)
        local pct = maximum > 0 and math.floor(current / maximum * 100) .. "%" or ""
        local text = maximum > 0 and (current .. (showMax and "/" .. maximum or "")) or ""
        if percentOnly then text, hide = pct, true end
        local left = DFUI.Typography.Bar(value, percent, text, hide and "" or pct,
            width - 6, height, size, fontPath)
        local centered = left == 0
        if value.dfCentered ~= centered then
            value.dfCentered = centered
            value:ClearAllPoints()
            if centered then value:SetPoint("CENTER", bar, "CENTER", 0, 0)
            else value:SetPoint("RIGHT", bar, "RIGHT", -3, 0) end
        end
    end

    function Setup.UpdatePetTexts()
        if not UnitExists("pet") then return end
        local hide, showMax = configCache.noPetPercent, configCache.miniPetTextMaxShow
        miniBar(Setup.petHealthBar, Setup.healthValueText, Setup.healthPercentText,
            UnitHealth("pet"), UnitHealthMax("pet"), hide, showMax, false, mini.health, 69, 19)
        miniBar(Setup.petManaBar, Setup.manaValueText, Setup.manaPercentText,
            UnitMana("pet"), UnitManaMax("pet"), hide, showMax, false, mini.mana, 69, 7)
    end

    function Setup:UpdateTargetOfTargetTexts()
        local hp, maxHP, status, mana, maxMana = 0, 0, "none", 0, 0
        if UnitExists("targettarget") and not UnitIsDead("targettarget") and not UnitIsGhost("targettarget") then
            hp, maxHP, status = GetUnitRealHealth("targettarget")
            if status == "none" then hp, maxHP = 0, 0
            else mana, maxMana = UnitMana("targettarget"), UnitManaMax("targettarget") end
        end
        local hide, showMax = configCache.noTotPercent, configCache.miniTotTextMaxShow
        miniBar(self.totHealthBar, self.totHealthValueText, self.totHealthPercentText,
            hp, maxHP, hide, showMax, status == "percent", mini.health, 60, 13)
        miniBar(self.totManaBar, self.totManaValueText, self.totManaPercentText,
            mana, maxMana, hide, showMax, false, mini.mana, 60, 7)
    end

    local function partyText(fs, hp, maximum, hide)
        local text = ""
        if maximum > 0 then
            text = hide and (hp .. (configCache.miniPartyTextMaxShow and "/" .. maximum or ""))
                or math.floor(hp / maximum * 100) .. "%"
        end
        DFUI.Typography.Bar(fs, nil, text, "", 63, 18, mini.health, fontPath)
    end

    function Setup:StateManagement()
        local function IsTargetOfTargetTaggedByOther()
            if not UnitExists("targettarget") or UnitIsPlayer("targettarget") then
                return false
            end
            return UnitIsTapped("targettarget") and not UnitIsTappedByPlayer("targettarget")
        end
        self.framesState.updateToTColor = function(self)
            if not UnitExists("targettarget") then
                Setup.totHealthBar:SetFillColor(0, 1, 0)
                return
            end
            if IsTargetOfTargetTaggedByOther() then
                Setup.totHealthBar:SetFillColor(0.5, 0.5, 0.5)
                return
            end
            if self.colorClass and UnitIsPlayer("targettarget") then
                local _, class = UnitClass("targettarget")
                local color = DFUI:GetClassColor(class)
                if color then
                    Setup.totHealthBar:SetFillColor(color.r, color.g, color.b)
                    return
                end
            end

            if self.colorReaction then
                local reaction = UnitReaction("player", "targettarget")
                if reaction then
                    if reaction >= 5 then
                        -- friendly (5+) - green
                        Setup.totHealthBar:SetFillColor(0, 1, 0)
                    elseif reaction == 4 then
                        -- neutral (4) - yellow
                        Setup.totHealthBar:SetFillColor(1, 1, 0)
                    elseif reaction <= 3 then
                        -- hostile (1-3) - red
                        Setup.totHealthBar:SetFillColor(1, 0, 0)
                    end
                    return
                end
            end
            Setup.totHealthBar:SetFillColor(0, 1, 0)
        end

        self.framesState.updatePartyColors = function(self, index)
            for i = index or 1, index or 4 do
                if UnitExists("party" .. i) and Setup.partyHealthBars[i] then
                    if self.colorClass then
                        local _, class = UnitClass("party" .. i)
                        local color = DFUI:GetClassColor(class)
                        if color then
                            Setup.partyHealthBars[i]:SetFillColor(color.r, color.g, color.b)
                        else
                            Setup.partyHealthBars[i]:SetFillColor(0, 1, 0)
                        end
                    else
                        Setup.partyHealthBars[i]:SetFillColor(0, 1, 0)
                    end
                end
            end
        end
        self.framesState.updateAllColors = function(self)
            self:updateToTColor()
            self:updatePartyColors()
        end
    end

    function Setup:HookEvents()
        hooksecurefunc("TargetofTarget_Update", function()
            Setup.framesState:updateToTColor()
            if UnitExists("targettarget") then
                local fs = TargetofTargetFrame.name
                fs:SetText(AbbreviateName(UnitName("targettarget"), fs))
            end
        end, true)
    end

    function Setup:Run()
        self:KillBlizz()
        self:PetFrameSetup()
        self:PetFrameTexts()
        self:TargetOfTargetSetup()
        self:TargetOfTargetTexts()
        self:PartyFramesSetup()
        self:StateManagement()
        self:HookEvents()
        self.UpdatePetTexts()
        self:UpdateTargetOfTargetTexts()
    end

    Setup:Run()

    -- callbacks
    local callbacks = {}

    callbacks.miniTextShow = function(value)
        if value then
            Setup.healthPercentText:Show()
            Setup.healthValueText:Show()
            Setup.manaPercentText:Show()
            Setup.manaValueText:Show()

            Setup.totHealthPercentText:Show()
            Setup.totHealthValueText:Show()
            Setup.totManaPercentText:Show()
            Setup.totManaValueText:Show()

            for i = 1, 4 do
                Setup.partyHealthPercentTexts[i]:Show()
            end
        else
            Setup.healthPercentText:Hide()
            Setup.healthValueText:Hide()
            Setup.manaPercentText:Hide()
            Setup.manaValueText:Hide()

            Setup.totHealthPercentText:Hide()
            Setup.totHealthValueText:Hide()
            Setup.totManaPercentText:Hide()
            Setup.totManaValueText:Hide()

            for i = 1, 4 do
                Setup.partyHealthPercentTexts[i]:Hide()
            end
        end
    end

    callbacks.miniDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Mini", "miniDarkMode")
        local miniColor = DFUI:GetTempDB("Mini", "miniColor")
        local r, g, b = miniColor[1] * (1 - intensity), miniColor[2] * (1 - intensity), miniColor[3] * (1 - intensity)
        local color = value and {r, g, b} or {1, 1, 1}

        PetFrameTexture:SetVertexColor(color[1], color[2], color[3])
        TargetofTargetTexture:SetVertexColor(color[1], color[2], color[3])

        for i = 1, 4 do
            Setup.partyCustomBorders[i]:SetVertexColor(color[1], color[2], color[3])
        end
    end

    callbacks.miniColor = function(value)
        local intensity = DFUI:GetTempDB("Mini", "miniDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

        PetFrameTexture:SetVertexColor(r, g, b)
        TargetofTargetTexture:SetVertexColor(r, g, b)

        for i = 1, 4 do
            Setup.partyCustomBorders[i]:SetVertexColor(r, g, b)
        end
    end

    callbacks.miniPetTextMaxShow = function(value)
        configCache.miniPetTextMaxShow = value
        configCache.lastUpdate = GetTime()
        Setup.UpdatePetTexts()
    end

    callbacks.miniTotTextMaxShow = function(value)
        configCache.miniTotTextMaxShow = value
        configCache.lastUpdate = GetTime()
        Setup:UpdateTargetOfTargetTexts()
    end

    callbacks.miniPartyTextMaxShow = function(value)
        configCache.miniPartyTextMaxShow = value
        configCache.lastUpdate = GetTime()
        for i = 1, 4 do
            if UnitExists('party' .. i) and Setup.partyHealthBars[i] then
                local health = UnitHealth('party' .. i)
                local maxHealth = UnitHealthMax('party' .. i)
                local noPartyPercentEnabled = DFUI:GetTempDB('Mini', 'noPartyPercent')
                partyText(Setup.partyHealthPercentTexts[i], health, maxHealth, noPartyPercentEnabled)
            end
        end
    end

    callbacks.noPetPercent = function(value)
        configCache.noPetPercent = value
        configCache.lastUpdate = GetTime()
        Setup.UpdatePetTexts()
    end

    callbacks.noTotPercent = function(value)
        configCache.noTotPercent = value
        configCache.lastUpdate = GetTime()
        Setup:UpdateTargetOfTargetTexts()
    end

    callbacks.noPartyPercent = function(value)
        configCache.noPartyPercent = value
        for i = 1, 4 do
            if UnitExists("party" .. i) and Setup.partyHealthBars[i] then
                local health = UnitHealth("party" .. i)
                local maxHealth = UnitHealthMax("party" .. i)
                Setup.partyHealthBars[i].max = maxHealth
                Setup.partyHealthBars[i]:SetValue(health)

                partyText(Setup.partyHealthPercentTexts[i], health, maxHealth, value)
            end
        end
    end

    callbacks.colorReaction = function(value)
        Setup.framesState.colorReaction = value
        Setup.framesState:updateAllColors()
    end

    callbacks.colorClass = function(value)
        Setup.framesState.colorClass = value
        Setup.framesState:updateAllColors()
    end

    callbacks.frameFont = function(value)
        fontPath = GetFontPath(value)
        Setup.UpdatePetTexts()
        Setup:UpdateTargetOfTargetTexts()
        callbacks.miniPartyTextMaxShow(configCache.miniPartyTextMaxShow)
        PetName:SetFont(fontPath, mini.name, "")
        TargetofTargetName:SetFont(fontPath, mini.name, "")
        for i = 1, 4 do
            local partyName = getglobal("PartyMemberFrame" .. i .. "Name")
            if partyName then
                partyName:SetFont(fontPath, mini.name, "")
            end
        end
    end

    callbacks.petFrameScale = function(value)
        PetFrame:SetScale(value)
    end

    callbacks.partyFrameScale = function(value)
        for i = 1, 4 do
            _G['PartyMemberFrame' .. i]:SetScale(value)
        end
    end

    callbacks.totFrameScale = function(value)
        TargetofTargetFrame:SetScale(value)
    end

    callbacks.cutoutColor = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetCutoutColor(value[1], value[2], value[3]) end
        if Setup.petManaBar then Setup.petManaBar:SetCutoutColor(value[1], value[2], value[3]) end
        if Setup.totHealthBar then Setup.totHealthBar:SetCutoutColor(value[1], value[2], value[3]) end
        if Setup.totManaBar then Setup.totManaBar:SetCutoutColor(value[1], value[2], value[3]) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetCutoutColor(value[1], value[2], value[3]) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetCutoutColor(value[1], value[2], value[3]) end
        end
    end

    callbacks.pulseColor = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetPulseColor(value[1], value[2], value[3]) end
        if Setup.petManaBar then Setup.petManaBar:SetPulseColor(value[1], value[2], value[3]) end
        if Setup.totHealthBar then Setup.totHealthBar:SetPulseColor(value[1], value[2], value[3]) end
        if Setup.totManaBar then Setup.totManaBar:SetPulseColor(value[1], value[2], value[3]) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetPulseColor(value[1], value[2], value[3]) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetPulseColor(value[1], value[2], value[3]) end
        end
    end

    callbacks.enablePulse = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetPulseAnimation(value) end
        if Setup.petManaBar then Setup.petManaBar:SetPulseAnimation(value) end
        if Setup.totHealthBar then Setup.totHealthBar:SetPulseAnimation(value) end
        if Setup.totManaBar then Setup.totManaBar:SetPulseAnimation(value) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetPulseAnimation(value) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetPulseAnimation(value) end
        end
    end

    callbacks.enableCutout = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetCutoutAnimation(value) end
        if Setup.petManaBar then Setup.petManaBar:SetCutoutAnimation(value) end
        if Setup.totHealthBar then Setup.totHealthBar:SetCutoutAnimation(value) end
        if Setup.totManaBar then Setup.totManaBar:SetCutoutAnimation(value) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetCutoutAnimation(value) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetCutoutAnimation(value) end
        end
    end

    -- ═══ 小队刷新 ═══
    -- 抽成独立函数: 事件处理器和延迟重试帧共用。1.12 里 reload/进图后
    -- UnitExists("partyN") 可能已 true 而 UnitHealth/UnitHealthMax 仍返回 0,
    -- 只在 PLAYER_ENTERING_WORLD 跑一次且无重试, 会让"满血站桩的队友"血条永久消失。
    local pendingParty = {}
    local function PaintParty(index)
        if not index then
            for i in pairs(pendingParty) do pendingParty[i] = nil end
        end
        if DFUI.raidHidesParty then return end
        local now = GetTime()
        if configCache.noPartyPercent == nil or (now - configCache.lastUpdate > 1) then
            configCache.noPartyPercent = DFUI:GetTempDB("Mini", "noPartyPercent")
            configCache.lastUpdate = now
        end
        local value = configCache.noPartyPercent
        for i = index or 1, index or 4 do
            local hpBar = Setup.partyHealthBars[i]
            local mpBar = Setup.partyManaBars[i]
            local pctText = Setup.partyHealthPercentTexts[i]
            local offBg = Setup.partyOfflineBgs and Setup.partyOfflineBgs[i]
            local offText = Setup.partyOfflineTexts and Setup.partyOfflineTexts[i]

            if UnitExists("party" .. i) and hpBar then
                if not UnitIsConnected("party" .. i) then
                    hpBar:Hide()
                    if mpBar then mpBar:Hide() end
                    if pctText then partyText(pctText, 0, 0, value) end
                    if offBg then offBg:Show() end
                    if offText then offText:Show() end
                else
                    if offBg then offBg:Hide() end
                    if offText then offText:Hide() end

                    local health = UnitHealth("party" .. i)
                    local maxHealth = UnitHealthMax("party" .. i)
                    -- 只看 maxHealth: health == 0 是死亡队友, 该显示空条而不是整条消失
                    if maxHealth > 0 then
                        hpBar:Show()
                        hpBar.max = maxHealth
                        hpBar:SetValue(health)

                        local mana = UnitMana("party" .. i)
                        local maxMana = UnitManaMax("party" .. i)
                        if mpBar then
                            if maxMana > 0 then
                                mpBar:Show()
                                mpBar.max = maxMana
                                mpBar:SetValue(mana > 0 and mana or 0.001)

                                local r, g, b = GetPowerColor(UnitPowerType("party" .. i))
                                mpBar:SetFillColor(r, g, b)
                            else
                                mpBar:Hide()
                            end
                        end

                        if pctText then partyText(pctText, health, maxHealth, value) end
                    else
                        -- 数据还没到位: 藏条但不清空, 等重试帧或 UNIT_MAXHEALTH 补
                        hpBar:Hide()
                        if mpBar then mpBar:Hide() end
                        if pctText then partyText(pctText, 0, 0, value) end
                    end
                end
            else
                -- 该槽位没人了: 条也要藏, 否则旧名单的填充会残留
                if hpBar then hpBar:Hide() end
                if mpBar then mpBar:Hide() end
                if pctText then partyText(pctText, 0, 0, value) end
                if offBg then offBg:Hide() end
                if offText then offText:Hide() end
            end
        end
    end

    local f = CreateFrame("Frame")
    local painting, FlushParty
    local function RefreshParty(index)
        -- Only a recursive event raised by a paint hook needs a later pass.
        if painting then
            pendingParty[index or "all"] = true
            f:SetScript("OnUpdate", FlushParty)
            return
        end
        painting = true
        local ok,err = pcall(PaintParty,index)
        painting = nil
        if not ok then error(err,0) end
    end
    DFUI.RefreshMiniParty=RefreshParty

    -- 在场队友的 UnitHealthMax 是否已经就绪(没组队 = 天然就绪)
    local function PartyDataReady()
        for i = 1, 4 do
            if UnitExists("party" .. i) and UnitHealthMax("party" .. i) <= 0 then
                return false
            end
        end
        return true
    end

    -- 延迟重试帧: 每 0.5s 补跑一次 RefreshParty, 直到数据就绪或超过 8s 放弃。
    -- 不能只跑固定几轮: 站桩时队友血量数值不变, 不会有任何 UNIT_HEALTH 来兜底,
    -- 一旦 PEW 那一次撞上"数据没就绪"就永久空条 —— 这正是"站桩 rl 才出问题、
    -- 战斗中 rl 没事(数值在变, 会自己冲掉错误状态)"的由来。
    local partyRetry = CreateFrame("Frame")
    partyRetry:Hide()
    partyRetry.elapsed = 0
    partyRetry.nextAt = 0.5
    partyRetry:SetScript("OnUpdate", function()
        this.elapsed = this.elapsed + (arg1 or 0)   -- 1.12: OnUpdate 的 elapsed 在全局 arg1
        if this.elapsed < this.nextAt then return end
        this.nextAt = this.elapsed + 0.5

        RefreshParty()
        if Setup.framesState then Setup.framesState:updatePartyColors() end

        if PartyDataReady() or this.elapsed > 8 then
            this:Hide()
            DFUI.activeScripts["MiniPartyRetry"] = false
        end
    end)
    local function ArmPartyRetry()
        partyRetry.elapsed = 0
        partyRetry.nextAt = 0.5
        partyRetry:Show()
        DFUI.activeScripts["MiniPartyRetry"] = true
    end
    DFUI.activeScripts["MiniPartyRetry"] = false

    local partyIndex = {party1=1, party2=2, party3=3, party4=4}
    local leavingWorld
    local batch = {}
    FlushParty = function()
        f:SetScript("OnUpdate", nil)
        if pendingParty.all then
            RefreshParty()
            if Setup.framesState then Setup.framesState:updatePartyColors() end
            return
        end
        if pendingParty.colors then
            pendingParty.colors = nil
            if Setup.framesState then Setup.framesState:updatePartyColors() end
        end
        -- Drain before painting. A hook can queue the very same unit again.
        for i=1,4 do batch[i],pendingParty[i]=pendingParty[i],nil end
        for index=1,4 do
            if batch[index] and not DFUI.raidHidesParty then
                RefreshParty(index)
                Setup.framesState:updatePartyColors(index)
            end
        end
    end
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    -- 上限事件不能少: reload 后 UnitHealthMax 先返回 0、稍后才补真值, 而补真值时
    -- 发的是 UNIT_MAXHEALTH 而不是 UNIT_HEALTH。不听就没有重绘时机, 条会停在 0 宽。
    -- 注意能量/怒气的上限走各自独立的事件, 不会发 UNIT_MAXMANA
    local resources = {
        UNIT_HEALTH=true, UNIT_MANA=true, UNIT_ENERGY=true, UNIT_RAGE=true, UNIT_FOCUS=true,
        UNIT_MAXHEALTH=true, UNIT_MAXMANA=true, UNIT_MAXRAGE=true, UNIT_MAXENERGY=true
    }
    for name in pairs(resources) do f:RegisterEvent(name) end
    f:RegisterEvent("UNIT_PET")
    f:RegisterEvent("PARTY_MEMBERS_CHANGED")
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("UNIT_TARGET")
    f:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    f:SetScript("OnEvent", function()
        if event == "PLAYER_LEAVING_WORLD" then
            leavingWorld = true
            f:SetScript("OnUpdate", nil)
            for i in pairs(pendingParty) do pendingParty[i] = nil end
            partyRetry:Hide()
            DFUI.activeScripts["MiniPartyRetry"] = false
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then leavingWorld = nil end
        if event == "PLAYER_TARGET_CHANGED" then
            if Setup.totHealthBar then Setup.totHealthBar:SuppressCutout() end
            if Setup.totManaBar then Setup.totManaBar:SuppressCutout() end
        elseif event == "UPDATE_SHAPESHIFT_FORMS" then
            if Setup.totHealthBar then Setup.totHealthBar:SuppressCutout() end
            if Setup.totManaBar then Setup.totManaBar:SuppressCutout() end
            for i = 1, 4 do
                if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SuppressCutout() end
                if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SuppressCutout() end
            end
        end

        if leavingWorld then return end
        if event == "PLAYER_ENTERING_WORLD" or event == "UNIT_PET" or
            (resources[event] and arg1 == "pet") then
            Setup.UpdatePetTexts()
        end
        if event == "PLAYER_ENTERING_WORLD" or event == "PARTY_MEMBERS_CHANGED" then
            local changed = event == "PARTY_MEMBERS_CHANGED"
            RefreshParty()
            if changed then
                -- Class tokens may still refer to the old roster until the next frame.
                pendingParty.colors = true
                f:SetScript("OnUpdate", FlushParty)
            elseif Setup.framesState then
                Setup.framesState:updatePartyColors()
            end
            ArmPartyRetry()
        elseif resources[event] and not DFUI.raidHidesParty and partyIndex[arg1] then
            local index = partyIndex[arg1]
            RefreshParty(index)
            if Setup.framesState then Setup.framesState:updatePartyColors(index) end
        end
        if event == "PLAYER_ENTERING_WORLD" or
        event == "PLAYER_TARGET_CHANGED" or
        (event == "UNIT_TARGET" and arg1 == "target") or
        (event == "UNIT_HEALTH" and arg1 == "targettarget") then
            Setup.framesState:updateToTColor()
        end
        -- 不再 UnregisterEvent("PLAYER_ENTERING_WORLD"):
        -- 每次进图/切实例都要重刷一遍, 单次机会正是 reload 后条丢失的直接原因
    end)

    -- execute callbacks
    DFUI:NewCallbacks("Mini", callbacks)
end)
