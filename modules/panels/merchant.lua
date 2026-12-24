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

    -- 商品 5 行，回购 6 行。保留原生行距、物品按钮、价格与数量的父子关系。
    local inset = DFUI.CreateRetailInset(customBg, {
        name="DFUI_MerchantInset", anchors={9,-58,-9,116}, levelOffset=0,
    })
    inset:Show()
    local divider = customBg:CreateTexture(nil, "ARTWORK")
    divider:SetTexture(.65, .55, .39, .48)
    divider:SetHeight(1)
    divider:SetPoint("LEFT", customBg, "BOTTOMLEFT", 10, 84)
    divider:SetPoint("RIGHT", customBg, "BOTTOMRIGHT", -10, 84)
    local function move(region, point, target, edge, x, y)
        if not region then return end
        region:ClearAllPoints()
        region:SetPoint(point, target, edge, x, y)
    end
    local function caption(key, x, y, width)
        local label = DFUI.Typography.Apply(customBg:CreateFontString(nil, "OVERLAY"), "groupTitle")
        label:SetPoint("LEFT", customBg, "TOPLEFT", x, y)
        label:SetJustifyH("LEFT")
        label:SetWidth(width)
        label:SetHeight(18)
        customBg[key] = label
        return label
    end
    local heading = caption("section", 61, -38, 116)
    local recentLabel = caption("recentLabel", 14, -386, 138)
    local count = caption("buybackCount", 232, -38, 94)
    count:SetJustifyH("RIGHT")
    DFUI.Typography.Apply(count, "note")
    local cn = GetLocale() == "zhCN"
    recentLabel:SetText(cn and "最近售出" or BUYBACK or "Buyback")
    move(MerchantItem1, "TOPLEFT", customBg, "TOPLEFT", 16, -69)
    local cards = {}
    for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE or 12) do
        local item = getglobal("MerchantItem"..i)
        if item then
            if math.mod(i,2) == 0 then
                move(item, "TOPLEFT", getglobal("MerchantItem"..(i-1)), "TOPRIGHT", 7, 0)
            end
            -- 原生价格锚在 128×78 的 NameFrame 左下角 (2,31)。换肤后该纹理
            -- 覆盖整张商品卡，名称和价格必须独立锚到商品行，不能跟着底纹移动。
            local name = getglobal("MerchantItem"..i.."Name")
            if name then
                DFUI.Typography.Apply(name, "rowMain")
                move(name, "TOPLEFT", item, "TOPLEFT", 45, 3)
                name:SetWidth(102)
                name:SetHeight(30)
                name:SetJustifyV("TOP")
            end
            move(getglobal("MerchantItem"..i.."MoneyFrame"), "BOTTOMLEFT", item, "TOPLEFT", 45, -41)
            -- 原生名称底纹继续接受售罄、不可用、已学配方染色。
            local plate = getglobal("MerchantItem"..i.."NameFrame")
            if plate then
                plate:SetTexture("Interface\\Buttons\\WHITE8X8")
                plate:SetTexCoord(0,1,0,1)
                plate:SetAlpha(.12)
                move(plate, "TOPLEFT", item, "TOPLEFT", -3, 5)
                plate:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -2, 2)
                local button = getglobal("MerchantItem"..i.."ItemButton")
                if button then
                    local rim = button:CreateTexture(nil, "OVERLAY")
                    DFUI.ItemArt.Border(rim, 1)
                    DFUI.ItemArt.FitBorder(rim, button, 36)
                    DFUI.ItemArt.SlotRim(button, rim, true)
                    cards[i] = {button=button, plate=plate, rim=rim}
                end
            end
        end
    end
    move(MerchantBuyBackItem,"TOPLEFT",customBg,"TOPLEFT",176,-368)
    move(MerchantMoneyFrame,"BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-13,7)

    -- 仅对原生刚标红的商品降低红色遮罩强度，售罄保留暗色，已学配方仍由助手染色。
    local function tintCards()
        for _, card in pairs(cards) do
            if card.button:IsShown() then
                local r,g,b = card.plate:GetVertexColor()
                if r and r > 0 and g == 0 and b == 0 then
                    SetItemButtonTextureVertexColor(card.button, r, r*.42, r*.36)
                    card.rim:SetVertexColor(1,.24,.16)
                else
                    card.rim:SetVertexColor(1,1,1)
                end
            end
        end
    end
    hooksecurefunc("MerchantFrame_Update", tintCards, true)

    local prevTab, prevSeller
    local function layout(tab)
        local selling = tab == 1
        if prevTab ~= tab then
            prevTab = tab
            inset:ClearAllPoints()
            inset:SetPoint("TOPLEFT",customBg,"TOPLEFT",9,-58)
            inset:SetPoint("BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-9,selling and 116 or 30)
            heading:SetText(selling and (cn and "出售商品" or MERCHANT or "Merchant") or (BUYBACK or "回购"))
            if selling then
                divider:Show()
                count:Hide()
            else
                divider:Hide()
                count:Show()
            end
        end
        if not selling then count:SetText(GetNumBuybackItems().." / "..(BUYBACK_ITEMS_PER_PAGE or 12)) end
        if selling and not CanMerchantRepair() and GetNumBuybackItems()>0 then
            recentLabel:Show()
        else
            recentLabel:Hide()
        end
        -- 右上角可由卖灰助手占用，启用时将页码留在翻页按钮之间。
        local seller = DFUI.Tweaks and DFUI.Tweaks:On(7) and true or false
        if seller == prevSeller then return end
        prevSeller = seller
        local side = seller and 26 or 65
        move(MerchantPrevPageButton,"CENTER",customBg,"BOTTOMLEFT",side,101)
        move(MerchantNextPageButton,"CENTER",customBg,"BOTTOMRIGHT",-side,101)
        if seller then
            move(MerchantPageText,"CENTER",customBg,"BOTTOM",0,101)
        else
            move(MerchantPageText,"RIGHT",customBg,"TOPRIGHT",-13,-38)
        end
    end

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
        layout(tab)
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
