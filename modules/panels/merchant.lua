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
    heading:SetText(MERCHANT or DFUI.L("出售商品"))
    recentLabel:SetText(BUYBACK or DFUI.L("最近售出"))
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
                count:SetText(GetMerchantNumItems()..(DFUI.L(" 件商品")))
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
    -- Vanilla does not always expose a buyback link. Only use an unambiguous
    -- name / icon match from items observed in this merchant session.
    local seen={}
    local function remember(link,icon)
        local _,_,name=string.find(link or "","%[(.-)%]")
        if not name or not icon then return end
        local key=name.."\n"..icon
        if seen[key]==nil then seen[key]=link
        elseif seen[key]~=link then seen[key]=false end
    end
    local function snapshot()
        seen={}
        if GetContainerNumSlots and GetContainerItemLink and GetContainerItemInfo then
            for bag=0,4 do
                for s=1,GetContainerNumSlots(bag) or 0 do
                    remember(GetContainerItemLink(bag,s),GetContainerItemInfo(bag,s))
                end
            end
        end
        if GetInventoryItemLink and GetInventoryItemTexture then
            for s=1,19 do remember(GetInventoryItemLink("player",s),GetInventoryItemTexture("player",s)) end
        end
    end
    local function buybackLink(id,name,icon)
        local link=GetBuybackItemLink and GetBuybackItemLink(id)
        if link then return link end
        return name and icon and seen[name.."\n"..icon] or nil
    end
    local popup="DFUI_CONFIRM_EXPENSIVE_ITEM"
    local pending
    local function dismiss()
        if not pending then return end
        pending=nil
        StaticPopup_Hide(popup)
    end
    local function details(id,buyback)
        if buyback then
            local n,tex,p,q=GetBuybackItemInfo(id)
            return n,tex,p,q,buybackLink(id,n,tex)
        end
        local n,tex,p,q,stock=GetMerchantItemInfo(id)
        return n,tex,p,q,GetMerchantItemLink(id),stock
    end
    StaticPopupDialogs[popup]={
        text="%s",button1="确认",button2=CANCEL,timeout=0,hideOnEscape=1,
        OnCancel=function() pending=nil end,
        OnAccept=function()
            local v=pending
            pending=nil
            if not v or not MerchantFrame:IsVisible() or MerchantFrame.selectedTab~=v.tab
                or MerchantFrame.page~=v.page or (CursorHasItem and CursorHasItem()) then return end
            if v.id<1 or v.id>(v.buyback and GetNumBuybackItems() or GetMerchantNumItems()) then return end
            local name,icon,price,size,link,stock=details(v.id,v.buyback)
            if name~=v.name or icon~=v.icon or price~=v.price or size~=v.size or link~=v.link
                or (stock and stock>=0 and stock<v.packs) or GetMoney()<v.total then
                DFUI.Inventory:Message("商品、库存或余额已变化，请重新确认。")
                return
            end
            if v.buyback then BuybackItem(v.id) else BuyMerchantItem(v.id,v.packs) end
        end,
    }
    local function confirm(id,buyback,packs,drag)
        local name,icon,price,size,link,stock=details(id,buyback)
        if not name or not price then return true end
        local total=price*packs
        if total<500000 then return false end
        if drag then
            DFUI.Inventory:Message("单次总价达到 50 金，请右键购买并确认。")
            return true
        end
        if stock and stock>=0 and stock<packs then return true end
        dismiss()
        pending={id=id,tab=MerchantFrame.selectedTab,page=MerchantFrame.page,buyback=buyback,
            name=name,icon=icon,price=price,size=size,link=link,packs=packs,total=total}
        local cost=string.format("%d 金 %d 银 %d 铜",math.floor(total/10000),math.mod(math.floor(total/100),100),math.mod(total,100))
        local prompt=string.format("确认%s「%s」×%d？\n总价 %s",buyback and "回购" or "购买",name,(size or 1)*packs,cost)
        if not StaticPopup_Show(popup,prompt) then pending=nil end
        return true
    end
    local function protect(button,recent)
        local click=button:GetScript("OnClick")
        if not click then return end
        button:SetScript("OnClick",function()
            if recent and MerchantFrame.selectedTab~=1 then return end
            local back=recent or MerchantFrame.selectedTab==2
            local id=recent and GetNumBuybackItems() or button:GetID()
            if not id or id<1 or id>(back and GetNumBuybackItems() or GetMerchantNumItems()) then return end
            local ctrl=IsControlKeyDown and IsControlKeyDown()
            local shift=IsShiftKeyDown and IsShiftKeyDown()
            local alt=IsAltKeyDown and IsAltKeyDown()
            if alt or ctrl or shift then
                local name,_,price,size,link,stock=details(id,back)
                if not name then return end
                if ctrl then
                    if arg1=="LeftButton" then
                        if link then DressUpItemLink(link)
                        else DFUI.Inventory:Message("无法获取物品链接，未购买或回购。") end
                    end
                elseif alt then DFUI.HandleAltItemLink(arg1,link)
                elseif arg1=="LeftButton" and ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
                    if link then ChatFrameEditBox:Insert(link) end
                elseif not back then
                    -- Native Shift-click falls back to buying a single item when it cannot split.
                    size=size or 1
                    if size<1 or size~=(button.count or 1) or stock==0 then return end
                    -- 补货时原生按钮可能仍缓存售罄。此时原生 Shift 右键会直接购买。
                    local cached=button.numInStock
                    if type(cached)=="number" and (cached==0 or (stock~=nil and cached~=stock)) then
                        MerchantFrame_Update()
                        return
                    end
                    local limit
                    if size>1 then
                        local _,_,item=string.find(link or "","item:(%d+)")
                        if not item then return end
                        local _,_,_,_,_,_,n=GetItemInfo(item)
                        limit=n
                    else limit=GetMerchantItemMaxStack(id) end
                    if not limit or limit<=1 then return end
                    local packs=math.floor(limit/size)
                    if price and price>0 then packs=math.min(packs,math.floor(GetMoney()/price)) end
                    if stock and stock>0 then packs=math.min(packs,stock) end
                    -- 能拆分时交回原点击脚本：原生函数打开数量框，替换了
                    -- MerchantItemButton_OnClick 的批量购买插件也能接到这次点击。
                    if packs>0 then return click() end
                end
                return
            end
            if not confirm(id,back,1,not back and arg1=="LeftButton") then return click() end
        end)
        local drag=button:GetScript("OnDragStart")
        if drag then
            button:SetScript("OnDragStart",function()
                if (IsAltKeyDown and IsAltKeyDown()) or (IsControlKeyDown and IsControlKeyDown())
                    or (IsShiftKeyDown and IsShiftKeyDown()) then return end
                if not recent and MerchantFrame.selectedTab==1 and not confirm(button:GetID(),false,1,true) then return drag() end
            end)
        end
    end
    local recent=MerchantBuyBackItemItemButton
    local quick=recent and recent:GetScript("OnClick")
    if quick then
        recent:SetScript("OnClick",function()
            if MerchantFrame.selectedTab==1 and GetNumBuybackItems()>0 then return quick() end
        end)
        protect(recent,true)
        DFUI.GuardPanelPress(recent,function() return buybackIdentity(GetNumBuybackItems()) end)
    end
    -- 数量框确认可能早于 MERCHANT_UPDATE。只包装商品按钮，保留原生每组换算和购买流程。
    for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE or 0) do
        local button = getglobal("MerchantItem"..i.."ItemButton")
        if button then protect(button,false) DFUI.GuardPanelPress(button,itemIdentity) end
        local split = button and button.SplitStack
        if split then
            button.SplitStack = function(owner, amount)
                if owner ~= quantityOwner() or not offer or not MerchantFrame:IsVisible()
                    or MerchantFrame.selectedTab ~= 1 or offerChanged(amount) then return end
                offer = nil
                if not confirm(owner:GetID(),false,amount/(owner.count or 1)) then return split(owner, amount) end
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
        if pending and (pending.page~=MerchantFrame.page or pending.tab~=tab) then dismiss() end
        lastPage, lastTab = MerchantFrame.page, tab
        local selected = customBg.Tabs[tab]
        if selected and selected ~= customBg.selectedTab then
            customBg.selectedTab:SetSelected(false)
            selected:SetSelected(true)
            customBg.selectedTab = selected
        end
    end
    hooksecurefunc("MerchantFrame_Update", sync)
    HookScript(MerchantFrame, "OnHide", function() cancelQuantity() dismiss() seen={} end)
    DFUI.AttachPageWheel(MerchantFrame, MerchantPrevPageButton, MerchantNextPageButton)

    CenterFrame(MerchantFrame)
    HookScript(MerchantFrame, "OnShow", function()
        snapshot()
        customBg:Show()
    end)

    local callbacks = {}
    DFUI:NewCallbacks("Merchant", callbacks)
end)
