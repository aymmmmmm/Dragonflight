DFUI:NewDefaults("Micro", {
    enabled = {true},
    microDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    microColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改微型菜单颜色", nil, nil},
    switchColor = {true, "checkbox", nil, nil, "微型菜单基础", 3, "在灰色和彩色微型菜单之间切换", nil, nil},
    microScale = {0.85, "slider", {0.5, 1.5, 0.05}, nil, "微型菜单基础", 4, "调整微型菜单的缩放", nil, nil},
    microAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "微型菜单基础", 5, "调整微型菜单的透明度", nil, nil},
    microSpacing = {3, "slider", {0, 15, 1}, nil, "微型菜单基础", 6, "调整微型菜单按钮间距", nil, nil},
    smallFPS = {false, "checkbox", nil, nil, "功能调整", 7, "显示更小的帧率/延迟监控 (CTRL+R)", "面板默认用 Ctrl+R 显示或隐藏。精简样式不显示上传和下载流量。", nil},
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
    {"pvp"},
    {"eye", region(1,163), region(81,109), region(41,109)},
    {"horseshoe", region(82,325,37,49), region(82,378,37,51), region(82,378,37,51)},
    {"shield", region(161,109), region(161,55), region(201,55)},
    {"book", region(1,271), region(201,163), region(161,163)},
    {"wow", region(1,109), region(161,271), region(121,325)},
    {"question", region(201,217), region(121,217), region(161,217)},
}
DFUI.MicroButtonCount = table.getn(menu)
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
    -- The red journal belongs to the guide. Give PvP its own crossed swords.
    if entry[1]=="pvp" then
        local x,y=(state-1)*52,color and 0 or 80
        return microPath.."pvp-swords.tga",{x/256,(x+52)/256,y/256,(y+78)/256}
    end
    if color and entry[1] then
        return microPath.."color_micro\\"..entry[1].."-"..states[state]..".tga", colorUV
    end
    return microPath.."uimicromenu2x.tga", entry[state+1]
end
DFUI.MicroArt = microArt

-- 旧版 EBC 在 OnMouseUp 打开下拉框。Octo 登录时将旧框的 Show 置空，
-- 在小地图按钮上另绑 OnClick。每次取当前脚本，不能缓存登录前的结果。
local _G=getfenv(0)
local function radioClick()
    return EBC_Minimap and EBC_Minimap:GetScript("OnClick")
end

-- 与 Octo 入口共存时，只有客户端仍提供完整的双频道控件才使用 EBC。
local function dualRadio()
    local f=EBCMinimapDropdown
    return f and ShowEBCMinimapDropdown and f.CheckButton1 and f.CheckButton2 and f.slider and f.MuteButton
end

-- Keep the atlas index stable even when optional client buttons are absent.
function DFUI.MicroButtonAvailable(index)
    if index==6 then return ShowTWBGQueueMenu end
    if index==7 then return LFT_Toggle end
    if index==8 then return radioClick() or (EBCMinimapDropdown and ShowEBCMinimapDropdown) end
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

-- 菜单留在 UIParent 坐标系，微菜单的缩放不应改变文字或按钮尺寸。
local function anchorRadio(frame,button)
    local left,top=button:GetLeft(),button:GetTop()
    local scale=DFUI:UIParentToFrameScale(button)
    local dx=0
    if left then
        local center=(left+button:GetWidth()/2)/scale
        local margin=frame:GetWidth()/2+(frame.dfRadioPanel and 13 or 6)
        dx=math.max(margin,math.min(center,UIParent:GetWidth()-margin))-center
    end
    frame:ClearAllPoints()
    frame:SetClampedToScreen(true)
    local overhang=frame.dfRadioPanel and 16 or 0
    if top and top/scale+frame:GetHeight()+6+overhang>UIParent:GetHeight() then
        frame:SetPoint("TOP",button,"BOTTOM",dx,-6-overhang)
    else
        frame:SetPoint("BOTTOM",button,"TOP",dx,6)
    end
end

