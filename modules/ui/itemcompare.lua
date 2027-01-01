local C,E=DFUI.ItemCompare,DFUI.Equipment
local sources={}
BINDING_HEADER_DFUI_COMPARE=DFUI.L("DFUI 装备对比")
BINDING_NAME_DFUI_COMPARE_CYCLE=DFUI.L("切换背包主副手搭配")
DFUI:NewDefaults("ItemCompare", {
    enabled={true},
    enableItemCompare={true,"checkbox",nil,nil,"通用",1,"装备对比","按住 Shift 悬停装备，查看当前穿戴的同部位物品"},
    alwaysCompare={false,"checkbox",nil,"enableItemCompare","通用",2,"始终对比","无需按住 Shift，自动跳过自己穿戴的装备"},
    showDelta={true,"checkbox",nil,"enableItemCompare","通用",3,"显示属性变化","绿色为增加，红色为减少。仅计算固定属性，不含天赋、触发和套装联动"},
})

local function left(t,i)
    local f=_G[t:GetName().."TextLeft"..i]
    return f and f:GetText()
end

-- Called by the existing item resolvers before details or prices are appended.
function C:Capture(t,link,method,a,b)
    if not self.collecting or not link then sources[t]=nil return end
    local item=self.Key(link)
    if not item then sources[t]=nil return end
    sources[t]={item=item,title=left(t,1),attempts=0,self=method=="SetInventoryItem" and a=="player" and b and b<=19}
end

local function header(t)
    local h=t.compareLabel
    if h then return h end
    h=CreateFrame("Frame",nil,t)
    t.compareLabel=h
    h:SetHeight(22)
    h:SetPoint("BOTTOMLEFT",t,"TOPLEFT",1,-1)
    h.bg=h:CreateTexture(nil,"BACKGROUND")
    h.bg:SetAllPoints(h)
    h.bg:SetTexture(C.texture)
    h.text=DFUI.Typography.Apply(h:CreateFontString(nil,"ARTWORK"),"groupTitle")
    h.text:SetPoint("CENTER",h,"CENTER",0,0)
    return h
end
local function label(t,title)
    local h=header(t)
    h.text:SetText(title)
    h:SetWidth(math.max(92,(h.text:GetStringWidth() or 84)+18))
    h:Show()
end
local function divider(t,index)
    t:AddLine(" ")
    local line=_G[t:GetName().."TextLeft"..t:NumLines()]
    if not line then return end
    local key="dfCompareRule"..index
    local bar=t[key] or t:CreateTexture(nil,"ARTWORK")
    t[key]=bar
    bar:SetTexture(.72,.58,.30,.55)
    bar:SetHeight(1)
    bar:ClearAllPoints()
    bar:SetPoint("LEFT",line,"LEFT",0,0)
    bar:SetPoint("RIGHT",t,"RIGHT",-10,0)
    bar:Show()
end
local function prepare(t,source)
    for i=1,2 do
        local bar=t["dfCompareRule"..i]
        if bar then bar:Hide() end
    end
    -- Container buttons re-own the source on every tooltip refresh. Only
    -- the position should follow it, not the lifetime of the comparison.
    t:SetOwner(UIParent,"ANCHOR_NONE")
    t:ClearAllPoints()
    t:ClearLines()
    t:SetPoint("TOPLEFT",source,"TOPRIGHT",4,0)
end
local function detail(t,row,index)
    if row.warning then t:AddLine(row.warning,1,.55,.25) return end
    if not row.rows then return end
    if row.known then
        divider(t,index or 1)
        t:AddLine(row.title,1,.82,0)
        if not row.rows[1] then t:AddLine(DFUI.L("已比较属性无变化"),.75,.75,.75) end
        for _,change in ipairs(row.rows) do
            if change[2]>0 then t:AddLine(change[1],.29,.97,.48)
            else t:AddLine(change[1],1,.41,.38) end
        end
    end
    if row.partial then t:AddLine(DFUI.L("仅比较固定属性"),.75,.75,.75) end
end
local function populate(t,source,row,plan)
    prepare(t,source)
    local title=DFUI.L("已装备").." · "..row.label
    if row.empty then
        title=DFUI.L("空槽").." · "..row.label
        t:AddLine(DFUI.L("未装备"),.72,.72,.72)
    elseif row.inv then
        if not t:SetInventoryItem("player",row.inv) then
            if row.item then plan.pending=true end
            t:Hide()
            return
        end
    else
        title=DFUI.L("若同时装备").." · "..row.label
        if not pcall(t.SetHyperlink,t,row.item) or t:NumLines()<1 then
            plan.pending=true
            t:Hide()
            return
        end
    end
    if row.item then DFUI.ItemInfo:ShowItemLevel(t,tonumber(DFUI.Inventory:ItemId(row.item))) end
    detail(t,row)
    if row==plan[1] and (plan.count or 0)>0 then
        local key=GetBindingKey and GetBindingKey("DFUI_COMPARE_CYCLE")
        t:AddLine(key and (key.." · "..DFUI.L("切换主副手搭配")) or "可在按键设置绑定切换搭配",.74,.78,.85)
    end
    label(t,title)
    t:Show()
    return true
