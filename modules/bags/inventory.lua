-- Physical slots are immutable addresses. Layout, history and moves never share buttons.
local I = {bags={0,1,2,3,4}, bank={-1,5,6,7,8,9,10}, fresh={}, groups={
    "任务","装备","消耗品","材料","其他","垃圾","空格"
}}
DFUI.Inventory = I
DFUI:NewDefaults("Bags", {
    inventoryMode={"组合","dropdown",{"组合","分类","独立"},nil,"物品窗口",11,"背包布局（Bagshui 启用时由其接管）"},
    mergeBank={true,"checkbox",nil,nil,"物品窗口",12,"在银行显示合并窗口"},
    markNew={true,"checkbox",nil,nil,"物品窗口",13,"标记数量增加的物品"},
    rememberStock={true,"checkbox",nil,nil,"物品窗口",14,"保存各角色的背包与银行快照"},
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
    return self.owner or (DFUI_InventoryDB and DFUI_InventoryDB[self:CharacterKey()])
end
function I:BagProtected(bag)
    local owner=savedOwner(self)
    return owner and owner.saleExcluded and owner.saleExcluded[bag]
end
function I:Protected(link,bag)
    if bag and self:BagProtected(bag) then return true end
    local id=self:ItemId(link)
    if not id then return false end
    -- Assist can sell even when the Bags module never ran or Bagshui owns the UI.
    -- Read existing character data without initializing the window or writing a profile.
    local owner=savedOwner(self)
    return owner and owner.protected and owner.protected[id]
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
    p[id]=not p[id] or nil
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
function I:Read(bag,slot)
    local icon,count,locked,q,readable=GetContainerItemInfo(bag,slot)
    local s={bag=bag,slot=slot,icon=icon,count=0,group=7,locked=locked}
    local link=GetContainerItemLink(bag,slot)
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
function I:Scan(ids)
    local list={free=0,counts={},sizes={},complete=true}
    for _,bag in ipairs(ids) do
        local n=GetContainerNumSlots(bag) or 0
        -- A bank bag may become available before the main bank. Zero primary
        -- slots means data is pending, even if some extra bags already have items.
        if (bag==0 and n==0) or (bag==-1 and n<(NUM_BANKGENERIC_SLOTS or 1)) then
            list.complete=false
        end
        list.sizes[bag]=n
        for slot=1,n do
            local s=self:Read(bag,slot)
            table.insert(list,s)
            if s.incomplete then list.complete=false end
            if not s.icon then list.free=list.free+1
            elseif s.id then list.counts[s.id]=(list.counts[s.id] or 0)+s.count
            else list.complete=false end
        end
    end
    return list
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
function I:Layout(list,grouped)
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
    -- 从左上开始，末行不足十格时留白，不创建额外按钮或移动实际物品。
    for i,s in ipairs(layout) do
        if grouped and last~=s.group then
            if col>0 then col=0 y=y+42 end
            table.insert(headers,{text=self.groups[s.group],y=y})
            y=y+19
            last=s.group
        end
        layout[i]={data=s,x=col*42,y=y}
        col=col+1
        if col==10 then y=y+42 col=0 end
    end
    return layout,headers,math.max(0,y+(col>0 and 42 or 0)-5)
end

-- 12-column bank grid: primary 12x2 slots first, then equipped
-- bank bags grouped by bag ID and scrollable by whole rows.
I.bankColumns=12
I.bankGridWidth=(I.bankColumns-1)*49+37
function I:BankLayout(list,query,scrollRow)
    local columns=self.bankColumns
    local entries,bagEntry,byBag,hits={},{},{},0
    local sizes=list.sizes or {}
    for _,s in ipairs(list) do
        byBag[s.bag]=byBag[s.bag] or {}
        table.insert(byBag[s.bag],s)
    end
    local hasExtra,firstHit=false,nil
    for _,bag in ipairs(self.bank) do
        local cells=byBag[bag]
        if cells and table.getn(cells)>0 then
            if bag>=5 then
                hasExtra=true
                local name=GetBagName and GetBagName(bag)
                local title="银行包 "..(bag-4)..(name and name~="" and ("  ·  "..name) or "")
                table.insert(entries,{kind="header",bag=bag,h=18,gap=4,text=title})
                bagEntry[bag]=table.getn(entries)
            else
                bagEntry[bag]=1
            end
            local row
            for i,s in ipairs(cells) do
                if math.mod(i-1,columns)==0 then
                    row={kind="slots",bag=bag,h=37,gap=7,cells={}}
                    table.insert(entries,row)
                end
                if query and query~="" and s.icon and self:Matches(s,query) then
                    hits=hits+1
                    firstHit=firstHit or table.getn(entries)
                end
                table.insert(row.cells,s)
            end
        end
    end
    local totalRows=table.getn(entries)
    for i=1,totalRows do
        local cur,nxt=entries[i],entries[i+1]
        if cur.kind=="slots" and nxt and nxt.kind=="slots" and nxt.bag==cur.bag then
            cur.rivets=math.max(0,math.min(table.getn(cur.cells),table.getn(nxt.cells))-1)
        else
            cur.rivets=0
        end
    end
    local baseRows=math.max(1,math.ceil((sizes[-1] or 24)/columns))
    local viewportH=hasExtra and 264 or (baseRows*44-7)
    local maxScrollRow=1
    if hasExtra and totalRows>1 then
        local acc=0
        maxScrollRow=totalRows
        for i=totalRows,1,-1 do
            local e=entries[i]
            local add=e.h+(acc>0 and e.gap or 0)
            if acc+add>viewportH and acc>0 then break end
            acc=acc+add
            maxScrollRow=i
        end
    end
    if not scrollRow and firstHit then scrollRow=firstHit end
    scrollRow=math.max(1,math.min(maxScrollRow,scrollRow or 1))
    local view={
        positions={},headers={},rivets={},hits=hits,height=viewportH,
        hasExtra=hasExtra,scrollRow=scrollRow,maxScrollRow=maxScrollRow,
        totalRows=math.max(1,totalRows),visibleRows=0,bagEntry=bagEntry,
    }
    local y=0
    for i=scrollRow,totalRows do
        local e=entries[i]
        if y>0 and y+e.h>viewportH then break end
        view.visibleRows=view.visibleRows+1
        if e.kind=="header" then
            table.insert(view.headers,{text=e.text,y=y+2})
        else
            for col,s in ipairs(e.cells) do
                table.insert(view.positions,{data=s,x=(col-1)*49,y=y})
            end
            local nxt=entries[i+1]
            if e.rivets>0 and nxt and (y+e.h+e.gap+nxt.h)<=viewportH then
                for c=1,e.rivets do
                    table.insert(view.rivets,{x=(c-1)*49+37,y=y+35})
                end
            end
        end
        y=y+e.h+e.gap
    end
    return view
end
