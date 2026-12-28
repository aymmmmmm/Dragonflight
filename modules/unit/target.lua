DFUI:NewDefaults("Target", {
    enabled = {true},
    targetDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    targetColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改目标颜色", nil, nil},
    frameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 3, "调整框架大小", "「目标的目标」框体一起缩放。", nil},
    textShow = {true, "checkbox", nil, nil, "文字", 4, "显示生命值和法力值文字", nil, nil},
    textMaxShow = {true, "checkbox", nil, "textShow", "文字", 5, "显示最大生命值和法力值文字", "只能取得生命值百分比的目标不显示最大生命值。", nil},
    noPercent = {true, "checkbox", nil, "textShow", "文字", 6, "仅显示当前数值，不显示百分比", "只能取得生命值百分比的目标仍显示百分比。", nil},
    textColoringHealth = {false, "checkbox", nil, "textShow", "文字", 7, "根据生命值百分比着色文字", nil, nil},
    textColoringResource = {false, "checkbox", nil, "textShow", "文字", 8, "根据资源(法力/怒气/能量)百分比着色文字", nil, nil},
    frameFont = {"BigNoodleTitling", "dropdown", {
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
    }, nil, "文字", 9, "更改目标框架使用的字体", nil, nil},
    healthSize = {DFUI.Typography.unit.healthSize, "slider", {8, 20, 1}, "textShow", "文字", 10, "生命值文字字体大小", "文字放不下时自动缩小。百分比最大 11 号。", nil},
    manaSize = {DFUI.Typography.unit.manaSize, "slider", {8, 20, 1}, "textShow", "文字", 11, "法力值文字字体大小", "资源条较矮，超过 12 号时按 12 号显示。", nil},
    nameSize = {DFUI.Typography.unit.nameSize, "slider", {6, 16, 1}, nil, "文字", 12, "目标名字文字字体大小", nil, nil},
    levelSize = {DFUI.Typography.unit.levelSize, "slider", {6, 16, 1}, nil, "文字", 13, "目标等级文字字体大小", nil, nil},
    colorReaction = {true, "checkbox", nil, nil, "生命值条", 14, "根据目标反应着色生命值条", nil, nil},
    colorClass = {false, "checkbox", nil, nil, "生命值条", 15, "根据目标职业着色生命值条", nil, nil},
    enablePulse = {true, "checkbox", nil, nil, "生命值条", 16, "启用生命值条脉冲动画", nil, nil},
    pulseColor = {{1, 1, 1}, "colour", nil, "enablePulse", "生命值条", 17, "脉冲动画颜色", nil, nil},
    enableCutout = {true, "checkbox", nil, nil, "生命值条", 18, "显示生命值损失动画", nil, nil},
    cutoutColor = {{1, 0, 0}, "colour", nil, "enableCutout", "生命值条", 19, "生命值损失动画颜色", nil, nil},
})

