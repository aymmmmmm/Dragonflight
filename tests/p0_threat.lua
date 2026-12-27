-- UDTS v4 replies do not echo a target or a sequence number.
DFUI_Libs={}
function CreateFrame() return {SetScript=function() end} end
dofile("libs/libunitscan.lua")
local now,name,guid,party,dead,external,visible,sent,M,w
function GetTime() return now end
function UnitExists() return name~=nil,guid end
function UnitName() return name end
function UnitIsUnit(a,b) return a==b or (a=="mouseover" and b=="target") end
function UnitCanAttack() return true end
function UnitAffectingCombat() return true end
function UnitIsDeadOrGhost() return dead end
function GetNumPartyMembers() return party end
function GetNumRaidMembers() return 0 end
function IsAddOnLoaded(key) return key=="TWThreat" and external end
function SendAddonMessage(prefix,msg,channel)
    assert(prefix=="TWT_UDTSv4" and msg=="limit=40" and channel=="PARTY")
    assert(not external)
    sent=sent+1
end
local function setup(passive)
    now,name,guid,party,dead,external,visible,sent=10,"Wolf",nil,1,false,passive,true,0
    local function shown() return visible end
    w={frame={IsVisible=shown,IsShown=shown},cfg={mode="threat"}}
    M={members={Hero="Hero"},events={},windows={w},Draw=function(self) w.drawn=self.threat.Hero end}
    DFUI={Meter=M,NewMod=function() end}
    dofile("modules/meter/threat.lua")
    dofile("modules/meter/main.lua")
    M:ClearThreat()
end
local function poll(dt) now=now+(dt or 0) M:Poll(now) end
local function target(n,g)
    name,guid=n,g
    M:OnEvent("PLAYER_TARGET_CHANGED")
    assert(not next(M.threat) and not w.drawn)
end
local function reply(v)
    M:OnEvent("CHAT_MSG_ADDON","","TWTv4=Hero:1:"..v..":100:1;#TMTv1=irrelevant")
end
local function value(expected)
    assert((M.threat.Hero and M.threat.Hero.value)==expected,"wanted "..tostring(expected).." at "..now)
end
local failed=0
local function check(label,fn,passive)
    setup(passive)
    local ok,msg=pcall(fn)
    if ok then print("PASS",label) else failed=failed+1 print("FAIL",label,msg) end
