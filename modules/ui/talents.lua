DFUI:NewDefaults("Talents", {
    enabled = {true},
})

DFUI:NewMod("Talents", 1, function()
    local frame
    -- 战斗中只读。再查即时状态，覆盖战斗中重载和事件到达前的输入。
    local fighting
    local combatEpoch=0
    local function InCombat()
        return fighting or (UnitAffectingCombat and UnitAffectingCombat("player"))
    end
    local function CanInteract()
        return frame:IsVisible() and not InCombat()
    end
    -- 乌龟服允许把天赋发到聊天框。它包装的原生点击函数依赖原生天赋窗口的选中页，
    -- 该窗口在这里通常没有加载，因此按 SpellChatLinks.lua 的格式生成同样的链接。
    local function InsertTalentLink(tab, id)
        if not SpellChatLinks_HandleMessage or not IsShiftKeyDown() or not ChatFrameEditBox:IsVisible() then return end
        local name = GetTalentInfo(tab, id)
        if name then
            ChatFrameEditBox:Insert("|cFF71D5FF|Htalent:"..tab..":"..id..":"..UnitName("player")..":|h["..name.."]|h|r")
        end
        return true
    end

    local treeFrames = {}
    local talentButtons = {}
    local branchArrays = {}
    local branchTextures = {}
    local arrowTextures = {}

    local learnMode = 'learned'  -- 'learned' 或 'planned'
    local planData = nil         -- 当前规划数据引用
    local MAX_PLANS = 20         -- 最大方案数
    local MAX_TALENT_POINTS = 51 -- 最大天赋点数（Turtle WoW）
    local Update                 -- 前向声明，Update 实际定义在后面

    -- 保留外框，三张原画共用一个内容区。节点与前置线只用这一套坐标。
    local TEX = DFUI:GetInfoOrCons("tex")
    -- 模式页签移到框外底部，收回原有顶签空间，三棵天赋树尺寸不变。
    local FRAME_W, FRAME_H = 888, 555
    local MARGIN_X, TREE_TOP, TREE_BOTTOM = 6, 27, 35
    local POINTS_H, FOOTER_Y = 34, 19
    local TREE_W = (FRAME_W - MARGIN_X * 2) / 3
    local TREE_H = FRAME_H - TREE_TOP - TREE_BOTTOM
    -- 参考图单栏宽 400，节点中心距 60。按列宽和内容高度分别折算横、纵间距。
    local NODE_SIZE, STEP_X = 32, 44
    local FIRST_Y = POINTS_H + 100
    -- 顶栏收紧后将空间分到各行，七层末行位于面板顶部下方 467。
    local stepY = 51
    local function NodeCenter(tier, column)
        return TREE_W / 2 + (column - 2.5) * STEP_X, -FIRST_Y - (tier - 1) * stepY
    end

    local function NewText(parent, role, size)
        return DFUI.Typography.Apply(parent:CreateFontString(nil, "OVERLAY"), role, nil, nil, size)
    end

    local TALENT_ARROW_TEXTURECOORDS = {
        top = {[1] = {0, 0.5, 0, 0.5}, [-1] = {0, 0.5, 0.5, 1.0}},
        right = {[1] = {1.0, 0.5, 0, 0.5}, [-1] = {1.0, 0.5, 0.5, 1.0}},
        left = {[1] = {0.5, 1.0, 0, 0.5}, [-1] = {0.5, 1.0, 0.5, 1.0}}
    }

    -- ========== 规划模式函数 ==========

    -- 创建空方案数据结构
    local function CreateEmptyPlan(index)
        return {
            name = '方案 ' .. index,
            points = 0,
            [1] = { points = 0 },
            [2] = { points = 0 },
            [3] = { points = 0 },
        }
    end

    -- 初始化规划数据（从 SavedVariablesPerCharacter 加载）
    local function InitPlanData()
        if not DFUI_CUR_PROFILE['TalentPlans'] then
            DFUI_CUR_PROFILE['TalentPlans'] = {
                selectedPlan = 1,
                plans = {},
            }
        end
        planData = DFUI_CUR_PROFILE['TalentPlans']
        if not planData.plans[1] then
            planData.plans[1] = CreateEmptyPlan(1)
        end
        if not planData.selectedPlan or not planData.plans[planData.selectedPlan] then
            planData.selectedPlan = 1
        end
    end

    -- 获取当前选中方案表
    local function GetCurrentPlan()
        if not planData then return nil end
        return planData.plans[planData.selectedPlan]
    end

    -- 职业 → classMask 映射（与 DBC TalentTab.classMask 对应）
    local CLASS_MASKS = {
        WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8,
        PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024,
    }

    -- 运行时天赋 spell 映射缓存: talentSpellCache[tabIndex][talentIndex] = { spellId1, spellId2, ... }
    local talentSpellCache = {}
    local classMask

    -- Reuse the grid coordinates already read when constructing the node.
    local function CacheTalentSpells(tab, id, tier, column)
        if not DFUI_TalentSpellMap then return end
        if not classMask then
            local _, class = UnitClass("player")
            classMask = CLASS_MASKS[class]
            if not classMask then return end
        end
        local key = classMask .. "_" .. (tab-1) .. "_" .. (tier-1) .. "_" .. (column-1)
        talentSpellCache[tab] = talentSpellCache[tab] or {}
        talentSpellCache[tab][id] = DFUI_TalentSpellMap[key]
    end

    -- 获取指定天赋指定 rank 的 spell ID
    local function GetTalentSpellForRank(tabIndex, talentIndex, rank)
        local spells = talentSpellCache[tabIndex] and talentSpellCache[tabIndex][talentIndex]
        if spells and rank >= 1 and rank <= table.getn(spells) then
            return spells[rank]
        end
        return nil
    end

    -- 规划模式下获取天赋信息（用规划 rank 覆盖实际 rank）
    local function GetPlannedTalentInfo(tab, id)
        local name, iconTexture, tier, column, rank, maxRank, isExceptional, meetsPrereq = GetTalentInfo(tab, id)
        local plan = GetCurrentPlan()
        if plan and learnMode == 'planned' then
            rank = plan[tab][id] or 0
        end
        return name, iconTexture, tier, column, rank, maxRank, isExceptional, meetsPrereq
    end

    -- 规划模式下重新计算前置条件满足状态
    local function GetPlannedPrereqs(tab, id)
        local prereqs = { GetTalentPrereqs(tab, id) }
        for i = 1, table.getn(prereqs), 3 do
            local tier, column = prereqs[i], prereqs[i + 1]
            if tier and column then
                local row = branchArrays[tab][tier]
                local node = row and row[column]
                if node and node.id then
                    local _, _, _, _, pRank, pMaxRank = GetPlannedTalentInfo(tab, node.id)
                    prereqs[i + 2] = pMaxRank and (pRank == pMaxRank) and 1 or nil
                else
                    prereqs[i + 2] = nil
                end
            end
        end
        return unpack(prereqs)
    end

    -- 每次重绘按实际节点重新累计，旧方案的同层、高层投入不能反向解锁。
    local pointsBelow = {{}, {}, {}}
    -- 规划的悬停提示、点击和滚轮共用同一套限制，检查过程不写方案。
    local function AddLimit(plan, tab, id)
        local talent, _, tier, _, actual, maxRank = GetTalentInfo(tab, id)
        if not talent or not tier or not actual or not maxRank or (GetNumTalents(tab) or 0)<(treeFrames[tab].nodeCount or id) then
            return DFUI.L("天赋数据未就绪")
        end
        if (plan[tab][id] or 0) >= maxRank then return DFUI.L("已满级") end
        if plan.points >= MAX_TALENT_POINTS then
            return DFUI.L("规划点数已用尽"), DFUI.L("右键移除其他天赋的 1 点后再加。")
        end
        local need, spent = (tier - 1) * 5, pointsBelow[tab][tier] or 0
        if spent < need then
            local name = GetTalentTabInfo(tab) or DFUI.L("本系")
            return string.format(DFUI.L("%s还差 %d 点"),name,need-spent), string.format(DFUI.L("本系已投入 %d/%d 点。"),spent,need)
        end
        local prereqs = {GetTalentPrereqs(tab, id)}
        for i = 1, table.getn(prereqs), 3 do
            local row = branchArrays[tab][prereqs[i]]
            local node = row and row[prereqs[i+1]]
            if node and node.id then
                local rank = plan[tab][node.id] or 0
                local name, _, _, _, _, maximum = GetTalentInfo(tab, node.id)
                if not name or not maximum then return DFUI.L("天赋数据未就绪") end
                if rank < maximum then
                    return DFUI.L("前置天赋未满"), string.format(DFUI.L("先将%s从 %d/%d 加到 %d/%d。"),name,rank,maximum,maximum,maximum), node.id
                end
            else
                return DFUI.L("天赋数据未就绪")
            end
        end
    end

    local function RemoveLimit(plan, tab, id)
        local rank = plan[tab][id] or 0
        if rank <= 0 then return DFUI.L("尚未投入点数") end
        local _, _, sourceTier, _, _, maximum = GetTalentInfo(tab, id)
        local count=GetNumTalents(tab)
        if not sourceTier or not maximum or not count or count<(treeFrames[tab].nodeCount or id) then
            return DFUI.L("天赋数据未就绪")
        end
        -- 层级门槛只能由更浅层的投入满足，不能让高层天赋给自身凑点。
        local spent, occupied = {}, {}
        for other = 1, count do
            local used = plan[tab][other] or 0
            if other == id then used = used - 1 end
            if used > 0 then
                local name, _, tier = GetTalentInfo(tab, other)
                if not tier or not name then return DFUI.L("天赋数据未就绪") end
                spent[tier] = (spent[tier] or 0) + used
                occupied[tier] = name
                if other ~= id and rank == maximum then
                    local prereqs = {GetTalentPrereqs(tab, other)}
                    for i = 1, table.getn(prereqs), 3 do
                        local row = branchArrays[tab][prereqs[i]]
                        local node = row and row[prereqs[i+1]]
                        if node and node.id == id then
                            return DFUI.L("暂时不能减点"), string.format(DFUI.L("请先移除%s的 %d 点。"),name,used), other
                        end
                    end
                end
            end
        end
        local lower = 0
        for tier = 1, 8 do
            local need = (tier - 1) * 5
            -- 旧方案可能已越级，允许从最高层往回撤。
            if tier > sourceTier and occupied[tier] and lower < need then
                return DFUI.L("暂时不能减点"), string.format(DFUI.L("%s需要本系至少投入 %d 点。"),occupied[tier],need)
            end
            lower = lower + (spent[tier] or 0)
        end
    end

    local function ChangePlan(tab, id, delta)
        local plan = GetCurrentPlan()
        if not plan then return end
        local check = delta > 0 and AddLimit or RemoveLimit
        if check(plan, tab, id) then return end
        local rank = (plan[tab][id] or 0) + delta
        plan[tab][id] = rank > 0 and rank or nil
        plan[tab].points = plan[tab].points + delta
        plan.points = plan.points + delta
        Update()
        return true
    end

    -- 重置规划（tab 非 nil 重置单树，nil 重置全部；需 Shift 确认）
    local function ResetPlan(tab)
        if not CanInteract() or not IsShiftKeyDown() then return end
        local plan = GetCurrentPlan()
        if not plan then return end
        if tab then
            local oldPoints = plan[tab].points
            plan[tab] = { points = 0 }
            plan.points = plan.points - oldPoints
        else
            plan.points = 0
            for t = 1, 3 do
                plan[t] = { points = 0 }
            end
        end
        Update()
    end

    -- 切换方案（循环 1~MAX_PLANS）
    local function SwitchPlan(index)
        if not planData or not CanInteract() then return end
        if index < 1 then index = MAX_PLANS end
        if index > MAX_PLANS then index = 1 end
        if not planData.plans[index] then
            planData.plans[index] = CreateEmptyPlan(index)
        end
        planData.selectedPlan = index
        Update()
    end

    local function Rectangle(parent, layer, width, height, r, g, b, a)
        local tex = parent:CreateTexture(nil, layer)
        tex:SetTexture(r, g, b, a)
        tex:SetWidth(width)
        tex:SetHeight(height)
        return tex
    end

    local function Gradient(parent, layer, w, h, axis, r, g, b, from, to)
        local t = parent:CreateTexture(nil, layer)
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetWidth(w)
        t:SetHeight(h)
        t:SetGradientAlpha(axis, r, g, b, from, r, g, b, to)
        return t
    end

    -- 独立于通用纸娃娃皮肤。256×256 图集来自巨龙时代 UIFrameTabs、
    -- TalentFrameAtlas、CommonCoinBox、CommonIcons 和 DragonflightCampaign 分隔饰件。
    local TRIM = TEX .. "talents\\talent_trim.blp"
    local TRIM_RECT = {
        tabOn = {4, 4, 168, 42}, tabOff = {4, 50, 168, 36},
        tick = {178, 44, 32, 32}, box = {178, 4, 48, 34},
        cornerTop = {4, 102, 63, 55}, cornerBottom = {71, 102, 65, 55},
        top = {4, 201, 64, 13}, rail = {72, 201, 64, 5}, side = {233, 4, 5, 64},
        stone = {4, 220, 160, 31}, crest = {140, 86, 110, 111},
    }
    local function Trim(parent, layer, key, w, h, mirror)
        local rect = TRIM_RECT[key]
        local l, r = rect[1]/256, (rect[1]+rect[3])/256
        if mirror then l, r = r, l end
        local tex = parent:CreateTexture(nil, layer)
        tex:SetTexture(TRIM)
        tex:SetTexCoord(l, r, rect[2]/256, (rect[2]+rect[4])/256)
        tex:SetWidth(w)
        tex:SetHeight(h)
        return tex
    end

    -- 细边只包围插画和点数栏，角饰保持独立尺寸，避免沿整个面板拉伸。
    local function CreateInsetTrim()
        local inset = CreateFrame("Frame", nil, frame)
        local width = TREE_W * 3
        inset:SetWidth(width)
        inset:SetHeight(TREE_H)
        inset:SetPoint("TOP", frame, "TOP", 0, -TREE_TOP)
        inset:SetFrameLevel(frame:GetFrameLevel() + 5)
        local top = Trim(inset, "BORDER", "top", width, 6)
        top:SetPoint("TOP", inset, "TOP", 0, 0)
        top:SetVertexColor(0.46, 0.46, 0.52)
        local bottom = Trim(inset, "BORDER", "rail", width, 2)
        bottom:SetPoint("BOTTOM", inset, "BOTTOM", 0, 0)
        bottom:SetVertexColor(0.47, 0.47, 0.54)
        for _, side in ipairs({"LEFT", "RIGHT"}) do
            local flip = side == "RIGHT"
            local edge = Trim(inset, "BORDER", "side", 2, TREE_H - 4, flip)
            edge:SetPoint(side, inset, side, 0, 0)
            edge:SetVertexColor(0.44, 0.44, 0.51)
            local tl = Trim(inset, "OVERLAY", "cornerTop", 21, 15, flip)
            tl:SetPoint("TOP"..side, inset, "TOP"..side, 0, 0)
            tl:SetVertexColor(0.74, 0.72, 0.76)
            local bl = Trim(inset, "OVERLAY", "cornerBottom", 21, 15, flip)
            bl:SetPoint("BOTTOM"..side, inset, "BOTTOM"..side, 0, 0)
            bl:SetVertexColor(0.74, 0.72, 0.76)
        end
    end

    -- 点数栏浮在三张原画上方，横线贯穿三栏，竖线从其下方开始。
    local function CreatePointsBar()
        local bar = CreateFrame("Frame", nil, frame)
        bar:SetFrameLevel(frame:GetFrameLevel() + 4)
        bar:SetWidth(TREE_W * 3)
        bar:SetHeight(POINTS_H)
        bar:SetPoint("TOP", frame, "TOP", 0, -TREE_TOP)
        for i = 0, 5 do
            local stone = Trim(bar, "BACKGROUND", "stone", TREE_W/2, POINTS_H, math.mod(i, 2) == 1)
            stone:SetPoint("TOPLEFT", bar, "TOPLEFT", i * TREE_W/2, 0)
            stone:SetAlpha(0.36)
        end
        local shade = Gradient(bar, "BORDER", TREE_W * 3, POINTS_H, "VERTICAL", 0.055, 0.034, 0.015, 0.12, 0.64)
        shade:SetAllPoints(bar)
        local glow = Gradient(bar, "ARTWORK", TREE_W * 3, POINTS_H, "VERTICAL", 0.50, 0.31, 0.06, 0.23, 0)
        glow:SetAllPoints(bar)
        local shadow = Rectangle(bar, "ARTWORK", TREE_W * 3 - 26, 4, 0, 0, 0, 0.65)
        shadow:SetPoint("CENTER", bar, "BOTTOM", 0, 0)
        for _, side in ipairs({"LEFT", "RIGHT"}) do
            local rule = Trim(bar, "ARTWORK", "rail", TREE_W * 1.5 - 17, 2, side=="RIGHT")
            rule:SetPoint(side, shadow, side, 0, 0)
            rule:SetVertexColor(0.76, 0.76, 0.82)
            local tip = Trim(bar, "OVERLAY", "crest", 23, 23)
            tip:SetPoint("CENTER", shadow, side, 0, 1.5)
            tip:SetVertexColor(0.78, 0.59, 0.34)
        end
        local crest = Trim(bar, "OVERLAY", "crest", 44, 44)
        crest:SetPoint("CENTER", shadow, "CENTER", 0, 3)
        crest:SetVertexColor(0.86, 0.66, 0.39)
        local total = CreateFrame("Frame", nil, bar)
        local boxW, boxH = 37, 26
        total:SetWidth(boxW)
        total:SetHeight(boxH)
        total:SetPoint("RIGHT", bar, "RIGHT", -14, 0)
        local box = Trim(total, "BACKGROUND", "box", boxW, boxH)
        box:SetAllPoints(total)
        box:SetVertexColor(0.83, 0.84, 0.88)
        local bevel = Trim(total, "BORDER", "box", boxW - 4, boxH - 4)
        bevel:SetPoint("CENTER", total, "CENTER", 0, 0)
        bevel:SetVertexColor(0.52, 0.55, 0.56)
        bevel:SetAlpha(0.66)
        local backing = Trim(total, "ARTWORK", "stone", boxW - 9, boxH - 10)
        backing:SetPoint("CENTER", total, "CENTER", 0, 0)
        backing:SetVertexColor(0.31, 0.29, 0.28)
        total.text = NewText(total, "windowTitle")
        total.text:SetPoint("CENTER", total, "CENTER", 0, 0)
        frame.pointsLeft = total.text
        frame.pointsLabel = NewText(bar, "note")
        frame.pointsLabel:SetPoint("RIGHT", total, "LEFT", -7, 0)
        frame.planSummary = NewText(bar, "note")
        frame.planSummary:SetPoint("RIGHT", frame.pointsLabel, "LEFT", -14, 0)
        frame.planSummary:Hide()
        frame.planHint = NewText(bar, "note")
        frame.planHint:SetPoint("LEFT", bar, "LEFT", 14, 0)
        frame.planHint:SetText(DFUI.L("左键加点 · 右键减点 · 滚轮调整"))
        frame.planHint:Hide()
    end

    -- 原图左右端盖保持像素宽度，仅平铺中央列。选中与未选中图都对齐下沿。
    local function CreateModeTab(text)
        local tab=CreateFrame("Button",nil,frame)
        tab:SetWidth(100)
        tab:SetHeight(32)
        tab._label=NewText(tab, "tab")
        tab._label:SetText(text)
        return DFUI.ApplyPanelTabSkin(tab,tab._label,"system")
    end

    local function CreateMainFrame()
        frame = CreateFrame('Frame', 'BLF_TalentFrame', UIParent)
        frame:Hide()
        frame:SetWidth(FRAME_W)
        frame:SetHeight(FRAME_H)
        DFUI.SetWindowLayer(frame)
        frame:EnableMouse(true)
        frame:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
        frame:SetMovable(true)
        frame:SetClampedToScreen(true)

        -- DF 金属边框（外层，恢复原样：同时作为唯一背景）
        local metalBg = DFUI.CreatePaperDollFrame("DFUI_TalentBg", frame, FRAME_W, FRAME_H, 2, -1)
        metalBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        metalBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        -- 仅保留纸娃娃外框。调暗底板露出的页签区和底栏，不染色金属边缘。
        metalBg.Bg:SetVertexColor(0.73, 0.65, 0.58)

        local closeButton = DFUI.CreateRedButton(frame, "close", function()
            frame:Hide()
        end, metalBg)
        closeButton:SetFrameLevel(frame:GetFrameLevel() + 3)

        local headerText = frame:CreateFontString(nil, 'OVERLAY')
        DFUI.StylePanelTitle(metalBg, headerText, nil, {leftInset=24})
        headerText:SetText(DFUI.L("天赋"))

        -- 只替换显示控件，两个页签仍是原来的实学和模拟，不切换游戏专精。
        local learnedTab = CreateModeTab(DFUI.L("已学"))
        local plannedTab = CreateModeTab(DFUI.L("规划"))
        learnedTab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 22, 2)
        plannedTab:SetPoint("LEFT", learnedTab, "RIGHT", 1, 0)
        CreatePointsBar()
        CreateInsetTrim()

        -- 方案导航（默认隐藏，规划模式才显示）
        local prevPlanBtn = CreateFrame('Button', nil, frame)
        prevPlanBtn:SetWidth(16)
        prevPlanBtn:SetHeight(16)
        prevPlanBtn:SetPoint('LEFT', frame, 'BOTTOMLEFT', 30, FOOTER_Y)
        prevPlanBtn:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up')
        prevPlanBtn:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down')
        prevPlanBtn:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight')
        prevPlanBtn:SetScript('OnClick', function()
            if planData then SwitchPlan(planData.selectedPlan - 1) end
        end)
        prevPlanBtn:Hide()

        local planLabel = NewText(frame, "note")
        planLabel:SetPoint('LEFT', prevPlanBtn, 'RIGHT', 5, 0)
        planLabel:SetText(string.format(DFUI.L("方案 %d"),1).."/"..MAX_PLANS)
        planLabel:SetTextColor(.6, .85, 1)
        planLabel:Hide()

        local nextPlanBtn = CreateFrame('Button', nil, frame)
        nextPlanBtn:SetWidth(16)
        nextPlanBtn:SetHeight(16)
        nextPlanBtn:SetPoint('LEFT', planLabel, 'RIGHT', 5, 0)
        nextPlanBtn:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up')
        nextPlanBtn:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down')
        nextPlanBtn:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight')
        nextPlanBtn:SetScript('OnClick', function()
            if planData then SwitchPlan(planData.selectedPlan + 1) end
        end)
        nextPlanBtn:Hide()

        local resetBtn = DFUI.CreateActionButton(frame, 132, DFUI.L("重置规划"), function()
            ResetPlan(nil)
        end, 22)
        resetBtn:SetPoint('CENTER', frame, 'BOTTOM', 0, FOOTER_Y)
        DFUI.SetButtonRole(resetBtn, "danger")
        resetBtn:SetScript('OnEnter', function()
            DFUI.tools.ShowPanelTip(this, 'ANCHOR_TOP', DFUI.L("重置规划"), DFUI.L("清空当前方案的全部规划点。"),
                DFUI.L("按住 Shift 点击即可重置。"), DFUI.L("已学天赋和其他方案不受影响。"))
        end)
        resetBtn:SetScript('OnLeave', DFUI.tools.LeavePanelTip)
        resetBtn:SetScript('OnHide', DFUI.tools.LeavePanelTip)
        resetBtn:Hide()

        frame.prevPlanBtn = prevPlanBtn
        frame.planLabel = planLabel
        frame.nextPlanBtn = nextPlanBtn
        frame.resetBtn = resetBtn

        local actions = DFUI.ActionProfiles.Attach(frame, DFUI, FOOTER_Y)
        local function SelectMode(mode)
            if not planData or not frame:IsVisible() then return end
            if learnMode==mode then Update(); return end
            learnMode = mode
            local planned = mode == "planned"
            learnedTab:SetSelected(not planned)
            plannedTab:SetSelected(planned)
            local fn = planned and "Show" or "Hide"
            prevPlanBtn[fn](prevPlanBtn)
            planLabel[fn](planLabel)
            nextPlanBtn[fn](nextPlanBtn)
            resetBtn[fn](resetBtn)
            if planned then actions:Hide() else actions:Show() end
            Update()
        end
        learnedTab:SetScript("OnClick", function() SelectMode("learned") end)
        plannedTab:SetScript("OnClick", function() SelectMode("planned") end)
        learnedTab:SetSelected(true)
        plannedTab:SetSelected(false)

        local scaleCheckbox = CreatePanelCheckbox(frame, DFUI.L("缩小面板"))
        scaleCheckbox:SetPoint('CENTER', frame, 'BOTTOMRIGHT', -79, FOOTER_Y)
        DFUI.tools.CheckboxArea(scaleCheckbox,0,57,2)
        scaleCheckbox:SetChecked(DFUI_CUR_PROFILE['TalentFrameSmall'])
        if DFUI_CUR_PROFILE['TalentFrameSmall'] then
            frame:SetScale(0.8)
        end

        scaleCheckbox:SetScript('OnClick', function()
            if not CanInteract() then
                this:SetChecked(DFUI_CUR_PROFILE.TalentFrameSmall)
                return
            end
            if this:GetChecked() then
                frame:SetScale(0.8)
                DFUI_CUR_PROFILE['TalentFrameSmall'] = 1
            else
                frame:SetScale(1.0)
                DFUI_CUR_PROFILE['TalentFrameSmall'] = nil
            end
        end)

        frame:SetScript("OnHide", function()
            if not InCombat() then pcall(PlaySound, "TalentScreenClose") end
            UpdateMicroButtons()
        end)
        DFUI.SetPanelDrag(frame)
        table.insert(UISpecialFrames, 'BLF_TalentFrame')
    end

    local function Shade(parent, corner, w, h, axis, from, to)
        local t = Gradient(parent, "ARTWORK", w, h, axis, 0.035, 0.022, 0.014, from, to)
        t:SetPoint(corner, parent, corner, 0, 0)
    end

    local function CreateTreeHeader(tree, iconPath)
        local holder = CreateFrame("Frame", nil, tree)
        holder:SetAllPoints(tree)
        holder:SetFrameLevel(tree:GetFrameLevel() + 2)
        local icon = holder:CreateTexture(nil, "ARTWORK")
        -- 原图自带银边，图标压入 36 的金圈，让内沿盖住银线。
        icon:SetWidth(32)
        icon:SetHeight(32)
        local name = NewText(holder, "groupTitle")
        icon:SetPoint("RIGHT", name, "LEFT", -10, 0)
        local spent = NewText(holder, "groupTitle")
        spent:SetPoint("LEFT", name, "RIGHT", 9, 0)
        local learned = NewText(holder, "note")
        learned:SetPoint("LEFT", spent, "RIGHT", 9, 0)
        learned:Hide()
        if DFUI.ItemArt.TryPortrait(icon, iconPath) then
            local ring = DFUI.AddPortraitRing(icon, holder, 36)
            ring:SetVertexColor(0.79, 0.73, 0.62)
        else
            icon:SetTexture(iconPath)
            DFUI.ItemArt.Icon(icon)
            local outline = holder:CreateTexture(nil, "OVERLAY")
            outline:SetTexture(TEX .. "actionbars\\border.blp")
            outline:SetAllPoints(icon)
        end
        -- 标题下的亮线向两侧淡出，保留插画透出的颜色。
        local half = TREE_W / 2 - 12
        for side = -1, 1, 2 do
            local from, to = 0, 1
            if side == 1 then from, to = 1, 0 end
            local light = Gradient(holder, "BACKGROUND", half, 5, "HORIZONTAL", 0.93, 0.62, 0.27, from * 0.15, to * 0.15)
            light:SetPoint("CENTER", holder, "TOP", side * half / 2, -POINTS_H - 69)
            local line = Gradient(holder, "BORDER", half, 2, "HORIZONTAL", 1, 0.79, 0.52, from * 0.72, to * 0.72)
            line:SetPoint("CENTER", light, "CENTER", 0, 0)
        end
        return name, spent, learned
    end

    local function CreateTreeFrame(i)
        if not treeFrames[i] then
            local treeFrame = CreateFrame("Frame", nil, frame)
            treeFrame:Hide()
            treeFrame:SetWidth(TREE_W)
            treeFrame:SetHeight(TREE_H)
            treeFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN_X + (i-1) * TREE_W, -TREE_TOP)

            -- 保留 /dftexfix 使用的全局名和插画字段。背景、插画、渐变分层，三栏无缝相邻。
            local inset = CreateFrame("Frame", "DFUI_TalentInset" .. i, treeFrame)
            inset:SetAllPoints(treeFrame)
            inset.bg = Rectangle(inset, "BACKGROUND", TREE_W, TREE_H, 0.09, 0.065, 0.04, 1)
            inset.bg:SetAllPoints(inset)
            local _, iconPath, _, fileName = GetTalentTabInfo(i)
            local illustPath = TEX .. "talents\\dfbg_" .. (fileName or "warriorarms")
            local illust = inset:CreateTexture(nil, "BORDER")
            illust:SetTexture(illustPath)
            illust:SetAllPoints(inset)
            illust:SetVertexColor(0.58, 0.55, 0.52)
            inset.illust, inset.illustPath = illust, illustPath
            Shade(inset, "TOP", TREE_W, 174, "VERTICAL", 0, 0.78)
            local bottom = Gradient(inset, "ARTWORK", TREE_W, 105, "VERTICAL", 0.10, 0.085, 0.07, 0.50, 0)
            bottom:SetPoint("BOTTOM", inset, "BOTTOM", 0, 0)
            Shade(inset, "LEFT", 60, TREE_H, "HORIZONTAL", 0.70, 0)
            Shade(inset, "RIGHT", 60, TREE_H, "HORIZONTAL", 0, 0.70)
            if i > 1 then
                local seam = Rectangle(inset, "OVERLAY", 2, TREE_H - POINTS_H, 0.01, 0.008, 0.006, 0.78)
                seam:SetPoint("TOP", inset, "TOPLEFT", 0, -POINTS_H)
            end
            local header, pointsText, learned = CreateTreeHeader(treeFrame, iconPath or "Interface\\Icons\\INV_Misc_QuestionMark")
            local branchFrame = CreateFrame("Frame", nil, treeFrame)
            branchFrame:SetAllPoints(treeFrame)
            branchFrame:SetFrameLevel(inset:GetFrameLevel() + 2)
            local arrowFrame = CreateFrame("Frame", nil, treeFrame)
            arrowFrame:SetAllPoints(treeFrame)
            arrowFrame:SetFrameLevel(inset:GetFrameLevel() + 3)
            treeFrames[i] = {
                frame = treeFrame, inset = inset, illust = illust,
                header = header, pointsText = pointsText, learned = learned,
                branchFrame = branchFrame, arrowFrame = arrowFrame
            }

            branchArrays[i] = {}
            branchTextures[i] = {}
            arrowTextures[i] = {}
            for tier = 1, 8 do
                branchArrays[i][tier] = {}
                for col = 1, 4 do
                    branchArrays[i][tier][col] = {right=0, down=0, leftArrow=0, rightArrow=0, topArrow=0}
                end
            end
        end
    end

    -- 巨龙时代图集 4556093 的 talents-node-square-*，按本地 DB2 原尺寸打包。
    -- 256 x 256 小图内的左上角和边长，四周留白避免采样相邻图块。
    local NODE_TEX = TEX .. "talents\\node_square.blp"
    local NODE_ART = {
        green = {174, 2, 80}, yellow = {174, 86, 80}, locked = {174, 170, 80},
        gray = {2, 174, 80}, shadow = {86, 174, 78}, greenglow = {2, 2, 168},
    }
    local function SetNodeArt(tex, key)
        local rect = NODE_ART[key]
        local x, y, w = rect[1], rect[2], rect[3]
        tex:SetTexCoord(x/256, (x+w)/256, y/256, (y+w)/256)
    end

    local function NodeLayer(button, layer, size, key)
        local tex = button:CreateTexture(nil, layer)
        tex:SetTexture(NODE_TEX)
        tex:SetWidth(size)
        tex:SetHeight(size)
        tex:SetPoint("CENTER", button, "CENTER", 0, 0)
        if key then SetNodeArt(tex, key) end
        return tex
    end

    -- 可加点节点共享一个两秒循环。无可加点节点时移除面板的 OnUpdate。
    local selectableGlows = {}
    local pulseTime = 0
    local function PulseSelectable()
        pulseTime = math.mod(pulseTime + arg1, 2)
        local t = pulseTime - 1
        local alpha = 0.15 * (1 - t*t)
        for glow in pairs(selectableGlows) do glow:SetAlpha(alpha) end
    end

    -- 悬停只叠亮同一张状态边框。快速折返时从当前亮度继续，不移动按钮和角标。
    local function FadeNode()
        local b = this
        local v = b.hoverLevel
        if b.hovered then
            v = math.min(1, v + arg1 / 0.08)
        else
            v = math.max(0, v - arg1 / 0.12)
        end
        b.hoverLevel = v
        b.hoverBorder:SetAlpha(v * b.hoverStrength)
        if v == (b.hovered and 1 or 0) then
            if v == 0 then b.hoverBorder:Hide() end
            b:SetScript("OnUpdate", nil)
        end
    end

    -- 只给相关节点和现有依赖线着色，不修改解锁状态或鼠标区域。
    local focus = {segments={}}
    local function TintSegment(tex, state)
        if tex.direction then
            local uv = TALENT_ARROW_TEXTURECOORDS[tex.direction][state]
            tex:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
            if state == 1 then tex:SetVertexColor(1, .83, .49)
            else tex:SetVertexColor(.32, .30, .27) end
        elseif state == 1 then tex:SetVertexColor(.94, .71, .32)
        else tex:SetVertexColor(.14, .13, .12) end
    end

    local function ClearFocus()
        if focus.related then focus.related:Hide(); focus.related = nil end
        for tex, state in pairs(focus.segments) do
            TintSegment(tex, state)
            focus.segments[tex] = nil
        end
    end

    local DrawTalentLines
    local function ShowRelation(btn, other, removing)
        local tab = btn.tabIndex
        local related = talentButtons[tab .. "_" .. other]
        if not related then return end
        focus.related = related.relationBorder
        focus.related:Show()
        local from, to = related, btn
        if removing then from, to = btn, related end
        DrawTalentLines(tab, to.tier, to.column, from.tier, from.column, true, true)
    end

    local function PlanHint(btn, plan, rank, maximum, delta)
        local tab, id = btn.tabIndex, btn.talentIndex
        local reason, detail, other, removing
        -- 悬停优先解释已投入的依赖。一次操作被拒绝时，只解释该方向的限制。
        if delta == -1 or (not delta and rank > 0) then
            reason, detail, other = RemoveLimit(plan, tab, id)
            removing = reason ~= nil
        end
        if not reason and (delta == 1 or (not delta and rank < maximum)) then
            reason, detail, other = AddLimit(plan, tab, id)
        end
        if not reason then return end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(reason, 1, .59, .51, true)
        if detail then GameTooltip:AddLine(detail, 1, 1, 1, true) end
        if other and btn.hovered then ShowRelation(btn, other, removing) end
    end

    local function CanLearn(tab, id)
        local _, _, tier, _, rank, maximum, _, meets = GetTalentInfo(tab, id)
        local _, _, spent = GetTalentTabInfo(tab)
        return meets and tier and spent and rank and maximum and (tier-1)*5 <= spent
            and UnitCharacterPoints("player") > 0 and rank < maximum, rank
    end

    -- Shared by background warmup and normal tree refreshes. Never cache the
    -- placeholder or leave the previous node's art on a reused button.
    local function SetNodeIcon(button, path)
        local icon = button.icon
        if path and button.iconPath == path and icon:GetTexture() then return end
        if path and DFUI.TrySetTexture(icon, path) then
            button.iconPath = path
        else
            button.iconPath = nil
            icon:SetTexture(nil)
            icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end

    local function CreateTalentButton(tabIndex, talentIndex, tier, column)
        local treeFrame = treeFrames[tabIndex].frame
        local button = CreateFrame('Button', nil, treeFrame)
        button:SetWidth(NODE_SIZE)
        button:SetHeight(NODE_SIZE)
        button:SetFrameLevel(treeFrames[tabIndex].inset:GetFrameLevel() + 5)
        local x, y = NodeCenter(tier, column)
        button:SetPoint("CENTER", treeFrame, "TOPLEFT", x, y)

        NodeLayer(button, "BACKGROUND", NODE_SIZE * 78/40, "shadow")
        button.glow = NodeLayer(button, "BACKGROUND", NODE_SIZE * 84/40, "greenglow")
        button.glow:SetBlendMode("ADD")
        button.glow:SetAlpha(0)
        button.glow:Hide()
        local icon = button:CreateTexture(nil, "BORDER")
        icon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
        icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
        -- 客户端去色后仍可能保留白色高光。独立遮罩压暗图标，不影响边框和悬停高光。
        button.lockShade = button:CreateTexture(nil, "ARTWORK")
        button.lockShade:SetTexture(0, 0, 0, 1)
        button.lockShade:SetAllPoints(icon)
        button.border = NodeLayer(button, "OVERLAY", NODE_SIZE)
        button.hoverBorder = NodeLayer(button, "OVERLAY", NODE_SIZE)
        button.hoverBorder:SetBlendMode("ADD")
        button.hoverBorder:SetAlpha(0)
        button.hoverBorder:Hide()
        button.hoverLevel, button.hoverStrength = 0, 1
        button.tier, button.column = tier, column
        button.relationBorder = NodeLayer(button, "OVERLAY", NODE_SIZE + 4, "yellow")
        button.relationBorder:SetBlendMode("ADD")
        button.relationBorder:Hide()

        -- 数字用黑色描边贴在图标内侧，完整等级由天赋提示显示。
        button.rankText = NewText(button, "count")
        button.rankText:SetPoint("CENTER", button, "BOTTOMRIGHT", -7, 8)
        -- 已学页左上显示方案目标，不是待加点数。底片与文字都不接管鼠标。
        local goal = NewText(button, "stack")
        goal:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
        goal:SetTextColor(.6, .85, 1)
        button.plannedRank = goal
        button.planBacking = button:CreateTexture(nil, "ARTWORK")
        button.planBacking:SetTexture(.02, .12, .18, .94)
        button.planBacking:SetPoint("TOPLEFT", goal, "TOPLEFT", -2, 1)
        button.planBacking:SetPoint("BOTTOMRIGHT", goal, "BOTTOMRIGHT", 2, -1)
        goal:Hide()
        button.planBacking:Hide()

        button.icon = icon
        button.tabIndex = tabIndex
        button.talentIndex = talentIndex

        button:RegisterForClicks('LeftButtonUp', 'RightButtonUp')

        function button:ShowTalentTooltip(delta)
            ClearFocus()
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            local tab, id = self.tabIndex, self.talentIndex
            local plan = GetCurrentPlan()
            if learnMode == 'planned' and plan then
                local name, _, _, _, rank, maximum = GetPlannedTalentInfo(tab, id)
                if not name or not rank or not maximum then GameTooltip:Hide() return end
                local data = DFUI_TalentDescriptions
                local current = data and rank > 0 and data[GetTalentSpellForRank(tab, id, rank)]
                local following = data and rank < maximum and data[GetTalentSpellForRank(tab, id, rank+1)]
                if current or following then
                    GameTooltip:SetText((current or following).name or name, 1, 1, 1)
                else
                    GameTooltip:SetTalent(tab, id)
                end
                GameTooltip:AddLine(DFUI.L("规划").." " .. rank .. "/" .. maximum, .60, .95, 1)
                if current then
                    GameTooltip:AddLine(DFUI.L("当前等级"), 0, 1, 0)
                    GameTooltip:AddLine(current.desc, 1, .82, 0, true)
                end
                if following then
                    GameTooltip:AddLine(DFUI.L("下一等级"), 0, 1, 0)
                    GameTooltip:AddLine(following.desc, 1, .82, 0, true)
                end
                PlanHint(self, plan, rank, maximum, delta)
            else
                GameTooltip:SetTalent(tab, id)
                local target = plan and plan[tab][id]
                if target and target > 0 then
                    local _, _, _, _, actual, maximum = GetTalentInfo(tab, id)
                    if not actual or not maximum then GameTooltip:Hide() return end
                    GameTooltip:AddLine(string.format(DFUI.L("已学 %d/%d  →  目标 %d/%d"),actual,maximum,target,maximum), .60, .95, 1)
                    local gap = target - actual
                    if gap > 0 then
                        GameTooltip:AddLine(string.format(DFUI.L("距方案目标还差 %d 级"),gap), .60, .95, 1)
                    elseif gap == 0 then
                        GameTooltip:AddLine(DFUI.L("已达到方案目标"), .4, 1, .45)
                    else
                        GameTooltip:AddLine(string.format(DFUI.L("已超过方案目标 %d 级"),-gap), .60, .95, 1)
                    end
                    if CanLearn(tab, id) then
                        GameTooltip:AddLine(DFUI.L("左键将实际学习 1 级。"), 1, .82, 0)
                    end
                end
            end
            GameTooltip:Show()
        end

        local function Adjust(btn, delta)
            if not ChangePlan(btn.tabIndex, btn.talentIndex, delta) and btn.hovered and GameTooltip:IsOwned(btn) then
                btn:ShowTalentTooltip(delta)
            end
        end

        button:SetScript('OnClick', function()
            if InsertTalentLink(this.tabIndex, this.talentIndex) then return end
            if this.pending or not CanInteract() then return end
            if learnMode == 'planned' then
                if arg1 == 'LeftButton' then Adjust(this, 1)
                elseif arg1 == 'RightButton' then Adjust(this, -1) end
            else
                -- 已学模式：左键学习天赋
                if arg1 ~= 'LeftButton' then return end
                local ready,rank = CanLearn(this.tabIndex, this.talentIndex)
                if not ready then return end
                -- 事件可能早于等级更新。只有实际升阶或等待超时才允许同节点再次提交。
                local now = GetTime()
                if this.requestRank == rank and now < this.requestUntil then return end
                this.requestRank, this.requestUntil = rank, now + 3
                this.motionRank=rank
                LearnTalent(this.tabIndex, this.talentIndex)
            end
        end)

        button:SetScript('OnEnter', function()
            focus.owner = this
            this.hovered = true
            this.hoverBorder:Show()
            this:SetScript("OnUpdate", FadeNode)
            this:ShowTalentTooltip()
        end)

        button:SetScript('OnLeave', function()
            if focus.owner == this then ClearFocus(); focus.owner = nil end
            this.hovered = nil
            this:SetScript("OnUpdate", FadeNode)
            DFUI.tools.LeavePanelTip()
        end)

        button:SetScript("OnHide", function()
            if focus.owner == this then ClearFocus(); focus.owner = nil end
            DFUI.tools.LeavePanelTip()
            this.motionRank=nil
            if DFUI.Motion then DFUI.Motion.stop(this,"talent") end
            this.hovered, this.hoverLevel = nil, 0
            this:SetScript("OnUpdate", nil)
            this.hoverBorder:SetAlpha(0)
            this.hoverBorder:Hide()
        end)

        -- 滚轮加减点（仅规划模式）
        button:EnableMouseWheel(true)
        button:SetScript('OnMouseWheel', function()
            if not this.pending and learnMode == 'planned' and arg1 ~= 0 and CanInteract() then
                Adjust(this, arg1 > 0 and 1 or -1)
            end
        end)

        DFUI.GuardPanelPress(button,function() return learnMode,GetCurrentPlan(),combatEpoch,InCombat() and 1 or 0 end)
        return button
    end

    local function ResetBranches(tabIndex)
        treeFrames[tabIndex].linkCount, treeFrames[tabIndex].arrowCount = 0, 0
        for tier = 1, 8 do
            for col = 1, 4 do
                local node = branchArrays[tabIndex][tier][col]
                node.id = nil
                node.down = 0
                node.right = 0
                node.rightArrow = 0
                node.leftArrow = 0
                node.topArrow = 0
            end
        end
        for i = 1, table.getn(branchTextures[tabIndex]) do
            branchTextures[tabIndex][i]:Hide()
            branchTextures[tabIndex][i].shadow:Hide()
        end
        for i = 1, table.getn(arrowTextures[tabIndex]) do
            arrowTextures[tabIndex][i]:Hide()
        end
    end

    -- 同一条依赖按格绘制，长连线和节点共用中心点。
    local function DrawLink(tab, x, y, vertical, state)
        local tree = treeFrames[tab]
        tree.linkCount = tree.linkCount + 1
        local link = branchTextures[tab][tree.linkCount]
        if not link then
            link = Rectangle(tree.branchFrame, "BORDER", 1, 1, 1, 1, 1, 1)
            link.shadow = Rectangle(tree.branchFrame, "BACKGROUND", 1, 1, 0.025, 0.018, 0.012, 0.85)
            link.shadow:SetPoint("CENTER", link, "CENTER", 0, 0)
            branchTextures[tab][tree.linkCount] = link
        end
        local w, h = vertical and 2 or STEP_X, vertical and stepY or 2
        link:SetWidth(w)
        link:SetHeight(h)
        link.shadow:SetWidth(w + 2)
        link.shadow:SetHeight(h + 2)
        link:ClearAllPoints()
        link:SetPoint("CENTER", tree.branchFrame, "TOPLEFT", x, y)
        TintSegment(link, state)
        link.shadow:Show()
        link:Show()
        return link
    end

    local function DrawArrow(tab, x, y, direction, state)
        local tree = treeFrames[tab]
        tree.arrowCount = tree.arrowCount + 1
        local arrow = arrowTextures[tab][tree.arrowCount]
        if not arrow then
            arrow = tree.arrowFrame:CreateTexture(nil, "ARTWORK")
            arrow:SetTexture("Interface\\TalentFrame\\UI-TalentArrows")
            arrow:SetBlendMode("ADD") -- 1.12 / DXVK 下原图黑底
            arrow:SetWidth(15)
            arrow:SetHeight(15)
            arrowTextures[tab][tree.arrowCount] = arrow
        end
        arrow.direction = direction
        TintSegment(arrow, state)
        arrow:ClearAllPoints()
        arrow:SetPoint("CENTER", tree.arrowFrame, "TOPLEFT", x, y)
        arrow:Show()
        return arrow
    end

    local function Segment(node, field, state, highlight)
        if not highlight then node[field] = state; return end
        local tex = node[field .. "Art"]
        if tex and node[field] ~= 0 then
            focus.segments[tex] = node[field]
            TintSegment(tex, 1)
        end
    end

    DrawTalentLines = function(tabIndex, buttonTier, buttonColumn, tier, column, requirementsMet, highlight)
        local state = requirementsMet and 1 or -1
        local grid = branchArrays[tabIndex]
        if not grid[tier] or not grid[tier][column] then return end
        if buttonColumn == column then
            for i = tier, buttonTier - 1 do
                Segment(grid[i][column], "down", state, highlight)
            end
            Segment(grid[buttonTier][buttonColumn], "topArrow", state, highlight)
        elseif buttonTier == tier then
            for i = math.min(column, buttonColumn), math.max(column, buttonColumn) - 1 do
                Segment(grid[tier][i], "right", state, highlight)
            end
            Segment(grid[tier][buttonColumn], buttonColumn < column and "rightArrow" or "leftArrow", state, highlight)
        end
    end

    local function SetTalentPrereqs(tabIndex, buttonTier, buttonColumn, forceDesaturated, tierUnlocked, ...)
        local requirementsMet
        if tierUnlocked and not forceDesaturated then
            requirementsMet = 1
        else
            requirementsMet = nil
        end

        for i = 1, arg.n, 3 do
            local tier = arg[i]
            local column = arg[i+1]
            local isLearnable = arg[i+2]
            if not isLearnable or forceDesaturated then
                requirementsMet = nil
            end
            if tier and column then
                DrawTalentLines(tabIndex, buttonTier, buttonColumn, tier, column, requirementsMet)
            end
        end
        return requirementsMet
    end

    local function DrawBranches(tabIndex)
        local arrowOffset = NODE_SIZE / 2 + 5
        for tier = 1, 8 do
            for col = 1, 4 do
                local node = branchArrays[tabIndex][tier][col]
                local x, y = NodeCenter(tier, col)
                if node.down ~= 0 then node.downArt = DrawLink(tabIndex, x, y - stepY/2, true, node.down) end
                if node.right ~= 0 then node.rightArt = DrawLink(tabIndex, x + STEP_X/2, y, false, node.right) end
                if node.topArrow ~= 0 then node.topArrowArt = DrawArrow(tabIndex, x, y + arrowOffset, "top", node.topArrow) end
                if node.leftArrow ~= 0 then node.leftArrowArt = DrawArrow(tabIndex, x - arrowOffset, y, "left", node.leftArrow) end
                if node.rightArrow ~= 0 then node.rightArrowArt = DrawArrow(tabIndex, x + arrowOffset, y, "right", node.rightArrow) end
            end
        end
    end

    local function PaintNode(button, rank, maximum, eligible, hasPoints, planned)
        local selectable = eligible and hasPoints and rank < maximum
        local dimmed = rank == 0 and not selectable
        local state
        if dimmed then
            state = eligible and "gray" or "locked"
        elseif selectable then
            state = "green"
        elseif rank >= maximum then
            state = "yellow"
        else
            state = "gray"
        end

        if state ~= button.nodeState then
            button.nodeState = state
            SetNodeArt(button.border, state)
            SetNodeArt(button.hoverBorder, state)
            if selectable then
                selectableGlows[button.glow] = true
                button.glow:Show()
            else
                selectableGlows[button.glow] = nil
                button.glow:Hide()
            end
        end
        -- 未满且无点的彩色节点和零级灰图标共用银框，悬停强度不能只随边框更新。
        local strength = dimmed and 0.4 or 1
        if strength ~= button.hoverStrength then
            button.hoverStrength = strength
            button.hoverBorder:SetAlpha(button.hoverLevel * strength)
        end
        -- 图标在事件刷新时重设纹理，去色也要重新应用。
        button.icon:SetDesaturated(dimmed and 1 or nil)
        if dimmed then
            button.lockShade:SetAlpha(eligible and 0.25 or 0.70)
            button.lockShade:Show()
            button.rankText:Hide()
        else
            button.lockShade:Hide()
            button.rankText:SetText(tostring(rank))
            if planned and rank > 0 then
                button.rankText:SetTextColor(.6, .85, 1)
            elseif selectable then
                button.rankText:SetTextColor(.4, 1, .4)
            elseif state == "gray" then
                button.rankText:SetTextColor(1, 1, 1)
            else
                button.rankText:SetTextColor(1, .82, 0)
            end
            button.rankText:Show()
        end
    end

    Update = function()
        if not planData or not frame:IsVisible() then return end

        ClearFocus()
        local isPlanned = (learnMode == 'planned')
        local plan = GetCurrentPlan()

        for tabIndex = 1, 3 do
            local name, _, realPointsSpent = GetTalentTabInfo(tabIndex)
            local pointsSpent = (isPlanned and plan) and plan[tabIndex].points or realPointsSpent
            local tree = treeFrames[tabIndex]
            if name and realPointsSpent then
                -- 系名居中，两侧随名称宽度展开。规划模式为右侧已学点数留位。
                tree.header:SetPoint("CENTER", tree.frame, "TOP", (isPlanned and plan) and -16 or 9, -POINTS_H - 36)
                tree.header:SetText(name)
                tree.pointsText:SetText(tostring(pointsSpent))
                if isPlanned and plan then
                    tree.learned:SetText(DFUI.L("已学").." " .. realPointsSpent)
                    tree.learned:Show()
                    tree.pointsText:SetTextColor(.6, .85, 1)
                else
                    tree.learned:Hide()
                    tree.pointsText:SetTextColor(1, .82, 0)
                end
            end

            ResetBranches(tabIndex)

            -- 预填充 branchArrays.id 并缓存 GetTalentInfo 结果（避免重复 C-bridge 调用）
            local numTalents = GetNumTalents(tabIndex) or 0
            local ready = name and realPointsSpent and tree.nodeCount and numTalents>=tree.nodeCount
            local talentCache = {}
            local lower = pointsBelow[tabIndex]
            for tier = 1, 8 do lower[tier] = 0 end
            for talentIndex = 1, numTalents do
                local tName, tIcon, tTier, tCol, tRank, tMax, tExc, tPrereq = GetTalentInfo(tabIndex, talentIndex)
                talentCache[talentIndex] = { tName, tIcon, tTier, tCol, tRank, tMax, tExc, tPrereq }
                if tName and tRank and tMax and branchArrays[tabIndex][tTier] and branchArrays[tabIndex][tTier][tCol] then
                    branchArrays[tabIndex][tTier][tCol].id = talentIndex
                    if isPlanned and plan then
                        lower[tTier] = lower[tTier] + (plan[tabIndex][talentIndex] or 0)
                    end
                else
                    ready=nil
                end
            end
            -- A partial tree cannot establish prerequisites. Repaint it atomically on recovery.
            if not ready then
                tree.pointsText:SetText("-")
                tree.learned:Hide()
                for i=1,tree.nodeCount or 0 do
                    local b=talentButtons[tabIndex.."_"..i]
                    selectableGlows[b.glow]=nil
                    b.pending,b.nodeState=true,nil
                    b:Hide()
                end
                numTalents=0
            end
            local spent = 0
            for tier = 1, 8 do
                spent, lower[tier] = spent + lower[tier], spent
            end

            for talentIndex = 1, numTalents do
                local buttonKey = tabIndex .. '_' .. talentIndex
                local button = talentButtons[buttonKey]
                if button then
                    -- 从缓存读取天赋数据
                    local cached = talentCache[talentIndex]
                    local talentName, iconTexture, tier, column, rank, maxRank = cached[1], cached[2], cached[3], cached[4], cached[5], cached[6]
                    -- 规划模式用规划 rank 覆盖
                    if isPlanned and plan then
                        rank = plan[tabIndex][talentIndex] or 0
                    end

                    if talentName then
                        if button.pending then
                            button.pending=nil
                            button:Show()
                            button:EnableMouse(true)
                            button:EnableMouseWheel(true)
                        end
                        SetNodeIcon(button, iconTexture)
                        local plannedR = (plan and plan[tabIndex][talentIndex]) or 0
                        if not isPlanned and plannedR > 0 then
                            button.plannedRank:SetText(DFUI.L("拟") .. plannedR)
                            button.planBacking:Show()
                            button.plannedRank:Show()
                        else
                            button.planBacking:Hide()
                            button.plannedRank:Hide()
                        end

                        -- 条件计算解锁状态
                        local cp1
                        if isPlanned and plan then
                            cp1 = MAX_TALENT_POINTS - plan.points
                        else
                            cp1 = UnitCharacterPoints('player')
                        end
                        local tierUnlocked = ((tier - 1) * 5 <= ((isPlanned and plan) and lower[tier] or pointsSpent))

                        -- 获取前置条件（缓存结果供后续 SetTalentPrereqs 使用）
                        local prereqResults
                        if isPlanned then
                            prereqResults = { GetPlannedPrereqs(tabIndex, talentIndex) }
                        else
                            prereqResults = { GetTalentPrereqs(tabIndex, talentIndex) }
                        end
                        -- 从缓存结果判断前置是否全部满足
                        local prereqsMaxed = 1
                        for pi = 1, table.getn(prereqResults), 3 do
                            if prereqResults[pi] and prereqResults[pi+1] and not prereqResults[pi+2] then
                                prereqsMaxed = nil
                                break
                            end
                        end

                        PaintNode(button, rank, maxRank, prereqsMaxed and tierUnlocked, cp1 > 0, isPlanned)
                        if DFUI.Motion then
                            if isPlanned or not button:IsVisible() then
                                button.motionRank=nil
                                DFUI.Motion.stop(button,"talent")
                            elseif button.motionRank and rank~=button.motionRank then
                                if rank>button.motionRank and GetTime()<=button.requestUntil then
                                    DFUI.Motion.talent(button)
                                end
                                button.motionRank=nil
                            end
                        end

                        -- 分支线条（复用已缓存的 prereqResults）
                        local forceDesaturated
                        if cp1 <= 0 and rank == 0 then
                            forceDesaturated = 1
                        else
                            forceDesaturated = nil
                        end
                        local tierUnlocked2 = tierUnlocked and 1 or nil
                        SetTalentPrereqs(tabIndex, tier, column, forceDesaturated, tierUnlocked2, unpack(prereqResults))
                    end
                end
            end
            DrawBranches(tabIndex)
        end
        frame:SetScript("OnUpdate", next(selectableGlows) and PulseSelectable or nil)

        -- 已学页左键会实际学习，只在空规划中提示模拟操作。
        if isPlanned and plan and plan.points == 0 then frame.planHint:Show() else frame.planHint:Hide() end
        if isPlanned and plan then
            frame.planSummary:SetText(DFUI.L("已规划").." " .. plan.points .. "/" .. MAX_TALENT_POINTS)
            frame.planSummary:Show()
            frame.pointsLabel:SetText(DFUI.L("剩余点数"))
            frame.pointsLeft:SetText(tostring(MAX_TALENT_POINTS - plan.points))
            frame.pointsLeft:SetTextColor(.6, .85, 1)
        else
            frame.planSummary:Hide()
            frame.pointsLabel:SetText(DFUI.L("可用天赋点"))
            frame.pointsLeft:SetText(tostring(UnitCharacterPoints("player")))
            frame.pointsLeft:SetTextColor(.4, 1, .4)
        end

        if focus.owner and focus.owner.hovered and GameTooltip:IsOwned(focus.owner) then
            focus.owner:ShowTalentTooltip()
        end
        -- 更新方案标签文字
        if frame.planLabel and planData then
            frame.planLabel:SetText(string.format(DFUI.L("方案 %d"),planData.selectedPlan).."/"..MAX_PLANS)
        end
    end

    -- Build a hidden shell, one tree or one node at a time. Only an explicit
    -- open may initialise the saved plan, paint live ranks or play sounds.
    local nextTree, tab, id = 1, 1, 1
    local function PrepareTalentStep(background)
        if not frame then
            CreateMainFrame()
            return
        end
        if nextTree <= 3 then
            local count = GetNumTalents(nextTree) or 0
            if count == 0 or not GetTalentTabInfo(nextTree) then return true, true end
            -- Custom eighth tiers compress all three trees before any node is placed.
            for index = 1, count do
                local _, _, tier = GetTalentInfo(nextTree, index)
                if not tier then return true, true end
                if tier and tier > 7 then stepY = 46 break end
            end
            CreateTreeFrame(nextTree)
            -- During a manual open, reveal one background per frame instead
            -- of submitting all three trees to the renderer in the final step.
            if frame:IsVisible() then treeFrames[nextTree].frame:Show() end
            nextTree = nextTree + 1
            return
        end
        while tab <= 3 do
            local count = GetNumTalents(tab) or 0
            if count == 0 then return true, true end
            if id <= count then break end
            tab, id = tab+1, 1
        end
        if tab > 3 then return true end
        local name, icon, tier, column = GetTalentInfo(tab, id)
        if name and tier and column then
            local button = CreateTalentButton(tab, id, tier, column)
            talentButtons[tab .. "_" .. id] = button
            treeFrames[tab].nodeCount=id
            CacheTalentSpells(tab, id, tier, column)
            if background and icon then SetNodeIcon(button, icon) end
            if treeFrames[tab].frame:IsVisible() then
                button.pending=true
                button:EnableMouse(false)
                button:EnableMouseWheel(false)
                SetNodeArt(button.border,"locked")
                button.lockShade:SetAlpha(.70)
            end
        else
            -- 主动打开也可能遇到尚未到齐的数据。保留进度，重试时从该节点继续。
            return true, true
        end
        id = id + 1
    end

    DFUI:PreparePanel(function()
        if planData or UnitLevel("player") < 10 then return true end
        if not frame then
            for i = 1, 3 do
                if not GetTalentTabInfo(i) or (GetNumTalents(i) or 0) == 0 then return true end
            end
        end
        return PrepareTalentStep(true)
    end)

    local function ShowTalents()
        if not planData then InitPlanData() end
        for i=1,3 do treeFrames[i].frame:Show() end
        if not frame:IsVisible() then frame:Show() end
        -- 受控自愈：默认关闭；/dftexfix heal 实验证实"重设可救活缺图"后由 /dftexfix auto 1|2 启用
        -- 每次开面板至多 3 次 SetTexture（非每帧）；auto 1=仅 GetTexture 为 nil 时，auto 2=强制
        local healMode = DFUI_CUR_PROFILE and DFUI_CUR_PROFILE['TexFixAutoHeal']
        for i = 1, 3 do
            local tf = treeFrames[i]
            local t = tf and tf.illust
            local p = tf and tf.inset and tf.inset.illustPath
            if healMode and t and p and (healMode == 2 or not t:GetTexture()) then
                t:SetTexture(nil); t:SetTexture(p)
            end
            -- 比例修正必须在 Show 之后算（此时 inset 才有真实尺寸），且必须在自愈 SetTexture 之后，
            -- 否则重设纹理会把采样窗口打回全采 → 插画纵向拉长。原来这里写死 SetTexCoord(0,1,0,1)。
            if t and tf.inset then
                DFUI.FitIllustCrop(t, tf.inset, DFUI.DFBG_SRC_W, DFUI.DFBG_SRC_H)
            end
        end
        Update()
    end

    local function ToggleFrame()
        if frame and frame:IsVisible() then frame:Hide() return end
        if not frame then CreateMainFrame() end
        if tab<=3 then
            -- Show the shell immediately. Keep incomplete nodes non-interactive
            -- until live ranks, prerequisites and the plan can be painted together.
            local retries=0
            local function fill()
                local tree=nextTree
                local done,incomplete=PrepareTalentStep(true)
                if incomplete then
                    retries=retries+1
                    if retries>=12 then frame:Hide() return true end
                    return false,true
                end
                retries=0
                if done then ShowTalents() return true end
                return false,nextTree~=tree
            end
            if DFUI:StagePanel(frame,fill) then
                frame.pointsLabel:SetText(DFUI.L("正在加载天赋…"))
                frame:Show()
                return
            end
            repeat
                local done,incomplete=PrepareTalentStep()
                if incomplete then return end
            until tab>3
        end
        ShowTalents()
    end

    local eventFrame = CreateFrame('Frame')
    eventFrame:RegisterEvent('CHARACTER_POINTS_CHANGED')
    eventFrame:RegisterEvent('PLAYER_LEVEL_UP')
    eventFrame:RegisterEvent('PLAYER_REGEN_DISABLED')
    eventFrame:RegisterEvent('PLAYER_REGEN_ENABLED')
    eventFrame:RegisterEvent('PLAYER_ENTERING_WORLD')
    eventFrame:SetScript('OnEvent', function()
        if event == 'PLAYER_REGEN_DISABLED' then
            fighting = true
            -- Keep the viewer open, but invalidate any press crossing a combat boundary.
            combatEpoch=combatEpoch+1
        elseif event == 'PLAYER_REGEN_ENABLED' or event == 'PLAYER_ENTERING_WORLD' then
            fighting = nil
            combatEpoch=combatEpoch+1
        else
            Update()
        end
    end)

    -- _G['SLASH_BLFTALENTS1'] = '/ttest'
    -- _G.SlashCmdList['BLFTALENTS'] = ToggleFrame

    -- keybind hook
    _G.ToggleTalentFrame = function()
        if UnitLevel('player') < 10 then
            return
        end

        ToggleFrame()
        if frame:IsVisible() then
            pcall(PlaySound, "TalentScreenOpen")
            UpdateMicroButtons()
        end
    end

    -- micromenu pushed hook
    -- totaly bad place but cant move it elsewhere because of bad code organisation
    local originalUpdateMicroButtons = UpdateMicroButtons
    _G.UpdateMicroButtons = function()
        originalUpdateMicroButtons()
        if frame and frame:IsVisible() then
            TalentMicroButton:SetButtonState('PUSHED', 1)
        else
            TalentMicroButton:SetButtonState('NORMAL')
        end
        if DFUI and DFUI.menuframe and DFUI.menuframe:IsVisible() then
            MainMenuMicroButton:SetButtonState('PUSHED', 1)
        end
    end
end)
