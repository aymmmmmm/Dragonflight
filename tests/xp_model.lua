-- Standalone read-only replay. Launch from an isolated addon copy with Lua 5.0.3.
DFUI={}
local time=100
function GetTime() return time end
dofile(arg[1] or "modules/xprep/xpmodel.lua")
local X=assert(DFUI.XPTracker)
local passed,failed=0,0
local function check(tag,fn)
    time=100
    local ok,msg=pcall(fn)
    if ok then
        passed=passed+1
        print("PASS",tag)
    else
        failed=failed+1
        print("FAIL",tag,msg)
    end
end
local function eq(a,b,where)
    assert(a==b, (where or "check").." expected "..tostring(b).." got "..tostring(a))
end
local function init(value)
    local s={}
    X.Sample(s,35,value or 980,1000,false,false)
    eq(s.earned,0,"initial earnings")
    return s
end

check("session: idle refresh, duplicate, non-gain read ahead, grouped XP",function()
    local s=init(100)
    X.Sample(s,35,150,1000,false,false)
    X.Sample(s,35,150,1000,true,false)
    X.Sample(s,35,150,1000,true,false)
    eq(s.earned,50,"first")
    X.Sample(s,35,350,1000,true,false)
    X.Sample(s,35,350,1000,false,false)
    eq(s.earned,250,"sum")
end)
check("session: temporary invalid reads do not move the anchor",function()
    local s=init(200)
    X.Sample(s,35,nil,1000,true,false)
    X.Sample(s,35,0,0,true,false)
    X.Sample(s,35,-1,1000,true,false)
    X.Sample(s,35,1200,1000,true,false)
    X.Sample(s,35,200,900,true,false)
    X.Sample(s,35,300,1000,true,false)
    eq(s.earned,100)
end)
check("session: pre-login sample with no XP cap",function()
    local s={}
    X.Sample(s,35,0,0,false,false)
    X.Sample(s,35,600,1000,true,false)
    eq(s.earned,0)
end)
check("session: stable real-time rate, reload reset, no division by zero",function()
    local s={left=20575}
    X.Sample(s,35,37362,67100,false,false)
    local elapsed,rate,minutes=X.Clock(s)
    eq(elapsed,0) eq(rate,0) eq(minutes,nil)
    X.Sample(s,35,46525,67100,true,false)
    eq(s.earned,9163)
    time=time+9163*3600/7944
    elapsed,rate,minutes=X.Clock(s)
    eq(math.floor(rate+.5),7944,"XP per hour")
    eq(minutes,156,"ETA minutes")
    time=10
    elapsed,rate,minutes=X.Clock(s)
    eq(elapsed,0) eq(rate,0) eq(minutes,nil)
end)
check("number and percentages: example and task preview",function()
    eq(X.Number(46525),"46,525")
    eq(X.Number(123456789),"123,456,789")
    eq(X.Percent(46525,67100),"69.3%")
    eq(X.Percent(20575,67100),"30.7%")
    eq(X.Percent(92816,67100),"138.3%")
    eq(X.Percent(55125,67100),"82.2%")
end)
check("solo kills: full, partial, expired, task turn-in, boundary",function()
    local k,base=X.Kills(35,20575,92816)
    eq(k,54) eq(base,220)
    eq(X.Kills(35,20575,nil),94)
    eq(X.Kills(35,20575,-1),94)
    eq(X.Kills(35,20575,440),93)
    eq(X.Kills(35,11975,92816),32)
    eq(X.Kills(35,385,385),1)
    eq(X.Kills(35,386,385),2)
    eq(X.Kills(35,0,440),0)
    eq(X.Kills(35,-1,440),0)
end)
check("solo kills: compare with explicit simulation using rested bar length",function()
    local n=0
    for _,level in ipairs({1,10,35,59}) do
        local base=45+5*level
        for _,remaining in ipairs({1,base-1,base,base+1,base*2,base*2+1,base*4+3,10000}) do
            for _,rest in ipairs({0,2,base*2-2,base*2,base*2+2,base*4,40000}) do
                local left,bonus,kills=remaining,rest*3/7,0
                while left>0 do
                    local extra=math.min(base*.75,bonus)
                    left,bonus,kills=left-base-extra,bonus-extra,kills+1
                end
                eq(X.Kills(level,remaining,rest),kills)
                n=n+1
            end
        end
    end
    eq(n,224)
end)

