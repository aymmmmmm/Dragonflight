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
    -- Keep bank equipment visible even when the HUD's extra bags are folded.
    w.barShown=true
    self:CreateBagStrip(w)
    self:CreateMoneyBar(w,false)
    local label=self.Label
    w.left=label(w,"TOPLEFT",59,-37)
    label(w,"TOP",0,-65,"groupTitle"):SetText(DFUI.L("物品栏位"))
    w.notice=label(w,"TOPLEFT",14,-65,"note")
    w.divider=self:CreateDivider(w,w:GetWidth()-24,10,.65)
    w.bagTitle=label(w.stripPanel,"TOP",0,20,"groupTitle")
    w.bagTitle:SetText(DFUI.L("背包栏位"))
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
    prompt:SetText(BANKSLOTPURCHASE_LABEL or DFUI.L("是否购买一个额外的背包栏位？"))
    p.cost=label(p,"BOTTOMLEFT",0,6)
    p.buy=DFUI.CreateActionButton(p,76,BANKSLOTPURCHASE or DFUI.L("购买"),function()
        if w.purchased then I:BuyBankBag(w.purchased+5) end
    end,23)
    p.buy:SetPoint("BOTTOMRIGHT",p,"BOTTOMRIGHT",0,1)
end

function I:UpdateVault(w,query)
    w.sort.stop:SetText(self.job and DFUI.L("停") or "")
    self:UpdateMoneyBar(w)
    local message=""
    if self.job and self.job.bank then message="已移动 "..self.job.moves.." 次"
    elseif query~="" then message=w.hits==0 and "未找到物品" or ("匹配 "..w.hits.." 格") end
    w.notice:SetText(message)
    local bottom=34
    if w.barShown then
        if w.purchased and not w.full then
            local cost=GetBankSlotCost and GetBankSlotCost(w.purchased)
            w.purchase.cost:SetText(cost and string.format(DFUI.L("花费：%d 金 %d 银 %d 铜"),
                math.floor(cost/10000),math.mod(math.floor(cost/100),100),math.mod(cost,100)) or DFUI.L("花费：见银行确认"))
            w.purchase:Show()
            bottom=bottom+60
        else w.purchase:Hide() end
        w.stripPanel:ClearAllPoints()
        w.stripPanel:SetPoint("BOTTOM",w,"BOTTOM",0,bottom)
        w.equippedText:SetText(DFUI.L("已装备 ")..w.equipped)
        w.ownedText:SetText(w.purchased and (DFUI.L("已购 ")..w.purchased.."/6") or "")
        bottom=bottom+68
        w.divider:ClearAllPoints()
        w.divider:SetPoint("BOTTOM",w,"BOTTOM",0,bottom)
        w.divider:Show()
        bottom=bottom+10
    else
        w.purchase:Hide()
        w.divider:Hide()
    end
    return 10+bottom
end
