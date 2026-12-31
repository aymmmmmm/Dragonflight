setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Merchant", {
    bulkBuy = {false,"checkbox",nil,nil,"物品与商人",1,"商人批量购买","Ctrl + Shift 右键点击商品，选择最多五组，确认总价后逐组购买。"},
    enabled = {true},
})

-- This queue owns only Ctrl-Shift-right-click. Never retry an unanswered purchase.
local function bulkBuyer()
    local L=DFUI.L
    local order,box
    local function ready()
        return DFUI.tempDB.Merchant.bulkBuy and DFUI.tempDB.Merchant.enabled
            and MerchantFrame:IsVisible() and MerchantFrame.selectedTab==1
            and not (CursorHasItem and CursorHasItem()) and not (CursorHasSpell and CursorHasSpell())
            and not (CursorHasMoney and CursorHasMoney()) and not (SpellIsTargeting and SpellIsTargeting())
            and not (StackSplitFrame and StackSplitFrame:IsShown()) and not DFUI.Inventory.job
            and not (UnitAffectingCombat and UnitAffectingCombat("player"))
    end
    local function inventory(item,stack)
        local owned,room=0,0
        for bag=0,4 do
            local slots=GetContainerNumSlots(bag) or 0
            local normal=slots>0 and (bag==0 or DFUI.Inventory:BagFamily(bag)==0)
            for slot=1,slots do
                local icon,n,locked=GetContainerItemInfo(bag,slot)
                if icon then
                    local link=GetContainerItemLink(bag,slot)
                    if not link then return end
                    if DFUI.Inventory:ItemId(link)==item then
                        if not n or n<1 or n>stack or locked then return end
                        owned=owned+n
                        if normal then room=room+stack-n end
                    end
                elseif normal and not locked then room=room+stack end
            end
        end
        return owned,room
    end
    local function quote(id)
        if not ready() or id<1 or id>GetMerchantNumItems() then return end
        local name,icon,price,size,stock=GetMerchantItemInfo(id)
        local link=GetMerchantItemLink(id)
        local item=DFUI.Inventory:ItemId(link)
        if not name or not item or not price or price<0 or not stock or stock==0 or stock< -1 then return end
        size=size or 1
        local _,_,_,_,_,_,stack=GetItemInfo(item)
        if not stack or stack<2 or size<1 or math.mod(stack,size)~=0 then return end
        if size==1 and GetMerchantItemMaxStack(id)~=stack then return end
        local owned,room=inventory(item,stack)
        if not owned then return end
        local money=GetMoney()
        local packs=stack/size
        local maximum=math.min(5,math.floor(room/stack))
        if stock>=0 then maximum=math.min(maximum,math.floor(stock/packs)) end
        if price>0 then maximum=math.min(maximum,math.floor(money/(price*packs))) end
        return {id=id,page=MerchantFrame.page,item=item,link=link,name=name,icon=icon,
            price=price,size=size,stack=stack,packs=packs,maximum=maximum,owned=owned,money=money}
    end
    local function close(reason)
        local old=order
        order=nil
        if box then box:Hide() end
        if reason and old then DFUI.Inventory:Message(L(reason).."  "..old.name.." ×"..old.received) end
    end
    local function changed() close("购买条件已变化，已停止。") end
    local function valid(o,q)
        return q and q.page==o.page and q.link==o.link and q.name==o.name and q.price==o.price
            and q.icon==o.icon and q.size==o.size and q.stack==o.stack
            and q.owned==o.owned+o.received and q.money==o.money-o.received/o.size*o.price
            and q.maximum>=o.groups-o.received/o.stack
    end
    local function paint()
        local o=order
        box.less:SetEnabledDF(not o.active and o.groups>1)
        box.more:SetEnabledDF(not o.active and o.groups<o.maximum)
        box.buy:SetEnabledDF(not o.active)
        box.units:SetText(o.groups.." × "..o.stack.." = "..o.groups*o.stack)
        local total=o.groups*o.packs*o.price
        box.cost:SetText(string.format(L("合计 %d 金 %d 银 %d 铜"),math.floor(total/10000),
            math.mod(math.floor(total/100),100),math.mod(total,100)))
        box.status:SetText(o.active and string.format(L("已到账 %d / %d"),o.received,o.groups*o.stack)
            or string.format(L("最多可买 %d 组"),o.maximum))
        box.cancel:SetLabel(o.active and L("停止") or CANCEL)
    end
    local function advance()
        local o=order
        if not o or not o.active then return end
        if not ready() or MerchantFrame.page~=o.page then return changed() end
        local now=GetTime()
        if now<o.next then return end
        o.next=now+.12
        if o.waiting then
            if now>o.timeout then return close("购买超时，已停止。") end
            local owned=inventory(o.item,o.stack)
            local money=GetMoney()
            if owned and (owned<o.owned+o.received or owned>o.owned+o.received+o.stack) then return changed() end
            if owned~=o.owned+o.received+o.stack or money~=o.money-(o.received+o.stack)/o.size*o.price then return end
            o.waiting=nil
            o.received=o.received+o.stack
            if o.received==o.stack*o.groups then return close("购买完成") end
            paint()
            return
        end
        if not valid(o,quote(o.id)) then return changed() end
        -- 1.12 expects vendor bundles, not individual units (same contract as SplitStack).
        o.waiting,o.timeout=true,now+3
        if not pcall(BuyMerchantItem,o.id,o.packs) then changed() end
    end
    local function change(delta)
        if not order or order.active then return end
        order.groups=math.max(1,math.min(order.maximum,order.groups+delta))
        paint()
    end
    local function confirm()
        if not order or order.active then return end
        if not valid(order,quote(order.id)) then return changed() end
        order.active,order.next=true,GetTime()
        paint()
        advance()
    end
    local function build()
        local f=CreateFrame("Frame","DFUIBulkPurchase",MerchantFrame)
        f:Hide() f:SetFrameStrata("DIALOG") f:EnableMouse(true)
        f:SetWidth(316) f:SetHeight(196)
        f:SetPoint("CENTER",MerchantFrame,"CENTER",0,0)
        f:SetClampedToScreen(true)
        f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
            tile=false,edgeSize=14,insets={left=3,right=3,top=3,bottom=3}})
        f:SetBackdropColor(.06,.09,.13,1)
        f:SetBackdropBorderColor(.79,.66,.43,1)
        local function label(y,role)
            local text=DFUI.Typography.Apply(f:CreateFontString(nil,"OVERLAY"),role)
            text:SetPoint("TOP",f,"TOP",0,y)
            return text
        end
        f.title=label(-14,"windowTitle")
        f.title:SetText(L("商人批量购买"))
        f.item=label(-42,"body")
        f.units=label(-73,"body")
        f.cost=label(-102,"body")
        f.cost:SetTextColor(unpack(DFUI.Typography.gold))
        f.status=label(-126,"note")
        local function button(x,y,width,text,click)
            local b=DFUI.CreateActionButton(f,width,text,click,26)
            b:SetPoint("CENTER",f,"TOP",x,y)
            return b
        end
        f.less=button(-103,-80,32,"-",function() change(-1) end)
        f.more=button(103,-80,32,"+",function() change(1) end)
        f.buy=button(-70,-166,128,L("确认购买"),confirm)
        f.cancel=button(70,-166,128,CANCEL,function() close() end)
        f:SetScript("OnHide",function() order=nil end)
        f:SetScript("OnUpdate",advance)
        f:RegisterEvent("MERCHANT_CLOSED")
        f:RegisterEvent("PLAYER_LEAVING_WORLD")
        f:RegisterEvent("PLAYER_REGEN_DISABLED")
        f:RegisterEvent("UI_ERROR_MESSAGE")
        f:SetScript("OnEvent",function()
            if order and (event~="UI_ERROR_MESSAGE" or order.active) then changed() end
        end)
        return f
    end
    local function offer(id,button)
        if order then return end
        local q=quote(id)
        if not q or q.maximum<1 or q.size~=(button.count or 1) then
            DFUI.Inventory:Message(L("无法购买整组，请检查库存、余额和空间。")) return
        end
        if not box then box=build() end
        q.groups,q.received=1,0
        order=q
        -- Keep the entire item identity visible before the player can confirm.
        local width=math.max(316,math.ceil(DFUI.MeasureWidth(q.name,box.item))+30)
        if width>316 and width>UIParent:GetWidth()-24 then return changed() end
        box:SetWidth(width)
        box.item:SetText(q.name)
        paint()
        box:Show()
    end
    local function sync()
        if order and (not ready() or MerchantFrame.page~=order.page) then close() end
    end
    return offer,close,sync