local radioText=({
    zhCN={"藏宝海湾海盗电台","暂无电台播出","关闭广播","打开电台菜单。"},
    zhTW={"Booty Bay Pirate Radio","目前尚未播出","停止播放","按一下查看播放列表。"},
    deDE={"Booty Bay Pirate Radio","Kein Sender auf Sendung","Radio aus","Radiomenü öffnen."},
    frFR={"Booty Bay Pirate Radio","Aucune station en direct","Éteindre","Ouvrir le menu radio."},
    esES={"Booty Bay Pirate Radio","No hay emisoras al aire","Apagar radio","Abrir el menú de radio."},
    ruRU={"Booty Bay Pirate Radio","Нет станций в эфире","Выключить","Открыть меню радио."},
    koKR={"Booty Bay Pirate Radio","방송 중인 채널이 없습니다","라디오 끄기","라디오 메뉴를 엽니다."},
})[GetLocale()] or {"Booty Bay Pirate Radio","No stations on air yet","Radio off","Open the radio menu."}

-- The original client has no binding for Help or these optional buttons.
_G.BINDING_HEADER_DFUI_MICRO="DFUI "..DFUI.L("微型菜单")
_G.BINDING_NAME_DFUI_MICRO_HELP=DFUI.L("帮助")
_G.BINDING_NAME_DFUI_MICRO_PVP=DFUI.L("玩家对战")
_G.BINDING_NAME_DFUI_MICRO_LFT=DFUI.L("寻找队伍")
_G.BINDING_NAME_DFUI_MICRO_RADIO=radioText[1]

-- Octo 首次打开时才创建整屏容器。只排版已知的原生按钮，保留其点击、
-- 悬停、选台边框和播放状态。空台提示是容器上的匿名 FontString。
local function styleRadio(frame)
    local buttons={}
    local n=0
    while _G["OctoRadioBtn"..(n+1)] do
        local b=_G["OctoRadioBtn"..(n+1)]
        if b:GetParent()~=frame or not b.label or b.octoIsOff==nil then return end
        n=n+1
        buttons[n]=b
    end
    if n==0 or not buttons[n].octoIsOff then return end
    local style=DFUI.Typography
    local empty=n==1
    if empty then
        for _,t in ipairs({frame:GetRegions()}) do
            if t:GetObjectType()=="FontString" and t:GetText()=="No stations on air yet" then
                t:ClearAllPoints()
                t:SetPoint("TOP",frame,"TOP",0,-39)
                style.Apply(t,"note")
                t:SetText(radioText[2])
            end
        end
    end
    -- 有频道时沿用原生顺序，从下方起环形排列，给长方形按钮预留横向间距。
    -- 超过八个按钮时改为四列，避免大环超出窄屏或盖住微菜单。
    local rows=n>8 and math.ceil(n/4)
    local rx=n<=2 and 0 or math.max(84,n*24)
    local ry=math.max(38,n*8)
    frame:ClearAllPoints()
    frame:SetWidth(rows and 528 or math.max(240,rx*2+148))
    frame:SetHeight(rows and rows*28+48 or empty and 100 or ry*2+80)
    frame:EnableMouse(true)
    if DFUI.StyleSmallMenu then DFUI.StyleSmallMenu(frame) end
    if not frame.dfSmallMenu then
        frame:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16,tile=true,tileSize=32,
            insets={left=4,right=4,top=4,bottom=4}})
    end
    local icon=frame:CreateTexture(nil,"ARTWORK")
    local path,uv=microArt(8,1,DFUI:GetTempDB("Micro","switchColor"))
    icon:SetTexture(path)
    icon:SetTexCoord(unpack(uv))
    icon:SetWidth(18) icon:SetHeight(25)
    icon:SetPoint("TOPLEFT",frame,"TOPLEFT",10,-6)
    local size=style.Fit(radioText[1],frame:GetWidth()-68,style.face,style.section,"",style.small)
    local title=style.Apply(frame:CreateFontString(nil,"OVERLAY"),"groupTitle",nil,nil,size)
    title:SetPoint("LEFT",icon,"RIGHT",6,0)
    title:SetText(radioText[1])
    local close=DFUI.CreateRedButton(frame,"close",function() frame:Hide() end)
    close:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-7,-7)
    for i,b in ipairs(buttons) do
        b:ClearAllPoints()
        if empty then
            b:SetPoint("BOTTOM",frame,"BOTTOM",0,12)
        elseif rows then
            local row=math.floor((i-1)/4)
            local cols=math.min(4,n-4*row)
            b:SetPoint("CENTER",frame,"CENTER",(i-row*4-(cols+1)/2)*126,(rows-1-2*row)*14-14)
        else
            local angle=-(math.pi/2+(i-1)*2*math.pi/n)
            b:SetPoint("CENTER",frame,"CENTER",rx*math.cos(angle),ry*math.sin(angle)-14)
        end
        if DFUI.StyleSmallTooltip and b.GetBackdropBorderColor then DFUI.StyleSmallTooltip(b) end
        -- 按钮只显示一行，完整台名由原生悬停提示提供。
        b.label:SetWidth(b:GetWidth()-12)
        b.label:SetHeight(b:GetHeight()-4)
        if b.octoIsOff then b.label:SetText(radioText[3]) end
        style.Apply(b.label,b.octoIsOff and "danger" or "button",nil,nil,style.dense)
    end
    table.insert(UISpecialFrames,frame:GetName())
    -- 停用 DFUI 小地图时，仍可从原生按钮打开，不能沿用微菜单的锚点。
    DFUI.env.HookScript(frame,"OnShow",function()
        if EBC_Minimap and EBC_Minimap:IsVisible() then anchorRadio(frame,EBC_Minimap) end
    end)
    frame.dfRadio=true
