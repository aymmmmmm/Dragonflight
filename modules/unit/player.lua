DFUI.PortraitCoords = {
    ["WARRIOR"] = { 0, 0.25, 0, 0.25 },
    ["MAGE"] = { 0.25, 0.49609375, 0, 0.25 },
    ["ROGUE"] = { 0.49609375, 0.7421875, 0, 0.25 },
    ["DRUID"] = { 0.7421875, 0.98828125, 0, 0.25 },
    ["HUNTER"] = { 0, 0.25, 0.25, 0.5 },
    ["SHAMAN"] = { 0.25, 0.49609375, 0.25, 0.5 },
    ["PRIEST"] = { 0.49609375, 0.7421875, 0.25, 0.5 },
    ["WARLOCK"] = { 0.7421875, 0.98828125, 0.25, 0.5 },
    ["PALADIN"] = { 0, 0.25, 0.5, 0.75 },
    ["DEATHKNIGHT"] = { 0.25, .5, 0.5, .75 },
}

local unitPath=DFUI:GetInfoOrCons("tex").."unitframes\\"
-- 前景和条槽必须一起可用。布局编辑器、设置预览和实机共用同一套选择。
local frames={
    Player={frame="PlayerPortrait.tga", inset="PlayerInset.tga", size=60},
    Target={frame="TargetPortrait.tga", inset="TargetInset.tga", size=58, x=183, y=42},
    ToT={frame="ToTPortrait.tga", inset="ToTInset.tga", size=32},
}
local previous={
    Player={frame="UI-TargetingFrameDF.blp", inset="UI-TargetingFrameDF-Background.blp", size=62, mirror=true},
    Target={frame="UI-TargetingFrameDF1.blp", inset="UI-TargetingFrameDF1-Background.blp", size=62, x=185, y=44},
    ToT={frame="pet.blp", size=32},
}
local resolved={}
function DFUI.UnitFrameArt(kind, special)
    if special then return previous[kind] end
    if not resolved[kind] then
        local pair=frames[kind]
        local ready=DFUI.HUDTextureReady(unitPath..pair.frame) and DFUI.HUDTextureReady(unitPath..pair.inset)
        resolved[kind]=ready and pair or previous[kind]
    end
    return resolved[kind]
end

local playerBorders = {
    ["rare"]="UI-TargetingFrame-Rare.blp",
    ["elite"]="UI-TargetingFrame-Elite.blp",
    ["rare-elite"]="UI-TargetingFrame-RareElite.blp",
    ["boss"]="UI-TargetingFrame-Boss.blp",
    ["dfui nebula"]="guzruul_nebula_v1.tga",
    ["dfui evolved"]="guzruul_evolved_v1.tga",
}
function DFUI.PlayerBorderFile(value)
    return playerBorders[value] or DFUI.UnitFrameArt("Player").frame
end

local art = {
    -- PlayerPortrait.tga 左上角为原点。两条止于 x=227，右侧是半透明投影。
    -- 血条保留 healthDF2 的上下留白，护盾和预读仍以原来的高度计算。
    health = {x=103,y=29,w=124,h=30},
    power = {right=227,y=54,w=124,h=10},
    -- Status offsets are relative to the portrait centre (54,49) in 10.1.
    status = {u=2,v=2,w=196,h=71,x=-36,y=-35},
    threat = {u=202,v=2,w=192,h=71,x=-35.5,y=-35.5},
    corner = {u=400,v=2,w=23,h=23,x=4.5,y=4.5},
    sword = {u=430,v=2,w=16,h=16,x=10,y=13},
    rest = {w=20,h=20,x=13,y=-43},
    -- Badge anchor is TOP at (25,50) in PlayerFrame.xml.
    Alliance = {u=2,v=78,w=28,h=41,x=-43,y=1},
    Horde = {u=34,v=78,w=44,h=44,x=-51,y=1},
    FFA = {u=82,v=78,w=28,h=44,x=-43,y=1},
}
DFUI.PlayerArt = art

-- 特殊边框的头像下沿向左收，资源条左端要延伸到 x=100。
function art.PowerWidth(style)
    return playerBorders[style] and art.power.w+3 or art.power.w
end

-- healthDF2 左右各有两列半透明延边，资源条是 10.1 图集的 124×10 原图。
-- 与小队条一样，掉血残影和部分填充按整条的同一段 UV 采样。
function art.HealthUV(t,a,b)
    t:SetTexCoord((2+124*a)/128,(2+124*b)/128,0,1)
end

function art.PowerUV(t,a,b)
    t:SetTexCoord((2+124*a)/128,(2+124*b)/128,3/16,13/16)
end

function art.Texture(t,p)
    if p==art.rest then
        t:SetTexture(unitPath.."PlayerRest.tga")
        t:SetTexCoord(0,1/8,0,1)
    else
        t:SetTexture(unitPath.."PlayerStates.tga")
        t:SetTexCoord(p.u/512,(p.u+p.w)/512,p.v/128,(p.v+p.h)/128)
    end
end

function art.Place(t,p)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",PlayerFrame.portrait,"CENTER",p.x,-p.y)
    t:SetWidth(p.w)
    t:SetHeight(p.h)
    art.Texture(t,p)
end

function art.RestFrame(t,elapsed,previous)
    local index=math.mod(math.floor(elapsed*4),8)
    if index~=previous then t:SetTexCoord(index/8,(index+1)/8,0,1) end
    return index
end

function art.Pulse(phase)
    return (55+math.abs(phase-.5)*400)/255
end

function art.BorderHeight(style)
    if style=="dfui evolved" or style=="dfui nebula" then return 104 end
    return 86
end

