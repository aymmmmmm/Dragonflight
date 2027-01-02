-- Every player module goes through the real saved-setting gate. Separate
-- processes also run selected real modules, with observable frames and APIs.
local log,mode=print,arg[2] or "gates"
DFUI_TEST_TOC=arg[3] or "Dragonflight.toc"
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a") file:close()
local head=string.sub(src,1,assert(string.find(src,"for line in io.lines",1,true))-1)
local frames,source=assert(loadstring(head.."\nreturn frames,function(s) loading=s end"))()
local errors,transmit,applied,clicks,changed,registered={},{},0,0,0,0
local handler
function seterrorhandler(fn) handler=fn end
local function report(m) table.insert(errors,m) end
function geterrorhandler() return report end
local function checkErrors() assert(not errors[1],table.concat(errors,"\n")) end
local create=CreateFrame
local reject=mode=="reject" or mode=="partial"
local enhanced=mode=="enhanced" or mode=="swapsuper" or mode=="latewrap" or reject
if enhanced then SUPERWOW_VERSION="fixture" end
if mode~="partial" then function SpellInfo(id) return "Spell",nil,"icon" end end
local function packed(...) return arg end
function CreateFrame(kind,name,parent,template)
    local f=create(kind,name,parent,template)
    f.events={}
    function f:RegisterEvent(e)
        if e=="UNIT_CASTEVENT" then
            registered=registered+1
            if reject then error("no such event") end
        end
        self.events[e]=true
    end
    function f:UnregisterEvent(e) self.events[e]=nil end
    function f:UnregisterAllEvents() self.events={} end
    function f:Hide() self.hidden=true end
    function f:Show() self.hidden=nil end
    function f:IsShown() return not self.hidden end
    function f:IsVisible() return not self.hidden end
    function f:EnableMouse(v) self.mouse=v end
    function f:GetWidth() return 120 end
    function f:GetHeight() return 20 end
    function f:GetScale() return 1 end
    return f
end
function UnitIsDeadOrGhost() return false end
function UnitExists(u) if u=="player" or u=="target" then return true,enhanced and ("id:"..u) or nil end end
function UnitIsUnit(a,b) return a==b end
function UnitCanAssist() return true end
function GetNumPartyMembers() return 1 end
function GetNumRaidMembers() return 0 end
function GetInventoryItemLink() end
function GetRealZoneText() return "" end
function SendAddonMessage(...) table.insert(transmit,arg) end
function PlaceAction() applied=applied+1 end
function SetBinding() applied=applied+1 end
function SpellIsTargeting() return false end
local function original(...) clicks=clicks+1 return "cast",nil,arg.n,nil end
CastSpell,CastSpellByName,SpellTargetUnit,UseAction=original,original,original,original
local function hotkey() changed=changed+1 return 19 end
ActionButton_UpdateHotkeys=hotkey
TargetFrame=CreateFrame()
CastingBarFrame=CreateFrame()
CastingBarFrame:SetScript("OnEvent",original) CastingBarFrame:SetScript("OnUpdate",original)
local function nativeCast()
    assert(CastingBarFrame:IsShown() and CastingBarFrame:GetScript("OnEvent")==original)
    assert(CastingBarFrame:GetScript("OnUpdate")==original and not DFUI.castbar)
end
local function loadFile(path) source(path) dofile(path) end
for line in io.lines(DFUI_TEST_TOC) do
    if string.find(line,"%.lua$") and not string.find(line,"^#") then loadFile((string.gsub(line,"\\","/"))) end
end
source(nil)
assert(not handler,"error handler installed before checking the profile")
DFUI:InitTempDB()
local db,mods,N=DFUI.tempDB,DFUI.modules,DFUI.Tweaks
local names,private={},{}
for k in pairs(mods) do
    if string.find(string.lower(k),"^gui%-") then private[k]=true
    else table.insert(names,k) end
    assert(db[k],"no settings for "..k)
    db[k].enabled=false
end
table.sort(names)
assert(table.getn(names)==66 and mods.PersonalResource and mods.Dispel,table.getn(names))
if mode=="gates" then
    local observed={}
    for k,entry in pairs(mods) do
        local key=k
        entry.func=function() observed[key]=(observed[key] or 0)+1 end
    end
    for _,on in ipairs({false,true}) do
        for _,key in ipairs(names) do
            for _,other in ipairs(names) do db[other].enabled=other==key and on or other~=key and not on end
            observed={}
            DFUI:RunMods()
            for _,other in ipairs(names) do
                local count=observed[other] or 0
                assert(count==(db[other].enabled and 1 or 0),"gate "..key.." affected "..other)
            end
        end
    end
    checkErrors()
    log("PASS: 66 isolated and 66 individually disabled gates",DFUI_TEST_TOC,table.concat(names,","))
    return