end

local function toggleRadio(button)
    if GameTooltip then GameTooltip:Hide() end
    if dualRadio() and radioClick() then
        local menu=EBCMinimapDropdown
        if menu:IsShown() then menu:Hide() return end
        if OctoRadioRadial and OctoRadioRadial:IsShown() then OctoRadioRadial:Hide() end
        anchorRadio(menu,button)
        -- Octo 只覆盖了旧面板实例的 Show。借用同类型 Frame 的方法，不改写原脚本。
        DFUI.microMenuContainer.Show(menu)
        return
    end
    local click=radioClick()
    if not click then
        if EBCMinimapDropdown and ShowEBCMinimapDropdown then
            anchorRadio(EBCMinimapDropdown,button)
            ShowEBCMinimapDropdown()
        end
        return
    end
    -- 向隐藏的小地图按钮转交左击，不触发旧版 XML 的 OnMouseUp。
    local previous=_G.this
    _G.this=EBC_Minimap
    local ok,err=pcall(click)
    _G.this=previous
    if not ok then error(err,0) end
    local frame=OctoRadioRadial
    if frame and frame:IsShown() then
        if not frame.dfRadio then styleRadio(frame) end
        if frame.dfRadio then anchorRadio(frame,button) end
    end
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
        self.microMenuContainer:SetWidth((self.buttonWidth + self.buttonSpacing) * DFUI.MicroButtonCount)
        self.microMenuContainer:SetHeight(self.buttonHeight)
        self.microMenuContainer:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -15, 15)
        self.microMenuContainer:SetClampedToScreen(true)
    end

    function Setup:GuideButton()
        local button=CreateFrame("Button","DFUIAdventureMicroButton",self.microMenuContainer)
        self.guideButton=button
        button:SetScript("OnClick",function()
            GameTooltip:Hide()
            _G.SlashCmdList.DFUIADVENTURE("")
        end)
        button:SetScript("OnEnter",function()
            GameTooltip:SetOwner(button,"ANCHOR_LEFT")
            GameTooltip:SetText(DFUI.L("冒险指南"),1,1,1)
            GameTooltip:AddLine(DFUI.L("查看副本地图、掉落、任务和奖励。"))
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end

    function Setup:BlizzardButtons()
        self.buttons = {
            CharacterMicroButton,
            SpellbookMicroButton,
            TalentMicroButton,
            QuestLogMicroButton,
            SocialsMicroButton,
            WorldMapMicroButton,
            self.guideButton,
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
            GameTooltip:SetText(DFUI.L("玩家对战"), 1, 1, 1)
            GameTooltip:AddLine(DFUI.L("打开战场排队界面。"))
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
            GameTooltip:SetText(DFUI.L("寻找队伍"), 1, 1, 1)
            GameTooltip:AddLine(DFUI.L("打开组队查找器寻找队友。"))
            GameTooltip:AddLine(DFUI.L("组队后需自行前往地下城。"))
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
        self.ebcButton:SetScript("OnClick", function() toggleRadio(self.ebcButton) end)
        self.ebcButton:SetScript("OnEnter", function()
            GameTooltip:SetOwner(self.ebcButton, "ANCHOR_RIGHT")
            local octo=radioClick() and not dualRadio()
            GameTooltip:SetText(octo and radioText[1] or EBC_TITLE or "Everlook Broadcasting Co.", 1, 1, 1, 1, true)
            GameTooltip:AddLine(radioText[4], nil, nil, nil, true)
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
                GameTooltip:SetText(DFUI.L("天赋"), 1, 1, 1)
                GameTooltip:AddLine(DFUI.L("角色达到 10 级后可学习天赋。"))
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
            FramerateLabel:SetFont(DFUI.Typography.face, 10, "")
            FramerateLabel:SetTextColor(1, 1, 1, 0)
        end
        if FramerateText then
            FramerateText:SetFont(DFUI.Typography.face, 10, "")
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

        -- 两行共用 26 高的底板，只放得下 10 号字
        local size = DFUI.Typography.small

        self.msText = self.netStatsFrame:CreateFontString(nil, "OVERLAY")
        self.msText:SetPoint("TOPRIGHT", self.netStatsFrame, "TOPRIGHT", -8, -2)
        DFUI.Typography.Apply(self.msText, "body", nil, nil, size)

        self.bwText = self.netStatsFrame:CreateFontString(nil, "OVERLAY")
        self.bwText:SetPoint("TOPRIGHT", self.msText, "BOTTOMRIGHT", 0, -3)
        DFUI.Typography.Apply(self.bwText, "body", nil, nil, size)

        self.fpsText = self.netStatsFrame:CreateFontString(nil, "OVERLAY")
        self.fpsText:SetPoint("RIGHT", self.msText, "LEFT", -10, 0)
        DFUI.Typography.Apply(self.fpsText, "body", nil, nil, size)

        -- 跟随微型菜单缩放和变淡。除以默认缩放 0.85，默认尺寸不变；层级仍低于按钮。
        local scale = DFUI.defaults.Micro.microScale[1]
        self.latencyIndicator = CreateFrame("Frame", "DFUI_LatencyIndicator", self.microMenuContainer)
        self.latencyIndicator:SetFrameLevel(self.microMenuContainer:GetFrameLevel())
        self.latencyIndicator:SetPoint("TOP", HelpMicroButton, "BOTTOM", 0, 7 / scale)
        self.latencyIndicator:SetWidth(20 / scale)
        self.latencyIndicator:SetHeight(15 / scale)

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
        self:GuideButton()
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

        local size = DFUI.Typography.small
        local fontPath = DFUI.Typography.face

        if value then
            Setup.bwText:SetAlpha(0)
            Setup.fpsText:ClearAllPoints()
            Setup.fpsText:SetPoint("TOPRIGHT", Setup.netStatsFrame, "TOPRIGHT", -6, -2)
            Setup.msText:ClearAllPoints()
            Setup.msText:SetPoint("TOPRIGHT", Setup.netStatsFrame, "TOPRIGHT", -6, -14)

            Setup.fpsText:SetFont(fontPath, size, "")
            Setup.msText:SetFont(fontPath, size, "")

            Setup.netStatsFrame:SetWidth(45)
            Setup.netStatsFrame:SetHeight(25)
        else
            Setup.bwText:SetAlpha(1)
            Setup.msText:ClearAllPoints()
            Setup.msText:SetPoint("TOPRIGHT", Setup.netStatsFrame, "TOPRIGHT", -8, -2)
            Setup.fpsText:ClearAllPoints()
            Setup.fpsText:SetPoint("RIGHT", Setup.msText, "LEFT", -10, 0)

            Setup.fpsText:SetFont(fontPath, size, "")
            Setup.msText:SetFont(fontPath, size, "")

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
