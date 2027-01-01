-- paperdoll.lua — PaperDollFrame 工厂函数 + RedButton
-- 移植自 D3 ui-tools.lua，适配 DFUI

local TEX = DFUI:GetInfoOrCons("tex")

-- 本地 256×128 图集：第 2 行为灰色禁用，第 3 行才是按下。红光位于第 4 列。
local BUTTON_TEXCOORDS = {
    close = {
        normal = {39/256, 75/256, 1/128, 39/128},
        pushed = {39/256, 75/256, 81/128, 119/128}
    },
    minimize = {
        normal = {1/256, 37/256, 1/128, 39/128},
        pushed = {1/256, 37/256, 81/128, 119/128}
    },
    maximize = {
        normal = {77/256, 113/256, 1/128, 39/128},
        pushed = {77/256, 113/256, 81/128, 119/128}
    },
    highlight = {115/256, 151/256, 1/128, 39/128}
}

local redButtonTex = TEX .. "interface\\redbutton2x.BLP"

function DFUI.CreateRedButton(parent, buttonType, onClick, closeAnchor)
    local coords = BUTTON_TEXCOORDS[buttonType]
    if not coords then return nil end

    local button = CreateFrame("Button", nil, parent)
    local size = closeAnchor and 20 or 21
    button:SetWidth(size)
    button:SetHeight(size)
    if closeAnchor then
        button:SetPoint("TOPRIGHT", closeAnchor, "TOPRIGHT", 0, -1)
        button:SetHitRectInsets(-2, -2, -2, -2)
    end
    button.currentType = buttonType

    local normal = button:CreateTexture(nil, "BORDER")
    normal:SetTexture(redButtonTex)
    normal:SetAllPoints(button)
    normal:SetTexCoord(coords.normal[1], coords.normal[2], coords.normal[3], coords.normal[4])
    button:SetNormalTexture(normal)
    button.normalTex = normal

    local pushed = button:CreateTexture(nil, "BORDER")
    pushed:SetTexture(redButtonTex)
    pushed:SetAllPoints(button)
    pushed:SetTexCoord(coords.pushed[1], coords.pushed[2], coords.pushed[3], coords.pushed[4])
    button:SetPushedTexture(pushed)
    button.pushedTex = pushed

    local hl = button:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(redButtonTex)
    hl:SetAllPoints(button)
    hl:SetTexCoord(BUTTON_TEXCOORDS.highlight[1], BUTTON_TEXCOORDS.highlight[2], BUTTON_TEXCOORDS.highlight[3], BUTTON_TEXCOORDS.highlight[4])
    hl:SetBlendMode("ADD")
    button:SetHighlightTexture(hl)

    function button:SwitchType(newType)
        local c = BUTTON_TEXCOORDS[newType]
        if c then
            self.currentType = newType
            self.normalTex:SetTexCoord(c.normal[1], c.normal[2], c.normal[3], c.normal[4])
            self.pushedTex:SetTexCoord(c.pushed[1], c.pushed[2], c.pushed[3], c.pushed[4])
        end
    end

    if onClick then
        button:SetScript("OnClick", onClick)
    end

    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(CLOSE or DFUI.L("关闭"))
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return button
end

-- 统一金属标题栏。保留原生标题的父级，收件箱和发件箱可随页签分别显隐。
DFUI.PANEL_TITLE_HEIGHT = 21
DFUI.PANEL_TITLE_SIZE = DFUI.Typography.title
local titleGold = DFUI.Typography.gold
DFUI.PANEL_TITLE_COLOR = {r = titleGold[1], g = titleGold[2], b = titleGold[3]}

