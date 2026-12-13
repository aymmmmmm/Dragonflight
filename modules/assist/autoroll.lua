----------------------------------------------------------------------
-- DFUI.Assist  --  自动 Roll（按物品品质分别设置）
-- START_LOOT_ROLL 的 arg1 = rollID，arg2 = 持续时间。部分服务器立即
-- roll 会失败，故入队列、延迟 ~0.3s 后再 RollOnLoot。
-- RollOnLoot(rollID, rollType)：0=放弃 / 1=需求 / 2=贪婪（与 DFUI
--   loot/roll.lua 一致）。
--
-- 每个品质独立模式（存 DFUI 档案 Assist 段）：
--   rollGray  灰白(quality<=1)  rollGreen 绿(2)  rollBlue 蓝(3)  rollEpic 紫橙(>=4)
--   模式值：0=放弃 / 1=需求 / 2=贪婪 / 3=不自动（跳过，留给玩家手点）
----------------------------------------------------------------------

local L = DFUI.Assist.L

local DELAY = 0.3
local pending = {}   -- rollID -> 仅保留一条待执行请求

function DFUI.Assist:CancelAutoRoll(id)
    if id then pending[id] = nil else pending = {} end
end

-- 品质 -> 配置键
local function qualityKey(q)
    if type(q) ~= "number" then return nil end
    if q >= 4 then return "rollEpic" end
    if q == 3 then return "rollBlue" end
    if q == 2 then return "rollGreen" end
    if q == 0 or q == 1 then return "rollGray" end
end

-- 品质未知或配置无效时交给玩家手动处理。
local function modeForQuality(q)
    local key = qualityKey(q)
    local m = key and DFUI:GetTempDB("Assist", key)
    if m == 0 or m == 1 or m == 2 then return m end
end

DFUI.Assist:register({
    key = "autoRoll",
    title = L["autoRoll"],
    desc = L["autoRollDesc"],
    default = false,
    cancelOn = { rollGray=true, rollGreen=true, rollBlue=true, rollEpic=true },
    cancel = function(self, key)
        if key and self.cancelOn[key] then
            for id, request in pairs(pending) do
                if qualityKey(request.quality) == key then pending[id] = nil end
            end
        else
            DFUI.Assist:CancelAutoRoll()
        end
    end,
    events = {
        START_LOOT_ROLL = function(self)
            local id = arg1
            local rolls = DFUI.LootRoll
            if not id or not rolls then return end
            local round = rolls:Start(id, arg2)
            if not round or round.autoSeen or not rolls:IsOpen(round) then return end
            round.autoSeen = true
            local _, _, _, quality = GetLootRollItemInfo(id)
            local m = modeForQuality(quality)
            pending[id] = m and { t = GetTime(), round = round, quality = quality, roll = m }
        end,
        CANCEL_LOOT_ROLL = function(self)
            if arg1 and DFUI.LootRoll then DFUI.LootRoll:Cancel(arg1) end
        end,
    },
    onUpdate = function(self, elapsed)
        if not next(pending) then return end
        local now = GetTime()
        for id, p in pairs(pending) do
            if now - p.t >= DELAY then
                pending[id] = nil
                local rolls = DFUI.LootRoll
                if rolls and rolls:IsOpen(p.round) then
                    local _, _, _, quality = GetLootRollItemInfo(id)
                    if quality == p.quality and modeForQuality(quality) == p.roll then
                        rolls:Submit(p.round, p.roll, true)
                    end
                end
            end
        end
    end,
})
