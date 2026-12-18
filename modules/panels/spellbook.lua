setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

local CLASS_ICON_COORDS = DFUI_CLASS_ICON_COORDS

-- 文案集中表（未来迁移到 locales/ 时按此 key 移植）
local L = {
    TITLE = "法术书",
    PASSIVE = "被动",
    RACIAL = "种族技能",
    PET = "宠物",
    SHOW_PASSIVE = "显示被动技能",
    SHOW_RANKS = "显示法术等级",
    MOUNT = "坐骑",
    COMPANION = "小伙伴",
    TOY = "玩具",
    ERR_PREFIX = "|cFFFF8800[DFUI 法术书]|r",
    ERR_PREFIX_RED = "|cFFFF0000[DFUI 法术书]|r",
    ERR_NO_RIGHT_TAB = " 服务端没有 %s SpellTab",
    ERR_RIGHT_TAB_FAIL = " 右侧 Tab 创建失败：",
    PAGE_FMT = "第 %d / %d 页",
    LEARN_AT_LEVEL = "未学 · 需 %d 级",
    LEVEL_MET = "未学 · 等级已达标",
    LEARN_AT_LEVEL_TALENT = "天赋 · 最早 %d 级",
    NEXT_RANK_AT = "下一级需 %d 级",
    NEXT_RANK_REQUIREMENT = "下一级需角色达到 %d 级",
    REQUIRES_LEVEL = "需要等级 %d",
}

-- Turtle WoW Tab 名称清理
local function CleanTurtleTabName(name)
    if not name then return name end
    local cleaned = string.gsub(name, '^[Zz]+(%u)', '%1')
    return cleaned
end

-- 翻页按钮工厂：vanilla 原生 UI-SpellbookIcon 三态贴图
local function CreatePageButton(parent, direction)
    -- direction: "prev" 或 "next"
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(32)
    btn:SetHeight(32)
    -- 半透明深色底框，做"嵌进去"反差让箭头浮起来
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(TEX .. "interface\\chat_btn_bg.blp")
    bg:SetAllPoints(btn)
    bg:SetVertexColor(0, 0, 0, 0.5)
    -- 1.12 vanilla 客户端原生带 UI-SpellbookIcon-{Prev,Next}Page-*.blp
    local cap = direction == "prev" and "Prev" or "Next"
    btn:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. cap .. "Page-Up")
    btn:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. cap .. "Page-Down")
    btn:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. cap .. "Page-Disabled")
    btn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    return btn
end

local CreateCheckbox = CreatePanelCheckbox

-- 右侧 Tab 名称匹配（坐骑/小伙伴/玩具）—— 全是 Turtle 服务端 SpellTab，内容由服务端提供
local RIGHT_TAB_KINDS = { "MOUNT", "COMPANION", "TOY" }
local function IsRightTabKind(name, kind)
    if not name then return false end
    if kind == "MOUNT"     then return string.find(name, "坐骑") or string.find(name, "坐騎") or string.find(name, "[Mm]ount") end
    if kind == "COMPANION" then return string.find(name, "小伙伴") or string.find(name, "小夥伴") or string.find(name, "[Cc]ompanion") end
    if kind == "TOY"       then return string.find(name, "玩具") or string.find(name, "[Tt]oy") end
end
local function IsRightSideTabName(name)
    for _, k in ipairs(RIGHT_TAB_KINDS) do
        if IsRightTabKind(name, k) then return true end
    end
end

DFUI:NewDefaults("SpellBook", {
    enabled = {true},
    showPassive = {true},
    showRanks = {false},
})