DFUI:NewDefaults("Player", {
    enabled = {true},
    playerDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    playerColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改玩家颜色", nil, nil},
    eliteBorder = {"standard", "dropdown", {"standard", "rare", "elite", "rare-elite", "boss", "dfui evolved", "dfui nebula"}, nil, "外观", 3, "更改玩家框架的材质", nil, nil},
    frameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 4, "调整框架大小", "宠物框体一起缩放。", nil},
    classPortrait = {false, "checkbox", nil, nil, "外观", 5, "启用2D职业头像图标", "玩家、目标、目标的目标和小队沿用此设置。可在 HUD 中逐个覆盖。", nil},
    frameHide = {false, "checkbox", nil, nil, "外观", 6, "满血且非战斗时隐藏框架", nil, nil},
    textShow = {true, "checkbox", nil, nil, "文字", 7, "显示生命值和法力值文字", nil, nil},
    textMaxShow = {true, "checkbox", nil, "textShow", "文字", 8, "显示最大生命值和法力值文字", nil, nil},
    noPercent = {true, "checkbox", nil, "textShow", "文字", 9, "仅显示当前数值，不显示百分比", nil, nil},
    textColoringHealth = {false, "checkbox", nil, "textShow", "文字", 10, "根据生命值百分比从白色到红色着色文字", nil, nil},
    textColoringResource = {false, "checkbox", nil, "textShow", "文字", 11, "根据资源(法力/怒气/能量)百分比从白色到红色着色文字", nil, nil},
    frameFont = {"BigNoodleTitling", "dropdown", DFUI.tools.FontOptions(), nil, "文字", 12, "更改玩家框架使用的字体", nil, nil},
    healthSize = {DFUI.Typography.unit.healthSize, "slider", {8, 20, 1}, "textShow", "文字", 13, "生命值文字字体大小", "文字放不下时自动缩小。百分比最大 11 号。", nil},
    manaSize = {DFUI.Typography.unit.manaSize, "slider", {8, 20, 1}, "textShow", "文字", 14, "法力值文字字体大小", "资源条较矮，超过 12 号时按 12 号显示。", nil},
    nameSize = {DFUI.Typography.unit.nameSize, "slider", {6, 16, 1}, nil, "文字", 15, "名字文字字体大小", nil, nil},
    levelSize = {DFUI.Typography.unit.levelSize, "slider", {6, 16, 1}, nil, "文字", 16, "等级文字字体大小", nil, nil},
    classColor = {false, "checkbox", nil, nil, "生命值条", 17, "根据职业着色生命值条", nil, nil},
    enablePulse = {true, "checkbox", nil, nil, "生命值条", 18, "启用生命值条脉冲动画", nil, nil},
    pulseColor = {{1, 1, 1}, "colour", nil, "enablePulse", "生命值条", 19, "脉冲动画颜色", nil, nil},
    enableCutout = {true, "checkbox", nil, nil, "生命值条", 20, "显示生命值损失动画", nil, nil},
    cutoutColor = {{1, 0, 0}, "colour", nil, "enableCutout", "生命值条", 21, "生命值损失动画颜色", nil, nil},
    energyTick = {true, "checkbox", nil, nil, "生命值条", 22, "显示能量和法力回复指示器", nil, nil},
    combatGlow = {true, "checkbox", nil, nil, "战斗效果", 23, "启用战斗脉冲动画", nil, nil},
    glowSpeed = {1, "slider", {0.4, 5, 0.1}, "combatGlow", "战斗效果", 24, "调整战斗脉冲速度", nil, nil},
    glowAlpha = {1, "slider", {0.1, 1, 0.1}, "combatGlow", "战斗效果", 25, "调整战斗脉冲最大透明度", nil, nil},
    restingGlow = {true, "checkbox", nil, nil, "休息效果", 26, "启用休息发光动画", nil, nil},
    restingSpeed = {1, "slider", {0.4, 5, 0.1}, "restingGlow", "休息效果", 27, "调整休息脉冲速度", nil, nil},
    restingAlpha = {1, "slider", {0.1, 1, 0.1}, "restingGlow", "休息效果", 28, "调整休息脉冲最大透明度", nil, nil},
    restingColor = {{1, .88, .25}, "colour", nil, "restingGlow", "休息效果", 29, "更改休息发光动画的颜色", nil, nil},
})

