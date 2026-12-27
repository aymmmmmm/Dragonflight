setfenv(1,DFUI:GetEnv())
local E=DFUI.Equipment
local DOLL=DFUI:GetInfoOrCons("tex").."character\\doll-"
local SIZE,COLS,PAGE=37,5,20

-- 10.1 EquipmentFlyout uses separate end caps for one item, a row, and a grid.
local function layout(f,n,pages)
    local rows=math.ceil(n/COLS)
    local height=43+(rows-1)*42
    f:SetWidth(math.min(n,COLS)*41-1)
    f:SetHeight(height+(pages>1 and 41 or 0))
    local used=0
    local function piece(x,y,w,h,l,t,r,b)
        used=used+1
        local tex=f.parts[used]
        if not tex then
            tex=f:CreateTexture(nil,"BACKGROUND")
            tex:SetTexture(DOLL.."flyout.tga")
            f.parts[used]=tex
        end
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT",f,"TOPLEFT",x,y)
        tex:SetWidth(w)
        tex:SetHeight(h)
        tex:SetTexCoord(l/256,r/256,t/256,b/256)
        tex:Show()
    end
    if n==1 then
        piece(-5,4,25,54,0,142,25,199)
        piece(20,4,24,54,107,142,131,199)
    elseif rows==1 then
        piece(-5,4,43,54,0,142,43,199)
        for i=0,n-3 do piece(38+i*41,4,41,54,43,142,84,199) end
        piece(38+(n-2)*41,4,47,54,84,142,131,199)
    else
        piece(-5,4,214,49,0,0,214,49)
        for i=0,rows-3 do piece(-5,-45-i*42,214,42,0,49,214,91) end
        piece(-5,-45-(rows-2)*42,214,49,0,91,214,140)
    end
    if pages>1 then
        piece(-5,-height,214,41,0,202,214,243)
        f.nav:Show()
        f.counter:SetText(f.page.." / "..pages)
        if f.page>1 then f.prev:Enable() else f.prev:Disable() end
        if f.page<pages then f.next:Enable() else f.next:Disable() end
    else f.nav:Hide() end
    for i=used+1,table.getn(f.parts) do f.parts[i]:Hide() end
end

local function anchor(owner)
    local x=owner:GetCenter()
    if x and x*owner:GetEffectiveScale()>UIParent:GetWidth()*UIParent:GetEffectiveScale()*.5 then
        return "ANCHOR_LEFT"
    end
    return "ANCHOR_RIGHT"
end

local function broken(s)
    if not DURABILITY_TEMPLATE or not DFUI_Libs or not DFUI_Libs.libtipscan then return end
    local tip=DFUI_Libs.libtipscan:GetScanner("EquipmentFlyout")
    tip:SetBagItem(s.bag,s.slot)
    local _,max=tip:FindText("0%s*/%s*(%d+)")
    if max and tonumber(max)>0 then
        return tip:FindText(string.format(DURABILITY_TEMPLATE,0,tonumber(max)),true)
    end
end

local function cooldown(b)
    local s=b.choice and b.choice.source
    if s and GetContainerItemCooldown and CooldownFrame_SetTimer then
        local start,duration,enabled=GetContainerItemCooldown(s.bag,s.slot)
        if start and duration and duration>0 and enabled==1 then
            if not b.cooldown then
                b.cooldown=CreateFrame("Model",nil,b,"CooldownFrameTemplate")
                b.cooldown:SetAllPoints(b)
            end
            CooldownFrame_SetTimer(b.cooldown,start,duration,enabled)
            return
        end
    end
    if b.cooldown then b.cooldown:Hide() end
end

local function decorate(b,level)
    local s=b.choice.source
    b.broken=s and broken(s)
    b.icon:SetVertexColor(1,b.broken and .2 or 1,b.broken and .2 or 1)
    local other=s and level and DFUI.ItemInfo:Level(tonumber(s.id))
    b.gain=other and other>level and other-level or nil
    if b.gain then
        if not b.up then
            b.up=b:CreateTexture(nil,"OVERLAY")
            b.up:SetTexture(DFUI:GetInfoOrCons("tex").."interface\\buttons\\minimal-sb-arrow-up.tga")
            b.up:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1)
            b.up:SetWidth(17)
            b.up:SetHeight(11)
            b.up:SetVertexColor(.2,1,.2)
        end
        b.up:Show()
    elseif b.up then b.up:Hide() end
    cooldown(b)
end