end
local function start(k)
    source(k)
    db[k].enabled=true
    local fn=mods[k].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
local function fire(ev,prefix,argument)
    local last=table.getn(frames)
    for i=1,last do
        local f=frames[i]
        if f.events and f.events[ev] and (not prefix or f.source==prefix) then
            this,event,arg1,arg2,arg3,arg4=f,ev,argument,nil,nil,nil
            source(f.source)
            f:GetScript("OnEvent")()
        end
    end
end
local function captured(prefix,e)
    local n=0
    for _,f in ipairs(frames) do
        if f.source==prefix and f.events and (not e or f.events[e]) then
            if e or next(f.events) or (f:IsShown() and (f:GetScript("OnUpdate") or f.mouse)) then n=n+1 end
        end
    end
    return n
end
local function idle(prefix) assert(captured(prefix)==0,prefix.." retained listeners, clicks or updates") end
local C,D,H=DFUI_Libs.libcast,DFUI_Libs.libdebuff,DFUI_Libs.libpredict
if mode=="latebasic" or mode=="latefull" or mode=="lateshared" or mode=="latewrap" then
    local P,U=DFUI_Libs.libnameplate,DFUI_Libs.libunitscan
    local full,shared=mode~="latebasic",mode=="lateshared"
    db.Nameplates.renderMode=full and "full" or "basic"
    db.Nameplates.castbar=true
    if full then DFUI.Plates.active={config={castbar=true}} end
    start("Nameplates")
    if shared then start("TargetCast") end
    fire("PLAYER_LOGIN","libs/libcast.lua")
    fire("PLAYER_LOGIN","Nameplates")
    fire("PLAYER_LOGIN","TargetCast")
    checkErrors()
    if shared then
        D:Start()
        DFUI.libhealth:Start()
        DFUI.Assist.WatchAttack()
    end
    assert(P.driver and P.driver:GetScript("OnUpdate") and U.started)
    assert((not not D.started)==full and table.getn(C.listeners)==(shared and 2 or 1))
    P.active=db.Nameplates.renderMode
    C:Set("n:target","Flash",2000,"art",1,false,true)
    local wrapper
    if mode=="latewrap" then
        local observed=CastSpellByName
        assert(observed~=original)
        wrapper=function(...) return observed(unpack(arg)) end
        CastSpellByName=wrapper
    end
    if full then ShaguPlates={} else pfUI={nameplates={}} end
    if mode~="latewrap" then fire("ADDON_LOADED","Nameplates","External") end
    checkErrors()
    if P.driver:GetScript("OnUpdate") then
        this,arg1=P.driver,.01
        this:GetScript("OnUpdate")()
    end
    assert(not P.active and not next(P.driver.events) and not P.driver:GetScript("OnUpdate"),"plate driver still running")
    assert(not P.watching,"plate visibility observer still running")
    if shared then
        assert(table.getn(C.listeners)==1 and C.casts["n:target"])
        assert(U.started and D.started and DFUI.libhealth.started and CastSpell~=original)
        assert(captured("modules/assist/autoattack.lua","PLAYER_ENTER_COMBAT")==1)
    else
        assert(not next(C.listeners) and not next(C.casts) and not U.started)
        assert(not D.started and not D.prepareUnitCast and not DFUI.libhealth.started)
        assert(CastSpell==original and UseAction==original and CastSpellByName==(wrapper or original))
        idle("Nameplates")
        for _,key in ipairs({"libs/libcast.lua","libs/libdebuff.lua","libs/libunitscan.lua",
            "libs/libhealth.lua","modules/assist/autoattack.lua"}) do idle(key) end
        local before=clicks
        D.GetDuration=function() error("retired hook still records spells") end
        local reply=packed(CastSpellByName("Flash",nil,"party1",nil))
        assert(clicks==before+1 and reply.n==4 and reply[1]=="cast" and reply[3]==4)
    end
    checkErrors()
    log("PASS: late nameplate owner",mode,DFUI_TEST_TOC)
    return
