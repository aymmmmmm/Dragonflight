-- The spellbook supplies availability. The client catalog supplies order and grey candidates.
local A=DFUI.SkillAlerts
local n=table.getn
A.maxLayouts=5
local copy=DFUI.Tweaks.Clone
function A:ValidEffect(effect)
    if self.soundFiles[effect] or effect=="voice" then return true end
    for _,e in ipairs(self.effects) do if e==effect then return true end end
end
function A:Snapshot()
    return copy({items=self.db.items,groups=self.db.groups,seeded=self.db.seeded,order=self.db.order})
end
function A:Checkpoint()
    self.restore,self.restoreCode,self.autoLayout=self:Snapshot(),self:LayoutSignature(),nil
end
function A:LayoutSignature()
    local parts={}
    for k,v in pairs(self.db.order or {}) do table.insert(parts,k.."="..v) end
    table.sort(parts)
    return (self:ExportLayout() or "")..table.concat(parts,";")
end
function A:LayoutCount()
    local count=(self.db.layout or "")~="" and 1 or 0
    for k in pairs(self.db.layouts or {}) do if k~="" then count=count+1 end end
    return count
end
function A:BeginChange()
    if not self.restore or (self.db.layout or "")~="" then return true end
    if self:LayoutCount()>=self.maxLayouts then
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(self.L.full) end
        return
    end
    -- Editing the built-in layout creates a working copy. Keep references
    -- to active entries live while moving only the saved baseline.
    local db=self.db
    db.layouts=db.layouts or {}
    local class=UnitClass("player")
    local i=1
    while db.layouts[class.." "..i] do i=i+1 end
    self.autoLayout=class.." "..i
    db.layouts[""]=copy(self.restore)
    db.layout=self.autoLayout
    return true
end
function A:Revert()
    if not self.restore then return end
    if self.autoLayout and self.db.layout==self.autoLayout then
        self.db.layout=""
        self.db.layouts[""]=nil
    end
    self:Apply(self.restore)
    self:Checkpoint()
end
-- Keep valid character tables by identity. Repair incomplete data on a
-- private copy so logging in alone never overwrites a saved layout.
local function number(v)
    return type(v)=="number" and v-v==0
end
A.minBarHeight,A.maxBarHeight=8,40
local function validBarHeight(v)
    return number(v) and v==math.floor(v) and v>=A.minBarHeight and v<=A.maxBarHeight
end
local function validBarColor(v)
    return number(v) and v==math.floor(v) and v>=0 and v<=16777215
end
local function validItem(item)
    if type(item)~="table" or type(item.name)~="string" or item.name=="" then return end
    if item.kind=="item" then return type(item.id)=="string" and string.find(item.id,"^%d+$") end
    if item.id and type(item.id)~="string" and not number(item.id) then return end
    return item.kind=="spell" or A:IsAura(item)
end
-- Recover valid entries after a gap. Ignore non-array keys, including
-- stale serialized "n" values that would otherwise drive table.getn.
local function compact(list)
    if type(list)~="table" then return {} end
    local count,last=0,0
    for k in pairs(list) do
        if number(k) and k>=1 and k==math.floor(k) then
            count,last=count+1,math.max(last,k)
        end
    end
    if list.n==nil and count==last and n(list)==count then return list end
    local keys={}
    for k in pairs(list) do
        if number(k) and k>=1 and k==math.floor(k) then table.insert(keys,k) end
    end
    table.sort(keys)
    local dense={}
    for _,k in ipairs(keys) do table.insert(dense,list[k]) end
    return dense
end
-- Keep the first three modes stable for saved layouts. Aura rows have no cooldown.
local function validView(v,aura)
    return number(v) and v>=1 and v<=7 and math.floor(v)==v and not (aura and (v==4 or v==5))
end
local function key(item)
    if item.equipSlot then return "slot:"..item.equipSlot end
    if item.gear then return "gear:"..item.gear end
    return (item.team and "team" or item.kind)..":"..(item.id or item.name)
