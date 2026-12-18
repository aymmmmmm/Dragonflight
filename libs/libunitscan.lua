-- Session-only player identity. Never target, inspect, or query a remote unit.
local U={players={},npcs={},names={},platesByName={},facts={}}
DFUI_Libs.libunitscan=U
local refresh,dirty
local nextSweep=0

function U:Guid(unit)
    local ok,id=UnitExists(unit)
    if ok and type(id)=="string" and id~="" then return id end
end

function U:Remember(name,class)
    if not name or not class then return end
    local token=(DFUI_Libs.class or {})[class] or class
    if not DFUI:GetClassColor(token) then return end
    local old=self.players[name]
    if old and old.class~=token then self.npcs[name]=true end
    self.players[name]={class=token,time=GetTime()}
end

function U:Observe(unit)
    if not UnitExists(unit) then return end
    local name=UnitName(unit)
    if not name then return end
    local now=GetTime()
    -- Both chat and plates stop using these details after ten minutes.
    -- Keep NPC collision evidence separate until the next world entry.
    if now>=nextSweep then
        nextSweep=now+60
        for key,info in pairs(self.facts) do
            if now-info.time>=600 then self.facts[key]=nil end
        end
    end
    local player=UnitIsPlayer(unit)
    local level=UnitLevel(unit)
    if level then
        local kind=UnitClassification and UnitClassification(unit)
        if kind=="worldboss" then kind="boss" end
        self.facts[name]={level=level,player=not not player,elite=kind,
            guild=player and GetGuildInfo and GetGuildInfo(unit),time=now}
    end
    if player then
        local _,token=UnitClass(unit)
        self:Remember(name,token)
    else self.npcs[name]=true end
end

function U:Unique(name)
    if dirty then refresh() end
    if not name or (self.names[name] or 0)>1 then return false end
    if name==UnitName("target") and name==UnitName("mouseover") and not UnitIsUnit("target","mouseover") then return false end
    return not (self.npcs[name] and self.players[name])
end

function U:Color(name)
    if dirty then refresh() end
    local p=self.players[name]
    if p and GetTime()-p.time<600 and self:Unique(name) then return DFUI:GetClassColor(p.class) end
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
    U.players={}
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
end

-- Group changes often arrive together. Flush early if a consumer needs the
-- new identity or an observation would otherwise be erased by the rebuild.
local function flush() refresh() end
for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT",
    "RAID_ROSTER_UPDATE","PARTY_MEMBERS_CHANGED","FRIENDLIST_UPDATE","GUILD_ROSTER_UPDATE","WHO_LIST_UPDATE"}) do f:RegisterEvent(e) end
f:SetScript("OnEvent",function()
    if event=="RAID_ROSTER_UPDATE" or event=="PARTY_MEMBERS_CHANGED" or event=="GUILD_ROSTER_UPDATE" then
        if not dirty then dirty=true f:SetScript("OnUpdate",flush) end
    elseif event=="PLAYER_LEAVING_WORLD" then
        dirty=nil
        f:SetScript("OnUpdate",nil)
    elseif event=="PLAYER_ENTERING_WORLD" or event=="FRIENDLIST_UPDATE" then
        if event=="PLAYER_ENTERING_WORLD" then U.npcs={} U.facts={} end
        refresh(true)
    else
        if dirty then refresh() end
        if event=="PLAYER_TARGET_CHANGED" then U:Observe("target") return end
        if event=="UPDATE_MOUSEOVER_UNIT" then U:Observe("mouseover") return end
        if event=="WHO_LIST_UPDATE" then
            for i=1,GetNumWhoResults() do
                local n,_,_,_,c=GetWhoInfo(i)
                U:Remember(n,c)
            end
        end
    end
end)