DFUI:NewMod("SpellBook", 5, function()
    -- 1. 透明保活原生技能书：不 Hide，保留在 UIPanel 系统以参与 left 区互斥（与制造面板同机制）
    SoftHideFrame(SpellBookFrame)
    -- 清原生事件与 OnShow/OnHide：避免 vanilla 重复播放 igSpellBookOpen 及无谓的 SpellBookFrame_Update 开销
    SpellBookFrame:UnregisterAllEvents()
    SpellBookFrame:SetScript("OnShow", nil)
    SpellBookFrame:SetScript("OnHide", nil)

    -- 显式隐藏原生法术书子元素，防止残留纹理
    for i = 1, 8 do
        local tab = getglobal("SpellBookSkillLineTab" .. i)
        if tab then tab:Hide() end
    end
    for i = 1, 3 do
        local tab = getglobal("SpellBookFrameTabButton" .. i)
        if tab then tab:Hide() end
    end
    if SpellBookTitleText then SpellBookTitleText:Hide() end
    if SpellBookPageText then SpellBookPageText:Hide() end

    local BUTTONS_PER_PAGE = 12          -- 单页 6 行 × 2 列
    local COLUMN_SPACING = 190           -- 第二列 x=115+190=305（原225，整列左移35）
    local ROW_SPACING = 72               -- 容器 60 高 + 行间隙 12

    -- 2. 创建 PaperDollFrame 外框
    local spellbook = DFUI.CreatePaperDollFrame("DFUI_SpellBookFrame", UIParent, 527, 576, 1)  -- 外框收贴凹槽：宽 550→527(右收13)、高 580→576(下收4)
    spellbook:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -104)
    DFUI.SetWindowLayer(spellbook)
    spellbook:EnableMouse(true)
    spellbook:SetMovable(true)
    spellbook:SetClampedToScreen(true)
    spellbook:RegisterForDrag("LeftButton")
    spellbook:SetScript("OnDragStart", function() spellbook:StartMoving() end)
    spellbook:SetScript("OnDragStop", function() spellbook:StopMovingOrSizing() end)
    spellbook:SetScale(.9)
    local style = DFUI.Typography
    local function bookSize(size) return style.PanelSize(size, spellbook:GetScale()) end

    -- 3a. 凹陷画框（DF retail 风格暗岩石凹槽）——固定尺寸精确包住等比羊皮纸（不拉伸、无缝）
    -- inset 尺寸：游戏内实测逐步收紧贴齐羊皮纸可见纸边（纹理透明边裁掉）→ 504 × 513（右累计收13/下累计收17）
    local inset = DFUI.CreateRetailInset(spellbook, {
        name    = "DFUI_SpellBookInset",
        bg      = "interface\\UI-Background-Rock.blp",  -- 必须 .blp，512² .tga 在 1.12 不加载会露黑
    })
    inset:ClearAllPoints()                               -- 覆盖工厂双锚，改固定尺寸 + TOPLEFT 固定锚
    inset:SetPoint("TOPLEFT", spellbook, "TOPLEFT", 11, -50)  -- 左11/顶50 留白；固定锚不随缩框漂移（与按钮同坐标系）
    inset:SetWidth(504)   -- 右内沿累计收 13px 贴羊皮纸可见右边
    inset:SetHeight(513)  -- 下内沿累计收 17px 贴羊皮纸可见下边（底已离开金属）
    inset:Show()                                         -- 法术书常驻显示，不走 followFrame
    inset.bg:SetVertexColor(0.35, 0.32, 0.28)            -- 暗岩石凹槽底（与天赋/声望 inset 统一）

    -- 3b. 内容承载层：浮在 inset 之上，统一持有法术按钮/翻页/页码
    --（1.12 SetFrameLevel 不递归子 frame，逐个抬层级会漏 iconBtn/cooldown/newGlow，故用统一高层 host）
    local contentHost = CreateFrame("Frame", nil, spellbook)
    contentHost:SetAllPoints(spellbook)
    contentHost:SetFrameLevel(inset:GetFrameLevel() + 2)  -- inset=26 → 28，盖过凹槽底

    -- 3c. 页面纹理（retail DF 10.1，两张拼接）——等比固定尺寸贴 inset 内沿，正好填满（不拉伸）
    -- 纸页合计 513×524，右、下含透明边。按可见区域对齐 504×513 凹槽。
    -- DrawLayer ARTWORK sublevel 2：盖住 inset.bg(BACKGROUND)，露出 edges(ARTWORK,0) + corners(OVERLAY)
    local mainPage = inset:CreateTexture(nil, "ARTWORK")
    mainPage:SetTexture(TEX .. "panels\\spellbook_retail_page1.tga")
    mainPage:SetDrawLayer("ARTWORK", 2)
    mainPage:SetPoint("TOPLEFT", inset, "TOPLEFT", 2, -3)  -- 贴左/顶内沿
    mainPage:SetWidth(472)   -- 等比缩（514→472，比例 0.90 不变）
    mainPage:SetHeight(524)  -- 571→524

    local rightStrip = inset:CreateTexture(nil, "ARTWORK")
    rightStrip:SetTexture(TEX .. "panels\\spellbook_retail_page2.tga")
    rightStrip:SetDrawLayer("ARTWORK", 2)
    rightStrip:SetPoint("TOPLEFT", mainPage, "TOPRIGHT", 0, 0)  -- 紧贴主页右
    rightStrip:SetWidth(41)   -- 等比缩（45→41）
    rightStrip:SetHeight(524)  -- 同步 mainPage

    -- 4. 职业图标 + 标题
    spellbook.portrait:SetDrawLayer("ARTWORK")
    spellbook.portrait:ClearAllPoints()
    spellbook.portrait:SetPoint("CENTER", spellbook.edges[1], "CENTER", .75, -.75)
    spellbook.portrait:SetWidth(56)
    spellbook.portrait:SetHeight(56)
    local function RefreshClassIcon()
        local icon = spellbook.portrait
        local _, playerClass = UnitClass("player")
        local coords = CLASS_ICON_COORDS[playerClass]
        if coords and DFUI.TrySetTexture(icon, TEX .. "ui\\UI-Classes-Circles.tga") then
            icon:SetTexCoord(unpack(coords))
        else
            -- Never show the full atlas while the player's class is pending.
            icon:SetTexture(nil)
            icon:SetTexCoord(0,1,0,1)
            if SetPortraitTexture then SetPortraitTexture(icon,"player") end
        end
    end
    RefreshClassIcon()

    local title = spellbook:CreateFontString(nil, "OVERLAY")
    DFUI.StylePanelTitle(spellbook, title, spellbook:GetScale(), {leftInset=58})
    spellbook.usePanelTabStates = true
    title:SetText(L.TITLE)

    -- 5. 关闭按钮
    DFUI.CreateRedButton(spellbook, "close", function() HideUIPanel(SpellBookFrame) end, spellbook)

    -- OnShow / OnHide 音效
    spellbook:SetScript("OnShow", function()
        RefreshClassIcon()
        PlaySound("igSpellBookOpen")
        spellbook.filtered = nil
        if not spellbook.selectedTabIndex then spellbook:CreateDynamicTabs() end
        spellbook:RebuildActionBindMap()
        if DFUI.InvalidateUnlearnedCache then DFUI:InvalidateUnlearnedCache() end
        spellbook:UpdateSpellDisplay()
    end)
    spellbook:SetScript("OnHide", function()
        if spellbook.filterMenu then spellbook.filterMenu:Hide() end
        if spellbook.hovered then spellbook.hovered:LeaveSpell() end
        spellbook:ClearSearch()
        if spellbook.unplaced and spellbook.bookType == BOOKTYPE_SPELL then
            spellbook.currentPage = spellbook.pages[spellbook.tabNames[spellbook.selectedTabIndex]] or 1
        end
        spellbook.unplaced = false
        spellbook.filtered, spellbook.tabCache = nil, nil
        if spellbook.descriptionWorker then spellbook.descriptionWorker:Reset() end
        spellbook:SetScript("OnUpdate", nil)
        spellbook.dirtySlots = nil
        spellbook.refreshAllBindings = nil
        PlaySound("igSpellBookClose")
    end)

    -- Octo 1.12 的翻页音效名包含两个连续的 i。
    local function TurnPage(delta)
        local page = spellbook.currentPage + delta
        if page < 1 or page > spellbook.maxPages then return end
        PlaySound("igAbiliityPageTurn")
        spellbook.currentPage = page
        spellbook:UpdateSpellDisplay()
    end
    spellbook:EnableMouseWheel(true)
    spellbook:SetScript("OnMouseWheel", function()
        if arg1 ~= 0 then TurnPage(arg1 > 0 and -1 or 1) end
    end)

    -- 6. 过滤状态（用 boolean 变量，不依赖 widget GetChecked）
    local filterShowPassive = DFUI:GetTempDB("SpellBook", "showPassive")
    if filterShowPassive == nil then filterShowPassive = true end
    local filterShowRanks = DFUI:GetTempDB("SpellBook", "showRanks")
    if filterShowRanks == nil then filterShowRanks = false end

    -- 状态初始化
    spellbook.selectedTabIndex = 1
    spellbook.currentPage = 1
    spellbook.maxPages = 1
    spellbook.spellButtons = {}
    spellbook.bookType = BOOKTYPE_SPELL
    spellbook.petTab = nil
    -- 按原始分类名记页，避免技能栏重排后把页码交给另一个分类。
    spellbook.pages = {}
    spellbook.tabNames = {}
    function spellbook:SelectBookPage(index)
        self:ClearSearch()
        self.selectedTabIndex = index
        self.bookType = index == "pet" and BOOKTYPE_PET or BOOKTYPE_SPELL
        self.currentPage = self.pages[self.tabNames[index]] or 1
        if self.bookType == BOOKTYPE_SPELL and self.unplaced then self.currentPage = 1 end
    end

    -- 已学表按原名记最高数字等级，无等级技能沿用 true，兼容原有角色存档。
    -- 由 UpdateSpellDisplay/SPELLS_CHANGED 首次触发时 lazy 建立 → 首次安装时所有 spell 都算"已知"不闪。
    local function BuildKnownSpellSet()
        local set = {}
        for tab = 1, (GetNumSpellTabs() or 0) do
            local _, _, offset, num = GetSpellTabInfo(tab)
            if type(offset) ~= "number" or type(num) ~= "number" then return {} end
            for i = 1, num do
                local n, rank = GetSpellName(offset + i, BOOKTYPE_SPELL)
                if not n then return {} end
                local _, _, level = string.find(rank or "", "(%d+)%s*$")
                set[n] = level and math.max(tonumber(set[n]) or 0, tonumber(level)) or set[n] or true
            end
        end
        return set
    end

    -- 角色级数据不随共享档案、导出串或切换档案流转。
    if type(DFUI_CUR_PROFILE.__spellBook) ~= "table" then DFUI_CUR_PROFILE.__spellBook = {} end
    local charSpells = DFUI_CUR_PROFILE.__spellBook
    local knownSpells = type(charSpells.knownSpells) == "table" and charSpells.knownSpells or nil
    local newSpells = type(charSpells.newSpells) == "table" and charSpells.newSpells or {}
    charSpells.newSpells = newSpells

    local function SameSpellSet(a, b)
        for name in pairs(a) do if not b[name] then return false end end
        for name in pairs(b) do if not a[name] then return false end end
        return true
    end

    -- 仅在法术 API 就绪（扫得到法术）时建立基线；空表/nil 都视为"未建立"。
    -- 关键：ADDON_LOADED 阶段 API 未就绪会建出空集基线，导致随后 SPELLS_CHANGED 把全部法术
    -- 误判为"新学"全部点亮。这里用 next() 判有效，未就绪直接 return 留待下次重试；
    -- 首次成功建立时顺带清空 newSpells（此前累积的都是误判残留，不可信）。
    local function EnsureBaseline()
        if knownSpells and next(knownSpells) then return end
        local set = BuildKnownSpellSet()
        if not set or not next(set) then return end
        knownSpells = set
        newSpells = {}
        -- 旧缓存可能来自同档案的另一角色，仅在法术集合完全相同时保留有效标记。
        local old = DFUI.legacySpellBook
        DFUI.legacySpellBook = nil
        if old and SameSpellSet(set, old.knownSpells) then
            for name in pairs(set) do
                if old.newSpells[name] then newSpells[name] = true end
            end
        end
        charSpells.knownSpells = knownSpells
        charSpells.newSpells = newSpells
    end

    local function ClearNewSpellMark(spellName)
        if spellName and newSpells[spellName] then
            newSpells[spellName] = nil
        end
    end

    -- 实际按钮决定槽位，特别是翻页、姿态和奖励动作条。无原生按钮时按 1.12 页号回退。
    local actionRows = {
        {"ActionButton", 0}, {"MultiBarBottomLeftButton", 60}, {"MultiBarBottomRightButton", 48},
        {"MultiBarRightButton", 24}, {"MultiBarLeftButton", 36},
    }
    local function BindingID(name, rank)
        if not name or name == "" then return end
        if not rank or rank == "" then return name end
        -- 数字等级兼容中英文。初级、熟练等文字副名称必须分别匹配。
        local _, _, level = string.find(rank, "(%d+)%s*$")
        return name .. "\001" .. (level or rank)
    end

    local function MainButton()
        local page = CURRENT_ACTIONBAR_PAGE or 1
        local bonus = GetBonusBarOffset and GetBonusBarOffset() or 0
        if page == 1 and bonus > 0 then
            return "BonusActionButton", ((NUM_ACTIONBAR_PAGES or 6) + bonus - 1) * 12
        end
        return "ActionButton", (page - 1) * 12
    end

    spellbook.actionBindMap = {}
    spellbook.placed, spellbook.placedNames = {}, {}
    local actionNames = {}
    -- 只叠加自己的纹理，不改变动作按钮已有的按下、选中或鼠标高亮状态。
    local marked = {}
    local function MarkAction(button)
        if not button or not button:IsVisible() then return end
        local glow = button.dfuiSpellBookGlow
        if not glow then
            glow = button:CreateTexture(nil, "OVERLAY")
            glow:SetTexture(TEX .. "actionbars\\uiactionbariconframehighlight.tga")
            glow:SetAllPoints(button)
            glow:SetBlendMode("ADD")
            button.dfuiSpellBookGlow = glow
        end
        local color = DFUI:GetTempDB("Bars", "highlightColor")
        if color then glow:SetVertexColor(unpack(color)) else glow:SetVertexColor(1, 0.82, 0) end
        glow:Show()
        marked[glow] = true
    end

    function spellbook:UpdateActionMarks()
        for glow in pairs(marked) do
            glow:Hide()
            marked[glow] = nil
        end
        local btn = self.hovered
        if not btn or not btn.spellIndex or btn.isPassive or btn.isUnlearned then return end
        if btn.bookType == BOOKTYPE_PET then
            if not GetPetActionInfo then return end
            local key = BindingID(btn.spellName, btn.spellRank)
            for i = 1, (NUM_PET_ACTION_SLOTS or 10) do
                local name, rank, _, isToken = GetPetActionInfo(i)
                if name and not isToken and BindingID(name, rank) == key then
                    MarkAction(getglobal("PetActionButton" .. i))
                end
            end
        elseif self.actionButtons then
            for button, key in pairs(self.actionButtons) do
                if key == btn.bindingID or key == btn.bindingFallback then MarkAction(button) end
            end
        end
    end
    function spellbook:RebuildActionBindMap(changed)
        local map, seen, placed, placedNames, buttons, keys = {}, {}, {}, {}, {}, {}
        local ranks = {}
        local scanner = DFUI_Libs.libtipscan:GetScanner("SpellBookActionScan")
        for row, spec in ipairs(actionRows) do
            local prefix, base = spec[1], spec[2]
            if row == 1 then prefix, base = MainButton() end
            local command = DFUI.ActionBindingCommands[prefix]
            for i = 1, 12 do
                local btn = getglobal(prefix .. i)
                local slot = btn and ActionButton_GetPagedID and ActionButton_GetPagedID(btn)
                if type(slot) ~= "number" or slot <= 0 then slot = base + i end
                if not seen[slot] and (not changed or changed[slot]) then
                    actionNames[slot] = nil
                    if HasAction(slot) and not (GetActionText and GetActionText(slot)) then
                        scanner:SetAction(slot)
                        local name, rank = scanner:GetLine(1)
                        actionNames[slot] = BindingID(name, rank)
                    end
                end
                seen[slot] = true
                local key = actionNames[slot]
                -- Placement and key assignment are independent. A rankless
                -- action tooltip cannot identify which rank is missing.
                if key then
                    if btn then buttons[btn] = key end
                    local sep = string.find(key, "\001", 1, true)
                    local baseName = sep and string.sub(key, 1, sep-1) or key
                    if sep and not placed[key] then
                        ranks[baseName] = ranks[baseName] or {}
                        table.insert(ranks[baseName], key)
                    end
                    placed[key], placedNames[baseName] = true, true
                end
                if key then
                    local first, second = GetBindingKey(command .. i)
                    local function add(binding)
                        if not binding or binding == "" then return end
                        local label = GetBindingText and GetBindingText(binding, "KEY_") or binding
                        if not label or label == "" then label = binding end
                        if not map[key] then map[key] = label end
                        local list = keys[key] or {}
                        for _, text in ipairs(list) do if text == label then return end end
                        table.insert(list, label)
                        keys[key] = list
                    end
                    add(first)
                    add(second)
                end
            end
        end
        self.actionBindMap, self.actionButtons, self.actionKeys = map, buttons, keys
        self.placed, self.placedNames, self.placedRanks = placed, placedNames, ranks
    end

    -- A different rank can be intentional. Explain it without showing its key
    -- on the current rank's icon or changing the placement filter.
    local function PlacementHint(btn)
        if btn.bookType ~= BOOKTYPE_SPELL or not btn.spellIndex or btn.isPassive then return end
        local name, id = btn.rawName, btn.bindingID
        if spellbook.placed[id] or spellbook.placed[btn.bindingFallback] then
            if not btn.keyText then
                return "已放入动作条，对应按钮未设置快捷键。", "可在按键设置中为该按钮分配快捷键。"
            end
            return
        end
        if spellbook.placed[name] then return "动作条上有同名技能，无法识别其等级。" end
        local alternatives = spellbook.placedRanks and spellbook.placedRanks[name]
        if not alternatives then
            return "当前动作条上未找到此技能。", "可将技能图标拖到动作条上。未检查宏和其他分页。"
        end
        local labels = {}
        for _, other in ipairs(alternatives) do
            local rank = string.sub(other, string.len(name)+2)
            if tonumber(rank) then rank = rank .. " 级" end
            local keys = spellbook.actionKeys[other]
            table.insert(labels, rank .. " · " .. (keys and table.concat(keys, " / ") or "未设置快捷键"))
        end
        local current = btn.spellRank
        local advice
        if current and current ~= "" then
            local _, _, level = string.find(current, "(%d+)%s*$")
            advice = "当前为 " .. (level and (level .. " 级") or current) .. "。可拖动此图标替换动作条上的技能。"
        end
        return "动作条使用其他等级：" .. table.concat(labels, "，"), advice
    end

    -- 副标题只显示技能信息。动作条位置与快捷键状态留在悬停提示中。
    local function LearnedSubtitle(btn)
        local spell = btn.sourceSpell
        if spell.isPassive then return end
        if spell.variant then return spell.variant end
        local rank = spell.rank
        if rank == "" or rank == "Passive" or rank == "Racial" or rank == "Racial Passive" then rank = nil end
        if spell.nextRankLevel then
            local nextLevel = string.format(L.NEXT_RANK_AT, spell.nextRankLevel)
            local text = rank and (rank .. "  " .. nextLevel) or nextLevel
            if DFUI.MeasureWidth(text, btn.rank) <= COLUMN_SPACING - 70 then return text end
        end
        if btn.bookType ~= BOOKTYPE_SPELL then return rank end
        local tag = btn.category
        if not tag then return rank end
        if not rank then return tag end
        local text = rank .. " · " .. tag
        if DFUI.MeasureWidth(text, btn.rank) <= COLUMN_SPACING - 70 then return text end
        local _, _, number = string.find(rank, "(%d+)%s*$")
        if number then
            local short = number .. "级 · " .. string.gsub(tag, " ", "")
            if DFUI.MeasureWidth(short, btn.rank) <= COLUMN_SPACING - 70 then return short end
        end
        return rank
    end

    local function UpdateLearnedSubtitle(btn)
        local text = LearnedSubtitle(btn)
        if not text then btn.rank:Hide(); return end
        if btn.sourceSpell.nextRankLevel or btn.sourceSpell.variant then
            btn.rank:SetText(text)
        else
            btn.rank:SetText(DFUI.TruncateToWidth(text, COLUMN_SPACING - 70, btn.rank))
        end
        btn.rank:Show()
    end

    local function UpdateBinding(btn)
        local map = spellbook.actionBindMap
        local key = map[btn.bindingID] or map[btn.bindingFallback]
        local bindings = spellbook.actionKeys or {}
        local list = bindings[btn.bindingID] or bindings[btn.bindingFallback]
        btn.keyText = list and table.concat(list, " / ") or key
        btn.placementHint, btn.placementAdvice = PlacementHint(btn)
        if key then
            local compact = string.gsub(string.gsub(key, "MOUSEWHEELUP", "滚上"), "MOUSEWHEELDOWN", "滚下")
            btn.bindKey:SetText(DFUI.TruncateToWidth(compact, 49, btn.bindKey))
            btn.bindKey:Show()
        else
            btn.bindKey:Hide()
        end
    end

    -- 一帧中可能有十几个换槽事件。只扫描变动槽，只刷新当前页的键位。
    local function FlushBindings()
        spellbook:SetScript("OnUpdate", nil)
        local changed = spellbook.dirtySlots
        if spellbook.refreshAllBindings then changed = nil end
        spellbook.dirtySlots, spellbook.refreshAllBindings = nil, nil
        if not spellbook:IsShown() then return end
        spellbook:RebuildActionBindMap(changed)
        if spellbook.unplaced and spellbook.bookType == BOOKTYPE_SPELL then
            spellbook:UpdateSpellDisplay()
            return
        end
        local hovered = spellbook.hovered
        local oldKey, oldHint = hovered and hovered.keyText, hovered and hovered.placementHint
        for _, btn in ipairs(spellbook.spellButtons) do
            if btn:IsShown() then UpdateBinding(btn) end
        end
        if hovered then
            spellbook:UpdateActionMarks()
            if (oldKey ~= hovered.keyText or oldHint ~= hovered.placementHint)
                and GameTooltip:IsOwned(hovered.iconBtn) then hovered:ShowTooltip() end
        end
    end

    -- Octo returns nil for active spells. Only scan on missing or failing API.
    local function ReadPassive(spellIndex, bookType, rank)
        if not spellIndex then return false end
        if IsSpellPassive then
            local ok, passive = pcall(IsSpellPassive, spellIndex, bookType)
            if ok then return passive and passive ~= 0 or false end
        end
        if rank and (string.find(rank, "Passive") or string.find(rank, "被动")) then return true end
        local scanner = DFUI_Libs.libtipscan:GetScanner("SpellPassive")
        scanner:SetSpell(spellIndex, bookType or BOOKTYPE_SPELL)
        if scanner:FindText("被动") then return true end
        if scanner:FindText("Passive") then return true end
        return false
    end

    -- 收集技能数据
    function spellbook:CollectSpells(tabIndex, bookType)
        local spellData = {}
        bookType = bookType or BOOKTYPE_SPELL

        if bookType == BOOKTYPE_PET then
            local hasPetSpells, petToken = HasPetSpells()
            if type(hasPetSpells) == "number" then
                for i = 1, hasPetSpells do
                    local spellName, spellRank = GetSpellName(i, BOOKTYPE_PET)
                    if spellName then
                        table.insert(spellData, {
                            index = i,
                            name = spellName,
                            rank = spellRank,
                            variant = nil,
                            variantRank = 0,
                            texture = GetSpellTexture(i, BOOKTYPE_PET),
                            isPassive = ReadPassive(i, BOOKTYPE_PET, spellRank),
                            isRacial = false,
                            tabIndex = tabIndex
                        })
                    end
                end
            end
        elseif tabIndex then
            local name, texture, offset, numSpells = GetSpellTabInfo(tabIndex)
            if type(offset) ~= "number" or type(numSpells) ~= "number" then return spellData end
            spellData.category = CleanTurtleTabName(name)
            local unlearnedData = DFUI.GetSpellbookUnlearned and DFUI:GetSpellbookUnlearned() or nil
            local names = {}
            for i = 1, numSpells do
                local spellIndex = offset + i
                local spellName, spellRank = GetSpellName(spellIndex, BOOKTYPE_SPELL)
                if spellName then
                    local variant = nil
                    local cleanName = spellName
                    local variantStart, variantEnd = string.find(spellName, "%((.-)%)")
                    if variantStart then
                        variant = string.sub(spellName, variantStart + 1, variantEnd - 1)
                        cleanName = string.sub(spellName, 1, variantStart - 1)
                        -- 去除尾部空白
                        cleanName = string.gsub(cleanName, "%s+$", "")
                    end
                    local variantRank = 3
                    if variant == "Minor" then
                        variantRank = 1
                    elseif variant == "Lesser" then
                        variantRank = 2
                    elseif variant == "Greater" then
                        variantRank = 4
                    elseif variant == "Major" then
                        variantRank = 5
                    end
                    local isRacial = spellRank and string.find(spellRank, "Racial")
                    local duplicate = names[spellName]
                    local id = BindingID(spellName, spellRank)
                    if duplicate then
                        duplicate.bindingFallback = nil
                        if duplicate.bindingID == spellName then duplicate.bindingID = nil end
                        if id == spellName then id = nil end
                    end
                    local entry = {
                        bindingID = id,
                        bindingFallback = not duplicate and spellName or nil,
                        index = spellIndex,
                        name = cleanName,
                        rawName = spellName,
                        rank = spellRank,
                        variant = variant,
                        variantRank = variantRank,
                        texture = GetSpellTexture(spellIndex, BOOKTYPE_SPELL),
                        isPassive = ReadPassive(spellIndex, BOOKTYPE_SPELL, spellRank),
                        isRacial = isRacial,
                        tabIndex = tabIndex,
                        -- 已学法术若有更高未学 rank，标注其所需角色等级
                        nextRankLevel = unlearnedData and unlearnedData.nextRank[cleanName] or nil,
                    }
                    names[spellName] = entry
                    table.insert(spellData, entry)
                end
            end
            -- 追加该 tab 的未学法术（置灰伪记录，index=nil）
            if unlearnedData and unlearnedData.byTab[tabIndex] then
                for _, u in ipairs(unlearnedData.byTab[tabIndex]) do
                    table.insert(spellData, u)
                end
            end
        end
        -- Entries arrive in book order. Fold ranks within each tab only.
        local latest = {}
        for _, spell in ipairs(spellData) do
            if not spell.isUnlearned then
                local name = spell.rawName or spell.name
                spell.searchName = string.lower(name)
                if latest[name] then latest[name].lowerRank = true end
                latest[name] = spell
            end
        end
        return spellData
    end

    -- 7. 创建技能按钮
    local function UpdateAutocast(btn)
        local allowed, enabled
        if btn.bookType == BOOKTYPE_PET and btn.spellIndex and not btn.isPassive and GetSpellAutocast then
            allowed, enabled = GetSpellAutocast(btn.spellIndex, BOOKTYPE_PET)
        end
        if not allowed or allowed == 0 then
            if btn.autoBorder then btn.autoBorder:Hide(); btn.autoGlow:Hide() end
            return
        end
        if not btn.autoBorder then
            local border = btn.iconBtn:CreateTexture(nil, "OVERLAY")
            border:SetTexture("Interface\\Buttons\\UI-AutoCastableOverlay")
            border:SetWidth(80); border:SetHeight(80)
            border:SetPoint("CENTER", btn.iconBtn, "CENTER", 0, 0)
            local glow = CreateFrame("Model", nil, btn.iconBtn)
            glow:SetModel("Interface\\Buttons\\UI-AutoCastButton.mdx")
            glow:SetWidth(48); glow:SetHeight(48)
            glow:SetScale(1.22)
            glow:SetPoint("CENTER", btn.iconBtn, "CENTER", 1, 1)
            btn.autoBorder, btn.autoGlow = border, glow
        end
        btn.autoBorder:Show()
        if enabled and enabled ~= 0 then btn.autoGlow:Show() else btn.autoGlow:Hide() end
    end

    -- Compare all edges in tooltip units. Keep the tooltip off the page when
    -- either side has room, including the protruding category tabs.
    local function PlaceSpellTip(owner)
        local tip = GameTooltip
        local left, right, top = spellbook:GetLeft(), spellbook:GetRight(), owner:GetTop()
        if not left or not right or not top then return end
        local scale = tip:GetEffectiveScale()
        local bookScale = spellbook:GetEffectiveScale() / scale
        local rootScale = UIParent:GetEffectiveScale() / scale
        local sw, sh = UIParent:GetWidth() * rootScale, UIParent:GetHeight() * rootScale
        local w, h = tip:GetWidth(), tip:GetHeight()
        if w <= 0 or h <= 0 or sw <= 0 or sh <= 0 then return end
        left, right = left * bookScale, right * bookScale
        for _, tab in ipairs(spellbook.rightTabs) do
            if tab:IsShown() then right = right + (tab:GetWidth() + 4) * bookScale; break end
        end
        local gap, pad = 10, 6
        local x = right + gap
        local y = top * owner:GetEffectiveScale() / scale - h
        if x + w > sw - pad then
            if left - gap - w >= pad then
                x = left - gap - w
            else
                -- Narrow screen: prefer the edge opposite the hovered entry.
                local iconX = (owner:GetLeft() or 0) * owner:GetEffectiveScale() / scale
                x = iconX < sw / 2 and sw - w - pad or pad
                local rowTop = y + h
                local rowBottom = rowTop - owner:GetHeight() * owner:GetEffectiveScale() / scale
                if rowTop + gap + h <= sh - pad then y = rowTop + gap
                elseif rowBottom - gap - h >= pad then y = rowBottom - gap - h end
            end
        end
        tip:ClearAllPoints()
        tip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT",
            math.max(pad, math.min(x, sw - w - pad)), math.max(pad, math.min(y, sh - h - pad)))
    end

    local SQUARE_GLOW = "Interface\\Buttons\\ButtonHilight-Square"

    local function PassiveSubtitle(spell)
        local text = spell.rank
        if text == "Racial Passive" or text == "Racial" then
            text = L.RACIAL
        elseif not text or text == "" or text == "Passive" or text == L.PASSIVE or text == "被动技能" then
            text = spell.variant
        end
        if not text or text == "" or text == "Passive" or text == "被动技能" then return L.PASSIVE end
        if string.find(text, L.PASSIVE, 1, true) or string.find(text, "Passive", 1, true) then return text end
        return L.PASSIVE .. " · " .. text
    end

    local function SetSpellArt(btn, texture)
        btn.icon:SetTexture(texture or "")
        -- 所有已学技能共用金花纹框。被动只限制操作，保留悬停提示。
        local state = btn.isUnlearned and "unlearned" or "learned"
        if btn.artState == state then return end
        btn.artState = state
        local border = btn.border
        border:ClearAllPoints()
        border:SetWidth(91)
        if btn.isUnlearned then
            border:SetTexCoord(1/256, 71/256, 180/256, 239/256)
            border:SetHeight(77)
            border:SetPoint("CENTER", btn.iconBtn, "CENTER", 1, -4)
        else
            border:SetTexCoord(1/256, 71/256, 113/256, 178/256)
            border:SetHeight(84)
            border:SetPoint("CENTER", btn.iconBtn, "CENTER", 1, 0)
        end
    end

    function spellbook:CreateSpellButton(parent)
        local container = CreateFrame("Frame", nil, parent)
        container:SetWidth(COLUMN_SPACING)
        container:SetHeight(60)

        local iconBtn = CreateFrame("Button", nil, container)
        iconBtn:SetWidth(48)
        iconBtn:SetHeight(48)
        iconBtn:SetPoint("LEFT", container, "LEFT", 5, 5)
        -- Include the label, leaving 5 UI units on either side of the column.
        iconBtn:SetHitRectInsets(0, 58 - COLUMN_SPACING, 0, 0)
        container.iconBtn = iconBtn

        iconBtn.cooldown = CreateFrame("Model", nil, iconBtn, "CooldownFrameTemplate")
        iconBtn.cooldown.dfuiSource = "dfui"
        iconBtn.cooldown:SetAllPoints(iconBtn)

        local icon = iconBtn:CreateTexture(nil, "BORDER")
        icon:SetAllPoints(iconBtn)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        container.icon = icon

        container.border = iconBtn:CreateTexture(nil, "ARTWORK")
        container.border:SetTexture(TEX .. "panels\\spellbook_parts.tga")

        local casting = iconBtn:CreateTexture(nil, "OVERLAY")
        casting:SetAllPoints(iconBtn)
        casting:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        casting:SetBlendMode("ADD")
        casting:Hide()
        container.casting = casting
        function container:SyncCast()
            if self.spellIndex and not self.isPassive and IsCurrentCast
                and IsCurrentCast(self.spellIndex, self.bookType) then casting:Show()
            else casting:Hide() end
        end
        function container:SyncCooldown()
            local start, duration, enable
            if self.spellIndex then
                start, duration, enable = GetSpellCooldown(self.spellIndex, self.bookType)
            end
            CooldownFrame_SetTimer(iconBtn.cooldown, start or 0, duration or 0, enable or 0)
            local color = (self.isUnlearned or enable == 0 or enable == false) and 0.4 or 1
            self.icon:SetVertexColor(color, color, color)
        end

        local highlight = iconBtn:CreateTexture(nil, "OVERLAY")
        highlight:SetTexture(SQUARE_GLOW)
        highlight:SetAllPoints(iconBtn)
        highlight:SetBlendMode("ADD")
        highlight:Hide()
        container.highlight = highlight

        -- Press replaces hover, without moving or enlarging the artwork.
        local pushedFlash = iconBtn:CreateTexture(nil, "OVERLAY")
        pushedFlash:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
        pushedFlash:SetAllPoints(iconBtn)
        pushedFlash:Hide()
        container.pushedFlash = pushedFlash

        -- 新学法术的金色光圈。
        -- （叠层数控制亮度，frame 包让 Show/Hide 联动且层级在最上）
        local newGlow = CreateFrame("Frame", nil, iconBtn)
        newGlow:SetPoint("TOPLEFT", iconBtn, "TOPLEFT", -2, 2)          -- 四周外扩 2px，光圈比图标大一圈
        newGlow:SetPoint("BOTTOMRIGHT", iconBtn, "BOTTOMRIGHT", 2, -2)
        newGlow:SetFrameLevel(iconBtn:GetFrameLevel() + 5)
        for _ = 1, 3 do
            local g = newGlow:CreateTexture(nil, "OVERLAY")
            g:SetTexture(SQUARE_GLOW)
            g:SetAllPoints(newGlow)
            g:SetBlendMode("ADD")
            g:SetVertexColor(1, 0.82, 0)  -- 去蓝染金，与 hover 蓝白拉开区分
            g:SetAlpha(0.8)               -- 总亮度 ≈ 2.4 层，落在 2 层(暗)与 3 层(亮)之间；调此值控亮度
        end
        newGlow:Hide()
        container.newGlow = newGlow

        -- 键位绑定提示（右下角小字，描边方便在任意图标底色上可读）
        local bindKey = container:CreateFontString(nil, "OVERLAY")
        bindKey:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
        bindKey:SetTextColor(1, 1, 0.6)
        bindKey:SetJustifyH("RIGHT")
        bindKey:SetPoint("BOTTOMRIGHT", iconBtn, "BOTTOMRIGHT", -1, 2)
        bindKey:Hide()
        container.bindKey = bindKey

        -- 背板从列内 x=49 开始，止于本列文字右缘，避免跨列压到下一枚图标。
        for layer = 1, 2 do
            local textBg = container:CreateTexture(nil, "BACKGROUND")
            textBg:SetTexture(TEX .. "panels\\spellbook_parts.tga")
            textBg:SetTexCoord(0.31250, 0.96484, 0.37109, 0.52344)
            textBg:SetWidth(COLUMN_SPACING - 54)
            textBg:SetHeight(50)
            textBg:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", -4, -1)
            container["textBg" .. layer] = textBg
        end

        local name = container:CreateFontString(nil, "OVERLAY")
        name:SetFont(style.face, bookSize(style.section))
        name:SetPoint("LEFT", iconBtn, "RIGHT", 12, 8)
        name:SetPoint("RIGHT", container, "RIGHT", -5, 0)
        name:SetJustifyH("LEFT")
        name:SetHeight(18)
        container.name = name

        local passive = container:CreateFontString(nil, "OVERLAY")
        passive:SetFont(style.face, bookSize(style.secondary))
        passive:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
        passive:SetTextColor(0, 0, 0)
        passive:Hide()
        container.passive = passive

        local racial = container:CreateFontString(nil, "OVERLAY")
        racial:SetFont(style.face, bookSize(style.secondary))
        racial:SetText(L.RACIAL)
        racial:SetTextColor(0, 0, 0)
        racial:Hide()
        container.racial = racial

        local rank = container:CreateFontString(nil, "OVERLAY")
        rank:SetFont(style.face, bookSize(style.secondary))
        rank:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
        rank:SetWidth(COLUMN_SPACING - 70)
        rank:SetJustifyH("LEFT")
        rank:SetHeight(14)
        rank:Hide()
        container.rank = rank

        -- DF 10.1 的两层文字底纹常亮。翻页复用按钮时同步重置颜色、阴影和底纹。
        function container:UpdateSpellTextStyle(playerLevel)
            -- 训练师缓存只提供等级门槛，天赋和未知等级不按可训练处理。
            local meetsLevel = not self.talent and self.levelReq and self.levelReq > 0
                and playerLevel and playerLevel >= self.levelReq
            local locked = self.isUnlearned and not meetsLevel
            if locked then
                name:SetTextColor(0.25, 0.12, 0)
                name:SetShadowOffset(0, 0)
                rank:SetTextColor(0.25, 0.12, 0)
            else
                name:SetTextColor(unpack(self.isUnlearned and style.white or style.gold))
                style.Shadow(name)
                rank:SetTextColor(0, 0, 0)
            end
            self.textBg1:SetAlpha(locked and 0 or 1)
            self.textBg2:SetAlpha(locked and 0 or 1)
            return meetsLevel
        end

        function container:UpdateFeedback(pressed)
            local hover = spellbook.hovered == self and not self.isUnlearned
            if hover and not pressed then highlight:Show() else highlight:Hide() end
            if hover and pressed then pushedFlash:Show() else pushedFlash:Hide() end
        end

        function container:LeaveSpell()
            if spellbook.hovered == self then
                spellbook.hovered = nil
                spellbook:UpdateActionMarks()
            end
            self:UpdateFeedback(false)
            if GameTooltip:IsOwned(iconBtn) then GameTooltip:Hide() end
        end

        function container:IsCurrentEntry(locate)
            local pressed = self.pressed
            self.pressed = nil
            if pressed and (pressed.index ~= self.spellIndex or pressed.book ~= self.bookType
                or pressed.name ~= self.rawName or pressed.rank ~= self.spellRank) then
                self:UpdateFeedback(false)
                return false
            end
            if locate and self.isUnlearned then return self.sourceSpell ~= nil end
            if self.isPassive or self.isUnlearned or not self.spellIndex then return false end
            local ok, name, rank = pcall(GetSpellName, self.spellIndex, self.bookType)
            if ok and self.bookType == spellbook.bookType and name and name == self.rawName and rank == self.spellRank then
                return true
            end
            self:LeaveSpell()
            spellbook.filtered = nil
            spellbook:UpdateSpellDisplay()
            return false
        end

        iconBtn:SetScript("OnMouseDown", function()
            container.pressed = {index=container.spellIndex, book=container.bookType,
                name=container.rawName, rank=container.spellRank}
            if container.isPassive or container.isUnlearned then return end
            if arg1 == "RightButton" and container.bookType ~= BOOKTYPE_PET then return end
            container:UpdateFeedback(true)
        end)
        iconBtn:SetScript("OnMouseUp", function() container:UpdateFeedback(false) end)

        iconBtn:SetScript("OnClick", function()
            local locate = arg1 == "RightButton" and container.category and container.bookType == BOOKTYPE_SPELL
            if not container:IsCurrentEntry(locate) then return end
            if locate then
                spellbook:Locate(container.sourceSpell)
                return
            end
            if container.spellIndex and container.bookType then
                if arg1 == "RightButton" then
                    if container.bookType == BOOKTYPE_PET and GetSpellAutocast and ToggleSpellAutocast then
                        local index = container.spellIndex
                        local allowed = GetSpellAutocast(index, BOOKTYPE_PET)
                        if allowed and allowed ~= 0 then
                            ToggleSpellAutocast(index, BOOKTYPE_PET)
                            UpdateAutocast(container)
                        end
                    end
                    return
                end
                if DFUI:InsertSpellLink(container.spellIndex, container.bookType) then return end
                if IsShiftKeyDown() then
                    PickupSpell(container.spellIndex, container.bookType)
                    return
                end
                CastSpell(container.spellIndex, container.bookType)
            end
            ClearNewSpellMark(container.markName)
            if container.newGlow then container.newGlow:Hide() end
        end)

        iconBtn:SetScript("OnDragStart", function()
            if not container:IsCurrentEntry() then return end
            container:LeaveSpell()
            if container.spellIndex and container.bookType then
                PickupSpell(container.spellIndex, container.bookType)
            end
        end)

        iconBtn:SetScript("OnEnter", function()
            if spellbook.hovered and spellbook.hovered ~= container then spellbook.hovered:LeaveSpell() end
            spellbook.hovered = container
            container:UpdateFeedback(false)
            spellbook:UpdateActionMarks()
            container:ShowTooltip()
            ClearNewSpellMark(container.markName)
            if container.newGlow then container.newGlow:Hide() end
        end)
        function container:TalentCost()
            local data = self.talent
            if not data or not data.talentTab then return end
            local tree, _, spent = GetTalentTabInfo(data.talentTab)
            local gap = spent and data.pointsInTree and math.max(0, data.pointsInTree - spent)
            return tree, spent, gap
        end

        function container:ShowTalentRequirements()
            local data = self.talent
            if not data or not data.talentTab then return end
            local tab, index = data.talentTab, data.talentIndex
            local tree, spent, gap = self:TalentCost()
            local unmet
            local function requirement(label, met)
                if met == nil then GameTooltip:AddLine(label .. "（未知）", 1, 0.82, 0)
                elseif met then GameTooltip:AddLine(label, 0.3, 1, 0.3)
                else GameTooltip:AddLine(label, 1, 0.4, 0.4) end
            end
            requirement((tree or "本系") .. "投入 " .. (spent or "?") .. "/" .. (data.pointsInTree or "?"),
                gap and gap == 0)
            local free = UnitCharacterPoints and UnitCharacterPoints("player")
            requirement("可用天赋点 " .. (free or "?"), free and free >= 1)
            if GetTalentPrereqs then
                local requirements = {GetTalentPrereqs(tab, index)}
                local pos = 1
                while requirements[pos] and requirements[pos+1] do
                    local tier, column, complete = requirements[pos], requirements[pos+1], requirements[pos+2]
                    local title = "第" .. tier .. "层第" .. column .. "列"
                    for i = 1, GetNumTalents(tab) do
                        local name, _, row, col = GetTalentInfo(tab, i)
                        if row == tier and col == column and name then title = name; break end
                    end
                    local met = complete and complete ~= 0 or false
                    requirement("前置天赋需满级 · " .. title, met)
                    if not met then unmet = unmet or title end
                    pos = pos + 3
                end
            else requirement("前置天赋", nil) end
            GameTooltip:AddLine("天赋 · " .. (tree or "本系"), .53, .92, .98)
            if unmet then GameTooltip:AddLine("先将" .. unmet .. "加满。", 1, 1, 1, 1) end
            if gap and gap > 0 then
                GameTooltip:AddLine("本系再投 " .. gap .. " 点，留 1 点学习。", 1, 1, 1, 1)
            elseif free == 0 then
                GameTooltip:AddLine("学习此天赋还需 1 个可用天赋点。", 1, 1, 1, 1)
            end
        end
        function container:ShowTooltip()
            if not self.isUnlearned and (not self.spellIndex or not self.bookType) then return end
            local follow = DFUI:GetTempDB("Tooltip", "enabled") and DFUI:GetTempDB("Tooltip", "toolTipMouse")
            GameTooltip:SetOwner(iconBtn, follow and "ANCHOR_RIGHT" or "ANCHOR_NONE")
            if not follow then
                GameTooltip:ClearAllPoints()
                GameTooltip:SetPoint("TOPLEFT", spellbook, "TOPRIGHT", 10, 0)
            end
            if container.isUnlearned then
                -- 未学无 spellIndex，手搓 tooltip：法术名 + 需要等级
                GameTooltip:SetText(container.spellName or "")
                if container.levelReq and container.levelReq > 0 then
                    local level = UnitLevel and UnitLevel("player")
                    local met = level and level >= container.levelReq
                    GameTooltip:AddLine(string.format(L.REQUIRES_LEVEL, container.levelReq), met and 0.3 or 1, met and 1 or 0.4, 0.4)
                end
                if container.talent then container:ShowTalentRequirements()
                else
                    GameTooltip:AddLine("来源 · 已访问的职业训练师", .8, .8, .8)
                    if container.meetsLevel then
                        GameTooltip:AddLine("等级已达标", .53, .92, .98)
                        GameTooltip:AddLine("请到职业训练师处确认能否学习。", 1, 1, 1, 1)
                    end
                end
            else
                GameTooltip:SetSpell(container.spellIndex, container.bookType)
                if container.sourceSpell and container.sourceSpell.nextRankLevel then
                    GameTooltip:AddLine(string.format(L.NEXT_RANK_REQUIREMENT, container.sourceSpell.nextRankLevel), .53, .92, .98, 1)
                end
                if container.keyText then GameTooltip:AddLine("快捷键 · " .. container.keyText, 1, 0.82, 0) end
                if container.placementHint then GameTooltip:AddLine(container.placementHint, .53, .92, .98, 1) end
                if container.placementAdvice then GameTooltip:AddLine(container.placementAdvice, 1, 1, 1, 1) end
            end
            if container.category then
                if container.bookType == BOOKTYPE_SPELL and not container.isPassive then
                    GameTooltip:AddLine("右键定位到原页", .53, .92, .98)
                    local hint = container.isUnlearned and "" or " · 左键施放，拖动放入动作条。"
                    GameTooltip:AddLine(container.category .. hint, 1, 1, 1, 1)
                else
                    GameTooltip:AddLine(container.category, 1, .82, 0)
                end
            end
            GameTooltip:Show()
            if not follow and GameTooltip:IsOwned(iconBtn) then PlaceSpellTip(iconBtn) end
        end

        local function LeaveSpell() container:LeaveSpell() end
        iconBtn:SetScript("OnLeave", LeaveSpell)
        iconBtn:SetScript("OnHide", LeaveSpell)
        iconBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        iconBtn:RegisterForDrag("LeftButton")

        return container
    end

    for i = 1, BUTTONS_PER_PAGE do
        local btn = spellbook:CreateSpellButton(contentHost)
        -- Dragonflight SpellButton1/2 的 ID 为 1/7，先向下读完左列再读右列。
        local row = math.mod(i - 1, BUTTONS_PER_PAGE / 2)
        local col = math.floor((i - 1) / (BUTTONS_PER_PAGE / 2))
        -- 首格 TOPLEFT(115, -75)，COLUMN_SPACING=190 / ROW_SPACING=72 容纳 60 高容器
        btn:SetPoint("TOPLEFT", spellbook, "TOPLEFT", 115 + col * COLUMN_SPACING, -75 - row * ROW_SPACING)
        table.insert(spellbook.spellButtons, btn)
    end

    -- 8. 翻页系统
    local pageText = contentHost:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    pageText:SetTextColor(0.25, 0.12, 0)
    pageText:SetJustifyH("RIGHT")
    pageText:SetPoint("BOTTOMRIGHT", spellbook, "BOTTOMRIGHT", -110, 38)  -- retail 精确
    spellbook.pageText = pageText

    local prevBtn, nextBtn

    -- Only scan learned entries on explicit description searches. Keep this worker
    -- separate from the OnUpdate used to coalesce action slot notifications.
    do
        local worker = CreateFrame("Frame", nil, spellbook)
        spellbook.descriptionWorker = worker
        worker:Hide()
        function worker:Reset()
            self:Hide()
            self.pending, self.pos = {}, 1
        end
        function worker:Queue(spell)
            table.insert(self.pending, spell)
            self:Show()
        end
        local function description(spell)
            local tip = DFUI_Libs.libtipscan:GetScanner("SpellBookDescription")
            tip:SetSpell(spell.index, spellbook.bookType)
            local lines = {}
            for i = 2, tip:NumLines() do
                local left, right = tip:GetLine(i)
                if left then table.insert(lines, left) end
                if right then table.insert(lines, right) end
            end
            return string.lower(table.concat(lines, "\n"))
        end
        worker:SetScript("OnUpdate", function()
            for i = 1, 6 do
                local spell = worker.pending[worker.pos]
                if not spell then
                    worker:Reset()
                    spellbook.cachedQuery = nil
                    spellbook:UpdateSpellDisplay()
                    return
                end
                local ok, text = pcall(description, spell)
                spell.description = ok and text or ""
                worker.pos = worker.pos + 1
            end
        end)
        function spellbook:MatchPriority(spell, name, query)
            if query == "" then return 1 end
            local text = spell.searchName or string.lower(name)
            if text == query then return 1 end
            if string.find(text, query, 1, true) then return 2 end
            if not self.includeDescription or not spell.index then return false end
            if spell.description == nil then worker:Queue(spell); return false end
            if string.find(spell.description, query, 1, true) then return 3 end
        end
    end

    -- Keep original spell indices and never mix the player and pet books.
    function spellbook:GetFilteredSpells()
        local query = self.query or ""
        local pet = self.bookType == BOOKTYPE_PET
        local onlyMissing = not pet and self.unplaced
        if not self.filtered then
            EnsureBaseline()
            self.tabCache = {}
        elseif self.cachedTab == self.selectedTabIndex and self.cachedBook == self.bookType
            and self.cachedPassive == filterShowPassive and self.cachedRanks == filterShowRanks
            and self.cachedQuery == query and self.cachedMissing == onlyMissing
            and (not onlyMissing or self.cachedPlacement == self.placed) then
            return self.filtered
        end

        self.descriptionWorker:Reset()
        -- 《无限》按全名、名称包含、说明分组。组内保持书中顺序，异步说明结果只追加。
        local matches = {{}, {}, {}}
        local future = {}
        self.learnedCount = 0
        local function appendTab(tab)
            if not tab then return end
            local rows = self.tabCache[tab]
            if not rows then
                rows = self:CollectSpells(tab, self.bookType)
                self.tabCache[tab] = rows
            end
            for _, spell in ipairs(rows) do
                local name = spell.rawName or spell.name
                if (filterShowPassive or not spell.isPassive) and (filterShowRanks or not spell.lowerRank)
                    and (not onlyMissing or (not spell.isUnlearned and not spell.isPassive
                        and not self.placed[name] and not self.placed[spell.bindingID]
                        and (filterShowRanks or not self.placedNames[name]))) then
                    local priority = self:MatchPriority(spell, name, query)
                    if priority then
                        if spell.isUnlearned then
                            future[priority] = future[priority] or {}
                            table.insert(future[priority], spell)
                        else
                            self.learnedCount = self.learnedCount + 1
                            table.insert(matches[priority], spell)
                        end
                    end
                end
            end
        end
        if not pet and query ~= "" then
            for i = 1, (GetNumSpellTabs() or 0) do appendTab(i) end
        else
            appendTab(self.selectedTabIndex)
        end
        local results = {}
        for i, group in ipairs(matches) do
            for _, spell in ipairs(group) do table.insert(results, spell) end
            if future[i] then
                for _, spell in ipairs(future[i]) do table.insert(results, spell) end
            end
        end
        self.filtered = results
        self.cachedTab, self.cachedBook = self.selectedTabIndex, self.bookType
        self.cachedPassive, self.cachedRanks = filterShowPassive, filterShowRanks
        self.cachedQuery, self.cachedMissing, self.cachedPlacement = query, onlyMissing, self.placed
        return results
    end

    function spellbook:UpdateSpellDisplay()
        if self.locator then self.locator:Hide() end
        local filteredSpells = self:GetFilteredSpells()
        self:UpdateSearchControls(table.getn(filteredSpells))
        spellbook.maxPages = math.ceil(table.getn(filteredSpells) / BUTTONS_PER_PAGE)
        if spellbook.maxPages < 1 then spellbook.maxPages = 1 end
        if _G.DFUI_SBDBG then
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[SBDBG]|r tab=" .. tostring(spellbook.selectedTabIndex)
                .. " 已学=" .. self.learnedCount
                .. " 未学=" .. (table.getn(filteredSpells) - self.learnedCount)
                .. " 合计=" .. table.getn(filteredSpells) .. " 页=" .. spellbook.maxPages
                .. " 当前页=" .. spellbook.currentPage .. " showRanks=" .. tostring(filterShowRanks))
        end
        if spellbook.currentPage > spellbook.maxPages then
            spellbook.currentPage = spellbook.maxPages
        end

        local key = self.tabNames[self.selectedTabIndex]
        if key and self.query == "" and (self.bookType == BOOKTYPE_PET or not self.unplaced) then
            self.pages[key] = self.currentPage
        end
        SpellBookFrame.bookType = self.bookType
        if self.bookType == BOOKTYPE_SPELL then self.playerTab = key end
        local startIndex = (spellbook.currentPage - 1) * BUTTONS_PER_PAGE + 1
        local playerLevel = UnitLevel("player")
        for i, btn in ipairs(spellbook.spellButtons) do
            local spell = filteredSpells[startIndex + i - 1]
            if spell then
                btn.name:SetText(DFUI.TruncateToWidth(spell.name, COLUMN_SPACING - 70, btn.name))
                btn.spellRank = spell.rank
                btn.spellIndex = spell.index
                btn.bookType = spellbook.bookType
                btn.spellName = spell.name
                btn.rawName = spell.rawName or spell.name
                btn.sourceSpell = spell
                local group = self.tabCache[spell.tabIndex]
                btn.category = self.query ~= "" and group and group.category or nil

                btn.isUnlearned = spell.isUnlearned
                btn.levelReq = spell.levelReq
                btn.talent = spell.isTalent and spell or nil
                btn.meetsLevel = btn:UpdateSpellTextStyle(playerLevel)

                -- Use the original name, including parenthesized variants. Only the highest rank owns the mark.
                btn.markName = spellbook.bookType == BOOKTYPE_SPELL and spell.index
                    and not spell.lowerRank and btn.rawName or nil
                if btn.markName and newSpells[btn.markName] then btn.newGlow:Show()
                else btn.newGlow:Hide() end

                btn.isPassive = spell.isPassive
                -- 主动和被动共用金框，翻页复用时单独恢复悬停强度。
                btn.highlight:SetAlpha(btn.isPassive and .26 or .65)
                btn.bindingID, btn.bindingFallback = spell.bindingID, spell.bindingFallback
                UpdateBinding(btn)

                SetSpellArt(btn, spell.texture)
                btn:SyncCooldown()
                local lastAnchor = btn.name
                btn:SyncCast()
                btn:UpdateFeedback(false)
                UpdateAutocast(btn)
                if spell.isPassive then
                    btn.passive:SetText(DFUI.TruncateToWidth(PassiveSubtitle(spell), COLUMN_SPACING - 70, btn.passive))
                    btn.passive:Show()
                else
                    btn.passive:Hide()
                end
                if spell.isRacial and not spell.isPassive then
                    btn.racial:ClearAllPoints()
                    btn.racial:SetPoint("TOPLEFT", lastAnchor, "BOTTOMLEFT", 0, -3)
                    btn.racial:Show()
                    lastAnchor = btn.racial
                else
                    btn.racial:Hide()
                end
                btn.rank:ClearAllPoints()
                btn.rank:SetPoint("TOPLEFT", lastAnchor, "BOTTOMLEFT", 0, -3)
                if spell.isUnlearned then
                    if not spell.levelReq or spell.levelReq <= 0 then
                        btn.rank:SetText("未学习")
                    elseif spell.isTalent then
                        local _, _, gap = btn:TalentCost()
                        if gap and gap > 0 and playerLevel and playerLevel >= spell.levelReq then
                            btn.rank:SetText("本系还需投入 " .. gap .. " 点")
                        else
                            btn.rank:SetText(string.format(L.LEARN_AT_LEVEL_TALENT, spell.levelReq))
                        end
                    elseif btn.meetsLevel then
                        btn.rank:SetText(L.LEVEL_MET)
                    else
                        btn.rank:SetText(string.format(L.LEARN_AT_LEVEL, spell.levelReq))
                    end
                    btn.rank:Show()
                else
                    UpdateLearnedSubtitle(btn)
                end

                btn:Show()
                if self.hovered == btn then
                    self:UpdateActionMarks()
                    if GameTooltip:IsOwned(btn.iconBtn) then btn:ShowTooltip() end
                end
            else
                if self.hovered == btn then btn:LeaveSpell() end
                btn.sourceSpell, btn.category = nil, nil
                btn.spellIndex = nil
                btn.bookType = nil
                btn.bindingID, btn.bindingFallback = nil, nil
                btn.isPassive = nil
                btn.isUnlearned = nil
                btn.levelReq, btn.talent, btn.meetsLevel = nil, nil, nil
                btn.placementHint, btn.placementAdvice = nil, nil
                btn:Hide()
            end
        end

        pageText:SetText(string.format(L.PAGE_FMT, spellbook.currentPage, spellbook.maxPages))

        if spellbook.currentPage <= 1 then
            prevBtn:Disable()
        else
            prevBtn:Enable()
        end

        if spellbook.currentPage >= spellbook.maxPages then
            nextBtn:Disable()
        else
            nextBtn:Enable()
        end
    end

    -- 9. 动态 Tab 系统（池化复用，避免帧泄漏）
    local tabPool = {}
    local tabPoolSize = 0

    local function ReuseTab(tab, onClick, spacing)
        -- 重新绑定点击回调（闭包需要重新设置）
        tab:SetScript("OnClick", function()
            PlaySound("igCharacterInfoTab")
            if spellbook.selectedTab then
                spellbook.selectedTab:SetSelected(false)
            end
            tab:SetSelected(true)
            spellbook.selectedTab = tab
            if onClick then onClick() end
        end)
        -- 重新定位
        tab:ClearAllPoints()
        local numTabs = table.getn(spellbook.Tabs)
        if numTabs == 0 then
            tab:SetPoint("BOTTOMLEFT", spellbook, "BOTTOMLEFT", 8, -30)
        else
            tab:SetPoint("BOTTOMLEFT", spellbook.Tabs[numTabs], "BOTTOMRIGHT", (spacing or 4), 0)
        end
        tab:SetSelected(false)
        tab:Enable()
        tab:Show()
        table.insert(spellbook.Tabs, tab)
        return tab
    end

    local function AcquireTab(text, onClick, tabWidth, spacing)
        tabPoolSize = tabPoolSize + 1
        local tab = tabPool[tabPoolSize]
        if tab then
            ReuseTab(tab, onClick, spacing)
        else
            tab = spellbook:AddTab(text, onClick, tabWidth, spacing)
            tabPool[tabPoolSize] = tab
            tab:SetScript("OnEnter", function()
                if this.fullLabel ~= this.Text:GetText() then
                    GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
                    GameTooltip:SetText(this.fullLabel)
                    GameTooltip:Show()
                end
            end)
            local function leave()
                if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
            end
            tab:SetScript("OnLeave", leave)
            tab:SetScript("OnHide", leave)
        end
        tab.fullLabel, tab.gap = text, spacing or 4
        return tab
    end

    local function FitTabs()
        local petTab = spellbook.petTab
        local count = table.getn(spellbook.Tabs) - 1
        local room = spellbook:GetWidth() - 24
        for i, tab in ipairs(spellbook.Tabs) do
            if i > 1 and tab:IsShown() then room = room - tab.gap end
        end
        if petTab:IsShown() then room = room - 50 end
        local normal = math.min(90, math.floor(room / math.max(1, count)))
        for _, tab in ipairs(spellbook.Tabs) do
            local width = tab == petTab and 50 or normal
            if tab.fittedName ~= tab.fullLabel or tab:GetWidth() ~= width then
                tab:SetLabel(DFUI.TruncateToWidth(tab.fullLabel, width - 8, tab.Text), width)
                tab.fittedName = tab.fullLabel
            end
        end
    end

    local function ReleaseAllTabs()
        for i = 1, tabPoolSize do
            tabPool[i]:SetSelected(false)
            tabPool[i]:Hide()
        end
        spellbook.Tabs = {}
        spellbook.selectedTab = nil
        tabPoolSize = 0
    end

    function spellbook:CreateDynamicTabs(restoreName)
        local prevSelectedIndex = spellbook.selectedTabIndex
        local prevBookType = spellbook.bookType
        local prevName = restoreName and self.tabNames[prevSelectedIndex]
        self.tabNames = {pet=BOOKTYPE_PET}

        ReleaseAllTabs()

        -- 重新构建右侧 Tab 索引映射（坐骑/小伙伴/玩具 → SpellTab index）
        spellbook.rightTabIndices = { MOUNT = nil, COMPANION = nil, TOY = nil }

        spellbook:SelectRightTab(nil)
        spellbook.firstTabIndex = nil
        local numTabs = GetNumSpellTabs() or 0
        local tabMapping = {}
        for tabIndex = 1, numTabs do
            local name, texture, offset, numSpells = GetSpellTabInfo(tabIndex)
            if type(offset) == "number" and type(numSpells) == "number" and numSpells > 0 and name then
                self.tabNames[tabIndex] = name
                if prevBookType == BOOKTYPE_SPELL and name == prevName then
                    if self.returnTab == self.selectedTabIndex then self.returnTab = tabIndex end
                    prevSelectedIndex = tabIndex
                end
                -- 检查是否是右侧 Tab（坐骑/小伙伴/玩具）
                local rightKind = nil
                for _, k in ipairs(RIGHT_TAB_KINDS) do
                    if IsRightTabKind(name, k) then rightKind = k; break end
                end
                if rightKind then
                    spellbook.rightTabIndices[rightKind] = tabIndex
                else
                    -- 普通底部 Tab
                    name = CleanTurtleTabName(name)
                    name = string.gsub(name, " Combat", "")
                    spellbook.firstTabIndex = spellbook.firstTabIndex or tabIndex
                    local capturedIndex = tabIndex
                    local spacing = 2
                    if tabIndex == 2 then
                        spacing = 10
                    end
                    local tab = AcquireTab(name, function()
                        spellbook:SelectBookPage(capturedIndex)
                        if spellbook.SelectRightTab then spellbook:SelectRightTab(nil) end
                        spellbook:UpdateSpellDisplay()
                    end, 90, spacing)
                    tabMapping[capturedIndex] = tab
                end
            end
        end

        -- 隐藏没有数据的右侧 Tab，并把可见 Tab 紧凑重锚到 -90/-180/-270 槽位
        -- spellbook.rightTabs 创建顺序 = MOUNT/COMPANION/TOY，按 ipairs 遍历天然保持优先级
        if spellbook.rightTabs then
            local Y_SLOTS = { -90, -180, -270 }
            local visibleSlot = 0
            for i, t in ipairs(spellbook.rightTabs) do
                if spellbook.rightTabIndices[t.dfuiKind] then
                    visibleSlot = visibleSlot + 1
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", spellbook, "TOPRIGHT", 0, Y_SLOTS[visibleSlot])
                    t:Show()
                else
                    t:Hide()
                end
            end
        end

        local hasPetSpells, petToken = HasPetSpells()
        local petTabText = L.PET
        if petToken then
            local petTypeName = getglobal("PET_TYPE_" .. petToken)
            if petTypeName then
                petTabText = petTypeName
            end
        end

        spellbook.petTab = AcquireTab(petTabText, function()
            spellbook:SelectBookPage("pet")
            if spellbook.SelectRightTab then spellbook:SelectRightTab(nil) end
            spellbook:UpdateSpellDisplay()
        end, 50, 10)

        spellbook:UpdatePetTab()

        -- 恢复之前选中的标签页，找不到则回退到第一个
        if prevName and self.tabNames[prevSelectedIndex] ~= prevName then
            prevSelectedIndex = nil
            self.returnPage, self.returnTab = nil, nil
        end
        local restored = false
        if prevBookType == BOOKTYPE_PET and spellbook.petTab:IsShown() then
            spellbook.petTab:SetSelected(true)
            spellbook.selectedTab = spellbook.petTab
            spellbook.bookType = BOOKTYPE_PET
            spellbook.selectedTabIndex = "pet"
            restored = true
        elseif prevBookType == BOOKTYPE_SPELL and type(prevSelectedIndex) == "number" and tabMapping[prevSelectedIndex] then
            tabMapping[prevSelectedIndex]:SetSelected(true)
            spellbook.selectedTab = tabMapping[prevSelectedIndex]
            spellbook.bookType = BOOKTYPE_SPELL
            spellbook.selectedTabIndex = prevSelectedIndex
            restored = true
        elseif (prevBookType == BOOKTYPE_SPELL) and type(prevSelectedIndex) == "number" and not tabMapping[prevSelectedIndex] then
            -- 之前停在右侧 Tab（已被过滤出底部 Tab），bookType 仍是 BOOKTYPE_SPELL
            -- 检查 prevSelectedIndex 是否对应某个右侧 kind，并恢复右侧 Tab 视觉
            local sideName = self.tabNames[prevSelectedIndex]
            if sideName and spellbook.rightTabs then
                for _, k in ipairs(RIGHT_TAB_KINDS) do
                    if IsRightTabKind(sideName, k) and spellbook.rightTabIndices[k] then
                        spellbook.bookType = BOOKTYPE_SPELL
                        spellbook.selectedTabIndex = spellbook.rightTabIndices[k]
                        for ridx, rtab in ipairs(spellbook.rightTabs) do
                            if rtab.dfuiKind == k then
                                spellbook:SelectRightTab(ridx)
                                break
                            end
                        end
                        restored = true
                        break
                    end
                end
            end
        end

        if not restored then
            spellbook.selectedTabIndex = spellbook.firstTabIndex
            spellbook.selectedTab = tabMapping[spellbook.firstTabIndex]
            if spellbook.selectedTab then spellbook.selectedTab:SetSelected(true) end
            spellbook.bookType = BOOKTYPE_SPELL
            spellbook.currentPage = 1
        end
    end

    function spellbook:UpdatePetTab()
        if not spellbook.petTab then return end
        local hasPet, token = HasPetSpells()
        if type(hasPet) == "number" and hasPet > 0 then
            spellbook.petTab.fullLabel = (token and getglobal("PET_TYPE_" .. token)) or L.PET
            spellbook.petTab:Show()
        else
            spellbook.petTab:Hide()
            self.pages[BOOKTYPE_PET] = nil
            -- 如果当前正在查看宠物标签，切回第一个法术标签
            if spellbook.bookType == BOOKTYPE_PET then
                spellbook:ClearSearch()
                spellbook.petTab:SetSelected(false)
                spellbook.selectedTab = spellbook.firstTabIndex and spellbook.Tabs[1]
                if spellbook.selectedTab then spellbook.selectedTab:SetSelected(true) end
                spellbook.selectedTabIndex = spellbook.firstTabIndex
                spellbook.bookType = BOOKTYPE_SPELL
                spellbook.currentPage = 1
            end
        end
        FitTabs()
    end

    prevBtn = CreatePageButton(contentHost, "prev")
    prevBtn:SetPoint("BOTTOMRIGHT", spellbook, "BOTTOMRIGHT", -66, 26)  -- retail 精确
    prevBtn:SetScript("OnClick", function() TurnPage(-1) end)

    nextBtn = CreatePageButton(contentHost, "next")
    nextBtn:SetPoint("BOTTOMRIGHT", spellbook, "BOTTOMRIGHT", -31, 26)  -- retail 精确
    nextBtn:SetScript("OnClick", function() TurnPage(1) end)

    -- 标题下方的工具行。搜索保留当前标签和原始页码。
    spellbook.query = ""
    local searchTrim = CreateFrame("Frame", nil, spellbook)
    searchTrim:SetFrameLevel(spellbook:GetFrameLevel() + 4)
    searchTrim:SetWidth(230)
    searchTrim:SetHeight(20)
    local search = DFUI.tools.CreateEditBox(searchTrim, 225, 20, nil, nil, 64)
    spellbook.searchBox = search
    search:SetBackdrop(nil)
    search:SetPoint("RIGHT", searchTrim, "RIGHT", 0, 0)
    search:SetFrameLevel(spellbook:GetFrameLevel() + 5)
    local hint, clear = DFUI.StylePanelSearch(search, bookSize(style.body))

    search:SetScript("OnEnter", function()
        DFUI.tools.ShowPanelTip(this, "ANCHOR_RIGHT", "搜索技能",
            "默认按名称搜索。", "在“筛选”中勾选“同时搜索技能说明”可查找已学技能的效果。",
            "未学技能来自已访问的职业训练师及天赋树，可能不完整。")
    end)
    search:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
    search:SetScript("OnHide", DFUI.tools.LeavePanelTip)

    -- 同一个菜单承载显示偏好、临时筛选和搜索范围。勾选后立即刷新，允许连续多选。
    do
        -- DF 10.1 ProfessionsRecipeList：搜索框与 90×20 的 UIResettableDropdownButton 相隔 4。
        local art = TEX .. "panels\\spellbook_filter_"
        local toggle = CreateFrame("Button", nil, spellbook)
        toggle:SetFrameLevel(spellbook:GetFrameLevel() + 5)
        toggle:SetWidth(90); toggle:SetHeight(20)
        toggle:SetPoint("TOPRIGHT", spellbook, "TOPRIGHT", -32, -26)
        searchTrim:SetPoint("RIGHT", toggle, "LEFT", -4, 0)
        spellbook.filterButton = toggle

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
        label:SetFont(style.face, bookSize(style.body), "")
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

        local cover = CreateFrame("Button", nil, spellbook)
        cover:Hide()
        cover:SetAllPoints(UIParent)
        DFUI.SetWindowLayer(cover, "SpellFilter")
        cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        spellbook.filterMenu = cover
        local menu = DFUI.CreateRetailInset(cover, {levelOffset=2, shade={height=26}})
        menu:ClearAllPoints()
        menu:SetPoint("TOPRIGHT", toggle, "BOTTOMRIGHT", 0, -3)
        menu:SetWidth(210)
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        menu.bg:SetVertexColor(0.48, 0.45, 0.41)
        menu:Show()

        local function heading(text, y)
            local label = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            label:SetFont(style.face, bookSize(style.section), "")
            label:SetTextColor(unpack(style.gold))
            style.Shadow(label)
            label:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, y)
            label:SetText(text)
            return label
        end
        heading("技能显示", -12)
        local scope = heading("搜索范围", -121)
        local divider = menu:CreateTexture(nil, "BORDER")
        divider:SetTexture("Interface\\Buttons\\WHITE8X8")
        divider:SetVertexColor(0.76, 0.61, 0.37, 0.38)
        divider:SetHeight(1)
        divider:SetWidth(182)

        local leave = DFUI.tools.LeavePanelTip
        local function option(text, y, tip, apply, action, note)
            local cb = CreateCheckbox(menu, text, bookSize(style.body))
            cb:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, y)
            DFUI.tools.CheckboxArea(cb,6,166,3)
            cb:SetScript("OnEnter", function()
                DFUI.tools.ShowPanelTip(cb, "ANCHOR_LEFT", text, tip, action, note)
            end)
            cb:SetScript("OnLeave", leave)
            cb:SetScript("OnHide", leave)
            cb:SetScript("OnClick", function()
                local enabled = apply()
                PlaySound(enabled and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
                spellbook:UpdateSpellDisplay()
            end)
            return cb
        end
        local passive = option(L.SHOW_PASSIVE, -33, "显示不需要主动施放的技能。", function()
            filterShowPassive = not filterShowPassive
            DFUI:SetTempDB("SpellBook", "showPassive", filterShowPassive)
            spellbook.currentPage = 1
            return filterShowPassive
        end)
        local ranks = option(L.SHOW_RANKS, -59, "展开同名法术的所有等级。关闭后只显示最高等级。", function()
            filterShowRanks = not filterShowRanks
            DFUI:SetTempDB("SpellBook", "showRanks", filterShowRanks)
            spellbook.currentPage = 1
            return filterShowRanks
        end)
        local missing = option("未放入动作条", -85,
            "只显示尚未放入动作条的主动技能。", function()
            spellbook.unplaced = not spellbook.unplaced
            spellbook.currentPage = 1
            if not spellbook.unplaced and spellbook.query == "" then
                spellbook.currentPage = spellbook.pages[spellbook.tabNames[spellbook.selectedTabIndex]] or 1
            end
            return spellbook.unplaced
        end, "检查当前主动作条（含当前姿态）和四条附加动作条。", "已放入的技能即使未设置快捷键也会排除。未检查宏和其他分页。")
        local desc = option("同时搜索技能说明", -142,
            "搜索时也匹配已学技能的提示文字。例如，输入“减速”可以找到说明中含有“减速”的技能。", function()
            spellbook.includeDescription = not spellbook.includeDescription
            if spellbook.query ~= "" then
                spellbook.cachedQuery = nil
                spellbook.currentPage = 1
            end
            return spellbook.includeDescription
        end)
        spellbook.missingCheckbox, spellbook.descCheck = missing, desc
        local reset = CreateFrame("Button", nil, toggle)
        reset:SetWidth(23); reset:SetHeight(23)
        -- 右侧预留 32，重置键 23 + 间距 4，避免覆盖展开箭头。
        reset:SetPoint("LEFT", toggle, "RIGHT", 4, 0)
        reset:SetNormalTexture(art .. "reset.tga")
        local resetGlow = reset:CreateTexture(nil, "HIGHLIGHT")
        resetGlow:SetTexture(art .. "reset.tga")
        resetGlow:SetAllPoints(reset)
        resetGlow:SetBlendMode("ADD")
        resetGlow:SetAlpha(0.4)
        reset:SetScript("OnEnter", function()
            DFUI.tools.ShowPanelTip(reset, "ANCHOR_RIGHT", "恢复默认筛选", "保留当前搜索词。")
        end)
        reset:SetScript("OnLeave", leave)
        reset:SetScript("OnHide", leave)
        reset:SetScript("OnClick", function()
            filterShowPassive, filterShowRanks = true, false
            DFUI:SetTempDB("SpellBook", "showPassive", true)
            DFUI:SetTempDB("SpellBook", "showRanks", false)
            spellbook.includeDescription, spellbook.unplaced = false, false
            spellbook.cachedQuery, spellbook.currentPage = nil, 1
            spellbook:UpdateSpellDisplay()
        end)
        spellbook.filterReset = reset

        toggle:SetScript("OnEnter", function()
            DFUI.tools.ShowPanelTip(toggle, "ANCHOR_RIGHT", "技能筛选", "调整技能显示和搜索范围。")
        end)
        toggle:SetScript("OnMouseDown", function() face(true) end)
        toggle:SetScript("OnMouseUp", function() face(false) end)
        toggle:SetScript("OnLeave", function() leave(); face(false) end)
        toggle:SetScript("OnHide", function() leave(); face(false) end)
        cover:SetScript("OnClick", function() cover:Hide() end)
        -- 与背包菜单一致，只在展开期间消费 Esc，不影响其他窗口的关闭逻辑。
        local escape, previous
        cover:SetScript("OnHide", function()
            if _G.ToggleGameMenu == escape then _G.ToggleGameMenu = previous end
            reset:SetParent(toggle)
        end)
        toggle:SetScript("OnClick", function()
            leave()
            if cover:IsShown() then cover:Hide(); return end
            search:ClearFocus()
            if spellbook.hovered then spellbook.hovered:LeaveSpell() end
            local prior = _G.ToggleGameMenu
            previous = prior
            escape = function(clicked)
                if cover:IsShown() then cover:Hide()
                elseif prior then return prior(clicked) end
            end
            _G.ToggleGameMenu = escape
            -- 菜单展开时重置叉需要在全屏点击遮罩上方。
            reset:SetParent(cover)
            cover:Show()
        end)

        function spellbook:SyncFilters()
            local pet = self.bookType == BOOKTYPE_PET
            if menu.pet ~= pet then
                menu.pet = pet
                local shift = pet and 26 or 0
                menu:SetHeight(175 - shift)
                if pet then missing:Hide() else missing:Show() end
                divider:ClearAllPoints()
                divider:SetPoint("TOP", menu, "TOP", 0, -111 + shift)
                scope:ClearAllPoints()
                scope:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -121 + shift)
                desc:ClearAllPoints()
                desc:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -142 + shift)
            end
            passive:SetChecked(filterShowPassive)
            ranks:SetChecked(filterShowRanks)
            missing:SetChecked(self.unplaced or false)
            desc:SetChecked(self.includeDescription or false)
            local onlyMissing = not pet and self.unplaced
            if not filterShowPassive or filterShowRanks or onlyMissing or self.includeDescription then
                reset:Show()
            else
                reset:Hide()
            end
        end
    end

    local empty = DFUI.CreatePanelNotice(contentHost, spellbook:GetScale(), true)
    empty:SetPoint("CENTER", spellbook, "CENTER", 36, 0)
    function spellbook:UpdateSearchControls(count)
        local pet = self.bookType == BOOKTYPE_PET
        self:SyncFilters()
        if self.includeDescription then
            hint:SetText(pet and "搜索宠物技能及说明" or "搜索全部分类及技能说明")
        else hint:SetText(pet and "搜索宠物技能" or "搜索全部分类") end
        if self.query == "" then hint:Show(); clear:Hide() else hint:Hide(); clear:Show() end
        if count == 0 and (self.query ~= "" or (not pet and self.unplaced) or not filterShowPassive) then
            if self.descriptionWorker:IsShown() then
                empty:Display("正在搜索技能说明…")
            elseif self.query ~= "" then
                empty:Display(pet and "没有匹配的宠物技能" or "没有匹配的技能",
                    "点搜索框内的 × 清空关键词，保留筛选。")
            elseif not pet and self.unplaced then
                empty:Display("没有符合条件的主动技能", "打开“筛选”，取消“未放入动作条”。")
            else
                empty:Display("当前筛选下没有技能", "打开“筛选”，勾选“显示被动技能”。")
            end
            pageText:Hide()
        else
            empty:Hide()
            pageText:Show()
        end
    end

    function spellbook:ClearSearch(keepFocus)
        if self.returnTab == self.selectedTabIndex and self.returnPage then self.currentPage = self.returnPage end
        self.returnPage, self.returnTab, self.query = nil, nil, ""
        if search:GetText() ~= "" then search:SetText("") end
        if not keepFocus then search:ClearFocus() end
    end
    -- Right-click a player search result to reveal the original slot.
    -- Pet right-click remains reserved for autocast.
    function spellbook:Locate(entry)
        if not entry or self.bookType ~= BOOKTYPE_SPELL or not entry.tabIndex then return end
        self:ClearSearch()
        self.unplaced = false
        self.selectedTabIndex = entry.tabIndex
        self:CreateDynamicTabs()
        local rows = self:GetFilteredSpells()
        local position
        for i, item in ipairs(rows) do
            if item == entry then position = i; break end
        end
        self.currentPage = position and math.ceil(position/BUTTONS_PER_PAGE) or 1
        self:UpdateSpellDisplay()
        if not position then return end
        local cell = self.spellButtons[math.mod(position-1,BUTTONS_PER_PAGE)+1]
        if not self.locator then
            local pulse = CreateFrame("Frame", nil, contentHost)
            local glow = pulse:CreateTexture(nil, "OVERLAY")
            glow:SetAllPoints(pulse)
            glow:SetTexture(SQUARE_GLOW)
            glow:SetBlendMode("ADD")
            glow:SetVertexColor(1,0.82,0.35)
            pulse:SetScript("OnUpdate", function()
                local remaining = pulse.untilTime-GetTime()
                if remaining <= 0 then pulse:Hide()
                else pulse:SetAlpha(math.min(1,remaining*1.8)) end
            end)
            self.locator = pulse
        end
        local pulse = self.locator
        pulse:ClearAllPoints()
        pulse:SetAllPoints(cell.iconBtn)
        pulse:SetFrameLevel(cell.iconBtn:GetFrameLevel()+1)
        pulse.untilTime = GetTime()+1.3
        pulse:SetAlpha(1)
        pulse:Show()
    end

    local function ClearAndRefresh()
        spellbook:ClearSearch()
        spellbook:UpdateSpellDisplay()
    end
    clear:SetScript("OnClick", ClearAndRefresh)
    search:SetScript("OnEscapePressed", ClearAndRefresh)
    search:SetScript("OnTextChanged", function()
        local query = string.lower(search:GetText() or "")
        if query == spellbook.query then return end
        if query == "" then
            spellbook:ClearSearch(true)
        else
            if spellbook.query == "" then
                spellbook.returnPage, spellbook.returnTab = spellbook.currentPage, spellbook.selectedTabIndex
            end
            spellbook.query = query
            spellbook.currentPage = 1
        end
        spellbook:UpdateSpellDisplay()
    end)

    -- 9b. 右侧收藏 Tab（坐骑/小伙伴/玩具）—— 复用底部金属 Tab 素材，旋转 90° 做成竖向
    spellbook.rightTabs = {}
    spellbook.selectedRightTab = nil

    function spellbook:SelectRightTab(idx)
        for i, t in ipairs(spellbook.rightTabs) do
            t:SetSelected(i == idx)
        end
        if idx then
            spellbook.selectedRightTab = spellbook.rightTabs[idx]
        else
            spellbook.selectedRightTab = nil
        end
    end

    -- 复用底部金属 Tab 素材，用 8-arg SetTexCoord 做 90° 旋转
    local tabsPath = TEX .. "interface\\uiframetabs.blp"

    local function CreateVerticalSideTab(text, kind)
        if not text or text == "" then return nil end
        local tab = CreateFrame("Button", nil, spellbook)
        local TAB_W, TAB_H = 36, 90
        tab:SetWidth(TAB_W); tab:SetHeight(TAB_H)
        tab.dfuiKind = kind

        -- top-cap：横向 right 素材 + 90° CW + 180° = 90° CCW（用户调试结论）
        local topCap = tab:CreateTexture(nil, "BACKGROUND")
        topCap:SetTexture(tabsPath); topCap:SetWidth(TAB_W); topCap:SetHeight(36)
        topCap:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, 0)
        topCap:SetTexCoord(0.59375, 0.667969,  0.015625, 0.667969,  0.59375, 0.808594,  0.015625, 0.808594)

        -- bot-cap：横向 left 素材（圆角 BL）+ 90° CCW → 圆角落在 BR
        -- 8-arg: ULx ULy LLx LLy URx URy LRx LRy = uMax,vMin  uMin,vMin  uMax,vMax  uMin,vMax
        local botCap = tab:CreateTexture(nil, "BACKGROUND")
        botCap:SetTexture(tabsPath); botCap:SetWidth(TAB_W); botCap:SetHeight(36)
        botCap:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
        botCap:SetTexCoord(0.5625, 0.816406,  0.015625, 0.816406,  0.5625, 0.957031,  0.015625, 0.957031)

        -- middle：竖向拉伸的中段（+ 180°）
        local midSeg = tab:CreateTexture(nil, "BACKGROUND")
        midSeg:SetTexture(tabsPath); midSeg:SetWidth(TAB_W)
        midSeg:SetPoint("TOPLEFT", topCap, "BOTTOMLEFT", 0, 0)
        midSeg:SetPoint("BOTTOMRIGHT", botCap, "TOPRIGHT", 0, 0)
        midSeg:SetTexCoord(0.015625, 0.175781,  0, 0.175781,  0.015625, 0.316406,  0, 0.316406)

        -- 选中态：宽度 +3 表现为右侧伸出（动画效果），相当于横向 Tab 的高度 +3
        local topCapSel = tab:CreateTexture(nil, "BACKGROUND")
        topCapSel:SetTexture(tabsPath); topCapSel:SetWidth(TAB_W + 3); topCapSel:SetHeight(36)
        topCapSel:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, 0)
        topCapSel:SetTexCoord(0.59375, 0.324219,  0.015625, 0.324219,  0.59375, 0.488281,  0.015625, 0.488281)
        topCapSel:Hide()

        local botCapSel = tab:CreateTexture(nil, "BACKGROUND")
        botCapSel:SetTexture(tabsPath); botCapSel:SetWidth(TAB_W + 3); botCapSel:SetHeight(36)
        botCapSel:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
        botCapSel:SetTexCoord(0.5625, 0.496094,  0.015625, 0.496094,  0.5625, 0.660156,  0.015625, 0.660156)
        botCapSel:Hide()

        local midSegSel = tab:CreateTexture(nil, "BACKGROUND")
        midSegSel:SetTexture(tabsPath); midSegSel:SetWidth(TAB_W)
        midSegSel:SetPoint("TOPLEFT", topCapSel, "BOTTOMLEFT", 0, 0)
        midSegSel:SetPoint("BOTTOMRIGHT", botCapSel, "TOPRIGHT", 0, 0)
        midSegSel:SetTexCoord(0.015625, 0.00390625,  0, 0.00390625,  0.015625, 0.167969,  0, 0.167969)
        midSegSel:Hide()

        -- Hover 高亮（叠加同款顶/底 cap）
        local hlTop = tab:CreateTexture(nil, "HIGHLIGHT")
        hlTop:SetTexture(tabsPath); hlTop:SetWidth(TAB_W); hlTop:SetHeight(36)
        hlTop:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, 0)
        hlTop:SetTexCoord(0.59375, 0.667969,  0.015625, 0.667969,  0.59375, 0.808594,  0.015625, 0.808594)
        hlTop:SetBlendMode("ADD"); hlTop:SetAlpha(0.4)

        local hlBot = tab:CreateTexture(nil, "HIGHLIGHT")
        hlBot:SetTexture(tabsPath); hlBot:SetWidth(TAB_W); hlBot:SetHeight(36)
        hlBot:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
        hlBot:SetTexCoord(0.5625, 0.816406,  0.015625, 0.816406,  0.5625, 0.957031,  0.015625, 0.957031)
        hlBot:SetBlendMode("ADD"); hlBot:SetAlpha(0.4)

        local hlMid = tab:CreateTexture(nil, "HIGHLIGHT")
        hlMid:SetTexture(tabsPath); hlMid:SetWidth(TAB_W)
        hlMid:SetPoint("TOPLEFT", hlTop, "BOTTOMLEFT", 0, 0)
        hlMid:SetPoint("BOTTOMRIGHT", hlBot, "TOPRIGHT", 0, 0)
        hlMid:SetTexCoord(0.015625, 0.175781,  0, 0.175781,  0.015625, 0.316406,  0, 0.316406)
        hlMid:SetBlendMode("ADD"); hlMid:SetAlpha(0.4)

        -- 竖排文字（按 UTF-8 切字符，加 \n 排成竖列）
        local label = tab:CreateFontString(nil, "BORDER", "GameFontNormalSmall")
        label:SetPoint("CENTER", tab, "CENTER", -3, 0)
        label:SetWidth(28)
        label:SetJustifyH("CENTER")

        local stacked = ""
        local i = 1
        while i <= string.len(text) do
            local b = string.byte(text, i)
            local clen = 1
            if b >= 240 then clen = 4
            elseif b >= 224 then clen = 3
            elseif b >= 192 then clen = 2
            end
            local ch = string.sub(text, i, i + clen - 1)
            if stacked == "" then stacked = ch else stacked = stacked .. "\n" .. ch end
            i = i + clen
        end
        label:SetText(stacked)
        label:SetTextColor(1, 0.82, 0)
        tab.Text = label

        function tab:SetSelected(selected)
            local alpha = selected and 0 or .4
            hlTop:SetAlpha(alpha)
            hlMid:SetAlpha(alpha)
            hlBot:SetAlpha(alpha)
            if selected then
                topCap:Hide(); midSeg:Hide(); botCap:Hide()
                topCapSel:Show(); midSegSel:Show(); botCapSel:Show()
                label:SetTextColor(1, 1, 1)
            else
                topCap:Show(); midSeg:Show(); botCap:Show()
                topCapSel:Hide(); midSegSel:Hide(); botCapSel:Hide()
                label:SetTextColor(1, 0.82, 0)
            end
        end
        tab:SetSelected(false)

        return tab
    end

    -- 右侧 Tab 创建包 pcall，万一某个 API 在 1.12 不可用，至少法术书本体能加载
    local ok, err = pcall(function()
        local rightTabSpecs = {
            { text = L.MOUNT,     kind = "MOUNT",     y = -90  },
            { text = L.COMPANION, kind = "COMPANION", y = -180 },
            { text = L.TOY,       kind = "TOY",       y = -270 },
        }
        for i, spec in ipairs(rightTabSpecs) do
            local tab = CreateVerticalSideTab(spec.text, spec.kind)
            tab:SetPoint("TOPLEFT", spellbook, "TOPRIGHT", 0, spec.y)

            local capturedIndex = i
            local capturedKind = spec.kind
            tab:SetScript("OnClick", function()
                local tabIdx = spellbook.rightTabIndices and spellbook.rightTabIndices[capturedKind]
                if not tabIdx then
                    if DEFAULT_CHAT_FRAME then
                        DEFAULT_CHAT_FRAME:AddMessage(L.ERR_PREFIX .. string.format(L.ERR_NO_RIGHT_TAB, spec.text))
                    end
                    return
                end
                PlaySound("igCharacterInfoTab")
                if spellbook.selectedTab then
                    spellbook.selectedTab:SetSelected(false)
                    spellbook.selectedTab = nil
                end
                spellbook:SelectBookPage(tabIdx)
                spellbook:SelectRightTab(capturedIndex)
                spellbook:UpdateSpellDisplay()
            end)
            table.insert(spellbook.rightTabs, tab)
        end
    end)
    if not ok and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(L.ERR_PREFIX_RED .. L.ERR_RIGHT_TAB_FAIL .. tostring(err))
    end

    EnsureBaseline()
    spellbook:CreateDynamicTabs()
    spellbook:Hide()

    -- 10. 事件注册
    spellbook:RegisterEvent("CHARACTER_POINTS_CHANGED")
    spellbook:RegisterEvent("UNIT_LEVEL")
    spellbook:RegisterEvent("CURRENT_SPELL_CAST_CHANGED")
    spellbook:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    spellbook:RegisterEvent("PET_BAR_UPDATE")
    spellbook:RegisterEvent("UNIT_PET")
    spellbook:RegisterEvent("SPELLS_CHANGED")
    spellbook:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    spellbook:RegisterEvent("UPDATE_BINDINGS")
    spellbook:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
    spellbook:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    spellbook:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    spellbook:RegisterEvent("PLAYER_ENTERING_WORLD")
    spellbook:SetScript("OnEvent", function()
        if event=="PLAYER_ENTERING_WORLD" then RefreshClassIcon() return end
        if event == "SPELL_UPDATE_COOLDOWN" or event == "CURRENT_SPELL_CAST_CHANGED" then
            if not spellbook:IsShown() then return end
            for _, btn in ipairs(spellbook.spellButtons) do
                if btn.spellIndex and btn:IsShown() then
                    if event == "SPELL_UPDATE_COOLDOWN" then btn:SyncCooldown() else btn:SyncCast() end
                end
            end
        elseif event == "UNIT_LEVEL" then
            if arg1 == "player" and spellbook:IsShown() then spellbook:UpdateSpellDisplay() end
        elseif event == "CHARACTER_POINTS_CHANGED" then
            spellbook.filtered = nil
            if DFUI.InvalidateUnlearnedCache then DFUI:InvalidateUnlearnedCache() end
            if spellbook:IsShown() then spellbook:UpdateSpellDisplay() end
        elseif event == "SPELLS_CHANGED" then
            spellbook.filtered = nil
            if DFUI.InvalidateUnlearnedCache then DFUI:InvalidateUnlearnedCache() end
            -- diff 出新学的 spell name 加入 newSpells；首次（基线尚未有效建立）只建立基线不闪
            if not (knownSpells and next(knownSpells)) then
                EnsureBaseline()
            else
                local currentSet = BuildKnownSpellSet()
                if next(currentSet) then  -- 仅 API 就绪时 diff，避免空集把全部误判为新学
                    for name in pairs(currentSet) do
                        local old, level = knownSpells[name], currentSet[name]
                        if not old or (type(old) == "number" and type(level) == "number" and level > old) then
                            newSpells[name] = true
                        end
                    end
                    knownSpells = currentSet
                    charSpells.knownSpells = knownSpells
                end
            end
            spellbook:CreateDynamicTabs(true)
            if spellbook:IsShown() then
                spellbook:UpdateSpellDisplay()
            end
        elseif event == "PET_BAR_UPDATE" or event == "UNIT_PET" then
            if event == "UNIT_PET" and arg1 ~= "player" then return end
            local wasPet = spellbook.bookType == BOOKTYPE_PET
            if spellbook.tabCache then spellbook.tabCache.pet = nil end
            spellbook:UpdatePetTab()
            if wasPet then
                spellbook.filtered = nil
                if spellbook:IsShown() then
                    spellbook:UpdateSpellDisplay()
                end
            end
        elseif spellbook:IsShown() then
            if event == "ACTIONBAR_SLOT_CHANGED" and type(arg1) == "number" and arg1 > 0 then
                spellbook.dirtySlots = spellbook.dirtySlots or {}
                spellbook.dirtySlots[arg1] = true
            else
                spellbook.refreshAllBindings = true
            end
            spellbook:SetScript("OnUpdate", FlushBindings)
        end
    end)

    -- 11. 覆写全局 ToggleSpellBook：改走 vanilla ShowUIPanel/HideUIPanel，
    --     让透明保活的原生 SpellBookFrame 进入 left 区 UIPanel 互斥（与制造面板同机制）。
    _G.ToggleSpellBook = function(bookType)
        local shown = SpellBookFrame:IsShown()
        bookType = bookType or spellbook.bookType
        if bookType == BOOKTYPE_PET then
            local count = HasPetSpells()
            if type(count) ~= "number" or count <= 0 then return end
        end
        if shown and bookType == spellbook.bookType then
            HideUIPanel(SpellBookFrame)
            return
        end
        if bookType ~= spellbook.bookType then
            local index = "pet"
            if bookType ~= BOOKTYPE_PET then
                index = spellbook.firstTabIndex
                for i, name in pairs(spellbook.tabNames) do
                    if type(i) == "number" and name == spellbook.playerTab then index = i; break end
                end
            end
            spellbook:SelectBookPage(index)
            spellbook:CreateDynamicTabs()
        end
        SpellBookFrame.bookType = spellbook.bookType
        if shown then
            PlaySound("igCharacterInfoTab")
            spellbook:UpdateSpellDisplay()
        else ShowUIPanel(SpellBookFrame) end
    end

    -- 11b. 可见 panel 跟随原生 SpellBookFrame 显隐（覆盖 toggle / close / ESC / 互斥自动关闭所有路径）
    HookScript(SpellBookFrame, "OnShow", function() spellbook:Show() end)
    HookScript(SpellBookFrame, "OnHide", function() spellbook:Hide() end)

    -- 12. ESC 关闭：交由原生 SpellBookFrame（其 OnHide 已联动隐藏可见 panel）；
    --     防御性确保它仍注册于 UISpecialFrames，避免个别客户端移除导致 ESC 失效。
    local sbfRegistered = false
    for i = 1, table.getn(UISpecialFrames) do
        if UISpecialFrames[i] == "SpellBookFrame" then
            sbfRegistered = true
        end
    end
    if not sbfRegistered then
        table.insert(UISpecialFrames, "SpellBookFrame")
    end

    -- 13. 调试 slash 命令：列出所有 SpellTab 名称，方便确认坐骑/小伙伴/玩具的实际 tab 名
    SLASH_DFSBTABS1 = "/dfsbtabs"
    SlashCmdList["DFSBTABS"] = function()
        local count = GetNumSpellTabs() or 0
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[DFUI]|r SpellTabs (" .. count .. "):")
        for i = 1, count do
            local n, _, off, ns = GetSpellTabInfo(i)
            DEFAULT_CHAT_FRAME:AddMessage("  " .. i .. ": '" .. (n or "?") .. "' offset=" .. (off or 0) .. " count=" .. (ns or 0))
        end
    end

    -- 调试：切换实时显示计数打印（开后切 tab 会打 [SBDBG] 已学/未学/页数）
    SLASH_DFSBDBG1 = "/sbdbg"
    SlashCmdList["DFSBDBG"] = function()
        _G.DFUI_SBDBG = not _G.DFUI_SBDBG
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[DFUI]|r SBDBG=" .. tostring(_G.DFUI_SBDBG))
        if _G.DFUI_SBDBG and spellbook:IsShown() then spellbook:UpdateSpellDisplay() end
    end

    -- 供 trainerdata.lua 采集后即时刷新（法术书开着时访问训练师）
    DFUI.RefreshSpellbookFromTrainer = function()
        spellbook.filtered = nil
        if spellbook:IsShown() then
            spellbook:UpdateSpellDisplay()
        end
    end

    local callbacks = {}
    DFUI:NewCallbacks("SpellBook", callbacks)
end)