function DFUI.StylePanelTitle(frame, title, fixedScale, layout)
    if not title then return end
    -- 仅补偿面板内置的固定缩放，用户主动调整的窗口比例仍作用于标题。
    local color = DFUI.PANEL_TITLE_COLOR
    local size = (layout and layout.size) or DFUI.PANEL_TITLE_SIZE / (fixedScale or 1)
    title:SetFont((layout and layout.font) or DFUI.Typography.face, size)
    title:SetTextColor(color.r, color.g, color.b)
    DFUI.Typography.Shadow(title)
    title:SetDrawLayer("OVERLAY", 1)
    title:SetHeight(math.max(18, size + 2))
    title:SetJustifyH("CENTER")
    title:SetJustifyV("MIDDLE")
    title:ClearAllPoints()
    local centerY = (layout and layout.centerY) or DFUI.PANEL_TITLE_HEIGHT / 2
    if layout and layout.leftInset then
        -- 左右锚跟随角色侧栏伸缩。保留原生标题对象，限制在单行高度内。
        title:SetPoint("LEFT", frame, "TOPLEFT", layout.leftInset, -centerY)
        title:SetPoint("RIGHT", frame, "TOPRIGHT", -24, -centerY)
        if title.SetNonSpaceWrap then title:SetNonSpaceWrap(false) end
    else
        title:SetPoint("CENTER", frame, "TOP", 0, -centerY)
    end
end

-- 同一层组按从后到前排列。每项为窗口名、初始根层、最高子层偏移、最低偏移。
-- 仅管理 DFUI 自建窗口。原生 UIPanel 的排位和置顶仍交给客户端。
local windowLayers = {
    MEDIUM = {
        {"DFUI_SpellBookFrame", 25, 10},
        {"BLF_TalentFrame", 37, 7, -1},
        {"DFUIInventoryVault", 45, 6},
    },
    HIGH = {
        {"DFUIInventory", 20, 6},
        {"DFUI_EquipmentFlyout", 28, 4},
        {"DFUI_ProfessionFrame", 35, 8},
        {"DFUIInventoryArchive", 50, 6},
        {"RecipeTracker", 65, 7},
    },
    DIALOG = {
        {"DFUIItemSearch", 0, 1},
        {"DFUI_ChatCopy", 2, 8},
        {"DFUILootFrame", 11, 7},
        {"LootRoll", 20, 2, -1},
        {"DFUICombatDemo", 23, 5},
        {"DFUI_URLCopyDialog", 29, 2},
        {"DFUI_FriendNoteEditor", 32, 5},
        {"SpellFilter", 38, 3},
        {"InventoryMenu", 42, 6},
        {"RecipeFilter", 50, 7},
        {"DFUIProfiler", 58, 5},
        {"DFUISkillAlerts", 65, 58},
    },
    FULLSCREEN_DIALOG = {{"DFUISkillOptions", 8, 6}, {"WorldMapFilter", 60, 7}, {"DFUISkillEditMode", 70, 58}},
}

-- 1.12 不保证 SetFrameLevel 同步移动子框体。先记下整棵树的目标层，
-- 再从父到子写回，保留内部间距。独立层组的菜单和提示不随父窗移动。
local function collectLevels(frame, strata, delta, levels)
    table.insert(levels, frame)
    table.insert(levels, frame:GetFrameLevel()+delta)
    for _,child in ipairs({frame:GetChildren()}) do
        if child:GetFrameStrata()==strata then collectLevels(child, strata, delta, levels) end
    end
end

-- 客户端置顶会压缩空级。后建的窗口可能插进已压缩的前窗。
-- 只在创建窗口时依次检查同组的整窗范围，发生冲突才上移，并给延迟创建的控件留位。
local groupForRole = {}
for strata,group in pairs(windowLayers) do
    group.strata = strata
    for _,layer in ipairs(group) do groupForRole[layer[1]] = group end
end

function DFUI.SetWindowLayer(frame, role)
    role = role or frame:GetName()
    local group = assert(groupForRole[role], "Unknown DFUI window layer: "..tostring(role))
    local top = -1
    for _,layer in ipairs(group) do
        local minimum = top + 1 - (layer[4] or 0)
        if layer[1]==role then
            frame:SetFrameStrata(group.strata)
            layer.frames = layer.frames or {}
            -- 同一组掷骰框与预览共用层级。
            local level = layer.frames[1] and layer.frames[1]:GetFrameLevel() or layer[2]
            frame:SetFrameLevel(math.max(level,minimum))
            table.insert(layer.frames,frame)
        end
        if layer.frames then
            for _,window in ipairs(layer.frames) do
                local current = window:GetFrameLevel()
                if current < minimum then
                    local levels = {}
                    collectLevels(window, group.strata, minimum-current, levels)
                    for i=1,table.getn(levels),2 do levels[i]:SetFrameLevel(levels[i+1]) end
                    current = minimum
                end
                top = math.max(top, current + layer[3])
            end
        end
    end
