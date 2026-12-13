local I=DFUI.Inventory

function I:RouteTarget(bag)
    if not bag or bag<0 or bag>4 or self.owner.excluded[bag] or (GetContainerNumSlots(bag) or 0)==0 then
        return false
    end
    return self:BagFamily(bag)==0
end

-- Convert the type preferences to a virtual slot order for the existing sort.
-- Reserve the destination cells first, then use unreserved cells for overflow.
-- Never place a physical address into the pool twice.
function I:RouteOrder(list,pool)
    local rules=self.owner.routes
    if not pool or not next(rules) then return pool end
    local sizes,reserved,used={},{},{}
    for _,idx in ipairs(pool) do
        local g=list[idx].group
        sizes[g]=(sizes[g] or 0)+1
    end
    for g=1,6 do
        if rules[g] and sizes[g] then
            local cells={}
            for _,idx in ipairs(pool) do
                if list[idx].bag==rules[g] and not used[idx] then
                    table.insert(cells,idx)
                    used[idx]=true
                    if table.getn(cells)==sizes[g] then break end
                end
            end
            reserved[g]=cells
        end
    end
    local order,j={},1
    for g=1,7 do
        for n=1,sizes[g] or 0 do
            local idx=reserved[g] and reserved[g][n]
            if not idx then
                while used[pool[j]] do j=j+1 end
                idx=pool[j]
                j=j+1
            end
            table.insert(order,idx)
        end
    end
    return order
end

-- Light routing never displaces an unrelated stack. If a source stack grew,
-- split only the acquired units. Manual routing processes the entire stack.
function I:RouteMove(list,pool,queue)
    local full=false
    for _,from in ipairs(pool or {}) do
        local s=list[from]
        local target=self.owner.routes[s.group]
        local request=queue and queue[s.bag..":"..s.slot]
        if s.item and target and target~=s.bag and (not queue or
            (request and request.item==s.item and request.count==s.count and request.amount>0)) then
            local amount=request and request.amount or s.count
            local empty,available
            for _,to in ipairs(pool) do
                local dst=list[to]
                if dst.bag==target then
                    available=true
                    if not dst.item then empty=empty or to
                    elseif s.item==dst.item and dst.count<dst.limit then
                        return from,to,math.min(amount,dst.limit-dst.count),request
                    end
                end
            end
            if empty then return from,empty,amount,request end
            if available then full=true end
        end
    end
    return nil,nil,nil,nil,full
end

function I:RoutingBlocked(collecting)
    return self.atBank or self.equipping or self.dragging or self:MovementBlocked(collecting)
        or (not collecting and LootFrame and LootFrame:IsVisible())
        or (UnitAffectingCombat and UnitAffectingCombat("player"))
        or (StackSplitFrame and StackSplitFrame:IsShown())
        or (BankFrame and BankFrame:IsVisible())
end

local function bagSignature()
    local bags={}
    for id=1,4 do
        bags[id]=(GetInventoryItemLink("player",ContainerIDToInventoryID(id)) or "-")..
            ":"..(GetContainerNumSlots(id) or 0)
    end
    return table.concat(bags,";")
end

function I:QueueIncoming(s,key,n)
    if self.bankChanges or not self.owner.autoRoute or not self:Combined() or self:RoutingBlocked(true) then return end
    local target=self.owner.routes[s.group]
    if self.owner.excluded[s.bag] or self:BagFamily(s.bag)~=0 then return end
    if not s.unresolved and (not target or target==s.bag or not self:RouteTarget(target)) then return end
    if not self.incoming then
        self.incoming={}
        self.routeBags=bagSignature()
    end
    local last=self.incoming[key]
    if last and last.item==s.item and last.count+n==s.count then n=n+last.amount end
    self.incoming[key]={item=s.item,count=s.count,amount=n}
    self.routeDelay=.45
end

function I:DispatchIncoming(dt)
    if not self.owner.autoRoute or not self:Combined() or self.job or self:RoutingBlocked(true) then
        self.incoming=nil
        return
    end
    if IsShiftKeyDown() or (LootFrame and LootFrame:IsVisible()) or self.dirty or self.stockDirty then return end
    if self.pendingData then return end
    if self.packList.pendingInfo then self.incoming=nil return end
    self.routeDelay=self.routeDelay-dt
    if self.routeDelay>0 then return end
    local queue=self.incoming
    self.incoming=nil
    if self.routeBags==bagSignature() then self:StartSort(false,"auto",queue) end
end