end
-- Keep the working entry's group, visibility and rules when a player
-- already added the correct aura by hand. All "soon" alerts share a timer.
local function mergeRules(current,old)
    local hasSoon
    for _,r in ipairs(current.rules) do
        if r.trigger=="soon" then hasSoon=true end
    end
    for _,r in ipairs(old.rules) do
        if n(current.rules)>=3 then break end
        if not A:HasRule(current,r.trigger,r.effect,r.color) then
            if r.trigger=="soon" and not hasSoon then current.seconds=old.seconds end
            table.insert(current.rules,r)
        end
    end
end
-- Repair the active layout on its private copy. Inactive layouts go through
-- the same conversion when selected. Gear and team keys stay independent.
local function migrateAuras(db)
    local items,order,changed=db.items,db.order,false
    local byKey={}
    for _,item in ipairs(items) do
        if A:IsAura(item) and not item.id then byKey[key(item)]=item end
    end
    for id,info in pairs(A.auraInfo) do
        local name=info.previousKind and A.spells[id].name
        local oldKey=name and (info.previousKind..":"..name)
        local old=oldKey and byKey[oldKey]
        if old or (oldKey and order and order[oldKey]) then
            local src=A:AuraSource(id)
            local newKey=key(src)
            if oldKey~=newKey then
                local current=byKey[newKey]
                if old and current then
                    mergeRules(current,old)
                    for i,item in ipairs(items) do
                        if item==old then table.remove(items,i) break end
                    end
                elseif old then
                    old.kind,old.name,old.icon,old.sourceName=src.kind,src.name,src.icon,src.sourceName
                    byKey[newKey]=old
                end
                if order then
                    order[newKey]=order[newKey] or order[oldKey]
                    order[oldKey]=nil
                end
                changed=true
            end
        end
    end
    return changed
end
local function normalize(db)
    local changed=false
    local function set(t,k,v)
        if t[k]~=v then t[k]=v changed=true end
    end
    if type(db.groups)~="table" then set(db,"groups",{}) end
    if type(db.enabled)~="boolean" and db.enabled~=nil then set(db,"enabled",db.enabled==1) end
    for i,defaults in ipairs(A:Defaults().groups) do
        if type(db.groups[i])~="table" then set(db.groups,i,{}) end
        local g=db.groups[i]
        for k,v in pairs(defaults) do
            if type(v)=="number" and (not number(g[k]) or
                ((k=="size" or k=="limit") and g[k]<1) or (k=="gap" and g[k]<0)) then
                set(g,k,v)
            end
        end
        if not validView(g.view,i>2) then set(g,"view",1) end
        if not number(g.delay) or g.delay<0 or g.delay>10 then set(g,"delay",nil) end
        if not number(g.idle) or g.idle<20 or g.idle>100 then set(g,"idle",nil) end
        if g.mount~=true then set(g,"mount",nil) end
        if g.pop~=true then set(g,"pop",nil) end
        if not number(g.width) or g.width<=0 then set(g,"width",nil) end
        if i~=4 or not validBarHeight(g.barHeight) then set(g,"barHeight",nil) end
        if i~=4 or not validBarColor(g.barColor) then set(g,"barColor",nil) end
    end
    set(db,"items",compact(db.items))
    if db.shortcutPos and (type(db.shortcutPos)~="table" or not number(db.shortcutPos.x)
        or not number(db.shortcutPos.y)) then set(db,"shortcutPos",nil) end
    for i=n(db.items),1,-1 do
        local item=db.items[i]
        if not validItem(item) then
            table.remove(db.items,i)
            changed=true
        else
            if not number(item.group) or item.group>4 or item.group<1 or not db.groups[item.group] then set(item,"group",A:IsAura(item) and 3 or 1) end
            if item.team or not validView(item.view,A:IsAura(item)) or item.view==6 then set(item,"view",nil) end
            if not number(item.seconds) then set(item,"seconds",5) end
            if type(item.icon)~="string" then set(item,"icon",nil) end
            if type(item.gear)~="string" then set(item,"gear",nil) end
            if item.equipSlot~=13 and item.equipSlot~=14 then set(item,"equipSlot",nil) end
            set(item,"rules",compact(item.rules))
            for j=n(item.rules),1,-1 do
                local r=item.rules[j]
                if type(r)~="table" or type(r.trigger)~="string" or type(r.effect)~="string" then
                    table.remove(item.rules,j)
                    changed=true
                elseif not number(r.color) or r.color<1 or r.color>5 then set(r,"color",1) end
            end
        end
    end
    if type(db.order)~="table" then set(db,"order",nil) end
    for k,v in pairs(db.order or {}) do
        if type(k)~="string" or not number(v) then set(db.order,k,nil) end
    end
    if type(db.layout)~="string" then set(db,"layout",nil) end
    if type(db.layouts)~="table" then set(db,"layouts",nil) end
    for k,v in pairs(db.layouts or {}) do
        if type(k)~="string" or type(v)~="table" then set(db.layouts,k,nil) end
    end
    return migrateAuras(db) or changed
