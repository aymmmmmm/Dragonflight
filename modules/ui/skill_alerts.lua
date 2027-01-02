-- Character-local, read-only combat observations. Never cast or modify action slots.
local A={states={},groups={},items={},effects={"flash","ants","center","bell","warning","note"}}
DFUI.SkillAlerts=A
local M=DFUI.Motion
local n=table.getn
local function group(size,limit,x,y)
    return {size=size,limit=limit,x=x,y=y,gap=2,alpha=100,view=1,timer=true,inactive=true,tooltip=true}
end
function A:Defaults()
    local groups={group(50,12,0,310),group(30,7,0,240),group(40,1,0,370),group(30,1,420,430)}
    groups[3].gap,groups[4].gap=5,5
    return {enabled=false,items={},groups=groups}
end
function A:Store()
    _G.DFUI_CharacterDB=DFUI_CharacterDB or {}
    DFUI_CharacterDB.skillAlerts=self.db
end
function A:Save()
    self:Store()
    self:Reset()
end
function A:IsAura(item)
    return item.kind=="buff" or item.kind=="debuff" or item.kind=="target"
end
function A:Events(item)
    if item.team then return {"gain"} end
    if self:IsAura(item) then return {"gain","loss","soon"} end
    if item.kind=="spell" and M.reactiveSpell(item.name,true) then return {"ready","start","proc","soon"} end
    return {"ready","start","soon"}
end
function A:Add(src,g)
    local aura=self:IsAura(src)
    if aura~=(g>2) then return end
    for _,item in ipairs(self.db.items) do
        if item.gear==src.gear and item.team==src.team and item.kind==src.kind and (src.id or src.name)==(item.id or item.name) then return item end
    end
    local item={kind=src.kind,team=src.team,id=src.id,name=src.name,icon=src.icon,group=g,rules={},seconds=5}
    table.insert(self.db.items,item)
    self:Save()
    return item
end
function A:HasRule(item,trigger,effect,color,except)
    for j,r in ipairs(item.rules) do
        if j~=except and r.trigger==trigger and r.effect==effect and
            ((effect~="flash" and effect~="ants") or (r.color or 1)==(color or 1)) then return true end
    end
end
function A:Rule(item,i,trigger,effect,color,seconds)
    if item.team and (i~=1 or (trigger and effect~="flash" and effect~="ants")) then return end
    if i<1 or i>3 or i>n(item.rules)+1 then return end
    if trigger and effect=="voice" and not self.voiceIDs[item.name] then return end
    if trigger and (not self:ValidEffect(effect) or (color and (color<1 or color>5))) then return end
    if not trigger then
        if item.rules[i] then table.remove(item.rules,i) end
    else
        local valid=false
        for _,key in ipairs(self:Events(item)) do if key==trigger then valid=true end end
        if not valid or self:HasRule(item,trigger,effect,color,i) then return end
        -- Lua 5.0 remembers a length after table.remove. Append through the
        -- matching library call or a newly re-added rule stays outside getn.
        if trigger=="soon" and seconds then item.seconds=seconds end
        local rule={trigger=trigger,effect=effect,color=color or 1}
        if item.rules[i] then item.rules[i]=rule else table.insert(item.rules,rule) end
    end
    self:Save()
    return true
end
-- Items follow ID across bag moves. Prefer a worn copy.
local function addItem(found,list,link,icon,bag,slot)
    if not link then return end
    local _,_,key=string.find(link,"item:(%d+)")
    local equipped=not bag and (slot==13 or slot==14)
    if not key or (found[key] and not equipped) then return end
    local _,_,name=string.find(link,"%[(.-)%]")
    local src={kind="item",id=key,name=name or GetItemInfo(tonumber(key)) or key,icon=icon,bag=bag,slot=slot}
    if equipped then
        src.slotText=(TRINKET0SLOT or INVTYPE_TRINKET or "").." "..(slot-12)
        found["slot"..slot]=src
    end
    found[key]=found[key] or src
    table.insert(list,src)
end
-- Octo IDs verified against its item list and healthstone creation spells.
-- No dependable "last used cooldown category" API here. Track real IDs only.
local supplies={}
for _,id in ipairs({118,858,929,1710,3928,13446,18839,2455,3385,3827,6149,13443,13444,18841,
    5512,5511,5509,5510,9421,19004,19005,19006,19007,19008,19009,19010,19011,19012,19013}) do
    supplies[tostring(id)]=true