check("OCTO 37: full rest, hand-in, slow, exhausted, war and restricted kills",function()
    eq(X.Kills(37,73746,85613),184)
    eq(X.Kills(37,71646,85613),179)
    eq(X.Kills(37,73746,85613,{slow=true}),367)
    eq(X.Kills(37,71646,85613,{slow=true}),357)
    eq(X.Kills(37,73746,85613,{slow=true,exhausted=true}),642)
    eq(X.Kills(37,73746,85613,{exhausted=true}),321)
    eq(X.Kills(37,73746,85613,{war=true}),160)
    local both={war=true,slow=true}
    local count,each,tentative=X.Kills(37,73746,85613,both)
    eq(count,319) eq(each,132.25) eq(tentative,true)
    eq(X.Kills(37,71331,85613,both),309)
    eq(X.Kills(37,73746,0,both),558)
    eq(X.Kills(37,73746,85613,{war=true,slow=true,exhausted=true}),558)
    eq(X.Kills(37,73746,85613,{war=true,slow=true,hero=true}),nil)
    local measured={normal=132,total=231}
    count,each,tentative=X.Kills(37,73746,85613,both,1.75,measured)
    eq(count,320) eq(each,132) eq(tentative,false)
    eq(X.Kills(37,71331,85613,both,1.75,measured),309)
    eq(X.Kills(37,363,231,both,1.75,measured),2)
    eq(X.Kills(37,73746,85613,{hero=true}),nil)
    eq(X.Kills(58,335,0,{hero=true}),1)
    eq(X.Kills(37,73746,85613,{brew=true}),nil)
    eq(X.Kills(37,73746,85613,{boar=true}),nil)
    eq(X.Kills(1,400,0,{lunatic=true}),nil)
    eq(X.Kills(37,73746,85613,{},2),161)
end)
check("OCTO spellbook: active spells, no activation spells, XP by source",function()
    local spells={{"Slow & Steady",50017},{"War Mode",50029}}
    GetSpellName=function(i) if spells[i] then return spells[i][1],"",spells[i][2] end end
    eq(X.RefreshModes(),false)
    spells={{"龟速模式"},{"Exhaustion"}}
    eq(X.RefreshModes(),true)
    eq(X.QuestReward(2100,37),2100)
    eq(X.Kills(37,73746,85613),642)
    spells={{"localized",50008}}
    eq(X.RefreshModes(),true)
    eq(X.QuestReward(2100,37),2415)
    table.insert(spells,{"localized",50000})
    X.RefreshModes()
    eq(X.QuestReward(6500,37),7475)
    IsInInstance=function() return true,"party" end
    X.RefreshModes()
    eq(X.QuestReward(6500,37),6500)
    eq(X.Kills(37,73746,85613),367)
    IsInInstance=nil
    spells={{"localized",50071}}
    X.RefreshModes()
    eq(X.QuestReward(2100,37),0)
    spells={{"localized",57846}}
    X.RefreshModes()
    eq(X.QuestReward(2100,37),nil)
    eq(X.QuestReward(0,37),0)
    eq(X.QuestReward(2100,58),2100)
    spells={}
    X.RefreshModes()
    GetSpellName=nil
end)
check("OCTO net pace: count losses once and do not predict a level on a net loss",function()
    local s=init(700)
    s.slow,s.left=true,400
    X.Sample(s,35,600,1000,true,"resample")
    X.Sample(s,35,600,1000,true)
    eq(s.lost,100) eq(X.Net(s),-100)
    time=time+60
    local elapsed,rate,eta=X.Clock(s)
    eq(rate,0) eq(eta,nil)
    X.Sample(s,35,800,1000,true)
    s.left=200
    elapsed,rate,eta=X.Clock(s)
    eq(X.Net(s),100) eq(rate,6000) eq(eta,2)
end)
check("OCTO death: accept a settled drop, keep earnings and count next gain",function()
    local s=init(700)
    s.slow=true
    eq(X.Sample(s,35,650,1000,true),false)
    eq(X.Sample(s,35,650,1000,true,"resample"),true)
    eq(s.earned,0)
    X.Sample(s,35,760,1000,true)
    eq(s.earned,110)
    eq(X.Sample(s,35,30,1000,true),false)
    X.Sample(s,36,30,1200,true)
    eq(s.earned,380)
end)

