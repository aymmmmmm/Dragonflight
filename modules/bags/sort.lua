local I=DFUI.Inventory
local function interactionBlocked(allowShift,allowAlt)
    return CursorHasSpell() or (CursorHasMoney and CursorHasMoney())
        or SpellIsTargeting() or (not allowShift and IsShiftKeyDown()) or (not allowAlt and IsAltKeyDown()) or IsControlKeyDown()
        or (StackSplitFrame and StackSplitFrame:IsShown())
        or (MerchantFrame and MerchantFrame:IsVisible())
        or (TradeFrame and TradeFrame:IsVisible())
        or (MailFrame and MailFrame:IsVisible())
        or (AuctionFrame and AuctionFrame:IsVisible())
end
function I:MovementBlocked(allowShift,ownPickup,allowAlt)
    return (not ownPickup and CursorHasItem()) or interactionBlocked(allowShift,allowAlt)
end

-- In 1.12 class 3 is Container. Only its first localized subclass is unrestricted.
function I:BagFamily(bag)
    if bag==0 then return 0,"backpack" end
    if bag==-1 then return 0,"bank" end
    local inv=bag>=5 and BankButtonIDToInvSlotID and BankButtonIDToInvSlotID(bag,1) or ContainerIDToInventoryID(bag)
    if not inv then return end
    local link=GetInventoryItemLink("player",inv)
    if IsInventoryItemLocked(inv) then return nil end
    local _,_,item=string.find(link or "","(item:[^|]+)")
    if item and GetAuctionItemSubClasses then
        local _,_,_,_,_,sub=GetItemInfo(item)
        if sub and sub==GetAuctionItemSubClasses(3) then return 0,link end
    end
    return bag,link or ""
end
local function zones(list,bank,signatureOnly)
    local pools,signature={},{}
    for _,bag in ipairs(bank and I.bank or I.bags) do
        if (bank or not I.owner.excluded[bag]) and list.sizes[bag]>0 then
            local pool,link=I:BagFamily(bag)
            if not pool then return end
            table.insert(signature,bag..":"..pool..":"..list.sizes[bag]..":"..link)
            pools[bag]=pool
        end
    end
    if signatureOnly then return pools,table.concat(signature,";") end
    local result={}
    for i,s in ipairs(list) do
        local pool=pools[s.bag]
        if pool then
            if s.locked or s.unresolved then return end
            result[pool]=result[pool] or {}
            table.insert(result[pool],i)
        end
    end
    return result,table.concat(signature,";")
end

-- Merge partial stacks first. A full stack is already useful as-is. Splitting
-- it to top up another stack before sorting often just moves the remainder twice.
local function plan(list,pools,stackOnly,bank)
    if not stackOnly and not bank then pools[0]=I:RouteOrder(list,pools[0]) end
    local last=bank and 10 or 4
    local moves,used={},{}
    local function add(from,to,n)
        used[from],used[to]=true,true
        table.insert(moves,{from=from,to=to,n=n})
    end
    for k=0,last do
        local pool=pools[k] or {}
        local partial={}
        for _,idx in ipairs(pool) do
            local s=list[idx]
            if s.item and s.count<s.limit then
                local group=partial[s.item] or {}
                partial[s.item]=group
                table.insert(group,idx)
            end
        end
        for _,to in ipairs(pool) do
            local dst=list[to]
            if dst.item and dst.count<dst.limit and not used[to] then
                local group,from=partial[dst.item]
                for j=table.getn(group),1,-1 do
                    local idx=group[j]
                    if idx==to then break end
                    if not used[idx] then
                        from=from or idx
                        if list[idx].count+dst.count==dst.limit then from=idx break end
                    end
                end
                if from then add(from,to,math.min(list[from].count,dst.limit-dst.count)) end
            end
        end
    end
    if stackOnly or moves[1] then return moves end
    local function fits(s,t) return s.item==t.item and s.count==t.count end
    for k=0,last do
        local pool=pools[k] or {}
        local target={}
        for pos,idx in ipairs(pool) do target[pos]=list[idx] end
        table.sort(target,I.Less)
        -- Reserve reciprocal swaps before a one-way placement can consume
        -- their source. This matters for repeated items and empty slots.
        for pass=1,2 do
            for pos,to in ipairs(pool) do
                local want,dst=target[pos],list[to]
                if want.item and not used[to] and not fits(dst,want) then
                    for j,idx in ipairs(pool) do
                        local src=list[idx]
                        if not used[idx] and fits(src,want) and not fits(src,target[j])
                            and (pass==2 or fits(dst,target[j])) then
                            if dst.item~=want.item then
                                add(idx,to)
                            elseif want.count>dst.count and fits(dst,target[j]) then
                                -- Same-item pickup merges. Split only when the
                                -- full and partial stacks are in each other's cells.
                                add(idx,to,want.count-dst.count)
                            end
                            if used[to] then break end
                        end
                    end
                end
            end
        end
    end
    return moves