end
-- A complete catalog is only needed by the editor. During play scan in
-- the same order (worn, bag, slot), stopping once every requested ID has
-- its first live location. Never trust the previous slot after a move.
local function inventory(catalog,wanted)
    local found,list={},{}
    local first,last=1,19
    local tracked={}
    if catalog then
        first,last=13,14
        for _,item in ipairs(A.db.items) do
            if item.kind=="item" then tracked[item.id]=true first,last=1,19 end
        end
    end
    local missing=wanted and wanted.count
    if wanted and not wanted.scanEquipment then first,last=13,14 end
    for i=first,last do
        local link=GetInventoryItemLink("player",i)
        local _,_,id=string.find(link or "","item:(%d+)")
        if id and ((wanted and (wanted.slots[i] or wanted.worn[id] or wanted.ids[id]))
            or (not wanted and (not catalog or i==13 or i==14 or tracked[id]))) then
            if wanted and wanted.ids[id] and not found[id] then missing=missing-1 end
            addItem(found,list,link,GetInventoryItemTexture("player",i),nil,i)
        end
    end
    if missing==0 then return found,list end
    if not GetContainerNumSlots or not GetContainerItemLink then return found,list end
    for bag=0,4 do
        for i=1,GetContainerNumSlots(bag) or 0 do
            local link=GetContainerItemLink(bag,i)
            local _,_,id=string.find(link or "","item:(%d+)")
            if id and not found[id] and (not wanted or wanted.ids[id]) and (not catalog or supplies[id] or tracked[id]) then
                addItem(found,list,link,GetContainerItemInfo(bag,i),bag,i)
                if wanted then
                    missing=missing-1
                    if missing==0 then return found,list end
                end
            end
        end
    end
    return found,list
end
local function spellBook()
    local list=DFUI_Libs.libspell:ActiveSpells()
    for _,spell in ipairs(list) do
        spell.kind="spell"
        spell.icon=GetSpellTexture(spell.slot,BOOKTYPE_SPELL)
        spell.slot=nil
    end
    return list
end
-- Resolve linked ranks and proc names once per active layout. An explicit
-- entry for a particular effect takes priority over the combined one.
local function linkBuffs(wanted,name,ids)
    local buffs=wanted.buff
    buffs[name]=name
    for _,id in ipairs(ids) do
        local ref=A.spells[id]
        local alias=DFUI_Libs.libcast.SpellInfo(id) or (ref and ref.name)
        if not alias or alias==name or not buffs[alias] then
            if alias then buffs[alias]=name end
            if type(GetPlayerBuffID)=="function" then
                wanted.buffIDs=wanted.buffIDs or {}
                wanted.buffIDs[id]=name
            end
        end
    end
end
-- Catalogs list everything. Live events match the optional player aura
-- ID first, then the exact localized name. Never infer a match by icon.
local function auras(kind,now,wanted)
    local found,list={}
    local buffIDs=wanted and kind=="buff" and A.wanted.buffIDs
    if not wanted then list={} end
    local target=kind=="target"
    local d=DFUI_Libs.libdebuff
    local rows
    if target then
        if not UnitExists("target") or UnitIsDeadOrGhost("target") then return found,list end
        rows=d:Snapshot("target",DFUI_Libs.libunitscan:Guid("target"))
    end
    for i=1,32 do
        local name,icon,count,left,total,index
        if target then
            local rank,dtype
            name,rank,icon,count,dtype,total,left=d:UnitDebuff("target",i,rows)
            if not icon then break end
        else
            index=GetPlayerBuff(i-1,kind=="buff" and "HELPFUL" or "HARMFUL")
            if not index or index<0 then break end
            local spellID=buffIDs and DFUI_Libs.libabsorb:AuraSpellID(index)
            if spellID then name=buffIDs[spellID] end
            if not name then
                A.scan:SetPlayerBuff(index)
                name=A.scan:GetLine(1)
                -- A known different spell must not match a linked effect just
                -- because the two localized names coincide.
                if wanted and type(wanted[name])=="string" then
                    name=not spellID and wanted[name] or nil
                end
            end
        end
        if name and name~="" and (not wanted or wanted[name]) then
            if found[name] then
                -- Two casters can apply the same effect. Do not assign either timer.
                found[name].ends,found[name].count=nil,nil
            else
                if not target then
                    icon=GetPlayerBuffTexture(index)
                    count=GetPlayerBuffApplications(index)
                    left=GetPlayerBuffTimeLeft(index)
                end
                local src={name=name,icon=icon,kind=kind,count=count,total=total}
                if left and left>0 then src.ends=now+left end
                found[name]=src
                if list then table.insert(list,src) end
            end
        end
    end
    return found,list
