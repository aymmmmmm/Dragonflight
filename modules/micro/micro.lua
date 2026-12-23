DFUI:NewDefaults("Micro", {
    enabled = {true},
    microDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    microColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改微型菜单颜色", nil, nil},
    switchColor = {true, "checkbox", nil, nil, "微型菜单基础", 3, "在灰色和彩色微型菜单之间切换", nil, nil},
    microScale = {0.85, "slider", {0.5, 1.5, 0.05}, nil, "微型菜单基础", 4, "调整微型菜单的缩放", nil, nil},
    microAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "微型菜单基础", 5, "调整微型菜单的透明度", nil, nil},
    microSpacing = {3, "slider", {0, 15, 1}, nil, "微型菜单基础", 6, "调整微型菜单按钮间距", nil, nil},
    smallFPS = {false, "checkbox", nil, nil, "功能调整", 7, "显示更小的帧率/延迟监控 (CTRL+R)", nil, nil},
})

-- 原色图集每格 38×52。第 8 个唱片是本地定制图，仅有亮、暗两态。
local function region(x,y,w,h)
    return {x/256,(x+(w or 38))/256,y/512,(y+(h or 52))/512}
end
local menu = {
    {nil, region(1,325), region(121,163), region(81,217)},
    {"spellbook", region(121,55), region(81,433), region(189,433)},
    {"talents", region(161,1), region(81,271), region(81,1)},
    {"quest", region(201,271), region(121,271), region(41,433)},
    {"tabard", region(41,55), region(1,1), region(41,1)},
    {"book", region(1,271), region(201,163), region(161,163)},
    {"eye", region(1,163), region(81,109), region(41,109)},
    {"horseshoe", region(82,325,37,49), region(82,378,37,51), region(82,378,37,51)},
    {"shield", region(161,109), region(161,55), region(201,55)},
    {"wow", region(1,109), region(161,271), region(121,325)},
    {"question", region(201,217), region(121,217), region(161,217)},
}
local microPath = DFUI:GetInfoOrCons("tex").."micromenu\\"
local colorUV = {37/128,88/128,29/128,99/128}
local states = {"regular","faded","highlight","disabled"}
-- Icons-Classes 的排列与角色面板一致。每列一个职业，前三行为彩色，后三行为灰度。
local classPath = microPath.."player-classes.tga"
local classArt = {}
for token,coords in pairs(DFUI:GetEnv().DFUI_CLASS_ICON_COORDS) do
    local column = math.floor(coords[1]*4+.5) + 4*math.floor(coords[3]*4+.5)
    if column < 9 then
        local x = column*56+2
        local rows = {}
        for row=0,5 do
            local y = row*80+5
            rows[row+1] = {x/512,(x+51)/512,y/512,(y+70)/512}
        end
        classArt[token] = rows
    end
end
local function microArt(index,state,color)
    if index==1 then
        local _,class = UnitClass("player")
        local rows = classArt[class]
        if rows then return classPath, rows[state+(color and 0 or 3)] end
        -- 登录早期职业尚未就绪时用原版角色剪影。
    end
    local entry = menu[index]
    if color and entry[1] then
        return microPath.."color_micro\\"..entry[1].."-"..states[state]..".tga", colorUV
    end
    return microPath.."uimicromenu2x.tga", entry[state+1]
end
DFUI.MicroArt = microArt

-- Keep the atlas index stable even when optional client buttons are absent.
function DFUI.MicroButtonAvailable(index)
    if index==6 then return ShowTWBGQueueMenu end
    if index==7 then return LFT_Toggle end
    if index==8 then return EBCMinimapDropdown and ShowEBCMinimapDropdown end
    return true
end

function DFUI.MicroTalentLocked(level)
    return (level or UnitLevel("player")) < 10
end

