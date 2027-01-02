-- worldmap.lua — 世界地图(WorldMapFrame) DF 化重构
-- 目标：金属外框做大 + CreateRetailInset 凹陷承载地图 + 顶部「世界›大陆›区域」面包屑；范围仅地图本体
-- 策略：overlay 叠加（绝不 reparent WorldMapButton / 绝不 KillFrame WorldMapFrame），
--       登录后按窗口、外框、交互的顺序初始化。
--       配方仿 spellbook.lua / talents.lua：金属框(CreatePaperDollFrame 金属+岩石) 比地图大一圈，
--       凹陷区(CreateRetailInset)框住地图、地图嵌凹陷里，凹陷外顶部栏放面包屑。
-- 历史：2026-04-17 首次失败回退 + 本轮前 4 版"边框贴地图"皆不对，详见 docs/worldmap-panel-design.md。

-- setfenv 守卫：core 未加载时给可读警告而非沉默崩溃（仿 tradeskill.lua）
if not (DFUI and DFUI.GetEnv) then
    DEFAULT_CHAT_FRAME:AddMessage("|cffff4040[DFUI-worldmap]|r DFUI core not loaded, abort worldmap module")
    return
end
setfenv(1, DFUI:GetEnv())
local P=DFUI.MapQuestCompat

local S = DFUI.MapStyle
local TEX = DFUI:GetInfoOrCons("tex")

-- FrameXML sets areaName every frame. Leave it intact for POIs and map addons.
local lastName,lastLevel,lastText
-- Map-only ranges, never used for the independent zone danger alarm.
local more={}
-- OCTO WorldMapArea (patch-4) -> AreaTable (patch-5). Additional ranges are
-- estimates and do not affect danger warnings.
local function range(en,cn,lo,hi,...)
    local r={min=lo,max=hi,estimate=en~="Moonglade"}
    more[en],more[cn]=r,r
    for _,name in ipairs(arg) do more[name]=r end
end
range("Moonglade","月光林地",1,60,"Лунная Поляна","Claro de la Luna",
    "달의 숲","Reflet-de-Lune (Moonglade)","Mondlichtung")
range("Thalassian Highlands","萨拉斯高地",1,10,"Thalassisches Hochland","Талассийские Высоты","Tierras Altas Thalassianas","Terras Altas Thalassianas",
    "탈라시안 고원","Hautes-terres thalassiennes","薩拉斯高地")
range("Gilneas","吉尔尼斯",39,46,"Гилнеас",
    "길니아스","Gilnéas","吉爾尼斯")
range("Scarlet Enclave","血色领地",55,60,"Scharlachrote Enklave","Анклав Алого Ордена","Enclave Escarlata","Enclave Scarlet",
    "붉은십자군 초소","Enclave Écarlate","血色領地")
range("Blackstone Island","黑石岛",1,10,"Schwarzstein Insel","Остров Черного Камня","Isla Piedra Negra","Ilha Negrito",
    "검은돌 섬","Ile de Pierre-Noire","黑石島")
range("Gillijim's Isle","吉利吉姆之岛",48,53,"Gillijims Insel","Остров Гиллиджима","Isla de Gillijim","Ilha de Gillijim",
    "길리짐의 섬","Ile de Gillijim","吉利吉姆之島")
range("Lapidis Isle","拉匹迪斯之岛",48,53,"Insel des Doktor Lapidis","Остров Доктора Лапидиса","Isla Lapidis",
    "라피디스 섬","Ile de Lapidis","拉匹迪斯之島")
range("Tel'Abim","泰拉比姆",54,60,"Тель'Абим",
    "텔아빔")
range("Hyjal","海加尔山",58,60,"Хиджал",
    "하이잘 산","海加爾山")
range("Northwind","北风领",28,34,
    "북새바람","Norsevent","Nordwind","Северный Ветер","Viento del Norte","北風領","Northwind ")
