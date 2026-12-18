-- paperdoll.lua — PaperDollFrame 工厂函数 + RedButton
-- 移植自 D3 ui-tools.lua，适配 DFUI

local TEX = "Interface\\AddOns\\Dragonflight\\media\\tex\\"

-- RedButton 纹理坐标
local BUTTON_TEXCOORDS = {
    close = {
        normal = {0.152344, 0.292969, 0.0078125, 0.304688},
        pushed = {0.152344, 0.292969, 0.320312, 0.617188}
    },
    minimize = {
        normal = {0.00390625, 0.144531, 0.0078125, 0.304688},
        pushed = {0.00390625, 0.144531, 0.320312, 0.617188}
    },
    maximize = {
        normal = {0.300781, 0.441406, 0.0078125, 0.304688},
        pushed = {0.300781, 0.441406, 0.320312, 0.617188}
    },
    highlight = {0.449219, 0.589844, 0.0078125, 0.304688}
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
        GameTooltip:SetText(CLOSE or "关闭")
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
    title:SetFont((layout and layout.font) or "Fonts\\FRIZQT__.TTF", size)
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

-- 独立窗口先定根层，再创建子控件。1.12 的 Raise/SetFrameLevel 不能保证
-- 已创建的按钮、滚动条和背景一起移动。原生 UIPanel 仍由客户端安排。
-- 同一 strata 内为整个窗口留空间（天赋底框 -1，节点 +7，法术书高亮 +10）。
-- 天赋与专业分属不同 strata，后窗节点不能落在石纹与左右栏之间。
local windowLayers = {
    DFUI_SpellBookFrame  = {"MEDIUM", 25},
    -- 法术书高亮最高 35，天赋底框从 36 接上，避免置顶时整理两窗之间的空级。
    BLF_TalentFrame      = {"MEDIUM", 37},
    DFUIInventoryVault   = {"HIGH", 10},
    DFUIInventory        = {"HIGH", 20},
    DFUI_ProfessionFrame = {"HIGH", 35},
    DFUIInventoryArchive = {"HIGH", 50},
    RecipeTracker        = {"HIGH", 65},
    DFUILootFrame        = {"DIALOG", 10},
    LootRoll             = {"DIALOG", 20},
    SpellFilter          = {"DIALOG", 30},
    InventoryMenu        = {"DIALOG", 40},
    WorldMapFilter       = {"FULLSCREEN_DIALOG", 60},
}

function DFUI.SetWindowLayer(frame, role)
    local layer = windowLayers[role or frame:GetName()]
    frame:SetFrameStrata(layer[1])
    frame:SetFrameLevel(layer[2])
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
            local point, parent, relative, x, y = native:GetPoint(1)
            if point == "TOPLEFT" and relative == "TOPLEFT" and (parent == UIParent or parent == "UIParent")
                and x ~= -10000 then
                panel:ClearAllPoints()
                panel:SetPoint(point, UIParent, relative, (x + inset) / scale, y / scale)
            end
        end
        DFUI.env.SoftHideFrame(native)
    end
    if not next(panelPositions) then
        DFUI.Tweaks:After(_G, "UpdateUIPanelPositions", function()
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
    local label = toggle:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetFont(style.face, fontSize, "")
    style.Shadow(label)
    label:SetText("筛选")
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
    toggle:SetScript("OnClick", function()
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
    end)
    return toggle, cover, menu
end

-- PaperDollFrame 工厂
-- frameStyle: 1 = 带头像金属框, 2 = 无头像金属框, 3 = 备用金属纹理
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
    local tabsPath = TEX .. "interface\\uiframetabs.blp"

    -- 石纹延伸到金属实边下方，避免缩放取样时半透明内沿透出后窗。
    local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
    bgTexture:SetDrawLayer("BACKGROUND", -2)
    bgTexture:SetTexture(rockPath)
    bgTexture:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -2)
    bgTexture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 2)
    frame.Bg = bgTexture

    -- 左上角 75x75
    local topLeft = frame:CreateTexture(nil, "OVERLAY")
    topLeft:SetTexture(metalPath)
    topLeft:SetWidth(75)
    topLeft:SetHeight(75)
    topLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", -13, 16)

    if frameStyle == 1 then
        topLeft:SetTexCoord(0.00195312, 0.294922, 0.298828, 0.591797)
        local portrait = frame:CreateTexture(nil, "OVERLAY")
        portrait:SetWidth(54)
        portrait:SetHeight(54)
        portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 4)
        frame.portrait = portrait
    else
        topLeft:SetTexCoord(0.00195312, 0.294922, 0.00195312, 0.294922)
    end

    -- 右上角 75x75
    local topRight = frame:CreateTexture(nil, "ARTWORK")
    topRight:SetTexture(metalPath)
    topRight:SetWidth(75)
    topRight:SetHeight(75)
    topRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 4, 16)
    topRight:SetTexCoord(0.298828, 0.591797, 0.00195312, 0.294922)

    -- 左下角 32x32
    local bottomLeft = frame:CreateTexture(nil, "ARTWORK")
    bottomLeft:SetTexture(metalPath)
    bottomLeft:SetWidth(32)
    bottomLeft:SetHeight(32)
    bottomLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -13, -3)
    bottomLeft:SetTexCoord(0.298828, 0.423828, 0.298828, 0.423828)

    -- 右下角 32x32
    local bottomRight = frame:CreateTexture(nil, "ARTWORK")
    bottomRight:SetTexture(metalPath)
    bottomRight:SetWidth(32)
    bottomRight:SetHeight(32)
    bottomRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -3)
    bottomRight:SetTexCoord(0.427734, 0.552734, 0.298828, 0.423828)

    -- 顶边
    local topEdge = frame:CreateTexture(nil, "ARTWORK")
    topEdge:SetTexture(horizPath)
    topEdge:SetWidth(32)
    topEdge:SetHeight(75)
    topEdge:SetPoint("TOPLEFT", topLeft, "TOPRIGHT", 0, 0)
    topEdge:SetPoint("TOPRIGHT", topRight, "TOPLEFT", 0, 0)
    topEdge:SetTexCoord(0.0, 1.0, 0.00390625, 0.589844)

    -- 底边
    local bottomEdge = frame:CreateTexture(nil, "ARTWORK")
    bottomEdge:SetTexture(horizPath)
    bottomEdge:SetWidth(32)
    bottomEdge:SetHeight(32)
    bottomEdge:SetPoint("BOTTOMLEFT", bottomLeft, "BOTTOMRIGHT", 0, 0)
    bottomEdge:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT", 0, 0)
    bottomEdge:SetTexCoord(0.0, 0.5, 0.597656, 0.847656)

    -- 左边
    local leftEdge = frame:CreateTexture(nil, "ARTWORK")
    leftEdge:SetTexture(vertPath)
    leftEdge:SetWidth(75)
    leftEdge:SetHeight(8)
    leftEdge:SetPoint("TOPLEFT", topLeft, "BOTTOMLEFT", 0, 0)
    leftEdge:SetPoint("BOTTOMLEFT", bottomLeft, "TOPLEFT", 0, 0)
    leftEdge:SetTexCoord(0.00195312, 0.294922, 0.0, 1.0)

    -- 右边
    local rightEdge = frame:CreateTexture(nil, "ARTWORK")
    rightEdge:SetTexture(vertPath)
    rightEdge:SetWidth(75)
    rightEdge:SetHeight(8)
    rightEdge:SetPoint("TOPLEFT", topRight, "BOTTOMLEFT", 0, 0)
    rightEdge:SetPoint("BOTTOMLEFT", bottomRight, "TOPLEFT", 0, 0)
    rightEdge:SetTexCoord(0.298828, 0.591797, 0.0, 1.0)

    frame.edges = {topLeft, topRight, bottomLeft, bottomRight, topEdge, bottomEdge, leftEdge, rightEdge}

    -- Tab 系统
    frame.Tabs = {}
    frame.selectedTab = nil

    function frame:AddTab(text, onClick, tabWidth, spacing)
        local tab = CreateFrame("Button", nil, frame)
        tab:SetWidth(tabWidth or 70)
        tab:SetHeight(32)

        -- 未选中态
        local left = tab:CreateTexture(nil, "BACKGROUND")
        left:SetTexture(tabsPath)
        left:SetWidth(35)
        left:SetHeight(36)
        left:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 0)
        left:SetTexCoord(0.015625, 0.5625, 0.816406, 0.957031)
        tab.Left = left

        local right = tab:CreateTexture(nil, "BACKGROUND")
        right:SetTexture(tabsPath)
        right:SetWidth(37)
        right:SetHeight(36)
        right:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 7, 0)
        right:SetTexCoord(0.015625, 0.59375, 0.667969, 0.808594)
        tab.Right = right

        local middle = tab:CreateTexture(nil, "BACKGROUND")
        middle:SetTexture(tabsPath)
        middle:SetWidth(1)
        middle:SetHeight(36)
        middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
        middle:SetPoint("TOPRIGHT", right, "TOPLEFT", 0, 0)
        middle:SetTexCoord(0, 0.015625, 0.175781, 0.316406)
        tab.Middle = middle

        -- 选中态（高度 39px，比普通态 36px 略高）
        local selHeight = 39
        local leftSel = tab:CreateTexture(nil, "BACKGROUND")
        leftSel:SetTexture(tabsPath)
        leftSel:SetWidth(35)
        leftSel:SetHeight(selHeight)
        leftSel:SetPoint("TOPLEFT", tab, "TOPLEFT", -1, 0)
        leftSel:SetTexCoord(0.015625, 0.5625, 0.496094, 0.660156)
        leftSel:Hide()

        local rightSel = tab:CreateTexture(nil, "BACKGROUND")
        rightSel:SetTexture(tabsPath)
        rightSel:SetWidth(37)
        rightSel:SetHeight(selHeight)
        rightSel:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 8, 0)
        rightSel:SetTexCoord(0.015625, 0.59375, 0.324219, 0.488281)
        rightSel:Hide()

        local middleSel = tab:CreateTexture(nil, "BACKGROUND")
        middleSel:SetTexture(tabsPath)
        middleSel:SetWidth(1)
        middleSel:SetHeight(selHeight)
        middleSel:SetPoint("TOPLEFT", leftSel, "TOPRIGHT", 0, 0)
        middleSel:SetPoint("TOPRIGHT", rightSel, "TOPLEFT", 0, 0)
        middleSel:SetTexCoord(0, 0.015625, 0.00390625, 0.167969)
        middleSel:Hide()

        -- 高亮
        local hlLeft = tab:CreateTexture(nil, "HIGHLIGHT")
        hlLeft:SetTexture(tabsPath)
        hlLeft:SetWidth(35)
        hlLeft:SetHeight(36)
        hlLeft:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 0)
        hlLeft:SetTexCoord(0.015625, 0.5625, 0.816406, 0.957031)
        hlLeft:SetBlendMode("ADD")
        hlLeft:SetAlpha(0.4)

        local hlRight = tab:CreateTexture(nil, "HIGHLIGHT")
        hlRight:SetTexture(tabsPath)
        hlRight:SetWidth(37)
        hlRight:SetHeight(36)
        hlRight:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 7, 0)
        hlRight:SetTexCoord(0.015625, 0.59375, 0.667969, 0.808594)
        hlRight:SetBlendMode("ADD")
        hlRight:SetAlpha(0.4)

        local hlMiddle = tab:CreateTexture(nil, "HIGHLIGHT")
        hlMiddle:SetTexture(tabsPath)
        hlMiddle:SetWidth(1)
        hlMiddle:SetHeight(36)
        hlMiddle:SetPoint("TOPLEFT", hlLeft, "TOPRIGHT", 0, 0)
        hlMiddle:SetPoint("TOPRIGHT", hlRight, "TOPLEFT", 0, 0)
        hlMiddle:SetTexCoord(0, 0.015625, 0.175781, 0.316406)
        hlMiddle:SetBlendMode("ADD")
        hlMiddle:SetAlpha(0.4)

        -- 文字
        local label = tab:CreateFontString(nil, "BORDER", "GameFontNormalSmall")
        label:SetPoint("CENTER", tab, "CENTER", 0, 2)
        label:SetText(text)
        tab.Text = label

        -- 自动宽度
        if not tabWidth then
            local textWidth = label:GetStringWidth()
            local finalTabWidth = textWidth + 50
            tab:SetWidth(finalTabWidth)
        end

        -- 边缘宽度跟随 tab
        local edgeWidth = tab:GetWidth() / 2
        left:SetWidth(edgeWidth)
        right:SetWidth(edgeWidth)
        leftSel:SetWidth(edgeWidth)
        rightSel:SetWidth(edgeWidth)
        hlLeft:SetWidth(edgeWidth)
        hlRight:SetWidth(edgeWidth)

        -- 改文字并重算宽度（tab 池复用场景：只 Text:SetText 会留着上一个标签的宽度）。
        -- 六个边缘纹理宽度必须同步，否则 left/right 拼不拢露缝。
        function tab:SetLabel(newText, fixedWidth)
            label:SetText(newText)
            local w = fixedWidth or label:GetStringWidth() + 50
            tab:SetWidth(w)
            local ew = w / 2
            left:SetWidth(ew)
            right:SetWidth(ew)
            leftSel:SetWidth(ew)
            rightSel:SetWidth(ew)
            hlLeft:SetWidth(ew)
            hlRight:SetWidth(ew)
        end

        local isSelected, disabled = false, false
        local function updateState()
            if disabled then label:SetTextColor(.5, .5, .5)
            elseif isSelected then label:SetTextColor(1, 1, 1)
            else label:SetTextColor(1, .82, 0) end
            if not frame.usePanelTabStates then return end
            local alpha = (disabled or isSelected) and 0 or .4
            hlLeft:SetAlpha(alpha)
            hlMiddle:SetAlpha(alpha)
            hlRight:SetAlpha(alpha)
        end
        function tab:SetSelected(selected)
            isSelected = selected
            if selected then
                left:Hide()
                right:Hide()
                middle:Hide()
                leftSel:Show()
                rightSel:Show()
                middleSel:Show()
                hlLeft:SetHeight(selHeight)
                hlRight:SetHeight(selHeight)
                hlMiddle:SetHeight(selHeight)
            else
                left:Show()
                right:Show()
                middle:Show()
                leftSel:Hide()
                rightSel:Hide()
                middleSel:Hide()
                hlLeft:SetHeight(36)
                hlRight:SetHeight(36)
                hlMiddle:SetHeight(36)
            end
            updateState()
        end

        function tab:Enable()
            disabled = false
            left:SetVertexColor(1, 1, 1)
            right:SetVertexColor(1, 1, 1)
            middle:SetVertexColor(1, 1, 1)
            leftSel:SetVertexColor(1, 1, 1)
            rightSel:SetVertexColor(1, 1, 1)
            middleSel:SetVertexColor(1, 1, 1)
            if frame.usePanelTabStates then updateState() else label:SetTextColor(1, .82, 0) end
            tab.dfDisabled = false
            tab:EnableMouse(1)
        end

        function tab:Disable()
            left:SetVertexColor(0.5, 0.5, 0.5)
            right:SetVertexColor(0.5, 0.5, 0.5)
            middle:SetVertexColor(0.5, 0.5, 0.5)
            leftSel:SetVertexColor(0.5, 0.5, 0.5)
            rightSel:SetVertexColor(0.5, 0.5, 0.5)
            middleSel:SetVertexColor(0.5, 0.5, 0.5)
            if frame.usePanelTabStates then
                disabled = true
                updateState()
            else
                label:SetTextColor(.5, .5, .5)
            end
            tab.dfDisabled = true
            tab:EnableMouse(0)
        end

        -- 定位
        local numTabs = table.getn(frame.Tabs)
        if numTabs == 0 then
            tab:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", frame.tabInset or 8, -30)
        else
            tab:SetPoint("BOTTOMLEFT", frame.Tabs[numTabs], "BOTTOMRIGHT", (spacing or 4), 0)
        end

        -- 点击处理
        tab:SetScript("OnClick", function()
            if frame.tabInset and (isSelected or tab.dfDisabled) then return end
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
        if numTabs == 0 then
            tab:SetSelected(true)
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

-- 头像挂载：reparent 到 customBg 左上头像孔（青铜框当圆环），照 merchant 范式
function DFUI.AttachPortrait(customBg, portrait, x, y)
    if not portrait then return end
    portrait:SetParent(customBg)
    portrait:SetDrawLayer("BORDER", 0)
    portrait:ClearAllPoints()
    portrait:SetPoint("TOPLEFT", customBg, "TOPLEFT", x or -4, y or 8)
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
function DFUI.ApplyPanelTabSkin(tab, label, style)
    local top,book,system=style=="top",style=="book",style=="system"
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
            if disabled then label:SetTextColor(.5,.5,.5)
            elseif selected then label:SetTextColor(1,1,1)
            else label:SetTextColor(1,.82,0) end
        end
    end
    tab.dfArtReady=true
    tab:RefreshSubTabWidth()
    tab:SetSelected(false)
    return tab
end
-- ============================================================
-- DF 子 Tab（缩小版金属 Tab，与 CreatePaperDollFrame 主 Tab 同风格）
-- 从 character.lua 荣誉/竞技场子 Tab 提升为共享工厂（inspect 天赋树 Tab 复用）
-- ApplySubTabSkin(tab, tabWidth)：在既有 Button 上贴皮，不建文字、不 SetWidth。
--   选中态文字色：有 tab._label 用它染色；否则交给 Button 自身状态色
--   （配合 SetTextColor/SetDisabledTextColor + PanelTemplates 的 Disable/Enable）
-- CreateSubTab(parent, text, tabWidth)：新建 Button + 文字 + 贴皮
-- ============================================================

local SUBTAB_TEX = TEX .. "interface\\uiframetabs.blp"

function DFUI.ApplySubTabSkin(tab, tabWidth)
    local w = tabWidth or tab:GetWidth()
    if not w or w == 0 then w = 55 end
    local edgeW = w / 2
    local h = 28
    local selH = 30

    -- 未选中态
    local left = tab:CreateTexture(nil, "BACKGROUND")
    left:SetTexture(SUBTAB_TEX)
    left:SetWidth(edgeW)
    left:SetHeight(h)
    left:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 0)
    left:SetTexCoord(0.015625, 0.5625, 0.957031, 0.816406)  -- v 翻转：贴合 inset 上沿

    local right = tab:CreateTexture(nil, "BACKGROUND")
    right:SetTexture(SUBTAB_TEX)
    right:SetWidth(edgeW)
    right:SetHeight(h)
    right:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 5, 0)
    right:SetTexCoord(0.015625, 0.59375, 0.808594, 0.667969)  -- v 翻转

    local middle = tab:CreateTexture(nil, "BACKGROUND")
    middle:SetTexture(SUBTAB_TEX)
    middle:SetHeight(h)
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
    middle:SetPoint("TOPRIGHT", right, "TOPLEFT", 0, 0)
    middle:SetTexCoord(0, 0.015625, 0.316406, 0.175781)  -- v 翻转

    -- 选中态
    local leftSel = tab:CreateTexture(nil, "BACKGROUND")
    leftSel:SetTexture(SUBTAB_TEX)
    leftSel:SetWidth(edgeW)
    leftSel:SetHeight(selH)
    leftSel:SetPoint("TOPLEFT", tab, "TOPLEFT", -1, 0)
    leftSel:SetTexCoord(0.015625, 0.5625, 0.660156, 0.496094)  -- v 翻转
    leftSel:Hide()

    local rightSel = tab:CreateTexture(nil, "BACKGROUND")
    rightSel:SetTexture(SUBTAB_TEX)
    rightSel:SetWidth(edgeW)
    rightSel:SetHeight(selH)
    rightSel:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 6, 0)
    rightSel:SetTexCoord(0.015625, 0.59375, 0.488281, 0.324219)  -- v 翻转
    rightSel:Hide()

    local middleSel = tab:CreateTexture(nil, "BACKGROUND")
    middleSel:SetTexture(SUBTAB_TEX)
    middleSel:SetHeight(selH)
    middleSel:SetPoint("TOPLEFT", leftSel, "TOPRIGHT", 0, 0)
    middleSel:SetPoint("TOPRIGHT", rightSel, "TOPLEFT", 0, 0)
    middleSel:SetTexCoord(0, 0.015625, 0.167969, 0.00390625)  -- v 翻转
    middleSel:Hide()

    -- 高亮（鼠标悬停）
    local hlLeft = tab:CreateTexture(nil, "HIGHLIGHT")
    hlLeft:SetTexture(SUBTAB_TEX)
    hlLeft:SetWidth(edgeW)
    hlLeft:SetHeight(h)
    hlLeft:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 0)
    hlLeft:SetTexCoord(0.015625, 0.5625, 0.957031, 0.816406)  -- v 翻转
    hlLeft:SetBlendMode("ADD")
    hlLeft:SetAlpha(0.4)

    local hlRight = tab:CreateTexture(nil, "HIGHLIGHT")
    hlRight:SetTexture(SUBTAB_TEX)
    hlRight:SetWidth(edgeW)
    hlRight:SetHeight(h)
    hlRight:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 5, 0)
    hlRight:SetTexCoord(0.015625, 0.59375, 0.808594, 0.667969)  -- v 翻转
    hlRight:SetBlendMode("ADD")
    hlRight:SetAlpha(0.4)

    local hlMiddle = tab:CreateTexture(nil, "HIGHLIGHT")
    hlMiddle:SetTexture(SUBTAB_TEX)
    hlMiddle:SetHeight(h)
    hlMiddle:SetPoint("TOPLEFT", hlLeft, "TOPRIGHT", 0, 0)
    hlMiddle:SetPoint("TOPRIGHT", hlRight, "TOPLEFT", 0, 0)
    hlMiddle:SetTexCoord(0, 0.015625, 0.316406, 0.175781)  -- v 翻转
    hlMiddle:SetBlendMode("ADD")
    hlMiddle:SetAlpha(0.4)

    function tab:SetSelected(selected)
        if self._dfSelState == selected then return end
        self._dfSelState = selected
        if self.usePanelTabStates then
            local alpha = selected and 0 or .4
            hlLeft:SetAlpha(alpha)
            hlMiddle:SetAlpha(alpha)
            hlRight:SetAlpha(alpha)
        end
        if selected then
            left:Hide(); right:Hide(); middle:Hide()
            leftSel:Show(); rightSel:Show(); middleSel:Show()
            hlLeft:SetHeight(selH); hlRight:SetHeight(selH); hlMiddle:SetHeight(selH)
            if self._label then self._label:SetTextColor(1, 1, 1) end
        else
            left:Show(); right:Show(); middle:Show()
            leftSel:Hide(); rightSel:Hide(); middleSel:Hide()
            hlLeft:SetHeight(h); hlRight:SetHeight(h); hlMiddle:SetHeight(h)
            if self._label then self._label:SetTextColor(1, 0.82, 0) end
        end
    end

    -- 运行时宽度变化（如 PanelTemplates_TabResize 按文字重排宽）后重算左右块宽
    function tab:RefreshSubTabWidth()
        local cur = self:GetWidth()
        if not cur or cur == 0 or cur == self._dfSubTabW then return end
        self._dfSubTabW = cur
        local e = cur / 2
        left:SetWidth(e); right:SetWidth(e)
        leftSel:SetWidth(e); rightSel:SetWidth(e)
        hlLeft:SetWidth(e); hlRight:SetWidth(e)
    end

    return tab
end

function DFUI.CreateSubTab(parent, text, tabWidth)
    tabWidth = tabWidth or 55
    local tab = CreateFrame("Button", nil, parent)
    tab:SetWidth(tabWidth)
    tab:SetHeight(24)

    local label = tab:CreateFontString(nil, "BORDER", "GameFontNormalSmall")
    label:SetPoint("CENTER", tab, "CENTER", 0, -2)
    label:SetText(text)
    tab._label = label
    tab.usePanelTabStates = parent.usePanelTabStates

    return DFUI.ApplySubTabSkin(tab, tabWidth)
end
