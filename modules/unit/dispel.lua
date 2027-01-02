-- Recipient selection for 1.12. The HUD never casts during refresh.
local D,U,R=DFUI.Dispel,DFUI_Libs.libunitscan,DFUI.Raid
local L=DFUI.L
DFUI:NewDefaults("Dispel",{
    enabled={true},
    solo={true,"checkbox",nil,nil,"驱散助手",1,"单人时显示驱散按钮"},
    party={true,"checkbox",nil,nil,"驱散助手",2,"小队时显示驱散按钮"},
    raid={true,"checkbox",nil,nil,"驱散助手",3,"团队时显示驱散条"},
    scale={1,"slider",{.7,1.5,.05},nil,"驱散助手",4,"驱散条缩放"}
})
BINDING_NAME_DFUI_DISPEL=L("驱散下一位成员")

local function message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100"..L("驱散助手").."|r  "..text)
end
local function alive(u)
    return UnitExists(u) and not UnitIsDeadOrGhost(u) and (UnitHealth(u) or 0)>0
        and (not UnitIsPlayer(u) or UnitIsConnected(u))
end
local function ally(u)
    return alive(u) and UnitCanAssist("player",u) and not UnitCanAttack("player",u)
        and not (UnitIsCharmed and UnitIsCharmed(u))
end
local function findSpell(id,pet)
    local names=D.names[id]
    local localName=DFUI_Libs.libcast.SpellInfo(id)
    local slot,book
    if pet then
        if not UnitExists("pet") or not BOOKTYPE_PET then return end
        book=BOOKTYPE_PET
        for i=1,64 do
            local name=GetSpellName(i,book)
            if not name then break end
            if name==localName or name==names[1] or name==names[2] then slot=i end
        end
    else
        local spells=DFUI_Libs.libspell
        slot=localName and spells:GetSpellIndex(localName) or spells:GetSpellIndex(names[1])
        if not slot and names[2]~=names[1] then slot=spells:GetSpellIndex(names[2]) end
        book=BOOKTYPE_SPELL
    end
    if not slot then return end
    local name,rank=GetSpellName(slot,book)
    if not name or name=="" or name~=localName and name~=names[1] and name~=names[2] then return end
    local icon=GetSpellTexture(slot,book)
    return {id=id,slot=slot,book=book,name=name,rank=rank,icon=icon,pet=pet,schools={}}
end
function D:Book()
    self.cures,self.primary={},nil
    local _,class=UnitClass("player")
    self.class=class
    local spells=self.spells[class]
    if not spells or not GetNumSpellTabs or not GetSpellName or not GetSpellTexture then return end
    for _,spec in ipairs(spells) do
        local ability=findSpell(spec[1],class=="WARLOCK")
        if ability then
            self.primary=self.primary or ability
            for j=2,table.getn(spec) do
                local kind=spec[j]
                ability.schools[kind]=true
                if not self.cures[kind] then self.cures[kind]=ability end
            end
        end
    end
end

local normalized={}
for kind,meta in pairs(D.school) do
    normalized[kind]=kind
    normalized[L(meta[1])]=kind
    normalized[meta[1]]=kind
end
local function normalize(kind)
    return normalized[kind]
end
local function named(value,pair)
    return value and (value==pair[1] or value==pair[2])
end
local function zone()
    return GetRealZoneText and GetRealZoneText() or ""
end
local function hostile(u)
    return UnitExists(u) and not UnitIsPlayer(u) and not UnitIsDeadOrGhost(u)
        and UnitCanAttack("player",u) and UnitAffectingCombat(u) and UnitName(u)
end
local function remember(n)
    if n then D.engaged[n]=true end
end
local function encounter()
    local z=zone()
    if D.zone~=z or not UnitAffectingCombat("player") then D.engaged={} end
    D.zone=z
    remember(hostile("target"))
    local count=GetNumRaidMembers()
    local prefix=count>0 and "raid" or "party"
    if count==0 then count=GetNumPartyMembers() end
    for i=1,count do remember(hostile(prefix..i.."target")) end