end
function A:ReadLayout(saved)
    if type(saved)~="table" then return self:Defaults() end
    local db=copy(saved)
    if normalize(db) then return db end
    return saved
end
function A:Apply(snapshot)
    local s=copy(snapshot)
    normalize(s)
    self.db.items,self.db.groups,self.db.seeded,self.db.order=s.items,s.groups,s.seeded,s.order
    if self.db.enabled and not self.db.seeded and not self.db.items[1] then self:ReadCatalog() self:Seed() end
    self:SyncLearned()
    self:Save()
end
function A:Category(item)
    if item.team then return item.hidden and 10 or 9 end
    if item.hidden then
        if item.gear then return 7 end
        if item.kind=="item" then return 5 end
        return self:IsAura(item) and 8 or 6
    end
    return item.group
end
local function entry(src,cat)
    return {kind=src.kind,name=src.name,icon=src.icon,id=src.id,equipSlot=src.equipSlot,team=src.team,group=cat==9 and 3 or cat,rules={},seconds=5,slotText=src.slotText,sourceName=src.sourceName}
end
function A:AuraSource(id)
    local info=self.auraInfo[id]
    local ref=self.spells[info and info[1] or id]
    local kind=info and (info.kind or (info[2] and "target")) or "buff"
    return {kind=kind,name=ref.name or self.spells[id].name,icon=ref.icon,
        sourceName=self.spells[id].name,sync=info and info.sync}
end
local function learnedTalents()
    local known={}
    if not GetNumTalentTabs or not GetNumTalents or not GetTalentInfo then return known end
    for tab=1,GetNumTalentTabs() or 0 do
        for i=1,GetNumTalents(tab) or 0 do
            local name,_,_,_,spent=GetTalentInfo(tab,i)
            if name and spent and spent>0 then known[name]=true end
        end
    end
    return known
