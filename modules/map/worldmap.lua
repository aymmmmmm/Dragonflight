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

local TEX = DFUI:GetInfoOrCons("tex")

DFUI:NewDefaults("WorldMap", {
    enabled = {true},
})

DFUI:NewMod("WorldMap", 6, function()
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

    -- pfQuest 的大地图节点共用原生 WorldMapTooltip。只补底色，不改共用边框或文字。
    local function styleQuestPins()
        local tip = WorldMapTooltip
        if not tip or not pfMap or not pfMap.NodeEnter then return end
        local shade = tip:CreateTexture(nil, "BACKGROUND")
        shade:SetTexture(.035, .029, .022, .96)
        -- GameTooltipTemplate 的边框内缩 5，与提示框自动调整的大小同步。
        shade:SetPoint("TOPLEFT", tip, "TOPLEFT", 5, -5)
        shade:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", -5, 5)
        shade:Hide()
        DFUI.Tweaks:After(tip, "SetOwner", function(_, owner)
            if owner and owner:GetParent() == WorldMapButton and owner:GetScript("OnEnter") == pfMap.NodeEnter then
                shade:Show()
            else
                shade:Hide()
            end
        end)
        HookScript(tip, "OnHide", function() shade:Hide() end)
    end

    local function ApplyWorldMapSkin()
        -- 兼容门：存在第三方完整地图替换插件时让路
        if Cartographer or METAMAP_TITLE then return end
        if not WorldMapFrame or not WorldMapButton then return end
        if WorldMapFrame._dfWorldMapSkinned then return end  -- 幂等守卫
        WorldMapFrame._dfWorldMapSkinned = true
        local window=DFUI.Tweaks:MapWindow()

        -- 1) 隐藏暴雪 chrome + 冗余导航控件
        hideChrome()
        styleQuestPins()

        -- 几何参数（按实测微调）
        local SIDE, BOTM, TOPH = 22, 22, 54   -- 金属框相对地图的 左右/底/顶 外扩（顶部多留给面包屑栏）
        local baseLevel = WorldMapFrame:GetFrameLevel()  -- 金属框/凹陷取此 level（低于地图子框，地图盖在其上）

        -- 2) 金属外框：CreatePaperDollFrame(2) 金属边 + 岩石底，做大一圈不贴地图。
        --    frame level 低于地图 → 金属边只在地图外侧露、岩石底只在凹陷外(顶部栏+四周)露，不盖地形。
        local frame = DFUI.CreatePaperDollFrame("DFUI_WorldMapBg", WorldMapFrame, 100, 100, 2)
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
        inset:Show()  -- CreateRetailInset 默认 Hide（未传 followFrame），必须手动显示
        if inset.bg then inset.bg:SetVertexColor(0.35, 0.32, 0.28) end  -- 暗岩石凹槽

        -- 3.5) DF 红关闭按钮（替代已隐藏的原生 WorldMapFrameCloseButton），贴金属框右上角
        local closeBtn = DFUI.CreateRedButton(frame, "close", function()
            if window then WorldMapFrame:Hide() else HideUIPanel(WorldMapFrame) end
        end)
        closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -1)
        closeBtn:SetWidth(20)
        closeBtn:SetHeight(20)
        closeBtn:SetFrameLevel(frame:GetFrameLevel() + 7)  -- 抬过金属边/地图，确保可点

        -- 3.5b) DF 缩小/放大切换按钮（替代 Turtle 原生 Minimize/Maximize，Click 转发保活原逻辑）
        local minBtn = DFUI.CreateRedButton(frame, "minimize", function()
            if WorldMapFrameMaximizeButton and WorldMapFrameMaximizeButton:IsShown() then
                WorldMapFrameMaximizeButton:Click()
            elseif WorldMapFrameMinimizeButton then
                WorldMapFrameMinimizeButton:Click()
            end
        end)
        minBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
        minBtn:SetWidth(20)
        minBtn:SetHeight(20)
        minBtn:SetFrameLevel(frame:GetFrameLevel() + 7)
        minBtn:SetScript("OnEnter", nil)  -- CreateRedButton 默认 tooltip 写死 "Close"，此钮不适用
        minBtn:SetScript("OnLeave", nil)
        -- 图标随当前模式切换（最大化时显示"缩小"，最小化时显示"放大"）
        local function refreshMinBtn()
            if WorldMapFrameMaximizeButton and WorldMapFrameMaximizeButton:IsShown() then
                minBtn:SwitchType("maximize")
            else
                minBtn:SwitchType("minimize")
            end
        end
        refreshMinBtn()

        -- 3.6) 第三方控件整合（带 nil 守卫 + 一次性搬移标记，插件缺席不报错；
        --      创建时序不定，挂 WORLD_MAP_UPDATE 反复尝试直到搬到为止）
        local function restyleTexts()
            -- pfQuest 任务过滤下拉：搬出地图、贴顶部岩石条最右（面包屑同行），DF 暗色背景换肤（幂等）
            -- x+14 收掉下拉模板自带 ~16px 透明边距；y+32 让 32px 高的下拉视觉居中对齐面包屑行（待实测微调）
            if pfQuestMapDropdown and DFUI.SkinDropDown then
                DFUI.SkinDropDown(pfQuestMapDropdown)
                if not pfQuestMapDropdown._dfMoved then
                    pfQuestMapDropdown._dfMoved = true
                    pfQuestMapDropdown:ClearAllPoints()
                    pfQuestMapDropdown:SetPoint("TOPRIGHT", WorldMapButton, "TOPRIGHT", 14, 32)
                end
            end
            if WorldMapFrameAreaLabel then
                WorldMapFrameAreaLabel:SetFont("Fonts\\FRIZQT__.TTF", 32, "OUTLINE")
            end
        end
        restyleTexts()

        -- 原生放大/缩小会在重新显示前改写标题锚点。
        DFUI.StylePanelTitle(frame, WorldMapFrameTitle)

        -- 4) 顶部面包屑导航（凹陷区上方的金属横梁/岩石条里，不盖地图）
        local CRUMB_PAD = 12
        local crumbBar = CreateFrame("Frame", "DFUI_WorldMapCrumb", frame)
        crumbBar:SetFrameLevel(frame:GetFrameLevel() + 6)  -- 抬到金属边之上
        crumbBar:SetHeight(22)
        crumbBar:SetWidth(560)
        crumbBar:EnableMouse(false)
        crumbBar:SetPoint("TOPLEFT", frame, "TOPLEFT", SIDE + 6, -26)  -- 横梁下方；位置待实测微调

        local crumbBtns, crumbSeps = {}, {}
        local function getBtn(i)
            if not crumbBtns[i] then
                crumbBtns[i] = DFUI.CreateActionButton(crumbBar, 60, "", function(self)
                    if self.dfClick then self.dfClick() end
                end, 20)
            end
            return crumbBtns[i]
        end
        local function getSep(i)
            if not crumbSeps[i] then
                local s = crumbBar:CreateFontString(nil, "OVERLAY")
                s:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
                s:SetTextColor(1.0, 0.82, 0.0)
                s:SetText("›")
                crumbSeps[i] = s
            end
            return crumbSeps[i]
        end

        local function refreshCrumb(cid, mid)
            for i = 1, table.getn(crumbBtns) do crumbBtns[i]:Hide() end
            for i = 1, table.getn(crumbSeps) do crumbSeps[i]:Hide() end

            local conts = { GetMapContinents() }

            -- 构建层级路径节点 {label, click, cur(=当前级)}
            local nodes = {}
            table.insert(nodes, { label = "世界", cur = (not cid or cid <= 0),
                click = function() SetMapZoom(0) end })
            if cid and cid > 0 then
                table.insert(nodes, { label = conts[cid] or "大陆", cur = (not mid or mid <= 0),
                    click = function() SetMapZoom(cid) end })
            end
            if cid and cid > 0 and mid and mid > 0 then
                local zones = { GetMapZones(cid) }
                table.insert(nodes, { label = zones[mid] or "区域", cur = true, click = nil })
            end

            -- 从左到右排布
            local prev = nil
            for i = 1, table.getn(nodes) do
                local n = nodes[i]
                local b = getBtn(i)
                b.label:SetText(n.label)
                local w = (DFUI.MeasureWidth and DFUI.MeasureWidth(n.label)) or (string.len(n.label) * 8)
                b:SetWidth(w + CRUMB_PAD * 2)
                b.dfClick = n.click
                b:SetEnabledDF(not n.cur)  -- 当前级暗显不可点（"你在这里"）
                b:ClearAllPoints()
                if prev then
                    local sep = getSep(i - 1)
                    sep:ClearAllPoints()
                    sep:SetPoint("LEFT", prev, "RIGHT", 4, 0)
                    sep:Show()
                    b:SetPoint("LEFT", sep, "RIGHT", 4, 0)
                else
                    b:SetPoint("LEFT", crumbBar, "LEFT", 0, 0)
                end
                b:Show()
                prev = b
            end
        end

        local cf = CreateFrame("Frame")
        local lastContinent, lastZone = GetCurrentMapContinent(), GetCurrentMapZone()
        cf:RegisterEvent("WORLD_MAP_UPDATE")  -- 切大陆/区域：刷面包屑 + 重压 chrome/下拉框
        cf:SetScript("OnEvent", function()
            local cid, mid = GetCurrentMapContinent(), GetCurrentMapZone()
            -- pfQuest 7.0.1 只比较区域序号。跨大陆同序号时由它重建图钉和路线。
            local missed = cid and cid > 0 and lastContinent and lastContinent > 0
                and cid ~= lastContinent and mid and mid > 0 and mid == lastZone
            lastContinent, lastZone = cid, mid
            refreshCrumb(cid, mid)
            hideChrome()
            restyleTexts()
            refreshMinBtn()
            if missed and pfMap and pfMap.UpdateNodes then pfMap:UpdateNodes() end
        end)
        refreshCrumb(lastContinent, lastZone)

        -- 5) OnShow 兜底重压 chrome（vanilla 重开可能把背景纸/下拉框 Show 回来）
        local old = WorldMapFrame:GetScript("OnShow")
        WorldMapFrame:SetScript("OnShow", function()
            if old then old() end
            hideChrome()
            DFUI.StylePanelTitle(frame, WorldMapFrameTitle)
        end)

        DFUI.Tweaks:MapLayers(frame,window)
    end
    DFUI.Tweaks:Login(ApplyWorldMapSkin)
end)