end

-- 1.12 先给原生窗排位再 Show。切换左右栏时只重设锚点，不会再次触发 OnShow。
-- 按原生窗的实际锚点摆放可见外框，然后移走透明原生窗，避免子按钮拦截点击。
local panelPositions = {}
-- Turtle raises a lone docked panel twice, explicitly during placement
-- and implicitly in Show for toplevel XML frames. Keep native stacking
-- for shared rows, manual raises and subsequent mouse interactions.
local function alone(frame)
    return not UIParent.center and not UIParent.right and
        ((UIParent.left==frame and not UIParent.doublewide) or
         (UIParent.doublewide==frame and not UIParent.left))
end
function DFUI.KeepPanelOrder(frame)
    if not frame or not frame.Raise or frame.dfKeepOrder then return end
    local raise=frame.Raise
    frame.dfKeepOrder=true
    frame.Raise=function(self)
        if UIParent.updatingPanels and alone(self) then return end
        return raise(self)
    end
    if not frame.SetToplevel then return end
    local show=frame.Show
    frame.Show=function(self)
        if self:IsShown() or not alone(self) or (self.IsToplevel and not self:IsToplevel()) then
            return show(self)
        end
        -- All four stock XML frames have toplevel=true on 1.12.
        self:SetToplevel(false)
        local ok,err=pcall(show,self)
        self:SetToplevel(true)
        if not ok then error(err) end
    end
end
-- 面板管理器排好位置后执行 fn。有 UpdateUIPanelPositions 的客户端只挂它。
-- 1.12 原版没有这个函数，由下面几个函数直接设置锚点（SetCenterFrame 先 Show 再定位）。
function DFUI.AfterPanelLayout(fn)
    if UpdateUIPanelPositions then
        DFUI.Tweaks:After(_G, "UpdateUIPanelPositions", fn)
        return
    end
    for _, name in ipairs({"SetLeftFrame", "SetCenterFrame", "SetDoublewideFrame", "MovePanelToLeft", "MovePanelToCenter"}) do
        DFUI.Tweaks:After(_G, name, fn)
    end
end
function DFUI.FollowUIPanel(panel, native, width, inset)
    if not native or panelPositions[native] then return end
    local info = UIPanelWindows and UIPanelWindows[native:GetName()]
    local managed = info and (info.area == "left" or info.area == "doublewide")
    local scale = panel:GetScale()
    if managed then
        if native==SpellBookFrame then DFUI.KeepPanelOrder(native) end
        info.width = math.max(info.width or 0, math.ceil(width * scale + inset))
    end
    local function place()
        if managed and not panel.dfMoved then
            local x,y=DFUI:RelativeOffset(native,UIParent,"TOPLEFT")
            if x and x>-9999 then
                local ratio=native:GetEffectiveScale()/panel:GetEffectiveScale()
                panel:ClearAllPoints()
                panel:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x*ratio+inset/scale,y*ratio)
            end
        end
        DFUI.env.SoftHideFrame(native)
    end
    if not next(panelPositions) then
        DFUI.AfterPanelLayout(function()
            for frame, update in pairs(panelPositions) do
                if frame:IsShown() then update() end
            end
        end)
    end
    panelPositions[native] = place
    DFUI.env.HookScript(native, "OnShow", place)
    if native:IsShown() then place() end
end

