local I=DFUI.Inventory
local art=DFUI.ItemArt
I.art=DFUI:GetInfoOrCons("tex").."bags\\"
local function mark(btn,pos,x,color,y)
    local text=DFUI.Typography.Apply(btn:CreateFontString(nil,"OVERLAY"),"count")
    text:SetPoint(pos,btn,pos,x,y or 1)
    text:SetTextColor(unpack(color))
    return text
end

local function itemDetails(s)
    local quality=s.quality and _G["ITEM_QUALITY"..s.quality.."_DESC"]
    local kind=s.kind or I.groups[s.group]
    if s.sub and s.sub~="" and s.sub~=kind then
        kind=kind and (kind.." / "..s.sub) or s.sub
    end
    if quality or kind then
        local text=quality and kind and (quality.."  ·  "..kind) or quality or kind
        GameTooltip:AddLine(text,.83,.8,.7,1)
    end
end

local function closeSplit(btn)
    if StackSplitFrame and StackSplitFrame.owner==btn and StackSplitFrame:IsShown() then
        StackSplitFrame:Hide()
    end
end

-- Only known consumables. Crafting reagents and quest items can share poison icons.
local poisonIds={}
for _,id in ipairs({6947,6949,6950,8926,8927,8928,2892,2893,8984,8985,20844,
    3775,3776,5237,6951,9186,10918,10920,10921,10922}) do poisonIds[id]=true end
local function isPoison(bag,link)
    if bag<0 or bag>4 or not link or not I:Option("poisonClick") then return end
    local _,class=UnitClass("player")
    return class=="ROGUE" and poisonIds[tonumber(I:ItemId(link) or "")]
end
local function poisonHand(bag,link)
    if not IsShiftKeyDown() or IsAltKeyDown() or IsControlKeyDown() or not isPoison(bag,link)
        or I.atBank or MerchantFrame and MerchantFrame:IsVisible() or TradeFrame and TradeFrame:IsVisible()
        or AuctionFrame and AuctionFrame:IsVisible() or MailFrame and MailFrame:IsVisible()
        or ChatFrameEditBox and ChatFrameEditBox:IsVisible() or ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end
    if arg1=="LeftButton" then return 16 elseif arg1=="RightButton" then return 17 end
end
local function coatWeapon(bag,slot,hand)
    if I.dragging or CursorHasItem() or CursorHasSpell and CursorHasSpell()
        or StackSplitFrame and StackSplitFrame:IsShown() or not SpellIsTargeting or SpellIsTargeting()
        or not UseContainerItem or not PickupInventoryItem or not GetInventoryItemLink
        or IsInventoryItemLocked and IsInventoryItemLocked(hand) then return end
    local _,count,locked=GetContainerItemInfo(bag,slot)
    local weapon=GetInventoryItemLink("player",hand)
    if locked or not count or count<1 or not weapon then return end
    local _,_,item=string.find(weapon,"(item:[^|]+)")
    if not item then return end
    local _,_,_,_,_,_,_,equip=GetItemInfo(item)
    if equip~="INVTYPE_WEAPON" and equip~=(hand==16 and "INVTYPE_WEAPONMAINHAND" or "INVTYPE_WEAPONOFFHAND") then return end
    local used=pcall(UseContainerItem,bag,slot)
    if not used then return end
    -- Never pick up the weapon on a failed use. Leave replacement confirmation to the client.
    if SpellIsTargeting() and not CursorHasItem() and weapon==GetInventoryItemLink("player",hand) then
        PickupInventoryItem(hand)
    end
end