range("Balor","巴洛",29,34,
    "발로르","Балор","巴洛爾","巴洛尔")
range("Grim Reaches","冷酷海岸",33,38,
    "음산한 산마루","Confins sinistres","Düstere Weiten","Мрачные Пределы","Alcances Sombríos","格里姆旷野")
-- Icepoint local chain 40321–40325; Moonwhisper uses the 1.18.1 quest range.
range("Icepoint Rock","冰点岩",45,48,
    "얼음곶 바위","Rocher de la Pointe-Glacée","Eisgipfel-Felsen","Ледяная Скала","Roca Punto de Hielo","冰點岩")
range("Moonwhisper Coast","月语海岸",52,58,
    "문위스퍼 해안","Côte Murmure-lunaire","Mondflüsterküste","Побережье Лунного Шепота","Costa Susurrolunar","月語海岸")
function DFUI.ShowZoneLevels()
    local map,label=WorldMapFrame,WorldMapFrameAreaLabel
    if not map or not label then return end
    local enabled=DFUI.tempDB.WorldMap.zoneLevels
    if not enabled and not lastText then return end
    local name,text=map.areaName,label:GetText()
    if not enabled or map.poiHighlight or GetCurrentMapZone()~=0 or (GetCurrentMapContinent() or 0)<=0 then
        if lastText and text==lastText then label:SetText(lastName) end
        lastName,lastText=nil,nil
        return
    end
    local range=more[name] or DFUI.ZoneLevels and DFUI.ZoneLevels[name]
    if not range or text~=name and (not lastText or text~=lastText) then return end
    local level=UnitLevel("player") or 0
    if name~=lastName or level~=lastLevel then
        local color=level<=0 and "ffffff" or level<range.min and "ff6659"
            or level>range.max and "aaaaaa" or "79e699"
        lastName,lastLevel=name,level
        lastText=name.."  |cff"..color..(range.estimate and "~" or "")..range.min.."–"..range.max.."|r"
    end
    if text~=lastText then label:SetText(lastText) end
    local width=label:GetWidth()
    if width and width>0 and label:GetStringWidth()>width then label:SetText(name) end
end

DFUI:NewDefaults("WorldMap", {
    enabled = {true},
})

