setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("DressUp", {
    enabled = {true},
})

local TEX = DFUI:GetInfoOrCons("tex").."character\\dress-"
local hints = {
    zhCN="Ctrl + 左键点击物品试穿", zhTW="Ctrl + 左鍵點擊物品試穿",
    enUS="Ctrl + left-click to try on", deDE="Strg + Linksklick zum Anprobieren",
    frFR="Ctrl + clic gauche pour essayer", esES="Ctrl + clic izquierdo para probar",
    ruRU="Ctrl + ЛКМ для примерки", koKR="Ctrl + 왼쪽 클릭으로 입어보기",
}
local order = {1,3,15,5,4,19,9,10,6,7,8,16,17,18}
local opacity = {HUNTER=.45,MAGE=.45,PALADIN=.21,ROGUE=.65,SHAMAN=.4,WARLOCK=.4}
-- dressingroom-itemborder-* in UiTextureAtlas 1878, 40px at 20 UI units.
local borders = {[0]={316,43},{358,85},{358,43},{400,1},{442,43},{400,43},{358,1}}

local function atlas(tex,x1,x2,y1,y2)
    tex:SetTexture(TEX.."panel.tga")
    tex:SetTexCoord(x1/512,x2/512,y1/512,y2/512)
end

local function slotName(id)
    local slot=DFUI.Equipment.slots[id]
    return getglobal(string.upper(slot).."SLOT") or DFUI.Equipment.slotLabels[id]
end

local function addSlot(side,id,index)
    local row=CreateFrame("Button",nil,side)
    row:SetWidth(272)
    row:SetHeight(26)
    row:SetPoint("TOP",side,"TOP",0,-49-(index-1)*29)
    row.preview=row:CreateTexture(nil,"BACKGROUND")
    row.preview:SetAllPoints(row)
    row.preview:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.preview:SetBlendMode("ADD")
    row.preview:SetAlpha(.36)
    row.preview:Hide()
    local icon=row:CreateTexture(nil,"BORDER")
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetPoint("LEFT",row,"LEFT",0,0)
    DFUI.ItemArt.Icon(icon)
    row.icon=icon
    row.border=row:CreateTexture(nil,"ARTWORK")
    row.border:SetAllPoints(icon)
    local slot=DFUI.Typography.Apply(row:CreateFontString(nil,"OVERLAY"),"rowSub")
    slot:SetPoint("LEFT",row,"LEFT",27,0)
    slot:SetWidth(66)
    slot:SetHeight(18)
    slot:SetJustifyH("LEFT")
    slot:SetText(slotName(id))
    local name=DFUI.Typography.Apply(row:CreateFontString(nil,"OVERLAY"),"rowMain")
    name:SetPoint("RIGHT",row,"RIGHT",0,0)
    name:SetWidth(175)
    name:SetHeight(18)
    name:SetJustifyH("RIGHT")
    row.itemName=name
    row:SetScript("OnEnter",function()
        if not row.item then return end
        GameTooltip:SetOwner(row,"ANCHOR_LEFT")
        GameTooltip:SetHyperlink(row.item)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function()
        if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
    end)
    return row
end