DFUI:NewMod("Player", 1, function()
    local U=DFUI_Libs.libunitscan
    local Setup = {
        texpath = DFUI:GetInfoOrCons("tex").."unitframes\\",
        texpath2 = DFUI:GetInfoOrCons("tex").."ui\\",
        fontpath = DFUI:GetInfoOrCons("font"),

        hideFrame = nil,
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
                healthColor = {1, 1, 1},
                manaColor = {1, 1, 1},
            }
        }
    }

    
    function Setup:HealthBar()
        local p=art.health
        self.healthBar = CreateStatusBar(PlayerFrame, p.w, p.h)
        self.healthBar:SetPoint('TOPLEFT', PlayerFrame, 'TOPLEFT', p.x, -p.y)
        self.healthBar.fillUV=art.HealthUV
        self.healthBar:SetTextures(self.texpath .. 'healthDF2.tga')
        self.playerDead = UnitIsDeadOrGhost('player')
        self.healthBar.max = UnitHealthMax('player')
        self.healthBar:SetValue(self.playerDead and 0 or UnitHealth('player'))
        local cutoutColor = DFUI:GetTempDB('Player', 'cutoutColor')
        local pulseColor = DFUI:GetTempDB('Player', 'pulseColor')
        self.healthBar:SetCutoutColor(cutoutColor[1], cutoutColor[2], cutoutColor[3], 1)
        self.healthBar:SetPulseColor(pulseColor[1], pulseColor[2], pulseColor[3], 1)
    end

    function Setup:HealthBarText()
        local cfg = self.texts.config
        self.texts.healthTextFrame = CreateFrame("Frame", nil, PlayerFrame)
        self.texts.healthTextFrame:SetAllPoints(self.healthBar)
        self.texts.healthTextFrame:SetFrameStrata(PlayerFrame:GetFrameStrata())
        self.texts.healthTextFrame:SetFrameLevel(PlayerFrame:GetFrameLevel() + 2)
        self.texts.healthPercent = self.texts.healthTextFrame:CreateFontString(nil)
        self.texts.healthPercent:SetFont(cfg.font, cfg.healthFontSize, "OUTLINE")
        self.texts.healthPercent:SetPoint('LEFT', self.healthBar, 'LEFT', 2, 0)
        self.texts.healthValue = self.texts.healthTextFrame:CreateFontString(nil)
        self.texts.healthValue:SetFont(cfg.font, cfg.healthFontSize, "OUTLINE")
    end

    function Setup:ManaBar()
        local p=art.power
        self.powerWidth=art.PowerWidth(DFUI:GetTempDB("Player","eliteBorder"))
        self.manaBar = CreateStatusBar(PlayerFrame, self.powerWidth, p.h)
        self.manaBar:SetPoint('TOPRIGHT', PlayerFrame, 'TOPLEFT', p.right, -p.y)
        self.manaBar.fillUV=art.PowerUV
        self.manaBar:SetTextures(self.texpath .. 'UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Status.tga')
        self.manaBar.max = UnitManaMax('player')
        self.manaBar:SetValue(UnitMana('player'))
        local r, g, b = GetPowerColor(UnitPowerType('player'))
        self.manaBar:SetFillColor(r, g, b, 1)
        local cutoutColor = DFUI:GetTempDB('Player', 'cutoutColor')
        local pulseColor = DFUI:GetTempDB('Player', 'pulseColor')
        self.manaBar:SetCutoutColor(cutoutColor[1], cutoutColor[2], cutoutColor[3], 1)
        self.manaBar:SetPulseColor(pulseColor[1], pulseColor[2], pulseColor[3], 1)
    end

    function Setup:ManaBarText()
        local cfg = self.texts.config
        self.texts.manaTextFrame = CreateFrame("Frame", nil, PlayerFrame)
        self.texts.manaTextFrame:SetPoint("RIGHT",self.manaBar,"RIGHT",0,0)
        self.texts.manaTextFrame:SetWidth(art.power.w)
        self.texts.manaTextFrame:SetHeight(12)
        self.texts.manaTextFrame:SetFrameStrata(PlayerFrame:GetFrameStrata())
        self.texts.manaTextFrame:SetFrameLevel(PlayerFrame:GetFrameLevel() + 2)
        self.texts.manaPercent = self.texts.manaTextFrame:CreateFontString(nil)
        self.texts.manaPercent:SetFont(cfg.font, cfg.manaFontSize, "OUTLINE")
        self.texts.manaPercent:SetPoint('LEFT', self.texts.manaTextFrame, 'LEFT', 2, 0)
        self.texts.manaValue = self.texts.manaTextFrame:CreateFontString(nil)
        self.texts.manaValue:SetFont(cfg.font, cfg.manaFontSize, "OUTLINE")
    end

    function Setup:FrameTextures()
        self.frameArt=DFUI.UnitFrameArt("Player")
        PlayerFrameTexture:SetWidth(256)
        PlayerFrameTexture:SetHeight(128)
        DFUI:PlaceUnitRegion(self, PlayerFrameTexture, "TOPLEFT", PlayerFrame, "TOPLEFT", 0, 0)
        PlayerFrameTexture:SetDrawLayer("BACKGROUND")
        PlayerFrameBackground:SetWidth(256)
        PlayerFrameBackground:SetHeight(128)
        DFUI:PlaceUnitRegion(self, PlayerFrameBackground, "TOPLEFT", PlayerFrame, "TOPLEFT", 0, 0)
        PlayerFrameBackground:SetDrawLayer("BACKGROUND")
        PlayerStatusTexture:SetTexture("")
    end

    function Setup:NameText()
        local cfg = self.texts.config
        DFUI:PlaceUnitRegion(self, PlayerFrame.name, "LEFT", PlayerFrame, "LEFT", 80, 25)
        PlayerFrame.name:SetFont(cfg.font, cfg.nameFontSize, "")
        DFUI.Typography.Shadow(PlayerFrame.name)
        PlayerFrame.name:SetTextColor(unpack(DFUI.Typography.gold))
    end

    function Setup:LevelText()
        local cfg = self.texts.config
        DFUI:PlaceUnitRegion(self, PlayerLevelText, "RIGHT", PlayerFrame, "RIGHT", -14, 25)
        DFUI.Typography.Level(PlayerLevelText, cfg.font, cfg.levelFontSize)
        PlayerLevelText:SetTextColor(unpack(DFUI.Typography.gold))
    end

    function Setup:DrawStatus(dt)
        if self.resting then
            self.restTime=math.mod(self.restTime+dt,2)
            self.restIndex=art.RestFrame(self.rest,self.restTime,self.restIndex)
        end
        if self.lightEnabled then
            self.phase=math.mod(self.phase+dt*self.speed,1)
            self.light:SetAlpha(art.Pulse(self.phase)*self.maximum)
        end
    end

    local function animate()
        Setup:DrawStatus(arg1)
    end

    function Setup:RefreshLight()
        if not self.light then return end
        local d=DFUI.tempDB.Player
        local gold=self.lightMode=="rest"
        self.lightEnabled=(gold and d.restingGlow) or (self.lightMode=="attack" and d.combatGlow)
        if self.lightEnabled then
            self.speed=gold and d.restingSpeed or d.glowSpeed
            self.maximum=gold and d.restingAlpha or d.glowAlpha
            if gold then self.light:SetVertexColor(unpack(d.restingColor))
            else self.light:SetVertexColor(1,0,0) end
            self.light:Show()
        else
            self.light:Hide()
        end
        self:DrawStatus(0)
        self.stateDriver:SetScript("OnUpdate",(self.resting or self.lightEnabled) and animate or nil)
    end

    -- The stock PlayerFrame_OnEvent already sets inCombat and onHateList
    -- separately, then calls PlayerFrame_UpdateStatus synchronously.
    function Setup:UpdateStateIcons()
        if not self.stateDriver then return end
        local resting=IsResting()
        local attack=PlayerFrame.inCombat
        -- 1.12 clears both flags on world entry even on a mid-fight reload.
        -- Restore only the swords. Never promote that fallback to an attack.
        local hate=PlayerFrame.onHateList or (event~="PLAYER_REGEN_ENABLED" and UnitAffectingCombat("player"))
        if resting then
            self.lightMode="rest"
            if not self.resting then self.restTime,self.restIndex=0,nil end
            self.rest:Show()
        else
            self.rest:Hide()
            if attack then self.lightMode="attack"
            elseif not hate then self.lightMode=nil end
            -- 10.1 deliberately leaves StatusTexture alone for hate alone.
        end
        self.resting=resting
        if not resting and (attack or hate) then
            self.corner:Hide()
            self.sword:Show()
        else
            self.sword:Hide()
            self.corner:Show()
        end
        self:RefreshLight()
    end

    function Setup:StateIcons()
        PlayerAttackGlow:Hide()
        PlayerRestGlow:Hide()
        PlayerAttackIcon:Hide()
        PlayerRestIcon:Hide()
        PlayerStatusTexture:Hide()
        local f=CreateFrame("Frame",nil,PlayerFrame)
        self.stateDriver=f
        f:SetAllPoints(PlayerFrame)
        f:SetFrameLevel(PlayerFrame:GetFrameLevel()+2)
        local function make(p,layer)
            local t=f:CreateTexture(nil,layer)
            art.Place(t,p)
            return t
        end
        self.phase=0
        self.light=make(art.status,"ARTWORK")
        self.corner=make(art.corner,"OVERLAY")
        self.sword=make(art.sword,"OVERLAY")
        self.rest=make(art.rest,"OVERLAY")
        -- Only clients providing real threat levels can drive the full rim.
        if type(UnitThreatSituation)=="function" and type(GetThreatStatusColor)=="function"
            and type(IsThreatWarningEnabled)=="function" then
            -- API shims can exist without the matching event. The optional
            -- rim must never abort creation of the player's health bar.
            local ok,registered=pcall(f.RegisterEvent,f,"UNIT_THREAT_SITUATION_UPDATE")
            if not ok or registered==false then
                f:UnregisterAllEvents()
                self:UpdateStateIcons()
                return
            end
            local rim=make(art.threat,"BACKGROUND")
            local function paintThreat()
                local status=UnitThreatSituation("player")
                if type(status)=="number" and status>0 and IsThreatWarningEnabled() then
                    rim:SetVertexColor(GetThreatStatusColor(status))
                    rim:Show()
                else rim:Hide() end
            end
            local function updateThreat()
                if not pcall(paintThreat) then rim:Hide() end
            end
            f:RegisterEvent("PLAYER_ENTERING_WORLD")
            f:SetScript("OnEvent",function()
                if event=="PLAYER_ENTERING_WORLD" or not arg1 or arg1=="player" or UnitIsUnit(arg1,"player") then
                    updateThreat()
                end
            end)
            updateThreat()
        end
        self:UpdateStateIcons()
    end

    function Setup:EnergyTick()
        self.energyTickFrame = CreateFrame('Frame', nil, self.manaBar)
        self.energyTickFrame:SetAllPoints(self.manaBar)
        self.energyTickFrame:RegisterEvent('PLAYER_ENTERING_WORLD')
        self.energyTickFrame:RegisterEvent('UNIT_DISPLAYPOWER')
        self.energyTickFrame:RegisterEvent('UNIT_ENERGY')
        self.energyTickFrame:RegisterEvent('UNIT_MANA')
        function self.energyTickFrame:ResetPower()
            local power = UnitPowerType('player')
            self.mode = power == 0 and 'MANA' or power == 3 and 'ENERGY' or nil
            self.lastMana = UnitMana('player')
            self.start, self.target, self.badtick, self.max = nil, nil, nil, nil
            self.spark:Hide()
            if self.enabled and self.mode then self:Show() else self:Hide() end
        end
        self.energyTickFrame:SetScript('OnEvent', function()
            if not this.enabled or (event ~= 'PLAYER_ENTERING_WORLD' and arg1 ~= 'player') then return end
            if event == 'PLAYER_ENTERING_WORLD' or event == 'UNIT_DISPLAYPOWER' then
                this:ResetPower()
                return
            end
            if (event == 'UNIT_MANA' or event == 'UNIT_ENERGY') and arg1 == 'player' then
                this.currentMana = UnitMana('player')
                local diff = 0
                if this.lastMana then
                    diff = this.currentMana - this.lastMana
                end

                if this.mode == 'MANA' and diff < 0 then
                    this.target = 5
                elseif this.mode == 'MANA' and diff > 0 then
                    if this.max ~= 5 and diff > (this.badtick and this.badtick*1.2 or 5) then
                        this.target = 2
                    else
                        this.badtick = diff
                    end
                elseif this.mode == 'ENERGY' and diff > 0 then
                    this.target = 2
                end
                this.lastMana = this.currentMana
            end
        end)

        self.energyTickFrame.spark = self.energyTickFrame:CreateTexture(nil, 'OVERLAY')
        self.energyTickFrame.spark:SetTexture('Interface\\CastingBar\\UI-CastingBar-Spark')
        self.energyTickFrame.spark:SetHeight(27)
        self.energyTickFrame.spark:SetWidth(DFUI.Motion.energySparkWidth)
        self.energyTickFrame.spark:SetBlendMode('ADD')
    end

    function Setup:Run()
        self:FrameTextures()
        self:HealthBar()
        self:HealthBarText()
        self:ManaBar()
        self:ManaBarText()
        self:LevelText()
        self:NameText()
        self:StateIcons()
        self:EnergyTick()
    end

    -- callbacks
    local callbacks = {}

    callbacks.playerDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Player", "playerDarkMode")
        local playerColor = DFUI:GetTempDB("Player", "playerColor")
        local r, g, b = playerColor[1] * (1 - intensity), playerColor[2] * (1 - intensity), playerColor[3] * (1 - intensity)
        local color = value and {r, g, b} or {1, 1, 1}

        DFUI.Tweaks:TintMapTexture(PlayerFrameTexture, color[1], color[2], color[3])
        PlayerFrameBackground:SetVertexColor(color[1], color[2], color[3])
    end

    callbacks.playerColor = function(value)
        local intensity = DFUI:GetTempDB("Player", "playerDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

        DFUI.Tweaks:TintMapTexture(PlayerFrameTexture, r, g, b)
        PlayerFrameBackground:SetVertexColor(r, g, b)
    end

    callbacks.textMaxShow = function(value)
        Setup.texts.showMaxValues = value
        callbacks.textShow(DFUI:GetTempDB("Player", "textShow"))
    end

    local function updateHealth(hp,maxHP)
        local t = Setup.texts
        if Setup.playerDead then hp=0 elseif hp==nil then hp=UnitHealth("player") end
        if maxHP==nil then maxHP=UnitHealthMax("player") end
        local pct = maxHP > 0 and math.floor(hp / maxHP * 100) or 0
        local suffix = not Setup.playerDead and t.shieldSuffix and t.shieldSuffix() or ""
        local value = hp .. (t.showMaxValues and "/" .. maxHP or "") .. suffix
        DFUI.Typography.Bar(t.healthValue, t.healthPercent, value, t.healthPercentShow and pct .. "%" or "",
            120, 30, t.config.healthFontSize, t.config.font)
    end
    Setup.texts.refreshHealth = updateHealth

    callbacks.textShow = function(value,hp,maxHP,mana,maxMana)
        if value then
            updateHealth(hp,maxHP)
            local t = Setup.texts
            if mana==nil then mana=UnitMana("player") end
            if maxMana==nil then maxMana=UnitManaMax("player") end
            local pct = maxMana > 0 and math.floor(mana / maxMana * 100) or 0
            DFUI.Typography.Bar(t.manaValue, t.manaPercent, mana .. (t.showMaxValues and "/" .. maxMana or ""),
                t.manaPercentShow and pct .. "%" or "", 120, 12, t.config.manaFontSize, t.config.font)
            if t.healthPercentShow then t.healthPercent:Show() else t.healthPercent:Hide() end
            if t.manaPercentShow then t.manaPercent:Show() else t.manaPercent:Hide() end
            Setup.texts.healthValue:Show()
            Setup.texts.manaValue:Show()

            if not Setup.texts.healthPercentShow then
                Setup.texts.healthValue:ClearAllPoints()
                Setup.texts.healthValue:SetPoint('CENTER', Setup.healthBar, 'CENTER', -3, 1)
            else
                Setup.texts.healthValue:ClearAllPoints()
                Setup.texts.healthValue:SetPoint('RIGHT', Setup.healthBar, 'RIGHT', -2, 1)
            end

            if not Setup.texts.manaPercentShow then
                Setup.texts.manaValue:ClearAllPoints()
                Setup.texts.manaValue:SetPoint('CENTER', t.manaTextFrame, 'CENTER', -3, 0)
            else
                Setup.texts.manaValue:ClearAllPoints()
                Setup.texts.manaValue:SetPoint('RIGHT', t.manaTextFrame, 'RIGHT', -2, 0)
            end
        else
            Setup.texts.healthPercent:Hide()
            Setup.texts.healthValue:Hide()
            Setup.texts.manaPercent:Hide()
            Setup.texts.manaValue:Hide()
        end
    end

    callbacks.frameFont = function(value)
        local fontPath = GetFontPath(value)

        Setup.texts.config.font = fontPath
        callbacks.textShow(DFUI:GetTempDB("Player", "textShow"))
        Setup:NameText()
        Setup:LevelText()
    end

    callbacks.noPercent = function(value)
        Setup.texts.healthPercentShow = not value
        Setup.texts.manaPercentShow = not value

        callbacks.textShow(DFUI:GetTempDB("Player", "textShow"))
    end

    local function colorHealth(value,hp,maxHP)
        if value then
            maxHP=maxHP or UnitHealthMax("player")
            local healthPercent = maxHP > 0 and (hp or UnitHealth("player")) / maxHP or 1
            Setup.texts.healthValue:SetTextColor(1, healthPercent, healthPercent)
            Setup.texts.healthPercent:SetTextColor(1, healthPercent, healthPercent)
        else
            local hc = Setup.texts.config.healthColor
            Setup.texts.healthValue:SetTextColor(hc[1], hc[2], hc[3])
            Setup.texts.healthPercent:SetTextColor(hc[1], hc[2], hc[3])
        end
    end

    local function colorResource(value,mana,maxMana)
        if value then
            maxMana=maxMana or UnitManaMax("player")
            local manaPercent = maxMana > 0 and (mana or UnitMana("player")) / maxMana or 1
            Setup.texts.manaValue:SetTextColor(1, manaPercent, manaPercent)
            Setup.texts.manaPercent:SetTextColor(1, manaPercent, manaPercent)
        else
            local mc = Setup.texts.config.manaColor
            Setup.texts.manaValue:SetTextColor(mc[1], mc[2], mc[3])
            Setup.texts.manaPercent:SetTextColor(mc[1], mc[2], mc[3])
        end
    end

    callbacks.textColoringHealth = function(value)
        if not DFUI.Tweaks:TextColors("player",Setup.texts) then colorHealth(value) end
    end

    callbacks.textColoringResource = function(value)
        local _,power=DFUI.Tweaks:TextColors("player",Setup.texts)
        if not power then colorResource(value) end
    end

    callbacks.healthSize = function(value)
        Setup.texts.config.healthFontSize = value
        callbacks.textShow(DFUI:GetTempDB("Player", "textShow"))
    end

    callbacks.manaSize = function(value)
        Setup.texts.config.manaFontSize = value
        callbacks.textShow(DFUI:GetTempDB("Player", "textShow"))
    end

    callbacks.nameSize = function(value)
        Setup.texts.config.nameFontSize = value
        PlayerFrame.name:SetFont(Setup.texts.config.font, value, "")
    end

    callbacks.levelSize = function(value)
        Setup.texts.config.levelFontSize = value
        DFUI.Typography.Level(PlayerLevelText, Setup.texts.config.font, value)
    end

    callbacks.classColor = function(value)
        if Setup.healthBar then
            if value then
                local _, class = UnitClass('player')
                local color = DFUI:GetClassColor(class)
                if color then
                    Setup.healthBar:SetFillColor(color.r, color.g, color.b, 1)
                else
                    Setup.healthBar:SetFillColor(0, 1, 0, 1)
                end
            else
                Setup.healthBar:SetFillColor(0, 1, 0, 1)
            end
        end
    end

    DFUI.BindBarEffects(callbacks,Setup)

    -- Share the bar's sample, including death before the first UNIT_HEALTH.
    -- Stock status events maintain the rest/combat effects between transitions.
    function Setup:PlayerVisibility(health,maximum,dead,refresh)
        if maximum>0 and health==maximum and not dead and not UnitAffectingCombat("player") then
            if PlayerFrame:IsShown() then PlayerFrame:Hide() end
        elseif not PlayerFrame:IsShown() then
            PlayerFrame:Show()
            self:UpdateStateIcons()
        elseif refresh then
            self:UpdateStateIcons()
        end
    end

    callbacks.frameHide = function(value)
        Setup.frameHide=value
        if value then
            Setup:PlayerVisibility(UnitHealth("player"),UnitHealthMax("player"),
                U.PendingDeath(Setup,"player") or UnitIsDeadOrGhost("player"),true)
        else
            PlayerFrame:Show()
            Setup:UpdateStateIcons()
        end
    end

    local portraitFrames={player="PlayerFrame",target="TargetFrame",targettarget="TargetofTargetFrame"}
    for i=1,4 do portraitFrames["party"..i]="PartyMemberFrame"..i end
    callbacks.classPortrait = function(value,rollback)
        local enabled={}
        if not rollback then
            for unit,id in pairs(portraitFrames) do
                local on=value
                if DFUI.hudParts then on=DFUI.hudParts:ClassIcon(id,value) end
                if on then enabled[unit]=true end
            end
        end
        if next(enabled) then
            local CLASS_ICON_TCOORDS = DFUI.PortraitCoords
            DFUI.UpdatePortraits = function(frame)
                if not frame or not frame.unit then return end

                local _, class = UnitClass(frame.unit)
                class = enabled[frame.unit] and UnitIsPlayer(frame.unit) and class or nil

                if class and CLASS_ICON_TCOORDS[class] and frame.portrait then
                    local iconCoords = CLASS_ICON_TCOORDS[class]
                    frame.portrait:SetTexture(Setup.texpath2 .."UI-Classes-Circles.tga")
                    frame.portrait:SetTexCoord(unpack(iconCoords))
                    frame.dfuiClassPortrait = true
                elseif frame.dfuiClassPortrait and frame.portrait then
                    frame.dfuiClassPortrait = nil
                    frame.portrait:SetTexCoord(0, 1, 0, 1)
                    SetPortraitTexture(frame.portrait, frame.unit)
                end
            end

            if not DFUI.portraitEvents then
                hooksecurefunc("UnitFrame_Update", function()
                    DFUI.UpdatePortraits(this)
                end, true)
                -- The client writes the native portrait immediately when the name changes.
                -- Reapply the atlas after that write, not on every rendered frame.
                local lastTarget
                hooksecurefunc("TargetofTarget_OnUpdate", function()
                    if lastTarget ~= CURRENT_TARGETTARGET then
                        lastTarget = CURRENT_TARGETTARGET
                        DFUI.UpdatePortraits(TargetofTargetFrame)
                    end
                end, true)
                hooksecurefunc("UnitFrame_OnEvent", function(ev)
                    if ev == "UNIT_PORTRAIT_UPDATE" and this == TargetofTargetFrame and arg1 == "targettarget" then
                        DFUI.UpdatePortraits(this)
                    end
                end, true)
                DFUI.portraitEvents = CreateFrame("Frame")
                DFUI.totPortraitFrame = CreateFrame("Frame", nil, TargetFrame)
            end
            DFUI.portraitEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
            DFUI.portraitEvents:RegisterEvent("UNIT_PORTRAIT_UPDATE")
            DFUI.portraitEvents:RegisterEvent("PLAYER_TARGET_CHANGED")
            DFUI.portraitEvents:SetScript("OnEvent", function()
                DFUI.UpdatePortraits(PlayerFrame)
                DFUI.UpdatePortraits(TargetFrame)
                DFUI.UpdatePortraits(PartyMemberFrame1)
                DFUI.UpdatePortraits(PartyMemberFrame2)
                DFUI.UpdatePortraits(PartyMemberFrame3)
                DFUI.UpdatePortraits(PartyMemberFrame4)
            end)

            -- init
            DFUI.UpdatePortraits(PlayerFrame)
            DFUI.UpdatePortraits(TargetFrame)
            DFUI.UpdatePortraits(PartyMemberFrame1)
            DFUI.UpdatePortraits(PartyMemberFrame2)
            DFUI.UpdatePortraits(PartyMemberFrame3)
            DFUI.UpdatePortraits(PartyMemberFrame4)

            DFUI.UpdatePortraits(TargetofTargetFrame)

            -- Fallback for same-name replacements and units whose class arrives late.
            DFUI.totPortraitFrame.nextUpdate = 0
            DFUI.totPortraitFrame:SetScript("OnUpdate", function()
                local now = GetTime()
                if now < this.nextUpdate then return end
                this.nextUpdate = now + 0.2
                DFUI.UpdatePortraits(TargetofTargetFrame)
                DFUI.activeScripts["PortraitUpdateScript"] = true
            end)
        else
            -- disable class portraits
            -- restore original function by setting hook function to nothing
            DFUI.UpdatePortraits = function() end

            -- unregister events
            if DFUI.portraitEvents then
                DFUI.portraitEvents:UnregisterAllEvents()
                DFUI.portraitEvents:SetScript("OnEvent", nil)
            end

            -- remove target of target updates
            if DFUI.totPortraitFrame then
                DFUI.totPortraitFrame:SetScript("OnUpdate", nil)
                DFUI.activeScripts["PortraitUpdateScript"] = false
            end

            -- reset portraits to default
            local function ResetPortrait(frame)
                if frame and frame.portrait and frame.dfuiClassPortrait then
                    frame.dfuiClassPortrait = nil
                    frame.portrait:SetTexCoord(0, 1, 0, 1)
                    SetPortraitTexture(frame.portrait, frame.unit)
                end
            end

            ResetPortrait(PlayerFrame)
            ResetPortrait(TargetFrame)
            ResetPortrait(PartyMemberFrame1)
            ResetPortrait(PartyMemberFrame2)
            ResetPortrait(PartyMemberFrame3)
            ResetPortrait(PartyMemberFrame4)
            ResetPortrait(TargetofTargetFrame)
        end
    end

    callbacks.frameScale = function(value)
        DFUI:ScaleFrame(PlayerFrame, value, PetFrame)
    end

    local function refreshLight()
        Setup:RefreshLight()
    end
    callbacks.combatGlow=refreshLight
    callbacks.glowSpeed=refreshLight
    callbacks.glowAlpha=refreshLight
    callbacks.restingGlow=refreshLight
    callbacks.restingSpeed=refreshLight
    callbacks.restingAlpha=refreshLight
    callbacks.restingColor=refreshLight

    callbacks.energyTick = function(value)
        if not Setup.energyTickFrame then return end
        Setup.energyTickFrame.enabled = value
        Setup.energyTickFrame:ResetPower()

        if value then
            Setup.energyTickFrame:SetScript('OnUpdate', function()
                if this.target then
                    this.start, this.max = GetTime(), this.target
                    this.target = nil
                end

                if not this.start then return end

                this.current = GetTime() - this.start

                if this.current > this.max then
                    this.start, this.max, this.current = GetTime(), 2, 0
                end

                local pos = Setup.powerWidth * (this.current / this.max)
                this.spark:Show()
                this.spark:SetPoint('CENTER',this,'LEFT',pos,0)
            end)
        else
            Setup.energyTickFrame:SetScript('OnUpdate', nil)
        end
    end

    callbacks.eliteBorder = function(value)
        local file=playerBorders[value]
        local layout=file and previous.Player or Setup.frameArt
        local mirror=layout.mirror
        PlayerFrameTexture:SetTexture(Setup.texpath .. (file or layout.frame))
        PlayerFrameTexture:SetTexCoord(mirror and 1 or 0, mirror and 0 or 1, 0, 1)
        PlayerFrameBackground:SetTexture(Setup.texpath .. layout.inset)
        PlayerFrameBackground:SetTexCoord(0, 1, 0, 1)
        PlayerFrame.portrait:SetWidth(layout.size)
        PlayerFrame.portrait:SetHeight(layout.size)
        local width=art.PowerWidth(value)
        if Setup.powerWidth~=width then
            local bar=Setup.manaBar
            -- 残影按消耗时的绝对宽度定位。换框时只清旧残影，保留平滑动画和脉冲。
            if bar.enableCutout then
                bar:SetCutoutAnimation(false)
                bar:SetCutoutAnimation(true)
            end
            Setup.powerWidth=width
            bar:SetWidth(width)
            bar:Update()
        end
    end

    -- 把血/蓝条的取值刷新独立出来, 供事件处理器和重试帧共用
    local barRevision=0
    local function RefreshPlayerBars(entering)
        -- SetValue 的同步钩子可能已处理更新的事件，旧调用不能再回填旧值。
        barRevision=barRevision+1
        local revision=barRevision
        -- 仅供本次文字与着色使用。死亡置零和空蓝条的 .001 都不是原始采样。
        local rawHP,rawMax,rawMana,rawMPMax
        if Setup.healthBar then
            local bar=Setup.healthBar
            local dead=U.PendingDeath(Setup,"player") or UnitIsDeadOrGhost("player")
            local instant=entering or dead or Setup.playerDead or bar.max<=0
            Setup.playerDead=dead
            bar.max=UnitHealthMax('player')
            if (dead or bar.max<=0) and bar.predict then bar:SetPrediction(0) end
            local health=dead and 0 or UnitHealth('player')
            rawMax=bar.max
            if not dead then rawHP=health end
            bar:SetValue(health,instant or bar.max<=0)
            if revision~=barRevision then return end
            if Setup.frameHide then
                Setup:PlayerVisibility(health,bar.max,dead,entering or event=="PLAYER_REGEN_ENABLED"
                    or event=="PLAYER_REGEN_DISABLED")
            end
        end
        if Setup.manaBar then
            Setup.manaBar.max = UnitManaMax('player')
            local mana = UnitMana('player')
            rawMana,rawMPMax=mana,Setup.manaBar.max
            Setup.manaBar:SetValue(mana > 0 and mana or 0.001,entering)
            local r, g, b = GetPowerColor(UnitPowerType('player'))
            Setup.manaBar:SetFillColor(r, g, b, 1)
        end
        if revision==barRevision then return rawHP,rawMax,rawMana,rawMPMax end
    end

    -- 进图/reload 后单位上限是延迟可用的。站桩时血蓝数值都不变, 不会有任何
    -- UNIT_HEALTH/UNIT_MANA 来兜底, 一旦建条那一刻撞上 UnitHealthMax == 0
    -- 就永久空条 —— 每 0.5s 补刷一次直到上限就绪(最多 8s)。
    local barRetry = CreateFrame("Frame")
    barRetry:Hide()
    barRetry.elapsed = 0
    barRetry.nextAt = 0.5
    barRetry:SetScript("OnUpdate", function()
        this.elapsed = this.elapsed + (arg1 or 0)   -- 1.12: OnUpdate 的 elapsed 在全局 arg1
        if this.elapsed < this.nextAt then return end
        this.nextAt = this.elapsed + 0.5

        local hp,maxHP,mana,maxMana=RefreshPlayerBars()
        callbacks.textShow(DFUI:GetTempDB("Player","textShow"),hp,maxHP,mana,maxMana)

        if (maxHP or UnitHealthMax('player')) > 0 or this.elapsed > 8 then
            this:Hide()
            DFUI.activeScripts["PlayerBarRetry"] = false
        end
    end)
    DFUI.activeScripts["PlayerBarRetry"] = false

    -- event handler
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    f:RegisterEvent("UNIT_MANA")
    f:RegisterEvent("UNIT_RAGE")
    f:RegisterEvent("UNIT_ENERGY")
    f:RegisterEvent("UNIT_FOCUS")
    f:RegisterEvent("UNIT_HEALTH")
    f:RegisterEvent("UNIT_FLAGS")
    -- 上限事件不能少: reload 后 UnitHealthMax 先返回 0、稍后才补真值, 而补真值时
    -- 发的是 UNIT_MAXHEALTH 而不是 UNIT_HEALTH。不听就没有重绘时机, 条会停在 0 宽。
    -- 注意能量/怒气的上限走各自独立的事件, 不会发 UNIT_MAXMANA
    f:RegisterEvent("UNIT_MAXHEALTH")
    f:RegisterEvent("UNIT_MAXMANA")
    f:RegisterEvent("UNIT_MAXRAGE")
    f:RegisterEvent("UNIT_MAXENERGY")
    -- 德鲁伊变形会改变资源类型，颜色和上限要立即更新
    f:RegisterEvent("UNIT_DISPLAYPOWER")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_DEAD")
    f:RegisterEvent("PLAYER_ALIVE")
    f:RegisterEvent("PLAYER_UNGHOST")
    f:SetScript("OnEvent", function()
        local entering=event=="PLAYER_ENTERING_WORLD"
        if event=="PLAYER_LEAVING_WORLD" then
            barRetry:Hide()
            DFUI.activeScripts["PlayerBarRetry"]=false
            return
        end
        if entering and not Setup.ready then
            -- Build only once. Failed initialization unregisters this driver.
            local ok,err=DFUI:InitUnitBars("Player",Setup,callbacks,f,PlayerFrame,PlayerFrameTexture,
                PlayerFrameBackground,PlayerFrame.portrait,PlayerFrame.name,PlayerLevelText,
                PlayerStatusTexture,PlayerAttackGlow,PlayerAttackIcon,PlayerRestGlow,PlayerRestIcon)
            local release=DFUI.OnPlayerBarFailed
            DFUI.OnPlayerBarFailed=nil
            if not ok then
                if release then
                    local stopped,problem=pcall(release)
                    if not stopped then DFUI:ReportError("Player/cleanup",problem) end
                end
                DFUI:ReportError("Player",err)
                return
            end
            local function hidden() end
            for _,name in ipairs({"PlayerFrameHealthBar","PlayerFrameManaBar"}) do
                for _,suffix in ipairs({"","Text","TextLeft","TextRight"}) do
                    local widget=_G[name..suffix]
                    if widget then
                        widget:Hide()
                        widget.Show=hidden
                        if suffix=="Text" then widget:ClearAllPoints() widget:SetText("") end
                    end
                end
            end
            if PlayerAttackBackground then PlayerAttackBackground:Hide() end
            if PlayerStatusGlow then PlayerStatusGlow:Hide() end
            _G.PlayerFrame_UpdateStatus=function() Setup:UpdateStateIcons() end
            -- Shield and HealPredict must never receive an unfinished bar.
            DFUI.predictBars.player=Setup.healthBar
            DFUI.unitTexts.player=Setup.texts
            DFUI.refreshHudPortraits=function()
                callbacks.classPortrait(DFUI:GetTempDB("Player","classPortrait"))
            end
            Setup.ready=true
        end
        if entering then
            -- 建条那一刻上限可能还是 0, 挂上重试直到就绪
            barRetry.elapsed = 0
            barRetry.nextAt = 0.5
            barRetry:Show()
            DFUI.activeScripts["PlayerBarRetry"] = true
        end

        -- Health/power events may arrive before the first world entry. The
        -- initial draw above reads current values once the labels exist.
        if not Setup.ready then return end
        if U.PlayerLife(Setup,event) or entering or event == "PLAYER_REGEN_ENABLED" or
        event == "PLAYER_REGEN_DISABLED" or
        arg1 == "player" or (arg1 and (event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH"
            or event=="UNIT_FLAGS") and UnitIsUnit(arg1,"player")) then
            local hp,maxHP,mana,maxMana=RefreshPlayerBars(entering)
            callbacks.textShow(DFUI:GetTempDB("Player", "textShow"),hp,maxHP,mana,maxMana)
            local health,power=DFUI.Tweaks:TextColors("player",Setup.texts,hp,maxHP)
            if not health then colorHealth(DFUI:GetTempDB("Player", "textColoringHealth"),hp,maxHP) end
            if not power then colorResource(DFUI:GetTempDB("Player", "textColoringResource"),mana,maxMana) end
            -- classColor only changes on login/settings, not per health/mana tick
            if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
                callbacks.classColor(DFUI:GetTempDB("Player", "classColor"))
            end
        end
    end)
end)
