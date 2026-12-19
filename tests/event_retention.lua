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
fire("PLAYER_ENTERING_WORLD")
assert(U:Color("one")=="MAGE" and DFUI_CharacterDB.friends.friend.level==50)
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