-- 1.12 has no transmog sources. Snapshot the original outfit, then replay
-- only this model's preview requests. No bag moves, equips or saved sets.
local function bindOutfit(side,model)
    local rows,base,trials,worn={},{},{},{}
    for index,id in ipairs(order) do rows[id]=addSlot(side,id,index) end
    local elapsed,attempt
    local function refresh()
        local outfit={}
        local pending=false
        for _,id in ipairs(order) do outfit[id]=base[id] end
        for _,item in ipairs(trials) do
            local name,_,_,_,_,_,_,equip=GetItemInfo(item)
            local id=DFUI.Equipment.equipSlot[equip]
            if not name then pending=true end
            if rows[id] then
                -- The client also calls TryOn for the equipped tabard.
                -- Restore the original link when a preview returns to the same ID.
                if item==tonumber(DFUI.Inventory:ItemId(worn[id])) then
                    outfit[id]=worn[id]
                else
                    outfit[id]=item
                end
                if equip=="INVTYPE_2HWEAPON" then outfit[17]=nil end
                if id==17 and outfit[16] then
                    local _,_,_,_,_,_,_,main=GetItemInfo(outfit[16])
                    if not main then pending=true
                    elseif main=="INVTYPE_2HWEAPON" then outfit[16]=nil end
                end
            end
        end
        -- Compact resolved requests so repeated previews only re-read the
        -- current slots. Keep order until missing item data has arrived.
        if not pending then base,trials=outfit,{} end
        for id,row in pairs(rows) do
            local key=outfit[id]
            local changed=key~=worn[id]
            if changed then row.preview:Show() else row.preview:Hide() end
            local name,item,quality,icon
            if key then
                local title,link,q,_,_,_,_,_,texture=GetItemInfo(key)
                name,item,quality,icon=title,link,q,texture
                if not name then pending=true end
            end
            if GameTooltip:IsOwned(row) and row.item~=item then GameTooltip:Hide() end
            row.item=item
            row.icon:SetTexture(icon)
            if icon then
                local xy=borders[quality] or borders[1]
                atlas(row.border,xy[1],xy[1]+40,xy[2],xy[2]+40)
                row.border:Show()
            else
                row.border:Hide()
            end
            row.itemName:SetText(name or (key and "…" or "—"))
            if name and changed then row.itemName:SetTextColor(DFUI.ItemInfo:Color(quality))
            elseif name then row.itemName:SetTextColor(DFUI.Typography.Color("rowMain"))
            else row.itemName:SetTextColor(DFUI.Typography.Color("rowMain","disabled")) end
        end
        return pending
    end
    local function retry()
        elapsed=elapsed+arg1
        if elapsed<.3 then return end
        elapsed,attempt=0,attempt+1
        if not refresh() or attempt>=5 then side:SetScript("OnUpdate",nil) end
    end
    local function update()
        elapsed,attempt=0,0
        if side:IsVisible() and refresh() then side:SetScript("OnUpdate",retry)
        else side:SetScript("OnUpdate",nil) end
    end
    local function snapshot()
        worn,trials={},{}
        for _,id in ipairs(order) do
            local link=GetInventoryItemLink("player",id)
            local _,_,item=string.find(link or "","(item:[^|]+)")
            worn[id]=item
        end
        base=worn
        update()
    end
    DFUI.Tweaks:After(model,"TryOn",function(_,item)
        if not DressUpFrame:IsVisible() or not item then return end
        local key=tonumber(item) or tonumber(DFUI.Inventory:ItemId(tostring(item)))
        if not key or key<=0 then return end
        table.insert(trials,key)
        update()
    end)
    side:SetScript("OnShow",update)
    side:SetScript("OnHide",function() side:SetScript("OnUpdate",nil) end)
    return snapshot
end

local function createDetails(bg,model,scene,class)
    local side=CreateFrame("Frame","DFUI_DressUpDetails",bg)
    side:Hide()
    side:SetWidth(313)
    side:SetHeight(473)
    side:SetFrameLevel(model:GetFrameLevel()+4)
    side:EnableMouse(true)
    local black=side:CreateTexture(nil,"BACKGROUND")
    black:SetPoint("TOPLEFT",side,"TOPLEFT",6,-19)
    black:SetPoint("BOTTOMRIGHT",side,"BOTTOMRIGHT",-6,9)
    black:SetTexture(0,0,0,1)
    local art=side:CreateTexture(nil,"BORDER")
    art:SetAllPoints(black)
    art:SetTexture(scene)
    art:SetTexCoord((1+478*71/444)/512,(1+478*372/444)/512,1/512,(1+500*446/464)/512)
    art:SetAlpha(opacity[class] or .25)
    local border=side:CreateTexture(nil,"ARTWORK")
    border:SetAllPoints(side)
    atlas(border,1,314,1,474)
    local title=DFUI.Typography.Apply(side:CreateFontString(nil,"OVERLAY"),"groupTitle")
    title:SetPoint("TOP",side,"TOP",0,-25)
    title:SetText(GetLocale()=="zhCN" and DFUI.L("试穿清单") or DRESSUP_FRAME)
    local snapshot=bindOutfit(side,model)

    local toggle=CreateFrame("Button","DFUI_DressUpToggle",bg)
    toggle:SetWidth(27)
    toggle:SetHeight(25)
    toggle:SetPoint("TOPRIGHT",bg,"TOPRIGHT",-11,-30)
    toggle:SetFrameLevel(side:GetFrameLevel()+1)
    local up=toggle:CreateTexture(nil,"ARTWORK")
    local down=toggle:CreateTexture(nil,"ARTWORK")
    local glow=toggle:CreateTexture(nil,"HIGHLIGHT")
    for _,t in ipairs({up,down,glow}) do t:SetAllPoints(toggle) end
    atlas(up,484,511,43,68)
    atlas(down,484,511,1,26)
    atlas(glow,484,511,43,68)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(.45)
    toggle:SetNormalTexture(up)
    toggle:SetPushedTexture(down)
    toggle:SetHighlightTexture(glow)
    toggle:SetScript("OnEnter",function()
        DFUI.tools.ShowPanelTip(toggle,"ANCHOR_LEFT",title:GetText(),DRESSUP_FRAME_INSTRUCTIONS)
    end)
    toggle:SetScript("OnLeave",DFUI.tools.LeavePanelTip)

    -- Let the native panel manager place the main window. Never displace
    -- another open panel just to fit the optional list.
    local expanded,overlay,external=true,false,nil
    local function layout()
        if not DressUpFrame:IsVisible() then return end
        local right=bg:GetRight()
        local scale=bg:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local room=right~=nil and UIParent:GetWidth()-right*scale>=304*scale
        if room then
            local nextPanel
            if not GetUIPanel then
                -- 1.12 原版只有左、中两个位置。
                if GetLeftFrame and GetLeftFrame()==DressUpFrame then nextPanel=GetCenterFrame() end
            elseif GetUIPanel("left")==DressUpFrame then nextPanel=GetUIPanel("center")
            elseif GetUIPanel("center")==DressUpFrame then nextPanel=GetUIPanel("right") end
            if nextPanel and nextPanel:IsShown() then room=false end
        end
        if room~=external then
            external=room
            side:ClearAllPoints()
            if room then
                overlay=false
                side:SetScale(1)
                side:SetPoint("TOPLEFT",bg,"TOPRIGHT",-9,-29)
            else
                side:SetScale(.94)
                side:SetPoint("TOPRIGHT",bg,"TOPRIGHT",-5,-61)
            end
        end
        if (room and expanded) or overlay then side:Show() else side:Hide() end
        return room
    end
    toggle:SetScript("OnClick",function()
        if layout() then expanded=not expanded else overlay=not overlay end
        layout()
    end)
    HookScript(DressUpFrame,"OnHide",function() overlay=false side:Hide() end)
    DFUI.AfterPanelLayout(layout)
    return snapshot,layout