local function tooltip(b)
    local choice=b.choice
    if not choice then return end
    local f=b:GetParent()
    local side=anchor(f)
    local follow=DFUI:GetTempDB("Tooltip","enabled") and DFUI:GetTempDB("Tooltip","toolTipMouse")
    GameTooltip:SetOwner(b,follow and side or "ANCHOR_NONE")
    if not follow then
        GameTooltip:ClearAllPoints()
        if side=="ANCHOR_LEFT" then GameTooltip:SetPoint("TOPRIGHT",f,"TOPLEFT",-8,0)
        else GameTooltip:SetPoint("TOPLEFT",f,"TOPRIGHT",8,0) end
    end
    local s=choice.source
    if s then
        GameTooltip:SetBagItem(s.bag,s.slot)
        if b.broken then GameTooltip:AddLine(DFUI.L("装备已损坏"),1,.2,.2) end
        if b.gain then GameTooltip:AddLine(DFUI.L("物品等级 +")..b.gain..DFUI.L("（仅比较装等）"),.3,1,.3) end
    else GameTooltip:SetText(choice.name,1,.82,0) end
    GameTooltip:Show()
end

local function createButton(f,i)
    local b=CreateFrame("Button",nil,f)
    b:SetWidth(SIZE)
    b:SetHeight(SIZE)
    b:SetPoint("TOPLEFT",f,"TOPLEFT",3+math.mod(i-1,COLS)*41,-3-math.floor((i-1)/COLS)*42)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetAllPoints(b)
    b.border=b:CreateTexture(nil,"OVERLAY")
    DFUI.ItemArt.FitBorder(b.border,b,SIZE)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    b:SetScript("OnEnter",function() tooltip(b) end)
    local function leave()
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    b:SetScript("OnClick",function()
        local choice=b.choice
        if not choice or not f:IsVisible() or E.job or (not f.pinned and not IsAltKeyDown()) then return end
        local s=choice.source
        if choice.current~=GetInventoryItemLink("player",f.slotID)
            or (s and GetContainerItemLink(s.bag,s.slot)~=s.link) then
            f.dirty=true
            return
        end
        if choice.draft then
            local include,draft=f.draft(f.slotID)
            if draft==choice.draft and include==choice.include then f.draft(f.slotID,true) end
            f.close()
            return
        end
        if f.pinned then f.close() end
        E:Wear(choice,true)
    end)
    DFUI.GuardPanelPress(b,function()
        local choice=b.choice
        if choice then
            local s=choice.source
            return f.slotID,choice.current,s and s.bag,s and s.slot,s and s.item,choice.draft,choice.include
        end
    end)
    return b
end

local function draw(f,page)
    local count=table.getn(f.choices)
    local pages=math.ceil(count/PAGE)
    if count==0 then f:Hide() return end
    f.page=math.max(1,math.min(page,pages))
    local offset=(f.page-1)*PAGE
    local n=math.min(count-offset,PAGE)
    layout(f,pages>1 and PAGE or n,pages)
    local id=DFUI.Inventory:ItemId(f.choices[1].current)
    local level=id and DFUI.ItemInfo and DFUI.ItemInfo:Enabled() and DFUI.ItemInfo:Level(tonumber(id))
    for i=1,n do
        local b=f.buttons[i] or createButton(f,i)
        f.buttons[i]=b
        b.choice=f.choices[offset+i]
        local s=b.choice.source
        b.icon:SetTexture(s and s.icon or b.choice.icon or DOLL.."itemintobag.tga")
        if s then DFUI.ItemArt.Icon(b.icon) else b.icon:SetTexCoord(0,1,0,1) end
        DFUI.ItemArt.Border(b.border,s and s.quality)
        decorate(b,level)
        b:Show()
        if GameTooltip:IsOwned(b) then tooltip(b) end
    end
    for i=n+1,table.getn(f.buttons) do
        f.buttons[i].choice=nil
        f.buttons[i]:Hide()
    end
    f:Show()
end

local function navigation(f)
    local nav=CreateFrame("Frame",nil,f)
    f.nav=nav
    nav:SetWidth(204)
    nav:SetHeight(41)
    nav:SetPoint("BOTTOM",f,"BOTTOM",0,0)
    f.counter=DFUI.Typography.Apply(nav:CreateFontString(nil,"OVERLAY"),"value")
    f.counter:SetPoint("CENTER",nav,"CENTER",0,1)
    local function turn(side,name,delta)
        local b=CreateFrame("Button",nil,nav)
        b:SetWidth(32)
        b:SetHeight(32)
        b:SetPoint(side,nav,side,0,1)
        local path="Interface\\Buttons\\UI-SpellbookIcon-"..name.."Page-"
        b:SetNormalTexture(path.."Up")
        b:SetPushedTexture(path.."Down")
        b:SetDisabledTexture(path.."Disabled")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
        b:SetScript("OnClick",function() draw(f,f.page+delta) end)
        return b
    end
    f.prev=turn("LEFT","Prev",-1)
    f.next=turn("RIGHT","Next",1)
    DFUI.AttachPageWheel(f,f.prev,f.next)
