-- Lua 5.0.3. Only simulated frames, unit tokens and time, no client or saved data.
local now,frames=100,{}
local function noop() end
function GetTime() return now end
function GetRealmName() return "Fixture" end
function GetLocale() return arg[1] or "zhCN" end
function CreateFrame()
    local f={scripts={},events={}}
    table.insert(frames,f)
    function f:SetScript(k,v) self.scripts[k]=v end
    function f:GetScript(k) return self.scripts[k] end
    function f:RegisterEvent(k) self.events[k]=true end
    function f:SetWidth(x) self.w=x end
    function f:SetHeight(x) self.h=x end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:SetVertexColor(...) self.rgb=arg end
    function f:Hide() self.hidden=true end
    function f:Show() self.hidden=nil end
    f.CreateTexture=CreateFrame
    f.SetTexture,f.SetTexCoord,f.SetPoint,f.SetAlpha,f.ClearAllPoints=noop,noop,noop,noop,noop
    return f
end
DFUI={GetEnv=function() return _G end}
DFUI_Libs={libtipscan={GetScanner=noop}}
local dead,reads=true,0
function UnitExists(u) return u=="player" or u=="raid1" end
function UnitName(u) reads=reads+1 return u end
function UnitIsDeadOrGhost() return dead end
function GetNumPartyMembers() return 0 end
function GetNumRaidMembers() return 0 end
dofile("libs/libunitscan.lua")
dofile("libs/libpredict.lua")
local lib=DFUI_Libs.libpredict
lib:Start()
local function send(ev,u)
    event,arg1=ev,u
    for _,f in ipairs(frames) do
        if f.events[ev] then this=f f.scripts.OnEvent() end
    end
end
reads=0
for i=1,1000 do send("UNIT_HEALTH","raid1") end
local idleReads=reads
lib:Ress("player","raid1")
send("UNIT_HEALTH","raid1")
assert(lib:UnitHasIncomingResurrection("raid1"))
dead=false
send("UNIT_HEALTH","raid1")
assert(not lib:HasAny())
dead=true
lib:Ress("player","raid1")
send("RAID_ROSTER_UPDATE")
assert(not lib:HasAny())
do
    -- Exercise expiry when using the receiver without a presentation layer.
    dead=false
    reads=0
    for i=1,1000 do
        assert(lib:UnitGetIncomingHeals("raid1")==0 and not lib:UnitHasIncomingResurrection("raid1"))
    end
    local empty=reads
    for i=1,500 do lib:Heal("expired","old"..i,100,1000) end
    now=now+30
    lib:Heal("player","raid1",200,2000)
    lib:Heal("other","raid1",300,3000)
    reads=0
    assert(lib:UnitGetIncomingHeals("raid1")==500)
    local single=reads
    lib:HealStop("player")
    assert(lib:UnitGetIncomingHeals("raid1")==300)
    lib:HealStop("other")
    lib:Ress("player","raid1")
    lib:RessStop("player")
    print("Idle / active name reads, leftover predictions",empty,single,lib:HasAny())
    assert(not lib:HasAny() and empty==0 and single==1)
    dead=true
end
function DFUI:GetInfoOrCons(key)
    assert(key=="tex")
    return "Interface\\AddOns\\Dragonflight\\media\\tex\\"
end
dofile("core/statusbar.lua")
local pump=frames[table.getn(frames)]
local bar=CreateStatusBar(nil,100,10,{pulse=false,cutout=false})
bar.max=1000
local function tick(dt)
    now=now+dt
    if pump.scripts.OnUpdate then pump.scripts.OnUpdate() end
end
bar:SetValue(900,true)
tick(.016)
local wakes=0
for i=1,1000 do
    bar:SetValue(900,true)
    if pump.scripts.OnUpdate then wakes=wakes+1 end
    tick(.016)
end
bar:SetValue(401)
for i=1,1200 do tick(1/60) end
print("Idle name reads",idleReads,"idle wakes",wakes,"animation stopped",not pump.scripts.OnUpdate,"remaining",math.abs(bar.val_-401))
assert(not pump.scripts.OnUpdate and bar.val_==401)
assert(idleReads==0 and wakes==0)
for _,fps in ipairs({30,60,144,240}) do
    bar:SetValue(997)
    tick(1/fps)
    assert(bar.val_>401 and bar.val_<997)
    for i=1,fps*6 do tick(1/fps) end
    assert(not pump.scripts.OnUpdate and bar.val_==997)
    bar:SetValue(0)
    for i=1,fps*6 do tick(1/fps) end
    assert(not pump.scripts.OnUpdate and bar.val_==0)
    bar:SetValue(401,true)