end
if mode=="visibility" or mode=="vislate" or mode=="visfull" or mode=="manage" then
    local P=DFUI_Libs.libnameplate
    local writes,inCombat=0,false
    local function write() writes=writes+1 end
    ShowNameplates,HideNameplates,ShowFriendNameplates,HideFriendNameplates=write,write,write,write
    NAMEPLATES_ON,FRIENDNAMEPLATES_ON=true,true
    UIParent_ManageFramePositions=original
    UIErrorsFrame,QuestTimerFrame,Minimap=CreateFrame(),CreateFrame(),CreateFrame()
    function UnitAffectingCombat() return inCombat end
    function SetCVar() end
    db.Ui.showPlates=mode=="vislate"
    if mode=="visfull" then start("Nameplates") end
    start("Ui")
    if mode=="vislate" then ShaguPlates={} end
    if mode=="visfull" then
        DFUI.Plates.active={config={showHostile="inherit",showFriendly="inherit",castbar=true}}
    end
    fire("PLAYER_LOGIN","Ui")
    fire("PLAYER_LOGIN","Nameplates")
    checkErrors()
    local function idleVisibility()
        assert(not P.visibilityFrame or not next(P.visibilityFrame.events),"unused visibility events")
    end
    if mode=="manage" then
        local result=packed(UIParent_ManageFramePositions(1,nil,3,nil))
        assert(result.n==4 and result[1]=="cast" and result[3]==4 and not result[2] and not result[4]
            and clicks==1,"position observer changed arguments or return values")
    else
        assert(writes==0 and NAMEPLATES_ON and FRIENDNAMEPLATES_ON,"premature native plate override")
        if mode~="visfull" then idleVisibility() end
        if mode~="vislate" then
            local watcher,total
            for i=1,20 do
                DFUI:SetTempDB("Ui","showPlates",true)
                local f=P.visibilityFrame
                assert(f and f.events.PLAYER_REGEN_DISABLED and not NAMEPLATES_ON)
                if watcher then assert(watcher==f and total==table.getn(frames),"visibility watcher grew") end
                watcher,total=f,table.getn(frames)
                if i==1 then
                    DFUI:SetTempDBNoCallback("Ui","enabled",false)
                    P:Visibility()
                    assert(not NAMEPLATES_ON,"pending Ui shutdown disabled visibility rule")
                    if mode=="visibility" then
                        DFUI:SetTempDBNoCallback("Nameplates","enabled",true)
                        assert(P:Mode()=="off" and not P.driver,"pending plate enable took ownership")
                        DFUI:SetTempDBNoCallback("Nameplates","enabled",false)
                    end
                end
                inCombat=true
                fire("PLAYER_REGEN_DISABLED",f.source)
                assert(NAMEPLATES_ON)
                inCombat=false
                fire("PLAYER_REGEN_ENABLED",f.source)
                assert(not NAMEPLATES_ON)
                DFUI:SetTempDB("Ui","showPlates",false)
                assert(NAMEPLATES_ON and FRIENDNAMEPLATES_ON,"lost original visibility")
                if i==1 then DFUI:SetTempDBNoCallback("Ui","enabled",true) end
                if mode=="visfull" then
                    assert(f.events.PLAYER_ENTERING_WORLD and not f.events.PLAYER_REGEN_ENABLED)
                else idleVisibility() end
            end
        end
    end
    checkErrors()
    log("PASS: native positions and visibility ownership",mode)
    return