end
local function custom()
    local saved=DFUI_CharacterDB and DFUI_CharacterDB.dispelRules
    return type(saved)=="table" and type(saved[D.zone])=="table" and saved[D.zone]
end
local function instance(rule)
    if named(D.zone,rule.zone) then return true end
    return rule.id==26180 and (D.zone=="安其拉神殿" or D.zone=="安其拉神廟" or D.zone=="Temple of Ahn'Qiraj")
end
D.levels={first=1,second=2,third=3}
local function policy(a)
    local blocked,first
    for _,rule in ipairs(D.encounters) do
        if a.id==rule.id then blocked=true
        elseif not a.id and instance(rule) and a.kind==rule.kind
            and (named(a.name,rule.effect) or not a.name)
            and (named(a.caster,rule.boss) or D.engaged[rule.boss[1]] or D.engaged[rule.boss[2]]) then
            blocked=true
        end
    end
    if a.id and D.priority[a.id] or not a.id and (a.name==L("冰霜新星") or a.name=="Frost Nova") then first=1 end
    local db=custom()
    if db then
        for boss,rules in pairs(db) do
            if type(rules)=="table" and (D.engaged[boss] or a.caster==boss) then
                -- Never let a more specific priority mask a name-based protection.
                local id,name=rules[a.id],rules[a.name]
                if id=="block" or name=="block" then return true end
                local x,y=D.levels[id],D.levels[name]
                if x and (not first or x<first) then first=x end
                if y and (not first or y<first) then first=y end
            end
        end
    end
    return blocked,first
end
local function fallbackName(unit,i)
    local tip=DFUI_Libs.libtipscan:GetScanner("Dispel")
    tip:SetUnitDebuff(unit,i)
    local name=tip:GetLine(1)
    if name and name~="" then return name end
end
local function playerEnd(texture)
    if not GetPlayerBuff or not GetPlayerBuffTexture or not GetPlayerBuffTimeLeft then return end
    local slot
    for i=0,31 do
        local n=GetPlayerBuff(i,"HARMFUL")
        if not n or n<0 then break end
        if GetPlayerBuffTexture(n)==texture then
            if slot then return end
            slot=n
        end
    end
    local left=slot and GetPlayerBuffTimeLeft(slot)
    if left and left>0 then return GetTime()+left end
end
local function read(unit)
    local list={}
    local extended=C_UnitAuras and C_UnitAuras.UnitAura
    for i=1,40 do
        local tex,stacks,kind,id,name,ends,source
        if i<=16 then tex,stacks,kind,id=UnitDebuff(unit,i)
        else
            -- Some clients expose additional slots. Only probe when 16 were populated.
            local ok
            ok,tex,stacks,kind,id=pcall(UnitDebuff,unit,i)
            if not ok then break end
        end
        if type(id)~="number" or id<=0 then id=nil end
        if extended then
            local ok,n,icon,count,school,duration,expires,caster=pcall(extended,unit,i,"HARMFUL")
            if ok and type(n)=="string" and n~="" and (not tex or icon==tex) then
                name,tex,stacks,kind=n,icon,count,school or kind
                if type(expires)=="number" and expires>0 then ends=expires end
                if type(caster)=="string" then
                    local valid,who=pcall(hostile,caster)
                    if valid then source=who end
                end
            elseif not ok then extended=nil end
        end
        if not tex then break end
        kind=normalize(kind)
        if kind then
            name=name or id and DFUI_Libs.libcast.SpellInfo(id) or fallbackName(unit,i)
            if not ends and UnitIsUnit("player",unit) then ends=playerEnd(tex) end
            if not ends and i<=16 and DFUI_Libs.libdebuff.started and unit=="target" then
                local effect,_,icon,_,_,_,remaining=DFUI_Libs.libdebuff:UnitDebuff(unit,i)
                if name and effect==name and icon==tex and remaining and remaining>0 then ends=GetTime()+remaining end
            end
            table.insert(list,{id=id,name=name,texture=tex,count=stacks,kind=kind,ends=ends,caster=source})
        end
    end
    return list