end
function A:ReadCatalog(spellsOnly)
    local list=self:Sources("spell")
    local book,icons,teamCount={},{},{}
    for _,id in ipairs((self.catalog and self.catalog[4]) or {}) do
        local icon=string.lower(self.spells[id].icon)
        teamCount[icon]=(teamCount[icon] or 0)+1
    end
    for _,s in ipairs(list) do
        book[s.name]=s
        if s.icon then
            local icon=string.lower(s.icon)
            icons[icon]=icons[icon] or {}
            table.insert(icons[icon],s)
        end
    end
    local pool,seen,known,gear={},{},{},{}
    local function push(src,c,learned)
        if not src.name or src.name=="" then return end
        local k=key(src)
        if learned then known[k]=true end
        if seen[k] then return end
        seen[k]=true
        table.insert(pool,{src=src,category=c,learned=learned})
    end
    local teams=0
    local talents=not spellsOnly and learnedTalents() or {}
    for c,ids in ipairs(self.catalog or {}) do
        if spellsOnly and c>3 then break end
        for _,id in ipairs(ids) do
            local ref=self.spells[id]
            local s=book[ref.name]
            if not ref.name then
                local path=string.lower(ref.icon)
                local same=icons[path]
                -- Two druid party buffs can share one icon in the Octo DBC.
                -- Keep the spellbook names distinct. Never pick one by list order.
                if same and c==4 and n(same)<=teamCount[path] then
                    for _,candidate in ipairs(same) do
                        local group={kind="buff",team=true,name=candidate.name,icon=candidate.icon}
                        if not seen[key(group)] then teams=teams+1 end
                        push(group,9,true)
                    end
                elseif same and n(same)==1 and c~=4 then s=same[1] end
            end
            local name=s and s.name or ref.name
            if name then
                local src={kind=c<3 and "spell" or "buff",name=name,icon=s and s.icon or ref.icon,team=c==4 or nil}
                if c==3 then src=self:AuraSource(id) src.name=src.name or name end
                if c==4 and not seen[key(src)] then teams=teams+1 end
                push(src,c==4 and (self.defaultTeamHidden[id] and 10 or 9) or c,(s~=nil and s~=false) or (c>=3 and talents[name]))
            end
        end
    end
    -- Race and class-condition rows must match an actual learned spell.
    -- A shared texture is insufficient for a race-specific assignment.
    self.availableConditional={}
    for _,r in ipairs(self.conditional or {}) do
        local ref=self.spells[r[2]]
        local s=book[ref.name]
        if s then
            local hidden=self.defaultHiddenIDs[r[1]]
            local cat=r[3]==2 and (hidden and 8 or 3) or (hidden and 6 or r[3]+1)
            local src=r[3]==2 and self:AuraSource(r[2]) or s
            push(src,cat,true)
            self.availableConditional[r[1]]=true
        end
    end
    if spellsOnly then return pool end
    -- "Hidden" contains cooldown candidates, never an unfiltered spellbook.
    for _,id in ipairs(self.extra or {}) do
        local ref=self.spells[id]
        local s=book[ref.name]
        if not ref.name then
            local same=icons[string.lower(ref.icon)]
            if same and n(same)==1 and not same[1].general then s=same[1] end
        end
        if s then push(s,6,true) end
    end
    for _,id in ipairs(self.hiddenBuffs or {}) do
        local ref=self.spells[id]
        if ref.name then push(self:AuraSource(id),8,book[ref.name]~=nil or talents[ref.name]) end
    end
    -- Keep explicitly selected legacy and server-specific entries available.
    for _,s in ipairs(list) do known[key(s)]=true end
    -- Inventory is a location lookup, never a source of arbitrary cooldowns.
    self.bySlot={}
    if GetInventoryItemLink then
        for _,s in ipairs(self:Sources("catalog")) do
            if not s.bag and (s.slot==13 or s.slot==14) then
                s.equipSlot=s.slot
                self.bySlot[s.slot]=s
                table.insert(gear,s)
                known["gear:"..s.id]=true
                known["item:"..s.id]=true
            end
            push(s,5,true)
        end
    end
    if GetPlayerBuff then
        for _,kind in ipairs({"buff","debuff","target"}) do
            for _,s in ipairs(self:Sources(kind)) do push(s,8,true) end
        end
    end
    self.pool,self.known,self.teams,self.gear=pool,known,teams,gear
end
-- Preserve all overrides, including deliberate hidden assignments. A new rank
-- or a newly learned ability must not demote a default cooldown to Hidden.
function A:SyncLearned(pool)
    if not self.db.seeded then return end
    local candidates=pool or self:ReadCatalog(true)
    local seen,changed={}
    for _,item in ipairs(self.db.items) do seen[key(item)]=true end
    for _,v in ipairs(candidates) do
        if v.learned and (v.category<=2 or (v.category==3 and v.src.sync)) and not seen[key(v.src)] then
            table.insert(self.db.items,entry(v.src,v.category))
            changed=true
        end
    end
    return changed
end
function A:Seed()
    if self.db.seeded or self.db.items[1] then return end
    self.db.seeded=true
    self.db.order={}
    if not self.pool then self:ReadCatalog() end
    for i,v in ipairs(self.pool) do
        if v.category<=4 then self.db.order[key(v.src)]=i end
        if v.learned and (v.category<=3 or v.category==9) then table.insert(self.db.items,entry(v.src,v.category)) end
    end
end
function A:SetEnabled(on)
    if on then
        self:ReadCatalog()
        if self.db.seeded then self:SyncLearned(self.pool) else self:Seed() end
    end
    self.db.enabled=on
    self:Save()
    self:RefreshShortcut()
end
-- Persist the slot order independently of learned status. Grey entries
-- remain valid insertion targets without adding them to the combat driver.
function A:SortByLayout(rows,wrapped)
    if not self.db.order or not next(self.db.order) then return end
    local ranks={}
    for i,row in ipairs(rows) do
        local item=wrapped and row.item or row
        ranks[row]=self.db.order[key(item)] or (100000+i)
    end
    table.sort(rows,function(a,b) return ranks[a]<ranks[b] end)