end
local basic=mode=="scale" or mode=="colors" or mode=="quietplates" or mode=="swapcasts" or mode=="swapsuper"
if basic or mode=="quiettarget" then
    local p=db.Nameplates
    p.renderMode,p.matchScale,p.classColor,p.castbar="basic",mode=="scale",mode=="colors",false
    db.TargetCast.showBar=false
    if mode=="quiettarget" then SUPERWOW_VERSION,db.SuperWoW.castTracking="fixture",false end
    if basic then start("Nameplates") end
    if mode=="quiettarget" or mode=="swapcasts" or mode=="swapsuper" then start("TargetCast") end
    fire("PLAYER_LOGIN","libs/libcast.lua")
    fire("PLAYER_LOGIN","Nameplates")
    fire("PLAYER_LOGIN","TargetCast")
    checkErrors()
    nativeCast()
    assert(not D.started and not DFUI.libhealth.started,"basic renderer started live combat collectors")
    idle("libs/libdebuff.lua")
    idle("libs/libhealth.lua")
    idle("modules/assist/autoattack.lua")
    idle("libs/libcast.lua")
    idle("TargetCast")
    assert(CastSpell==original and CastSpellByName==original and UseAction==original)
    if mode~="colors" then idle("libs/libunitscan.lua") end
    if mode=="scale" or mode=="colors" then
        assert(DFUI_Libs.libnameplate.driver:GetScript("OnUpdate"))
    else idle("Nameplates") end
    if mode=="quiettarget" then
        DFUI:SetTempDBNoCallback("SuperWoW","castTracking",true)
        DFUI:SetTempDB("TargetCast","showBar",true)
        assert(registered==0 and not C.enhanced and captured("libs/libcast.lua","CHAT_MSG_SPELL_PARTY_BUFF")==1,
            "pending cast tracking enable took ownership")
        DFUI:SetTempDB("TargetCast","showBar",false)
        idle("libs/libcast.lua")
        idle("TargetCast")
    end
    if mode=="swapcasts" or mode=="swapsuper" then
        local function count(ev)
            local n=0
            for _,f in ipairs(frames) do if f.events and f.events[ev] then n=n+1 end end
            return n
        end
        local ev=enhanced and "UNIT_CASTEVENT" or "CHAT_MSG_SPELL_PARTY_BUFF"
        function GetNumFriends() return 0 end
        function IsInGuild() return false end
        function UnitIsPlayer(u) return u=="player" end
        local U=DFUI_Libs.libunitscan
        local bar
        for _,f in ipairs(frames) do
            if f.source=="TargetCast" and rawget(f,"Bind") then bar=f end
        end
        assert(bar and not bar:IsShown(),"target bar not initially hidden")
        local total
        for i=1,20 do
            if i==2 and enhanced then DFUI:SetTempDBNoCallback("SuperWoW","castTracking",false) end
            DFUI:SetTempDB("TargetCast","showBar",true)
            assert(count(ev)==1 and count("UNIT_NAME_UPDATE")==1,"pending setting changed the active combat source")
            if i==2 and enhanced then DFUI:SetTempDBNoCallback("SuperWoW","castTracking",true) end
            assert(U:Color("player"),"late tracker did not observe the current roster")
            DFUI:SetTempDB("Nameplates","castbar",true)
            assert(count(ev)==1 and DFUI_Libs.libnameplate.driver:GetScript("OnUpdate"))
            DFUI:SetTempDB("TargetCast","showBar",false)
            assert(count(ev)==1 and count("UNIT_NAME_UPDATE")==0)
            local key=enhanced and "id:target" or "n:target"
            C:Set(key,"Flash",2000,"art",1,false,not enhanced)
            assert(C.casts[key])
            -- The nameplate kept recording while the target bar was off.
            -- Only a matching GUID proves the old cast still belongs here.
            local switched=math.mod(i,2)==1
            if switched then fire("PLAYER_TARGET_CHANGED") end
            DFUI:SetTempDB("TargetCast","showBar",true)
            local expected=enhanced or not switched
            assert((not not bar:IsShown())==expected,"reopened bar inherited a name-only cast or lost current cast")
            C:Set(key,"Next",2000,"art",2,false,not enhanced)
            assert(bar:IsShown() and bar.cast==C.casts[key],"fresh start was suppressed after re-enable")
            if i==1 then
                DFUI:SetTempDBNoCallback("TargetCast","enabled",false)
                C:Set(key,"Fresh",2000,"art",3,false,not enhanced)
                assert(bar:IsShown() and bar.cast==C.casts[key],"pending module change lost next cast")
                DFUI:SetTempDB("TargetCast","showBar",false)
                assert(not bar:IsShown() and C.casts[key],"live toggle stopped plate tracking")
                DFUI:SetTempDB("TargetCast","showBar",true)
                assert(bar:IsShown() and count(ev)==1,"pending module change blocked live toggle")
                DFUI:SetTempDBNoCallback("TargetCast","enabled",true)
                local P=DFUI_Libs.libnameplate
                DFUI:SetTempDBNoCallback("Nameplates","enabled",false)
                assert(P:Mode()=="basic","pending reload suppressed basic plate")
                DFUI:SetTempDBNoCallback("Nameplates","renderMode","full")
                assert(P:Mode()=="basic" and not D.started,"pending full mode changed basic renderer")
                DFUI:SetTempDB("Nameplates","castbar",false)
                assert(not P.driver:GetScript("OnUpdate") and count(ev)==1)
                DFUI:SetTempDB("Nameplates","castbar",true)
                assert(P.driver:GetScript("OnUpdate") and count(ev)==1 and P:Mode()=="basic","live plate option stuck pending reload")
                DFUI:SetTempDBNoCallback("Nameplates","renderMode","basic")
                DFUI:SetTempDBNoCallback("Nameplates","enabled",true)
            end
            DFUI:SetTempDB("TargetCast","showBar",false)
            assert(not bar:IsShown() and C.casts[key],"bar shutdown took shared cast data")
            DFUI:SetTempDB("TargetCast","showBar",true)
            assert(bar.cast==C.casts[key],"toggle on the same unit lost a live cast")
            DFUI:SetTempDB("TargetCast","showBar",false)
            DFUI:SetTempDB("Nameplates","castbar",false)
            assert(count(ev)==0 and not next(C.casts),"last cast subscriber stopped")
            idle("Nameplates")
            idle("TargetCast")
            idle("libs/libcast.lua")
            idle("libs/libunitscan.lua")
            if total then assert(total==table.getn(frames),"toggle created another frame") end
            total=table.getn(frames)
        end
        if enhanced then
            local calls=0
            assert(C:Listen(function() calls=calls+1 end))
            DFUI:SetTempDB("TargetCast","showBar",true)
            DFUI:SetTempDB("TargetCast","showBar",false)
            assert(count(ev)==1,"cast bars stopped another aura subscriber")
            for _,f in ipairs(frames) do
                if f.events and f.events[ev] then
                    this,event,arg1,arg2,arg3,arg4,arg5=f,ev,"id:target","id:player","START",1,1500
                    f:GetScript("OnEvent")()
                end
            end
            assert(calls==1 and not next(C.casts))
        end
    end
    checkErrors()
    log("PASS: basic, hidden and shared cast consumers",mode,DFUI_TEST_TOC)
    return