end
local function summary(t,source,plan)
    prepare(t,source)
    for i,row in ipairs(plan) do
        local name=row.name or (row.item and GetItemInfo(row.item))
        local caption=row.inv and row.label or (DFUI.L("若同时装备").." · "..row.label)
        t:AddLine(caption.."  "..(name or (row.empty and DFUI.L("未装备") or "")),.86,.88,1)
        detail(t,row,i)
    end
    label(t,DFUI.L("装备对比"))
    t:Show()
end

local function ratio(t)
    return (t:GetEffectiveScale() or 1)/(UIParent:GetEffectiveScale() or 1)
end
local function place(state)
    local source,visible,plan=state.source,state.visible,state.plan
    local screen,height=UIParent:GetWidth() or GetScreenWidth(),UIParent:GetHeight() or GetScreenHeight()
    local scale=ratio(source)
    local left=(source:GetLeft() or 0)*scale
    local right=screen-(source:GetRight() or source:GetWidth())*scale
    local top=(source:GetTop() or height)*scale
    local room=math.max(left,right)
    local width,tall,head=0,0,0
    for _,t in ipairs(visible) do
        local r=ratio(t)
        width=width+math.max(t:GetWidth(),t.compareLabel:GetWidth()+1)*r+5
        tall=math.max(tall,t:GetHeight()*r)
        head=math.max(head,23*r)
    end
    if state.compact and state.fullWidth<=room and state.fullHeight<=height then
        return false -- space for both full tooltips again
    end
    if not state.compact and (width>room or tall+head>height) and (plan[1].known or plan[1].warning or (plan[2] and plan[2].known)) then
        state.compact,state.fullWidth,state.fullHeight=true,width,tall+head
        if visible[2] then visible[2]:Hide() end
        visible[2]=nil
        summary(visible[1],source,plan)
        tall=visible[1]:GetHeight()*ratio(visible[1])
        width=math.max(visible[1]:GetWidth(),visible[1].compareLabel:GetWidth()+1)*ratio(visible[1])+5
    end
    if width>room and not visible[2] then
        local t=visible[1]
        local below=top-source:GetHeight()*scale
        local r=ratio(t)
        if math.max(below,height-top)>=tall+head+6 then
            local x=math.max(2,math.min(left,screen-width))-left
            t:ClearAllPoints()
            if below>=height-top then t:SetPoint("TOPLEFT",source,"BOTTOMLEFT",x/r,-(head+4)/r)
            else t:SetPoint("BOTTOMLEFT",source,"TOPLEFT",x/r,4/r) end
            return
        end
    end
    local dir=right>=left and 1 or -1
    local offset=4
    local y=math.min(height-head-2,math.max(top,tall+2))-top
    for _,t in ipairs(visible) do
        local r=ratio(t)
        local w=math.max(t:GetWidth(),t.compareLabel:GetWidth()+1)
        t:ClearAllPoints()
        if dir==1 then t:SetPoint("TOPLEFT",source,"TOPRIGHT",offset/r,y/r)
        else t:SetPoint("TOPRIGHT",source,"TOPLEFT",-offset/r-(w-t:GetWidth()),y/r) end
        offset=offset+w*r+4
    end
end

