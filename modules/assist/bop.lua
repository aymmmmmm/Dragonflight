----------------------------------------------------------------------
-- DFUI.Assist  --  自动确认绑定拾取（BoP）
-- LOOT_BIND_CONFIRM 的 arg1 = 战利品槽位。
----------------------------------------------------------------------

local L = DFUI.Assist.L

-- 两个入口共用确认逻辑。1.12 无 ConfirmLootSlot，沿用 LootSlot 再次拾取。
function DFUI.Assist.ConfirmBindSlot(slot)
    if not slot then return end
    if ConfirmLootSlot then
        ConfirmLootSlot(slot)
    else
        LootSlot(slot)
    end
    if StaticPopup_Hide then StaticPopup_Hide("LOOT_BIND") end
end

DFUI.Assist:register({
    key = "autoBoP",
    title = L["autoBoP"],
    desc = L["autoBoPDesc"],
    default = false,
    events = {
        LOOT_BIND_CONFIRM = function(self)
            DFUI.Assist.ConfirmBindSlot(arg1)
        end,
    },
})
