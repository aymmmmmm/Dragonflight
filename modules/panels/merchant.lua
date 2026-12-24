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
    customBg:SetPoint("BOTTOMRIGHT", MerchantFrame, "BOTTOMRIGHT", -36, 56)
    DFUI.StylePanelTitle(customBg, MerchantNameText, nil, {leftInset=60})

    DFUI.AttachPortrait(customBg, MerchantFramePortrait)

    -- 商品 5 行，回购 6 行。保留原生行距、物品按钮、价格与数量的父子关系。
    local inset = DFUI.CreateRetailInset(customBg, {
        name="DFUI_MerchantInset", anchors={4,-59,-5,77}, levelOffset=0,
    })
    inset:Show()
    -- 10.1 的 BuybackBG 只提亮内衬，不能盖到槽框、名称和价格上。
    local wash = inset:CreateTexture(nil, "BORDER")
    wash:SetTexture(1,1,1,.2)
    wash:SetPoint("TOPLEFT", customBg, "TOPLEFT", 7,-60)
    wash:SetPoint("BOTTOMRIGHT", customBg, "BOTTOMRIGHT", -7,26)
    wash:Hide()
    local repairInset = DFUI.CreateRetailInset(customBg, {
        anchors={4,-367,-170,27}, levelOffset=0,
    })
    local recentInset = DFUI.CreateRetailInset(customBg, {
        anchors={168,-367,-5,27}, levelOffset=0,
    })

    -- 与背包使用同一套三段金边，金额和钱币仍由原生 MoneyFrame 排版。
    local moneyInset = DFUI.CreateRetailInset(customBg, {
        anchors={165,-417,-5,4}, levelOffset=0,
    })
    moneyInset:Show()
    local function coinPiece(part, width, x)
        local tex = moneyInset:CreateTexture(nil, "BORDER")
        tex:SetTexture(DFUI:GetInfoOrCons("tex").."bags\\coin-"..part..".tga")
        tex:SetWidth(width)
        tex:SetHeight(19)
        tex:SetPoint("BOTTOMRIGHT",customBg,"BOTTOMRIGHT",x,6)
    end
    coinPiece("left",8,-158)
    coinPiece("middle",143,-15)
    coinPiece("right",8,-7)

    local function move(region, point, target, edge, x, y)
        if not region then return end
        region:ClearAllPoints()
        region:SetPoint(point, target, edge, x, y)
    end
    local function caption(key, x, y, width, parent)
        local label = DFUI.Typography.Apply((parent or customBg):CreateFontString(nil, "OVERLAY"), "groupTitle")
        label:SetPoint("LEFT", customBg, "TOPLEFT", x, y)
        label:SetJustifyH("LEFT")
        label:SetWidth(width)
        label:SetHeight(18)
        customBg[key] = label
        return label
    end
    local heading = caption("section", 61, -38, 116)
    local recentLabel = caption("recentLabel", 14, -394, 138, repairInset)
    local count = caption("buybackCount", 180, -38, 142)
    count:SetJustifyH("RIGHT")
    DFUI.Typography.Apply(count, "note")
    local cn = GetLocale() == "zhCN"
    heading:SetText(cn and "出售商品" or MERCHANT or "Merchant")
    recentLabel:SetText(cn and "最近售出" or BUYBACK or "Buyback")
    move(MerchantItem1, "TOPLEFT", customBg, "TOPLEFT", 11, -69)
    -- 两版原生模板的 UI-EmptySlot 和 UI-Merchant-LabelSlots 锚点一致。
    -- 保留槽影、标签凹边及原生状态染色，文字和价格各占一行区域。
    local function setupCard(key, quick)
        local item = getglobal(key)
        local button = getglobal(key.."ItemButton")
        local name = getglobal(key.."Name")
        local money = getglobal(key.."MoneyFrame")
        if name then
            DFUI.Typography.Apply(name, "rowMain")
        end
        move(name, "TOPLEFT", item, "TOPLEFT", 46, 0)
        name:SetWidth(100)
        name:SetHeight(quick and 23 or 28)
        name:SetJustifyV("MIDDLE")
        move(money, "BOTTOMLEFT", item, "TOPLEFT", 46, quick and -37 or -42)
        local rim = button:CreateTexture(nil, "OVERLAY")
        DFUI.ItemArt.FitBorder(rim, button, 36)
        rim:Hide()
        return {button=button, name=name, plate=getglobal(key.."NameFrame"), rim=rim}
    end
    local cards = {}
    for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE or 12) do
        local key = "MerchantItem"..i
        if getglobal(key) then
            if math.mod(i,2) == 0 then
                move(getglobal(key), "TOPLEFT", getglobal("MerchantItem"..(i-1)), "TOPRIGHT", 12, 0)
            end
            cards[i] = setupCard(key)
        end
    end
    local recent = setupCard("MerchantBuyBackItem", true)
    move(MerchantBuyBackItem,"TOPLEFT",customBg,"TOPLEFT",176,-374)
    -- SmallMoneyFrame 的铜币按钮自身已有 13 点右缩进。
    move(MerchantMoneyFrame,"BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-4,8)
    move(MerchantRepairAllButton,"BOTTOMRIGHT",customBg,"BOTTOMLEFT",160,32)
    move(MerchantRepairText,"LEFT",customBg,"BOTTOMLEFT",14,50)
    MerchantRepairText:SetWidth(70)
    MerchantRepairText:SetHeight(34)
    DFUI.Typography.Apply(MerchantRepairText, "body")
    move(MerchantPrevPageButton,"CENTER",customBg,"BOTTOMLEFT",25,96)
    move(MerchantNextPageButton,"CENTER",customBg,"BOTTOMRIGHT",-26,96)
    move(MerchantPageText,"BOTTOM",customBg,"BOTTOM",0,86)
    MerchantPageText:SetWidth(104)
    MerchantPageText:SetHeight(18)
    DFUI.Typography.Apply(MerchantPageText, "note")

    local function linkQuality(link)
        if not link then return end
        local hex = string.lower(string.sub(link,1,10))
        for q, color in pairs(ITEM_QUALITY_COLORS or {}) do
            if color.hex == hex then return q end
        end
        local _,_,item = string.find(link,"(item:[^|]+)")
        if item and GetItemInfo then
            local _,_,quality = GetItemInfo(item)
            return quality
        end
    end

    -- 1.12 只有 SetBuybackItem。只读隐藏提示的物品标题，避免把红色
    -- 使用条件或绿色属性行当作品质。回购序号随交易移动，不能按格缓存。
    local function buybackQuality(id)
        local quality = GetBuybackItemLink and linkQuality(GetBuybackItemLink(id))
        if quality then return quality end
        local tip = DFUI_Libs.libtipscan:GetScanner("MerchantBuyback")
        tip:SetBuybackItem(id)
        if (tip:NumLines() or 0) < 1 then return end
        local title = getglobal(tip:GetName().."TextLeft1")
        if not title or not title:GetText() then return end
        local r,g,b = title:GetTextColor()
        if not r then return end
        for q = 0, 6 do
            local qr,qg,qb = DFUI.ItemInfo:Color(q)
            if math.abs(r-qr)<.01 and math.abs(g-qg)<.01 and math.abs(b-qb)<.01 then return q end
        end
    end

    local function paintQuality(card, quality)
        card.name:SetTextColor(DFUI.ItemInfo:Color(quality))
        local special = quality and quality > 1
        if special then DFUI.ItemArt.Border(card.rim, quality) end
        DFUI.ItemArt.SlotRim(card.button, card.rim, special)
    end

    -- 原生刷新完成后再取当前页的 ID。只减弱不可用物品的纯红遮罩，
    -- 保留售罄时的半亮度和已学配方助手的独立染色。
    local function tintCards()
        local selling = MerchantFrame.selectedTab == 1
        local n = GetNumBuybackItems()
        if selling then
            paintQuality(recent, n > 0 and buybackQuality(n))
        end
        for i = 1, selling and MERCHANT_ITEMS_PER_PAGE or (BUYBACK_ITEMS_PER_PAGE or 12) do
            local card = cards[i]
            if card and card.button:IsShown() then
                local id = card.button:GetID()
                local quality
                if id and selling then
                    quality = linkQuality(GetMerchantItemLink(id))
                elseif id and id > 0 and id <= n then
                    quality = buybackQuality(id)
                end
                paintQuality(card, quality)
                local r,g,b = card.plate:GetVertexColor()
                if r and r > 0 and g == 0 and b == 0 then
                    SetItemButtonTextureVertexColor(card.button, r, r*.42, r*.36)
                    card.plate:SetVertexColor(r*.75, r*.16, r*.12)
                end
            end
        end
    end
    hooksecurefunc("MerchantFrame_Update", tintCards, true)

    local prevTab
    local function layout(tab)
        local selling = tab == 1
        if prevTab ~= tab then
            prevTab = tab
            inset:ClearAllPoints()
            inset:SetPoint("TOPLEFT",customBg,"TOPLEFT",4,-59)
            inset:SetPoint("BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-5,selling and 77 or 26)
            if selling then
                wash:Hide()
                heading:Show()
                recentInset:Show()
            else
                wash:Show()
                heading:Hide()
                recentInset:Hide()
            end
        end
        local n = GetNumBuybackItems()
        local repair = selling and CanMerchantRepair()
        if selling and (repair or n > 0) then repairInset:Show() else repairInset:Hide() end
        if selling and not repair and n > 0 then recentLabel:Show() else recentLabel:Hide() end
        if selling then
            if DFUI.Tweaks and DFUI.Tweaks:On(7) then
                count:Hide()
            else
                count:SetText(GetMerchantNumItems()..(cn and " 件商品" or ""))
                count:Show()
            end
        else
            count:SetText((BUYBACK or "Buyback").."   "..n.." / "..(BUYBACK_ITEMS_PER_PAGE or 12))
            count:Show()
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
