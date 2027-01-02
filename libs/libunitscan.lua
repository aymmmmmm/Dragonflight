-- Session-only player identity. Never target, inspect, or query a remote unit.
local U={players={},npcs={},names={},platesByName={},facts={},targetGeneration=0}
DFUI_Libs.libunitscan=U
local refresh,dirty
local nextSweep=0
-- 只在本次重建中借用同名记录。旧名单不参与颜色、重名或 NPC 判断。
local previousPlayers={}

-- Use the array part for fixed-size records. Each observation still owns
-- its data, and a WHO update must never renew the lifetime of a unit fact.
-- Chat and nameplates read the existing named fields through shared views.
local TIME,CLASS=1,2
local LEVEL,PLAYER,ELITE,GUILD=2,3,4,5
local function fields(columns)
    return {__index=function(record,key)
        local slot=columns[key]
        if slot then return rawget(record,slot) end
    end}
end
local playerFields=fields({time=TIME,class=CLASS})
local factFields=fields({time=TIME,level=LEVEL,player=PLAYER,elite=ELITE,guild=GUILD})

-- Partial extensions can report a unit with no usable identity. Never
-- put different units under the same empty or null GUID.
function U.GuidValue(id)
    if type(id)=="string" and id~="" and id~="0" and not string.find(id,"^0[xX]0+$") then return id end
end
local resolving
function U.UnitExists(unit)
    local exists,id=UnitExists(unit)
    if not exists then return exists end
    if id ~= nil then id=U.GuidValue(id) end
    if not id and not resolving and type(UnitGUID)=="function" then
        -- Some clients expose the identifier only via this optional API.
        -- A compatibility wrapper can throw or ask us for the same unit.
        resolving=true
        local ok,value=pcall(UnitGUID,unit)
        resolving=nil
        if ok then id=U.GuidValue(value) end
    end
    return exists,id
end
function U:Guid(unit)
    local _,id=U.UnitExists(unit)
    return id
end

-- Optional role providers can disappear or reject a single stale slot.
-- A missing badge must not interrupt health or roster updates.
function U.GroupRole(unit)
    if type(UnitGroupRolesAssigned)=="function" then
        local ok,role=pcall(UnitGroupRolesAssigned,unit)
        if ok and type(role)=="string" then return role end
    end
end

-- PLAYER_DEAD can precede both the flag and the health delta. Keep the last
-- sample with each active consumer so dispatch order and other modules' life
-- cycles cannot change its answer. No timer or extra scanner subscription.
function U.PlayerLife(owner,e)
    if e=="PLAYER_DEAD" then
        owner.deathHP=UnitHealth("player") or 0
    elseif e=="PLAYER_ALIVE" or e=="PLAYER_UNGHOST" then
        owner.deathHP=nil
    else
        if e=="PLAYER_ENTERING_WORLD" then owner.deathHP=nil end
        return
    end
    return true
end

function U.PendingDeath(owner,unit)
    if not owner.deathHP or unit~="player" and not UnitIsUnit(unit,"player") then return end
    if UnitIsDeadOrGhost("player") then
        owner.deathHP=nil
        return true
    end
    -- Health-only recovery must still work if the client omits PLAYER_ALIVE.
    local hp=UnitHealth("player")
    if not hp or hp<=0 then owner.deathHP=0 return true end
    if hp==owner.deathHP then return true end
    owner.deathHP=nil
end

-- Chat and plates stop reading both kinds of metadata after ten minutes.
-- WHO responses can arrive for hours without a roster change or mouseover.
local function expire(self,now)
    nextSweep=now+60
    for key,info in pairs(self.facts) do
        if now-info[TIME]>=600 then self.facts[key]=nil end
    end
    for key,info in pairs(self.players) do
        if now-info[TIME]>=600 then self.players[key]=nil end
    end
    -- A timestamp is an NPC-only observation. Keep two extra sweep periods
    -- for delayed player observations. Confirmed collisions last this zone,
    -- independently of transient roster/class data.
    local target,hover=UnitName("target"),UnitName("mouseover")
    for key,seen in pairs(self.npcs) do
        if seen~=true and now-seen>=720 and key~=target and key~=hover then self.npcs[key]=nil end
    end
end

function U:Remember(name,class)
    if not name or not class then return end
    local token=DFUI_Libs.class and DFUI_Libs.class[class] or class
    if not DFUI:GetClassColor(token) then return end
    local now=GetTime()
    if now>=nextSweep then expire(self,now) end
    local old=self.players[name]
    if self.npcs[name] or (old and old[CLASS]~=token) then self.npcs[name]=true end
    local record=old or previousPlayers[name]
    if record then
        record[TIME],record[CLASS]=now,token
    else
        record=setmetatable({now,token},playerFields)
    end
    self.players[name]=record
end

function U:Observe(unit)
    if not UnitExists(unit) then return end
    local name=UnitName(unit)
    if not name then return end
    local now=GetTime()
    if now>=nextSweep then expire(self,now) end
    local player=UnitIsPlayer(unit)
    local level=UnitLevel(unit)
    if level then
        local kind=UnitClassification and UnitClassification(unit)
        if kind=="worldboss" then kind="boss" end
        local guild=player and GetGuildInfo and GetGuildInfo(unit)
        local fact=self.facts[name]
        if fact then
            fact[TIME],fact[LEVEL],fact[PLAYER],fact[ELITE],fact[GUILD]=now,level,not not player,kind,guild
        else
            self.facts[name]=setmetatable({now,level,not not player,kind,guild},factFields)
        end
    end
    if player then
        if self.npcs[name] then self.npcs[name]=true end
        local _,token=UnitClass(unit)
        self:Remember(name,token)
    elseif self.npcs[name]~=true then
        self.npcs[name]=self.players[name] and true or now
    end
