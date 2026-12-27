----------------------------------------------------------------------
-- DFUI.Assist  --  商人自动卖灰
-- 移植 Automatonex Sell（v1 只卖灰色，不做忽略/总卖列表）。
-- Both entry points share one session and one throttled driver. A bag change
-- can invalidate a sale. Never infer proceeds from changes to the wallet.
----------------------------------------------------------------------
local L=DFUI.Assist.L
local N=DFUI.Tweaks
local GRAY_HEX=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[0] and ITEM_QUALITY_COLORS[0].hex or "|cff9d9d9d"
local driver=CreateFrame("Frame")
local session,opened,queue,manual,timer,button=0,false,{},false,0
local submitted,estimate=0,0
local function report()
    if submitted==0 then return end
    local text="已提交出售 "..submitted.." 组灰色物品，估价 "..DFUI.Inventory:VendorMoney(estimate)
    submitted,estimate=0,0
    DFUI.Inventory:Message(text)
end
local function cancel()
    report()
    queue={}
    timer=0
    driver:Hide()
end
cancel()
local function sellingTab()
    return MerchantFrame and (MerchantFrame.selectedTab==nil or MerchantFrame.selectedTab==1)
end
local function available()
    if not sellingTab() then return false end
    -- 拆分和拖动会改变实际出售的堆叠。丢弃整个队列，不在操作结束后自动续卖。
    if CursorHasItem() or (StackSplitFrame and StackSplitFrame:IsShown())
        or DFUI.Inventory.job or DFUI.Inventory.equipping then return false end
    if manual then return N:On(7) end
    return DFUI.Assist:IsEnabled("autoSell")
end
local function scan(collect)
    for bag=0,4 do
        for slot=1,GetContainerNumSlots(bag) or 0 do
            local link=GetContainerItemLink(bag,slot)
            if link and string.find(link,GRAY_HEX,1,true)==1 and DFUI.Inventory:CanSellJunk(link,bag) then
                local _,count,locked=GetContainerItemInfo(bag,slot)
                if count and count>0 and not locked then
                    if not collect then return true end
                    table.insert(queue,{bag,slot,link,count,session})
                end
            end
        end
    end
end
local function updateButton()
    if not button or not opened then return end
    if not sellingTab() or not N:On(7) then button:Hide() return end
    button:Show()
    local enabled=table.getn(queue)==0 and scan(false)
    local state=enabled and "出售灰色物品" or table.getn(queue)>0 and "正在提交出售" or "暂无可售灰色物品"
    button.help:SetHelp(state,DFUI.L("只出售符合条件的灰色物品，跳过受保护、锁定或无法核实售价的物品。"))
    button:SetEnabledDF(enabled)
    if enabled then button:Enable() else button:Disable() end
end
local function start(byClick)
    if not opened or table.getn(queue)>0 then return end
    manual=byClick
    if not available() then return end
    scan(true)
    if table.getn(queue)>0 then driver:Show() end
    updateButton()
end
local function submit(item)
    if not item or session~=item[5] then return end
    local bag,slot=item[1],item[2]
    local link=GetContainerItemLink(bag,slot)
    if link~=item[3] or not DFUI.Inventory:CanSellJunk(link,bag) then return end
    local texture,count,locked,quality=GetContainerItemInfo(bag,slot)
    if not texture or locked or count~=item[4] then return end
    if not quality or quality<0 then
        local _,_,id=string.find(link,"item:(%d+)")
        if not id then return end
        local _,_,q=GetItemInfo(tonumber(id))
        quality=q
    end
    if quality==0 then
        local price=DFUI.Inventory:VendorValue(DFUI.Inventory:ItemId(link))
        if not price or price<=0 then return end
        submitted,estimate=submitted+1,estimate+price*count
        UseContainerItem(bag,slot)
    end
end
driver:SetScript("OnUpdate",function()
    if not opened or not sellingTab() or not MerchantFrame:IsVisible() or not available() then
        cancel()
        updateButton()
        return
    end
    timer=timer+arg1
    if timer<.15 then return end
    timer=0
    submit(table.remove(queue))
    if table.getn(queue)==0 then driver:Hide() report() updateButton() end
end)
local function refresh()
    if not opened then return end
    if not sellingTab() then
        cancel()
        if button then button:Hide() end
        return
    end
    if not N:On(7) then
        if button then button:Hide() end
        if manual then cancel() end
        return
    end
    if not button then
        button=DFUI.CreateActionButton(MerchantFrame,105,"出售灰色物品",function() start(true) end,22)
        button:SetPoint("TOPRIGHT",MerchantFrame,"TOPRIGHT",-46,-35)
        button.help=DFUI.tools.HelpButton(MerchantFrame)
        button.help:SetPoint("RIGHT",button,"LEFT",-2,0)
        DFUI.env.HookScript(button,"OnHide",function() button.help:Hide() end)
    end
    updateButton()
end
DFUI.Inventory.RefreshSeller=updateButton
for _,ev in ipairs({"MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE","BAG_UPDATE","PLAYER_LEAVING_WORLD"}) do driver:RegisterEvent(ev) end
driver:SetScript("OnEvent",function()
    if event=="MERCHANT_UPDATE" or event=="BAG_UPDATE" then refresh() return end
    session=session+1
    cancel()
    opened=event=="MERCHANT_SHOW"
    if opened then refresh() start(false) elseif button then button:Hide() end
end)
N:Login(function()
    DFUI:NewCallbacks("Items",{sellJunkButton=refresh})
    N:After(_G,"MerchantFrame_Update",refresh)
end)
DFUI.Assist:register({
    key="autoSell",title=L["autoSell"],desc=L["autoSellDesc"],default=false,
    cancelOn={sellJunkButton=true},
    cancel=function(self, key, profileChanged)
        -- refresh 仅在手动入口失效时清理手动队列，自动售卖仍按独立开关运行。
        if key=="sellJunkButton" then refresh() return end
        if profileChanged or not manual then cancel() updateButton() end
    end,
})