end
check("one outstanding request, reject unsolicited duplicate and malformed rows",function()
    poll()
    poll(.55)
    assert(sent==1)
    M:Reply("TWTv4=malformed")
    M:Reply("TWTv4=Hero:1:foo:0:1;")
    value()
    M:Reply("TWTv4=Hero:1:99:10:1;broken;")
    M:Reply("TWTv4=Hero:1:99:10:1;Hero:0:101:10:0;")
    M:Reply("NotTWTv4=Hero:1:99:10:1;")
    M:Reply("TWTv4=Hero:1:99:10:1;#TWTv4=Hero:0:88:10:0;")
    value()
    reply(10)
    value(10)
    reply(12)
    value(10)
    poll(2.1)
    value()
end)
check("two previous samples replayed in reverse order after switching",function()
    poll() reply(100)
    poll(.55) reply(125)
    value(125)
    target("Boar") poll(.55)
    reply(125) reply(100)
    value()
    reply(150)
    value(150)
end)
check("a repeated sample is still recent after the next distinct one",function()
    for _,v in ipairs({10,11,12,13,10,14}) do
        poll(.51)
        reply(v)
        value(v)
    end
    target("Boar")
    poll(.51)
    reply(10)
    value()
    -- The second 10 could be another copy of query 1 (2.04s). 14 can
    -- belong to query 5. Query 6 may still be in flight at the switch.
    assert(sent==6)
    reply(199)
    value()
    poll(.01)
    assert(sent==7)
    reply(200)
    value(200)
end)
check("a fast sample can be duplicated after its two second display lifetime",function()
    poll() reply(10)
    target("Boar")
    poll(.51) reply(21)
    poll(.51) reply(22)
    poll(.51) reply(23)
    poll(.51)
    reply(10)
    value(23)
    reply(24)
    value(24)
    assert(sent==5)
end)
check("a duplicate plus a distinct sample still leaves the newest query exposed",function()
    poll() reply(11)
    poll(.51) reply(11) -- another copy of 1
    poll(.51) reply(12) -- actual answer to 2
    target("Boar")
    poll(.51)
    reply(13) -- the answer to 3 must not be attributed to Boar
    value()
    poll(.01)
    reply(21)
    value(21)
end)
check("new response draws before the meter timer and death clears it immediately",function()
    poll()
    M.nextTick=now+.2
    reply(11)
    now=now+.005
    M:Update()
    assert(w.drawn and w.drawn.value==11,"response held for statistics tick")
    dead=true
    M:OnEvent("UNIT_HEALTH","target")
    assert(not w.drawn and not M.target and not next(M.threat),"dead target retained old threat")
end)
check("the target can change after the reply but before its first paint",function()
    guid="first"
    poll()
    M.nextTick=now+.2
    reply(11)
    guid="second"
    now=now+.005
    M:Update()
    assert(not w.drawn and not next(M.threat),"stale GUID at paint time")
end)
check("a health event with a different live GUID clears a drawn namesake",function()
    guid="first"
    poll() reply(13) M:DrawThreat()
    M:OnEvent("UNIT_HEALTH","target")
    assert(w.drawn and w.drawn.value==13)
    guid="second"
    M:OnEvent("UNIT_HEALTH","target")
    assert(not w.drawn and not M.target and not next(M.threat),"old target until the next statistics tick")
end)
check("alias death, a late name and party departure clear the visible table immediately",function()
    poll() reply(1) M:DrawThreat()
    dead=true
    M:OnEvent("UNIT_FLAGS","party1")
    assert(w.drawn and w.drawn.value==1,"unrelated unit cleared threat")
    M:OnEvent("UNIT_FLAGS","mouseover")
    assert(not w.drawn and not M.target)
    dead=false
    poll(.6) reply(2) M:DrawThreat()
    assert(w.drawn and w.drawn.value==2)
    name="Boar"
    M:OnEvent("UNIT_NAME_UPDATE","target")
    assert(not w.drawn and not M.target)
    poll(.6) reply(3) M:DrawThreat()
    assert(w.drawn and w.drawn.value==3)
    party=0
    M:OnEvent("PARTY_MEMBERS_CHANGED")
    assert(not w.drawn and not M.target)
end)
check("no queries during transit even when the client retains the old target",function()
    function M:Finish() end
    function M:Roster() end
    poll() reply(1) M:DrawThreat()
    M:OnEvent("PLAYER_LEAVING_WORLD")
    assert(not w.drawn)
    poll(3) reply(10)
    assert(sent==1 and not next(M.threat) and not M.target)
    name="Boar"
    M:OnEvent("PLAYER_ENTERING_WORLD")
    poll() reply(20)
    assert(sent==2)
    value(20)
end)
check("first eligible query after a switch does not wait for statistics",function()
    M.nextTick=now+.2
    target("Boar","second")
    now=now+.005
    M:Update()
    assert(sent==1 and M.target=="Boar")
    reply(21)
    now=now+.005
    M:Update()
    assert(sent==1 and w.drawn and w.drawn.value==21)
    target("Wolf","third")
    now=now+.005
    M:Update()
    assert(sent==1 and not w.drawn,"switch bypassed the existing query interval")
end)
check("late first response cannot be displaced by faster later answers",function()
    poll()
    now=now+.8
    reply(1)
    for v=2,5 do
        poll(v==2 and 0 or .5)
        reply(v)
        value(v)
    end
    target("Boar")
    poll(.5)
    for v=1,5 do reply(v) value() end
    reply(200)
    value(200)
end)
check("bounded history keeps refreshed samples and expires while idle",function()
    poll()
    for v=1,4096 do reply(v) end
    value(4096)
    local bound=table.getn(M.recent)
    assert(bound>=5 and bound<=12)
    local oldest=M.recent[1].body
    M:Reply("TWTv4="..oldest)
    reply(4097)
    assert(table.getn(M.recent)==bound)
    assert(M.recent[bound-1].body==oldest,"refreshed sample was evicted")
    poll(2.05)
    assert(not next(M.recent))
    value()
end,true)
check("duplicated previous packet does not complete an unanswered request",function()
    poll() reply(100)
    poll(.55)
    target("Boar")
    poll(.55) reply(100)
    poll(.1)
    reply(101)
    value()
    assert(sent==2,"duplicate released the new target query")
    poll(.5) reply(200)
    value(200)
end)
check("empty duplicate cannot drain an unanswered request",function()
    poll() M:Reply("TWTv4=")
    poll(.55)
    target("Boar")
    poll(.55) M:Reply("TWTv4=")
    poll(.1) reply(101)
    value()
    assert(sent==2)
    poll(.5) reply(202)
    value(202)
end)
check("three old responses in every order with duplicates and two switches",function()
    for first=1,3 do
        for second=1,3 do
            if second~=first then
                setup()
                poll() poll(1.01) poll(1.01)
                target("Boar")
                for i,v in ipairs({first,second,6-first-second}) do
                    if i==2 then target("Wolf") end
                    poll(.4)
                    assert(sent==3)
                    reply(100+v) reply(100+v)
                    value()
                end
                poll(.02) reply(401)
                value(401)
                assert(sent==4)
            end
        end
    end
end)
check("duplicate drain while two older requests are still outstanding",function()
    poll()
    poll(1.05)
    target("Boar")
    poll(.55)
    reply(111) reply(111)
    poll(.1)
    reply(112)
    value()
    assert(sent==2,"one repeated sample counted as two replies")
    poll(.5) reply(222)
    value(222)
end)
check("timeout then retry on A, both packets arrive after B selected",function()
    poll()
    poll(1.05)
    assert(sent==2)
    target("Boar")
    poll(.2)
    reply(111)
    poll(.45)
    reply(112)
    value()
    poll(.55)
    reply(222)
    value(222)
end)
check("native GUID API alone can invalidate same-name replies",function()
    local native="A"
    UnitGUID=function() return native end
    poll()
    native="B"
    reply(101)
    UnitGUID=nil
    value()
    poll(.6)
    reply(102)
    value(102)
end)
check("two timed-out A queries plus a third outstanding, all three arrive on B",function()
    poll()
    poll(1.01)
    poll(1.01)
    assert(sent==3)
    target("Boar")
    poll(.01)
    reply(103)
    poll(.51) reply(101)
    value()
    poll(.51) reply(102)
    value()
    poll(.51) reply(204)
    value(204)
end)
check("idle window outlives the quarantine without dropping a fresh sample",function()
    poll()
    target("Boar")
    visible=false
    poll(5)
    visible=true
    poll(.01) reply(500)
    value(500)
end)
check("communication failures stay local and retry at the normal timeout",function()
    local send,reports=SendAddonMessage,0
    DFUI.ReportError=function() reports=reports+1 end
    SendAddonMessage=function() error("unavailable channel") end
    local ok=pcall(function() poll() poll(.6) poll(.6) end)
    SendAddonMessage=send
    assert(ok and reports==1 and sent==0,"query failure or repeating error")
    poll(.6)
    assert(sent==0)
    poll(.6)
    assert(sent==1)
    reply(321)
    value(321)
end)
for _,null in ipairs({"",0,"0","0x0000000000000000"}) do
    check("null GUID falls back to the GUID API on a target change: "..tostring(null),function()
        local native="A"
        guid=null
        UnitGUID=function() return native end
        poll()
        native="B"
        reply(101)
        UnitGUID=nil
        value()
    end)