end

function U:Unique(name)
    if dirty then refresh() end
    if not name or (self.names[name] or 0)>1 then return false end
    if name==UnitName("target") and name==UnitName("mouseover") and not UnitIsUnit("target","mouseover") then return false end
    return self.npcs[name]~=true
end

function U:Color(name)
    if dirty then refresh() end
    local p=self.players[name]
    if p and GetTime()-p[TIME]<600 and self:Unique(name) then return DFUI:GetClassColor(p[CLASS]) end
end

-- Store only friends seen online by this character. Never use this cache
-- for plate identity, other realms, or inferring an unknown chat sender.
function U:Friend(name,level,class,online)
    if not name or name=="" or name==UNKNOWN or not DFUI.Tweaks:SocialColorsEnabled() then return class,level end
    local db=DFUI_CharacterDB
    local records=type(db)=="table" and db.friends
    if online then
        if not class or class=="" or class==UNKNOWN or not tonumber(level) or tonumber(level)<1 then return class,level end
        if db==nil then db={} DFUI_CharacterDB=db end
        if type(db)~="table" then return class,level end
        if type(records)~="table" then records={} db.friends=records end
        local r=records[name]
        if type(r)~="table" then r={} records[name]=r end
        r.class,r.level,r.day=class,tonumber(level),date("%y-%m-%d")
    elseif type(records)=="table" then
        local r=records[name]
        if type(r)=="table" and type(r.class)=="string" and type(r.level)=="number" and type(r.day)=="string" then
            return r.class,r.level,r.day
        end
    end
    return class,level
end

local f=CreateFrame("Frame")
refresh=function(saveFriends)
    if dirty then
        dirty=nil
        f:SetScript("OnUpdate",nil)
    end
    -- 上一轮若被异常打断，也不允许把半成品当成这次的名单。
    for name in pairs(previousPlayers) do previousPlayers[name]=nil end
    U.players,previousPlayers=previousPlayers,U.players
    U:Observe("target")
    U:Observe("player")
    for i=1,GetNumRaidMembers() do U:Observe("raid"..i) end
    for i=1,GetNumPartyMembers() do U:Observe("party"..i) end
    for i=1,GetNumFriends() do
        local n,level,c,_,online=GetFriendInfo(i)
        if online and saveFriends then
            U:Friend(n,level,c,true)
        end
        if online then U:Remember(n,c) end
    end
    if IsInGuild() then
        for i=1,GetNumGuildMembers() do
            local n,_,_,_,c,_,_,_,online=GetGuildRosterInfo(i)
            if online then U:Remember(n,c) end
        end
    end
    for name in pairs(previousPlayers) do previousPlayers[name]=nil end
end

-- Group changes often arrive together. Flush early if a consumer needs the
-- new identity or an observation would otherwise be erased by the rebuild.
local function flush() refresh() end
local owners={}
function U:Start(owner,late)
    owners[owner or true]=true
    if self.started then return end
    self.started=true
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT",
        "RAID_ROSTER_UPDATE","PARTY_MEMBERS_CHANGED","FRIENDLIST_UPDATE","GUILD_ROSTER_UPDATE","WHO_LIST_UPDATE"}) do f:RegisterEvent(e) end
    if late then dirty=true f:SetScript("OnUpdate",flush) end
end
-- Chat, social rows and full plate auras keep a session-long subscription.
-- Optional bars may release only their own demand for observations.
function U:Stop(owner)
    if not owners[owner] then return end
    owners[owner]=nil
    if next(owners) then return end
    f:UnregisterAllEvents()
    f:SetScript("OnUpdate",nil)
    dirty,self.started=nil,nil
    self.players,self.npcs,self.facts,previousPlayers={},{},{},{}
end
f:SetScript("OnEvent",function()
    if event=="RAID_ROSTER_UPDATE" or event=="PARTY_MEMBERS_CHANGED" or event=="GUILD_ROSTER_UPDATE" then
        if not dirty then dirty=true f:SetScript("OnUpdate",flush) end
    elseif event=="PLAYER_LEAVING_WORLD" then
        dirty=nil
        f:SetScript("OnUpdate",nil)
    elseif event=="PLAYER_ENTERING_WORLD" or event=="FRIENDLIST_UPDATE" then
        if event=="PLAYER_ENTERING_WORLD" then
            U.npcs,U.facts,U.players,previousPlayers={},{},{},{}
        end
        refresh(true)
    else
        if dirty then refresh() end
        if event=="PLAYER_TARGET_CHANGED" then
            U.targetGeneration=U.targetGeneration+1
            U:Observe("target")
            return
        end
        if event=="UPDATE_MOUSEOVER_UNIT" then U:Observe("mouseover") return end
        if event=="WHO_LIST_UPDATE" then
            for i=1,GetNumWhoResults() do
                local n,_,_,_,c=GetWhoInfo(i)
                U:Remember(n,c)
            end
        end
    end
end)
