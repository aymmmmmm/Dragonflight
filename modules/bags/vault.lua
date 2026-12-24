local I=DFUI.Inventory

-- Character bank slots are bought sequentially. Keep the stock confirmation
-- and its cost field, including any client-specific money and purchase checks.
function I:BuyBankBag(id)
    if not self:BankActive() or self.job or CursorHasItem() then return end
    if not GetNumBankSlots then self:NativeBank() return end
    local purchased,full=GetNumBankSlots()
    if not purchased or full or purchased>=6 or id~=purchased+5 then return end
    local cost=GetBankSlotCost and GetBankSlotCost(purchased)
    if not cost or not StaticPopup_Show or not StaticPopupDialogs or not StaticPopupDialogs.CONFIRM_BUY_BANK_SLOT then
        self:NativeBank()
        return
    end
    BankFrame.nextSlotCost=cost
    StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
end

function I:VaultControls(w)
    self:CreateRockBackdrop(w,"bank-rock")
    self:SortButton(w,true)
    self:CreateBagStrip(w)
    self:CreateMoneyBar(w,false)
    local label=self.Label
    w.left=label(w,"TOPLEFT",59,-37)
    label(w,"TOP",0,-65,"groupTitle"):SetText("物品栏位")
    w.notice=label(w,"TOPLEFT",14,-65,"note")
    w.divider=self:CreateDivider(w,w:GetWidth()-24,10,.65)
    w.bagTitle=label(w.stripPanel,"TOP",0,20,"groupTitle")
    w.bagTitle:SetText("背包栏位")
    w.equippedText=label(w.stripPanel,"TOPLEFT",0,20,"note")
    w.ownedText=label(w.stripPanel,"TOPRIGHT",0,20,"note")
    w.purchase=CreateFrame("Frame",nil,w)
    local p=w.purchase
    p:SetWidth(w:GetWidth()-62)
    p:SetHeight(52)
    p:SetPoint("BOTTOM",w,"BOTTOM",0,33)
    local prompt=label(p,"TOPLEFT",0,0)
    prompt:SetWidth(p:GetWidth())
    prompt:SetJustifyH("LEFT")
    prompt:SetText(BANKSLOTPURCHASE_LABEL or "是否购买一个额外的背包栏位？")
    p.cost=label(p,"BOTTOMLEFT",0,6)
    p.buy=DFUI.CreateActionButton(p,76,BANKSLOTPURCHASE or "购买",function()
        if w.purchased then I:BuyBankBag(w.purchased+5) end
    end,23)
    p.buy:SetPoint("BOTTOMRIGHT",p,"BOTTOMRIGHT",0,1)
    w.rivets={}
    local function scroll(delta)
        if not I:BankActive() or not w.maxScrollRow then return end
        local row=math.max(1,math.min(w.maxScrollRow,w.scrollRow+delta))
        if row~=w.scrollRow then w.scrollRow=row I.dirty=true end
    end
    w:EnableMouseWheel(true)
    w:SetScript("OnMouseWheel",function() scroll(arg1>0 and -1 or 1) end)
    w.up=DFUI.CreateActionButton(w,20,"▲",function() scroll(-1) end,18)
    w.down=DFUI.CreateActionButton(w,20,"▼",function() scroll(1) end,18)
    w.up:SetPoint("TOPRIGHT",w,"TOPRIGHT",-36,-62)
    w.down:SetPoint("TOPRIGHT",w,"TOPRIGHT",-12,-62)
end

function I:UpdateVault(w,view,query,x,y)
    w.sort.stop:SetText(self.job and "停" or "")
    self:UpdateMoneyBar(w)
    w.hits=view.hits
    local message=""
    if self.job and self.job.bank then message="已移动 "..self.job.moves.." 次"
    elseif query~="" then message=view.hits==0 and "未找到物品" or ("匹配 "..view.hits.." 格") end
    w.notice:SetText(message)
    w.scrollRow,w.maxScrollRow,w.bagEntry=view.scrollRow,view.maxScrollRow,view.bagEntry
    if view.maxScrollRow>1 then
        w.up:Show() w.down:Show()
        w.up:SetEnabledDF(view.scrollRow>1)
        w.down:SetEnabledDF(view.scrollRow<view.maxScrollRow)
    else
        w.up:Hide() w.down:Hide()
    end
    for i,t in ipairs(w.rivets) do t:Hide() end
    for i,pos in ipairs(view.rivets) do
        local t=w.rivets[i]
        if not t then
            t=w:CreateTexture(nil,"ARTWORK")
            w.rivets[i]=t
            t:SetTexture(self.art.."bank-rivet.tga")
            t:SetWidth(12)
            t:SetHeight(12)
        end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",w,"TOPLEFT",x+pos.x,-y-pos.y)
        t:Show()
    end
    local bottom=34
    if w.barShown then
        if w.purchased and not w.full then
            local cost=GetBankSlotCost and GetBankSlotCost(w.purchased)
            w.purchase.cost:SetText(cost and string.format("花费：%d 金 %d 银 %d 铜",
                math.floor(cost/10000),math.mod(math.floor(cost/100),100),math.mod(cost,100)) or "花费：见银行确认")
            w.purchase:Show()
            bottom=bottom+60
        else w.purchase:Hide() end
        w.stripPanel:ClearAllPoints()
        w.stripPanel:SetPoint("BOTTOM",w,"BOTTOM",0,bottom)
        w.equippedText:SetText("已装备 "..w.equipped)
        w.ownedText:SetText(w.purchased and ("已购 "..w.purchased.."/6") or "")
        bottom=bottom+68
        w.divider:ClearAllPoints()
        w.divider:SetPoint("BOTTOM",w,"BOTTOM",0,bottom)
        w.divider:Show()
        bottom=bottom+10
    else
        w.purchase:Hide()
        w.divider:Hide()
    end
    return y+view.height+10+bottom
end