end
function A:Sources(kind)
    if kind=="spell" then return spellBook() end
    local _,list
    if kind=="item" or kind=="catalog" then _,list=inventory(kind=="catalog") else _,list=auras(kind,GetTime()) end
    return list
end

local function actions()
    local slots={}
    for btn in pairs(DFUI.Tweaks.Actions.buttons) do
        if btn:IsVisible() then
            local info=M.inspectSpellButton(btn,A.scan)
            if info then slots[info.bookSlot]=info end
        end
    end
    return slots
end
local function observeSpell(s,item,cache)
    local id,book=DFUI_Libs.libspell:GetSpellIndex(item.name)
    if not id or GetSpellName(id,book)~=item.name then return end
    s.present=true
    s.icon=GetSpellTexture(id,book)
    local button=cache.actions[id]
    if button and button.btn:IsVisible() and ActionButton_GetPagedID(button.btn)==button.slot
        and GetActionTexture(button.slot)==s.icon and (GetActionText(button.slot) or "")=="" then
        local usable,power=IsUsableAction(button.slot)
        s.unusable=not usable or usable==0
        s.power=power and power~=0
        s.far=IsActionInRange(button.slot)==0
        s.proc=not s.unusable and M.reactiveSpell(item.name,cache.buff and cache.buff[M.shadowTrance])
        s.slot=button.slot
    end
    return GetSpellCooldown(id,book)
end
local function observeItem(s,item,cache)
    local loc=cache.inventory[item.equipSlot and ("slot"..item.equipSlot) or item.id]
    if not loc then return end
    s.present,s.icon=true,loc.icon
    s.location=(loc.bag or "w").."/"..loc.slot
    if item.equipSlot then s.location=s.location.."/"..loc.id s.display=loc.name end
    if loc.bag then return GetContainerItemCooldown(loc.bag,loc.slot) end
    return GetInventoryItemCooldown("player",loc.slot)
end
local function cooldown(s,item,cache,now)
    local start,length,enabled
    if item.kind=="spell" then start,length,enabled=observeSpell(s,item,cache)
    else start,length,enabled=observeItem(s,item,cache) end
    if not start or not length or enabled~=1 then s.unusable=true s.proc=nil return end
    s.valid=true
    if start>now+2147483.648 then start=start-4294967.296 end
    if start~=0 and length>1.5 and start+length>now then
        s.ends,s.total=start+length,length
        if cache.warnAt[item] then s.soon=start+length-now<=cache.warnAt[item] end
        s.proc=nil
    end
end
local function auraState(s,item,cache,now,old)
    if item.gear then
        local loc=cache.inventory[item.gear]
        s.worn=loc and not loc.bag or false
        if not s.worn then return end
    end
    local src=cache[item.kind][item.name]
    -- Keep a manually added aura's last icon for the two-second removal cue.
    s.icon=old and old.icon or s.icon
    if src then
        s.present,s.icon,s.count=true,src.icon,src.count
        if src.ends and src.ends>now then
            s.ends=src.ends
            local left=src.ends-now
            s.total=src.total or math.max(left,old and old.total or 0)
            s.soon=left<=item.seconds
        end
    end
end
-- Only transitions of the same observed object can emit an alert.
function A:Transition(item,old,s,now)
    if not old then return end
    if self:IsAura(item) then
        if s.present and not old.present then self:Notify(item,"gain",s) end
        if not s.present and old.present then self:Notify(item,"loss",s) end
        if s.soon and not old.soon and (old.ends or not old.present) then self:Notify(item,"soon",s) end
    else
        if not s.remapped and s.proc and not old.proc and s.slot==old.slot then self:Notify(item,"proc",s) end
        if not old.valid or not s.valid or old.location~=s.location then return end
        if s.soon and not old.soon then self:Notify(item,"soon",s) end
        if s.ends and not old.ends then self:Notify(item,"start",s)
        -- Match the viewer's due-time check. A delayed frame still owns
        -- the transition, and the new state consumes it exactly once.
        elseif not s.ends and old.ends and now>=old.ends then
            self:Notify(item,"ready",s)
        end
    end