end
bar.max=0 bar:SetValue(401,true)
assert(bar.fill.w==0)
bar.max=802 bar:SetValue(401,true)
assert(bar.fill.w==50)
bar:SetValue(120)
tick(.016)
bar:SetBarAnimation(false)
assert(bar.val_==120)
tick(1)
assert(not pump.scripts.OnUpdate)
bar:SetBarAnimation(true)
bar:SetValue(700)
tick(.016)
bar:SetValue(300,true)
tick(.016)
assert(bar.val_==300 and not pump.scripts.OnUpdate)
do
    local hp=CreateStatusBar(nil,100,10,{barAnim=true,pulse=true,cutout=true})
    hp.max=100 hp:SetFillColor(.2,.3,.4,.8)
    hp:SetValue(80,true)
    hp:SetValue(15)
    local damage=frames[table.getn(frames)]
    hp:SetValue(65)
    tick(.02)
    assert(hp.val==65 and damage._inUse and not damage.hidden and hp.fill.rgb[1]>.2,
        "same-frame recovery lost damage feedback")
    for i=1,200 do tick(.02) end
    assert(hp.val_==65 and not pump.scripts.OnUpdate and damage.hidden)
end
local pulse=CreateStatusBar(nil,100,10,{barAnim=false,pulse=true,cutout=false})
pulse.max=100
pulse:SetFillColor(.2,.3,.4,.8)
pulse:SetValue(100,true)
pulse:SetValue(40)
tick(.02)
assert(pulse.fill.rgb[1]>.2)
pulse:SetPulseAnimation(false)
tick(.016)
assert(not pump.scripts.OnUpdate and pulse.fill.rgb[1]==.2 and pulse.fill.rgb[4]==.8)
do
    local b=CreateStatusBar(nil,100,10,{barAnim=true,pulse=true,cutout=true})
    b.max=100 b:SetValue(100,true)
    b:SetValue(60)
    local trail=frames[table.getn(frames)]
    function trail:SetAlpha(v) self.alpha=v end
    tick(.02)
    assert(b.val_>60 and trail._inUse and trail.alpha>0 and trail.alpha<1)
    -- Target changed, but the new unit has the same health and maximum.
    b:SuppressCutout()
    b:SetValue(60)
    assert(b.val_==60 and b.fill.rgb[1]==b.baseColor[1] and trail.hidden,
        "old target animation survived a same-health target switch")
    tick(.016)
    assert(not pump.scripts.OnUpdate)
    tick(.2)
    b:SetValue(45)
    assert(trail._inUse and not trail.hidden)
    assert(trail.alpha==1,"reused cutout invisible at the new target's first hit")
    tick(.016)
    b:SetValue(45,true)
    assert(b.val_==45 and trail.hidden,"same-value instant update ignored")
    tick(.016)
    assert(not pump.scripts.OnUpdate)
    b:SetValue(40)
    assert(trail._inUse and trail.alpha==1)
    tick(.05)
    assert(trail.alpha>0 and trail.alpha<1)
    tick(.31)
    assert(not trail._inUse and trail.hidden)
    b:SetValue(15) b:SetValue(65)
    assert(trail._inUse and not trail.hidden and trail.alpha==1,"expired cutout stayed transparent until OnUpdate")
    b:SetValue(65,true)
    tick(.016)
    assert(not pump.scripts.OnUpdate)
    print("PASS: cutout visible on reuse after rebind, reset and expiry")
end
for _,opts in ipairs({{barAnim=false,pulse=true,cutout=false},{barAnim=false,pulse=false,cutout=true}}) do
    local b=CreateStatusBar(nil,100,10,opts)
    b.max=100 b:SetValue(100,true) b:SetValue(70)
    assert(pump.scripts.OnUpdate)
    tick(.08) tick(.3)
    assert(not pump.scripts.OnUpdate and b.val_==70)
end
do
    local b=CreateStatusBar(nil,100,10,{barAnim=false,pulse=false,cutout=true})
    b.max=1000 b:SetValue(1000,true)
    local base=table.getn(frames)
    for i=1,500 do b:SetValue(1000-i) end
    local added=table.getn(frames)-base
    print("Same-frame consecutive drops",500,"trail textures",added)
    assert(added==1 and frames[base+1].w==50 and b.fill.w==50)
    b:SetValue(800) b:SetValue(700)
    assert(table.getn(frames)==base+2,"a heal must break the consecutive damage span")
    tick(.016)
    b:SetValue(600)
    assert(table.getn(frames)==base+3,"a later frame must fade separately")
    b:SetCutoutAnimation(false)
    tick(.016)
    assert(not pump.scripts.OnUpdate)
    for i=1,3 do assert(frames[base+i].hidden) end