end

DFUI:NewMod("DressUp", 5, function()
    DFUI.HidePanelTextures(DressUpFrame,{skip=DressUpFramePortrait})
    DressUpFrameCloseButton:Hide()
    DressUpFrame:SetWidth(474)
    DressUpFrame:SetHeight(561)
    local bg=DFUI.CreatePaperDollFrame("DFUI_DressUpBg",DressUpFrame,450,545,1,-1)
    bg:SetPoint("TOPLEFT",DressUpFrame,"TOPLEFT",12,-12)
    DFUI.StylePanelTitle(bg,DressUpFrameTitleText,nil,{leftInset=60})
    DFUI.AttachPortrait(bg,DressUpFramePortrait)
    local help=DressUpFrameDescriptionText
    DFUI.Typography.Apply(help,"note")
    help:ClearAllPoints()
    help:SetPoint("CENTER",bg,"TOP",6,-42)
    help:SetWidth(330)
    help:SetHeight(20)
    help:SetText(hints[GetLocale()] or hints.enUS)
    help:SetJustifyH("CENTER")
    help:SetJustifyV("MIDDLE")

    local close=DFUI.CreateRedButton(bg,"close",function() HideUIPanel(DressUpFrame) end)
    close:SetPoint("TOPRIGHT",bg,"TOPRIGHT",0,-1)
    close:SetWidth(20)
    close:SetHeight(20)
    close:SetFrameLevel(bg:GetFrameLevel()+3)

    -- 10.1 DressUpFrames.xml and UiTextureAtlasMember 6682..6691.
    local _,class=UnitClass("player")
    if not DFUI_CLASS_ICON_COORDS[class] then class="WARRIOR" end
    local scene=TEX..string.lower(class)..".tga"
    local inset=DFUI.CreateRetailInset(bg,{name="DFUI_DressUpInset",anchors={5,-60,-7,25},levelOffset=0})
    inset:Show()
    local art=inset:CreateTexture(nil,"BORDER")
    art:SetTexture(scene)
    art:SetTexCoord(1/512,479/512,1/512,501/512)
    art:SetPoint("TOPLEFT",bg,"TOPLEFT",7,-63)
    art:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",-9,28)
    local model=DressUpModel
    model:ClearAllPoints()
    model:SetScale(1)
    model:SetPoint("TOPLEFT",bg,"TOPLEFT",7,-63)
    model:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",-9,28)
    model:SetFrameLevel(DressUpFrame:GetFrameLevel()+1)
    local driver=CreateFrame("Frame",nil,model)
    local reset=DFUI.BindModelControls(model,driver,0)
    local snapshot,layout=createDetails(bg,model,scene,class)

    DFUI.SkinActionButtons(DressUpFrameResetButton,DressUpFrameCancelButton)
    for i,b in ipairs({DressUpFrameCancelButton,DressUpFrameResetButton}) do
        b:ClearAllPoints()
        b:SetWidth(80)
        b:SetHeight(22)
        b:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",-7-(i-1)*80,4)
    end
    HookScript(DressUpFrameResetButton,"OnClick",function() reset() snapshot() end)
    local function open()
        bg:Show()
        reset()
        snapshot()
        layout()
    end
    HookScript(DressUpFrame,"OnShow",open)
    if DressUpFrame:IsVisible() then open() end

    local callbacks = {}
    DFUI:NewCallbacks("DressUp", callbacks)
end)