end

-- 10.1 GearManager-FlyoutButton uses the top half for normal and the
-- bottom half for highlight. Rotate the same art for the two side columns.
local function createPopout(parent,slot)
    local b=CreateFrame("Button",nil,parent)
    local vertical=slot.dfDollSide=="bottom"
    b:SetFrameLevel(slot:GetFrameLevel()+1)
    if vertical then
        b:SetHitRectInsets(-1,-1,0,-5)
        b:SetWidth(38)
        b:SetHeight(16)
        b:SetPoint("TOP",slot,"BOTTOM",0,4)
    else
        b:SetHitRectInsets(0,-5,-1,-1)
        b:SetWidth(16)
        b:SetHeight(38)
        b:SetPoint("LEFT",slot,"RIGHT",-8,0)
    end
    local function face(layer)
        local t=b:CreateTexture(nil,layer)
        t:SetTexture(DOLL.."flyoutbutton.tga")
        t:SetAllPoints(b)
        return t
    end
    local normal,highlight=face("ARTWORK"),face("HIGHLIGHT")
    b:SetNormalTexture(normal)
    b:SetHighlightTexture(highlight)
    local function orient(t,y,reversed)
        local u,v=10/64,54/64
        local a,z=y+.5,y
        if reversed then a,z=z,a end
        if vertical then t:SetTexCoord(u,v,a,z)
        else t:SetTexCoord(u,a,v,a,u,z,v,z) end
    end
    function b:Reverse(on)
        orient(normal,0,on)
        orient(highlight,.5,on)
    end
    b:Reverse(false)
    return b
end

