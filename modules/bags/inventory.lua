-- Physical slots are immutable addresses. Layout, history and moves never share buttons.
local I = {bags={0,1,2,3,4}, bank={-1,5,6,7,8,9,10}, fresh={}, groups={
    "任务","装备","消耗品","材料","其他","垃圾","空格"
}}
DFUI.Inventory = I
DFUI:NewDefaults("Bags", {
    inventoryMode={"组合","dropdown",{"组合","分类","独立"},nil,"物品窗口",11,"背包布局（Bagshui 启用时由其接管）"},
    mergeBank={true,"checkbox",nil,nil,"物品窗口",12,"在银行显示合并窗口"},
    markNew={true,"checkbox",nil,nil,"物品窗口",13,"标记数量增加的物品"},
    rememberStock={true,"checkbox",nil,nil,"物品窗口",14,"保存各角色的背包与银行快照","取消勾选会清除当前角色已记录的背包与银行物品。"},
    poisonClick={false,"checkbox",nil,nil,"物品窗口",16,"盗贼快捷上毒","组合或分类背包中，Shift＋左键给主手上毒，Shift＋右键给副手上毒。毒药不再用这两个组合键拆分。"},
    inventoryScale={1,"slider",{0.6,1.3,0.05},nil,"物品窗口",15,"物品窗口缩放"},
})
function I:External()
    return Bagshui or (IsAddOnLoaded and IsAddOnLoaded("Bagshui"))
end
function I:Option(key)
    return DFUI:GetTempDB("Bags",key)
end
-- Legacy enhancement hooks only target Blizzard frames. Our own views still
-- use the player's Items preferences when a legacy hook owns the stock frame.
function I:Enhance(key)
    if not DFUI:GetTempDB("Items","enabled") then return false end
    local enabled=DFUI:GetTempDB("Items",key)
    if enabled or (key~="bagSearch" and key~="qualityBorders") then return enabled end
    -- BeforeSync seeds *absent* legacy switches with false until the player
    -- migrates. Only the new inventory views use their defaults in this case.
    local state=DFUI.Tweaks.state
    if state and state.pending and not state.fresh and state.before and state.edits
        and not state.edits["Items."..key] then
        local old=state.before.Items
        if not old or (type(old)=="table" and old[key]==nil) then
            return DFUI.defaults.Items[key][1]
        end
    end
    return enabled
end
function I:Active()
    return self.ready and self:Option("enabled") and not self:External()
end
function I:Combined()
    return self:Active() and self:Option("inventoryMode")~="独立"
end
function I:Message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffcc55DFUI  |r"..text)
end
function I:ItemId(link)
    local _,_,id=string.find(link or "","item:(%d+)")
    return id
end
local function savedOwner(self)
    return self.owner or self:SavedOwner(self:CharacterKey())
end
function I:BagProtected(bag)
    local owner=savedOwner(self)
    return owner==false or owner and owner.saleExcluded and owner.saleExcluded[bag]
end
function I:Protected(link,bag)
    -- Assist can sell even when the Bags module never ran or Bagshui owns the UI.
    -- Read existing character data without initializing the window or writing a profile.
    local owner=savedOwner(self)
    if owner==false or bag and owner and owner.saleExcluded and owner.saleExcluded[bag] then return true end
    local p=owner and owner.protected
    if not p then return end
    local id=self:ItemId(link)
    return id and (p[id] or p[tonumber(id)])
end
function I:CanSellJunk(link,bag)
    if not link or self:Protected(link,bag) then return false end
    local _,_,item=string.find(link,"(item:[^|]+)")
    local hints=self:ItemHints(item)
    if hints and hints.unsellable then return false end
    local value=self:VendorValue(self:ItemId(link))
    return (value or 0)>0,value==nil
end
function I:ToggleProtection(link)
    local id=self:ItemId(link)
    if not id then return end
    local p=self.owner.protected
    local number=tonumber(id)
    p[id]=not (p[id] or p[number]) or nil
    p[number]=nil
    self:Message((p[id] and "已保护 " or "已解除保护 ")..link)
    if self.RefreshSeller then self:RefreshSeller() end
    self.dirty=true
end

local function category(kind,quality,equip)
    if kind=="任务" or kind=="任务物品" or kind=="Quest" then return 1 end
    if quality==0 then return 6 end
    if (equip and equip~="") or kind=="Armor" or kind=="Weapon" or kind=="护甲" or kind=="武器" then return 2 end
    if kind=="消耗品" or kind=="Consumable" then return 3 end
    if kind=="商品" or kind=="材料" or kind=="Trade Goods" or kind=="Reagent" or kind=="施法材料" then return 4 end
    return 5