end
if mode=="fullquiet" or mode=="fullshared" then
    -- A full renderer still needs aura observation when its cast option is off.
    local style={castbar=false}
    DFUI.Plates.active={config=style}
    start("Nameplates")
    if mode=="fullshared" then start("TargetCast") end
    fire("PLAYER_LOGIN","libs/libcast.lua")
    fire("PLAYER_LOGIN","Nameplates")
    fire("PLAYER_LOGIN","TargetCast")
    checkErrors()
    assert(D.started and DFUI.libhealth.started)
    local expected=mode=="fullshared" and 1 or 0
    assert(table.getn(C.listeners)==expected,"disabled full castbar started its own tracker")
    local function toggle(value)
        style.castbar=value
        DFUI_Libs.libnameplate.syncCasts()
    end
    for i=1,20 do
        toggle(true)
        assert(table.getn(C.listeners)==expected+1)
        C:Set("n:target","Flash",2000,"art",1,false,true)
        toggle(false)
        assert(table.getn(C.listeners)==expected)
        if expected==0 then
            assert(not next(C.casts))
            idle("libs/libcast.lua")
        else
            assert(C.casts["n:target"],"target tracker lost a shared cast")
            C:Clear("n:target")
        end
    end
    assert(D.started and DFUI.libhealth.started)
    checkErrors()
    log("PASS: full plate cast ownership",mode,DFUI_TEST_TOC)
    return
end
if mode=="off" then
    local history={"saved"}
    DFUI_ChatHistory=history
    GameTooltip=CreateFrame()
    GameTooltip.SetHyperlink=original
    MerchantFrame_Update=original
    fire("PLAYER_LOGIN")
    assert(GameTooltip.SetHyperlink==original and MerchantFrame_Update==original)
    assert(DFUI_ChatHistory==history and history[1]=="saved")
    for _,prefix in ipairs({"core/error.lua","libs/libunitscan.lua","libs/libguid.lua","libs/libspell.lua",
        "libs/libhealth.lua","libs/libabsorb.lua","modules/assist/quickmark.lua","modules/assist/autoattack.lua",
        "modules/assist/sell.lua","modules/loot/roll.lua","modules/panels/trainerdata.lua","modules/ui/nativecolors.lua"}) do
        idle(prefix)
    end
    assert(not handler)