-- Keep a permanent template instance for each physical slot. Native drag, split,
-- tooltip, modified-click, cooldown and third-party hooks see the original IDs.
local function createLive(window,bag,slot,name)
    local parent=window.parents[bag]
    if not parent then
        parent=CreateFrame("Frame",window:GetName().."Bag"..(bag+1),window)
        parent:SetID(bag)
        parent:SetAllPoints(window)
        parent.dfInventory=true
        window.parents[bag]=parent
    end
    local template=bag==-1 and "BankItemButtonGenericTemplate" or "ContainerFrameItemButtonTemplate"
    local btn=CreateFrame("Button",name,parent,template)
    btn:SetID(slot)
    btn.sourceBag=bag
    local function available()
        if not btn.record or not btn:IsVisible() or btn.generation~=window.generation then return false end
        if window==I.vault and not I:BankActive() then return false end
        -- BAG_UPDATE 到重绘之间，原生模板仍会按旧按钮的物理位置操作。
        local link=GetContainerItemLink(bag,slot)
        local icon,count=GetContainerItemInfo(bag,slot)
        local record=btn.record
        if record.incomplete or record.link~=link then return false end
        if not link then return not icon end
        return (record.charges and -record.charges or record.count)==count,link
    end
    if bag==-1 then
        -- 银行主栏模板没有容器模板的 OnHide，拆分确认也不再经过 OnClick。
        DFUI.env.HookScript(btn,"OnHide",function() closeSplit(btn) end)
    end
    local split,submitted=btn.SplitStack
    local function confirmSplit(button,amount)
        if submitted or not StackSplitFrame or StackSplitFrame.owner~=btn or not StackSplitFrame:IsShown() then return end
        if not available() or CursorHasItem() or I.job or I.equipping then return end
        local _,count,locked=GetContainerItemInfo(bag,slot)
        if not locked and count and count==button.count and amount>0 and count>=amount then
            submitted=true
            split(button,amount)
        end
    end
    if split then btn.SplitStack=confirmSplit end
    local drag,drop,stop=btn:GetScript("OnDragStart"),btn:GetScript("OnReceiveDrag"),btn:GetScript("OnDragStop")
    if drag then
        btn:SetScript("OnDragStart",function()
            if not available() then return end
            if I.job then I:Stop(DFUI.L("整理已停止，请重新拖动")) return end
            I.dragging=btn
            drag()
        end)
        btn:SetScript("OnDragStop",function()
            I.dragging=nil
            if stop then stop() end
        end)
    end
    if drop then
        btn:SetScript("OnReceiveDrag",function()
            I.dragging=nil
            if available() then drop() end
        end)
    end
    -- 操作含义是按压身份的一部分。交易窗可能在按住鼠标期间被别人打开。
    local function shiftAction()
        if arg1~="RightButton" or not IsShiftKeyDown() then return end
        if MerchantFrame and MerchantFrame:IsVisible() or bag==-1 then return "split" end
        if TradeFrame and TradeFrame:IsVisible() then return "trade" end
        if AuctionFrame and AuctionFrame:IsVisible() then return "auction" end
        if MailFrame and MailFrame:IsVisible() then return "mail" end
        return "split"
    end
    local click=btn:GetScript("OnClick")
    btn:SetScript("OnClick",function()
        local valid,link=available()
        if not valid then return end
        if I.job then I:Stop(DFUI.L("整理已停止，请再次点击")) return end
        if arg1=="RightButton" and not link then return end
        local hand=poisonHand(bag,link)
        if hand then coatWeapon(bag,slot,hand) return end
        if IsAltKeyDown() then
            if IsControlKeyDown() or IsShiftKeyDown() or CursorHasItem() then return end
            if arg1=="RightButton" and bag>=0 and bag<=4 then I:ToggleProtection(link)
            else DFUI.HandleAltItemLink(arg1,link) end
            return
        end
        if arg1=="RightButton" then
            if IsControlKeyDown() then return end
            -- Shift 右键默认拆分，商人处只拆分到光标，不转交原生出售。
            -- 交易、拍卖、邮箱打开时物品提示写明“按住 Shift 可使用物品”，这时交给下面的原生点击。
            local merchant=MerchantFrame and MerchantFrame:IsVisible()
            if shiftAction()=="split" then
                if merchant and MerchantFrame.selectedTab~=1 then return end
                if CursorHasItem() or not split then return end
                local _,count,locked=GetContainerItemInfo(bag,slot)
                if not locked and count and count>1 and count==btn.count then
                    submitted=nil
                    btn.SplitStack=confirmSplit
                    OpenStackSplitFrame(count,btn,"BOTTOMRIGHT","TOPRIGHT")
                end
                return
            end
        end
        if arg1=="RightButton" and link and bag>=0 and bag<=4 then
            if MerchantFrame and MerchantFrame:IsVisible() and I:Protected(link,bag) then
                I:Message(I:BagProtected(bag) and DFUI.L("此包位已启用出售保护，请在背包头像菜单中解除") or DFUI.L("物品已保护，Alt + 右键解除保护"))
                return
            end
        end
        if click then click() end
        -- 原生容器在 Shift 左键中重写 SplitStack，确认前仍需检查格位。
        if split and StackSplitFrame and StackSplitFrame.owner==btn and StackSplitFrame:IsShown() then
            submitted=nil
            btn.SplitStack=confirmSplit
        end
    end)
    DFUI.GuardPanelPress(btn,function()
        local _,count=GetContainerItemInfo(bag,slot)
        local link=GetContainerItemLink(bag,slot)
        local hand=poisonHand(bag,link)
        return btn.record and btn.record.link,link,count,hand,hand and GetInventoryItemLink and GetInventoryItemLink("player",hand),
            I.atBank,MerchantFrame and MerchantFrame:IsVisible() and MerchantFrame.selectedTab,shiftAction()
    end)
    local enter=btn:GetScript("OnEnter")
    btn:SetScript("OnEnter",function()
        if enter then enter() end
        if I.glowing[btn] and available() then I:DismissNewItem(btn) end
        local link=GetContainerItemLink(bag,slot)
        if link and GameTooltip:IsOwned(btn) then
            if btn.record and btn.record.link==link then itemDetails(btn.record) end
            if bag>=0 and bag<=4 then
                if window.bagSlots and window.bagSlots[bag] then
                    GameTooltip:AddLine(window.bagSlots[bag].title.."  ·  "..string.format(DFUI.L("第 %d 格"),slot),.78,.74,.62)
                end
                if isPoison(bag,link) then GameTooltip:AddLine(DFUI.L("Shift＋左键主手上毒，Shift＋右键副手上毒"),.5,1,.6) end
                if I:BagProtected(bag) then GameTooltip:AddLine(DFUI.L("此包位已启用出售保护 · 背包头像菜单中解除"),.45,.85,1) end
                if btn.unknownPrice:GetText()=="?" then GameTooltip:AddLine(DFUI.L("售价未知，批量出售时会跳过此物品"),1,.83,.18) end
                GameTooltip:AddLine(I:Protected(link) and DFUI.L("已保护 · Alt + 右键解除") or DFUI.L("Alt + 右键保护同类物品"),.45,.85,1)
            end
            GameTooltip:Show()
        end
    end)
    return btn