function DFUI.CreateEquipmentFlyout(pane,editor,draft)
    -- The sidebar may be collapsed. Only the player's paper doll owns this UI.
    local watcher=CreateFrame("Frame",nil,PaperDollFrame)
    local f=CreateFrame("Frame","DFUI_EquipmentFlyout",watcher)
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(PaperDollFrame:GetFrameLevel()+20)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f.buttons,f.parts={},{}
    f.draft=draft
    navigation(f)
    local glow=f:CreateTexture(nil,"OVERLAY")
    glow:SetTexture(DOLL.."itembutton-highlight.tga")
    glow:SetTexCoord(0,50/64,0,50/64)
    glow:SetWidth(50)
    glow:SetHeight(50)
    f:Hide()
    local popouts=CreateFrame("Frame",nil,pane)
    popouts:SetAllPoints(pane)
    popouts:Hide()
    local hovered,active,escape,prior
    function popouts:RefreshDraft()
        if active then f.dirty=true end
    end
    local function pin(slot)
        if f.pinned then f.pinned.dfPopout:Reverse(false) end
        f.pinned=slot
        if slot then slot.dfPopout:Reverse(true) end
    end
    local function close()
        if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
        for _,b in ipairs(f.buttons) do
            if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        end
        if escape and _G.ToggleGameMenu==escape then _G.ToggleGameMenu=prior end
        escape,prior=nil,nil
        f:Hide()
        f.choices,f.slotID,f.dirty,active=nil,nil,nil,nil
        pin(nil)
        watcher:UnregisterEvent("BAG_UPDATE")
        watcher:UnregisterEvent("BAG_UPDATE_COOLDOWN")
        watcher:UnregisterEvent("UPDATE_INVENTORY_ALERTS")
        watcher:UnregisterEvent("UNIT_INVENTORY_CHANGED")
        if not hovered then watcher:SetScript("OnUpdate",nil) end
    end
    f.close=close
    popouts:SetScript("OnHide",function()
        if f.pinned then close() end
    end)
    local function hint(slot)
        if not CursorHasItem() and not SpellIsTargeting() and GameTooltip:IsOwned(slot) then
            GameTooltip:AddLine(DFUI.L("按住 Alt 查看可替换装备"),.5,.85,1)
            GameTooltip:Show()
        end
    end
    -- The stock OnUpdate calls the global enter routine again each frame,
    -- replacing the tooltip contents. Append to each native rebuild just once.
    local nativeHint=type(PaperDollItemSlotButton_OnEnter)=="function"
    if nativeHint then
        hooksecurefunc("PaperDollItemSlotButton_OnEnter",function()
            if this and this.dfFlyoutID and not IsAltKeyDown() then hint(this) end
        end,true)
    end
    local function restore()
        close()
        if hovered then
            GameTooltip:SetOwner(hovered,anchor(hovered))
            if not GameTooltip:SetInventoryItem("player",hovered.dfFlyoutID) then
                GameTooltip:SetText(E.slotLabels[hovered.dfFlyoutID])
            end
            hint(hovered)
        end
    end
    watcher:SetScript("OnHide",function() hovered=nil close() end)
    watcher:SetScript("OnEvent",function()
        if event=="BAG_UPDATE_COOLDOWN" then
            for _,b in ipairs(f.buttons) do if b.choice then cooldown(b) end end
        elseif event~="UNIT_INVENTORY_CHANGED" or arg1=="player" then f.dirty=true end
    end)
    -- 1.12 has no MODIFIER_STATE_CHANGED. Poll only while over a slot or
    -- holding its flyout. Crossing the gap to a candidate must keep it open.
    local function update()
        if CursorHasItem() or SpellIsTargeting() or (editor:IsVisible() and editor.current) then
            if active then close() end
            return
        end
        if f.pinned and (not popouts:IsVisible() or (IsAltKeyDown() and hovered and hovered~=f.pinned)) then
            close()
        end
        if not f.pinned and not IsAltKeyDown() then
            if active then restore() end
            return
        end
        local target=f.pinned or hovered
        if target and target~=active then
            active=target
            f.slotID,f.page,f.dirty=active.dfFlyoutID,1,true
            watcher:RegisterEvent("BAG_UPDATE")
            watcher:RegisterEvent("BAG_UPDATE_COOLDOWN")
            watcher:RegisterEvent("UPDATE_INVENTORY_ALERTS")
            watcher:RegisterEvent("UNIT_INVENTORY_CHANGED")
            glow:ClearAllPoints()
            glow:SetPoint("CENTER",active,"CENTER",0,0)
            f:ClearAllPoints()
            if active.dfDollSide=="bottom" then
                f:SetPoint("TOPLEFT",active,"BOTTOMLEFT",0,-12)
            else
                f:SetPoint("TOPLEFT",active,"TOPRIGHT",8,-3)
            end
        end
        if active and f.dirty then
            f.dirty=nil
            f.choices=E:Choices(f.slotID)
            local include,context=draft(f.slotID)
            if context then
                local current=GetInventoryItemLink("player",f.slotID)
                table.insert(f.choices,current and 2 or 1,{draft=context,include=include,current=current,
                    name=include and "在套装中忽略此部位" or "将此部位加入套装",
                    icon=include and "Interface\\Buttons\\UI-GroupLoot-Pass-Up" or "Interface\\Buttons\\UI-CheckBox-Check"})
            end
            draw(f,f.page)
            if f:IsShown() and not escape then
                local previous=_G.ToggleGameMenu
                prior=previous
                local function dismiss(clicked)
                    if escape==dismiss and f:IsShown() then hovered=nil close()
                    elseif previous then return previous(clicked) end
                end
                escape=dismiss
                _G.ToggleGameMenu=dismiss
            end
            if not f:IsShown() and (escape or f.pinned or not hovered) then close() end
        end
        -- The native OnUpdate reanchors any tooltip owned by the slot.
        -- Give the open flyout ownership so the icon row stays unobscured.
        if hovered and hovered==active and f:IsShown() and GameTooltip:IsOwned(hovered) then
            GameTooltip:SetOwner(f,anchor(f))
            if not GameTooltip:SetInventoryItem("player",f.slotID) then
                GameTooltip:SetText(E.slotLabels[f.slotID])
            end
        end
    end
    for id,name in ipairs(E.slots) do
        local slot=_G["Character"..name.."Slot"]
        if slot then
            slot.dfFlyoutID=id
            local click=slot:GetScript("OnClick")
            if click then
                slot:SetScript("OnClick",function()
                    if not CursorHasItem() and not SpellIsTargeting() then
                        if IsAltKeyDown() then
                            DFUI.HandleAltItemLink(arg1,GetInventoryItemLink("player",slot.dfFlyoutID))
                            return
                        end
                        if arg1=="RightButton" and (IsControlKeyDown() or IsShiftKeyDown()) then return end
                    end
                    return click()
                end)
            end
            local arrow=createPopout(popouts,slot)
            slot.dfPopout=arrow
            arrow:SetScript("OnClick",function()
                if f.pinned==slot then close() return end
                if CursorHasItem() or SpellIsTargeting() or (editor:IsVisible() and editor.current) then return end
                pin(slot)
                watcher:SetScript("OnUpdate",update)
                update()
            end)
            HookScript(slot,"OnEnter",function()
                hovered=slot
                if not nativeHint and not IsAltKeyDown() then hint(slot) end
                watcher:SetScript("OnUpdate",update)
                update()
            end)
            HookScript(slot,"OnLeave",function()
                if hovered==slot then hovered=nil end
                if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
                if not f:IsShown() then close() end
            end)
        end
    end
    return popouts
end
