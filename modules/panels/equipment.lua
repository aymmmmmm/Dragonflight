-- 1.12 equipment sets. A nil slot is ignored, false means deliberately empty.
-- Ammo is consumable and GetInventoryItemLink cannot reliably identify it.
local I = DFUI.Inventory
local E = {slots={"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet",
    "Wrist","Hands","Finger0","Finger1","Trinket0","Trinket1","Back","MainHand",
    "SecondaryHand","Ranged","Tabard"}}
DFUI.Equipment = E

-- GetItemInfo (1.12) returns the non-localized equip location in field 8.
local equipSlot={
    INVTYPE_HEAD=1, INVTYPE_NECK=2, INVTYPE_SHOULDER=3, INVTYPE_BODY=4,
    INVTYPE_CHEST=5, INVTYPE_ROBE=5, INVTYPE_WAIST=6, INVTYPE_LEGS=7,
    INVTYPE_FEET=8, INVTYPE_WRIST=9, INVTYPE_HAND=10, INVTYPE_FINGER=11,
    INVTYPE_TRINKET=13, INVTYPE_CLOAK=15, INVTYPE_WEAPONMAINHAND=16,
    INVTYPE_WEAPON=16, INVTYPE_2HWEAPON=16, INVTYPE_WEAPONOFFHAND=17,
    INVTYPE_SHIELD=17, INVTYPE_HOLDABLE=17, INVTYPE_RANGED=18,
    INVTYPE_RANGEDRIGHT=18, INVTYPE_THROWN=18, INVTYPE_RELIC=18, INVTYPE_TABARD=19
}

E.equipSlot=equipSlot

function E:Choices(id)
    local choices={}
    local current=GetInventoryItemLink("player",id)
    if current then
        table.insert(choices,{name="卸下当前装备",items={[id]=false},current=current})
    end
    for _,s in ipairs(I:Scan(I.bags)) do
        local target=equipSlot[s.equip]
        if target==id or (target==11 and id==12) or (target==13 and id==14)
            or (s.equip=="INVTYPE_WEAPON" and id==17) then
            local items={[id]=s.item}
            if s.equip=="INVTYPE_2HWEAPON" then items[17]=false end
            table.insert(choices,{name=s.name,items=items,source=s,current=current})
        end
    end
    return choices
end

local function positiveID(value)
    return type(value)=="number" and value>=1 and value<2147483647 and value==math.floor(value)
end
-- Check the entire list before assigning even one legacy ID. Do not compact
-- a torn array, pick one of two duplicate macros or overwrite the saved sets.
local function validSets(db)
    if db.lastID~=nil and db.lastID~=0 and not positiveID(db.lastID) then return false end
    if db.sets==nil then return true end
    if type(db.sets)~="table" then return false end
    local count,largest,ids=0,0,{}
    for i,s in pairs(db.sets) do
        if i~="n" then
            if not positiveID(i) or type(s)~="table" or type(s.name)~="string"
                or type(s.items)~="table" or s.icon~=nil and not positiveID(s.icon) then return false end
            if s.id~=nil then
                if not positiveID(s.id) or ids[s.id] then return false end
                ids[s.id]=true
            end
            for slot,item in pairs(s.items) do
                if not positiveID(slot) or slot>19 or item~=false and
                    (type(item)~="string" or not string.find(item,"^item:%d+")) then return false end
            end
            count=count+1
            largest=math.max(largest,i)
        end
    end
    return largest==count and (db.sets.n==nil or db.sets.n==count)
end
function E:Init()
    DFUI_CharacterDB = DFUI_CharacterDB or {}
    self.db = DFUI_CharacterDB
    if type(self.db.statGroups)~="table" then self.db.statGroups=nil end
    self.invalidSets=not validSets(self.db)
    if self.invalidSets then return end
    self.db.sets = self.db.sets or {}
    -- Old DFUI saves only have name and items. A macro must survive renaming
    -- and must never target the next row after a deletion.
    self.db.lastID=self.db.lastID or 0
    for _,s in ipairs(self.db.sets) do
        self.db.lastID=math.max(self.db.lastID,s.id or 0)
    end
    for _,s in ipairs(self.db.sets) do
        if not s.id then
            self.db.lastID=self.db.lastID+1
            s.id=self.db.lastID
        end
    end
end

local function itemKey(link)
    local _,_,key = string.find(link or "", "(item:[^|]+)")
    return key
end

local function equipped(id)
    local link = GetInventoryItemLink("player",id)
    local key = itemKey(link)
    if key then return key end
    if not link and not GetInventoryItemTexture("player",id) then return false end
end