end
check("optional GUID failure does not stop polling",function()
    UnitGUID=function() error("optional API unavailable") end
    local ok=pcall(function() poll() reply(222) end)
    UnitGUID=nil
    assert(ok and sent==1)
    value(222)
end)
check("switch while in flight, drain after next poll, delay across A-B-A",function()
    poll()
    target("Boar")
    poll(.6)
    assert(sent==1)
    reply(101)
    value()
    poll(.01)
    assert(sent==2)
    target("Wolf")
    poll(.1)
    reply(202)
    value()
    poll(.5)
    assert(sent==3)
    reply(303)
    value(303)
end)
check("old payload after fresh request, rapid same-name changes, no GUID",function()
    poll()
    reply(100)
    value(100)
    for i=1,15 do target("Wolf") poll(.01) end
    assert(sent==1)
    poll(.4)
    reply(100)
    value()
    reply(300)
    value(300)
end)
check("GUID changes between events and before a reply",function()
    guid="0x1"
    poll()
    reply(10)
    M:Draw(w)
    poll(.55)
    guid="0x2"
    reply(20)
    value()
    poll(.55)
    reply(30)
    value(30)
    guid="0x3"
    poll(.01)
    value()
end)
check("timed-out A cannot follow a faster response from B into the next B query",function()
    poll()
    target("Boar")
    poll(1.05)
    if sent>1 then reply(201) end
    poll(.55)
    reply(101)
    value()
    assert(sent==1,"querying B while A is still within the late reply window")
    poll(.01) reply(202)
    value(202)
end)
check("unanswered A eventually expires without consuming a valid B reply",function()
    poll()
    target("Boar")
    poll(1.02)
    poll(.6)
    poll(.8)
    assert(sent==1,"unassigned replies still possible")
    poll(.65)
    assert(sent==2)
    reply(202)
    value(202)
end)
check("timeout with late old request, drain unassigned packet, recover",function()
    poll()
    target("Boar")
    poll(2.1)
    assert(sent==1)
    reply(700)
    value()
    poll(.6)
    assert(sent==2)
    reply(800)
    value(800)
end)
check("one late answer never releases a longer unanswered deadline",function()
    for _,before in ipairs({false,true}) do
        setup()
        poll()
        poll(1.01)
        if before then reply(100) end
        target("Boar")
        if not before then reply(100) end
        poll(2.04)
        assert(sent==2,"released a still-ambiguous query "..tostring(before))
        reply(101)
        value()
        poll(.05)
        assert(sent==3)
        reply(200)
        value(200)
    end
end)
check("two distinct responses for one retry clear the uncertainty without waiting",function()
    poll()
    poll(1.01)
    reply(101)
    value(101)
    reply(100)
    value(101)
    target("Boar")
    poll(.55)
    assert(sent==3)
    reply(200)
    value(200)
end)
check("duplicate response on the current target cannot discharge a retry",function()
    poll()
    poll(1.01)
    reply(100) reply(100)
    target("Boar")
    poll(.55)
    assert(sent==2)
    reply(101)
    value()
    poll(.55)
    assert(sent==3)
    reply(200)
    value(200)
end)
check("first B query follows the rate limit, unresolved timeouts keep the regular tick",function()
    for _,kind in ipairs({"rate","drain","lost","hidden","passive"}) do
        setup(false)
        poll()
        local first=now
        if kind=="rate" then reply(101) end
        now=first+.125
        target("Wolf")
        M.nextTick=now+.070
        local due=kind=="rate" and 375 or kind=="lost" and 2875 or 600
        local frame=math.ceil(due/17)*17
        local pollAt,allowed,regular,released=M.Poll
        M.Poll=function(self,t)
            assert(allowed,"polled while waiting")
            return pollAt(self,t)
        end
        M.Combat=function() assert(regular,"advanced statistics") end
        M.Emphasis=function() end
        for ms=1,frame+250 do
            now=first+.125+ms/1000
            if ms==600 and kind~="lost" and kind~="rate" then reply(100) end
            if ms==frame then
                if kind=="hidden" then visible=false end
                if kind=="passive" then external=true end
            end
            if math.mod(ms,17)==0 then
                regular=now>=M.nextTick
                allowed=regular or ms==17 or (ms==frame and kind~="lost")
                local tick=M.nextTick
                M:Update()
                if not regular then assert(tick==M.nextTick) end
                -- An unresolved local timeout must still wait for a normal poll.
                if ms>=frame and (kind~="lost" or regular) then released=true end
                local waiting=not released or kind=="hidden" or kind=="passive"
                assert(sent==(waiting and 1 or 2),kind.." query at "..ms)
                assert(not w.drawn and not next(M.threat))
            end
        end
        assert(released)
    end
end)
check("late TWThreat cannot retire a local request during a same-name switch",function()
    for _,marked in ipairs({false,true}) do
        for _,pollFirst in ipairs({false,true}) do
            for _,early in ipairs({false,true}) do
                setup(false)
                if marked then guid="A" end
                poll()
                local first=now
                now=first+.125
                target("Wolf",marked and "B" or nil)
                external=true
                if pollFirst then poll() end
                if early then
                    now=first+.25
                    reply(200) -- B, possibly even before the first passive poll
                    value()
                end
                poll()
                now=first+2.25
                reply(210) -- B's switch window elapsed, A is still outstanding
                value()
                now=first+2.5
                reply(100)
                value()
                now=first+3
                reply(230)
                value(230)
                assert(sent==1)
            end
        end
    end
end)
check("passive TWThreat never queries, filters old packets and recovers",function()
    poll()
    reply(111)
    value(111)
    target("Boar")
    poll(.6)
    reply(111)
    value()
    poll(.6)
    reply(222)
    value()
    poll(.85)
    reply(222)
    value(222)
    target("Wolf")
    poll(.55)
    reply(223)
    value()
    poll(1.5)
    reply(333)
    value(333)
    poll(2.1)
    value()
    assert(sent==0)
end,true)
check("passive faster B then delayed A and rapid same-name changes",function()
    poll() reply(100)
    target("Wolf")
    poll(.2) reply(201)
    poll(.4) reply(101)
    value()
    target("Wolf")
    poll(.4) reply(301)
    poll(1.4) reply(202)
    value()
    poll(.25) reply(301)
    value(301)
    assert(sent==0)
end,true)
check("passive resumes after a long idle period at the next valid packet",function()
    poll() reply(111)
    target("Wolf")
    poll(5) reply(222)
    value(222)
    assert(sent==0)
end,true)
check("passive switch while closed still protects the next opening",function()
    visible=false
    poll() target("Boar") poll(.3)
    visible=true
    poll(.1) reply(201) reply(102)
    value()
    poll(1.61) reply(202)
    value(202)
    assert(sent==0)
end,true)
check("multiple passive switches between polls restart at the last event",function()
    poll() reply(111)
    target("Boar")
    now=now+1.9
    target("Wolf")
    poll(.2) reply(202)
    value()
    poll(1.81) reply(301)
    value(301)
    assert(sent==0)
end,true)
check("dead, hidden, minimized, editing and solo never request or show data",function()
    poll()
    reply(1)
    M:Draw(w)
    dead=true
    M:Reply("TWTv4=Hero:1:99:1:1")
    value()
    poll(1)
    dead,visible=false,false
    poll(1)
    visible,w.cfg.mini=true,true
    poll(1)
    w.cfg.mini,M.editing=false,w
    poll(1)
    M.editing,party=nil,0
    poll(1)
    reply(1)
    assert(sent==1 and not next(M.threat))
end)
check("repeated switches and empty valid bodies recover without stale rows",function()
    poll()
    reply(11)
    for i=1,2000 do
        target("Wolf","0x"..i)
        poll(.001)
        reply(11)
        value()
    end
    poll(2.1)
    reply(12)
    poll(.6)
    reply(12)
    value(12)
    poll(.6)
    M:Reply("TWTv4=#TMTv1=test")
    assert(sent<12)
    value()
end)
check("duplicate just before a switch cannot acknowledge a pending query",function()
    for _,empty in ipairs({false,true}) do
        setup()
        local function same()
            if empty then M:Reply("TWTv4=") else reply(10) end
        end
        poll() same()
        poll(.51) same()
        target("Boar")
        poll(.51)
        reply(11)
        value()
        assert(sent==2,"duplicate allowed a new query")
        poll(.05)
        reply(200)
        value(200)
    end
end)
check("steady threat remains visible and does not slow normal polling",function()
    for v=1,200 do
        poll(.51)
        reply(100)
        value(100)
        assert(sent==v)
        assert(not M.timeouts or table.getn(M.timeouts)<=6)
    end
    for v=201,212 do
        poll(.51)
        reply(v)
        value(v)
        assert(sent==v)
    end
    target("Boar")
    poll(.51)
    -- Distinct answers arriving at the polling rate can all be shifted by
    -- a request. A delayed last response is indistinguishable until drained.
    assert(sent==212,"unresolved replies were skipped")
    reply(213)
    value()
    poll(2.50)
    assert(sent==213,"wait exceeded the last possible delivery")
    reply(312)
    value(312)
end)
check("delayed unique answers stay with their query across target changes and lost packets",function()
    -- The oracle knows each original query, but only sends a normal UDTS body.
    -- Vary both the order of replies and target changes relative to Poll.
    local seed,changes,samples,queries,delivered=239,0,0,0,0
    local function number(n)
        seed=math.mod(seed*16807,2147483647)
        return math.mod(seed,n)
    end
    for run=1,20 do
        setup()
        local generation,answers,owner=1,{},{}
        local function change()
            generation=generation+1
            changes=changes+1
            target(number(3)==0 and "Boar" or "Wolf",number(2)==0 and ("guid"..generation) or nil)
        end
        for step=1,2000 do
            if number(43)==0 then change() end
            local prior=sent
            poll(.1)
            if sent>prior then
                queries=queries+1
                owner[sent]=generation
                if number(10)>0 then
                    local due=step+number(30)
                    answers[due]=answers[due] or {}
                    table.insert(answers[due],sent)
                end
            end
            if number(53)==0 then change() end
            for _,id in ipairs(answers[step] or {}) do
                delivered=delivered+1
                reply(id)
                local sample=M.threat.Hero
                if sample then
                    samples=samples+1
                    assert(owner[sample.value]==generation,"wrong owner at "..run.."/"..step.." answer "..id)
                end
            end
            assert(not M.timeouts or table.getn(M.timeouts)<=6)
            assert(not M.recent or table.getn(M.recent)<=12)
        end
    end
    print("Replay",changes,"switches",queries,"queries",delivered,"answers",samples,"nonempty views")
    assert(changes>1200 and queries>2000 and samples>100)
end)
check("fixed switch schedule, dropped queries and delayed copies",function()
    -- Draw all inputs every step so the same seed has identical conditions
    -- even when two implementations make different polling decisions.
    local seed=tonumber(arg[2]) or 239
    local switches,queries,received,painted,wrong=0,0,0,0,0
    local function random(n)
        seed=math.mod(seed*16807,2147483647)
        return math.mod(seed,n)
    end
    for run=1,20 do
        setup()
        local generation,owner,packets=0,{},{}
        for step=1,2000 do
            local switch,drop,copies=random(48),random(10),1+random(3)
            local delay={random(30),random(30),random(30)}
            if switch<2 then
                generation=generation+1
                switches=switches+1
                target("Wolf",switch==1 and "guid"..generation or nil)
            end
            local before=sent
            poll(.1)
            if sent>before then
                queries=queries+1
                owner[sent]=generation
                if drop>0 then
                    for i=1,copies do
                        local due=step+delay[i]
                        packets[due]=packets[due] or {}
                        table.insert(packets[due],sent)
                    end
                end
            end
            for _,id in ipairs(packets[step] or {}) do
                received=received+1
                reply(id)
                if M.threat.Hero then
                    painted=painted+1
                    if owner[M.threat.Hero.value]~=generation then wrong=wrong+1 end
                end
            end
            assert(not M.timeouts or table.getn(M.timeouts)<=6)
            assert(not M.recent or table.getn(M.recent)<=12)
        end
    end
    print("Copies",switches,queries,received,painted,wrong)
    assert(switches>1200 and queries>2000 and painted>100 and wrong==0,"wrong target "..wrong)
end)
assert(failed==0,failed.." threat cases failed")