end
local frame=CreateFrame("Frame")
A.driver=frame
local function update()
    local now=GetTime()
    local due=A.nextDue and now>=A.nextDue
    if due then A:Refresh("timer")
    elseif A.nextDue then A:Tick(now) end
    if A.ranged and now>=(A.nextRange or 0) then
        A.nextRange=now+.1
        -- Refresh has just sampled every mapped action on a due frame.
        if not due then A:CheckRanges() end
    end
end
local function schedule(t)
    if not A.nextDue or t<A.nextDue then A.nextDue=t end
end
function A:HasEnemy()
    return UnitExists("target") and not UnitIsDeadOrGhost("target") and UnitCanAttack("player","target")
end
function A:Mounted()
    return DFUI.Assist and DFUI.Assist.IsMounted and DFUI.Assist.IsMounted()
end
local auraKinds={"buff","debuff","target"}
function A:Refresh(reason)
    if not self.running then return end
    local now,cache=GetTime(),self.cache
    local target=reason=="PLAYER_TARGET_CHANGED"
    if target and self.need.hostile and not self.need.target then self.deadTarget=UnitIsDeadOrGhost("target") end
    if self.need.target then
        local guid=DFUI_Libs.libunitscan:Guid("target")
        if cache.guid~=guid then target=true end
        cache.guid=guid
        if target then self.deadTarget=UnitIsDeadOrGhost("target") end
    end
    local map=reason=="ACTIONBAR_SLOT_CHANGED" or reason=="ACTIONBAR_PAGE_CHANGED"
        or reason=="UPDATE_BONUS_ACTIONBAR" or reason=="SPELLS_CHANGED" or reason=="UPDATE_SHAPESHIFT_FORMS"
    local bags=reason=="BAG_UPDATE" or reason=="UNIT_INVENTORY_CHANGED"
    local player=reason=="PLAYER_AURAS_CHANGED" or reason=="player"
    if not target and not self.need.item and (bags or reason=="BAG_UPDATE_COOLDOWN") then return end
    if not target and not self.need.spell and (map or reason=="ACTIONBAR_UPDATE_USABLE") then return end
    if reason=="target" and not self.need.target then return end
    if self.need.spell and (map or not cache.actions) then cache.actions=actions() end
    if self.need.item and (bags or not cache.inventory) then cache.inventory=inventory(false,self.wanted) end
    local dirty=not reason or reason=="DISPLAY_SIZE_CHANGED" or target or reason=="combat" or reason=="layout"
    if self.need.mount and (not reason or player or reason=="combat" or reason=="layout") then
        local mounted=self:Mounted()
        if self.mounted~=mounted then self.mounted=mounted dirty=true end
    end
    if self.need.hostile and (not reason or target or reason=="UNIT_FLAGS" or reason=="UNIT_FACTION" or reason=="combat" or reason=="layout") then
        local hostile=self:HasEnemy()
        if self.hostile~=hostile then self.hostile=hostile dirty=true end
    end
    for _,kind in ipairs(auraKinds) do
        if self.need[kind] and (not cache[kind] or (self.due[kind] and now>=self.due[kind]) or
            (kind=="target" and (target or reason=="target")) or (kind~="target" and player)) then
            cache[kind]=auras(kind,now,self.wanted[kind])
        end
    end
    self.nextDue,self.ranged,self.due=nil,nil,{}
    local slots=self.rangeItems
    local previous=table.getn(slots)
    local count=0
    if self.leftCombat then
        local waiting
        for _,g in ipairs(self.db.groups) do
            local untilTime=self.leftCombat+(g.delay or 0)
            if untilTime>now then schedule(untilTime) waiting=true end
        end
        if self.delayDue and now>=self.delayDue then dirty=true end
        self.delayDue=self.nextDue
        if not waiting then self.leftCombat=nil end
    end
    for _,item in ipairs(self.items) do
        local old=self.states[item]
        local s={icon=item.icon}
        local isAura=self:IsAura(item)
        if isAura then
            if target and item.kind=="target" then old=nil self:Cancel(item) end
            auraState(s,item,cache,now,old)
            if item.gear and old and old.worn~=s.worn then self:Cancel(item) dirty=true end
        else
            cooldown(s,item,cache,now)
            if old and item.kind=="item" and s.location~=old.location then
                self:Cancel(item) s.rebound=true dirty=true
            end
            if s.slot then count=count+1 slots[count]=item end
            -- A bar page change invalidates slot-based procs, not the
            -- spellbook cooldown for the same tracked spell.
            if map and item.kind=="spell" then s.remapped=true end
        end
        self.states[item]=s
        if self.centers[item] then self:CheckCenter(item,s,now) end
        if old and not s.rebound and s.worn==old.worn then
            if old.hold and old.hold>now then s.hold=old.hold end
            self:Transition(item,old,s,now)
        end
        if not old or s.pending or s.present~=old.present or s.ends~=old.ends or s.total~=old.total
            or s.count~=old.count or s.icon~=old.icon or s.hold~=old.hold or s.proc~=old.proc
            or s.valid~=old.valid or s.far~=old.far or s.unusable~=old.unusable or s.power~=old.power then dirty=true end
        if s.ends then
            schedule(s.ends)
            if isAura then
                self.due[item.kind]=math.min(self.due[item.kind] or s.ends,s.ends)
                if not s.soon then schedule(s.ends-item.seconds) end
            elseif cache.warnAt[item] and not s.soon then schedule(s.ends-cache.warnAt[item])
            end
        end
        if s.hold and s.hold>now then schedule(s.hold) end
    end
    for i=count+1,previous do slots[i]=nil end
    self.ranged=count>0
    if dirty then self:Render(now) else self:Tick(now) end
    frame:SetScript("OnUpdate",(self.nextDue or self.ranged) and update or nil)