local function validate(self,name,previous)
    if self.invalidSets then return nil,"套装数据异常，已暂停修改" end
    if self.job then return nil,"正在换装" end
    name = string.gsub(string.gsub(name,"^%s+",""),"%s+$","")
    if name=="" or string.find(name,"[|%c]") then return nil,"请输入有效名称" end
    local index
    for i,s in ipairs(self.db.sets) do
        if s==previous then index=i
        elseif s.name==name then return nil,"套装名称已存在" end
    end
    if previous and not index then return nil,"套装已变更" end
    return name
end

function E:Modify(set,name,icon)
    local valid,err=validate(self,name,set)
    if not valid then return nil,err end
    set.name,set.icon=valid,icon
    return set
end

function E:Save(name,mask,previous,icon)
    local valid,err=validate(self,name,previous)
    if not valid then return nil,err end
    local items={}
    for id=1,19 do
        if mask[id] then
            local key = equipped(id)
            if key==nil or IsInventoryItemLocked(id) then return nil,"暂时无法读取装备信息，请稍后重试" end
            items[id]=key
        end
    end
    if not next(items) then return nil,"请至少选择一个部位" end
    local set=previous
    if not set then
        self.db.lastID=self.db.lastID+1
        set={id=self.db.lastID}
        table.insert(self.db.sets,set)
    end
    set.name,set.items,set.icon=valid,items,icon or set.icon
    return set
end

function E:Delete(set)
    if self.job or self.invalidSets then return end
    for i,s in ipairs(self.db.sets) do
        if s==set then table.remove(self.db.sets,i) return end
    end
end

function E:Availability()
    local bags=I:Scan(I.bags)
    local counts={}
    if bags.complete then
        for _,s in ipairs(bags) do
            if s.item then counts[s.item]=(counts[s.item] or 0)+1 end
        end
        return counts
    end
end

function E:Status(set,counts)
    local total,matched,missing=0,0,0
    local balance={}
    for id,key in pairs(set.items) do
        total=total+1
        local current=equipped(id)
        if current==key then matched=matched+1
        elseif counts then
            if key then balance[key]=(balance[key] or 0)+1 end
            if current then balance[current]=(balance[current] or 0)-1 end
        end
    end
    for key,n in pairs(balance) do missing=missing+math.max(0,n-(counts[key] or 0)) end
    return matched,total,missing
end

function E:Blocked(ownPickup,fromFlyout)
    if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") then return "战斗或死亡时无法换装" end
    if I.job then return "请先停止整理背包" end
    if I:MovementBlocked(nil,ownPickup,fromFlyout) then return "请关闭交易等窗口，松开组合键并清空鼠标" end
end

-- Rebuild the plan from live slots after each confirmed move. Reserve matches
-- first, including identical rings. Never take an item from an ignored slot.
local function plan(set,source)
    local worn, sources, empty, needed = {}, {}, {}, 0
    local function add(key,location)
        sources[key]=sources[key] or {}
        table.insert(sources[key],location)
    end
    for id=1,19 do
        if set.items[id]~=nil or (id==17 and set.items[16]) or (id==16 and set.items[17]) then
            local key=equipped(id)
            if key==nil or IsInventoryItemLocked(id) then return nil,"装备已锁定或信息不全，请稍后重试",true end
            worn[id]=key
            if set.items[id]~=nil and key~=set.items[id] then
                if key then add(key,{inventorySlot=id}) end
                if not set.items[id] then needed=needed+1
                elseif not key then needed=needed-1 end
            end
        end
    end
    if set.items[17] and set.items[16]==nil and worn[16] then
        local _,_,_,_,_,_,_,kind=GetItemInfo(worn[16])
        if not kind or kind=="INVTYPE_2HWEAPON" then return nil,"请先更换主手武器" end
    end
    local items=I:Scan(I.bags)
    if not items.complete then return nil,"暂时无法读取背包信息，请稍后重试",true end
    local general={[0]=true}
    for _,bag in ipairs(I.bags) do
        if bag>0 and items.sizes[bag]>0 then general[bag]=I:BagFamily(bag)==0 end
    end
    for _,s in ipairs(items) do
        if s.locked then return nil,"背包物品已锁定",true end
        if s.item then add(s.item,s)
        elseif general[s.bag] then table.insert(empty,s) end
    end
    local move,remove
    for id=1,19 do
        local key=set.items[id]
        if key~=nil and worn[id]~=key then
            if key then
                -- A flyout click identifies a specific bag slot, even when
                -- another copy has the same link. Recheck after clearing offhand.
                local src
                if source then
                    for _,candidate in ipairs(sources[key] or {}) do
                        if candidate.bag==source.bag and candidate.slot==source.slot then
                            src=candidate
                            break
                        end
                    end
                elseif sources[key] then src=table.remove(sources[key],1) end
                if not src then
                    local name=GetItemInfo(key)
                    return nil,"未找到 "..(name or key).."，请检查背包、附魔和忽略部位"
                end
                if id==16 and worn[17] then
                    local _,_,_,_,_,_,_,kind=GetItemInfo(key)
                    if not kind then return nil,"暂时无法读取主手装备信息，请稍后重试",true end
                    if kind=="INVTYPE_2HWEAPON" then
                        if set.items[17]~=false then return nil,"双手武器需要同时保存空副手" end
                        if not empty[1] then return nil,"需要一个普通背包空格卸下副手" end
                        move={id=17,key=false,dst=empty[1]}
                    end
                end
                if not move then move={id=id,key=key,src=src} end
            elseif not remove then
                remove={id=id,key=false,dst=empty[1]}
            end
        end
    end
    if needed>table.getn(empty) then return nil,"普通背包空间不足" end
    if not move and remove and not remove.dst then return nil,"没有可用的普通背包空格" end
    return move or remove
