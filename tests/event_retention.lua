-- Standalone Lua 5.0.3. No game process or saved variables.
local frames,clock={},10
local function noop() end
function GetTime() return clock end
function CreateFrame()
    local f={events={}}
    function f:RegisterEvent(e) self.events[e]=true end
    function f:SetScript(k,fn) self[k]=fn end
    table.insert(frames,f)
    return f
end
local function fire(e)
    event=e
    for _,f in ipairs(frames) do if f.events[e] then f.OnEvent() end end
end
local function paint()
    for _,f in ipairs(frames) do if f.OnUpdate then f.OnUpdate() end end
end
local function size(t)
    local n=0
    for _ in pairs(t) do n=n+1 end
    return n
end
DFUI_Libs={}
DFUI={GetClassColor=function(_,token) return token end,Tweaks={SocialColorsEnabled=function() return true end}}
local who,mouseover,member="first",nil,"one"
local reads=0
function GetNumRaidMembers() return 40 end
function GetNumPartyMembers() return 0 end
function GetNumFriends() return 1 end
function GetFriendInfo() return "friend",50,"MAGE",nil,true end
function GetNumGuildMembers() return 500 end
function IsInGuild() return true end
function GetGuildRosterInfo(i)
    reads=reads+1
    return (i==1 and member or "guild"..i),nil,nil,nil,"MAGE",nil,nil,nil,true
end
function GetNumWhoResults() return 1 end
function GetWhoInfo() return who,nil,nil,nil,"PRIEST" end
function UnitExists(u) return UnitName(u)~=nil end
function UnitName(u) if u=="mouseover" then return mouseover end return u end
function UnitClass() return "Mage","MAGE" end
function UnitLevel() return 60 end
function UnitIsUnit(a,b) return a==b end
function UnitIsPlayer(u) return u~="mouseover" end
function date() return "26-12-18" end
dofile("libs/libunitscan.lua")
local U=DFUI_Libs.libunitscan
U:Start()
fire("PLAYER_ENTERING_WORLD")
assert(U:Color("one")=="MAGE" and DFUI_CharacterDB.friends.friend.level==50)
do
    local player,fact=U.players.raid1,U.facts.raid1
    local original=UnitClass
    local guild=GetGuildInfo
    function GetGuildInfo() return "OldGuild" end
    clock=clock+1
    fire("RAID_ROSTER_UPDATE")
    paint()
    assert(player==U.players.raid1 and fact==U.facts.raid1 and fact.guild=="OldGuild")
    assert(player.time==clock and fact.time==clock)
    function UnitClass(u)
        if u=="raid1" then return "Priest","PRIEST" end
        return original(u)
    end
    GetGuildInfo=guild
    fire("RAID_ROSTER_UPDATE")
    assert(U:Color("raid1")=="PRIEST" and not fact.guild,"old class or guild survived rebuild")
    U:Remember("raid1","MAGE")
    assert(not U:Unique("raid1"),"same-scan class collision was lost")
    UnitClass=original
    fire("PLAYER_ENTERING_WORLD")
    assert(U:Color("raid1")=="MAGE" and player~=U.players.raid1 and fact~=U.facts.raid1)
end
reads=0
for i=1,40 do
    member="new"..i
    fire("RAID_ROSTER_UPDATE")
    fire("PARTY_MEMBERS_CHANGED")
    fire("GUILD_ROSTER_UPDATE")
end
paint()
local scans=reads
assert(not U:Color("one") and U:Color("new40")=="MAGE")
paint()
assert(reads==scans and not frames[1].OnUpdate)
member="latest"
fire("GUILD_ROSTER_UPDATE")
assert(U:Color("latest")=="MAGE" and not U:Color("new40"))
fire("RAID_ROSTER_UPDATE")
fire("WHO_LIST_UPDATE")
paint()
assert(U:Color(who)=="PRIEST")
for i=1,2000 do mouseover="npc"..i fire("UPDATE_MOUSEOVER_UNIT") end
clock=clock+599
mouseover="recent" fire("UPDATE_MOUSEOVER_UNIT")
clock=clock+62
mouseover="other" fire("UPDATE_MOUSEOVER_UNIT")
assert(U.facts.recent and U.facts.other)
local stale=size(U.facts)
U:Remember("npc1","MAGE")
assert(not U:Unique("npc1") and not U:Color("npc1"))
member="after-load"
fire("RAID_ROSTER_UPDATE")
fire("PLAYER_ENTERING_WORLD")
paint()
assert(not frames[1].OnUpdate and U:Color(member)=="MAGE" and not U.npcs.npc1)
local last=reads
fire("GUILD_ROSTER_UPDATE")
fire("PLAYER_LEAVING_WORLD")
paint()
assert(last==reads and not frames[1].OnUpdate)
print("Roster reads / remaining facts",scans,stale)