local function styleButton(button,index,color)
    local path,uv = microArt(index,1,color)
    button:SetNormalTexture(path)
    button:GetNormalTexture():SetTexCoord(unpack(uv))
    path,uv = microArt(index,2,color)
    button:SetPushedTexture(path)
    button:GetPushedTexture():SetTexCoord(unpack(uv))
    path,uv = microArt(index,3,color)
    button:SetHighlightTexture(path)
    button:GetHighlightTexture():SetTexCoord(unpack(uv))
end

DFUI:NewMod("Micro", 1, function()
    local zh = GetLocale()=="zhCN" or GetLocale()=="zhTW"
    -- setup
    local Setup = {
        texpath = microPath,
        fontpath = DFUI:GetInfoOrCons("font"),

        buttons = {},
        microMenuContainer = nil,
        pvpButton = nil,
        lftButton = nil,
        ebcButton = nil,

        msText = nil,
        bwText = nil,
        fpsText = nil,
        netStatsFrame = nil,
        netStatsFrameBG = nil,
        latencyIndicator = nil,
        latencyTexture = nil,

        appearance = {
            scale = 0.85,
            alpha = 1.0,
            microDarkMode = false,
        },

        buttonWidth = 20,
        buttonHeight = 30,
        buttonSpacing = 2,
    }

    function Setup:CreateContainer()
        self.microMenuContainer = CreateFrame("Frame", "DFUIMicroMenuContainer", UIParent)
        self.microMenuContainer:SetWidth((self.buttonWidth + 2) * 10)
        self.microMenuContainer:SetHeight(self.buttonHeight)
        self.microMenuContainer:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -15, 15)
        self.microMenuContainer:SetClampedToScreen(true)
    end

    function Setup:BlizzardButtons()
        self.buttons = {
            CharacterMicroButton,
            SpellbookMicroButton,
            TalentMicroButton,
            QuestLogMicroButton,
            SocialsMicroButton,
            WorldMapMicroButton,
            MainMenuMicroButton,
            HelpMicroButton,
        }
        for _, button in ipairs(self.buttons) do
            if button then
                button:Show()
                button:Enable()
                button:SetAlpha(1)
            end
        end
    end

    function Setup:PvPButton()
        self.pvpButton = CreateFrame("Button", "DFUIPvPMicroButton", self.microMenuContainer)
        self.pvpButton:SetWidth(self.buttonWidth)
        self.pvpButton:SetHeight(self.buttonHeight)
        self.pvpButton:SetHitRectInsets(0, 0, 0, 0)
        self.pvpButton:Show()
        self.pvpButton:Enable()
        self.pvpButton:SetScript("OnClick", function()
            if BattlefieldFrame and BattlefieldFrame:IsVisible() then
                ToggleGameMenu()
            elseif ShowTWBGQueueMenu then
                ShowTWBGQueueMenu()
            end
        end)
        self.pvpButton:SetScript("OnEnter", function()
            GameTooltip:SetOwner(self.pvpButton, "ANCHOR_RIGHT")
            GameTooltip:SetText(zh and "玩家对战" or "Player vs Player", 1, 1, 1)
            GameTooltip:AddLine(zh and "打开战场排队界面。" or "Open the battleground queue.")
            GameTooltip:Show()
        end)
        self.pvpButton:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    function Setup:LFTButton()
        self.lftButton = CreateFrame("Button", "DFUILFTMicroButton", self.microMenuContainer)
        self.lftButton:SetWidth(self.buttonWidth)
        self.lftButton:SetHeight(self.buttonHeight)
        self.lftButton:SetHitRectInsets(0, 0, 0, 0)
        self.lftButton:Show()
        self.lftButton:Enable()
        self.lftButton:SetScript("OnClick", function() if LFT_Toggle then LFT_Toggle() end end)
        self.lftButton:SetScript("OnEnter", function()
            GameTooltip:SetOwner(self.lftButton, "ANCHOR_RIGHT")
            GameTooltip:SetText(zh and "寻找队伍" or "Looking For Team", 1, 1, 1)
            GameTooltip:AddLine(zh and "打开组队查找器寻找队友。" or "Open the group finder.")
            GameTooltip:AddLine(zh and "组队后需自行前往地下城。" or "You must travel to the dungeon yourself.")
            GameTooltip:Show()
        end)
        self.lftButton:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    function Setup:EBCButton()
        self.ebcButton = CreateFrame("Button", "DFUIEBCMicroButton", self.microMenuContainer)
        self.ebcButton:SetWidth(self.buttonWidth)
        self.ebcButton:SetHeight(self.buttonHeight)
        self.ebcButton:SetHitRectInsets(0, 0, 0, 0)
        self.ebcButton:Show()
        self.ebcButton:Enable()
        self.ebcButton:SetScript("OnClick", function()
            if not EBCMinimapDropdown or not ShowEBCMinimapDropdown then return end
            EBCMinimapDropdown:ClearAllPoints()
            EBCMinimapDropdown:SetPoint("CENTER", self.ebcButton, 0, 65)
            ShowEBCMinimapDropdown()
        end)
        self.ebcButton:SetScript("OnEnter", function()
            GameTooltip:SetOwner(self.ebcButton, "ANCHOR_RIGHT")
            GameTooltip:SetText("Everlook Broadcasting Co.", 1, 1, 1, 1, true)
            GameTooltip:AddLine(zh and "打开广播菜单，收听游戏电台。" or "Open the radio menu.", nil, nil, nil, true)
            GameTooltip:Show()
        end)
        self.ebcButton:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    function Setup:LowLevelTalentButton()
        if not DFUI.lowLevelTalentsButton then
            local lowLevelTalentsButton = CreateFrame("Button", "DFUILowLevelTalentsButton", Setup.microMenuContainer)
            lowLevelTalentsButton:SetWidth(Setup.buttonWidth)
            lowLevelTalentsButton:SetHeight(Setup.buttonHeight)
            lowLevelTalentsButton:SetPoint("TOPLEFT", Setup.buttons[3], "TOPLEFT", 0, 0)
            local path,uv = microArt(3,4,true)
            lowLevelTalentsButton:SetNormalTexture(path)
            lowLevelTalentsButton:GetNormalTexture():SetTexCoord(unpack(uv))

            lowLevelTalentsButton:SetScript("OnEnter", function()
                GameTooltip:SetOwner(lowLevelTalentsButton, "ANCHOR_RIGHT")
                GameTooltip:SetText(zh and "天赋" or "Talents", 1, 1, 1)
                GameTooltip:AddLine(zh and "角色达到 10 级后可学习天赋。" or "Talents become available at level 10.")
                GameTooltip:Show()
            end)

            lowLevelTalentsButton:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)

            DFUI.lowLevelTalentsButton = lowLevelTalentsButton

            local function UpdateTalentButtonVisibility(level)
                if DFUI.MicroTalentLocked(level) then
                    lowLevelTalentsButton:Show()
                    Setup.buttons[3]:Hide()
                else
                    lowLevelTalentsButton:Hide()
                    Setup.buttons[3]:Show()
                end
            end

            local talentVisibilityFrame = CreateFrame("Frame")
            talentVisibilityFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
            talentVisibilityFrame:RegisterEvent("PLAYER_LEVEL_UP")
            talentVisibilityFrame:SetScript("OnEvent", function()
                -- 升级事件触发时 UnitLevel 可能仍是旧等级，以事件参数为准。
                UpdateTalentButtonVisibility(event == "PLAYER_LEVEL_UP" and arg1 or nil)
                talentVisibilityFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
            end)

            UpdateTalentButtonVisibility()
        end
    end

    function Setup:ArrangeButtons()
        -- insert custom buttons after SocialsMicroButton (index 5)
        local newButtons = {}
        for i, button in ipairs(self.buttons) do
            table.insert(newButtons, button)
            if i == 5 then
                table.insert(newButtons, self.pvpButton)
                table.insert(newButtons, self.lftButton)
                table.insert(newButtons, self.ebcButton)
            end
        end
        self.buttons = newButtons

        for i, button in ipairs(self.buttons) do
            button:Show()
            button:Enable()
            button:SetParent(self.microMenuContainer)
            button:ClearAllPoints()
            local xOffset = (i-1) * (self.buttonWidth + self.buttonSpacing)
            button:SetPoint("TOPLEFT", self.microMenuContainer, "TOPLEFT", xOffset, 0)
            button:SetWidth(self.buttonWidth)
            button:SetHeight(self.buttonHeight)
            button:SetHitRectInsets(0, 0, 0, 0)
            if button == self.pvpButton or button == self.lftButton then
                local regions = {button:GetRegions()}
                for _, region in ipairs(regions) do
                    if region:GetObjectType() == "Texture" then
                        region:Hide()
                    end
                end
            end
        end
    end

    function Setup:HideOtherUI()
        -- 原生脚本仍可刷新隐藏头像，按钮三态由公共图集负责。
        if MicroButtonPortrait then MicroButtonPortrait:Hide() end
        if ShopMicroButton then ShopMicroButton:Hide() end
        if PVPMicroButton then PVPMicroButton:Hide() end

        if LFT then LFT:Hide() end
        if MinimapShopFrame then MinimapShopFrame:Hide() end
        if TWMiniMapBattlefieldFrame then TWMiniMapBattlefieldFrame:Hide() end
    end

    function Setup:DisableBlizzardFPS()
        UIPARENT_MANAGED_FRAME_POSITIONS["FramerateLabel"] = nil
        if FramerateLabel then
            FramerateLabel:ClearAllPoints()
            FramerateLabel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
            FramerateLabel:SetFont("Fonts\\FRIZQT__.TTF", 9, "")
            FramerateLabel:SetTextColor(1, 1, 1, 0)
        end
        if FramerateText then
            FramerateText:SetFont("Fonts\\FRIZQT__.TTF", 9, "")
            FramerateText:SetTextColor(1, 1, 1, 0)
        end
    end

    function Setup:NetStats()
        self.netStatsFrame = CreateFrame("Frame", "DFUI_NetStatsFrame", UIParent)
        self.netStatsFrame:SetPoint("BOTTOMRIGHT", CharacterMicroButton, "BOTTOMLEFT", -10, -1)
        self.netStatsFrame:SetWidth(98)
        self.netStatsFrame:SetHeight(26)
        self.netStatsFrame:SetClampedToScreen(true)

        self.netStatsFrameBG = self.netStatsFrame:CreateTexture(nil, "BACKGROUND")
        self.netStatsFrameBG:SetAllPoints(self.netStatsFrame)
        self.netStatsFrameBG:SetTexture(0, 0, 0, 0.3)

        local size = 9

        self.msText = self.netStatsFrame:CreateFontString(nil, "OVERLAY")
        self.msText:SetPoint("TOPRIGHT", self.netStatsFrame, "TOPRIGHT", -8, -2)
        self.msText:SetFont("Fonts\\FRIZQT__.TTF", size, "")
        self.msText:SetTextColor(1, 1, 1, 1)

        self.bwText = self.netStatsFrame:CreateFontString(nil, "OVERLAY")
        self.bwText:SetPoint("TOPRIGHT", self.msText, "BOTTOMRIGHT", 0, -3)
        self.bwText:SetFont("Fonts\\FRIZQT__.TTF", size, "")
        self.bwText:SetTextColor(1, 1, 1, 1)

        self.fpsText = self.netStatsFrame:CreateFontString(nil, "OVERLAY")
        self.fpsText:SetPoint("RIGHT", self.msText, "LEFT", -10, 0)
        self.fpsText:SetFont("Fonts\\FRIZQT__.TTF", size, "")
        self.fpsText:SetTextColor(1, 1, 1, 1)

        self.latencyIndicator = CreateFrame("Frame", "DFUI_LatencyIndicator", UIParent)
        self.latencyIndicator:SetPoint("TOP", HelpMicroButton, "BOTTOM", 0, 7)
        self.latencyIndicator:SetWidth(20)
        self.latencyIndicator:SetHeight(15)

        self.latencyTexture = self.latencyIndicator:CreateTexture(nil, "ARTWORK")
        self.latencyTexture:SetAllPoints(self.latencyIndicator)

        self.netStatsFrame:SetScript("OnUpdate", function()
            local now = GetTime()
            if (this.tick or 0) > now then return end
            this.tick = now + 0.5

            local bandwidthIn, bandwidthOut, latencyHome = GetNetStats()
            self.msText:SetText(string.format("MS: %d", latencyHome))
            self.bwText:SetText(string.format("UL/DL: %.1f / %.1f", bandwidthIn, bandwidthOut))
            self.fpsText:SetText(string.format("FPS: %d", GetFramerate()))
        end)

        self.latencyIndicator:SetScript("OnUpdate", function()
            local now = GetTime()
            if (this.tick or 0) > now then return end
            this.tick = now + 2

            local _, _, latencyHome = GetNetStats()
            if latencyHome < 100 then
                self.latencyTexture:SetTexture(self.texpath.. "LatencyGreen.tga")
            elseif latencyHome < 200 then
                self.latencyTexture:SetTexture(self.texpath.. "LatencyYellow.tga")
            else
                self.latencyTexture:SetTexture(self.texpath.. "LatencyRed.tga")
            end
        end)

        self.netStatsFrame:Hide()

        local checkTimer = CreateFrame("Frame")
        hooksecurefunc("ToggleFramerate", function()
            checkTimer:SetScript("OnUpdate", function()
                if (this.tick or 0) > GetTime() then return end
                this.tick = GetTime() + 0.1

                if FramerateLabel and FramerateLabel:IsVisible() then
                    self.netStatsFrame:Show()
                    DFUI.activeScripts["NetStatsFrameScript"] = true
                else
                    self.netStatsFrame:Hide()
                    DFUI.activeScripts["NetStatsFrameScript"] = false
                end
                checkTimer:SetScript("OnUpdate", nil)
            end)
        end)
    end

    function Setup:Run()
        self:CreateContainer()
        self:BlizzardButtons()
        self:PvPButton()
        self:LFTButton()
        self:EBCButton()
        self:ArrangeButtons()
        self:HideOtherUI()

        self:DisableBlizzardFPS()
        self:NetStats()
    end

    -- init setup
    Setup:Run()

    -- expose
    DFUI.microMenuContainer = Setup.microMenuContainer
    DFUI.netStatsFrame = Setup.netStatsFrame
    DFUI.gameMenuButton = MainMenuMicroButton

    -- callbacks
    local callbacks = {}

    callbacks.microDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Micro", "microDarkMode")
        local microColor = DFUI:GetTempDB("Micro", "microColor")
        local r, g, b = microColor[1] * (1 - intensity), microColor[2] * (1 - intensity), microColor[3] * (1 - intensity)
        local color = value and {r, g, b} or {1, 1, 1}

        for _, button in ipairs(Setup.buttons) do
            local normalTexture = button:GetNormalTexture()
            if normalTexture then
                normalTexture:SetVertexColor(color[1], color[2], color[3])
            end
        end

        if DFUI.lowLevelTalentsButton then
            local normalTexture = DFUI.lowLevelTalentsButton:GetNormalTexture()
            if normalTexture then
                normalTexture:SetVertexColor(color[1], color[2], color[3])
            end
        end
    end

    callbacks.microColor = function(value)
        local intensity = DFUI:GetTempDB("Micro", "microDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

        for _, button in ipairs(Setup.buttons) do
            local normalTexture = button:GetNormalTexture()
            if normalTexture then
                normalTexture:SetVertexColor(r, g, b)
            end
        end

        if DFUI.lowLevelTalentsButton then
            local normalTexture = DFUI.lowLevelTalentsButton:GetNormalTexture()
            if normalTexture then
                normalTexture:SetVertexColor(r, g, b)
            end
        end
    end

    callbacks.microScale = function(value)
        if DFUI.microMenuContainer then
            DFUI.microMenuContainer:SetScale(value)
        end
    end

    callbacks.microAlpha = function(value)
        if DFUI.microMenuContainer then
            DFUI.microMenuContainer:SetAlpha(value)
        end
    end

    callbacks.microSpacing = function(value)
        if DFUI.microMenuContainer and Setup.buttons then
            -- Preserve atlas indices while omitting missing client extensions.
            local count = 0
            for index, button in ipairs(Setup.buttons) do
                if not DFUI.MicroButtonAvailable(index) then
                    button:Hide()
                else
                    if button == Setup.pvpButton or button == Setup.lftButton or button == Setup.ebcButton then
                        button:Show()
                    end
                    button:ClearAllPoints()
                    button:SetPoint("TOPLEFT", DFUI.microMenuContainer, "TOPLEFT", count * (Setup.buttonWidth + value), 0)
                    count = count + 1
                end
            end
            DFUI.microMenuContainer:SetWidth((Setup.buttonWidth + value) * count)
        end
    end

    callbacks.switchColor = function(value)
        for i=1,table.getn(menu) do
            if Setup.buttons[i] then styleButton(Setup.buttons[i],i,value) end
        end
        Setup:LowLevelTalentButton()
        callbacks.microColor(DFUI:GetTempDB("Micro", "microColor"))
    end

    callbacks.smallFPS = function(value)
        if not Setup.netStatsFrame or not Setup.fpsText or not Setup.msText or not Setup.bwText then return end

        local smallFontSize = 8
        local normalFontSize = 9
        local fontPath = "Fonts\\FRIZQT__.TTF"

        if value then
            Setup.bwText:SetAlpha(0)
            Setup.fpsText:ClearAllPoints()
            Setup.fpsText:SetPoint("TOPRIGHT", Setup.netStatsFrame, "TOPRIGHT", -6, -2)
            Setup.msText:ClearAllPoints()
            Setup.msText:SetPoint("TOPRIGHT", Setup.netStatsFrame, "TOPRIGHT", -6, -14)

            Setup.fpsText:SetFont(fontPath, smallFontSize, "")
            Setup.msText:SetFont(fontPath, smallFontSize, "")

            Setup.netStatsFrame:SetWidth(45)
            Setup.netStatsFrame:SetHeight(25)
        else
            Setup.bwText:SetAlpha(1)
            Setup.msText:ClearAllPoints()
            Setup.msText:SetPoint("TOPRIGHT", Setup.netStatsFrame, "TOPRIGHT", -8, -2)
            Setup.fpsText:ClearAllPoints()
            Setup.fpsText:SetPoint("RIGHT", Setup.msText, "LEFT", -10, 0)

            Setup.fpsText:SetFont(fontPath, normalFontSize, "")
            Setup.msText:SetFont(fontPath, normalFontSize, "")

            Setup.netStatsFrame:SetWidth(98)
            Setup.netStatsFrame:SetHeight(26)
        end
    end

    DFUI.activeScripts["NetStatsFrameScript"] = false

    -- execute callbacks
    DFUI:NewCallbacks("Micro", callbacks)
    local optional = CreateFrame("Frame")
    optional:RegisterEvent("PLAYER_ENTERING_WORLD")
    optional:RegisterEvent("ADDON_LOADED")
    optional:SetScript("OnEvent", function()
        if event=="PLAYER_ENTERING_WORLD" then
            styleButton(CharacterMicroButton,1,DFUI:GetTempDB("Micro","switchColor"))
            callbacks.microColor(DFUI:GetTempDB("Micro","microColor"))
        end
        callbacks.microSpacing(DFUI:GetTempDB("Micro", "microSpacing"))
        if DFUI.MicroButtonAvailable(6) and DFUI.MicroButtonAvailable(7) and DFUI.MicroButtonAvailable(8) then
            optional:UnregisterEvent("ADDON_LOADED")
        end
    end)
end)