end
local function range(u,ability)
    if UnitIsUnit(u,"player") and not ability.pet then return end
    if UnitIsVisible and not UnitIsVisible(u) then return "超出距离" end
    local f=C_Spell and C_Spell.IsSpellInRange or IsSpellInRange
    if type(f)=="function" then
        local ok,near=pcall(f,ability.name,u)
        if ok and (near==false or near==0) then return "超出距离" end
        if ok and (near==true or near==1) then return end
    end
    if ability.pet then return nil,true end
    local _,status=R:RangeAlpha(u)
    if status=="far" then return "超出距离" end
    return nil,status~="near"
end
local function choose(u,list,index,previous)
    local locks,urgent
    for _,a in ipairs(list) do
        local block,priority=policy(a)
        if block then
            locks=locks or {}
            locks[a.kind]=a
        end
        if priority then
            urgent=urgent or {}
            urgent[a]=priority
        end
    end
    local aura,spell,weight
    for _,a in ipairs(list) do
        local ability=D.cures[a.kind]
        local protected
        if ability and locks then
            for k in pairs(ability.schools) do
                if locks[k] then protected=locks[k] break end
            end
        end
        -- Ranks 1..3 precede normal, out of range, protected and unsupported.
        local w=not ability and 7 or protected and 6 or urgent and urgent[a] or 4
        if not weight or w<weight then
            weight,spell,aura=w,ability,protected or a
        end
    end
    if not aura then return end
    local reason=weight==7 and "无法驱散" or weight==6 and "禁止驱散" or nil
    local unknown,group
    if not reason then reason,unknown=range(u,spell) end
    local hp=(UnitHealth(u) or 0)/math.max(1,UnitHealthMax(u) or 0)
    if D.mode=="raid" then local _,_,g=GetRaidRosterInfo(index) group=g end
    local rank=reason=="超出距离" and 5 or weight
    -- A pressed button can retain its row across many updates. Never edit it.
    if previous and previous.aura==aura and previous.ability==spell and previous.priority==(weight<=3)
        and previous.reason==reason and previous.unknown==unknown and previous.hp==hp
        and previous.group==group and previous.weight==rank then
        return previous
    end
    return {unit=u,index=index,all=list,ability=spell,aura=aura,priority=weight<=3,
        reason=reason,unknown=unknown,hp=hp,group=group,weight=rank}
end
local function earlier(a,b)
    if a.weight~=b.weight then return a.weight<b.weight end
    if a.hp~=b.hp then return a.hp<b.hp end
    return a.index<b.index
end
local function mode()
    if GetNumRaidMembers()>0 then return "raid" end
    if GetNumPartyMembers()>0 then return "party" end
    return "solo"
end
local function permitted()
    if not D.live or D.away or not next(D.cures) or not DFUI.tempDB.Dispel[mode()] then return end
    if R.preview or R.editorMuted or U.PendingDeath(D,"player") or not alive("player") then return end
    if D.class=="WARLOCK" and not alive("pet") then return end
    return true
end
local function entry(unit,index,force,old,previous)
    if not ally(unit) then return end
    local name,guid=UnitName(unit),U:Guid(unit)
    if not name or name=="" or name==UNKNOWNOBJECT then return end
    local c=not force and old and old.name==name and old.guid==guid and old
    local list=c and c.list or read(unit)
    if not UnitExists(unit) or UnitName(unit)~=name or U:Guid(unit)~=guid then return end
    if not c then c={name=name,guid=guid,list=list} end
    if list[1] then
        if previous and (previous.all~=list or previous.serial~=D.serial or previous.index~=index
            or previous.name~=name or previous.guid~=guid) then previous=nil end
        local row=choose(unit,list,index,previous)
        if row then
            if row~=previous then row.guid,row.name,row.serial=guid,name,D.serial end
            return c,row
        end
    end
    return c