end

function E:Finish(message)
    self.job=nil
    I.equipping=nil
    if self.worker then self.worker:SetScript("OnUpdate",nil) end
    if message then I:Message(message) end
    if self.onChanged then self.onChanged() end
end

function E:Wear(set,fromFlyout)
    if self.job then return end
    local reason=self:Blocked(nil,fromFlyout)
    if reason then I:Message(reason) return end
    if fromFlyout and set.source then
        for id,key in pairs(set.items) do
            if key and equipped(id)==key then
                I:Message("物品链接相同，未更换装备。")
                return
            end
        end
    end
    self.job={set=set,elapsed=0,steps=0,delay=0,fromFlyout=fromFlyout}
    I.equipping=true
    self:Step(.16)
    if self.job then
        if not self.worker then
            self.worker=CreateFrame("Frame",nil,UIParent)
            self.worker:RegisterEvent("PLAYER_LEAVING_WORLD")
            self.worker:SetScript("OnEvent",function()
                if E.job then E:Finish() end
            end)
        end
        self.worker:SetScript("OnUpdate",function() E:Step(arg1) end)
        if self.onChanged then self.onChanged() end
    end
end

function E:WearID(id)
    if not self.db or self.invalidSets then return end
    for _,s in ipairs(self.db.sets) do
        if s.id==id then self:Wear(s) return end
    end
    I:Message("这个套装已删除")
end

-- 1.12 has PickupMacro but no equipment-set cursor. Only a deliberate drag
-- creates a character macro. Never overwrite or remove an existing macro.
function E:Pickup(set)
    if self.invalidSets or self.job or I:MovementBlocked() or UnitAffectingCombat("player") then return end
    local body="/script DFUI.Equipment:WearID("..set.id..")"
    local name="DFSet"..set.id
    local _,used=GetNumMacros()
    local conflict=false
    for i=19,18+used do
        local existing,_,text=GetMacroInfo(i)
        if text==body then PickupMacro(i) return end
        if existing==name then conflict=true end
    end
    if conflict or used>=18 then I:Message("角色宏已满或同名宏已存在") return end
    local id=CreateMacro(name,set.icon or 1,body,nil,true)
    if id and id>0 then PickupMacro(id)
    else I:Message("无法创建套装快捷宏") end
end

function E:Step(dt)
    local job=self.job
    if not job then return end
    job.elapsed=job.elapsed+dt
    job.delay=job.delay+dt
    if job.delay<.15 then return end
    job.delay=0
    local reason=self:Blocked(nil,job.fromFlyout)
    if reason then self:Finish("已停止换装，"..reason) return end
    local last=job.last
    if last and (IsInventoryItemLocked(last.id) or equipped(last.id)~=last.key) then
        if job.elapsed>3 then self:Finish("换装未完成，请检查装备限制和背包") end
        return
    end
    local move,err,wait=plan(job.set,job.fromFlyout and job.set.source)
    if err then
        if wait and last and job.elapsed<=3 then return end
        self:Finish("换装停止，"..err)
        return
    end
    if not move then
        self:Finish((job.steps==0 and "无需换装 · " or "换装完成 · ")..job.set.name)
        return
    end
    if job.steps>=38 then self:Finish("装备持续变化，已停止换装") return end
    local src=move.src
    if not src then PickupInventoryItem(move.id)
    elseif src.inventorySlot then PickupInventoryItem(src.inventorySlot)
    else PickupContainerItem(src.bag,src.slot) end
    if not CursorHasItem() then self:Finish("无法拾取装备，已停止换装") return end
    reason=self:Blocked(true,job.fromFlyout)
    if self.job~=job or reason then
        ClearCursor()
        if self.job==job then self:Finish("已停止换装，"..reason) end
        return
    end
    if move.dst then PickupContainerItem(move.dst.bag,move.dst.slot)
    else EquipCursorItem(move.id) end
    if CursorHasItem() then ClearCursor() end
    job.last,job.elapsed,job.steps=move,0,job.steps+1
end
