local N=DFUI.Tweaks
local slots={}
local search
local function bagsOwned() return not DFUI.Inventory:External() end
local function reset(s)
    if s.bankTrim then DFUI.ItemArt.Border(s.bankTrim,nil) s.bankTrim=nil end
    if s.border then s.border:Hide() end
    if s.alpha then s.button:SetAlpha(s.alpha) s.alpha=nil end
    if s.old then s.old:Show() s.old=nil end
end
local function paint(button,link,query,quality,old)
    if not button then return end
    local s=slots[button]
    if not s then s={button=button} slots[button]=s end
    reset(s)
    if not button:IsVisible() then return end
    local _,_,title=string.find(link or "","%[(.-)%]")
    if query and query~="" and title and not string.find(string.lower(title),query,1,true) then
        s.alpha=button:GetAlpha()
        button:SetAlpha(s.alpha*.2)
    end
    if not N:On(19) then return end
    if not quality and link then
        local _,_,item=string.find(link,"(item:[^|]+)")
        if item then
            local _,_,q=GetItemInfo(item)
            quality=q
        end
    end
    -- 银行换肤已提供物品框，直接复用，避免叠加第二个发光层。
    if button.dfuiBankTrim then
        s.bankTrim=button.dfuiBankTrim
        DFUI.ItemArt.Border(s.bankTrim,quality)
        return
    end
    if query~=nil then
        -- 原生容器的图标由客户端管理，仅替换 DFUI 的附加边框。
        -- 低品质格沿用原生底框，避免普通物品多一层描边。
        if link and quality and quality>1 then
            if not s.border then
                s.border=button:CreateTexture(nil,"OVERLAY")
                s.border:SetAllPoints(button)
            end
            DFUI.ItemArt.Border(s.border,quality)
            s.border:Show()
        end
        return
    end
    if not quality or quality<=1 then return end
    if not s.border then
        local t=button:CreateTexture(nil,"OVERLAY")
        t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        t:SetBlendMode("ADD")
        t:SetPoint("CENTER",button,"CENTER",0,0)
        s.border=t
    end
    local r,g,b=GetItemQualityColor(quality)
    s.border:SetWidth(button:GetWidth()*1.62)
    s.border:SetHeight(button:GetHeight()*1.62)
    s.border:SetVertexColor(r,g,b)
    s.border:Show()
    if old and old:IsShown() then s.old=old old:Hide() end
end

local inspect={"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands","Finger0","Finger1",
    "Trinket0","Trinket1","Back","MainHand","SecondaryHand","Ranged","Tabard"}
local function refresh()
    for _,s in pairs(slots) do reset(s) end
    if bagsOwned() and (N:On(19) or N:On(44)) then
        local anchor
        if BankFrame and BankFrame:IsVisible() and not DFUI.Inventory.bankState then anchor=BankFrame end
        local q=N:On(44) and string.lower(search:GetText() or "") or ""
        for i=1,NUM_CONTAINER_FRAMES or 12 do
            local f=_G["ContainerFrame"..i]
            if f and f:IsVisible() then
                anchor=anchor or f
                for j=1,MAX_CONTAINER_ITEMS or 36 do
                    local btn=_G["ContainerFrame"..i.."Item"..j]
                    if btn and btn:IsVisible() then
                        paint(btn,GetContainerItemLink(f:GetID(),btn:GetID()),q)
                    end
                end
            end
        end
        if BankFrame and BankFrame:IsVisible() and not DFUI.Inventory.bankState then
            for i=1,28 do
                if _G["BankFrameItem"..i] then paint(_G["BankFrameItem"..i],GetContainerItemLink(-1,i),q) end
            end
        end
        if anchor and N:On(44) then
            search:ClearAllPoints()
            search:SetPoint("BOTTOMRIGHT",anchor,"TOPRIGHT",-18,4)
            search:Show()
        else search:Hide() end
    elseif search then search:Hide() end
    if not N:On(19) then return end
    if PaperDollFrame and PaperDollFrame:IsVisible() and not PaperDollFrame.dfEquipment then
        for i,key in ipairs(inspect) do
            local btn=_G["Character"..key.."Slot"]
            if btn then paint(btn,nil,nil,GetInventoryItemQuality("player",i)) end
        end
    end
    if InspectFrame and InspectFrame:IsVisible() and not (InspectPaperDollFrame and InspectPaperDollFrame.dfLayout)
        and UnitExists(InspectFrame.unit or "target") then
        for i,key in ipairs(inspect) do paint(_G["Inspect"..key.."Slot"],GetInventoryItemLink(InspectFrame.unit or "target",i)) end
    end
    for i=1,2 do
        local btn=_G["TempEnchant"..i]
        if btn and btn:IsVisible() then paint(btn,nil,nil,GetInventoryItemQuality("player",btn:GetID()),_G["TempEnchant"..i.."Border"]) end
    end
end

local function context()
    local trade=TradeFrame and TradeFrame:IsVisible()
    local auction=AuctionFrame and AuctionFrame:IsVisible()
    return trade,auction,auction and AuctionFrameBrowse and AuctionFrameBrowse:IsVisible(),
        auction and AuctionFrameAuctions and AuctionFrameAuctions:IsVisible()
end