end
-- Publish both indexes together. Keep only empty scratch maps between events.
local spareCache,spareByUnit={},{}
function D:Rebuild(force,dirty)
    local rows,cache,byUnit={},spareCache,spareByUnit
    local nowMode=mode()
    if nowMode~=self.mode then self.page=1 self.serial=self.serial+1 force=true end
    self.mode=nowMode
    if permitted() then
        if force or dirty or not self.engaged or not self.zone then encounter() end
        local function add(unit,index)
            local changed=force or dirty and (unit==dirty or UnitIsUnit(unit,dirty))
            local previous=D.mode=="raid" and D.byUnit and D.byUnit[unit]
            local c,row=entry(unit,index,changed,D.cache[unit],previous)
            cache[unit]=c
            if row then table.insert(rows,row) byUnit[unit]=row end
        end
        if self.mode=="raid" then
            for i=1,math.min(40,GetNumRaidMembers()) do add("raid"..i,i) end
        else
            add("player",0)
            if self.mode=="party" then
                for i=1,math.min(4,GetNumPartyMembers()) do add("party"..i,i) end
            elseif UnitExists("target") and not UnitIsUnit("target","player") then add("target",1) end
        end
    end
    table.sort(rows,earlier)
    spareCache,spareByUnit=self.cache,self.byUnit or {}
    self.cache,self.rows,self.byUnit=cache,rows,byUnit
    for unit in pairs(spareCache) do spareCache[unit]=nil end
    for unit in pairs(spareByUnit) do spareByUnit[unit]=nil end
    self.first=rows[1] and not rows[1].reason and rows[1] or nil
    self:Paint()
end
function D:Refresh(force,dirty)
    if self.busy then self.pending=true return end
    self.busy=true
    local ok,err=pcall(self.Rebuild,self,force,dirty)
    self.busy=nil
    if not ok then
        spareCache,spareByUnit={},{}
        self.first=nil
        self.rows,self.byUnit,self.cache={},{},{}
        pcall(self.Paint,self)
        self.serial=self.serial+1
        DFUI:ReportError("Dispel",err)
    end
end

-- Snapshot the actual recipient and effect, never a position in the sorted list.
function D.Same(a,b)
    if not a or not b then return false end
    return a.serial==b.serial and a.index==b.index and a.unit==b.unit and a.name==b.name
        and a.guid==b.guid and a.ability==b.ability and a.reason==b.reason
        and a.aura.id==b.aura.id and a.aura.name==b.aura.name
        and a.aura.kind==b.aura.kind and a.aura.texture==b.aura.texture
end
local function valid(row)
    if not row or row.reason or D.mode~=mode() or not permitted()
        or SpellIsTargeting() or CursorHasItem() then return false end
    local a,u=row.ability,row.unit
    if not a or D.cures[row.aura.kind]~=a then return false end
    local name,rank=GetSpellName(a.slot,a.book)
    if name~=a.name or rank~=a.rank then return false end
    encounter()
    local _,current=entry(u,row.index,true)
    if not D.Same(row,current) then return false end
    return not SpellIsTargeting() and not CursorHasItem() and ally(u) and UnitName(u)==row.name
        and U:Guid(u)==row.guid and row.serial==D.serial
end
local function vanilla(row)
    -- Stock 1.12 interprets CastSpellByName's second argument as self-cast.
    -- Select only on a user action. Never aim a pre-existing spell cursor.
    local u,a=row.unit,row.ability
    local swap=not UnitIsUnit("target",u)
    if swap and u=="target" then return false end
    local hadTarget=UnitExists("target")
    local function send()
        if swap then TargetUnit(u) end
        if not UnitIsUnit("target",u) or not valid(row) or not UnitIsUnit("target",u) then return false end
        CastSpell(a.slot,a.book)
        if SpellIsTargeting() then
            if UnitIsUnit("target",u) and UnitName(u)==row.name and U:Guid(u)==row.guid then
                SpellTargetUnit(u)
            end
            if SpellIsTargeting() then SpellStopTargeting() return false end
        end
        return true
    end
    D.aiming=true
    local ok,did=pcall(send)
    if swap and UnitIsUnit("target",u) then
        if hadTarget then pcall(TargetLastTarget) else pcall(ClearTarget) end
    end
    D.aiming=nil
    if not ok then error(did) end
    return did