end
-- Alternating heals and hits may repeat the same lost range before a draw.
-- Keep the most recent span open for additional damage and fade each earlier
-- range with its original intensity. Do not grow the pool per repeated hit.
do
    local b=CreateStatusBar(nil,100,10,{barAnim=false,pulse=true,cutout=true})
    b.max=1000 b:SetValue(800,true)
    local base=table.getn(frames)
    local function burst(n)
        for i=1,n do
            b:SetValue(650)
            b:SetValue(150)
            assert(b.val==150 and b.val_==150)
            b:SetValue(800)
        end
    end
    burst(500)
    local added=table.getn(frames)-base
    print("Same-frame healed drops",500,"trail textures",added)
    assert(added<=2,"identical healed damage allocated a texture per hit")
    assert(b.val==800 and b.val_==800 and b.fill.w==80 and pump.scripts.OnUpdate)
    for i=1,added do
        local trail=frames[base+i]
        assert(trail._inUse and math.abs(trail.w-65)<.001)
        function trail:SetAlpha(v) self.alpha=v end
    end
    tick(0)
    b:SetValue(150)
    local separate=frames[table.getn(frames)]
    assert(table.getn(frames)==base+added+1,"same clock on a new frame must keep a separate fade")
    b:SetValue(100)
    assert(math.abs(separate.w-70)<.001)
    tick(.15)
    local strongest=0
    for i=1,added do strongest=math.max(strongest,frames[base+i].alpha) end
    assert(strongest>.99 and strongest<=1,"identical hits lost their combined opacity")
    tick(.3)
    assert(not pump.scripts.OnUpdate)
    for i=1,added+1 do assert(frames[base+i].hidden and not frames[base+i]._inUse) end
    for i=1,20 do
        b:SetValue(800,true)
        burst(50)
        tick(.31)
    end
    assert(table.getn(frames)==base+added+1 and not pump.scripts.OnUpdate)
end
do
    local b=CreateStatusBar(nil,100,10,{barAnim=false,pulse=false,cutout=true})
    b.max=1000 b:SetValue(1000,true)
    local base=table.getn(frames)
    for i=1,200 do
        b:SetValue(500) b:SetValue(900) b:SetValue(700) b:SetValue(1000)
    end
    local added=table.getn(frames)-base
    assert(added<=3,"interleaved damage ranges grew the texture pool")
    local half,fifth=false,false
    for i=1,added do
        local w=frames[base+i].w
        if math.abs(w-50)<.001 then half=true elseif math.abs(w-20)<.001 then fifth=true end
    end
    assert(half and fifth,"distinct drops after healing must remain visible")
    b:SetValue(1000,true)
    tick(.01)
    assert(not pump.scripts.OnUpdate)
    -- Equal endpoints alone do not imply equal geometry or appearance.
    for i=1,4 do
        b:SetCutoutColor(i/4,0,0,1)
        b:SetValue(600) b:SetValue(1000)
    end
    assert(table.getn(frames)==base+4 and frames[base+1].rgb[1]==.25)
    b:SuppressCutout()
    tick(.01)
    assert(not pump.scripts.OnUpdate)
    for i=1,4 do assert(frames[base+i].hidden) end
end
-- Optional long replay. Count objects and check drain, without a host-speed threshold.
if arg and arg[2]=="soak" then
    local b=CreateStatusBar(nil,100,10,{barAnim=true,pulse=true,cutout=true})
    b.max=1000
    local start=table.getn(frames)
    local function minute()
        for i=1,3600 do
            local offset=math.mod(i-1,100)
            if offset==0 then b:SetValue(1000,true) end
            for j=1,6 do b:SetValue(1000-6*offset-j) end
            tick(1/60)
        end
        for i=1,360 do tick(1/60) end
        assert(not pump.scripts.OnUpdate and b.val_==400)
        for i=start+1,table.getn(frames) do
            assert(frames[i].hidden and not frames[i]._inUse)
        end
        collectgarbage()
        return table.getn(frames)-start,gcinfo()
    end
    -- 0.3 s at 60 Hz spans 18 intervals. The next hit can arrive just
    -- before the tick that releases the oldest texture due to rounding.
    local limit=math.ceil(b.cutoutDuration*60)+1
    local warm,initial=minute()
    local current,heap=warm,initial
    local peak=warm
    for i=2,10 do
        current,heap=minute()
        peak=math.max(peak,current)
    end
    print("Soak: 216000 drops, warm/final textures and collected KiB",warm,current,initial,heap)
    assert(peak<=limit,"texture count exceeded the active fade window")
end
print("PASS: health idle, resurrection, roster removal, animation completion, caps, toggles, pulse and cutout")