-- 专业与法术书共用 90×20 筛选按钮和菜单外框，各自负责选项和重置逻辑。
local function createFilterToggle(parent, fontSize)
    local style = DFUI.Typography
    local art = TEX .. "panels\\spellbook_filter_"
    local toggle = CreateFrame("Button", nil, parent)
    toggle:SetFrameLevel(parent:GetFrameLevel() + 5)
    toggle:SetWidth(90); toggle:SetHeight(20)

    -- UIMenuButtonStretchTemplate 的银框九切片，保留 12×6 原始边角。
    local pieces = {}
    local u, v = {0, 12, 68, 80}, {0, 6, 20, 26}
    local x, y = {0, 12, 78, 90}, {0, 6, 14, 20}
    for row = 1, 3 do
        for col = 1, 3 do
            local part = toggle:CreateTexture(nil, "BACKGROUND")
            part:SetPoint("TOPLEFT", toggle, "TOPLEFT", x[col], -y[row])
            part:SetWidth(x[col+1] - x[col])
            part:SetHeight(y[row+1] - y[row])
            part:SetTexCoord(u[col]/128, u[col+1]/128, v[row]/32, v[row+1]/32)
            table.insert(pieces, part)
        end
    end
    local glow = toggle:CreateTexture(nil, "HIGHLIGHT")
    glow:SetTexture(art .. "highlight.tga")
    glow:SetAllPoints(toggle)
    glow:SetTexCoord(0, 1, 0.03, 0.7175)
    glow:SetBlendMode("ADD")
    local label = style.Apply(toggle:CreateFontString(nil, "OVERLAY"), "value", nil, nil, fontSize)
    label:SetText(DFUI.L("筛选"))
    local arrow = toggle:CreateTexture(nil, "ARTWORK")
    arrow:SetTexture(art .. "expand.tga")
    arrow:SetWidth(10); arrow:SetHeight(12)
    toggle.label, toggle.arrow = label, arrow
    local function face(pressed)
        local offset = pressed and 1 or 0
        local texture = art .. (pressed and "down.tga" or "up.tga")
        for _, part in ipairs(pieces) do part:SetTexture(texture) end
        label:SetPoint("CENTER", toggle, "CENTER", offset, -1 - offset)
        arrow:SetPoint("RIGHT", toggle, "RIGHT", -5 + offset, -offset)
    end
    face(false)
    toggle:SetScript("OnMouseDown", function() face(true) end)
    toggle:SetScript("OnMouseUp", function() face(false) end)
    toggle:SetScript("OnLeave", function() DFUI.tools.LeavePanelTip(); face(false) end)
    toggle:SetScript("OnHide", function() DFUI.tools.LeavePanelTip(); face(false) end)
    return toggle
end

function DFUI.CreatePanelFilter(parent, role, fontSize, width, toggle)
    toggle = toggle or createFilterToggle(parent, fontSize)
    parent.filterButton = toggle
    local cover = CreateFrame("Button", nil, parent)
    cover:Hide()
    cover:SetAllPoints(UIParent)
    DFUI.SetWindowLayer(cover, role)
    cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    parent.filterMenu = cover
    local menu = DFUI.CreateRetailInset(cover, {levelOffset=2, shade={height=26}})
    menu:ClearAllPoints()
    menu:SetPoint("TOPRIGHT", toggle, "BOTTOMRIGHT", 0, -3)
    menu:SetWidth(width)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu.bg:SetVertexColor(0.48, 0.45, 0.41)
    menu:Show()

    -- 只在展开期间消费 Esc。法术书的重置键要保持在点击遮罩上方。
    local escape, previous
    cover:SetScript("OnClick", function() cover:Hide() end)
    cover:SetScript("OnHide", function()
        if _G.ToggleGameMenu == escape then _G.ToggleGameMenu = previous end
        if parent.filterReset then parent.filterReset:SetParent(toggle) end
    end)
    function cover:Open()
        DFUI.tools.LeavePanelTip()
        if cover:IsShown() then cover:Hide(); return end
        cover:BeforeOpen()
        local prior = _G.ToggleGameMenu
        previous = prior
        escape = function(clicked)
            if cover:IsShown() then cover:Hide()
            elseif prior then return prior(clicked) end
        end
        _G.ToggleGameMenu = escape
        if parent.filterReset then parent.filterReset:SetParent(cover) end
        cover:Show()
    end
    toggle:SetScript("OnClick",function() cover:Open() end)
    return toggle, cover, menu
end

-- 大金圈在 150×150 裁片中的圆心为 (76.5,76.5)，绘制时缩半。
local function centerPortrait(portrait, corner)
    portrait:SetPoint("CENTER", corner, "CENTER", .75, -.75)
end