end
local function dispatch(row)
    if not valid(row) then return false end
    local a=row.ability
    if SUPERWOW_VERSION and type(SetMouseoverUnit)=="function" and not a.pet then
        local spell=a.name..(a.rank and a.rank~="" and "("..a.rank..")" or "")
        return R:SubmitDispel({spell=spell,unit=row.unit,name=a.name,rank=a.rank},function() return valid(row) end)
    end
    if C_Spell and type(C_Spell.CastAtUnit)=="function" and not a.pet then
        return C_Spell.CastAtUnit(a.name,row.unit)~=false
    end
    return vanilla(row)
end
function D:Activate(row,quick)
    if self.sending or self.busy or not self.live then return end
    if not row or row.reason then
        message(L(row and row.reason or "暂无可驱散目标"))
        return
    end
    self.sending=true
    self:Refresh(true)
    local current=self.byUnit[row.unit]
    if quick then current=self.first end
    local ok,sent=true,false
    if self.Same(row,current) then ok,sent=pcall(dispatch,row) end
    self.sending=nil
    if not ok then DFUI:ReportError("Dispel cast",sent)
    elseif not sent then message(L("目标或减益已变化，请重新确认。")) end
    self:Refresh(true)
    return ok and sent
end
function D:CastNext()
    if self.live then return self:Activate(self.first,true) end
end

local function clear()
    D.serial=D.serial+1
    D.engaged={}
    D.page=1
end
-- Commit a moved rule in one refresh. Invalidate any held button first.
function D:WriteRule(old,new)
    if type(DFUI_CharacterDB)~="table" then _G.DFUI_CharacterDB={} end
    if type(DFUI_CharacterDB.dispelRules)~="table" then DFUI_CharacterDB.dispelRules={} end
    local db=DFUI_CharacterDB.dispelRules
    if old then
        local z=db[old.zone]
        local r=type(z)=="table" and z[old.boss]
        if type(r)=="table" then
            r[old.key]=nil
            if not next(r) then z[old.boss]=nil end
            if not next(z) then db[old.zone]=nil end
        end
    end
    if new then
        if type(db[new.zone])~="table" then db[new.zone]={} end
        local z=db[new.zone]
        if type(z[new.boss])~="table" then z[new.boss]={} end
        z[new.boss][new.key]=new.mode
    end
    self.serial=self.serial+1
    self:Refresh(true)
end
-- The running 1.12 client may still index only the files present at startup.
-- A missing editor must never turn a management command into a cast.
local function managerReady()
    if D.CreateManagerEntry and D.ToggleManager then return true end
    message(L("驱散管理面板未加载，请完全退出游戏后重新启动。"))
end
local function configure(msg)
    if not DFUI_CharacterDB then _G.DFUI_CharacterDB={} end
    if not msg or msg=="" then D:CastNext() return end
    if msg=="ui" then
        if managerReady() then D:ToggleManager() end
        return
    end
    if msg=="reset" then
        D:ResetQueuePosition()
        D.page=1 D:Refresh(true)
        return
    end
    local _,_,op,key=string.find(msg,"^(%a+)%s+(.+)$")
    local boss=UnitExists("target") and not UnitIsPlayer("target") and UnitCanAttack("player","target") and UnitName("target")
    if (D.levels[op] or op=="block" or op=="clear") and boss and zone()~="" and type(DFUI_CharacterDB)=="table" then
        key=tonumber(key) or key
        local r={zone=zone(),boss=boss,key=key,mode=op}
        D:WriteRule(op=="clear" and r,op~="clear" and r)
        if D.manager and D.manager:IsShown() then D.manager:ReloadRules() end
        message(r.zone.." / "..boss.." / "..key.."  "..(op=="clear" and "–" or
            D.levels[op] and L("优先驱散").." "..D.levels[op] or L("禁止驱散")))
        return
    end
    message("/dfdispel   •   ui   •   reset   •   first / second / third / block / clear <NPC → ID>")
