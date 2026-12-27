local I=DFUI.Inventory
local function text(parent,point,x,y,role)
    local label=DFUI.Typography.Apply(parent:CreateFontString(nil,"OVERLAY"),role)
    label:SetPoint(point,parent,point,x,y)
    return label
end

-- Summaries belong to physical bags, regardless of which controls are visible.
local function summarize(list,ids)
    local bags,count={},0
    for _,id in ipairs(ids) do
        local size=list.sizes[id] or 0
        if size>0 then count=count+1 end
        bags[id]={size=size,free=0,materials={},byID={},groups={}}
    end
    for _,s in ipairs(list) do
        local bag=bags[s.bag]
        if not s.icon then
            bag.free=bag.free+1
        else
            bag.groups[s.group]=(bag.groups[s.group] or 0)+1
            if s.group==4 then
                local key=s.id or s.name
                local entry=bag.byID[key]
                if not entry then
                    entry={name=s.name,count=0}
                    table.insert(bag.materials,entry)
                    bag.byID[key]=entry
                end
                entry.count=entry.count+s.count
            end
        end
    end
    return bags,count
end

local function details(w,b,anchor)
    local bag=b.summary
    if not bag then return end
    GameTooltip:SetOwner(anchor or b,w==I.vault and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
    GameTooltip:SetText(b.title)
    if anchor then GameTooltip:AddLine(DFUI.L("随身背包  ")..w.numBags.." / 5",1,.83,.42) end
    if b.buy then
        local cost=GetBankSlotCost and GetBankSlotCost(w.purchased)
        if cost then
            GameTooltip:AddLine(string.format(DFUI.L("价格 %d 金 %d 银 %d 铜"),math.floor(cost/10000),
                math.mod(math.floor(cost/100),100),math.mod(cost,100)),1,.83,.42)
        end
        GameTooltip:AddLine(DFUI.L("点击打开购买确认，只购买包位，不含背包。"),1,.82,.25)
        GameTooltip:Show()
        return
    end
    if not b.owned then
        GameTooltip:AddLine(DFUI.L("请先购买前一个银行包位。"),1,.82,.25)
        GameTooltip:Show()
        return
    end
    if bag.size==0 then
        GameTooltip:AddLine(DFUI.L("未装备 · 将背包拖到此处装备。"),1,.82,.25)
        GameTooltip:Show()
        return
    end
    if I:BagProtected(b.bag) then GameTooltip:AddLine(DFUI.L("此包位已启用出售保护"),.45,.85,1) end
    GameTooltip:AddLine(DFUI.L("空闲 ")..bag.free.." / "..bag.size..DFUI.L(" 格"),1,.83,.42)
    local types={}
    for g=1,6 do
        if bag.groups[g] then table.insert(types,I.groups[g].." "..bag.groups[g]) end
    end
    if next(types) then GameTooltip:AddLine(DFUI.L("占格  ")..table.concat(types,"  "),.8,.82,.85,1) end
    GameTooltip:AddLine(DFUI.L("材料  ")..table.getn(bag.materials)..DFUI.L(" 种"),1,.83,.42)
    for _,entry in ipairs(bag.materials) do
        GameTooltip:AddDoubleLine(entry.name,entry.count,1,1,1,.65,1,.76)
    end
    if b.hits then GameTooltip:AddLine(string.format(DFUI.L("有 %d 格物品符合搜索条件"),b.hits),.6,1,.7) end
    if I.owner.excluded[b.bag] then GameTooltip:AddLine(DFUI.L("已排除整理与收纳"),1,.65,.4) end
    if anchor and w.hudExpanded then
        GameTooltip:AddLine(w.selectedBag==b.bag and DFUI.L("已固定 · 再次右键取消") or DFUI.L("右键固定本包高亮"),.58,.82,1)
        if b.bag>0 then GameTooltip:AddLine(DFUI.L("拖入新包替换 · 清空后拖出取下"),.8,.8,.8,1) end
    elseif not anchor then
        GameTooltip:AddLine(w.selectedBag==b.bag and DFUI.L("已固定 · 再次点击取消") or DFUI.L("左键固定本包高亮"),.58,.82,1)
        if b.bag<5 then GameTooltip:AddLine(DFUI.L("Shift + 左键开关全部背包"),.8,.8,.8,1) end
        if b.bag>0 then GameTooltip:AddLine(b.bag<5 and DFUI.L("拖入新包替换 · 清空后拖出取下") or DFUI.L("拖入新包替换 · 清空后拖出或 Shift + 点击取下"),.8,.8,.8,1) end
    end
    GameTooltip:Show()
end

local function inventorySlot(id)
    if id>=5 and BankButtonIDToInvSlotID then return BankButtonIDToInvSlotID(id,1) end
    return ContainerIDToInventoryID(id)
end

function I:ToggleBagPin(w,id)
    if not id then return end
    if w.selectedBag==id then w.selectedBag=nil else w.selectedBag=id end
    -- Consume the hover preview on click. Unpinning must restore the grid
    -- immediately, even while the cursor is still over the same button.
    self:HighlightBag(w)
    if PlaySound then PlaySound("BAGMENUBUTTONPRESS") end
end

local function pinCheck(parent,anchor)
    local check=CreateFrame("Frame",nil,parent)
    check:EnableMouse(false)
    check:SetWidth(13)
    check:SetHeight(13)
    check:SetPoint("TOPRIGHT",anchor,"TOPRIGHT",-1,-1)
    local shade=check:CreateTexture(nil,"BACKGROUND")
    shade:SetAllPoints(check)
    shade:SetTexture(.02,.02,.02,.85)
    local tick=check:CreateTexture(nil,"ARTWORK")
    tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    tick:SetWidth(18)
    tick:SetHeight(18)
    tick:SetPoint("CENTER",check,"CENTER",0,0)
    check:Hide()
    return check
end

local function bagButton(w,id)
    local bank=w==I.vault
    local b=CreateFrame("Button",nil,w.stripPanel)
    b.bag=id
    b:SetID(id)
    b:RegisterForClicks("LeftButtonUp")
    b:SetWidth(bank and 37 or 44)
    b:SetHeight(bank and 37 or 46)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    -- Keep the neutral rim separate from the count
    -- below it. Hover and a pinned selection have separate layers.
    local frame=bank and 37 or 32
    local bg=b:CreateTexture(nil,"BACKGROUND")
    bg:SetWidth(frame)
    bg:SetHeight(frame)
    bg:SetPoint("TOP",b,"TOP",0,0)
    bg:SetTexture(I.art.."bank-empty.tga")
    if bank then
        bg:SetTexture(I.art.."bank-bag-bg.tga")
        b.emptyBag=b:CreateTexture(nil,"ARTWORK")
        b.emptyBag:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
        b.emptyBag:SetAllPoints(bg)
        b.emptyBag:SetAlpha(.65)
        b.emptyBag:Hide()
        b.red=b:CreateTexture(nil,"BORDER")
        b.red:SetTexture(.65,.025,.025,.42)
        -- Keep solid overlays inside the transparent corners of the metal rim.
        b.red:SetWidth(frame-4)
        b.red:SetHeight(frame-4)
        b.red:SetPoint("CENTER",bg,"CENTER",0,0)
        b.red:Hide()
        b.lock=b:CreateTexture(nil,"ARTWORK")
        b.lock:SetTexture(I.art.."bank-lock.tga")
        b.lock:SetWidth(24)
        b.lock:SetHeight(24)
        b.lock:SetPoint("CENTER",b,"CENTER",0,0)
        b.lock:Hide()
    end
    b.icon:SetPoint("TOPLEFT",bg,"TOPLEFT",2,-2)
    b.icon:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",-2,2)
    local border=b:CreateTexture(nil,"OVERLAY")
    border:SetAllPoints(bg)
    if bank then border:SetTexture(I.art.."bank-bag-frame.tga") else DFUI.ItemArt.Border(border,nil) end
    b.hover=b:CreateTexture(nil,"HIGHLIGHT")
    b.hover:SetAllPoints(bg)
    b.hover:SetTexture(DFUI:GetInfoOrCons("tex").."actionbars\\uiactionbariconframehighlight.tga")
    b.hover:SetBlendMode("ADD")
    b.hover:SetAlpha(.4)
    local pressed=b:CreateTexture(nil,"OVERLAY")
    pressed:SetTexture(0,0,0,.45)
    b:SetPushedTexture(pressed)
    pressed:SetAllPoints(bank and b.red or bg)
    b.active=b:CreateTexture(nil,"OVERLAY")
    b.active:SetAllPoints(bg)
    b.active:SetTexture(DFUI:GetInfoOrCons("tex").."actionbars\\uiactionbariconframehighlight.tga")
    b.active:SetBlendMode("ADD")
    b.active:Hide()
    -- A check is readable even on gold bag icons, where the two glows look alike.
    b.check=pinCheck(b,bg)
    b.space=text(b,"BOTTOM",0,1,"count")
    b.symbol=I.Label(b,"TOP",0,-6,"windowTitle")
    if bank then
        b.symbol:ClearAllPoints()
        b.symbol:SetPoint("CENTER",b,"CENTER",0,0)
    end
    b:SetScript("OnEnter",function()
        if b.summary and b.summary.size>0 then I:HighlightBag(w,id) end
        w.hoveredBag=b
        details(w,b)
    end)
    b:SetScript("OnLeave",function()
        if w.hoveredBag==b then
            w.hoveredBag=nil
            I:HighlightBag(w)
            GameTooltip:Hide()
        end
    end)
    local function available()
        if not b.summary or not I:Combined() or not w:IsVisible() or not w.stripPanel:IsShown() then return false end
        return w~=I.vault or I:BankActive()
    end
    if id>0 then
        if id>=5 then b.isBag=1 b.GetInventorySlot=ButtonInventorySlot end
        local function transfer(drop)
            if not available() or not b.owned or I.job or I.equipping or (UnitAffectingCombat and UnitAffectingCombat("player")) then return end
            local inv=inventorySlot(id)
            if not inv or IsInventoryItemLocked(inv) then return end
            if drop and CursorHasItem() then
                if id>=5 and b.GetInventorySlot and BankFrameItemButtonBag_OnClick then
                    BankFrameItemButtonBag_OnClick("LeftButton")
                elseif PutItemInBag then PutItemInBag(inv) end
            elseif not drop and not CursorHasItem() and b.summary.size>0 then
                if id>=5 and b.GetInventorySlot and BankFrameItemButtonBag_OnShiftClick then
                    BankFrameItemButtonBag_OnShiftClick()
                elseif PickupBagFromSlot then PickupBagFromSlot(inv) end
            else return end
            -- Release the full-screen menu catcher so the bag on the cursor
            -- can be placed into a free inventory slot immediately.
            if not bank and (drop or CursorHasItem()) then I.menu.cover:Hide() end
            I.stockDirty,I.dirty=true,true
        end
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnDragStart",function() transfer(false) end)
        b:SetScript("OnReceiveDrag",function() I.dragging=nil transfer(true) end)
        b.transfer=transfer
    end
    b:SetScript("OnClick",function()
        if not available() then return end
        if CursorHasItem() then
            if b.transfer then b.transfer(true) end
            return
        end
        if IsShiftKeyDown() and not bank then
            if arg1=="LeftButton" and b.summary.size>0 then I.menu.cover:Hide() I:Toggle() end
            return
        end
        if b.buy then
            if not IsShiftKeyDown() and not IsControlKeyDown() and not IsAltKeyDown() then I:BuyBankBag(id) end
            return
        end
        if not b.owned then I:Message("请先购买前一个银行包位") return end
        if b.summary.size==0 then I:Message("将背包拖到空位即可装备") return end
        if IsShiftKeyDown() and b.transfer then b.transfer(false) return end
        I:ToggleBagPin(w,id)
        if w.hoveredBag==b then details(w,b) end
    end)
    return b
end

-- Use the existing action-bar setting and arrow. The portrait menu remains
-- available when the player hides the HUD or collapses the small bag buttons.
function I:BarExpanded()
    return self:Option("toggleBags") and true or false
end
function I:ToggleBagBar()
    if self.dragging or CursorHasItem() then return end
    DFUI.gui.Settings:Shortcut("Bags","toggleBags",not self:BarExpanded())
    self.dirty=true
end

function I:CreateBagStrip(w)
    local bank=w==self.vault
    local panel=CreateFrame("Frame",nil,bank and w or self:InventoryMenu())
    panel:Hide()
    w.stripPanel=panel
    w.bagSlots={}
    w.bagIds=bank and self.bank or self.bags
    panel:SetWidth(bank and 287 or 230)
    panel:SetHeight(bank and 41 or 72)
    if bank then
        panel:SetWidth(282)
    else
        panel:SetPoint("TOP",panel:GetParent(),"TOP",0,-28)
        w.bagCount=text(panel,"TOPLEFT",5,-2,"body")
        w.bagLegend=text(panel,"TOPRIGHT",-5,-2,"note")
        local line=panel:CreateTexture(nil,"ARTWORK")
        line:SetTexture(.52,.42,.24,.65)
        line:SetWidth(219)
        line:SetHeight(1)
        line:SetPoint("BOTTOM",panel,"BOTTOM",0,2)
    end
    for _,id in ipairs(w.bagIds) do
        -- The primary bank is fixed storage, not an equipped bag.
        if id~=-1 then
            local b=bagButton(w,id)
            w.bagSlots[id]=b
            if bank then b:SetPoint("TOPLEFT",panel,"TOPLEFT",(id-5)*49,-2)
            else b:SetPoint("TOPLEFT",panel,"TOPLEFT",1+id*46,-18) end
        end
    end
end

function I:ClearBagHover(w)
    if not w.hudBag then return end
    if GameTooltip:IsOwned(w.hudBag) then GameTooltip:Hide() end
    if w.highlightBag==w.hudId then self:HighlightBag(w) end
    w.hudBag,w.hudId=nil,nil
end

-- Use the native buttons for all five bags. Only fall back to the portrait
-- when the player cannot reach the full bar.
function I:HudExpanded()
    if not self.hud or not self:BarExpanded() or not self:Option("showBags") then return false end
    for id=0,4 do
        if not self.hud[id] or not self.hud[id]:IsVisible() then return false end
    end
    return true
end

function I:SyncBagBar(w)
    if not self.hud then return end
    local main=self.hud[0]
    local expanded=w and self:HudExpanded()
    if w and w.hudExpanded~=expanded then
        w.hudExpanded=expanded
        local m=self.menu
        if m and m.owner==w and not m.exclude and m.cover:IsShown() then
            w.hoveredBag=nil
            self:Menu(w)
        end
    end
    local height=expanded and math.max(30,main:GetHeight()*main:GetScale())
    for id,button in pairs(self.hud) do
        local overlay=button.dfBagInfo
        if expanded then
            local b=w.bagSlots[id]
            -- The main bag scales independently. Align all five labels on
            -- the same baseline, keeping each number inside a 30px column.
            local scale=1/button:GetScale()
            if overlay:GetScale()~=scale then overlay:SetScale(scale) end
            if overlay:GetHeight()~=height then overlay:SetHeight(height) end
            local label=overlay.space
            label:SetText(b.capacity or "+")
            if b.hits==0 then label:SetTextColor(.5, .5, .5)
            elseif b.hits then label:SetTextColor(.4, 1, .4)
            elseif b.summary.size==0 then label:SetTextColor(.6, .85, 1)
            else label:SetTextColor(1, 1, 1) end
            overlay:Show()
        else overlay:Hide() end
    end
end

local function bindHud(button,id)
    local overlay=CreateFrame("Frame",nil,button)
    button.dfBagInfo=overlay
    overlay:EnableMouse(false)
    overlay:SetPoint("CENTER",button,"CENTER",0,0)
    overlay:SetWidth(30)
    overlay.check=pinCheck(overlay,button)
    overlay.space=DFUI.Typography.Apply(overlay:CreateFontString(nil,"OVERLAY"),"stack")
    overlay.space:SetPoint("TOP",overlay,"BOTTOM",0,-1)
    overlay:Hide()
    -- Both stock templates register left and right releases. Keep the
    -- original script for toggles, modifiers, cursor actions and other modes.
    local original=button:GetScript("OnClick")
    button:SetScript("OnClick",function()
        local w=I.pack
        if arg1=="LeftButton" and IsShiftKeyDown() and I:Combined() and not CursorHasItem()
            and not I.dragging and (id==0 or GetContainerNumSlots(id)>0) then return I:Toggle() end
        if arg1=="RightButton" and I:Shown() and w.hudExpanded and I:Combined()
            and not CursorHasItem() and not I.dragging and not IsShiftKeyDown()
            and not IsControlKeyDown() and not IsAltKeyDown() then
            local b=w.bagSlots[id]
            button:SetChecked(b.summary.size>0)
            if b.summary.size==0 then I:Message("将背包拖到空位即可装备") return end
            I:ToggleBagPin(w,id)
            if w.hudBag==button then details(w,b,button) end
        elseif original then return original() end
    end)
end

function I:HookBagBar(button,id)
    self.hud=self.hud or {}
    self.hud[id]=button
    -- Keep one click handler if a caller needs to restore the hover scripts.
    if not button.dfBagInfo then bindHud(button,id) end
    DFUI.env.HookScript(button,"OnEnter",function()
        if not self:Combined() or not self:Shown() then return end
        local w=self.pack
        local b=w.bagSlots[id]
        if not b or not b.summary then return end
        if self:BarExpanded() and b.summary.size>0 then self:HighlightBag(w,id) end
        w.hudBag,w.hudId=button,id
        details(w,b,button)
    end)
    DFUI.env.HookScript(button,"OnLeave",function()
        local w=self.pack
        if w and w.hudBag==button then self:ClearBagHover(w) end
    end)
end

function I:UpdateBagRings(w)
    for id,b in pairs(w.bagSlots) do
        local selected=id==w.selectedBag
        if w.hudExpanded then
            local check=self.hud[id].dfBagInfo.check
            if selected then check:Show() else check:Hide() end
        end
        if selected then b.active:Show() b.check:Show()
        else b.active:Hide() b.check:Hide() end
        if b.summary and b.summary.size>0 then b:SetAlpha(b.hits==0 and not selected and .48 or 1) end
    end
    if w.unpin then
        local id=w.selectedBag
        if id then
            w.unpin.caption:SetText(id==0 and DFUI.L("已固定主背包") or string.format(DFUI.L("已固定 %d 号包"),id))
            w.unpin:Show()
        else w.unpin:Hide() end
    end
end

function I:UpdateBagStrip(w,list,query)
    local bank=w==self.vault
    if w.summaryList~=list then
        w.summaryList=list
        w.summaries,w.numBags=summarize(list,w.bagIds)
        for id,b in pairs(w.bagSlots) do
            b.summary=w.summaries[id]
            b.title=id==0 and "主背包" or (bank and "银行包 "..(id-4) or id.." 号包")
            if id>0 and b.summary.size>0 then b.title=b.title.."  ·  "..(GetBagName(id) or "背包") end
        end
    end
    -- The bank's search count stays visible when the bag strip is folded.
    local hits,total={},0
    if query~="" then
        for _,s in ipairs(list) do
            if s.icon and self:Matches(s,query) then
                hits[s.bag]=(hits[s.bag] or 0)+1
                total=total+1
            end
        end
    end
    local purchased,full
    if bank then
        w.hits=total
        if GetNumBankSlots then purchased,full=GetNumBankSlots() end
        w.purchased,w.full=purchased,full or (purchased and purchased>=6)
        w.equipped=w.numBags-(w.summaries[-1].size>0 and 1 or 0)
        if not w.barShown then
            if w.hoveredBag then w.hoveredBag=nil GameTooltip:Hide() end
            if w.selectedBag or w.highlightBag then w.selectedBag=nil self:HighlightBag(w) end
            w.stripPanel:Hide()
            return 0
        end
        w.stripPanel:Show()
    else
        w.bagCount:SetText(DFUI.L("随身背包  ")..w.numBags.."/5")
        w.bagLegend:SetText(query=="" and DFUI.L("空闲 / 容量") or DFUI.L("匹配 / 容量"))
    end
    if w.selectedBag and w.summaries[w.selectedBag].size==0 then w.selectedBag=nil end
    if w.highlightBag and w.summaries[w.highlightBag].size==0 then w.highlightBag=nil end
    for id,b in pairs(w.bagSlots) do
        local bag=b.summary
        b.owned=not bank or bag.size>0 or (purchased and id<=purchased+4)
        b.buy=not b.owned and not full and purchased and id==purchased+5
        if bank then
            b:SetAlpha(1)
            b.lock:Hide()
            if b.owned then b.red:Hide() else b.red:Show() end
            if b.owned and bag.size==0 then b.emptyBag:Show() else b.emptyBag:Hide() end
        end
        if bag.size>0 then
            local inv=id>0 and inventorySlot(id)
            local path=(inv and GetInventoryItemTexture("player",inv)) or "Interface\\Icons\\INV_Misc_Bag_08"
            if b.path~=path then
                b.icon:SetTexture(path)
                DFUI.ItemArt.Icon(b.icon)
                b.path=path
            end
            b.icon:Show()
            b.symbol:SetText("")
            b.hits=query~="" and (hits[id] or 0) or nil
            if bank then b.space:SetText(b.hits or "")
            else
                b.capacity=(b.hits or bag.free).."/"..bag.size
                b.space:SetText(b.capacity)
            end
            if b.hits then b.space:SetTextColor(.4, 1, .4) else b.space:SetTextColor(1, 1, 1) end
        elseif bank then
            b.icon:Hide()
            b.hits,b.capacity=nil,nil
            b.space:SetText("")
            b.symbol:SetText(b.buy and "+" or "")
            if not b.owned and not b.buy then b.lock:Show() end
        else
            b.icon:Hide()
            b.hits,b.capacity=nil,nil
            b.symbol:SetText("+")
            b.space:SetText(DFUI.L("空位"))
            b.space:SetTextColor(.6, .85, 1)
            b:SetAlpha(1)
        end
        if w.hoveredBag==b then details(w,b) end
    end
    if not bank then self:SyncBagBar(w) end
    if w.hudBag then
        if not w.hudBag:IsVisible() then self:ClearBagHover(w)
        elseif GameTooltip:IsOwned(w.hudBag) then details(w,w.bagSlots[w.hudId],w.hudBag) end
    end
    self:UpdateBagRings(w)
end