-- PaperDollFrame 工厂
-- frameStyle: 1 = 带头像金属框, 2 = 无头像金属框, 3 = 备用金属纹理, HeldBagLayout = 小头像背包
-- 原生窗口的底框通常低一层。父级为 0 时保留同层 BACKGROUND，避免负层级。
function DFUI.CreatePaperDollFrame(name, parent, width, height, frameStyle, levelOffset)
    local frame = CreateFrame("Frame", name, parent)
    if levelOffset then frame:SetFrameLevel(math.max(0, parent:GetFrameLevel() + levelOffset)) end
    frame:SetWidth(width)
    frame:SetHeight(height)

    local metalTex = frameStyle == 3 and "UIFrameMetal2x2" or "UIFrameMetal2x"
    local metalHorizTex = frameStyle == 3 and "UIFrameMetalHorizontal2x2" or "UIFrameMetalHorizontal2x"
    local metalPath = TEX .. "interface\\" .. metalTex .. ".blp"
    local horizPath = TEX .. "interface\\" .. metalHorizTex .. ".BLP"
    local vertPath = TEX .. "interface\\UIFrameMetalVertical2x.BLP"
    local rockPath = TEX .. "interface\\UI-Background-Rock.blp"

    -- 石纹延伸到金属实边下方，避免缩放取样时半透明内沿透出后窗。
    local left = frameStyle == 2 and -8 or -13
    local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
    bgTexture:SetDrawLayer("BACKGROUND", -2)
    bgTexture:SetTexture(rockPath)
    bgTexture:SetPoint("TOPLEFT", frame, "TOPLEFT", left + 13, -2)
    bgTexture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 2)
    frame.Bg = bgTexture

    -- UiTextureAtlas 1390 / 1394 / 1395. Keep exact 2x pixel boundaries.
    local topLeft = frame:CreateTexture(nil, "OVERLAY")
    topLeft:SetTexture(metalPath)
    topLeft:SetWidth(75)
    topLeft:SetHeight(75)
    topLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", left, 16)

    if frameStyle == 1 then
        topLeft:SetTexCoord(1/512, 151/512, 153/512, 303/512)
        -- 让图标略压入内圈，金属边在上层遮住图标边缘。
        local portrait = frame:CreateTexture(nil, "ARTWORK")
        portrait:SetWidth(56)
        portrait:SetHeight(56)
        centerPortrait(portrait, topLeft)
        frame.portrait = portrait
    else
        topLeft:SetTexCoord(1/512, 151/512, 1/512, 151/512)
    end

    -- 右上角 75x75
    local topRight = frame:CreateTexture(nil, "ARTWORK")
    topRight:SetTexture(metalPath)
    topRight:SetWidth(75)
    topRight:SetHeight(75)
    topRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 4, 16)
    topRight:SetTexCoord(153/512, 303/512, 1/512, 151/512)

    -- 左下角 32x32
    local bottomLeft = frame:CreateTexture(nil, "ARTWORK")
    bottomLeft:SetTexture(metalPath)
    bottomLeft:SetWidth(32)
    bottomLeft:SetHeight(32)
    bottomLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", left, -3)
    bottomLeft:SetTexCoord(153/512, 217/512, 153/512, 217/512)

    -- 右下角 32x32
    local bottomRight = frame:CreateTexture(nil, "ARTWORK")
    bottomRight:SetTexture(metalPath)
    bottomRight:SetWidth(32)
    bottomRight:SetHeight(32)
    bottomRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -3)
    bottomRight:SetTexCoord(219/512, 283/512, 153/512, 217/512)

    -- 顶边
    local topEdge = frame:CreateTexture(nil, "ARTWORK")
    topEdge:SetTexture(horizPath)
    topEdge:SetWidth(32)
    topEdge:SetHeight(75)
    topEdge:SetPoint("TOPLEFT", topLeft, "TOPRIGHT", 0, 0)
    topEdge:SetPoint("TOPRIGHT", topRight, "TOPLEFT", 0, 0)
    topEdge:SetTexCoord(0, 1, 1/256, 151/256)

    -- 底边
    local bottomEdge = frame:CreateTexture(nil, "ARTWORK")
    bottomEdge:SetTexture(horizPath)
    bottomEdge:SetWidth(32)
    bottomEdge:SetHeight(32)
    bottomEdge:SetPoint("BOTTOMLEFT", bottomLeft, "BOTTOMRIGHT", 0, 0)
    bottomEdge:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT", 0, 0)
    bottomEdge:SetTexCoord(0, 32/64, 153/256, 217/256)

    -- 左边
    local leftEdge = frame:CreateTexture(nil, "ARTWORK")
    leftEdge:SetTexture(vertPath)
    leftEdge:SetWidth(75)
    leftEdge:SetHeight(8)
    leftEdge:SetPoint("TOPLEFT", topLeft, "BOTTOMLEFT", 0, 0)
    leftEdge:SetPoint("BOTTOMLEFT", bottomLeft, "TOPLEFT", 0, 0)
    leftEdge:SetTexCoord(1/512, 151/512, 0, 1)

    -- 右边
    local rightEdge = frame:CreateTexture(nil, "ARTWORK")
    rightEdge:SetTexture(vertPath)
    rightEdge:SetWidth(75)
    rightEdge:SetHeight(8)
    rightEdge:SetPoint("TOPRIGHT", topRight, "BOTTOMRIGHT", 0, 0)
    rightEdge:SetPoint("BOTTOMRIGHT", bottomRight, "TOPRIGHT", 0, 0)
    rightEdge:SetTexCoord(153/512, 303/512, 0, 1)

    frame.edges = {topLeft, topRight, bottomLeft, bottomRight, topEdge, bottomEdge, leftEdge, rightEdge}

    -- Tab 系统
    frame.Tabs = {}
    frame.selectedTab = nil

    function frame:AddTab(text, onClick, tabWidth, spacing)
        local tab = CreateFrame("Button", nil, frame)
        local book = frame.tabStyle == "book"
        local top = frame.tabStyle == "top"
        local style = DFUI.Typography
        local label = tab:CreateFontString(nil, "BORDER")
        -- 各面板底部页签共用同一实际字号，测宽前消除父面板缩放差异。
        local scale = frame:GetScale()
        style.Apply(label, top and "subTab" or "tab", nil, scale)
        tab.Text = label
        tab:SetHeight(32)
        if not book then tab:SetFrameLevel(frame:GetFrameLevel()+5) end
        function tab:SetLabel(newText, fixedWidth)
            label:SetText(newText)
            local natural = label:GetStringWidth() or 0
            local w = fixedWidth or (book and natural+50 or math.max(72,natural+20))
            tab:SetWidth(w)
            if not book then
                tab.fullLabel = newText
                if natural > w-10 then
                    label:SetText(DFUI.TruncateToWidth(newText,w-10,label))
                end
            end
            if tab.dfArtReady then tab:RefreshSubTabWidth() end
        end
        tab:SetLabel(text, tabWidth)
        DFUI.ApplyPanelTabSkin(tab, label, frame.tabStyle, scale)
        if not book then
            tab:SetScript("OnEnter", function()
                if label:GetText() ~= tab.fullLabel then
                    GameTooltip:SetOwner(tab, "ANCHOR_RIGHT")
                    GameTooltip:SetText(tab.fullLabel)
                    GameTooltip:Show()
                end
                tab:PaintLabel(true)
            end)
            local function leave()
                if GameTooltip:IsOwned(tab) then GameTooltip:Hide() end
                tab:SetSelected(tab._dfSelState)
            end
            tab:SetScript("OnLeave", leave)
            tab:SetScript("OnHide", leave)
        end
        local function enable(enabled)
            tab.dfDisabled = not enabled
            tab:SetSelected(tab._dfSelState)
            tab:EnableMouse(enabled and 1 or 0)
        end
        function tab:Enable() enable(true) end
        function tab:Disable() enable(false) end

        local numTabs = table.getn(frame.Tabs)
        if numTabs == 0 then
            if top then
                tab:SetPoint("TOPLEFT", frame, "TOPLEFT", 51, -28)
            elseif frame.centerFirstTab then
                tab:SetPoint("CENTER", frame, "BOTTOMLEFT", 50, -15)
            else
                tab:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", book and 8 or frame.tabInset or 11, -30)
            end
        else
            tab:SetPoint("BOTTOMLEFT", frame.Tabs[numTabs], "BOTTOMRIGHT", spacing or (book and 4 or 3), 0)
        end

        -- 点击处理
        tab:SetScript("OnClick", function()
            if tab.dfDisabled or (not book and tab._dfSelState and not tab.retryOnClick) then return end
            PlaySound("igCharacterInfoTab")
            if frame.selectedTab then
                frame.selectedTab:SetSelected(false)
            end
            tab:SetSelected(true)
            frame.selectedTab = tab
            if onClick then onClick() end
        end)

        tab.dfActivate = onClick
        table.insert(frame.Tabs, tab)

        -- 自动选中第一个
        tab:SetSelected(numTabs == 0)
        if numTabs == 0 then
            frame.selectedTab = tab
        end

        return tab
    end

    return frame