end
local watch={"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST",
    "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED","PLAYER_AURAS_CHANGED",
    "UNIT_AURA","UNIT_HEALTH","BAG_UPDATE","BAG_UPDATE_COOLDOWN","UNIT_INVENTORY_CHANGED",
    "SPELLS_CHANGED","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","UPDATE_BONUS_ACTIONBAR",
    "UPDATE_SHAPESHIFT_FORMS","ACTIONBAR_UPDATE_USABLE","ACTIONBAR_UPDATE_COOLDOWN","SPELL_UPDATE_COOLDOWN",
    "DISPLAY_SIZE_CHANGED"}
-- Layout-only changes keep cooldown edges, proc identity and aura history.
-- Refresh context only if a new filter or a pending combat timeout needs it.
function A:SaveDisplay()
    self:Store()
    if not self.running then return end
    local hostile,mount
    for _,item in ipairs(self.items) do
        local g=self.db.groups[item.group]
        if g.mount then mount=true end
        if (item.view or g.view)==7 then hostile=true end
    end
    local changed=hostile~=self.need.hostile or mount~=self.need.mount
    if hostile~=self.need.hostile then
        if hostile then frame:RegisterEvent("UNIT_FACTION") frame:RegisterEvent("UNIT_FLAGS")
        else frame:UnregisterEvent("UNIT_FACTION") frame:UnregisterEvent("UNIT_FLAGS") end
    end
    self.need.hostile,self.need.mount=hostile,mount
    if not hostile then self.hostile=nil end
    if not mount then self.mounted=nil end
    if changed or self.leftCombat or next(self.centers) then self:Refresh("layout") else self:Render(GetTime()) end
end
function A:Reset(suspend)
    frame:UnregisterAllEvents()
    frame:SetScript("OnUpdate",nil)
    self:Clear()
    self.items,self.need,self.states,self.cache,self.due={},{},{},{},{}
    self.running,self.nextDue,self.ranged=nil,nil,nil
    self.mounted,self.hostile,self.delayDue=nil,nil,nil
    if suspend or not self.db.enabled then self.leftCombat=nil end
    self.cache.warnAt={}
    self.rangeItems={}
    self:UpdateTeam(suspend)
    if not self.db.enabled then
        DFUI_Libs.libdebuff:Stop("SkillAlerts")
        return
    end
    local wanted={ids={},worn={},slots={},count=0,buff={},debuff={},target={}}
    self.wanted=wanted
    for _,item in ipairs(self.db.items) do
        if not item.hidden and not item.team then
            table.insert(self.items,item)
            self.need[item.kind]=true
            local g=self.db.groups[item.group]
            if g.mount then self.need.mount=true end
            if (item.view or g.view)==7 then self.need.hostile=true end
            if self:IsAura(item) then
                if item.name then
                    local names=wanted[item.kind]
                    -- A manually linked trinket expects its exact aura name.
                    if not item.gear then names[item.name]=true
                    elseif not names[item.name] then names[item.name]=item end
                end
            else
                for _,rule in ipairs(item.rules) do
                    if rule.trigger=="soon" then self.cache.warnAt[item]=item.seconds or 5 end
                end
            end
            if item.gear then
                self.need.item,wanted.scanEquipment,wanted.worn[item.gear]=true,true,true
            elseif item.equipSlot then
                wanted.slots[item.equipSlot]=true
            elseif item.kind=="item" and not wanted.ids[item.id] then
                wanted.scanEquipment,wanted.ids[item.id]=true,true
                wanted.count=wanted.count+1
            end
            if item.kind=="spell" and M.reactiveSpell(item.name,true) and not M.reactiveSpell(item.name) then
                self.need.buff=true
                wanted.buff[M.shadowTrance]=true
            end
        end
    end
    for id,info in pairs(self.auraInfo) do
        if info.linked then
            local name=self:AuraSource(id).name
            if wanted.buff[name]==true then linkBuffs(wanted,name,info.linked) end
        end
    end
    self:SortByLayout(self.items,false)
    -- Subscribe before the HUD so target changes publish the new snapshot first.
    if self.need.target then DFUI_Libs.libdebuff:Start("SkillAlerts")
    else DFUI_Libs.libdebuff:Stop("SkillAlerts") end
    if not self.items[1] then
        if self.db.seeded then frame:RegisterEvent("SPELLS_CHANGED") frame:RegisterEvent("PLAYER_ENTERING_WORLD") end
        return
    end
    for _,ev in ipairs(watch) do frame:RegisterEvent(ev) end
    if self.need.hostile then frame:RegisterEvent("UNIT_FACTION") frame:RegisterEvent("UNIT_FLAGS") end
    if suspend or UnitIsDeadOrGhost("player") then return end
    self.running=true
    self.combat=UnitAffectingCombat("player")
    if self.combat then self.leftCombat=nil end
    self:Refresh()
