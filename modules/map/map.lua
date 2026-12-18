local cycleModes = {"全部追踪", "仅采集", "仅职业", "自定义"}
local gather, classTrack, racial = "采集与专业", "职业追踪", "种族追踪"
-- Octo Spell.dbc 的施放名称。首列为稳定的偏好键，不依赖客户端能否返回法术 ID。
-- 2383/8387、2580/8388 及德鲁伊 5225/猎人 19883 同名，按一项处理。
local trackingByName = {}
do
    local entries = {
        {2383, gather, "寻找草药", "Find Herbs", "약초 찾기", "Découverte d'herbes", "Kräutersuche", "Поиск трав", "Buscar Hierbas", "Localizar Plantas", "尋找草藥"},
        {2580, gather, "寻找矿物", "Find Minerals", "광물 찾기", "Découverte de gisements", "Mineraliensuche", "Поиск минералов", "Buscar Minerales", "Localizar Minérios", "尋找礦物"},
        {52917, gather, "寻找树木", "Find Trees", "나무 찾기", "Découverte d'arbres", "Baumsuche", "Поиск деревьев", "Encontrar Árboles", "Encontrar Árvores", "尋找樹木"},
        {123, gather, "寻找渔点", "Find Fish", "물고기 찾기", "Découverte de poissons", "Fischsuche", "Поиск рыбы", "Buscar Peces", "Localizar Peixes", "尋找漁點"},
        {5502, classTrack, "感知亡灵", "Sense Undead", "언데드 감지", "Détection des morts-vivants", "Untote spüren", "Чутье на нежить", "Captar No-muertos", "Detectar Morto-vivo", "感知不死生物"},
        {5500, classTrack, "感知恶魔", "Sense Demons", "악마 감지", "Détection des démons", "Dämonen spüren", "Чутье на демонов", "Captar Demonios", "Detectar Demônios", "感知惡魔"},
        {1494, classTrack, "追踪野兽", "Track Beasts", "야수 추적", "Pistage des bêtes", "Wildtiere aufspüren", "Выслеживание животных", "Rastrear Bestias", "Rastrear Feras", "追蹤野獸"},
        {19883, classTrack, "追踪人型生物", "Track Humanoids", "인간형 추적", "Pistage des humanoïdes", "Humanoide aufspüren", "Выслеживание гуманоидов", "Rastrear Humanoides", "追蹤人型生物"},
        {19885, classTrack, "追踪隐藏生物", "Track Hidden", "은신 추적", "Pistage des camouflés", "Verborgenes aufspüren", "Выслеживание скрытых", "Rastrear Lo Oculto", "Rastrear Furtivos", "追蹤隱藏生物"},
        {19884, classTrack, "追踪亡灵", "Track Undead", "언데드 추적", "Pistage des morts-vivants", "Untote aufspüren", "Выслеживание нежити", "Rastrear No-muertos", "Rastrear Mortos-vivos", "追蹤亡靈"},
        {19878, classTrack, "追踪恶魔", "Track Demons", "악마 추적", "Pistage des démons", "Dämonen aufspüren", "Выслеживание демонов", "Rastrear Demonios", "Rastrear Demônios", "追蹤惡魔"},
        {19882, classTrack, "追踪巨人", "Track Giants", "거인 추적", "Pistage des géants", "Riesen aufspüren", "Выслеживание великанов", "Rastrear Gigantes", "追蹤巨人"},
        {19879, classTrack, "追踪龙类", "Track Dragonkin", "용족 추적", "Pistage des draconiens", "Drachkin aufspüren", "Выслеживание драконов", "Rastrear Dragonantes", "Rastrear Draconianos", "追蹤龍類"},
        {19880, classTrack, "追踪元素生物", "Track Elementals", "정령 추적", "Pistage des élémentaires", "Elementare aufspüren", "Выслеживание элементалей", "Rastrear Elementales", "Rastrear Elementais", "追蹤元素生物"},
        {2481, racial, "寻找财宝", "Find Treasure", "보물 찾기", "Découverte de trésors", "Schatzsucher", "Поиск сокровищ", "Encontrar Tesoro", "Localizar Tesouros", "尋找財寶"},
    }
    for order, row in ipairs(entries) do
        local def = {option="trackSpell"..row[1], group=row[2], order=order}
        DFUI:NewDefaults("Map", {[def.option]={false}})
        for i = 3, table.getn(row) do trackingByName[row[i]] = def end
    end
end