end

-- 沿用原生翻页按钮的边界、音效和刷新逻辑，不接管已有的滚轮处理。
function DFUI.AttachPageWheel(frame, previous, following)
    if not previous or not following or frame:GetScript("OnMouseWheel") then return end
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function()
        if arg1 == 0 then return end
        local button = arg1 > 0 and previous or following
        if button:IsVisible() and button:IsEnabled() then button:Click() end
    end)
end

-- ============================================================
-- 复用工厂（从各面板重复代码抽出）
-- ============================================================

local RING_TEX  = TEX .. "unitframes\\df_portrait_ring.tga"
local PARCH_TEX = TEX .. "panels\\questlog_right_bg.blp"

-- 隐藏面板原生纹理。opts.skip=不隐藏的 region(如头像)；opts.match=只隐藏贴图名含此串的(nil=全隐)
function DFUI.HidePanelTextures(frame, opts)
    if not frame then return end
    opts = opts or {}
    local regions = {frame:GetRegions()}
    for i = 1, table.getn(regions) do
        local r = regions[i]
        if r:GetObjectType() == "Texture" and r ~= opts.skip then
            if opts.match then
                local tex = r:GetTexture()
                if tex and string.find(tex, opts.match) then r:Hide() end
            else
                r:Hide()
            end
        end
    end
