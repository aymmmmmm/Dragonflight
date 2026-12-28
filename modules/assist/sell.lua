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
local function notify(count,value)
    DFUI.Inventory:Message("已提交出售 "..count.." 组灰色物品，估价 "..DFUI.Inventory:VendorMoney(value))
end
local function report()
    if submitted==0 then return end
    local count,value=submitted,estimate
    submitted,estimate=0,0
    local ok,err=pcall(notify,count,value)
    if not ok then DFUI:ReportError("Sell/report",err) end
end
local function cancel()
    session=session+1
    queue={}
    timer=0
    driver:Hide()
    report()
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
                    table.insert(collect,{bag,slot,link,count,session})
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
    local visit,pending=session,{}
    manual=byClick
    if not available() then return end
    local ok,err=pcall(scan,pending)
    if not ok then DFUI:ReportError("Sell/scan",err) return end
    if session~=visit or not opened or table.getn(queue)>0 then return end
    queue=pending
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
        -- A tooltip scan or price hook can close/reopen the merchant or
        -- replace the bag slot. UseContainerItem outside a sale uses the item.
        if not available() or DFUI.Inventory:Protected(link,bag) then return end
        local icon,n,busy,q=GetContainerItemInfo(bag,slot)
        if not icon or busy or n~=count or (q and q>0) or GetContainerItemLink(bag,slot)~=link then return end
        if not sellingTab() or not MerchantFrame:IsVisible() or not opened or session~=item[5] then return end
        UseContainerItem(bag,slot)
        if session==item[5] then submitted,estimate=submitted+1,estimate+price*count end
    end
end
local function step()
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
end
driver:SetScript("OnUpdate",function()
    local visit=session
    local ok,err=pcall(step)
    if not ok then
        if visit==session then
            cancel()
            if button then button:Disable() end
        end
        DFUI:ReportError("Sell/submit",err)
    end
end)
-- 原生包按打开顺序堆叠，ContainerFrame1 不一定是最上面的随身包。
local function sellerAnchor()
    if not DFUI_MerchantBg then return MerchantFrame end
    local pack=DFUI.Inventory.pack
    if pack and pack:IsShown() then return pack end
    local anchor,highest
    for i=1,NUM_CONTAINER_FRAMES or 12 do
        local frame=_G["ContainerFrame"..i]
        if frame and frame:IsShown() then
            local id=frame:GetID()
            if id and id>=0 and id<=4 then
                local top=(frame:GetTop() or 0)*(frame:GetEffectiveScale() or 1)
                if not highest or top>highest then anchor,highest=frame,top end
            end
        end
    end
    return anchor or MainMenuBarBackpackButton or MerchantFrame
end

-- 只移动商人窗口的按钮。帮助跟随按钮，不扫描背包、不改变出售队列。
local function positionButton()
    if not opened or not sellingTab() or not N:On(7) then return end
    local anchor=sellerAnchor()
    if button.sellerAnchor~=anchor then
        button.sellerAnchor=anchor
        button:ClearAllPoints()
        if anchor==MerchantFrame then
            button:SetPoint("TOPRIGHT",anchor,"TOPRIGHT",-46,-35)
        else
            button:SetClampedToScreen(true)
            button:SetPoint("BOTTOMRIGHT",anchor,"TOPRIGHT",0,6)
        end
    end
end

local function watchBag(frame)
    if not frame then return end
    DFUI.env.HookScript(frame,"OnShow",positionButton)
    DFUI.env.HookScript(frame,"OnHide",positionButton)
end
local function watchBags()
    for i=1,NUM_CONTAINER_FRAMES or 12 do watchBag(_G["ContainerFrame"..i]) end
    -- 首次打开商人时可能还在使用独立背包。组合背包分步创建，完成后再绑定。
    local inv=DFUI.Inventory
    if inv.pack then
        watchBag(inv.pack)
    else
        N:After(inv,"MakePack",function()
            if inv.pack and not button.watchedPack then
                watchBag(inv.pack)
                button.watchedPack=true
            end
        end)
    end
end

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
        button.help=DFUI.tools.HelpButton(MerchantFrame)
        button.help:SetPoint("RIGHT",button,"LEFT",-2,0)
        DFUI.env.HookScript(button,"OnHide",function() button.help:Hide() end)
    end
    if DFUI_MerchantBg and not button.watchingBags then
        watchBags()
        button.watchingBags=true
    end
    positionButton()
    updateButton()
end
DFUI.Inventory.RefreshSeller=updateButton
-- A merchant session is shared by the manual button and Assist. Listening
-- to bag changes between visits is unnecessary even if either is enabled.
local function setOpen(open)
    if opened==open then return end
    opened=open
    for _,ev in ipairs({"MERCHANT_UPDATE","BAG_UPDATE","PLAYER_LEAVING_WORLD"}) do
        if open then driver:RegisterEvent(ev) else driver:UnregisterEvent(ev) end
    end
    if not open and button then button:Hide() end
end
local function syncSeller()
    if not driver.ready then return end
    local wanted=N:On(7) or DFUI.Assist:IsEnabled("autoSell")
    if wanted and not driver.started then
        driver.started=true
        driver:RegisterEvent("MERCHANT_SHOW")
        driver:RegisterEvent("MERCHANT_CLOSED")
        -- Turning the feature on mid-visit may expose the button. Only a
        -- real MERCHANT_SHOW may begin an automatic sale.
        if MerchantFrame and MerchantFrame.IsVisible and MerchantFrame:IsVisible() then
            setOpen(true)
            refresh()
        end
    elseif not wanted and driver.started then
        driver.started=nil
        driver:UnregisterEvent("MERCHANT_SHOW")
        driver:UnregisterEvent("MERCHANT_CLOSED")
        setOpen(false)
        cancel()
    end
end
function DFUI.Inventory.WatchSeller()
    driver.ready=true
    syncSeller()
end
driver:SetScript("OnEvent",function()
    if not driver.started then return end
    if event=="MERCHANT_UPDATE" or event=="BAG_UPDATE" then refresh() return end
    cancel()
    setOpen(event=="MERCHANT_SHOW")
    if opened then refresh() start(false) end
end)
N:Login(function()
    if not DFUI.tempDB.Items.enabled or not N:Own(7) then return end
    DFUI.Inventory.WatchSeller()
    DFUI:NewCallbacks("Items",{sellJunkButton=refresh})
    N:After(_G,"MerchantFrame_Update",refresh)
end)
DFUI.Assist:register({
    key="autoSell",title=L["autoSell"],desc=L["autoSellDesc"],
    load=DFUI.Inventory.WatchSeller,
    refresh=syncSeller,
    cancelOn={sellJunkButton=true},
    cancel=function(self, key, profileChanged)
        -- refresh 仅在手动入口失效时清理手动队列，自动售卖仍按独立开关运行。
        if key=="sellJunkButton" then syncSeller() refresh() return end
        if profileChanged or not manual then cancel() updateButton() end
    end,
})
