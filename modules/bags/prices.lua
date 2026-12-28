local N=DFUI.Tweaks
local prices
-- The merchant marker also needs the price when tooltip prices are disabled.
local vendorBook
local function database()
    if not vendorBook then
        -- The item catalog follows the client even when optional UI adjustments are off.
        vendorBook=N:TurtleClient() and DFUI_Libs.loadVendorTurtle() or DFUI_Libs.loadVendorVanilla()
    end
    return vendorBook
end
function DFUI.Inventory:VendorValue(id)
    if id then return database()[tonumber(id)] end
end
local nameIndex,indexed
local requested={}
local function lookup(name)
    if not name or not prices then return end
    -- 1.12 sometimes exposes only the name in a mail or auction tooltip.
    -- Build the cache on demand, never resolve ambiguous matches by guessing.
    -- 一次重建要遍历整个售价库，每个查不到的名字只触发一次，两次重建至少隔 60 秒。
    -- 其他名字触发重建后，新缓存的物品同样会进入索引。
    if not indexed or (nameIndex[name]==nil and not requested[name] and GetTime()-indexed>=60) then
        requested[name]=true
        nameIndex={}
        for id in pairs(prices) do
            local title=GetItemInfo(id)
            if title then
                if nameIndex[title]~=nil then nameIndex[title]=false else nameIndex[title]=id end
            end
        end
        indexed=GetTime()
    end
    if nameIndex[name] then return "item:"..nameIndex[name] end
end
-- 拍卖出售格和待寄附件的物品仍锁定在背包里。同名物品的链接不同时不猜测，改查名称索引。
local function carried(name)
    if not name or not prices then return end
    local found
    for bag=0,4 do
        for slot=1,GetContainerNumSlots(bag) or 0 do
            local link=GetContainerItemLink(bag,slot)
            if link and link~=found and string.find(link,"["..name.."]",1,true) then
                if found then return lookup(name) end
                found=link
            end
        end
    end
    return found or lookup(name)
end
function DFUI.Inventory:VendorMoney(copper)
    return string.format("%d金 %d银 %d铜",math.floor(copper/10000),math.mod(math.floor(copper/100),100),math.mod(copper,100))
end
local function multi(link,_,_,count) return link,count end
local methods={
    SetHyperlink=function(s) return s end,
    SetBagItem=function(b,i)
        local _,count=GetContainerItemInfo(b,i)
        return GetContainerItemLink(b,i),count
    end,
    SetInventoryItem=function(u,i) return GetInventoryItemLink(u,i),GetInventoryItemCount(u,i) end,
    SetQuestLogItem=function(t,i)
        local _,count
        if t=="choice" then _,_,count=GetQuestLogChoiceInfo(i)
        elseif t=="reward" then _,_,count=GetQuestLogRewardInfo(i) end
        return GetQuestLogItemLink(t,i),count
    end,
    SetQuestItem=function(t,i) return multi(GetQuestItemLink(t,i),GetQuestItemInfo(t,i)) end,
    SetLootItem=function(i) return multi(GetLootSlotLink(i),GetLootSlotInfo(i)) end,
    SetLootRollItem=function(i) return multi(GetLootRollItemLink(i),GetLootRollItemInfo(i)) end,
    SetInboxItem=function(i,j)
        local name,_,count=GetInboxItem(i)
        return GetInboxItemLink and GetInboxItemLink(i,j) or lookup(name),count
    end,
    SetSendMailItem=function()
        local name,_,count=GetSendMailItem()
        return GetSendMailItemLink and GetSendMailItemLink() or carried(name),count
    end,
    SetMerchantItem=function(i)
        local _,_,_,count=GetMerchantItemInfo(i)
        return GetMerchantItemLink(i),count
    end,
    SetAuctionItem=function(t,i) return multi(GetAuctionItemLink(t,i),GetAuctionItemInfo(t,i)) end,
    SetAuctionSellItem=function()
        local name,_,count=GetAuctionSellItemInfo()
        return carried(name),count
    end,
    SetTradePlayerItem=function(i) return multi(GetTradePlayerItemLink(i),GetTradePlayerItemInfo(i)) end,
    SetTradeTargetItem=function(i) return multi(GetTradeTargetItemLink(i),GetTradeTargetItemInfo(i)) end,
    SetCraftItem=function(i,j) if i and j then return GetCraftReagentItemLink(i,j) end end,
    SetCraftSpell=function(i) if i then return GetCraftItemLink(i) end end,
    SetTradeSkillItem=function(i,j)
        if not i then return end
        if j then return GetTradeSkillReagentItemLink(i,j) end
        return GetTradeSkillItemLink(i)
    end,
}
local function install(tip,key,resolve)
    N:After(tip,key,function(t,a,b)
        if not t then return end
        if t:NumLines()==0 then DFUI.ItemCompare:Capture(t) return end
        local ok,link,count=pcall(resolve,a,b)
        if not ok or type(link)~="string" then DFUI.ItemCompare:Capture(t) return end
        if DFUI.ItemCompare.collecting then DFUI.ItemCompare:Capture(t,link,key,a,b) end
        local before=t:NumLines()
        DFUI.ItemInfo:Append(t,link,key)
        if t:NumLines()>before and t:IsShown() then t:Show() end
        if not prices or not N:On(9) then return end
        local _,_,id=string.find(link,"item:(%d+)")
        local value=prices[tonumber(id)]
        if not value then return end
        local name=t:GetName()
        for i=1,t:NumLines() do
            local line=_G[name.."TextLeft"..i]
            if line and line:GetText()==DFUI.L("商人收购价") then return end
        end
        t:AddDoubleLine(DFUI.L("商人收购价"),DFUI.Inventory:VendorMoney(value),.75,.82,.91,1,.84,.36)
        if type(count)=="number" and count>1 then
            t:AddDoubleLine(DFUI.L("整组").." × "..count,DFUI.Inventory:VendorMoney(value*count),.75,.82,.91,1,.84,.36)
        end
        if t:IsShown() then t:Show() end
    end)
end
N:Login(function()
    if not GameTooltip or not (DFUI.tempDB.Items.enabled or DFUI.tempDB.ItemCompare.enabled) then return end
    if DFUI.tempDB.Items.enabled then
        DFUI:NewCallbacks("Items",{vendorPrice=function()
            if N:On(9) and not prices then
                prices=database()
            end
        end})
    end
    for key,resolve in pairs(methods) do install(GameTooltip,key,resolve) end
    if ItemRefTooltip then install(ItemRefTooltip,"SetHyperlink",methods.SetHyperlink) end
end)