end

local function createArchive(window,name)
    -- No container template, real inventory IDs, drag or click action in the archive.
    local btn=CreateFrame("Button",name,window)
    btn.iconDF=btn:CreateTexture(nil,"ARTWORK")
    btn.iconDF:SetAllPoints(btn)
    btn.amount=mark(btn,"BOTTOMRIGHT",-2,DFUI.Typography.white,2)
    btn:SetScript("OnEnter",function()
        local s=btn.record
        if not s then return end
        GameTooltip:SetOwner(btn,"ANCHOR_RIGHT")
        local _,_,item=string.find(s.link or "","(item:[^|]+)")
        if item then GameTooltip:SetHyperlink(item) else GameTooltip:SetText(s.name or "?") end
        itemDetails(s)
        if s.bag and s.slot then
            GameTooltip:AddLine(DFUI.L("历史位置  ")..s.bag.." / "..s.slot,.6,.8,1)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return btn
end

function I:Slot(window,s,index,lookupOnly)
    local key=window.archive and ("Record"..index) or ("Bag"..(s.bag+1).."Item"..s.slot)
    if lookupOnly or window.buttons[key] then return window.buttons[key] end
    local name=window:GetName()..key
    local btn
    if window.archive then btn=createArchive(window,name)
    else btn=createLive(window,s.bag,s.slot,name) end
    btn:SetWidth(37)
    btn:SetHeight(37)
    if not window.archive then
        btn.iconDF=_G[name.."IconTexture"]
        -- Vanilla puts Count on BORDER. Our inset icon covers that layer.
        -- Keep the native count widget and its stack/split semantics.
        local count=_G[name.."Count"]
        count:SetDrawLayer("OVERLAY")
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",-2,2)
        DFUI.Typography.Count(count)
    end
    btn:SetNormalTexture("")
    local bankStyle=window==self.vault or window.archive
    if bankStyle then
        local well=btn:CreateTexture(nil,"BACKGROUND")
        well:SetTexture(self.art.."bank-slot-bg.tga")
        -- Keep the live bank shadow within the gap, clear of adjacent buttons.
        local inset=window==self.vault and 4 or 6
        well:SetPoint("TOPLEFT",btn,"TOPLEFT",-inset,inset-1)
        well:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",inset,-inset-1)
        btn.slotWell=well
    end
    local bg=btn:CreateTexture(nil,"BORDER")
    bg:SetTexture(self.art..(bankStyle and "bank-bag-bg.tga" or "empty.tga"))
    -- 框角本身带透明过渡。底纹与图标同样内收一格，避免实色方底露出四角。
    bg:SetPoint("TOPLEFT",btn,"TOPLEFT",1,-1)
    bg:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",-1,1)
    btn.bg=bg
    btn.iconDF:ClearAllPoints()
    btn.iconDF:SetPoint("TOPLEFT",btn,"TOPLEFT",1,-1)
    btn.iconDF:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",-1,1)
    btn.iconDF:SetDrawLayer("ARTWORK")
    -- The 64px panel slot art has transparent margins around its central rim.
    btn.trim=btn:CreateTexture(nil,"OVERLAY")
    btn.trim:SetAllPoints(btn)
    btn.zone=btn:CreateTexture(nil,"OVERLAY")
    btn.zone:SetTexture(self.art.."bag-highlight.tga")
    btn.zone:SetWidth(58)
    btn.zone:SetHeight(58)
    btn.zone:SetPoint("CENTER",btn,"CENTER",0,0)
    btn.zone:SetBlendMode("ADD")
    btn.zone:Hide()
    self:CreateMarkers(window,btn)
    if window==self.pack then btn.unknownPrice=mark(btn,"TOPLEFT",2,DFUI.Typography.selected) end
    btn.guard=mark(btn,"TOPRIGHT",-1,DFUI.Typography.blue)
    window.buttons[key]=btn
    return btn
end

local function emphasize(w,btn)
    local bag=w.highlightBag or w.selectedBag
    if bag and btn.sourceBag==bag then btn.zone:Show() else btn.zone:Hide() end
    local dim=bag and btn.sourceBag~=bag
    btn:SetAlpha((btn.searchAlpha or 1)*(dim and .32 or 1))
end

function I:Paint(window,btn,s,query)
    if btn.record and (btn.record.link~=s.link or btn.record.count~=s.count) then closeSplit(btn) end
    btn.record=s
    if window.archive then
        btn.iconDF:SetTexture(s.icon)
        btn.amount:SetText(s.count>1 and s.count or "")
    else
        btn.hasItem,btn.readable=s.icon and 1 or nil,s.readable
        SetItemButtonTexture(btn,s.icon)
        SetItemButtonCount(btn,s.charges or s.count)
        btn.count=s.count
        btn.iconDF:SetVertexColor(1,1,1)
        SetItemButtonDesaturated(btn,s.locked,.5,.5,.5)
        if s.bag~=-1 then
            if s.icon then ContainerFrame_UpdateCooldown(s.bag,btn)
            else
                local cooldown=_G[btn:GetName().."Cooldown"]
                if cooldown then cooldown:Hide() end
            end
        end
    end
    if s.icon then
        art.Icon(btn.iconDF)
        btn.iconDF:Show()
        if btn.bg then btn.bg:SetVertexColor(1,1,1) end
    else
        btn.iconDF:Hide()
        if btn.bg then
            local special=false
            if window==self.pack and s.bag and s.bag>0 then
                local cache=window.specialBags
                if cache[s.bag]==nil then cache[s.bag]=(self:BagFamily(s.bag) or 0)~=0 end
                special=cache[s.bag]
            end
            if special then btn.bg:SetVertexColor(.72,.86,1) else btn.bg:SetVertexColor(1,1,1) end
        end
    end
    local quality=s.icon and self:Enhance("qualityBorders") and s.quality or nil
    -- 空槽、未识别和关闭品质时共用中性框。首次创建也要绘制。
    if not btn.trimReady or btn.trimQuality~=quality then
        btn.trimReady,btn.trimQuality=true,quality
        art.Border(btn.trim,quality)
    end
    self:PaintMarkers(window,btn,s)
    btn.guard:SetText(window==self.pack and s.icon and self:Protected(s.link,s.bag) and DFUI.L("保") or "")
    btn.searchAlpha=(not query or query=="" or (s.icon and self:Matches(s,query))) and 1 or .2
    emphasize(window,btn)
    btn:Show()
end

function I:HighlightBag(w,bag)
    w.highlightBag=bag
    for _,btn in pairs(w.buttons) do emphasize(w,btn) end
    if w.bagSlots then self:UpdateBagRings(w) end
end