DFUI:NewMod("WorldMap", 6, function()
    if DFUI.Rares then DFUI.Rares:Start() end
    -- 隐藏暴雪地图 chrome + 冗余导航控件（面包屑已替代）：
    --  · 12 块框架背景纸(WorldMapFrameTexture, UI-WorldMap-*) + 8 块最小化边框：地形底图在
    --    WorldMapDetailFrame 子框、不在这 20 个里，隐藏它们不动地形（阶段0 实证）。SetAlpha(0) 防 Show 恢复。
    --  · 大陆/地区下拉框：SetAlpha(0)+EnableMouse(false) 隐藏但保 API（pfQuest 可能依赖其存在）。
    --  · 缩小/放大镜按钮：Hide。
    local function hideChrome()
        -- 原生放大会再次 Show 全屏黑底。所有比例下都保持透明，保留金属框内的岩石底。
        if BlackoutWorld then BlackoutWorld:SetAlpha(0) end
        for i = 1, 12 do
            local t = getglobal("WorldMapFrameTexture" .. i)
            if t then t:SetAlpha(0) end
        end
        for i = 1, 8 do
            local t = getglobal("WorldMapFrameMinimizedTexture" .. i)
            if t then t:SetAlpha(0) end
        end
        local dd = { "WorldMapContinentDropDown", "WorldMapZoneDropDown" }
        for j = 1, table.getn(dd) do
            local d = getglobal(dd[j])
            if d then d:SetAlpha(0); d:EnableMouse(false) end
        end
        -- 原生关闭/缩小/放大按钮：SetAlpha(0)+禁鼠标（DF 红钮替代，Click 转发保活），不 Hide 防其他插件 Show 恢复
        local nb = { "WorldMapFrameCloseButton", "WorldMapFrameMinimizeButton", "WorldMapFrameMaximizeButton" }
        for j = 1, table.getn(nb) do
            local b = getglobal(nb[j])
            if b then b:SetAlpha(0); b:EnableMouse(false) end
        end
        local bt = { "WorldMapZoomOutButton", "WorldMapMagnifyingGlassButton" }
        for j = 1, table.getn(bt) do
            local b = getglobal(bt[j])
            if b then b:Hide() end
        end
    end

    -- 探索点和任务点共用底色与层级，只有任务点联动任务日志。
    local function styleMapPins(frame)
        local tip = WorldMapTooltip
        if not tip then return end
        local shade = tip:CreateTexture(nil, "BACKGROUND")
        shade:SetTexture(.035, .029, .022, 1)
        shade:SetPoint("TOPLEFT", tip, "TOPLEFT", 5, -5)
        shade:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", -5, 5)
        shade:Hide()

        local pin, questPin, priorStrata, priorLevel, areaAlpha
        local function exploration(owner)
            if not owner then return false end
            if owner==frame.exploreOwner then return true end
            -- ShaguTweaks-extras 接管探索时，只匹配详情层的探索放大镜。
            return type(owner.tex)=="table" and owner.tex.GetTexture and owner.GetParent
                and owner:GetParent()==WorldMapDetailFrame and DFUI.Tweaks:MapRevealControl()
                and owner.tex:GetTexture()=="Interface\\WorldMap\\WorldMap-MagnifyingGlass"
        end
        local area = WorldMapFrameAreaFrame
        local function raise()
            if not pin then return end
            if tip:GetFrameStrata() ~= "TOOLTIP" then tip:SetFrameStrata("TOOLTIP") end
            local level = math.max(pin:GetFrameLevel(), WorldMapButton:GetFrameLevel(),
                WorldMapDetailFrame and WorldMapDetailFrame:GetFrameLevel() or 0,
                area and area:GetFrameLevel() or 0)
            if tip:GetFrameLevel() <= level then tip:SetFrameLevel(math.min(255, level+1)) end
        end
        local function release()
            if not pin then return end
            pin = nil
            shade:Hide()
            if area and areaAlpha then area:SetAlpha(areaAlpha) end
            if priorStrata and tip:GetFrameStrata() ~= priorStrata then tip:SetFrameStrata(priorStrata) end
            if tip:GetFrameLevel() ~= priorLevel then tip:SetFrameLevel(priorLevel) end
            if questPin and frame.journal then frame.journal:PinHover(nil) end
            questPin = nil
        end
        DFUI.Tweaks:After(tip, "SetOwner", function(_, owner)
            local quest = P.TooltipOwner(owner)
            if not quest and not exploration(owner) then
                release()
                return
            end
            if not pin then
                priorStrata, priorLevel = tip:GetFrameStrata(), tip:GetFrameLevel()
                -- 原生 OnUpdate 每帧重写地名。只隐藏绘制，保留实时地名和区域说明。
                if area then areaAlpha=area:GetAlpha() area:SetAlpha(0) end
            end
            pin = owner
            raise()
            shade:Show()
            if frame.journal and (quest or questPin) then frame.journal:PinHover(quest and owner or nil) end
            questPin = quest
        end)
        HookScript(tip, "OnShow", raise)
        HookScript(tip, "OnHide", release)
        HookScript(WorldMapFrame, "OnHide", release)
    end

    local function ApplyWorldMapSkin()
        -- 兼容门：存在第三方完整地图替换插件时让路
        if Cartographer or METAMAP_TITLE then return end
        if not WorldMapFrame or not WorldMapButton then return end
        if WorldMapFrame._dfWorldMapSkinned then return end  -- 幂等守卫
        WorldMapFrame._dfWorldMapSkinned = true
        local window=DFUI.Tweaks:MapWindow()
        HookScript(WorldMapButton,"OnUpdate",function()
            DFUI.ShowZoneLevels()
            if DFUI.Motion then DFUI.Motion.zone(WorldMapFrame,WorldMapFrameAreaLabel) end
        end)

        -- 1) 隐藏暴雪 chrome + 冗余导航控件
        hideChrome()

        -- 几何参数（按实测微调）
        local insetSize = DFUI.Tweaks.mapInsets
        local SIDE, BOTM, TOPH = insetSize.side, insetSize.bottom, insetSize.top
        local baseLevel = WorldMapFrame:GetFrameLevel()  -- 金属框/凹陷取此 level（低于地图子框，地图盖在其上）

        -- 2) 金属外框：CreatePaperDollFrame(2) 金属边 + 岩石底，做大一圈不贴地图。
        --    frame level 低于地图 → 金属边只在地图外侧露、岩石底只在凹陷外(顶部栏+四周)露，不盖地形。
        local frame = DFUI.CreatePaperDollFrame("DFUI_WorldMapBg", WorldMapFrame, 100, 100, 2)
        S.Frame(frame)
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", WorldMapButton, "TOPLEFT", -SIDE, TOPH)
        frame:SetPoint("BOTTOMRIGHT", WorldMapButton, "BOTTOMRIGHT", SIDE, -BOTM)
        frame:SetFrameLevel(baseLevel)
        frame:EnableMouse(false)
        -- 保留 frame.Bg 岩石（用户要"金属+岩石"）

        -- 3) 凹陷承载区：CreateRetailInset 框住地图，凹槽边框内沿贴地图边缘（地图填满凹槽，无外露缝）。
        --    inset level 低于地图 → 地图盖凹陷底、凹陷四边描线在地图边缘外圈露 = "地图嵌凹陷"。
        local inset = DFUI.CreateRetailInset(frame, {
            name = "DFUI_WorldMapInset",
            bg = "interface\\UI-Background-Rock.blp",
        })
        inset:ClearAllPoints()
        -- 外沿 = 地图边 + inset 边框厚度（左右 2 / 上下 3），令描线内沿正好贴地图边缘、地图填满凹槽
        inset:SetPoint("TOPLEFT", WorldMapButton, "TOPLEFT", -2, 3)
        inset:SetPoint("BOTTOMRIGHT", WorldMapButton, "BOTTOMRIGHT", 2, -3)
        inset:SetFrameLevel(baseLevel)
        S.Inset(inset)
        inset:Show()  -- CreateRetailInset 默认 Hide（未传 followFrame），必须手动显示
        if inset.bg then inset.bg:SetVertexColor(0.35, 0.32, 0.28) end  -- 暗岩石凹槽

        -- 3.5) DF 红关闭按钮（替代已隐藏的原生 WorldMapFrameCloseButton），贴金属框右上角
        local closeBtn = DFUI.CreateRedButton(frame, "close", function()
            if window then WorldMapFrame:Hide() else HideUIPanel(WorldMapFrame) end
        end)
        S.RedButton(closeBtn)
        closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -1)
        closeBtn:SetWidth(20)
        closeBtn:SetHeight(20)
        closeBtn:SetFrameLevel(frame:GetFrameLevel() + 7)  -- 抬过金属边/地图，确保可点

        -- 3.5b) DF 缩小/放大切换按钮（替代 Turtle 原生 Minimize/Maximize，Click 转发保活原逻辑）
        local minBtn = DFUI.CreateRedButton(frame, "minimize", function()
            DFUI.tools.LeavePanelTip()
            if WorldMapFrameMaximizeButton and WorldMapFrameMaximizeButton:IsShown() then
                WorldMapFrameMaximizeButton:Click()
            elseif WorldMapFrameMinimizeButton then
                WorldMapFrameMinimizeButton:Click()
            end
        end)
        S.RedButton(minBtn)
        minBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
        minBtn:SetWidth(20)
        minBtn:SetHeight(20)
        minBtn:SetFrameLevel(frame:GetFrameLevel() + 7)
        minBtn:SetScript("OnEnter", function()
            DFUI.tools.ShowPanelTip(minBtn, "ANCHOR_LEFT", minBtn.currentType=="maximize" and DFUI.L("放大地图") or DFUI.L("缩小地图"))
        end)
        minBtn:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
        minBtn:SetScript("OnHide", DFUI.tools.LeavePanelTip)
        local function refreshMinBtn()
            if not WorldMapFrameMaximizeButton and not WorldMapFrameMinimizeButton then
                minBtn:Hide()
                return
            end
            local mode = WorldMapFrameMaximizeButton and WorldMapFrameMaximizeButton:IsShown() and "maximize" or "minimize"
            if minBtn.currentType ~= mode then minBtn:SwitchType(mode) end
            minBtn:Show()
        end
        refreshMinBtn()

        -- 3.6) 第三方控件整合（带 nil 守卫 + 一次性搬移标记，插件缺席不报错；
        --      创建时序不定，挂 WORLD_MAP_UPDATE 反复尝试直到搬到为止）
        local function restyleTexts()
            -- pfQuest 任务过滤下拉：搬出地图、贴顶部岩石条最右（面包屑同行），DF 暗色背景换肤（幂等）
            local drop=P.Dropdown()
            if drop and DFUI.SkinDropDown then DFUI.SkinDropDown(drop) end
            if WorldMapFrameAreaLabel then
                WorldMapFrameAreaLabel:SetFont(DFUI.Typography.face, 32, "OUTLINE")
            end
        end
        restyleTexts()

        -- 原生放大/缩小会在重新显示前改写标题锚点。
        local titleLayout={centerY=11.5,size=S.sizes.windowTitle}
        DFUI.StylePanelTitle(frame, WorldMapFrameTitle, nil, titleLayout)

        -- 顶栏、底栏和定位操作由 MapTools 共用同一套尺寸。
        local cf = CreateFrame("Frame")
        local lastContinent, lastZone = GetCurrentMapContinent(), GetCurrentMapZone()
        cf:RegisterEvent("WORLD_MAP_UPDATE")
        cf:SetScript("OnEvent", function()
            local cid, mid = GetCurrentMapContinent(), GetCurrentMapZone()
            -- pfQuest 7.0.1 只比较区域序号。跨大陆同序号时由它重建图钉和路线。
            local missed = cid and cid > 0 and lastContinent and lastContinent > 0
                and cid ~= lastContinent and mid and mid > 0 and mid == lastZone
            lastContinent, lastZone = cid, mid
            if WorldMapFrame:IsShown() then
                -- 普通地图刷新不重设整套边框、字号和按钮贴图。切换尺寸由 OnShow 处理。
                if BlackoutWorld then BlackoutWorld:SetAlpha(0) end
                local drop=P.Dropdown()
                if drop and not drop._dfMapSkin and DFUI.SkinDropDown then
                    DFUI.SkinDropDown(drop)
                end
            end
            if missed then P.Refresh() end
        end)

        -- 5) OnShow 兜底重压 chrome（vanilla 重开可能把背景纸/下拉框 Show 回来）
        local old = WorldMapFrame:GetScript("OnShow")
        WorldMapFrame:SetScript("OnShow", function()
            if old then old() end
            restyleTexts()
            refreshMinBtn()
            hideChrome()
            DFUI.StylePanelTitle(frame, WorldMapFrameTitle, nil, titleLayout)
        end)

        DFUI.Tweaks:MapLayers(frame,window)
        DFUI.Tweaks:MapTools(frame)
        styleMapPins(frame)
    end
    DFUI.Tweaks:Login(ApplyWorldMapSkin)
end)
