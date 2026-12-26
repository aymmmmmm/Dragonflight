local I=DFUI.Inventory
function I:CharacterKey()
    return GetRealmName().." / "..UnitName("player")
end
function I:InitCache()
    DFUI_InventoryDB=DFUI_InventoryDB or {}
    self.repo=DFUI_InventoryDB
    self.key=self:CharacterKey()
    self.owner=self.repo[self.key] or {}
    self.repo[self.key]=self.owner
    self.owner.protected=self.owner.protected or {}
    self.owner.excluded=self.owner.excluded or {}
    self.owner.saleExcluded=self.owner.saleExcluded or {}
    self.owner.routes=self.owner.routes or {}
    self.previous=nil
    self.previousSlots=nil
    self.fresh={}
end

-- Net gains drive automation. A split, a sort or a bag swap never creates a
-- gain. Keep the pulse attached to the changed stack, not every copy of its ID.
local function rememberStacks(self,list)
    local slots,marks,gains,spare={},{},{},{}
    local moved,arrivals,increases,totals={},{},{},{}
    -- Bag contents can arrive after the backpack on login. Rebase a capacity
    -- change instead of treating the contents of an entire bag as new loot.
    if self.previousSizes then
        for _,bag in ipairs(self.bags) do
            if list.sizes[bag]~=self.previousSizes[bag] then
                self.previous,self.previousSlots,self.incoming=nil,nil,nil
                break
            end
        end
    end
    self.previousSizes=list.sizes
    if self.previous then
        for id,n in pairs(list.counts) do gains[id]=n-(self.previous[id] or 0) end
    end
    local function remember(s,key,mark)
        marks[s.id]=marks[s.id] or {}
        marks[s.id][key]=mark
    end
    for _,s in ipairs(list) do
        local key=s.bag..":"..s.slot
        slots[key]=s
        local old=self.previousSlots and self.previousSlots[key]
        if old and old.item and old.item~=s.item then
            local token=old.item.."/"..old.count
            moved[token]=(moved[token] or 0)+1
        end
        if s.item and (gains[s.id] or 0)>0 then
            local whole=not old or old.item~=s.item
            local n=s.count-(whole and 0 or old.count)
            if n>0 then
                increases[key]=n
                totals[s.id]=(totals[s.id] or 0)+n
                if whole then
                    local token=s.item.."/"..s.count
                    arrivals[token]=(arrivals[token] or 0)+1
                end
            end
        end
        local mark=old and self.fresh[old.id] and self.fresh[old.id][key]
        if mark then
            if mark.item==s.item then remember(s,key,mark) end
            if mark.item~=s.item or s.count<old.count then
                spare[mark.item]=spare[mark.item] or {}
                table.insert(spare[mark.item],{key=key,mark=mark})
            end
        end
    end
    -- A whole stack can move ahead of the actual loot in scan order.
    -- Cancel only unambiguous matches. If unexplained increases remain,
    -- there is no safe way to choose which stack to split.
    for key,n in pairs(increases) do
        local s=slots[key]
        local token=s.item.."/"..n
        if n==s.count and moved[token] and moved[token]==arrivals[token] then
            totals[s.id]=totals[s.id]-n
            increases[key]=nil
        end
    end
    for _,s in ipairs(list) do
        if s.id and s.item then
            local key=s.bag..":"..s.slot
            local old=self.previousSlots and self.previousSlots[key]
            local increase=s.count-(old and old.item==s.item and old.count or 0)
            if increase>0 then
                if increases[key] and totals[s.id]==gains[s.id] then
                    remember(s,key,{item=s.item})
                    self:QueueIncoming(s,key,increase)
                elseif spare[s.item] and next(spare[s.item]) then
                    local transfer=table.remove(spare[s.item])
                    remember(s,key,transfer.mark)
                    marks[s.id][transfer.key]=nil
                end
            end
        end
    end
    self.previous,self.previousSlots,self.fresh=list.counts,slots,marks
end

-- Only commit complete, unlocked snapshots. A bank close can yield zero or stale slots.
function I:Record(list,area)
    if self.job or (area=="bank" and not self.atBank) then return end
    if CursorHasItem() then self.cursorPending=true return end
    if not list.complete or table.getn(list)==0 then self.pendingData=true return end
    for _,s in ipairs(list) do
        if s.locked then self.pendingData=true return end
        if s.unresolved then list.pendingInfo=true end
    end
    if area=="bags" then
        if self.previous~=list.counts or not self.previousSlots then rememberStacks(self,list) end
        self.bankChanges=nil
    end
    -- Amounts are reliable before GetItemInfo is ready. Retry the metadata
    -- without replacing a good offline snapshot or counting the gain twice.
    if list.pendingInfo then self.pendingData=true return end
    self:SaveStock(self.owner,list,area)
end

function I:SaveStock(owner,list,area)
    if not self:Option("rememberStock") then return end
    -- Keep published snapshots intact on changes. A repeated event can
    -- refresh the timestamp without copying every item back into SavedVariables.
    local snap=owner[area]
    local stamp=date("%Y-%m-%d %H:%M")
    local old=type(snap)=="table" and snap.slots
    -- On recovery from a partial bank read publish a fresh snapshot even
    -- if its contents happen to match the last known complete visit.
    if type(old)=="table" and (area~="bank" or self.bankList==list) then
        local n=0
        for _,s in ipairs(list) do
            if s.link then
                n=n+1
                local p=old[n]
                if type(p)~="table" or p.link~=s.link or p.icon~=s.icon or p.count~=s.count
                    or p.id~=s.id or p.name~=s.name or p.kind~=s.kind or p.sub~=s.sub
                    or p.quality~=s.quality or p.group~=s.group or p.bag~=s.bag or p.slot~=s.slot then
                    n=-1
                    break
                end
            end
        end
        if n==table.getn(old) then snap.stamp=stamp return end
    end
    local slots={}
    for _,s in ipairs(list) do
        if s.link then
            table.insert(slots,{link=s.link,icon=s.icon,count=s.count,id=s.id,name=s.name,
                kind=s.kind,sub=s.sub,quality=s.quality,group=s.group,bag=s.bag,slot=s.slot})
        end
    end
    owner[area]={stamp=stamp,slots=slots}
end

function I:HistoryKeys()
    local keys={}
    for key,v in pairs(self.repo) do
        if v.bags or v.bank or key==self.key then table.insert(keys,key) end
    end
    table.sort(keys)
    return keys
end
function I:HistoryPage(key,area,query,page)
    local snap=self.repo[key] and self.repo[key][area]
    local items,total={},0
    if snap and snap.slots then
        total=table.getn(snap.slots)
        for _,s in ipairs(snap.slots) do
            if self:Matches(s,query) then table.insert(items,s) end
        end
    end
    local matched=table.getn(items)
    local pages=math.max(1,math.ceil(matched/60))
    page=math.min(pages,math.max(1,page))
    local results={}
    for i=(page-1)*60+1,math.min(page*60,matched) do
        table.insert(results,items[i])
    end
    return results,page,pages,snap and snap.stamp,snap~=nil,total,matched
end