local function hint(t,bag,slot)
    if not N:On(43) or not bagsOwned() or not bag or bag<0 or bag>4 or not slot then return end
    local trade,auction,browse,sell=context()
    if (trade and auction) or (browse and sell) or not (trade or browse or sell) then return end
    if not GetContainerItemLink(bag,slot) or t:NumLines()==0 then return end
    local msg=GetLocale()=="zhCN" and "按住 Shift 可使用物品。" or "Hold Shift to use the item."
    for i=1,t:NumLines() do
        local line=_G[t:GetName().."TextLeft"..i]
        if line and line:GetText()==msg then return end
    end
    t:AddLine(msg,.5,.75,1)
    if t:IsShown() then t:Show() end
end

local function consume(btn)
    if not N:On(43) or not bagsOwned() or IsShiftKeyDown() or (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown()) or not btn or not btn.GetParent then return end
    local f=btn:GetParent()
    if not f or not f:IsVisible() or not (f.dfInventory or string.find(f:GetName() or "","^ContainerFrame%d+$")) then return end
    local trade,auction,browse,sell=context()
    if not (trade or browse or sell) then return end
    if (trade and auction) or (browse and sell) or CursorHasItem() then return true end
    local bag,slot=f:GetID(),btn:GetID()
    if not bag or bag<0 or bag>4 or not slot or slot<1 then return end
    local link=GetContainerItemLink(bag,slot)
    local _,_,locked=GetContainerItemInfo(bag,slot)
    if locked or not link then return true end
    if browse then
        local _,_,name=string.find(link,"%[(.-)%]")
        if name and BrowseName and AuctionFrameBrowse_Search then
            BrowseName:SetText(name)
            AuctionFrameBrowse_Search()
        end
    else
        local free=trade and TradeFrame_GetAvailableSlot and TradeFrame_GetAvailableSlot()
        if (trade and not free) or (sell and not AuctionsItemButton) then return true end
        PickupContainerItem(bag,slot)
        if CursorHasItem() then
            if trade and TradeFrame:IsVisible() then ClickTradeButton(free)
            elseif sell and AuctionFrameAuctions:IsVisible() then AuctionsItemButton:Click() end
        end
        if CursorHasItem() then ClearCursor() end
    end
    return true
end

DFUI:NewMod("Items",22,function()
    N:Login(function()
        local dirty=CreateFrame("Frame")
        dirty:Hide()
        local function schedule() dirty:Show() end
        DFUI.Inventory.refreshNative=schedule
        dirty:SetScript("OnUpdate",function() dirty:Hide() refresh() end)
        local seen={}
        local function watch(f)
            if not f or seen[f] then return end
            seen[f]=true
            DFUI.env.HookScript(f,"OnShow",schedule)
            DFUI.env.HookScript(f,"OnHide",schedule)
        end
        local function register()
            watch(PaperDollFrame) watch(InspectFrame) watch(BankFrame) watch(TempEnchant1) watch(TempEnchant2)
            for i=1,NUM_CONTAINER_FRAMES or 12 do watch(_G["ContainerFrame"..i]) end
        end
        register()
        for _,e in ipairs({"BAG_UPDATE","PLAYERBANKSLOTS_CHANGED","PLAYER_TARGET_CHANGED","PLAYER_INVENTORY_CHANGED",
            "ADDON_LOADED","UNIT_INVENTORY_CHANGED","UPDATE_INVENTORY_ALERTS"}) do dirty:RegisterEvent(e) end
        dirty:SetScript("OnEvent",function()
            if event=="ADDON_LOADED" then register() end
            schedule()
        end)
        search=CreateFrame("EditBox","DFUIItemSearch",UIParent,"InputBoxTemplate")
        search:SetWidth(138) search:SetHeight(22)
        search:SetAutoFocus(false)
        search:SetFrameStrata("DIALOG")
        search:Hide()
        local function clear()
            search:SetText("")
            search:ClearFocus()
            schedule()
        end
        search:SetTextInsets(4,20,4,4)
        local clearButton=CreateFrame("Button",nil,search,"UIPanelCloseButton")
        search.clearButton=clearButton
        clearButton:SetWidth(20) clearButton:SetHeight(20)
        clearButton:SetPoint("RIGHT",search,"RIGHT",0,0)
        clearButton:SetScript("OnClick",clear)
        clearButton:Hide()
        search:SetScript("OnTextChanged",function()
            if (search:GetText() or "")=="" then clearButton:Hide() else clearButton:Show() end
            schedule()
        end)
        search:SetScript("OnEscapePressed",clear)
        search:SetScript("OnTabPressed",clear)
        search:SetScript("OnEnterPressed",function() search:ClearFocus() end)
        search:SetScript("OnHide",clear)
        if bagsOwned() then
            N:After(_G,"ContainerFrame_Update",schedule)
            if N:Own(43) then
                local original=_G.ContainerFrameItemButton_OnClick
                if original then
                    N:After(GameTooltip,"SetBagItem",hint)
                    _G.ContainerFrameItemButton_OnClick=function(...)
                        if arg[1]=="RightButton" and consume(this) then return end
                        return original(unpack(arg))
                    end
                end
            end
        end
        local function settings()
            schedule()
            DFUI.Inventory.dirty=true
        end
        DFUI:NewCallbacks("Items",{bagSearch=settings,qualityBorders=settings})
    end)
end)