-- L = level event, V = XP rolls over, C = XP cap updates.
-- Slash-separated groups occur in one frame. Grouped letters change together.
-- A final consistent XP event, same-frame duplicates and follow-up gains
-- must never account for an already-consumed level again.
local function run(seq,old,xp,hitCap)
    local s=init(old)
    local level,value,cap=35,old,1000
    if hitCap then
        value=1000
        X.Sample(s,35,value,cap,true,false)
    end
    local expected=1000-old+xp
    for event in string.gfind(seq,"[^/]+") do
        local l=string.find(event,"L")~=nil
        local v=string.find(event,"V")~=nil
        local c=string.find(event,"C")~=nil
        if l then level=36 end
        if v then value=xp end
        if c then cap=1200 end
        X.Sample(s,level,value,cap,not l,l)
        assert((s.earned or 0)<=expected, "transient inflation "..tostring(s.earned).." after "..event)
    end
    X.Sample(s,36,xp,1200,true,false)
    X.Sample(s,36,xp,1200,true,false)
    X.Sample(s,36,xp,1200,false,true)
    eq(s.earned,expected,"rollover")
    eq(s.level,36,"level")
    X.Sample(s,36,xp+20,1200,true,false)
    eq(s.earned,expected+20,"next kill")
end
for _,seq in ipairs({"L/V/C","L/C/V","V/L/C","V/C/L","C/L/V","C/V/L",
                       "LV/C","LC/V","VC/L","L/VC","V/LC","C/LV","LVC"}) do
    check("rollover "..seq,function() run(seq,980,30,false) end)
    check("exact cap before rollover "..seq,function() run(seq,980,0,true) end)
end
check("rollover: large reward moves current value above previous value",function()
    run("L/VC",100,150,false)
end)
check("rollover: XP at exact boundary without separate old cap event",function()
    run("VC/L",980,0,false)
end)
check("rollover: two levels in sequence",function()
    local s=init(900)
    X.Sample(s,36,20,1200,true,false)
    X.Sample(s,36,1120,1200,true,false)
    eq(s.earned,1220)
    X.Sample(s,37,1120,1200,false,true)
    X.Sample(s,37,80,1400,true,false)
    eq(s.earned,1380)
end)
check("rollover: cap reverts briefly after confirmed increase",function()
    local s=init()
    X.Sample(s,36,30,1200,true,false)
    X.Sample(s,35,980,1000,true,false)
    X.Sample(s,36,60,1200,true,false)
    eq(s.earned,80)
end)
check("rollover: new level and cap arrive several seconds before XP",function()
    local s=init()
    X.Sample(s,36,980,1200,false,true)
    X.Sample(s,36,980,1200,true,"wait")
    eq(s.earned,0)
    X.Sample(s,36,980,1200,true,"resample")
    X.Sample(s,36,30,1200,true)
    eq(s.earned,50)
    X.Sample(s,36,400,1200,true)
    eq(s.earned,420)
end)
check("rollover: same XP one full level later",function()
    local s=init()
    X.Sample(s,36,980,1200,true,"resample")
    X.Sample(s,36,1050,1200,true)
    eq(s.earned,1070)
end)
print("XP model",passed,"passed",failed,"failed")
assert(failed==0,"XP model mismatch")