end

-- Recheck all addresses before each pickup, without rebuilding item metadata
-- on every frame. Only locks belonging to our own outstanding pairs may overlap.
local maxPending=6
local function verify(job)
    for bag,size in pairs(job.list.sizes) do
        if (GetContainerNumSlots(bag) or 0)~=size then return false end
    end
    local waiting=false
    for _,op in ipairs(job.pending) do op.busy=nil op.locked=nil end
    for idx,s in ipairs(job.list) do
        local icon,count,locked=GetContainerItemInfo(s.bag,s.slot)
        local op=job.reserved[idx]
        if locked then
            if not op then return nil end
            op.locked=true op.busy=true
        elseif GetContainerItemLink(s.bag,s.slot)~=s.link or
            (icon and (not s.link or not count or (count<0 and 1 or count)~=s.count)) or
            (not icon and s.link) then
            if not op then return false end
            op.busy=true
        end
    end
    for i=table.getn(job.pending),1,-1 do
        local op=job.pending[i]
        if not op.busy then
            job.reserved[op.from],job.reserved[op.to]=nil,nil
            table.remove(job.pending,i)
            job.moves=job.moves+1
        elseif not op.locked then waiting=true end
    end
    if waiting then return nil end
    return true
end

function I:Stop(reason)
    self.incoming=nil
    if not self.job then return end
    self.job=nil
    self.stockDirty=true
    self.dirty=true
    if reason then self:Message(reason) end
end
local function bankReady()
    return I:BankActive() and not I.managing and not I.dragging
        and not (UnitAffectingCombat and UnitAffectingCombat("player"))
        and not (StackSplitFrame and StackSplitFrame:IsShown())
end
function I:StartSort(stackOnly,route,queue,bank)
    if self.job then self:Stop("已停止整理") return end
    if bank and (route or queue or not bankReady()) then
        self:Message("请在非战斗状态打开银行，结束拖动或拆分后再整理")
        return
    end
    self.incoming=nil
    if route=="auto" and (not queue or not self.owner.autoRoute) then return end
    if self.equipping or not self:Combined() or (not bank and not queue and (not self:Shown() or not self.pack:IsVisible()))
        or self:MovementBlocked() or (route and self:RoutingBlocked()) then
        self:Message("请关闭交易等窗口，松开组合键并清空鼠标后重试")
        return
    end
    local list=self:Scan(bank and self.bank or self.bags)
    local pools,sig=zones(list,bank)
    if not list.complete or not pools then self:Message("部分物品已锁定或信息不全，请稍后再整理") return end
    self.job={signature=sig,list=list,stackOnly=stackOnly,delay=0,elapsed=0,last=0,route=route,queue=queue,
        bank=bank,moves=0,batch={},index=1,pending={},reserved={}}
    self.dirty=true