end

-- 保留原生头像尺寸和更新回调。独立的交易双头像由调用方指定位置。
function DFUI.AttachPortrait(customBg, portrait, x, y)
    if not portrait then return end
    portrait:SetParent(customBg)
    portrait:SetDrawLayer("BORDER", 0)
    portrait:ClearAllPoints()
    if x or y then
        portrait:SetPoint("TOPLEFT", customBg, "TOPLEFT", x or -4, y or 8)
    else
        centerPortrait(portrait, customBg.edges[1])
    end
end

-- 训练列表和团队分组沿用专业配方的三段金属条，随原生按钮宽度伸缩。
function DFUI.CreatePanelRowHeader(parent, height)
    local path = TEX .. "panels\\df\\professions\\hdr_"
    local function cap(side, file)
        local t = parent:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(path .. file .. ".tga")
        t:SetWidth(14)
        t:SetHeight(height)
        t:SetPoint(side, parent, side, 0, 0)
        return t
    end
    local left, right = cap("LEFT", "left"), cap("RIGHT", "right")
    local mid = parent:CreateTexture(nil, "BACKGROUND")
    mid:SetTexture(path .. "mid.tga")
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
    mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
    return {left, mid, right}
end

-- 独立金色头环（df_portrait_ring 整图，CENTER 锚头像）。holder 默认 portrait 的父(可传高 level 框盖方角)
function DFUI.AddPortraitRing(portrait, holder, size)
    if not portrait then return nil end
    holder = holder or portrait:GetParent()
    local ring = holder:CreateTexture(nil, "OVERLAY")
    ring:SetTexture(RING_TEX)
    ring:SetWidth(size or 80)
    ring:SetHeight(size or 80)
    ring:SetPoint("CENTER", portrait, "CENTER", 0, 0)
    return ring
end

-- 羊皮纸：questlog_right_bg 单图，默认 SetTexCoord 裁底部黑边。anchors={TLx,TLy,BRx,BRy} 相对 parent
function DFUI.CreateParchment(parent, anchors, opts)
    opts = opts or {}
    local parch = parent:CreateTexture(nil, "ARTWORK")
    parch:SetTexture(opts.texture or PARCH_TEX)
    local tc = opts.texcoord or {0, 1, 0, 0.70}
    parch:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
    parch:SetPoint("TOPLEFT", parent, "TOPLEFT", anchors[1], anchors[2])
    parch:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", anchors[3], anchors[4])
    return parch
end