local messages=0
DEFAULT_CHAT_FRAME={AddMessage=function() messages=messages+1 end}
SlashCmdList={}
seterrorhandler=noop
function DFUI:GetInfoOrCons(key) assert(key=="name") return "Dragonflight" end
dofile("core/error.lua")
local errors=DFUI.errors
for i=1,1000 do errors._handler("different error "..i) end
local before=messages
for i=1,20 do errors._handler("repeated") end
assert(messages-before==3 and table.getn(errors.list)==50 and errors.list[50].n==20)
local function counts()
    for i=1,40 do
        local name,value=debug.getupvalue(errors._handler,i)
        if name=="error_counts" then return size(value) end
    end
    error("throttling state not found")
end
local retained=counts()
errors.Clear()
print("Throttle keys before and after clear",retained,counts())
assert(scans==500 and stale==2 and retained<=128 and counts()==0)
if arg and arg[2]=="soak" then
    local function longVisit()
        fire("PLAYER_ENTERING_WORLD")
        local watched=size(U.players)
        mouseover="ambiguous-npc" fire("UPDATE_MOUSEOVER_UNIT")
        U:Remember(mouseover,"MAGE")
        assert(not U:Unique(mouseover))
        collectgarbage(0)
        local start=gcinfo()
        for i=1,25000 do
            clock=clock+1
            who="player"..i
            fire("WHO_LIST_UPDATE")
        end
        collectgarbage(0)
        local changed=size(U.players)
        local cutoff="player24999"
        assert(U:Color(cutoff)=="PRIEST")
        assert(not frames[1].OnUpdate and not U:Color("player1") and not U.players.player1)
        print("WHO-visit",watched,changed,start,(gcinfo()))
        assert(not U:Unique(mouseover),"expired metadata revived a mixed identity")
        assert(changed<=661,"expired WHO player records were retained")
        assert(U.facts[mouseover]==nil,"no fact expiry during WHO-only traffic")
        for _,e in ipairs({"RAID_ROSTER_UPDATE","PARTY_MEMBERS_CHANGED","GUILD_ROSTER_UPDATE","FRIENDLIST_UPDATE"}) do
            fire(e)
            paint()
            assert(not U:Unique(mouseover),"roster change revived a mixed identity")
        end
        for i=1,25000 do
            clock=clock+1
            mouseover="fresh-npc"..i
            fire("UPDATE_MOUSEOVER_UNIT")
        end
        assert(size(U.npcs)<=781 and U.npcs[mouseover] and not U.npcs["fresh-npc1"])
        mouseover="ambiguous-npc"
        assert(not U:Unique(mouseover),"NPC expiry revived a mixed identity")
        fire("PLAYER_ENTERING_WORLD")
        assert(U:Unique(mouseover))
    end
    longVisit()
    -- Watch references in addition to heap size. Allocator rounding alone
    -- cannot tell whether previous zone data is still reachable.
    local weak=setmetatable({},{__mode="v"})
    local warm,final
    for round=1,25 do
        fire("PLAYER_ENTERING_WORLD")
        for i=1,1000 do
            mouseover="zone"..round.."npc"..i
            fire("UPDATE_MOUSEOVER_UNIT")
        end
        for i=1,200 do errors._handler("zone"..round.." error "..i) end
        assert(counts()==128 and table.getn(errors.list)==50)
        weak[1],weak[2],weak[3]=U.facts,U.players,U.npcs
        weak[4],weak[5]=U.facts[mouseover],errors.list[50]
        assert(size(weak)==5,"missing reference before zone change")
        for i=1,20 do fire("RAID_ROSTER_UPDATE") end
        fire("PLAYER_LEAVING_WORLD")
        mouseover=nil
        clock=clock+1
        fire("PLAYER_ENTERING_WORLD")
        errors.Clear()
        collectgarbage(0)
        assert(not next(weak) and not frames[1].OnUpdate and counts()==0)
        final=gcinfo()
        if round==2 then warm=final end
    end
    print("PASS: 25 zone cycles, 25000 identities, 5000 errors, no old references, KiB",warm,final)
end
print("PASS: burst coalescing, same-frame reads, WHO ordering, cache expiry, name ambiguity and error throttling")