DFUI:NewDefaults("Map", {
    enabled = {true},
    pwbVisible = {true},
    trackCycle = {cycleModes[1], "dropdown", cycleModes, nil, "小地图追踪", 27, "左键循环范围", "右键点击追踪按钮可编辑自定义列表。Shift + 左键取消追踪。"},
    mapDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "小地图 · 调整深色模式强度", nil, nil},
    mapColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改地图颜色", nil, nil},
    mapSquare = {false, "checkbox", nil, nil, "地图基础", 3, "显示小地图方形设计", nil, nil},
    trackWaypoint = {true, "checkbox", nil, nil, "小地图追踪", 29, "追踪世界地图标点", "Alt + 左键点击世界地图空白处标点。小地图显示同大陆目标的方向和直线距离。"},
    showSunMoon = {false, "checkbox", nil, nil, "地图基础", 4, "显示暴雪的日/月指示器", nil, nil},
    mapSize = {180, "slider", {140, 350, 1}, nil, "地图基础", 5, "调整小地图的整体大小", "调整尺寸后若显示异常，请移动角色刷新。", nil},
    mapAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "地图基础", 6, "调整整个小地图的透明度", nil, nil},
    mapShadow = {true, "checkbox", nil, nil, "地图阴影", 7, "显示或隐藏小地图内的阴影", nil, nil},
    alphaShadow = {0.3, "slider", {0.1, 1, 0.1}, nil, "地图阴影", 8, "调整小地图阴影的透明度", nil, nil},
    showZoom = {true, "checkbox", nil, nil, "地图缩放", 9, "显示或隐藏小地图上的缩放按钮", nil, nil},
    scaleZoom = {0.8, "slider", {0.2, 2, 0.1}, nil, "地图缩放", 10, "调整缩放按钮的大小", nil, nil},
    alphaZoom = {1, "slider", {0.1, 1, 0.1}, nil, "地图缩放", 11, "调整缩放按钮的透明度", nil, nil},
    zoomX = {-5, "slider", {-100, 100, 1}, nil, "地图缩放", 12, "调整缩放按钮的水平位置", nil, nil},
    zoomY = {40, "slider", {-100, 100, 1}, nil, "地图缩放", 13, "调整缩放按钮的垂直位置", nil, nil},
    showTopPanel = {true, "checkbox", nil, nil, "顶部面板", 14, "显示或隐藏顶部信息面板", nil, nil},
    topPanelWidth = {180, "slider", {100, 600, 1}, nil, "顶部面板", 15, "调整顶部面板的宽度", nil, nil},
    topPanelHeight = {12, "slider", {5, 50, 1}, nil, "顶部面板", 16, "调整顶部面板的高度", nil, nil},
    topPanelFont = {"FRIZQT__.TTF", "dropdown", {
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
    }, nil, "小地图文字设置", 17, "更改小地图使用的字体", nil, nil},
    zoneTextSize = {10, "slider", {6, 30, 1}, nil, "顶部面板区域", 18, "调整区域文字的字体大小", nil, nil},
    zoneTextY = {-3, "slider", {-50, 50, 1}, nil, "顶部面板区域", 19, "调整区域文字的垂直位置", nil, nil},
    zoneTextX = {4, "slider", {-50, 50, 1}, nil, "顶部面板区域", 20, "调整区域文字的水平位置", nil, nil},
    mapTime = {true, "checkbox", nil, nil, "顶部面板时间", 21, "显示或隐藏小地图上的时间显示", nil, nil},
    timeSize = {10, "slider", {6, 30, 1}, "mapTime", "顶部面板时间", 22, "调整时间显示的字体大小", nil, nil},
    timeY = {-3, "slider", {-50, 50, 1}, "mapTime", "顶部面板时间", 23, "调整时间显示的垂直位置", nil, nil},
    timeX = {-4, "slider", {-50, 50, 1}, "mapTime", "顶部面板时间", 24, "调整时间显示的水平位置", nil, nil},
    timeFormat12h = {false, "checkbox", nil, "mapTime", "顶部面板时间", 25, "使用12小时制AM/PM格式代替24小时制", nil, nil},
    textColor = {false, "checkbox", nil, nil, "扩展 PizzaWorldBuffs", 26, "为PizzaWorldBuffs联盟/部落文字着色", nil, nil},
})

-- 只改自己的叠加高光。鼠标离开后，展开的菜单仍保留选中态。
function DFUI.MapButtonFeedback(button, layer)
    local hook=DFUI.env.HookScript
    local shine=button:CreateTexture(nil,layer or "ARTWORK")
    shine:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    shine:SetAllPoints(button)
    shine:SetBlendMode("ADD")
    shine:Hide()
    local over,down,open
    local function paint()
        if over or open then
            shine:SetAlpha(down and .55 or open and .4 or .28)
            shine:Show()
        else shine:Hide() end
    end
    hook(button,"OnEnter",function() over=true paint() end)
    hook(button,"OnLeave",function() over,down=false,false paint() end)
    hook(button,"OnHide",function() over,down,open=false,false,false paint() end)
    hook(button,"OnMouseDown",function() down=true paint() end)
    hook(button,"OnMouseUp",function() down=false paint() end)
    return function(active) open=active paint() end
end