end
function A:Categories(includeUnknown)
    local sections,used={},{}
    for i=1,10 do sections[i]={} end
    local function put(item,c,known)
        if includeUnknown or known or item.team or self.db.showUnknown~=false then
            table.insert(sections[c],{item=item,cat=c,known=known})
        end
    end
    for _,item in ipairs(self.db.items) do
        local k=key(item)
        used[k]=true
        put(item,self:Category(item),self.known[k] or (self:IsAura(item) and not item.team and not item.gear))
    end
    for _,s in ipairs(self.gear) do
        if not used["gear:"..s.id] then
            local item={kind="buff",gear=s.id,gearName=s.name,slotText=s.slotText,name=s.name,icon=s.icon,group=3,seconds=5,rules={}}
            put(item,7,true)
        end
    end
    for _,v in ipairs(self.pool) do
        local c=v.category
        if not used[key(v.src)] and not (v.src.equipSlot and used["item:"..v.src.id]) then
            -- Only legacy, manually populated layouts opt out of automatic defaults.
            if c<=2 and not self.db.seeded and self.db.items[1] and v.learned then c=6 end
            if c==3 and not self.db.seeded and self.db.items[1] and v.learned then c=8 end

            local item=entry(v.src,1)
            item.group=c<5 and c or (self:IsAura(item) and 3 or (c==5 and 2 or 1))
            item.hidden=c==5 or c==6 or c==8 or c==10
            put(item,c,self.known[key(item)])
        end
    end
    for _,rows in ipairs(sections) do self:SortByLayout(rows,true) end
    return sections
end
function A:Find(item)
    for i,v in ipairs(self.db.items) do if key(v)==key(item) then return i,v end end
end
function A:CanRemove(item)
    if item.team or not self:Find(item) then return end
    -- Auto-synced entries can be hidden. Removing one would silently add it back.
    for _,v in ipairs(self.pool or {}) do
        if (item.kind=="spell" or (self.db.seeded and v.src.sync)) and key(v.src)==key(item) then return end
    end
    return true
end
function A:Untrack(item)
    if not self:CanRemove(item) or not self:BeginChange() then return end
    local index=self:Find(item)
    table.remove(self.db.items,index)
    if self.db.order then self.db.order[key(item)]=nil end
    -- The inventory scan includes explicitly tracked IDs. Rebuild it before
    -- repainting, or a removed belt can survive as a new Items candidate.
    self:ReadCatalog()
    self:Save()
    return true
end
function A:Track(item)
    self:Seed()
    local _,current=self:Find(item)
    if current then return current end
    table.insert(self.db.items,item)
    return item
end
function A:CanPlace(item,c)
    if item.team then return c==9 or c==10 end
    if item.gear then return c==3 or c==4 or c==7 end
    if item.kind=="item" then return c==1 or c==2 or c==5 end
    if self:IsAura(item) then return c==3 or c==4 or c==8 end
    return c==1 or c==2 or c==6
end
function A:Place(item,c,before)
    if not self:CanPlace(item,c) or (before and key(before)==key(item)) then return end
    if not self:BeginChange() then return end
    self:Seed()
    local dest=self:Categories(true)[c]
    local order=self.db.order or {}
    self.db.order=order
    local placed,pos=false,0
    local itemKey=key(item)
    for _,row in ipairs(dest) do
        local k=key(row.item)
        if k~=itemKey then
            if before and key(before)==k then
                pos=pos+1 order[itemKey]=pos placed=true
            end
            pos=pos+1 order[k]=pos
        end
    end
    if not placed then order[itemKey]=pos+1 end
    local from,live=self:Find(item)
    if from then table.remove(self.db.items,from) item=live end
    item.hidden=c>=5 and c~=9
    if not item.hidden then item.group=c==9 and 3 or c end
    local index
    if before then index=self:Find(before) end
    if index then table.insert(self.db.items,index,item) else table.insert(self.db.items,item) end
    self:Save()
    return item
end

