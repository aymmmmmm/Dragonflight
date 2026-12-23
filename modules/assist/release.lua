----------------------------------------------------------------------
-- DFUI.Assist  --  自动释放灵魂（回尸）
-- 默认关闭。死亡后延迟回尸，给“被复活”留窗口；已被复活则不回尸。
-- 硬核角色请勿开启。
----------------------------------------------------------------------

local L = DFUI.Assist.L

local DELAY = 2.0
local pendingAt = nil
local function cancelRelease()
    pendingAt = nil
end

DFUI.Assist:register({
    key = "autoRelease",
    title = L["autoRelease"],
    desc = L["autoReleaseDesc"],
    default = false,
    cancel = cancelRelease,
    events = {
        PLAYER_DEAD = function(self)
            pendingAt = pendingAt or GetTime()
        end,
        -- 收到复活邀请后把本次决定留给玩家，即使仍处于死亡状态。
        RESURRECT_REQUEST = cancelRelease,
        PLAYER_ALIVE = cancelRelease,
        PLAYER_UNGHOST = cancelRelease,
    },
    onUpdate = function(self, elapsed)
        if not pendingAt then return end
        if not UnitIsDeadOrGhost("player") or UnitIsGhost("player") then
            cancelRelease()
            return
        end
        if GetTime() - pendingAt < DELAY then return end
        cancelRelease()
        -- 可用灵魂石或萨满复生时，由玩家在死亡弹窗中选择。
        if HasSoulstone and HasSoulstone() then return end
        RepopMe()
    end,
})