DFUI:NewMod("Target", 1, function()
    local U=DFUI_Libs.libunitscan
    local configCache = {
        noPercent = nil,
        textMaxShow = nil,
        textColoringHealth = nil,
        textColoringResource = nil,
        lastUpdate = 0,
        lastLayoutMode = nil,
    }

    local Setup = {
        texpath = DFUI:GetInfoOrCons("tex").."unitframes\\",
        texpath2 = DFUI:GetInfoOrCons("tex").."ui\\",
        fontpath = DFUI:GetInfoOrCons("font"),

        combatOverlay = nil,
        combatOverlayTex = nil,

        texts = {
            healthPercent = nil,
            healthValue = nil,
            healthPercentShow = true,
            manaPercent = nil,
            manaValue = nil,
            manaPercentShow = true,
            config = {
                font = DFUI.Typography.face,
                healthFontSize = DFUI.Typography.unit.healthSize,
                manaFontSize = DFUI.Typography.unit.manaSize,
                nameFontSize = DFUI.Typography.unit.nameSize,
                levelFontSize = DFUI.Typography.unit.levelSize,
                outline = "OUTLINE",
                healthColor = {1, 1, 1},
                manaColor = {1, 1, 1},
            }
        },

        barColorState = {
            colorReaction = false,
            colorClass = false,
        }
    }

    function Setup:KillBlizz()
        TargetFrameHealthBar:SetScript("OnEnter", nil)
        TargetFrameHealthBar:SetScript("OnLeave", nil)
        TargetFrameNameBackground:SetTexture(nil)
        TargetFrameHealthBar:Hide()
        TargetFrameManaBar:Hide()
        -- 永久锁死 Turtle 自定义 HP 文本(挂在 TargetFrameTextureFrame, 血条 Hide 盖不到),
        -- 不依赖 ShaguTweaks 兜底; 仿 player.lua 写法
        if TargetHPText then
            TargetHPText:Hide()
            TargetHPText.Show = function() end
        end
        if TargetHPPercText then
            TargetHPPercText:Hide()
            TargetHPPercText.Show = function() end
        end
    end

    function Setup:HealthBar()
        self.healthBar = CreateStatusBar(TargetFrame, 129, 30)
        self.healthBar:SetPoint('TOPRIGHT', TargetFrame, 'TOPRIGHT', -100, -29)
        self.healthBar:SetFrameLevel(TargetFrame:GetFrameLevel())
        self.healthBar:SetTextures(self.texpath .. 'healthDF2.tga')
        if UnitExists('target') then
            local cur, max, status = GetUnitRealHealth('target')
            if status == "none" then
                self.healthBar:Hide()
            else
                self.healthBar:Show()
                self.healthBar.max = max
                self.healthBar:SetValue(cur)
            end
        end
        local cutoutColor = DFUI:GetTempDB('Target', 'cutoutColor')
        local pulseColor = DFUI:GetTempDB('Target', 'pulseColor')
        self.healthBar:SetCutoutColor(cutoutColor[1], cutoutColor[2], cutoutColor[3], 1)
        self.healthBar:SetPulseColor(pulseColor[1], pulseColor[2], pulseColor[3], 1)
    end

    function Setup:HealthBarText()
        local cfg = self.texts.config

        self.texts.healthTextFrame = CreateFrame("Frame", nil, TargetFrame)
        self.texts.healthTextFrame:SetAllPoints(self.healthBar)
        self.texts.healthTextFrame:SetFrameStrata(TargetFrame:GetFrameStrata())
        self.texts.healthTextFrame:SetFrameLevel(TargetFrame:GetFrameLevel() + 2)

        self.texts.healthPercent = self.texts.healthTextFrame:CreateFontString(nil)
        self.texts.healthPercent:SetFont(cfg.font, cfg.healthFontSize, cfg.outline)
        self.texts.healthPercent:SetPoint('LEFT', self.healthBar, 'LEFT', 5, 0)

        self.texts.healthValue = self.texts.healthTextFrame:CreateFontString(nil)
        self.texts.healthValue:SetFont(cfg.font, cfg.healthFontSize, cfg.outline)
        self.texts.healthValue:SetPoint('RIGHT', self.healthBar, 'RIGHT', -5, 0)

    end

    function Setup:ManaBar()
        self.manaBar = CreateStatusBar(TargetFrame, 129, 12)
        self.manaBar:SetPoint('TOPRIGHT', TargetFrame, 'TOPRIGHT', -100, -53)
        self.manaBar:SetFrameLevel(TargetFrame:GetFrameLevel())
        self.manaBar:SetTextures(self.texpath .. 'UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp')
        if UnitExists('target') then
            local maxMana = UnitManaMax('target')
            if maxMana > 0 then
                self.manaBar:Show()
                self.manaBar.max = maxMana
                local mana = UnitMana('target')
                self.manaBar:SetValue(mana > 0 and mana or 0.001)
                local r, g, b = GetPowerColor(UnitPowerType('target'))
                self.manaBar:SetFillColor(r, g, b, 1)
            else
                self.manaBar:Hide()
            end
        end
        local cutoutColor = DFUI:GetTempDB('Target', 'cutoutColor')
        local pulseColor = DFUI:GetTempDB('Target', 'pulseColor')
        self.manaBar:SetCutoutColor(cutoutColor[1], cutoutColor[2], cutoutColor[3], 1)
        self.manaBar:SetPulseColor(pulseColor[1], pulseColor[2], pulseColor[3], 1)
    end

    function Setup:ManaBarText()
        local cfg = self.texts.config

        self.texts.manaTextFrame = CreateFrame("Frame", nil, TargetFrame)
        self.texts.manaTextFrame:SetAllPoints(self.manaBar)
        self.texts.manaTextFrame:SetFrameStrata(TargetFrame:GetFrameStrata())
        self.texts.manaTextFrame:SetFrameLevel(TargetFrame:GetFrameLevel() + 2)

        self.texts.manaPercent = self.texts.manaTextFrame:CreateFontString(nil)
        self.texts.manaPercent:SetFont(cfg.font, cfg.manaFontSize, cfg.outline)
        self.texts.manaPercent:SetPoint('LEFT', self.manaBar, 'LEFT', 5, 0)

        self.texts.manaValue = self.texts.manaTextFrame:CreateFontString(nil)
        self.texts.manaValue:SetFont(cfg.font, cfg.manaFontSize, cfg.outline)
        self.texts.manaValue:SetPoint('RIGHT', self.manaBar, 'RIGHT', -12, 0)
    end

    function Setup:Border(file)
        TargetFrameTexture:SetTexture(self.texpath .. file)
        TargetFrameTexture:SetTexCoord(0, 1, 0, 1)
    end

    function Setup:FrameTextures()
        self:Border("UI-TargetingFrameDF1.blp")
        TargetFrameTexture:ClearAllPoints()
        TargetFrameTexture:SetWidth(256)
        TargetFrameTexture:SetHeight(128)
        TargetFrameTexture:SetPoint("TOPRIGHT", TargetFrame, "TOPRIGHT", 0, 0)
        TargetFrameTexture:SetDrawLayer("BACKGROUND")
        TargetFrameBackground:ClearAllPoints()
        TargetFrameBackground:SetWidth(256)
        TargetFrameBackground:SetHeight(128)
        TargetFrameBackground:SetPoint("TOPRIGHT", TargetFrame, "TOPRIGHT", 0, 0)
        TargetFrameBackground:SetTexture(self.texpath .. "UI-TargetingFrameDF1-Background.blp")
        TargetFrameBackground:SetTexCoord(0, 1, 0, 1)
        TargetFrameBackground:SetDrawLayer("BACKGROUND")
    end

    function Setup:Portrait()
        -- 标准及精英边框的内孔中心约为 (185,44)。
        TargetFrame.portrait:ClearAllPoints()
        TargetFrame.portrait:SetPoint("CENTER", TargetFrame, "TOPRIGHT", -71, -44)
        TargetFrame.portrait:SetHeight(62)
        TargetFrame.portrait:SetWidth(62)
    end

    function Setup:NameText()
        local cfg = self.texts.config
        TargetFrame.name:ClearAllPoints()
        TargetFrame.name:SetPoint("CENTER", TargetFrame, "CENTER", -40, 25)
        TargetFrame.name:SetJustifyH("RIGHT")
        TargetFrame.name:SetFont(cfg.font, cfg.nameFontSize, "")
        DFUI.Typography.Shadow(TargetFrame.name)
        TargetFrame.name:SetTextColor(unpack(DFUI.Typography.gold))
    end

    function Setup:LevelText()
        local cfg = self.texts.config
        TargetLevelText:ClearAllPoints()
        TargetLevelText:SetPoint("CENTER", TargetFrame, "CENTER", -102, 25)
        DFUI.Typography.Level(TargetLevelText, cfg.font, cfg.levelFontSize)
        TargetLevelText:SetTextColor(unpack(DFUI.Typography.gold))
    end

    function Setup:UpdateTexts(health,maxHealth,status)
        if not UnitExists("target") then return end

        local now = GetTime()
        if configCache.noPercent == nil or configCache.textColoringHealth == nil or configCache.textColoringResource == nil or (now - configCache.lastUpdate > 1) then
            configCache.noPercent = DFUI:GetTempDB("Target", "noPercent")
            configCache.textMaxShow = DFUI:GetTempDB("Target", "textMaxShow")
            configCache.textColoringHealth = DFUI:GetTempDB("Target", "textColoringHealth")
            configCache.textColoringResource = DFUI:GetTempDB("Target", "textColoringResource")
            configCache.lastUpdate = now
        end

        if not status then health,maxHealth,status=GetUnitRealHealth("target") end
        local healthPercent = maxHealth > 0 and health / maxHealth or 0
        local healthPercentInt = math.floor(healthPercent * 100)

        -- 按数据状态决定文本:
        --   real    → "1500/5000" + "30%"
        --   percent → 只显示 "30%" 避免假装绝对值
        --   none    → 完全清空(友善 NPC)
        local healthText, percentText
        if status == "none" then
            healthText, percentText = "", ""
        elseif status == "percent" then
            healthText = healthPercentInt .. "%"
            percentText = ""
        else
            healthText = FormatNumber(health) .. (configCache.textMaxShow and "/" .. FormatNumber(maxHealth) or "")
            percentText = healthPercentInt .. "%"
        end

        local mana = UnitMana("target")
        local maxMana = UnitManaMax("target")
        local manaPercent = maxMana > 0 and mana / maxMana or 0
        local manaPercentInt = math.floor(manaPercent * 100)

        local noPercentEnabled = configCache.noPercent
        local coloringHealthEnabled = configCache.textColoringHealth
        local coloringResourceEnabled = configCache.textColoringResource

        local isDead = U.PendingDeath(self,"target") or UnitIsDead("target") or UnitIsGhost and UnitIsGhost("target")

        -- reanchor only when layout mode changes
        if configCache.lastLayoutMode ~= noPercentEnabled then
            configCache.lastLayoutMode = noPercentEnabled
            if noPercentEnabled then
                self.texts.healthValue:ClearAllPoints()
                self.texts.healthValue:SetPoint('CENTER', self.healthBar, 'CENTER', 0, 0)
                self.texts.manaValue:ClearAllPoints()
                self.texts.manaValue:SetPoint('CENTER', self.manaBar, 'CENTER', 0, 0)
            else
                self.texts.healthValue:ClearAllPoints()
                self.texts.healthValue:SetPoint('RIGHT', self.healthBar, 'RIGHT', -5, 0)
                self.texts.manaValue:ClearAllPoints()
                self.texts.manaValue:SetPoint('RIGHT', self.manaBar, 'RIGHT', -5, 0)
            end
        end

        local t = self.texts
        DFUI.Typography.Bar(t.healthValue, t.healthPercent, isDead and "" or healthText,
            (isDead or noPercentEnabled) and "" or percentText, 119, 30, t.config.healthFontSize, t.config.font)
        local manaText = maxMana > 0 and (FormatNumber(mana) .. (configCache.textMaxShow and "/" .. FormatNumber(maxMana) or "")) or ""
        DFUI.Typography.Bar(t.manaValue, t.manaPercent, manaText,
            (maxMana > 0 and not noPercentEnabled) and manaPercentInt .. "%" or "", 119, 12, t.config.manaFontSize, t.config.font)

        local r, g, b

        if coloringHealthEnabled then
            r = 1
            g = healthPercent
            b = healthPercent
            self.texts.healthPercent:SetTextColor(r, g, b)
            self.texts.healthValue:SetTextColor(r, g, b)
        else
            self.texts.healthPercent:SetTextColor(1, 1, 1)
            self.texts.healthValue:SetTextColor(1, 1, 1)
        end

        if coloringResourceEnabled then
            r = 1
            g = manaPercent
            b = manaPercent
            self.texts.manaPercent:SetTextColor(r, g, b)
            self.texts.manaValue:SetTextColor(r, g, b)
        else
            self.texts.manaPercent:SetTextColor(1, 1, 1)
            self.texts.manaValue:SetTextColor(1, 1, 1)
        end
        DFUI.Tweaks:TextColors("target",self.texts)
    end

    function Setup:HookDeadText()
        local originalCheckDead = _G.TargetFrame_CheckDead
        if type(originalCheckDead)~="function" then return end
        _G.TargetFrame_CheckDead = function()
            originalCheckDead()
            if TargetDeadText then
                TargetDeadText:SetFont(Setup.texts.config.font, 12, 'OUTLINE')
                TargetDeadText:SetShadowOffset(0, 0)
                TargetDeadText:SetTextColor(.8, .8, .8)
                TargetDeadText:ClearAllPoints()
                TargetDeadText:SetPoint('CENTER', Setup.healthBar, 'CENTER', 0, 0)
            end
        end
    end

    function Setup:HookClassification()
        function _G.TargetFrame_CheckClassification()
            local classification = UnitClassification('target')
            if (classification == 'worldboss') then
                Setup:Border('UI-TargetingFrame-Boss.blp')
            elseif (classification == 'rareelite') then
                Setup:Border('UI-TargetingFrame-RareElite.blp')
            elseif (classification == 'elite') then
                Setup:Border('UI-TargetingFrame-Elite.blp')
            elseif (classification == 'rare') then
                Setup:Border('UI-TargetingFrame-Rare.blp')
            else
                Setup:Border('UI-TargetingFrameDF1.blp')
            end
            TargetFrameTexture:SetWidth(256)
            TargetFrameTexture:SetHeight(128)
        end
    end

    function Setup:CheckTargetTapped()
        if not UnitExists('target') or not self.healthBar then return end

        if UnitIsPlayer('target') then
            self.healthBar:SetFillColor(0, 1, 0, 1)
            return
        end

        if UnitIsTapped('target') and not UnitIsTappedByPlayer('target') then
            self.healthBar:SetFillColor(0.5, 0.5, 0.5, 1)
        else
            self.healthBar:SetFillColor(0, 1, 0, 1)
        end
    end

    function Setup:UpdateBarColor()
        if not UnitExists('target') or not self.healthBar then return end

        if not UnitIsPlayer('target') and UnitIsTapped('target') and not UnitIsTappedByPlayer('target') then
            self.healthBar:SetFillColor(0.5, 0.5, 0.5, 1)
            return
        end

        if self.barColorState.colorClass and UnitIsPlayer('target') then
            local _, class = UnitClass('target')
            local color = DFUI:GetClassColor(class)
            if color then
                self.healthBar:SetFillColor(color.r, color.g, color.b, 1)
                return
            end
        end

        if self.barColorState.colorReaction then
            local reaction = UnitReaction('player', 'target')
            if reaction then
                if reaction <= 2 then
                    self.healthBar:SetFillColor(1, 0, 0, 1)  -- hostile - Red
                elseif reaction == 3 or reaction == 4 then
                    self.healthBar:SetFillColor(1, 1, 0, 1)  -- neutral - Yellow
                else
                    self.healthBar:SetFillColor(0, 1, 0, 1)  -- friendly - Green
                end
                return
            end
        end

        self.healthBar:SetFillColor(0, 1, 0, 1)
    end

    function Setup:Run()
        self:FrameTextures()
        self:HealthBar()
        self:HealthBarText()
        self:ManaBar()
        self:ManaBarText()
        self:Portrait()
        self:NameText()
        self:LevelText()
        self:UpdateTexts()
    end

    -- callbacks
    local callbacks = {}

    callbacks.targetDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Target", "targetDarkMode")
        local targetColor = DFUI:GetTempDB("Target", "targetColor")
        local r, g, b = targetColor[1] * (1 - intensity), targetColor[2] * (1 - intensity), targetColor[3] * (1 - intensity)
        local color = value and {r, g, b} or {1, 1, 1}

        DFUI.Tweaks:TintMapTexture(TargetFrameTexture, color[1], color[2], color[3])
        TargetFrameBackground:SetVertexColor(color[1], color[2], color[3])
    end

    callbacks.targetColor = function(value)
        local intensity = DFUI:GetTempDB("Target", "targetDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

        DFUI.Tweaks:TintMapTexture(TargetFrameTexture, r, g, b)
        TargetFrameBackground:SetVertexColor(r, g, b)
    end

    callbacks.textShow = function(value)
        if value then
            Setup.texts.healthPercent:Show()
            Setup.texts.healthValue:Show()
            Setup.texts.manaPercent:Show()
            Setup.texts.manaValue:Show()
        else
            Setup.texts.healthPercent:Hide()
            Setup.texts.healthValue:Hide()
            Setup.texts.manaPercent:Hide()
            Setup.texts.manaValue:Hide()
        end
    end

    callbacks.textMaxShow = function(value)
        configCache.textMaxShow = value
        configCache.lastUpdate = GetTime()
        Setup:UpdateTexts()
    end

    callbacks.noPercent = function(value)
        configCache.noPercent = value
        configCache.lastUpdate = GetTime()
        Setup:UpdateTexts()
    end

    callbacks.textColoringHealth = function(value)
        configCache.textColoringHealth = value
        configCache.lastUpdate = GetTime()
        Setup:UpdateTexts()
    end

    callbacks.textColoringResource = function(value)
        configCache.textColoringResource = value
        configCache.lastUpdate = GetTime()
        Setup:UpdateTexts()
    end

    callbacks.healthSize = function(value)
        Setup.texts.config.healthFontSize = value
        Setup:UpdateTexts()
    end

    callbacks.manaSize = function(value)
        Setup.texts.config.manaFontSize = value
        Setup:UpdateTexts()
    end

    callbacks.nameSize = function(value)
        Setup.texts.config.nameFontSize = value
        TargetFrame.name:SetFont(Setup.texts.config.font, value, "")
    end

    callbacks.levelSize = function(value)
        Setup.texts.config.levelFontSize = value
        DFUI.Typography.Level(TargetLevelText, Setup.texts.config.font, value)
    end

    callbacks.frameFont = function(value)
        local fontPath = GetFontPath(value)

        Setup.texts.config.font = fontPath
        Setup:UpdateTexts()
        Setup:NameText()
        Setup:LevelText()
        if TargetDeadText then
            TargetDeadText:SetFont(fontPath, 12, 'OUTLINE')
            TargetDeadText:SetTextColor(.8, .8, .8)
        end
    end

    callbacks.colorReaction = function(value)
        Setup.barColorState.colorReaction = value
        Setup:UpdateBarColor()
    end

    callbacks.colorClass = function(value)
        Setup.barColorState.colorClass = value
        Setup:UpdateBarColor()
    end

    callbacks.cutoutColor = function(value)
        if Setup.healthBar then
            Setup.healthBar:SetCutoutColor(value[1], value[2], value[3], 1)
        end
        if Setup.manaBar then
            Setup.manaBar:SetCutoutColor(value[1], value[2], value[3], 1)
        end
    end

    callbacks.pulseColor = function(value)
        if Setup.healthBar then
            Setup.healthBar:SetPulseColor(value[1], value[2], value[3], 1)
        end
        if Setup.manaBar then
            Setup.manaBar:SetPulseColor(value[1], value[2], value[3], 1)
        end
    end

    callbacks.enablePulse = function(value)
        if Setup.healthBar then
            Setup.healthBar:SetPulseAnimation(value)
        end
        if Setup.manaBar then
            Setup.manaBar:SetPulseAnimation(value)
        end
    end

    callbacks.enableCutout = function(value)
        if Setup.healthBar then
            Setup.healthBar:SetCutoutAnimation(value)
        end
        if Setup.manaBar then
            Setup.manaBar:SetCutoutAnimation(value)
        end
    end

    callbacks.frameScale = function(value)
        DFUI:ScaleFrame(TargetFrame, value, TargetofTargetFrame)
    end

    -- event handler
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("PLAYER_DEAD")
    f:RegisterEvent("PLAYER_ALIVE")
    f:RegisterEvent("PLAYER_UNGHOST")
    f:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("UNIT_HEALTH")
    f:RegisterEvent("UNIT_FLAGS")
    f:RegisterEvent("PARTY_MEMBERS_CHANGED")
    f:RegisterEvent("PARTY_MEMBER_ENABLE")
    f:RegisterEvent("PARTY_MEMBER_DISABLE")
    f:RegisterEvent("RAID_ROSTER_UPDATE")
    f:RegisterEvent("UNIT_MANA")
    f:RegisterEvent("UNIT_ENERGY")
    f:RegisterEvent("UNIT_RAGE")
    f:RegisterEvent("UNIT_FOCUS")
    -- 上限事件不能少: 单位上限变化(reload 后补真值、光环加成、升级)只发 UNIT_MAXHEALTH/
    -- UNIT_MAXMANA。不听就没有重绘时机, 条会按旧 max 画错比例。下面 arg1 == "target"
    -- 那一支已覆盖它们的判定。
    -- 注意能量/怒气的上限走各自独立的事件, 不会发 UNIT_MAXMANA
    f:RegisterEvent("UNIT_MAXHEALTH")
    f:RegisterEvent("UNIT_MAXMANA")
    f:RegisterEvent("UNIT_MAXRAGE")
    f:RegisterEvent("UNIT_MAXENERGY")
    -- 德鲁伊变形会改变资源类型，颜色要跟着更新
    f:RegisterEvent("UNIT_DISPLAYPOWER")
    -- 目标由友好或中立变为敌对时血量可能不变，颜色要跟着更新
    f:RegisterEvent("UNIT_FACTION")

    local function UpdatePowerColor()
        local r, g, b = GetPowerColor(UnitPowerType('target'))
        Setup.manaBar:SetFillColor(r, g, b, 1)
    end

    f:SetScript("OnEvent", function()
        if event == "PLAYER_TARGET_CHANGED" then
            if Setup.healthBar then Setup.healthBar:SuppressCutout() end
            if Setup.manaBar then Setup.manaBar:SuppressCutout() end
        elseif event == "UPDATE_SHAPESHIFT_FORMS" then
            if Setup.healthBar then Setup.healthBar:SuppressCutout() end
            if Setup.manaBar then Setup.manaBar:SuppressCutout() end
        end

        local life=U.PlayerLife(Setup,event)
        local rebind=event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_ENTERING_WORLD"
        -- A selected teammate can change health or connectivity without a
        -- second event for "target". Check the live identity, never the name.
        local roster=event=="PARTY_MEMBERS_CHANGED" or event=="RAID_ROSTER_UPDATE"
            or event=="PARTY_MEMBER_ENABLE" or event=="PARTY_MEMBER_DISABLE"
        local healthEvent=event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_FLAGS"
        if event=="UNIT_FACTION" then
            if arg1=="target" or arg1=="player" then
                Setup:CheckTargetTapped()
                Setup:UpdateBarColor()
            end
        elseif rebind or (life and UnitIsUnit("player","target"))
            or arg1=="target" or (healthEvent and arg1 and UnitIsUnit(arg1,"target"))
            or (roster and UnitExists("target") and UnitIsPlayer("target")) then
            local hp,mp=Setup.healthBar,Setup.manaBar
            local exists=UnitExists("target")
            local health,maximum,status=0,0,"none"
            if exists then health,maximum,status=GetUnitRealHealth("target") end
            local dead=exists and (U.PendingDeath(Setup,"target") or UnitIsDead("target") or UnitIsGhost and UnitIsGhost("target"))
            local missing=status=="none"
            if hp then
                if hp.predict and (rebind or dead or missing) then hp:SetPrediction(0) end
                if missing then
                    hp:SetValue(0,true)
                    hp:Hide()
                else
                    hp:Show()
                    hp.max=maximum
                    hp:SetValue(dead and 0 or health,rebind or dead or Setup.resetHealth)
                    if not dead and (rebind or Setup.resetHealth) and DFUI.RefreshPrediction then
                        DFUI.RefreshPrediction("target")
                    end
                end
                Setup.resetHealth=dead or missing
            end
            if mp then
                local maxMana=exists and UnitManaMax("target") or 0
                if maxMana>0 then
                    mp:Show()
                    mp.max=maxMana
                    local mana=UnitMana("target")
                    mp:SetValue(mana>0 and mana or .001,rebind)
                    if rebind or event=="UNIT_DISPLAYPOWER" then UpdatePowerColor() end
                else mp:Hide() end
            end
            Setup:UpdateTexts(health,maximum,status)
            if rebind or event=="UNIT_HEALTH" then
                Setup:CheckTargetTapped()
                Setup:UpdateBarColor()
            end
        end

    end)

    local ok,err=DFUI:InitUnitBars("Target",Setup,callbacks,f,TargetFrame,TargetFrameTexture,
        TargetFrameBackground,TargetFrame.portrait,TargetFrame.name,TargetLevelText)
    if not ok then error(err,0) end
    DFUI.libhealth:Start()
    Setup:KillBlizz()
    Setup:HookDeadText()
    Setup:HookClassification()
    DFUI.predictBars.target=Setup.healthBar

    -- turtle challenge function
    local originalFunc = _G.TargetFrame_UpdateChallenges
    if originalFunc then
        _G.TargetFrame_UpdateChallenges = function(player)
            originalFunc(player)
            if string.find(TargetFrameTexture:GetTexture() or '', 'UI%-TargetingFrame_HC') then
                Setup:Border('UI-TargetingFrameDF1.blp')
            end
        end
    end

end)