-- Only the active layout is live. Do not serialize snapshots of other layouts inside it.
function A:Switch(name,snapshot)
    local db=self.db
    db.layouts=db.layouts or {}
    local current=db.layout or ""
    if name==current or (not snapshot and not db.layouts[name]) or (snapshot and db.layouts[name]) then return end
    db.layouts[current]=self:Snapshot()
    local nextLayout=snapshot or db.layouts[name]
    db.layouts[name]=nil
    db.layout=name
    self:Apply(nextLayout)
    if self.panel and self.panel:IsShown() then self:Checkpoint() end
    return true
end
local function clean(s)
    return type(s)=="string" and s~="" and string.len(s)<=160 and not string.find(s,"[|%c;~]")
end
function A:LayoutName(name,op,snapshot)
    if not clean(name) or string.find(name,"^%s*$") or name==(self.db.layout or "") or (self.db.layouts and self.db.layouts[name]) then return end
    if op=="rename" then
        if (self.db.layout or "")=="" then return end
        self.db.layout=name
        self.autoLayout=nil
        self:Save()
        return true
    end
    if self:LayoutCount()>=self.maxLayouts then return end
    if op=="copy" then snapshot=self:Snapshot() end
    if op=="new" then
        snapshot=self:Defaults()
        snapshot.seeded=true
        snapshot.order={}
        for i,v in ipairs(self.pool or {}) do
            if v.category<=4 then snapshot.order[key(v.src)]=i end
            if v.learned and (v.category<=3 or v.category==9) then table.insert(snapshot.items,entry(v.src,v.category)) end
        end
    end
    if snapshot then return self:Switch(name,snapshot) end
end
local function split(text,sep)
    local out={}
    for s in string.gfind(text..sep,"([^"..sep.."]*)"..sep) do table.insert(out,s) end
    return out
end
local function bool(v) return v and 1 or 0 end
-- Preserve the interleaving used by old profiles, but emit each section
-- in the same order the player sees after dragging around a grey slot.
function A:ExportItems()
    if not self.db.order then return self.db.items end
    local out,groups,offset={},{},{}
    for _,item in ipairs(self.db.items) do
        local c=self:Category(item)
        groups[c]=groups[c] or {}
        table.insert(groups[c],item)
    end
    for c,group in pairs(groups) do self:SortByLayout(group,false) offset[c]=0 end
    for _,item in ipairs(self.db.items) do
        local c=self:Category(item)
        offset[c]=offset[c]+1
        table.insert(out,groups[c][offset[c]])
    end
    return out
end
function A:ExportLayout()
    local _,class=UnitClass("player")
    local parts={"DFCD1",class,GetLocale()}
    for i,g in ipairs(self.db.groups) do
        local fields={g.size,g.limit,g.x,g.y,g.gap,g.alpha,g.view,bool(g.timer),bool(g.inactive),bool(g.vertical),bool(g.moved),g.width or 220,bool(g.reverse),bool(g.tooltip),g.content or 1}
        local styled=i==4 and (g.barHeight or g.barColor)
        if g.delay or g.idle or g.mount or g.pop or styled then
            table.insert(fields,g.delay or 0)
            table.insert(fields,g.idle or 100)
            table.insert(fields,bool(g.mount))
            table.insert(fields,bool(g.pop))
        end
        -- The two optional fields keep old layouts byte-compatible. Black is RGB 0.
        if styled then
            table.insert(fields,g.barHeight or 0)
            table.insert(fields,g.barColor or -1)
        end
        table.insert(parts,table.concat(fields,";"))
    end
    for _,v in ipairs(self:ExportItems()) do
        if not clean(v.name) then return end
        local fields={v.kind,v.name,v.gear and ("g"..v.gear) or v.equipSlot and ("s"..v.equipSlot..":"..v.id) or v.id or "",v.group,bool(v.hidden),bool(v.team),v.seconds or 5,v.icon or ""}
        for _,r in ipairs(v.rules) do
            table.insert(fields,r.trigger) table.insert(fields,r.effect) table.insert(fields,r.color or 1)
        end
        if v.view then table.insert(fields,"v"..v.view) end
        table.insert(parts,table.concat(fields,";"))
    end
    table.insert(parts,"END")
    return table.concat(parts,"~")
