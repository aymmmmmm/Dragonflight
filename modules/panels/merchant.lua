setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Merchant", {
    enabled = {true},
})

DFUI:NewMod("Merchant", 5, function()
    local regions = {MerchantFrame:GetRegions()}
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region ~= MerchantFramePortrait and region:GetObjectType() == "Texture" then
            local texture = region:GetTexture()
            if texture and string.find(texture, "Merchant") then
                -- 原生刷新会重新 Show 回购四角和商品底边。
                region:SetTexture(nil)
                region:Hide()
            end
        end
    end

    MerchantFrameTab1:Hide()
    MerchantFrameTab2:Hide()
    MerchantFrameCloseButton:Hide()

    local customBg = DFUI.CreatePaperDollFrame("DFUI_MerchantBg", MerchantFrame, 384, 512, 1, -1)
    customBg:SetPoint("TOPLEFT", MerchantFrame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", MerchantFrame, "BOTTOMRIGHT", -32, 55)
    DFUI.StylePanelTitle(customBg, MerchantNameText)

    DFUI.AttachPortrait(customBg, MerchantFramePortrait)

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(MerchantFrame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

    customBg.centerFirstTab = true
    customBg:AddTab(MERCHANT or "商人", function()
        PanelTemplates_SetTab(MerchantFrame, 1)
        MerchantFrame_Update()
    end)

    customBg:AddTab(BUYBACK or "回购", function()
        PanelTemplates_SetTab(MerchantFrame, 2)
        MerchantFrame_Update()
    end)

    -- 换页和回购复用同一批按钮，原生 SplitStack 在确认时才读按钮 ID。
    local function quantityOwner()
        if not StackSplitFrame or not StackSplitFrame:IsShown() or not StackSplitFrame.owner then return end
        for i = 1, MERCHANT_ITEMS_PER_PAGE do
            if StackSplitFrame.owner == getglobal("MerchantItem"..i.."ItemButton") then
                return StackSplitFrame.owner
            end
        end
    end
    local offer
    local function cancelQuantity()
        offer = nil
        if quantityOwner() then StackSplitFrame:Hide() end
    end
    local function offerChanged(amount)
        local owner = quantityOwner()
        if not owner then return false end
        local id = owner:GetID()
        if id > GetMerchantNumItems() then return true end
        local name, _, price, quantity, stock = GetMerchantItemInfo(id)
        -- Native 1.12 divides the selected amount by the last painted count.
        if not name or stock == 0 or (owner.count or 1)~=(quantity or 1) then return true end
        if offer and (offer.id ~= id or offer.name ~= name or offer.link ~= GetMerchantItemLink(id)
            or offer.price ~= price or offer.quantity ~= quantity) then return true end
        if amount then
            local size = quantity or 1
            if size < 1 or amount < 1 or math.mod(amount, size) ~= 0 then return true end
            local packs = amount / size
            return (price and price > 0 and packs * price > GetMoney())
                or (stock and stock > 0 and packs > stock)
        end
    end
    local function buybackIdentity(id)
        if not id or id<1 then return MerchantFrame.selectedTab,0 end
        local name,icon,price,size=GetBuybackItemInfo(id)
        return MerchantFrame.selectedTab,id,name,icon,price,size,GetBuybackItemLink and GetBuybackItemLink(id)
    end
    local function itemIdentity(button)
        local tab,id = MerchantFrame.selectedTab,button:GetID()
        if tab~=1 then return buybackIdentity(id) end
        local name, icon, price, size, stock = GetMerchantItemInfo(id)
        return tab,id,name,icon,price,size,GetMerchantItemLink(id),stock
    end
    local recent=MerchantBuyBackItemItemButton
    local quick=recent and recent:GetScript("OnClick")
    if quick then
        recent:SetScript("OnClick",function()
            if MerchantFrame.selectedTab==1 and GetNumBuybackItems()>0 then return quick() end
        end)
        DFUI.GuardPanelPress(recent,function() return buybackIdentity(GetNumBuybackItems()) end)
    end
    -- 数量框确认可能早于 MERCHANT_UPDATE。只包装商品按钮，保留原生每组换算和购买流程。
    for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE or 0) do
        local button = getglobal("MerchantItem"..i.."ItemButton")
        if button then DFUI.GuardPanelPress(button,itemIdentity) end
        local split = button and button.SplitStack
        if split then
            button.SplitStack = function(owner, amount)
                if owner ~= quantityOwner() or not offer or not MerchantFrame:IsVisible()
                    or MerchantFrame.selectedTab ~= 1 or offerChanged(amount) then return end
                offer = nil
                return split(owner, amount)
            end
        end
    end
    hooksecurefunc("OpenStackSplitFrame", function()
        offer = nil
        local owner = quantityOwner()
        if not owner then return end
        local id = owner:GetID()
        local name, _, price, quantity = GetMerchantItemInfo(id)
        offer = {id=id, name=name, link=GetMerchantItemLink(id), price=price, quantity=quantity}
    end, true)
    local lastPage, lastTab
    local function sync()
        local tab = MerchantFrame.selectedTab
        if tab == 1 then
            local pages = math.ceil(GetMerchantNumItems() / MERCHANT_ITEMS_PER_PAGE)
            MerchantFrame.page = math.max(1, math.min(MerchantFrame.page, pages))
            -- 本机只在 OnShow 计算按钮状态，修理完成后的 MERCHANT_UPDATE 也需重算。
            if MerchantRepairAllIcon and CanMerchantRepair() then
                local _, canRepair = GetRepairAllCost()
                if canRepair then
                    SetDesaturation(MerchantRepairAllIcon, nil)
                    MerchantRepairAllButton:Enable()
                else
                    SetDesaturation(MerchantRepairAllIcon, 1)
                    MerchantRepairAllButton:Disable()
                end
            end
        end
        if lastPage ~= MerchantFrame.page or lastTab ~= tab or offerChanged() then cancelQuantity() end
        lastPage, lastTab = MerchantFrame.page, tab
        local selected = customBg.Tabs[tab]
        if selected and selected ~= customBg.selectedTab then
            customBg.selectedTab:SetSelected(false)
            selected:SetSelected(true)
            customBg.selectedTab = selected
        end
    end
    hooksecurefunc("MerchantFrame_Update", sync)
    HookScript(MerchantFrame, "OnHide", cancelQuantity)
    DFUI.AttachPageWheel(MerchantFrame, MerchantPrevPageButton, MerchantNextPageButton)

    CenterFrame(MerchantFrame)
    HookScript(MerchantFrame, "OnShow", function()
        customBg:Show()
    end)

    local callbacks = {}
    DFUI:NewCallbacks("Merchant", callbacks)
end)
