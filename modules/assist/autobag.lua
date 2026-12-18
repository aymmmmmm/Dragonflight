----------------------------------------------------------------------
-- DFUI.Assist  --  自动打开背包
-- 商人/邮箱/交易时开包，关闭对话后收回（仅收回我们打开的）。
-- 用 IsBagOpen + ToggleBag（确保态），避免 OpenAllBags 的 toggle 坑。
----------------------------------------------------------------------

local L = DFUI.Assist.L

local opened = {}   -- [bagIndex] = true 表示这次是我们打开的

local active = {}
local function openBags(owner)
    local inv=DFUI.Inventory
    if inv:External() then return end
    if inv:Combined() then
        inv:Open(owner)
        return
    end
    active[owner]=true
    for i = 0, 4 do
        if not IsBagOpen(i) then
            ToggleBag(i)
            opened[i] = true
        end
    end
end

local function closeBags(owner)
    local inv=DFUI.Inventory
    inv:Close(owner)
    active[owner]=nil
    if next(active) then return end
    if inv:External() or inv:Combined() then opened={} return end
    for i = 0, 4 do
        if opened[i] and IsBagOpen(i) then
            ToggleBag(i)
        end
        opened[i] = nil
    end
end

DFUI.Assist:register({
    key = "autoBag",
    title = L["autoBag"],
    desc = L["autoBagDesc"],
    default = true,
    events = {
        MERCHANT_SHOW   = function() openBags("merchant") end,
        MERCHANT_CLOSED = function() closeBags("merchant") end,
        MAIL_SHOW       = function() openBags("mail") end,
        MAIL_CLOSED     = function() closeBags("mail") end,
        TRADE_SHOW      = function() openBags("trade") end,
        TRADE_CLOSED    = function() closeBags("trade") end,
    },
    cancel = function()
        -- 关闭辅助功能后不再接管后续的关窗事件，银行仍由原生事件管理。
        opened,active={},{}
        local owners=DFUI.Inventory.autoOpened
        if owners then
            owners.mail,owners.trade=nil,nil
            if not next(owners) then DFUI.Inventory.autoOpened=nil end
        end
    end,
})
