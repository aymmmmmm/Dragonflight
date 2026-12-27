----------------------------------------------------------------------
-- DFUI.Assist  --  自动攻击（仅已进战斗时确保普攻）
--
-- AttackTarget() 是 toggle：已在攻击时再调用会“停止”攻击。
-- 1.12 中 PLAYER_ENTER_COMBAT / PLAYER_LEAVE_COMBAT = 近战自动攻击
-- 开始 / 停止（非进出战斗），用它维护 isAttacking 防止误 toggle。
--
-- 安全策略：仅当自己已处于战斗中、目标可攻击、且当前未在普攻时才开打，
-- 绝不主动开战（避免误触发 PvP / 打中立单位）。
----------------------------------------------------------------------

local L = DFUI.Assist.L

local isAttacking = false
local pendingUntil = 0

-- 右键姓名板可以独立启用。被动记录普攻事件不受辅助模块开关影响，
-- 两个入口共用一次请求，防止切目标和普攻确认事件之间重复 toggle。
local tracker = CreateFrame("Frame")
local owners = {}
function DFUI.Assist.WatchAttack(owner)
    owners[owner or true]=true
    if tracker.started then return end
    tracker.started=true
    tracker:RegisterEvent("PLAYER_ENTER_COMBAT")
    tracker:RegisterEvent("PLAYER_LEAVE_COMBAT")
    tracker:RegisterEvent("PLAYER_LEAVING_WORLD")
end
function DFUI.Assist.UnwatchAttack(owner)
    if not owners[owner] then return end
    owners[owner]=nil
    if next(owners) then return end
    tracker:UnregisterAllEvents()
    tracker.started,isAttacking,pendingUntil=nil,false,0
end
tracker:SetScript("OnEvent", function()
    isAttacking = event == "PLAYER_ENTER_COMBAT"
    pendingUntil = 0
end)

local function ensureAttack()
    if isAttacking or GetTime() < pendingUntil then return end
    if not UnitAffectingCombat("player") then return end
    if not UnitExists("target") then return end
    if UnitIsDeadOrGhost("target") then return end
    if not UnitCanAttack("player", "target") then return end
    -- 骑乘中不自动开打：AttackTarget() 会报 ERR_ATTACK_MOUNTED，
    -- 被 dismount 模块捕获连锁下马（用户要的是手动按键才下马，进战斗不掉马）
    if DFUI.Assist.IsMounted and DFUI.Assist.IsMounted() then return end
    pendingUntil = GetTime() + .5
    AttackTarget()
end
DFUI.Assist.EnsureAttack = ensureAttack

-- 切换目标或进入战斗时的自动触发只针对已在战斗中的敌对目标，中立目标由玩家自己开打。
-- 右键姓名板是玩家的明确操作，直接走 EnsureAttack，不受此限制。
local function autoAttack()
    if not UnitAffectingCombat("target") then return end
    if not UnitIsEnemy("player", "target") then return end
    ensureAttack()
end

DFUI.Assist:register({
    key = "autoAttack",
    load = DFUI.Assist.WatchAttack,
    title = L["autoAttack"],
    desc = L["autoAttackDesc"],
    events = {
        PLAYER_TARGET_CHANGED = function(self) autoAttack() end,
        PLAYER_REGEN_DISABLED = function(self) autoAttack() end,
    },
})
