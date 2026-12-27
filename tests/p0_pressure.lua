-- Lua 5.0.3. Long session with new attackers, group replacements and unique log details.
local now,ally=100,"First"
DFUI={NewDefaults=function() end}
function GetLocale() return arg[1] or "zhCN" end
function GetTime() return now end
function GetNumRaidMembers() return 0 end
function GetNumPartyMembers() return 1 end
function UnitName(u) return u=="player" and "Hero" or u=="party1" and ally or nil end
function UnitExists(u) return UnitName(u)~=nil end
function UnitClass(u) return "Class",u=="player" and "MAGE" or "PRIEST" end
function UnitAffectingCombat() return true end
local function size(t)
    local n=0
    for _ in pairs(t) do n=n+1 end
    return n
end
dofile("data/preset_locale.lua")
dofile("data/ui_locale.lua")
dofile("modules/meter/model.lua")
local M=DFUI.Meter
function M:ClearThreat() self.threat={} end
M:Roster()
M:Reset()
local function burst(start,stop)
    for i=start,stop do
        now=now+.01
        M:Record("damage","Hero","Mob"..i,"Spell"..i,5)
        M:Record("damage","Enemy","Hero","Source"..i,3)
        M:Record("damage","Enemy","Pet"..i.." (Hero)","PetDamage",1)
        if math.mod(i,4)==0 then
            ally="Friend"..i
            M:Roster()
            M:Record("damage",ally,"Boss","Hit",2)
            M:Record("damage","Boss",ally,"Claw",3)
            M:Record("death",nil,ally)
        end
    end
    collectgarbage(0)
    return gcinfo()
end
local function verify(s,n)
    local rows,damage=M:Rows(s,"damage")
    local enemies,total=M:Rows(s,"enemy")
    local detail,hero=M:Rows(s,"dps","Hero")
    local deaths,dead=M:Rows(s,"deaths")
    local _,taken=M:Rows(s,"taken","Hero")
    assert(total==damage and damage==n*5+n/2 and hero==n*5 and taken==n*4 and dead==n/4)
    assert(s.stats.damage.Hero.details.Spell1==5)
    assert(s.stats.enemy.Mob1.value==5 and s.stats.damage.Friend4.value==2)
    assert(s.stats.damage.Friend4.class=="PRIEST" and not M.classes.Friend4)
    for _,r in ipairs(rows) do
        local _,v=M:Rows(s,"damage",r.name)
        assert(v==r.value,"drill-down must sum to its parent")
    end
    assert(table.getn(enemies)<=1025 and table.getn(rows)<=514 and table.getn(deaths)<=513)
    assert(table.getn(detail)<=257)
end
local warm=burst(1,8000)
local heap=burst(8001,24000)
print("KiB, classes, last hits, dead, enemies, spell details",warm,heap,size(M.classes),
      size(M.lastHit),size(M.dead),size(M.overall.stats.enemy),size(M.overall.stats.damage.Hero.details))
assert(size(M.classes)==2 and size(M.lastHit)<=2 and size(M.dead)<=1,"departed names retained")
verify(M.current,24000)
verify(M.overall,24000)
assert(heap-warm<128,"retained storage must level off after warm-up")
local weak=setmetatable({M.current,M.overall},{__mode="v"})
M.windows={{scope=M.current,selected="Hero"}}
for i=1,14 do
    M:Finish(now)
    now=now+1
    M:Record("damage","Hero","Boss","Bolt",2)
end
collectgarbage(0)
assert(not weak[1] and weak[2] and table.getn(M.history)==10 and M.windows[1].scope=="current")
M:Reset()
collectgarbage(0)
assert(not next(weak) and not next(M.history) and not next(M.current.stats) and not next(M.overall.stats))
print("PASS: 90000 combat events, bounded session, exact totals, classes and expired segment release")