end
function I:Read(bag,slot,prior)
    local icon,count,locked,q,readable=GetContainerItemInfo(bag,slot)
    local link=GetContainerItemLink(bag,slot)
    -- Only the display scan supplies a previous record. Always verify the live
    -- slot and the full link (including random properties), never just the ID.
    if prior and prior.bag==bag and prior.slot==slot and not prior.unresolved
        and prior.link==link and prior.icon==icon and prior.locked==locked
        and prior.rawCount==count and prior.rawQuality==q and prior.readable==readable then
        return prior
    end
    local s={bag=bag,slot=slot,icon=icon,count=0,group=7,locked=locked,rawCount=count,rawQuality=q}
    if not icon and not link then return s end
    s.icon=icon or "Interface\\Icons\\INV_Misc_QuestionMark"
    local _,_,item=string.find(link or "","(item:[^|]+)")
    local _,_,label=string.find(link or "","%[(.-)%]")
    local name,_,quality,level,kind,sub,limit,equip
    if item then name,_,quality,level,kind,sub,limit,equip=GetItemInfo(item) end
    s.link,s.id,s.item=link,self:ItemId(link),item
    s.readable=readable
    s.incomplete=not (icon and item and count and count~=0)
    s.unresolved=s.incomplete or not (name and limit and kind)
    -- SuperWoW reports charges as negative counts. A charged item occupies one slot.
    if count and count<0 then s.charges=math.abs(count) count=1 limit=1 end
    s.count,s.quality,s.limit=count or 1,quality or q,limit or 1
    s.name,s.kind,s.sub,s.equip=name or label or "?",kind,sub,equip
    s.group=category(kind,s.quality,equip)
    return s
end
-- Always verify every live physical slot, including locks and random
-- properties. Allocate a replacement and recount only on the first change.
local function appendSlot(list,s)
    table.insert(list,s)
    if s.incomplete then list.complete=false end
    if not s.icon then list.free=list.free+1
    elseif s.id then list.counts[s.id]=(list.counts[s.id] or 0)+s.count
    else list.complete=false end
end
local function newScan(previous,prefix)
    local list={free=0,counts={},sizes={},complete=true}
    if previous then
        for bag,size in pairs(previous.sizes) do list.sizes[bag]=size end
        for i=1,prefix do appendSlot(list,previous[i]) end
    end
    return list
end
function I:Scan(ids,previous)
    local list,pos=nil,0
    if not previous or not previous.complete or previous.pendingInfo then list=newScan() end
    for _,bag in ipairs(ids) do
        local n=GetContainerNumSlots(bag) or 0
        -- A bank bag may become available before the main bank. Zero primary
        -- slots means data is pending, even if some extra bags already have items.
        local partial=(bag==0 and n==0) or (bag==-1 and n<(NUM_BANKGENERIC_SLOTS or 1))
        if not list and (partial or n~=previous.sizes[bag]) then list=newScan(previous,pos) end
        if list then
            if partial then list.complete=false end
            list.sizes[bag]=n
        end
        for slot=1,n do
            local prior=previous and previous[pos+1]
            local s=self:Read(bag,slot,prior)
            if not list and s~=prior then list=newScan(previous,pos) end
            if list then appendSlot(list,s) end
            pos=pos+1
        end
    end
    return list or previous
end
function I:Matches(s,query)
    if not query or query=="" then return true end
    local str=(s.name or "").." "..(s.kind or "").." "..(s.sub or "").." "..(s.id or "").." "..(self.groups[s.group] or "")
    return string.find(string.lower(str),string.lower(query),1,true)
end
function I.Less(a,b)
    if a.group~=b.group then return a.group<b.group end
    if a.quality~=b.quality then return (a.quality or -1)>(b.quality or -1) end
    if a.name~=b.name then return (a.name or "")<(b.name or "") end
    if a.item~=b.item then return (a.item or "")<(b.item or "") end
    return a.count>b.count
end
-- Scan already orders the main bank and each equipped bag by physical slot.
local step,gap=42,5
I.bankColumns=12
I.bankGridWidth=I.bankColumns*step-gap
function I:Layout(list,grouped,columns)
    columns=columns or 10
    local layout,headers={},{}
    for i,s in ipairs(list) do layout[i]=s end
    if grouped then
        table.sort(layout,function(a,b)
            if I.Less(a,b) then return true end
            if I.Less(b,a) then return false end
            if a.bag~=b.bag then return a.bag<b.bag end
            return a.slot<b.slot
        end)
    end
    local y,col,last=0,0,nil
    -- 从左上开始，末行不足时留白，不创建额外按钮或移动实际物品。
    for i,s in ipairs(layout) do
        if grouped and last~=s.group then
            if col>0 then col=0 y=y+step end
            table.insert(headers,{text=self.groups[s.group],y=y})
            y=y+19
            last=s.group
        end
        layout[i]={data=s,x=col*step,y=y}
        col=col+1
        if col==columns then y=y+step col=0 end
    end
    return layout,headers,math.max(0,y+(col>0 and step or 0)-gap)
end