-- UIFrameTabs (64×256). 顶签从下沿向上绘制，只采样原图下方的 75%。
-- 法术书保留原有的端片缩放、39 高选中底图和固定文字基线。
local tabArt = TEX .. "interface\\uiframetabs.blp"
function DFUI.ApplyPanelTabSkin(tab, label, style, scale)
    local top,book,system=style=="top",style=="book",style=="system"
    local T,role=DFUI.Typography,style=="top" and "subTab" or "tab"
    if label then T.Apply(label,role,nil,scale) end
    -- 选中和禁用优先于悬停
    function tab:PaintLabel(hover)
        if not label then return end
        label:SetTextColor(T.Color(role,self.dfDisabled and "disabled"
            or self._dfSelState and "selected" or hover and "hover" or nil))
    end
    local function strip(active, hover)
        local h = active and 42 or 36
        local function piece(x,y,w)
            local t=tab:CreateTexture(nil,hover and "HIGHLIGHT" or "BACKGROUND")
            t:SetTexture(tabArt)
            t:SetTexCoord(x/64,(x+w)/64,(top and y+h or y)/256,(top and y+h*.25 or y+h)/256)
            t:SetHeight(top and h*.75 or book and active and 39 or h)
            t:SetWidth(w)
            if hover then t:SetBlendMode("ADD") end
            return t
        end
        local left=piece(1,active and 127 or 209,35)
        local middle=piece(0,active and 1 or 45,1)
        local right=piece(1,active and 83 or 171,37)
        local edge=top and "BOTTOM" or "TOP"
        -- TabSystem（专业和天赋）在左侧不外扩。
        local xLeft=system and 0 or (active and -1 or -3)
        local xRight=system and (active and 7 or 6) or (active and 8 or 7)
        left:SetPoint(edge.."LEFT",tab,edge.."LEFT",xLeft,0)
        right:SetPoint(edge.."RIGHT",tab,edge.."RIGHT",xRight,0)
        middle:SetPoint(edge.."LEFT",left,edge.."RIGHT",0,0)
        middle:SetPoint(edge.."RIGHT",right,edge.."LEFT",0,0)
        return {left,middle,right}
    end
    local idle,active,hover=strip(false),strip(true),strip(false,true)
    tab.Left,tab.Middle,tab.Right=unpack(idle)
    tab.LeftActive,tab.MiddleActive,tab.RightActive=unpack(active)
    function tab:RefreshSubTabWidth()
        -- 狭窄页签仅在两端将要重叠时缩短，至少留 1 单位中段。
        local w=self:GetWidth() or 72
        local scale=math.min(1,(w+(system and 5 or 8))/72)
        for _,parts in ipairs({idle,active,hover}) do
            parts[1]:SetWidth(book and w/2 or 35*scale)
            parts[3]:SetWidth(book and w/2 or 37*scale)
        end
    end
    function tab:SetSelected(selected)
        self._dfSelState=selected
        local disabled=self.dfDisabled
        local shade=disabled and .5 or 1
        for i=1,3 do
            if selected then idle[i]:Hide(); active[i]:Show()
            else idle[i]:Show(); active[i]:Hide() end
            idle[i]:SetVertexColor(shade,shade,shade)
            active[i]:SetVertexColor(shade,shade,shade)
            hover[i]:SetAlpha((selected or disabled) and 0 or .4)
        end
        if label then
            local y=selected and not book and -3 or 2
            if top then
                -- 背包和地图菜单保留 24 高的紧凑点击区。
                y=(selected and -4 or -8)+(32-(self:GetHeight() or 32))/2
            end
            label:ClearAllPoints()
            label:SetPoint("CENTER",self,"CENTER",0,y)
            self:PaintLabel()
        end
    end
    DFUI.env.HookScript(tab,"OnEnter",function() tab:PaintLabel(true) end)
    DFUI.env.HookScript(tab,"OnLeave",function() tab:PaintLabel() end)
    tab.dfArtReady=true
    tab:RefreshSubTabWidth()
    tab:SetSelected(false)
    return tab
end

function DFUI.ApplySubTabSkin(tab, tabWidth)
    if tabWidth then tab:SetWidth(tabWidth) end
    return DFUI.ApplyPanelTabSkin(tab,tab._label,"top")
end

function DFUI.CreateSubTab(parent, text, tabWidth)
    local tab=CreateFrame("Button",nil,parent)
    tab:SetWidth(tabWidth or 55)
    tab:SetHeight(24)
    tab._label=tab:CreateFontString(nil,"BORDER")
    DFUI.Typography.Apply(tab._label,"subTab")
    tab._label:SetText(text)
    return DFUI.ApplySubTabSkin(tab)
end