end
local function onEvent()
    local e,u=event,arg1
    if D.aiming and e=="PLAYER_TARGET_CHANGED" then return end
    if e=="PLAYER_LEAVING_WORLD" then D.away=true clear() D:Refresh(true) return end
    if e=="PLAYER_ENTERING_WORLD" then D.away=nil clear() end
    if e=="SPELLS_CHANGED" or e=="LEARNED_SPELL_IN_TAB" or e=="PLAYER_ENTERING_WORLD"
        or e=="UNIT_PET" and u=="player" or e=="PET_BAR_UPDATE" and D.class=="WARLOCK" then
        D:Book()
    elseif e=="UNIT_PET" or e=="PET_BAR_UPDATE" then return end
    if not next(D.cures) and not D.rows[1] then D.deathHP=nil return end
    if e=="PLAYER_DEAD" or e=="PLAYER_ALIVE" or e=="PLAYER_UNGHOST" or e=="PLAYER_ENTERING_WORLD" then
        U.PlayerLife(D,e)
    end
    if e=="PLAYER_TARGET_CHANGED" then
        if D.mode=="solo" then D.serial=D.serial+1 end
        D:Refresh(false,"target")
    elseif e=="UNIT_AURA" or e=="PLAYER_AURAS_CHANGED" or e=="UNIT_FLAGS" then
        if e=="PLAYER_AURAS_CHANGED" then u="player" end
        D:Refresh(not u,u)
    elseif e=="UNIT_HEALTH" or e=="UNIT_MAXHEALTH" then
        if u and u~="player" and u~="pet" then
            local old=D.cache[u]
            if old and not old.list[1] and alive(u) then return end
            if not old and not UnitExists(u) then return end
        end
        D:Refresh(false)
    elseif e=="PARTY_MEMBERS_CHANGED" or e=="RAID_ROSTER_UPDATE" or e=="ZONE_CHANGED_NEW_AREA" then
        clear() D:Refresh(true)
    elseif e=="PLAYER_REGEN_ENABLED" then
        D.engaged={} D:Refresh(true)
    else D:Refresh(true) end
end
DFUI:NewMod("Dispel",2,function()
    DFUI.Tweaks:Login(function()
        D.driver=CreateFrame("Frame")
        D.live=true
        clear()
        D:Book()
        DFUI.Tweaks:RegisterCommand("/dfdispel","DFUIDISPEL",configure)

        local initial=true
        local function refresh() if not initial then D:Refresh(true) end end
        DFUI:NewCallbacks("Dispel",{solo=refresh,party=refresh,raid=refresh,scale=refresh})
        initial=nil
        for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","SPELLS_CHANGED",
            "LEARNED_SPELL_IN_TAB","UNIT_PET","PET_BAR_UPDATE","PLAYER_TARGET_CHANGED",
            "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE",
            "UNIT_AURA","PLAYER_AURAS_CHANGED","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS",
            "UNIT_NAME_UPDATE","PLAYER_REGEN_ENABLED","ZONE_CHANGED_NEW_AREA","UPDATE_BINDINGS"}) do
            D.driver:RegisterEvent(e)
        end
        D.driver:SetScript("OnEvent",onEvent)
        local scan,probe=0,0
        D.driver:SetScript("OnUpdate",function()
            if D.away then return end
            local now=GetTime()
            if D.pending or now>=scan then
                D.pending=nil
                scan=now+1
                if not next(D.cures) then
                    if D.spells[D.class] then D:Book() end
                    if not next(D.cures) then scan=now+5 return end
                end
                D:Refresh(true)
            elseif D.rows[1] and now>=probe then
                probe=now+.15
                D:Refresh(false)
            end
        end)
        D:Refresh(true)
        if managerReady() then D:CreateManagerEntry() end
        D:BindHUD()
    end)
end)
