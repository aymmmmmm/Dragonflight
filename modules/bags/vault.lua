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
    self:SortButton(w,true)
    self:CreateBagStrip(w)
    w.notice=self.Label(w,"BOTTOM",0,13)
    local bg=w:CreateTexture(nil,"BACKGROUND")
    bg:SetTexture(.045,.039,.032,.94)
    bg:SetPoint("TOPLEFT",w,"TOPLEFT",5,-62)
    bg:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",-5,29)
end

function I:UpdateVault(w,view,query)
    w.sort.stop:SetText(self.job and "停" or "")
    w.hits=view.hits
    local message=""
    if self.job and self.job.bank then message="整理中 · 已移动 "..self.job.moves.." 次"
    elseif query~="" then message=view.hits==0 and "未找到物品" or ("匹配 "..view.hits.." 格") end
    w.notice:SetText(message)
    local owned=w.purchased
    w.right:SetText(owned and ("已购 "..owned.."/6  ·  已装备 "..w.equipped) or ("银行包 "..w.equipped.." 个"))
end