end
function I:Step(dt)
    local job=self.job
    if not job then return end
    if not self:Combined() or (job.bank and not bankReady())
        or (not job.bank and not job.queue and not self.pack:IsVisible()) or self:MovementBlocked()
        or (job.route and self:RoutingBlocked()) or (job.queue and not self.owner.autoRoute) then
        self:Stop("整理已中止")
        return
    end
    job.elapsed=job.elapsed+dt
    local first=job.pending[1]
    if job.elapsed-(first and first.sent or job.last)>3 then self:Stop("整理等待超时，已停止") return end
    local count=table.getn(job.pending)
    -- Even with per-slot locking issue at most one pickup/drop per frame.
    -- Clients that lock the entire inventory naturally serialize here.
    if count>0 and (count>=maxPending or not job.batch[job.index]) and not job.wake then
        job.delay=job.delay+dt
        if job.delay<.016 then return end
    end
    job.wake=nil
    job.delay=0
    local ok=verify(job)
    if ok==false then self:Stop("背包已变化，整理已停止") return end
    if not ok then
        if not first then self:Stop("物品锁定，整理已停止") end
        return
    end
    count=table.getn(job.pending)
    if count>=maxPending or (count>0 and (job.route or job.finished)) then return end
    local list=job.list
    if job.route and job.index>1 then
        list=self:Scan(job.bank and self.bank or self.bags)
    end
    local pools,sig=zones(list,job.bank,job.batch[job.index]~=nil)
    if not pools or not list.complete then return end
    if sig~=job.signature then self:Stop("背包已变化，整理已停止") return end
    if not job.batch[job.index] then
        job.list,job.index=list,1
        if job.route then
            local from,to,n,request,full=self:RouteMove(list,pools[0],job.queue)
            if not from then
                if job.queue then self:Stop()
                else self:Stop(full and "目标包已满，未收纳的物品保留原位" or "按类型收纳完成") end
                return
            end
            job.batch={{from=from,to=to,n=n,request=request}}
        else
            job.batch=plan(list,pools,job.stackOnly,job.bank)
            if not job.batch[1] then
                if count>0 then job.finished=true return end
                self:Stop(job.bank and "银行整理完成" or (job.stackOnly and "合堆完成" or "整理完成"))
                return
            end
        end
    end
    -- A new round can start before the last pair from the previous one
    -- unlocks. Only reorder independent operations within the current round.
    local index,batch=job.index,job.batch
    if count>0 then
        local ready
        for i=index,table.getn(batch) do
            local nextOp=batch[i]
            if not job.reserved[nextOp.from] and not job.reserved[nextOp.to] then ready=i break end
        end
        if not ready then return end
        batch[index],batch[ready]=batch[ready],batch[index]
    end
    local op=batch[index]
    local from,to,n,request=op.from,op.to,op.n,op.request
    local a,b=list[from],list[to]
    job.index=job.index+1
    job.reserved[from],job.reserved[to]=op,op
    job.last,op.sent=job.elapsed,job.elapsed
    table.insert(job.pending,op)
    local split=n and n<a.count
    local srcBag,srcSlot,dstBag,dstSlot=a.bag,a.slot,b.bag,b.slot
    -- Maintain the projected item metadata on this private scan. The UI and
    -- stock history never read it. verify() checks the real slots every step.
    if n then
        if request then
            request.amount=request.amount-n
            request.count=request.count-n
        end
        b.item,b.link=a.item,a.link
        a.count,b.count=a.count-n,b.count+n
        if a.count==0 then list[from]={bag=srcBag,slot=srcSlot,count=0,group=7} end
    else
        list[from],list[to]=b,a
        a.bag,a.slot,b.bag,b.slot=dstBag,dstSlot,srcBag,srcSlot
    end
    if split then SplitContainerItem(srcBag,srcSlot,n)
    else PickupContainerItem(srcBag,srcSlot) end
    if not CursorHasItem() then self:Stop("无法拾取物品，整理已停止") return end
    -- Pickup can synchronously open a conflicting window or close the bank.
    if self.job==job then
        if interactionBlocked() or (job.bank and not bankReady())
            or (not job.bank and not job.queue and not self.pack:IsVisible()) then
            self:Stop("整理已中止")
        else
            PickupContainerItem(dstBag,dstSlot)
        end
    end
    -- Only clear a cursor we just acquired, never a pre-existing user cursor.
    if CursorHasItem() then ClearCursor() end
end