end
-- Fixed fields only. No executable Lua or arbitrary texture paths in imports.
function A:ImportLayout(code)
    if type(code)=="string" and string.find(code,"^1[|]") then return self:ImportForever(code) end
    if type(code)~="string" or string.len(code)>30000 or string.find(code,"[|%c]") then return end
    local parts=split(code,"~")
    local _,class=UnitClass("player")
    if parts[1]~="DFCD1" or parts[2]~=class or parts[3]~=GetLocale() or n(parts)<8 or n(parts)>264 or parts[n(parts)]~="END" then return end
    local s=self:Defaults()
    s.seeded=true
    local keys={"size","limit","x","y","gap","alpha","view","timer","inactive","vertical","moved","width","reverse","tooltip","content","delay","idle","mount","pop"}
    local low={22,1,-5000,-3000,0,20,1,0,0,0,0,120,0,0,1,0,20,0,0}
    local high={72,18,5000,3000,20,100,7,1,1,1,1,440,1,1,3,10,100,1,1}
    for i=1,4 do
        local fields=split(parts[i+3],";")
        if i==4 and n(fields)==n(keys)+2 then
            local color=tonumber(table.remove(fields))
            local height=tonumber(table.remove(fields))
            if height~=0 and not validBarHeight(height) then return end
            if color~=-1 and not validBarColor(color) then return end
            if height~=0 then s.groups[i].barHeight=height end
            if color~=-1 then s.groups[i].barColor=color end
        end
        if n(fields)~=15 and n(fields)~=n(keys) then return end
        if not validView(tonumber(fields[7]),i>2) then return end
        for j=1,n(fields) do
            local k=keys[j]
            local v=tonumber(fields[j])
            if not v or v<low[j] or v>high[j] or v~=math.floor(v) then return end
            if high[j]==1 then v=v==1 end
            s.groups[i][k]=v
        end
    end
    local seen={}
    for i=8,n(parts)-1 do
        local f=split(parts[i],";")
        local view
        if n(f)>=9 and math.mod(n(f),3)==0 and string.find(f[n(f)],"^v%d$") then
            view=tonumber(string.sub(table.remove(f),2))
            if not validView(view,tonumber(f[4] or "") and tonumber(f[4])>2) or view==6 or f[6]=="1" then return end
        end
        if n(f)<8 or n(f)>17 or math.mod(n(f)-8,3)~=0 then return end
        local item={view=view,kind=f[1],name=f[2],id=f[3]~="" and f[3] or nil,group=tonumber(f[4]),hidden=f[5]=="1",team=f[6]=="1" or nil,seconds=tonumber(f[7]),rules={}}
        if item.id and string.find(item.id,"^s1[34]:%d+$") then
            if item.kind~="item" then return end
            item.equipSlot=tonumber(string.sub(item.id,2,3))
            item.id=string.sub(item.id,5)
        end
        if item.id and string.find(item.id,"^g%d+$") then
            if item.kind~="buff" or item.team then return end
            item.gear,item.id=string.sub(item.id,2),nil
        end
        if not clean(item.name) or not s.groups[item.group] or (f[5]~="0" and f[5]~="1") or (f[6]~="0" and f[6]~="1") then return end
        if item.kind~="item" and item.kind~="spell" and not self:IsAura(item) then return end
        if (item.kind=="item")~=(item.id~=nil) or (item.id and not string.find(item.id,"^%d+$")) then return end
        if self:IsAura(item)~=(item.group>2) or (item.team and (item.kind~="buff" or item.group~=3 or n(f)>11)) then return end
        if not item.seconds or item.seconds<1 or item.seconds>60 or seen[key(item)] then return end
        seen[key(item)]=true
        if string.find(string.lower(f[8]),"^interface\\icons\\[%w_%-]+$") then item.icon=f[8] end
        for j=9,n(f),3 do
            local valid=false
            for _,ev in ipairs(self:Events(item)) do if ev==f[j] then valid=true end end
            local color=tonumber(f[j+2])
            if not valid or not self:ValidEffect(f[j+1]) or not color or color<1 or color>5 or color~=math.floor(color) then return end
            if item.team and (f[j+1]~="ants" and f[j+1]~="flash") then return end
            if f[j+1]=="voice" and not self.voiceIDs[item.name] then return end
            if self:HasRule(item,f[j],f[j+1],color) then return end
            table.insert(item.rules,{trigger=f[j],effect=f[j+1],color=color})
        end
        table.insert(s.items,item)
    end
    migrateAuras(s)
    return s
end