DFUI:NewMod("Map", 1, function()
    local f = CreateFrame("Frame")
    local tracker = CreateFrame("Button", "DFUI_TrackBtn", UIParent)
    local trackerSize = 30
    -- 保持左沿与 Buff 箭头之间的间距，放大的部分向地名栏内延伸。
    local trackerInset = trackerSize - 22
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        -- setup
        local Setup = {
            texpath = "Interface\\AddOns\\Dragonflight\\media\\tex\\minimap\\",

            minimapBorder = nil,
            minimapShadow = nil,
            topPanel = nil,
            bgTexture = nil,
            timeFrame = nil,
            timeText = nil,
            updateTimer = nil,
            mailIcon = nil,
            questframe = nil,
        }

        function Setup:HideBlizzard()
            Minimap:ClearAllPoints()
            Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -35, -60)
            Minimap:SetFrameStrata("MEDIUM")

            MinimapCluster:EnableMouse(false)
            MinimapBorder:Hide()
            MinimapBorderTop:Hide()

            GameTimeFrame:SetScale(0.8)
            GameTimeFrame:ClearAllPoints()
            GameTimeFrame:SetPoint("BOTTOMLEFT", Minimap, "TOPRIGHT", -10, -30)
            KillFrame(MinimapShopFrame)
        end

        function Setup:Minimap()
            self.minimapBorder = Minimap:CreateTexture("MinimapBorder", "OVERLAY")
            self.minimapBorder:SetTexture(self.texpath .. "uiminimapborder.tga")

            self.minimapShadow = Minimap:CreateTexture("MinimapShadow", "BORDER")
            self.minimapShadow:SetTexture(self.texpath .. "uiminimapshadow.tga")

            Minimap:EnableMouseWheel(true)
            Minimap:SetScript("OnMouseWheel", function()
                if arg1 > 0 then
                    MinimapZoomIn:Click()
                elseif arg1 < 0 then
                    MinimapZoomOut:Click()
                end
            end)
        end

        function Setup:MapToggle()
            -- 沿用 MinimapCluster 下的原生按钮和 ToggleMinimap 点击逻辑。
            -- 展开时上箭头已画在边框中，只有收起时需要单独绘制下箭头。
            local button = MinimapToggleButton
            button:SetFrameStrata("MEDIUM")
            button:SetFrameLevel(Minimap:GetFrameLevel() + 3)
            button:SetNormalTexture(nil)
            button:SetPushedTexture(nil)
            button:SetHighlightTexture(nil)
            local arrow = button:CreateTexture(nil, "ARTWORK")
            arrow:SetTexture(self.texpath .. "dfui_collector_toggle.tga")
            arrow:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
            arrow:SetPoint("CENTER", button, "CENTER", 0, 0)
            self.expandArrow = arrow

            local function tooltip()
                GameTooltip:SetOwner(button, "ANCHOR_LEFT")
                GameTooltip:SetText(Minimap:IsShown() and "收起小地图" or "展开小地图")
                GameTooltip:Show()
            end
            local function refresh()
                if Minimap:IsShown() then arrow:Hide() else arrow:Show() end
                if GameTooltip:IsOwned(button) then tooltip() end
            end
            button:SetScript("OnEnter", tooltip)
            button:SetScript("OnLeave", function() GameTooltip:Hide() end)
            HookScript(Minimap, "OnShow", refresh)
            HookScript(Minimap, "OnHide", refresh)
            refresh()
            button:Show()
        end

        function Setup:TopPanel()
            -- 收起地图时仍保留区域和时间。
            self.topPanel = CreateFrame("Frame", "MinimapTopPanel", MinimapCluster)
            self.topPanel:SetFrameStrata("MEDIUM")
            self.topPanel:SetWidth(200)
            self.topPanel:SetHeight(13)
            self.topPanel:SetPoint("BOTTOM", Minimap, "TOP", 0, 30)

            self.bgTexture = self.topPanel:CreateTexture(nil, "BACKGROUND")
            self.bgTexture:SetTexture(self.texpath .. "uiminimap_toppanel.tga")
            self.bgTexture:SetPoint("TOPLEFT", self.topPanel, "TOPLEFT", 0, 0)
            self.bgTexture:SetPoint("BOTTOMRIGHT", self.topPanel, "BOTTOMRIGHT", 5, -20)

            MinimapZoneTextButton:ClearAllPoints()
            MinimapZoneTextButton:SetParent(self.topPanel)
            MinimapZoneTextButton:SetPoint("LEFT", self.topPanel, "LEFT", 4, -2)
            MinimapZoneText:SetJustifyH("LEFT")
            MinimapZoneText:SetFont("Fonts\\FRIZQT__.TTF", 11, "")

            self.timeFrame = CreateFrame("Frame", "MinimapTimeFrame", self.topPanel)
            self.timeFrame:SetWidth(40)
            self.timeFrame:SetHeight(20)
            self.timeFrame:SetPoint("RIGHT", self.topPanel, "RIGHT", -4, -2)
            self.timeFrame:EnableMouse(true)

            self.timeText = self.timeFrame:CreateFontString("MinimapTimeText", "OVERLAY", "GameFontNormal")
            self.timeText:SetPoint("CENTER", self.timeFrame, "CENTER", 0, 0)
            self.timeText:SetFont("Fonts\\FRIZQT__.TTF", 11, "")
            self.timeText:SetTextColor(1, 1, 1, 1)

            self.updateTimer = CreateFrame("Frame")
            self.updateTimer:SetScript("OnUpdate", function()
                if (this.tick or 0) > GetTime() then
                    return
                end
                this.tick = GetTime() + 5

                local use12h = DFUI:GetTempDB('Map', 'timeFormat12h')
                local localTime = use12h and date('%I:%M %p') or date('%H:%M')
                self.timeText:SetText(localTime)
                DFUI.activeScripts['MapTimeScript'] = true
            end)

            self.timeFrame:SetScript("OnEnter", function()
                GameTooltip:SetOwner(this, "ANCHOR_BOTTOMLEFT")
                local hour, minute = GetGameTime()
                local use12h = DFUI:GetTempDB('Map', 'timeFormat12h')
                local localTime = use12h and date('%I:%M %p') or date('%H:%M')
                local serverTime = format('%d:%02d', hour, minute)
                GameTooltip:AddLine('Time')
                GameTooltip:AddLine('Local: ' .. localTime, 1, 1, 1)
                if DFUI.Tweaks:Turtle() then
                    GameTooltip:AddLine('区域时间 '..serverTime,1,1,1)
                    local x,y=GetPlayerMapPosition("player")
                    if x and y and (x>0 or y>0) and GetCurrentMapContinent()==1 then
                        serverTime=format('%d:%02d',math.mod(hour+12,24),minute)
                    elseif not x or not y or (x==0 and y==0) then serverTime="--:--" end
                end
                GameTooltip:AddLine('Server: ' .. serverTime, 1, 1, 1)
                GameTooltip:Show()
            end)

            self.timeFrame:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)

            DFUI.topPanel = self.topPanel
        end

        function Setup:ZoomButtons()
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetParent(Minimap)
            MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", -5, 40)
            MinimapZoomIn:SetScale(0.9)

            MinimapZoomIn:SetNormalTexture(self.texpath.. "ZoomIn32.tga")
            MinimapZoomIn:SetDisabledTexture(self.texpath.. "ZoomIn32-disabled.tga")
            MinimapZoomIn:SetHighlightTexture(self.texpath.. "ZoomIn32-over.tga")
            MinimapZoomIn:SetPushedTexture(self.texpath.. "ZoomIn32-push.tga")

            MinimapZoomOut:ClearAllPoints()
            MinimapZoomOut:SetParent(Minimap)
            MinimapZoomOut:SetPoint("TOPRIGHT", MinimapZoomIn, "BOTTOMLEFT", 0, 0)
            MinimapZoomOut:SetScale(0.9)

            MinimapZoomOut:SetNormalTexture(self.texpath.. "ZoomOut32.tga")
            MinimapZoomOut:SetDisabledTexture(self.texpath.. "ZoomOut32-disabled.tga")
            MinimapZoomOut:SetHighlightTexture(self.texpath.. "ZoomOut32-over.tga")
            MinimapZoomOut:SetPushedTexture(self.texpath.. "ZoomOut32-push.tga")
        end

        function Setup:Mail()
            MiniMapMailFrame:ClearAllPoints()
            MiniMapMailFrame:SetPoint("TOPLEFT", self.topPanel, "BOTTOMLEFT", -2, -1)
            MiniMapMailIcon:SetTexture(self.texpath .. "mail.tga")
            MiniMapMailIcon:SetWidth(32)
            MiniMapMailIcon:SetHeight(32)
            MiniMapMailBorder:Hide()

            self.mailIcon = MiniMapMailIcon
        end

        function Setup:Buffs()
            BuffButton0:ClearAllPoints()
            BuffButton0:SetPoint("TOPRIGHT", Setup.topPanel, "TOPLEFT", -50, 0)

            BuffButton8:ClearAllPoints()
            BuffButton8:SetPoint("TOPRIGHT", Setup.topPanel, "TOPLEFT", -50, -50)

            TempEnchant1:ClearAllPoints()
            TempEnchant1:SetPoint("TOPRIGHT", Setup.topPanel, "TOPLEFT", -50, -100)

            BuffButton16:ClearAllPoints()
            BuffButton16:SetPoint("TOPRIGHT", Setup.topPanel, "TOPLEFT", -50, -150)

            -- BuffButton32 is a Turtle 1.18 extension (扩展 buff 槽); absent on 1.17.
            if BuffButton32 then
                BuffButton32:ClearAllPoints()
                BuffButton32:SetPoint("TOPRIGHT", Setup.topPanel, "TOPLEFT", -50, -200)
            end
        end

        function Setup:Tracker()
            KillFrame(MiniMapTrackingFrame)
            -- 原标准位置改为跟随地名栏，手动布局仍由 Frames 恢复。
            local saved = DFUI_FRAMEPOS.DFUI_TrackBtn
            if type(saved) == "table" and saved.point == "TOPRIGHT"
                and type(saved.ox) == "number" and math.abs(saved.ox + 213.7272) < 0.001
                and type(saved.oy) == "number" and math.abs(saved.oy + 23.5487) < 0.001 then
                DFUI_FRAMEPOS.DFUI_TrackBtn = nil
            end
            tracker:SetPoint("RIGHT", self.topPanel, "LEFT", 1 + trackerInset, -4)
            tracker:SetScript("OnShow", function() self:PositionZoneText() end)
            tracker:SetScript("OnHide", function() self:PositionZoneText() end)
        end

        function Setup:PositionZoneText()
            local inset = tracker:IsShown() and not DFUI_FRAMEPOS.DFUI_TrackBtn and trackerInset or 0
            local x = DFUI:GetTempDB("Map", "zoneTextX") or 4
            local y = DFUI:GetTempDB("Map", "zoneTextY") or -3
            MinimapZoneTextButton:ClearAllPoints()
            MinimapZoneTextButton:SetPoint("LEFT", self.topPanel, "LEFT", x + inset, y)
        end

        function Setup:Durability()
            DurabilityFrame:ClearAllPoints()
            DurabilityFrame:SetPoint("TOPRIGHT", Minimap, "BOTTOMLEFT", 15, 15)
            DurabilityFrame.SetPoint = function() return end
            DurabilityFrame:SetScale(0.7)
        end

        function Setup:Questlog()
            self.questframe = CreateFrame("Frame", "DFUI_questframe", UIParent)
            self.questframe:SetPoint("LEFT", Minimap, -150, -130)
            self.questframe:SetWidth(170)
            self.questframe:SetHeight(5)

            QuestWatchFrame:SetParent(self.questframe)
            QuestWatchFrame:SetAllPoints(self.questframe)
            QuestWatchFrame:SetFrameLevel(1)
            QuestWatchFrame.SetPoint = function() end

            DFUI.questframe = self.questframe
        end

        function Setup:LFT()
            if not LFTMinimapButton then return end
            LFTMinimapButton:Hide()
            LFTMinimapButton:ClearAllPoints()
            LFTMinimapButton:SetParent(Minimap)
            LFTMinimapButton:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", 45, 20)
            if LFT_OnQueueEnter and LFT_OnQueueLeave then
                hooksecurefunc("LFT_OnQueueEnter", function()
                    LFTMinimapButton:Show()
                end)
                hooksecurefunc("LFT_OnQueueLeave", function()
                    LFTMinimapButton:Hide()
                end)
            end
        end

        function Setup:EBC()
            if _G.EBC_Minimap then
                _G.EBC_Minimap:Hide()
                _G.EBC_Minimap.Show = function() end

                self.ebcMinimap = _G.EBC_Minimap
            end
        end

        local PWBInit
        local function TintPWBToggle(r, g, b)
            local button = DFUI.PWBtoggleButton
            if not button then return end
            local normal, highlight = button:GetNormalTexture(), button:GetHighlightTexture()
            if normal then normal:SetVertexColor(r, g, b) end
            if highlight then highlight:SetVertexColor(r, g, b) end
        end

        function Setup:PizzaWorldBuffs()
            if PWBInit then return end
            local currentColorMode = DFUI:GetTempDB("Map", "textColor")
            local updateText
            function PWBInit(color)
                currentColorMode = color and true or false
                if updateText then updateText() end
            end

            local function attach()
                if DFUI.PWBtoggleButton then return true end
                if not PizzaWorldBuffs or not PizzaWorldBuffs.frame
                    or type(PizzaWorldBuffs.frame.updateFrames) ~= "function" then return false end

                local PWB_Panel = _G["DFUI_PWB_Panel"]
                if not PWB_Panel then
                    PWB_Panel = CreateFrame("Frame", "DFUI_PWB_Panel", UIParent)
                    PWB_Panel:SetFrameStrata("MEDIUM")
                    PWB_Panel:SetPoint("TOP", Minimap, "BOTTOM", -0, -45)
                    PWB_Panel:SetWidth(110)
                    PWB_Panel:SetHeight(160)

                    PWB_Panel.bg = PWB_Panel:CreateTexture(nil, "BACKGROUND")
                    PWB_Panel.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
                    PWB_Panel.bg:SetAllPoints()
                    PWB_Panel.bg:SetGradientAlpha("VERTICAL", 0.1, 0.1, 0.1, 0, 0.1, 0.1, 0.1, 0.7)
                end
                DFUI.PWB_Panel = PWB_Panel

                do
                    local CONTROL = {
                        anchor_point = "TOP",
                        anchor_parent = PWB_Panel,
                        anchor_to = "TOP",
                        x_offset = -0,
                        y_offset = -10,

                        font_path = "Fonts\\FRIZQT__.TTF",
                        font_flags = "OUTLINE",
                        font_custom = 13,
                        font_size = 10,

                        frame_width = 200,
                        frame_height = 20,

                        line_spacing = 0,

                        color_prefix = "|cffffcc00",
                        color_suffix = "|cffeeeeee",
                        color_header = "|cffeeeeee"
                    }

                    local function getCustomText()
                        if currentColorMode then
                            return "|cff99ccffAlliance", "|cffff9999Horde"
                        else
                            return "|cffddddddAlliance", "|cffddddddHorde"
                        end
                    end

                    local PWB_txt1 = _G["DFUICustomBuffText"]
                    if not PWB_txt1 then
                        PWB_txt1 = CreateFrame("Frame", "DFUICustomBuffText", PizzaWorldBuffs.frame)
                        PWB_txt1:SetWidth(CONTROL.frame_width)
                        PWB_txt1:SetHeight(CONTROL.frame_height)
                        PWB_txt1.text = PWB_txt1:CreateFontString(nil, "MEDIUM", "GameFontWhite")
                        PWB_txt1.text:SetPoint("BOTTOM", 0, 0)
                    end

                    local PWB_txt2 = _G["DFUICustomBuffText2"]
                    if not PWB_txt2 then
                        PWB_txt2 = CreateFrame("Frame", "DFUICustomBuffText2", PizzaWorldBuffs.frame)
                        PWB_txt2:SetWidth(CONTROL.frame_width)
                        PWB_txt2:SetHeight(CONTROL.frame_height)
                        PWB_txt2.text = PWB_txt2:CreateFontString(nil, "MEDIUM", "GameFontWhite")
                        PWB_txt2.text:SetPoint("BOTTOM", 0, 0)
                    end

                    local PWB_txt3 = _G["DFUICustomBuffText3"]
                    if not PWB_txt3 then
                        PWB_txt3 = CreateFrame("Frame", "DFUICustomBuffText3", PizzaWorldBuffs.frame)
                        PWB_txt3:SetWidth(CONTROL.frame_width)
                        PWB_txt3:SetHeight(CONTROL.frame_height)
                        PWB_txt3.text = PWB_txt3:CreateFontString(nil, "MEDIUM", "GameFontWhite")
                        PWB_txt3.text:SetPoint(CONTROL.anchor_point, 0, 0)
                    end

                    -- 改色只更新已经创建的文字，不重建按钮、不重复注册挂钩。
                    updateText = function()
                        local allianceText, hordeText = getCustomText()
                        PWB_txt1.text:SetText(allianceText)
                        PWB_txt2.text:SetText(hordeText)
                    end
                    updateText()
                    PWB_txt1.text:SetFont(CONTROL.font_path, CONTROL.font_custom, CONTROL.font_flags)
                    PWB_txt2.text:SetFont(CONTROL.font_path, CONTROL.font_custom, CONTROL.font_flags)
                    PWB_txt3.text:SetFont(CONTROL.font_path, CONTROL.font_custom, CONTROL.font_flags)
                    PWB_txt3.text:SetText("") -- hack to give us a free space

                    if not PizzaWorldBuffs.frame._dfui_update_hooked then
                        local originalUpdateFrames = PizzaWorldBuffs.frame.updateFrames
                        PizzaWorldBuffs.frame.updateFrames = function(...)
                            originalUpdateFrames(unpack(arg))
                            if not PizzaWorldBuffs.frames then return end

                            local yOffset = 0
                            local frameCount = 0
                            local headerFound = false

                            PizzaWorldBuffs.frame:SetParent(PWB_Panel)
                            PizzaWorldBuffs.frame:ClearAllPoints()
                            PizzaWorldBuffs.frame:SetPoint("TOP", PWB_Panel, "TOP", 0, 0)

                            for i, frame in ipairs(PizzaWorldBuffs.frames) do
                                if frame.frame and frame.frame.text and frame.frame:IsShown() then
                                    if frame.name == "PizzaWorldBuffsHeader" then
                                        headerFound = true

                                        frame.frame:ClearAllPoints()
                                        frame.frame:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                        yOffset = yOffset - frame.frame.text:GetHeight() - CONTROL.line_spacing

                                        PWB_txt1:ClearAllPoints()
                                        PWB_txt1:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                        PWB_txt1:Show()
                                        yOffset = yOffset - CONTROL.frame_height - CONTROL.line_spacing
                                    else
                                        frameCount = frameCount + 1

                                        if frameCount == 3 then
                                            PWB_txt2:ClearAllPoints()
                                            PWB_txt2:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                            PWB_txt2:Show()
                                            yOffset = yOffset - CONTROL.frame_height - CONTROL.line_spacing
                                        end

                                        if frameCount == 5 then
                                            PWB_txt3:ClearAllPoints()
                                            PWB_txt3:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                            PWB_txt3:Show()
                                            yOffset = yOffset - CONTROL.frame_height - CONTROL.line_spacing
                                        end

                                        frame.frame:ClearAllPoints()
                                        frame.frame:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                        yOffset = yOffset - frame.frame.text:GetHeight() - CONTROL.line_spacing
                                    end

                                    local text = frame.frame.text:GetText()
                                    if text then
                                        frame.frame.text:SetFont(CONTROL.font_path, CONTROL.font_size, CONTROL.font_flags)

                                        text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
                                        text = string.gsub(text, "|r", "")

                                        if frame.name == "PizzaWorldBuffsHeader" then
                                            text = CONTROL.color_header .. text
                                            frame.frame.text:SetText(text)
                                        else
                                            local colonPos = string.find(text, ":")
                                            if colonPos then
                                                local before = string.sub(text, 1, colonPos-1)
                                                local after = string.sub(text, colonPos)
                                                text = CONTROL.color_prefix .. before .. CONTROL.color_suffix .. after
                                                frame.frame.text:SetText(text)
                                            end
                                        end
                                    end
                                end
                            end
                            if not headerFound then
                                PWB_txt1:Hide()
                                PWB_txt2:Hide()
                                PWB_txt3:Hide()
                            end

                            updateText()
                        end
                        PizzaWorldBuffs.frame._dfui_update_hooked = true
                    end

                    if PizzaWorldBuffs.frames then PizzaWorldBuffs.frame:updateFrames() end
                end

                do
                    local toggleButton = CreateFrame("Button", "DFUI_PWBToggle", UIParent)
                    toggleButton:SetWidth(16)
                    toggleButton:SetHeight(16)
                    toggleButton:SetPoint("TOP", Minimap, "BOTTOM", -1, -15)
                    toggleButton:SetNormalTexture(self.texpath.. "dfui_collector_toggle.tga")
                    toggleButton:GetNormalTexture():SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
                    toggleButton:SetHighlightTexture(self.texpath.. "dfui_collector_toggle.tga")
                    toggleButton:GetHighlightTexture():SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)

                    local panelVisible = DFUI:GetTempDB("Map", "pwbVisible")
                    if panelVisible == false then
                        PWB_Panel:Hide()
                    else
                        PWB_Panel:Show()
                    end

                    toggleButton:SetScript("OnClick", function()
                        if PWB_Panel:IsVisible() then
                            UIFrameFadeOut(PWB_Panel, 0.3, 1, 0)
                            PWB_Panel.fadeInfo.finishedFunc = PWB_Panel.Hide
                            PWB_Panel.fadeInfo.finishedArg1 = PWB_Panel
                            DFUI:SetTempDBNoCallback("Map", "pwbVisible", false)
                        else
                            PWB_Panel:SetAlpha(0)
                            PWB_Panel:Show()
                            UIFrameFadeIn(PWB_Panel, 0.3, 0, 1)
                            DFUI:SetTempDBNoCallback("Map", "pwbVisible", true)
                        end
                    end)

                    DFUI.PWBtoggleButton = toggleButton
                    local c = DFUI:GetTempDB("Map", "mapColor")
                    local scale = 1 - (DFUI:GetTempDB("Map", "mapDarkMode") or 0)
                    if c then TintPWBToggle(c[1] * scale, c[2] * scale, c[3] * scale) end
                end
                return true
            end

            -- Map 在 PLAYER_ENTERING_WORLD 才启动，VARIABLES_LOADED 已过。
            -- 只等一次可选插件就绪，不依赖改色回调或下一次重载。
            if not attach() then
                local waiter = CreateFrame("Frame")
                waiter:RegisterEvent("ADDON_LOADED")
                waiter:RegisterEvent("PLAYER_ENTERING_WORLD")
                waiter:SetScript("OnEvent", function()
                    if attach() then
                        waiter:UnregisterAllEvents()
                        waiter:SetScript("OnEvent", nil)
                    end
                end)
            end
        end

        -- init setup
        function Setup:Run()
            Setup:HideBlizzard()
            Setup:Minimap()
            Setup:MapToggle()
            Setup:TopPanel()
            Setup:ZoomButtons()
            Setup:Mail()
            Setup:Buffs()
            Setup:Tracker()
            Setup:Durability()
            Setup:Questlog()
            Setup:LFT()
            Setup:EBC()
            Setup:PizzaWorldBuffs()
            DFUI.MapNavigation:Init()
        end

        Setup:Run()

        -- callbacks
        local callbacks = {}

        local function CalculateTexOffset(size)
            local minSize, maxSize = 140, 350
            local minOffset, maxOffset = 10, 26

            local offset = minOffset + (size - minSize) * (maxOffset - minOffset) / (maxSize - minSize)
            return offset
        end

        callbacks.mapDarkMode = function(value)
            local intensity = DFUI:GetTempDB("Map", "mapDarkMode")
            local mapColor = DFUI:GetTempDB("Map", "mapColor")
            local r, g, b = mapColor[1] * (1 - intensity), mapColor[2] * (1 - intensity), mapColor[3] * (1 - intensity)
            local color = value and {r, g, b} or {1, 1, 1}

            Setup.minimapBorder:SetVertexColor(color[1], color[2], color[3])

            local zoomInNormal = MinimapZoomIn:GetNormalTexture()
            local zoomOutNormal = MinimapZoomOut:GetNormalTexture()
            zoomInNormal:SetVertexColor(color[1], color[2], color[3])
            zoomOutNormal:SetVertexColor(color[1], color[2], color[3])

            local zoomInDisabled = MinimapZoomIn:GetDisabledTexture()
            local zoomOutDisabled = MinimapZoomOut:GetDisabledTexture()
            zoomInDisabled:SetVertexColor(color[1], color[2], color[3])
            zoomOutDisabled:SetVertexColor(color[1], color[2], color[3])

            TintPWBToggle(color[1], color[2], color[3])
        end

        callbacks.mapColor = function(value)
            local intensity = DFUI:GetTempDB("Map", "mapDarkMode")
            local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

            Setup.minimapBorder:SetVertexColor(r, g, b)

            local zoomInNormal = MinimapZoomIn:GetNormalTexture()
            local zoomOutNormal = MinimapZoomOut:GetNormalTexture()
            zoomInNormal:SetVertexColor(r, g, b)
            zoomOutNormal:SetVertexColor(r, g, b)

            local zoomInDisabled = MinimapZoomIn:GetDisabledTexture()
            local zoomOutDisabled = MinimapZoomOut:GetDisabledTexture()
            zoomInDisabled:SetVertexColor(r, g, b)
            zoomOutDisabled:SetVertexColor(r, g, b)

            TintPWBToggle(r, g, b)
        end

        callbacks.mapSize = function(value)
            Minimap:SetHeight(value)
            Minimap:SetWidth(value)

            local offset = CalculateTexOffset(value)

            Setup.minimapBorder:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -offset, offset)
            Setup.minimapBorder:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", offset, -offset)

            Setup.minimapShadow:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -offset, offset)
            Setup.minimapShadow:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", offset, -offset)

            -- 方、圆边框都是 512 方图，顶部金箭头约 88 × 44 像素。
            local pixel = (value + 2 * offset) / 512
            MinimapToggleButton:ClearAllPoints()
            MinimapToggleButton:SetPoint("CENTER", Minimap, "TOP", 0, offset - 22 * pixel)
            MinimapToggleButton:SetWidth(96 * pixel)
            MinimapToggleButton:SetHeight(48 * pixel)
            Setup.expandArrow:SetWidth(96 * pixel)
            Setup.expandArrow:SetHeight(96 * pixel)
        end

        callbacks.mapShadow = function(value)
            if value then
                Setup.minimapShadow:Show()
            else
                Setup.minimapShadow:Hide()
            end
        end

        callbacks.alphaShadow = function(value)
            Setup.minimapShadow:SetAlpha(value)
        end

        callbacks.showZoom = function(value)
            if value then
                MinimapZoomIn:Show()
                MinimapZoomOut:Show()
            else
                MinimapZoomIn:Hide()
                MinimapZoomOut:Hide()
            end
        end

        callbacks.scaleZoom = function(value)
            MinimapZoomIn:SetScale(value)
            MinimapZoomOut:SetScale(value)
        end

        callbacks.alphaZoom = function(value)
            MinimapZoomIn:SetAlpha(value)
            MinimapZoomOut:SetAlpha(value)
        end

        callbacks.mapAlpha = function(value)
            Minimap:SetAlpha(value)
            Setup.topPanel:SetAlpha(value)
        end

        callbacks.showTopPanel = function(value)
            if value then
                Setup.topPanel:Show()
            else
                Setup.topPanel:Hide()
            end
        end

        callbacks.topPanelWidth = function(value)
            Setup.topPanel:SetWidth(value)
        end

        callbacks.topPanelHeight = function(value)
            Setup.topPanel:SetHeight(value)
        end

        callbacks.zoneTextSize = function(value)
            local fontValue = DFUI:GetTempDB("Map", "topPanelFont")
            local fontPath = GetFontPath(fontValue)
            MinimapZoneText:SetFont(fontPath, value, "")
        end

        callbacks.zoneTextY = function() Setup:PositionZoneText() end
        callbacks.zoneTextX = callbacks.zoneTextY

        callbacks.timeSize = function(value)
            local fontValue = DFUI:GetTempDB("Map", "topPanelFont")
            local fontPath = GetFontPath(fontValue)
            Setup.timeText:SetFont(fontPath, value, "")
        end

        callbacks.timeY = function(value)
            Setup.timeText:ClearAllPoints()
            Setup.timeText:SetPoint("RIGHT", Setup.topPanel, "RIGHT", DFUI:GetTempDB("Map", "timeX"), value)
        end

        callbacks.timeX = function(value)
            Setup.timeText:ClearAllPoints()
            Setup.timeText:SetPoint("RIGHT", Setup.topPanel, "RIGHT", value, DFUI:GetTempDB("Map", "timeY"))
        end

        callbacks.mapTime = function(value)
            if value then
                Setup.timeFrame:Show()
                Setup.timeText:Show()
                Setup.updateTimer.tick = 0
                Setup.updateTimer:Show()
            else
                Setup.timeFrame:Hide()
                Setup.timeText:Hide()
                Setup.updateTimer:Hide()
                DFUI.activeScripts['MapTimeScript'] = false
            end
        end

        callbacks.mapSquare = function(value)
            if value then
                Setup.minimapBorder:SetTexture(Setup.texpath.. "map_dragonflight_square2.tga")
                Setup.minimapShadow:SetTexture(Setup.texpath.. "map_dragonflight_square_shadow.tga")
                Minimap:SetMaskTexture("Interface\\BUTTONS\\WHITE8X8")
            else
                Setup.minimapBorder:SetTexture(Setup.texpath.. "uiminimapborder.tga")
                Setup.minimapShadow:SetTexture(Setup.texpath.. "uiminimapshadow.tga")
                Minimap:SetMaskTexture("Textures\\MinimapMask")
            end
        end

        callbacks.zoomX = function(value)
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", value, DFUI:GetTempDB("Map", "zoomY"))
        end

        callbacks.zoomY = function(value)
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", DFUI:GetTempDB("Map", "zoomX"), value)
        end

        callbacks.textColor = function(value)
            PWBInit(value and true or false)
        end

        callbacks.showSunMoon = function(value)
            if value then
                GameTimeFrame:Show()
            else
                GameTimeFrame:Hide()
            end
        end

        callbacks.topPanelFont = function(value)
            local fontPath = GetFontPath(value)
            MinimapZoneText:SetFont(fontPath, DFUI:GetTempDB("Map", "zoneTextSize"), "")
            Setup.timeText:SetFont(fontPath, DFUI:GetTempDB("Map", "timeSize"), "")
        end

        callbacks.timeFormat12h = function(value)
            local localTime = value and string.gsub(date('%I:%M %p'), ' ', '  ') or date('%H:%M')
            Setup.timeText:SetText(localTime)
        end

        -- execute callbacks
        callbacks.trackWaypoint = function() DFUI.MapNavigation:Refresh() end
        DFUI:NewCallbacks("Map", callbacks)

        f:UnregisterEvent("PLAYER_ENTERING_WORLD")
    end)

    -- 追踪按钮由 Frames 统一处理移动和保存，避免普通左键切换时误拖。
    tracker:SetFrameStrata("HIGH")
    tracker:SetWidth(trackerSize)
    tracker:SetHeight(trackerSize)
    tracker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    tracker:Hide()

    -- 沿用动作条的方框与金色高亮，暗底填满图标和金属边之间的缝隙。
    local actionTex = "Interface\\AddOns\\Dragonflight\\media\\tex\\actionbars\\"
    local backing = tracker:CreateTexture(nil, "BACKGROUND")
    backing:SetTexture(0.055, 0.045, 0.03, 1)
    backing:SetPoint("TOPLEFT", tracker, "TOPLEFT", 1, -1)
    backing:SetPoint("BOTTOMRIGHT", tracker, "BOTTOMRIGHT", -1, 1)
    local icon = tracker:CreateTexture(nil, "BORDER")
    icon:SetWidth(22)
    icon:SetHeight(22)
    icon:SetPoint("CENTER", tracker, "CENTER", 0, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = tracker:CreateTexture(nil, "OVERLAY")
    border:SetTexture(actionTex .. "border.blp")
    border:SetAllPoints(tracker)
    local lens = tracker:CreateTexture(nil, "ARTWORK")
    lens:SetTexture("Interface\\WorldMap\\WorldMap-MagnifyingGlass")
    lens:SetWidth(trackerSize)
    lens:SetHeight(trackerSize)
    lens:SetPoint("CENTER", icon, "CENTER", 1, -1)
    local highlight = tracker:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture(actionTex .. "uiactionbariconframehighlight.tga")
    highlight:SetAllPoints(tracker)
    highlight:SetBlendMode("ADD")
    highlight:SetAlpha(0.6)

    local menu = CreateFrame("Frame", "DFUI_TrackBtnMenu", UIParent, "UIDropDownMenuTemplate")
    local spells, byIcon = {}, {}
    local function IconKey(texture)
        if not texture then return nil end
        local key = string.gsub(string.lower(texture), "^.*[\\/]", "")
        return (string.gsub(key, "%.blp$", ""))
    end

    local function ScanTrackingSpells()
        spells, byIcon = {}, {}
        local seen = {}
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, count = GetSpellTabInfo(tab)
            for index = offset + 1, offset + count do
                local name = GetSpellName(index, "spell")
                local def = trackingByName[name]
                if def then
                    local texture = GetSpellTexture(index, "spell")
                    local key = IconKey(texture)
                    if key then
                        if not seen[def] then
                            seen[def] = {name=name, texture=texture, def=def}
                            table.insert(spells, seen[def])
                        end
                        byIcon[key] = seen[def]
                    end
                end
            end
        end
        table.sort(spells, function(a,b) return a.def.order < b.def.order end)
        -- 草药学的两个等级可能使用不同的追踪图标。
        local herbs = seen[trackingByName["Find Herbs"]]
        if herbs then
            byIcon.inv_misc_flower_02, byIcon.inv_misc_herb_03 = herbs, herbs
        end
    end

    -- 物品、任务的追踪没有可施放的技能书条目。保留实际图标，不加入循环。
    local effectNames = {
        racial_dwarf_findtreasure="财宝追踪", spell_nature_moonglow="侦测精灵宝石",
        spell_nature_astralrecal="侦测加兹瑞迪安饰物", ability_ambush="人型生物追踪",
        inv_misc_head_undead_01="侦测亡灵", spell_shadow_summoninfernal="侦测恶魔",
    }
    local function CurrentTracking()
        local texture = GetTrackingTexture()
        local key = IconKey(texture)
        if key and key ~= "" then return byIcon[key], texture, effectNames[key] or "临时追踪" end
    end

    local function CycleLabel(value)
        return DFUI.gui.Settings:DisplayValue("Map","trackCycle",value) or value
    end

    local function CycleMode()
        return DFUI:GetTempDB("Map", "trackCycle") or cycleModes[1]
    end

    local function NextTracking(active)
        local mode = CycleMode()
        local first, after
        for _, spell in ipairs(spells) do
            local def = spell.def
            if mode == cycleModes[1] or (mode == cycleModes[2] and def.group == gather)
                or (mode == cycleModes[3] and def.group == classTrack)
                or (mode == cycleModes[4] and DFUI:GetTempDB("Map", def.option)) then
                if after then return spell end
                first = first or spell
                after = spell == active
            end
        end
        return first
    end

    local function ShowTrackingTip()
        local active, texture, effect = CurrentTracking()
        local name = active and active.name or effect
        GameTooltip:SetOwner(tracker, "ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText(name and ("正在追踪 · " .. name) or "未开启追踪")
        local nextSpell = NextTracking(active)
        if nextSpell and nextSpell ~= active then
            GameTooltip:AddLine("左键切换至 " .. nextSpell.name, 1, 1, 1)
        elseif nextSpell then
            GameTooltip:AddLine("左键取消追踪", 1, 1, 1)
        elseif table.getn(spells) > 0 then
            GameTooltip:AddLine("当前循环为空，左键打开菜单", 1, 1, 1)
        end
        if table.getn(spells) > 0 then
            GameTooltip:AddLine("右键选择追踪 · " .. CycleLabel(CycleMode()), 1, 1, 1)
        end
        if texture then GameTooltip:AddLine("Shift + 左键取消追踪", 1, 1, 1) end
        if tracker._dfMovableInit then
            GameTooltip:AddLine("Ctrl + Alt + Shift 拖动位置", 0.8, 0.75, 0.6)
        end
        GameTooltip:Show()
    end

    local displayed
    local function RefreshTracking(rescan)
        local active, texture = CurrentTracking()
        if table.getn(spells) == 0 and not texture then
            if GameTooltip:IsOwned(tracker) then GameTooltip:Hide() end
            tracker:Hide()
            return
        end
        local image = active and active.texture or texture or "Interface\\Buttons\\WHITE8X8"
        if image ~= displayed or rescan then
            displayed = image
            icon:SetTexture(image)
            if texture then
                icon:SetVertexColor(1, 1, 1)
                border:SetVertexColor(1, 0.86, 0.6)
                lens:Hide()
            else
                icon:SetVertexColor(0.09, 0.075, 0.055)
                border:SetVertexColor(0.79, 0.73, 0.62)
                lens:Show()
            end
            if GameTooltip:IsOwned(tracker) then ShowTrackingTip() end
        end
        if not tracker:IsShown() then tracker:Show() end
    end

    local function SelectTracking(name)
        if name then CastSpellByName(name) else CancelTrackingBuff() end
        RefreshTracking()
    end

    local function SetCycle(mode)
        DFUI.gui.Settings:Shortcut("Map", "trackCycle", mode)
        CloseDropDownMenus()
    end

    local function ToggleCustom(option)
        DFUI:SetTempDB("Map", option, not DFUI:GetTempDB("Map", option))
    end

    local function BuildTrackingMenu(level)
        local mode = CycleMode()
        if level == 2 and UIDROPDOWNMENU_MENU_VALUE == "cycle" then
            for _, value in ipairs(cycleModes) do
                UIDropDownMenu_AddButton({text=CycleLabel(value), checked=value==mode, arg1=value, func=SetCycle}, 2)
            end
            return
        end

        local active, texture, effect = CurrentTracking()
        local custom = level == 2 and UIDROPDOWNMENU_MENU_VALUE == "custom"
        if not custom and texture and not active then
            UIDropDownMenu_AddButton({text="正在追踪 · "..effect, isTitle=1, notCheckable=1})
        end
        local group
        for _, spell in ipairs(spells) do
            if group ~= spell.def.group then
                group = spell.def.group
                UIDropDownMenu_AddButton({text=group, isTitle=1, notCheckable=1}, level)
            end
            local row = {text=spell.name, icon=spell.texture, tCoordLeft=0.08, tCoordRight=0.92,
                tCoordTop=0.08, tCoordBottom=0.92}
            if custom then
                row.arg1, row.func, row.keepShownOnClick = spell.def.option, ToggleCustom, 1
                row.checked = DFUI:GetTempDB("Map", spell.def.option)
            else
                row.arg1, row.func = spell.name, SelectTracking
                row.checked = spell == active
                if row.checked then row.text = "|cffffd36a"..spell.name.."|r" end
            end
            UIDropDownMenu_AddButton(row, level)
        end
        if custom then return end
        if table.getn(spells) > 0 then
            UIDropDownMenu_AddButton({text="左键循环 · "..CycleLabel(mode), value="cycle", hasArrow=1, notCheckable=1})
            if mode == cycleModes[4] then
                UIDropDownMenu_AddButton({text="编辑自定义列表", value="custom", hasArrow=1, notCheckable=1})
            end
        end
        UIDropDownMenu_AddButton({
            text="取消追踪", notCheckable=1, disabled=not texture, func=SelectTracking,
        })
    end

    local function OpenTrackingMenu()
        if table.getn(spells) == 0 and not GetTrackingTexture() then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00没有可用的追踪技能。|r")
            return
        end
        GameTooltip:Hide()
        if not menu.initialize then UIDropDownMenu_Initialize(menu, BuildTrackingMenu, "MENU") end
        ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
    end

    tracker:SetScript("OnClick", function()
        if arg1 == "RightButton" then
            OpenTrackingMenu()
        elseif arg1 == "LeftButton" then
            local active, texture = CurrentTracking()
            if IsShiftKeyDown() then
                if not IsControlKeyDown() and not IsAltKeyDown() and texture then SelectTracking(nil) end
                return
            end
            local nextSpell = NextTracking(active)
            if not nextSpell then
                OpenTrackingMenu()
            elseif nextSpell == active then
                SelectTracking(nil)
            else
                SelectTracking(nextSpell.name)
            end
        end
    end)
    tracker:SetScript("OnEnter", ShowTrackingTip)
    tracker:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tracker:RegisterEvent("PLAYER_ENTERING_WORLD")
    tracker:RegisterEvent("SPELLS_CHANGED")
    tracker:RegisterEvent("LEARNED_SPELL_IN_TAB")
    tracker:RegisterEvent("PLAYER_AURAS_CHANGED")
    tracker:RegisterEvent("MINIMAP_UPDATE_TRACKING")
    tracker:SetScript("OnEvent", function()
        local rescan = event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB"
        if rescan then ScanTrackingSpells() end
        RefreshTracking(rescan)
    end)
    _G.SLASH_DFUITRACK1 = "/track"
    SlashCmdList["DFUITRACK"] = OpenTrackingMenu
end)