end
if mode=="plates" or enhanced then start("Nameplates") end
if mode=="target" then start("TargetCast") end
if mode=="range" then
    local dbRange=db.RangeIndicator
    dbRange.indicatorAlpha,dbRange.indicatorDark,dbRange.indicatorFade,dbRange.indicatorSimple=.7,true,false,false
    local button=CreateFrame("Button","ActionButton1")
    local alpha,tint,hides=0,0,0
    function button:CreateTexture()
        local mark=CreateFrame("Texture")
        function mark:SetAlpha(v) self.alpha=v alpha=alpha+1 end
        function mark:SetVertexColor(r) self.red=r tint=tint+1 end
        function mark:Hide() self.hidden=true hides=hides+1 end
        return mark
    end
    start("RangeIndicator")
    local mark=assert(button.rangeIndicator)
    assert(alpha==1 and tint==1 and hides==1 and mark.hidden,"range style initialized more than once")
    assert(mark.alpha==.7 and mark.red==0 and mark.useFade==false)
    DFUI:SetTempDB("RangeIndicator","indicatorAlpha",.3)
    DFUI:SetTempDB("RangeIndicator","indicatorDark",false)
    DFUI:SetTempDB("RangeIndicator","indicatorFade",true)
    assert(mark.alpha==.3 and mark.red==1 and mark.useFade)
end
if mode=="predict" then start("HealPredict") end
if mode=="combined" then start("Nameplates") start("HealPredict") end
fire("PLAYER_LOGIN","libs/libcast.lua")
fire("PLAYER_LOGIN","Nameplates")
fire("PLAYER_LOGIN","TargetCast")
fire("PLAYER_LOGIN","libs/libpredict.lua")
fire("PLAYER_LOGIN","modules/bars/actioninfo.lua")
fire("PLAYER_LOGIN","modules/bars/talentswitch.lua")
checkErrors()
nativeCast()
assert(ActionButton_UpdateHotkeys==hotkey and ActionButton_UpdateHotkeys()==19 and changed==1)
assert(not DFUI_HotkeyBinding)
assert(not DFUI.Meter.driver and not DFUIAssistDispatch)
idle("modules/meter/main.lua")
idle("modules/assist/core.lua")
idle("modules/bars/talentswitch.lua")
idle("modules/bars/actioninfo.lua")
assert(applied==0 and not next(transmit))
assert((not not H.prepareUnitCast)==(not not H.sender.enabled))
assert((not not D.prepareUnitCast)==(not not D.started))
if not db.HealPredict.enabled then
    assert(not H.started and SpellTargetUnit==original)
    idle("libs/libpredict.lua")
else
    assert(H.sender.enabled and H.started and SpellTargetUnit~=original)
end
if not db.Nameplates.enabled then
    idle("libs/libdebuff.lua")
    assert(not D.started)
    if not db.HealPredict.enabled then
        assert(CastSpell==original and CastSpellByName==original and UseAction==original)
    end
else
    assert(D.started and DFUI_Libs.libnameplate.driver)
end
if not db.TargetCast.enabled and not db.Nameplates.enabled then idle("libs/libcast.lua")
else assert(captured("libs/libcast.lua","PLAYER_ENTERING_WORLD")==1) end
if mode=="target" then assert(captured("TargetCast","PLAYER_TARGET_CHANGED")==1) end
if enhanced then
    assert((C.enhanced and true or false)==(not reject))
    assert(registered==(mode=="partial" and 0 or 1),"optional event registered "..registered.." times")
    if reject then assert(captured("libs/libcast.lua","CHAT_MSG_SPELL_SELF_DAMAGE")==1) end
end
DFUI_Libs.libspell.GetSpellInfo=function() return "Flash","" end
local result=packed(CastSpellByName("Flash","target",nil))
assert(result.n==4 and result[1]=="cast" and result[3]==3 and not result[2] and not result[4] and clicks==1)
if db.HealPredict.enabled then
    DFUI_PredictDB={test={player={ver=2,heals={Flash={200}}}}}
    fire("PLAYER_ENTERING_WORLD","libs/libpredict.lua")
    fire("PLAYER_LOGIN","libs/libpredict.lua")
    arg1,arg2,event="Flash",1500,"SPELLCAST_START"
    H.sender:GetScript("OnEvent")()
    assert(table.getn(transmit)==1 and transmit[1][2]=="Heal/target/200/1500/")
end
checkErrors()
log("PASS: module ownership, native input, callbacks and communication",mode,DFUI_TEST_TOC)