end
frame:SetScript("OnEvent",function()
    local ev=event
    if ev=="SPELLS_CHANGED" and not A.leaving and A:SyncLearned() then
        A:Reset()
    elseif ev=="PLAYER_DEAD" or ev=="PLAYER_LEAVING_WORLD" then
        A.leaving=ev=="PLAYER_LEAVING_WORLD"
        if ev=="PLAYER_DEAD" then DFUI_Libs.libunitscan.PlayerLife(A,ev) end
        A:Reset(true)
    elseif ev=="PLAYER_ENTERING_WORLD" or ev=="PLAYER_ALIVE" or ev=="PLAYER_UNGHOST" then
        A.leaving=nil
        if ev=="PLAYER_ENTERING_WORLD" then A:SyncLearned() end
        DFUI_Libs.libunitscan.PlayerLife(A,ev)
        A:Reset()
    elseif ev=="PLAYER_REGEN_ENABLED" or ev=="PLAYER_REGEN_DISABLED" then
        A.combat=ev=="PLAYER_REGEN_DISABLED"
        if A.combat then
            A.leftCombat,A.delayDue=nil,nil
            -- The editor and driver may receive this event in either order.
            -- Retire synthetic timers before processing any real cooldown edge.
            if A.moving then A:Move(false) end
        else A.leftCombat=GetTime() end
        if A.running then A:Refresh("combat") end
    elseif ev=="UNIT_AURA" then
        if arg1=="target" or arg1=="player" then A:Refresh(arg1) end
    elseif ev=="UNIT_HEALTH" then
        if arg1=="player" and not A.running and not A.leaving and not UnitIsDeadOrGhost("player")
            and not DFUI_Libs.libunitscan.PendingDeath(A,"player") and (UnitHealth("player") or 0)>0 then
            A:Reset()
        elseif arg1=="target" and (A.need.target or A.need.hostile) then
            local dead=UnitIsDeadOrGhost("target")
            if dead~=A.deadTarget then A.deadTarget=dead A:Refresh("PLAYER_TARGET_CHANGED") end
        end
    elseif (ev=="UNIT_FACTION" or ev=="UNIT_FLAGS") and arg1~="target" and arg1~="player" then return
    elseif ev~="UNIT_INVENTORY_CHANGED" or arg1=="player" then A:Refresh(ev) end
end)
function A:Init()
    local saved=type(DFUI_CharacterDB)=="table" and DFUI_CharacterDB.skillAlerts
    self.db=self:ReadLayout(saved)
    self.scan=DFUI_Libs.libtipscan:GetScanner("skillAlerts")
    DFUI.Tweaks:RegisterCommand("/dfalerts","DFUISKILLALERTS",function() A:Open() end)
    if self.db.enabled then self:SyncLearned() end
    self:Reset()
    self:RefreshShortcut()
end
DFUI.Tweaks:Login(function() A:Init() end)