DFUI:NewMod("ItemCompare",5,function()
    -- 为缺失的本地化全局变量补充多语言映射（Wand/Gun/Crossbow/Thrown/Projectile）
    local localeExtras = {
        ["deDE"] = { INVTYPE_WAND = "Zauberstab", INVTYPE_THROWN = "Wurfwaffe", INVTYPE_GUN = "Schusswaffe", INVTYPE_CROSSBOW = "Armbrust", INVTYPE_PROJECTILE = "Projektil" },
        ["enUS"] = { INVTYPE_WAND = "Wand", INVTYPE_THROWN = "Thrown", INVTYPE_GUN = "Gun", INVTYPE_CROSSBOW = "Crossbow", INVTYPE_PROJECTILE = "Projectile" },
        ["esES"] = { INVTYPE_WAND = "Varita", INVTYPE_THROWN = "Arma arrojadiza", INVTYPE_GUN = "Arma de fuego", INVTYPE_CROSSBOW = "Ballesta", INVTYPE_PROJECTILE = "Proyectil" },
        ["frFR"] = { INVTYPE_WAND = "Baguette", INVTYPE_THROWN = "Armes de jet", INVTYPE_GUN = "Arme \195\160 feu", INVTYPE_CROSSBOW = "Arbal\195\168te", INVTYPE_PROJECTILE = "Projectile" },
        ["koKR"] = { INVTYPE_WAND = "\235\167\136\235\178\149\235\180\137", INVTYPE_THROWN = "\237\136\172\236\178\153 \235\172\180\234\184\176", INVTYPE_GUN = "\236\180\157", INVTYPE_CROSSBOW = "\236\132\157\234\182\129", INVTYPE_PROJECTILE = "\237\136\172\236\130\172\236\178\180" },
        ["ruRU"] = { INVTYPE_WAND = "\208\150\208\181\208\183\208\187", INVTYPE_THROWN = "\208\156\208\181\209\130\208\176\209\130\208\181\208\187\209\140\208\189\208\190\208\181", INVTYPE_GUN = "\208\158\208\179\208\189\208\181\209\129\209\130\209\128\208\181\208\187\209\140\208\189\208\190\208\181", INVTYPE_CROSSBOW = "\208\144\209\128\208\177\208\176\208\187\208\181\209\130", INVTYPE_PROJECTILE = "\208\145\208\190\208\181\208\191\209\128\208\184\208\191\208\176\209\129\209\139" },
        ["zhCN"] = { INVTYPE_WAND = "\233\173\148\230\157\150", INVTYPE_THROWN = "\230\138\149\230\142\183\230\173\166\229\153\168", INVTYPE_GUN = "\230\158\170\230\162\176", INVTYPE_CROSSBOW = "\229\188\169", INVTYPE_PROJECTILE = "\229\188\185\232\141\175" },
    }
    local extras = localeExtras[GetLocale()] or localeExtras["enUS"]
    local slots,types={},{}
    for kind,id in pairs(E.equipSlot) do
        local text=_G[kind] or extras[kind]
        if text then slots[text],types[text]=id,kind end
    end
    for k,v in pairs(extras) do slots[_G[k] or v]=k=="INVTYPE_PROJECTILE" and 0 or 18 end

    -- The client's GameTooltip OnHide explicitly hides ShoppingTooltip1/2.
    -- Reuse its template without sharing those frames with FrameXML/AtlasLoot.
    local tips={}
    for i=1,2 do
        local t=CreateFrame("GameTooltip","DFUICompareTooltip"..i,UIParent,"ShoppingTooltipTemplate")
        if DFUI.StyleSmallTooltip then DFUI.StyleSmallTooltip(t) end
        tips[i]=t
        t:SetFrameStrata("TOOLTIP")
        t:EnableMouse(false)
        t:SetClampedToScreen(true)
        t:Hide()
        HookScript(t,"OnHide",function()
            if this.compareLabel then this.compareLabel:Hide() end
            for i=1,2 do
                local bar=this["dfCompareRule"..i]
                if bar then bar:Hide() end
            end
        end)
    end
    local active,watched=nil,{}
    local function clear()
        if active then
            for _,t in ipairs(tips) do
                if t.compareLabel then t.compareLabel:Hide() end
                t:Hide()
            end
            active=nil
        end
    end
    local function watch(t,atlas)
        if not t or watched[t] then return end
        watched[t]=true
        local function reset()
            sources[t]=nil
            -- Hide and SetBagItem may run in the same frame. Confirm an
            -- actual leave on the next update before tearing down either tip.
            if active and active.source==t then active.checkSource=true end
        end
        HookScript(t,"OnHide",reset)
        DFUI.Tweaks:Before(t,"SetOwner",reset)
        DFUI.Tweaks:Before(t,"ClearLines",reset)
        if atlas then
            DFUI.Tweaks:After(t,"SetHyperlink",function(tip,link) C:Capture(tip,link) end)
        end
    end
    watch(GameTooltip)
    watch(ItemRefTooltip)
    watch(AtlasLootTooltip,true)
    watch(AtlasLootTooltip2,true)

    local checker=CreateFrame("Frame")
    -- Re-read just the target slots. Some servers refresh the full item
    -- string (random suffix or enchant) without a bag update.
    local function signature(slot)
        local other
        if slot==11 or slot==13 then other=slot+1
        elseif slot==16 then other=17
        elseif slot==17 then other=16 end
        return GetInventoryItemLink("player",slot),other and GetInventoryItemLink("player",other)
    end
    local function redraw(state)
        if state.visible and not state.pending and not state.dirty then
            if not state.visible[1] or place(state)~=false then return end
        end
        if not state.plan or state.pending or state.dirty then
            state.plan=C:Build(state.item,state.kind,state.slot,state.index,DFUI.tempDB.ItemCompare.showDelta)
            state.tries=state.tries+1
            state.dirty=nil
        end
        local plan=state.plan
        local visible={}
        for i,t in ipairs(tips) do
            if not plan[i] then t:Hide()
            elseif populate(t,state.source,plan[i],plan) then table.insert(visible,t) end
        end
        state.visible,state.compact=visible,false
        if visible[1] then place(state) end
        state.count=plan.count or 0
        state.pending=plan.pending and state.tries<5
    end
    function C:Cycle()
        if not active or not active.count or active.count==0 or not active.source:IsVisible() then return end
        if not DFUI.tempDB.ItemCompare.alwaysCompare and not IsShiftKeyDown() then return end
        active.index=math.mod(active.index+1,active.count+1)
        active.dirty=true
        redraw(active)
    end
    local function compare(t,shift)
        if not t or not t:IsVisible() or not t:GetName() then return end
        local data=sources[t]
        local title=left(t,1)
        if data and data.title~=title then sources[t]=nil data=nil end
        if not shift and data and data.self then return end
        local item=data and data.item
        local kind,slot
        if item then
            if not data.kind and data.attempts<5 then
                local name,_,_,_,_,_,_,equip=GetItemInfo(item)
                data.attempts=data.attempts+1
                if name then data.kind=equip end
            end
            if data.kind then
                kind=data.kind
                slot=E.equipSlot[kind]
                if not slot and kind~="INVTYPE_AMMO" then return end
            end
        end
        if not slot then
            item=nil
            for i=1,t:NumLines() do
                local text=left(t,i)
                if i==2 and text then text=string.gsub(text,"^|cffffd100[^\n]+|r\n","") end
                if slots[text] then slot,kind=slots[text],types[text] break end
            end
        end
        if not slot then return end
        local x,y=t:GetLeft(),t:GetTop()
        local w,h=t:GetWidth(),t:GetHeight()
        local first,second
        if item then first,second=signature(slot) end
        local scale=ratio(t)
        if not active or active.source~=t or active.item~=item or active.slot~=slot or active.kind~=kind or active.title~=title
            or first~=active.first or second~=active.second then
            clear()
            active={source=t,item=item,slot=slot,kind=kind,title=title,index=0,tries=0,first=first,second=second}
        elseif not active.pending and not active.dirty and active.x==x and active.y==y and active.w==w and active.h==h and active.scale==scale then
            return true
        end
        active.x,active.y,active.w,active.h,active.scale=x,y,w,h,scale
        redraw(active)
        return true
    end
    checker:RegisterEvent("UNIT_INVENTORY_CHANGED")
    checker:RegisterEvent("BAG_UPDATE")
    checker:RegisterEvent("SKILL_LINES_CHANGED")
    checker:RegisterEvent("UPDATE_BINDINGS")
    checker:RegisterEvent("ADDON_LOADED")
    checker:SetScript("OnEvent",function()
        if event=="ADDON_LOADED" then
            watch(AtlasLootTooltip,true)
            watch(AtlasLootTooltip2,true)
            return
        end
        if not active then return end
        -- Real gear changes are detected by the full slot signatures. A
        -- repeated inventory notification alone must not reset a stable tip.
        if event=="UNIT_INVENTORY_CHANGED" and (arg1~="player" or (active.item and active.plan and not active.plan.pending)) then return end
        if event=="BAG_UPDATE" and active.slot~=16 and active.slot~=17 then return end
        active.index,active.tries,active.dirty=0,0,true
    end)
    checker:SetScript("OnUpdate",function()
        if active and active.checkSource then
            active.checkSource=nil
            -- Reused tips can change owner or item without ever hiding. A
            -- same-frame bag refill of the same link keeps the cached plan.
            local t=active.source
            local data=sources[t]
            if not t:IsVisible() then clear()
            elseif not data or data.item~=active.item or data.title~=active.title
                or (data.self and not IsShiftKeyDown()) then
                checker.elapsed=.1
            end
        end
        checker.elapsed=(checker.elapsed or 0)+arg1
        if checker.elapsed<.1 then return end
        checker.elapsed=0
        local shift=IsShiftKeyDown()
        if not shift and not DFUI.tempDB.ItemCompare.alwaysCompare then clear() return end
        watch(AtlasLootTooltip,true)
        watch(AtlasLootTooltip2,true)
        if not (compare(GameTooltip,shift) or compare(AtlasLootTooltip2,shift) or
            compare(AtlasLootTooltip,shift) or compare(ItemRefTooltip,shift)) then clear() end
    end)
    local function toggle(value)
        clear()
        C.collecting=value
        if not value then sources={} end
        if value then checker:Show() else checker:Hide() end
    end
    DFUI:NewCallbacks("ItemCompare",{enableItemCompare=toggle,alwaysCompare=clear,showDelta=clear})
end)
