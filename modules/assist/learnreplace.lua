----------------------------------------------------------------------
-- DFUI.Assist  --  学会法术通知 + 替换动作条
-- 移植 Automatonex Lern2Spell。学到更高等级法术后，把动作条上仍是
-- 旧等级的对应按钮自动替换成新学的最高等级，并聊天提示。
--
-- 原版依赖 Ace SpecialEvents-LearnSpell + Gratuity；DFUI 自包含，
-- 改为自实现法术书快照 diff（LEARNED_SPELL_IN_TAB 触发）+ libtipscan
-- 读动作条按钮当前法术名/等级。
----------------------------------------------------------------------

local L = DFUI.Assist.L
local scanner = DFUI_Libs.libtipscan:GetScanner("DFUIAssistLearn")

local snapshot, recheck

-- 同一次扫描取得最高等级和拾取索引。技能书不完整时不能推断旧最高等级。
local function buildSnapshot()
    local snap = {}
    for t = 1, GetNumSpellTabs() or 0 do
        local _, _, offset, num = GetSpellTabInfo(t)
        if not offset or not num then return end
        for id = offset + 1, offset + num do
            local name, rank = GetSpellName(id, BOOKTYPE_SPELL)
            if not name or name == "" then return end
            local _, _, n = string.find(rank or "", "(%d+)$")
            n = tonumber(n) or 1
            if not snap[name] or n > snap[name].num then
                snap[name] = {num=n, id=id, rank=rank or ""}
            end
        end
    end
    if next(snap) then return snap end
end

local function refresh(self)
    snapshot, recheck = nil, nil
    if DFUI.Assist:IsEnabled(self.key) then snapshot = buildSnapshot() end
end

local function warn()
    DFUI.Assist.Print(DFUI.L("未能自动升级技能，请核对动作条等级。"))
end

-- 一次事件最多扫一轮动作条。只操作与上次快照完全相符的旧最高等级。
local function replaceOnBars(old, current)
    local blocked = DFUI.ActionProfiles.Blocked
    if blocked() then warn() return end
    for btn = 1, 120 do
        if HasAction(btn) and not GetActionText(btn) then
            scanner:SetAction(btn)
            local name, rank = scanner:GetLine(1)
            local before, after = old[name], current[name]
            if before and after and after.num > before.num and (rank or "") == before.rank then
                if blocked() then warn() return end
                local spell, level = GetSpellName(after.id, BOOKTYPE_SPELL)
                if spell ~= name or (level or "") ~= after.rank then warn() return end
                PickupSpell(after.id, BOOKTYPE_SPELL)
                if not CursorHasSpell() or CursorHasItem() then warn() return end
                local ok = pcall(PlaceAction, btn)
                if CursorHasSpell() and not CursorHasItem() then ClearCursor() end
                if not ok or not HasAction(btn) or GetActionText(btn) then warn() return end
                scanner:SetAction(btn)
                local placed, actual = scanner:GetLine(1)
                if placed ~= name or (actual or "") ~= after.rank then warn() return end
                if DFUI.Motion then DFUI.Motion.rank(btn) end
                DFUI.Assist.Print(string.format(L["learnReplaceFmt"], btn, name, after.rank))
            end
        end
    end
end

DFUI.Assist:register({
    key = "autoLearnReplace",
    title = L["autoLearnReplace"],
    desc = L["autoLearnReplaceDesc"],
    load = refresh,
    refresh = refresh,
    events = {
        PLAYER_REGEN_ENABLED = function(self)
            if recheck then refresh(self) end
        end,
        LEARNED_SPELL_IN_TAB = function(self)
            local old = snapshot
            snapshot = nil
            snapshot = buildSnapshot()
            -- 跳过本次写入仍要更新基准，不能在下一次学习时误升玩家保留的低等级。
            if UnitAffectingCombat("player") then recheck = true warn() return end
            if not old or not snapshot then warn() return end
            for name, spell in pairs(snapshot) do
                if old[name] and spell.num > old[name].num then
                    replaceOnBars(old, snapshot)
                    return
                end
            end
        end,
    },
})