end

DFUI:NewMod("Merchant", 5, function()
    local offerBulk,closeBulk,syncBulk=bulkBuyer()
    local regions = {MerchantFrame:GetRegions()}
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region ~= MerchantFramePortrait and region ~= MerchantFrameBottomLeftBorder
            and region ~= MerchantFrameBottomRightBorder and region:GetObjectType() == "Texture" then
            local texture = region:GetTexture()
            if texture and string.find(texture, "Merchant") then
                -- 原生回购页会重新 Show 旧版四角，去掉贴图避免遮住内衬。
                region:SetTexture(nil)
                region:Hide()
            end
        end
    end

    MerchantFrameTab1:Hide()
    MerchantFrameTab2:Hide()
    MerchantFrameCloseButton:Hide()

    -- 保留旧 UIPanel 的排位和玩家窗口锚点。可见区域按 10.1 MerchantFrame.xml。
    local customBg = DFUI.CreatePaperDollFrame("DFUI_MerchantBg", MerchantFrame, 336, 444, 1, -1)
    customBg:SetPoint("TOPLEFT", MerchantFrame, "TOPLEFT", 12, -12)
    DFUI.StylePanelTitle(customBg, MerchantNameText, nil, {leftInset=60})

    local streaks = customBg:CreateTexture(nil, "BACKGROUND")
    streaks:SetTexture(DFUI:GetInfoOrCons("tex").."panels\\df\\trade\\streaks.tga")
    streaks:SetPoint("TOPLEFT",customBg,"TOPLEFT",6,-21)
    streaks:SetPoint("TOPRIGHT",customBg,"TOPRIGHT",-2,-21)
    streaks:SetHeight(43)
    DFUI.AttachPortrait(customBg, MerchantFramePortrait)

    -- ButtonFrameTemplate 的内衬贯穿底部。两块原生 BottomBorder 负责分隔修理和快捷购回。
    local inset = DFUI.CreateRetailInset(customBg, {
        name="DFUI_MerchantInset", anchors={4,-60,-6,26}, levelOffset=0,
    })
    inset:Show()
    -- 10.1 的 BuybackBG 只提亮内衬，不能盖到槽框、名称和价格上。
    local wash = inset:CreateTexture(nil, "BORDER")
    wash:SetTexture(1,1,1,.2)
    wash:SetPoint("TOPLEFT", customBg, "TOPLEFT", 7,-60)
    wash:SetPoint("BOTTOMRIGHT", customBg, "BOTTOMRIGHT", -7,26)
    wash:Hide()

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
    -- 1.12 的下拉模板与 10.1 同尺寸，但没有职业/专精筛选接口。
    -- 只读显示玩家职业，保留原生列表顺序和购买 ID。
    if UIDropDownMenu_SetWidth and UIDropDownMenu_SetText then
        local filter = CreateFrame("Frame","DFUI_MerchantLootFilter",customBg,"UIDropDownMenuTemplate")
        filter:SetPoint("TOPRIGHT",customBg,"TOPRIGHT",0,-28)
        UIDropDownMenu_SetWidth(132,filter)
        UIDropDownMenu_SetText(UnitClass("player"),filter)
        local arrow = getglobal(filter:GetName().."Button")
        arrow:SetScript("OnClick",nil)
        arrow:EnableMouse(false)
        filter:EnableMouse(false)
        filter:SetScript("OnHide",nil)
    end
    move(MerchantFrameBottomLeftBorder,"BOTTOMLEFT",customBg,"BOTTOMLEFT",1,26)
    move(MerchantItem1, "TOPLEFT", customBg, "TOPLEFT", 11, -69)
    -- 两版 XML 里的名称、价格、列距和快捷购回均一致，保留原锚点。
    local function setupCard(key)
        local button = getglobal(key.."ItemButton")
        local name = getglobal(key.."Name")
        local rim = button:CreateTexture(nil, "OVERLAY")
        DFUI.ItemArt.FitBorder(rim, button, 36)
        rim:Hide()
        return {button=button, name=name, money=key.."MoneyFrame", rim=rim}
    end
    local cards = {}
    for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE or 12) do
        local key = "MerchantItem"..i
        if getglobal(key) then
            cards[i] = setupCard(key)
        end
    end
    local recent = setupCard("MerchantBuyBackItem")
    -- 两版 SmallMoneyFrame 铜币按钮均右缩进 13，直接采用巨龙的外部锚点。
    move(MerchantMoneyFrame,"BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-6,10)
    move(MerchantRepairAllButton,"BOTTOMRIGHT",customBg,"BOTTOMLEFT",160,32)
    move(MerchantRepairText,"BOTTOMLEFT",customBg,"BOTTOMLEFT",14,45)
    move(MerchantPrevPageButton,"CENTER",customBg,"BOTTOMLEFT",25,96)
    move(MerchantNextPageButton,"CENTER",customBg,"BOTTOMLEFT",310,96)
    move(MerchantPageText,"BOTTOM",customBg,"BOTTOM",0,86)
    local zhCN = GetLocale()=="zhCN"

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
        if quality then
            card.name:SetTextColor(DFUI.ItemInfo:Color(quality))
        else
            card.name:SetTextColor(unpack(DFUI.Typography.gold))
        end
        local special = quality and quality > 1
        if special then DFUI.ItemArt.Border(card.rim, quality) end
        DFUI.ItemArt.SlotRim(card.button, card.rim, special)
    end

    -- 10.1 的 NumberFontNormalRightGray 是 60% 白。购回页复用同一批金额框，须还原。
    local function updatePrice(card,id,cash)
        local value = 1
        if cash and id and id>0 then
            local _,_,price = GetMerchantItemInfo(id)
            if price and price > cash then value = .6 end
        end
        SetMoneyFrameColor(card.money,value,value,value)
    end
    customBg:SetScript("OnEvent",function()
        if MerchantFrame.selectedTab~=1 then return end
        local cash=GetMoney()
        for i=1,MERCHANT_ITEMS_PER_PAGE do
            local card=cards[i]
            if card and card.button:IsShown() then updatePrice(card,card.button:GetID(),cash) end
        end
    end)

    -- 原生刷新后按当前按钮 ID 读取品质，不覆盖不可用红色或售罄暗色。
    local function tintCards()
        local selling = MerchantFrame.selectedTab == 1
        local cash = selling and GetMoney()
        local n = GetNumBuybackItems()
        if selling then
            wash:Hide()
            if zhCN and MerchantPageText:IsShown() then
                MerchantPageText:SetText(string.format("页数 %d/%d",MerchantFrame.page,
                    math.ceil(GetMerchantNumItems()/MERCHANT_ITEMS_PER_PAGE)))
            end
            paintQuality(recent, n > 0 and buybackQuality(n))
        else
            wash:Show()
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
                updatePrice(card,id,cash)
            end
        end
    end
    hooksecurefunc("MerchantFrame_Update", tintCards, true)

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

    customBg:AddTab(BUYBACK or "购回", function()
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
            if not back and ctrl and shift and not alt and arg1=="RightButton" and DFUI.tempDB.Merchant.bulkBuy then
                if not pending then offerBulk(id,button) end
                return
            end
            closeBulk()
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
        syncBulk()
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
    HookScript(MerchantFrame, "OnHide", function()
        closeBulk()
        customBg:UnregisterEvent("PLAYER_MONEY")
        cancelQuantity()
        dismiss()
        seen={}
    end)
    DFUI.AttachPageWheel(MerchantFrame, MerchantPrevPageButton, MerchantNextPageButton)

    CenterFrame(MerchantFrame)
    HookScript(MerchantFrame, "OnShow", function()
        customBg:RegisterEvent("PLAYER_MONEY")
        snapshot()
        customBg:Show()
    end)

    local callbacks = {bulkBuy=function(on) if not on then closeBulk() end end}
    DFUI:NewCallbacks("Merchant", callbacks)
end)
