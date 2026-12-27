-- Shared Lua 5.0 dispatchers. The test deliberately raises errors in observers
-- and in the installed error handler, then exercises the same path again.
local log=print
local function addonHandler(...)
    if arg[1]=="fault" then error("injected dropdown") end
    if UIDROPDOWNMENU_MAXBUTTONS then assert(UIDROPDOWNMENU_MAXBUTTONS==2) end
    return arg.n,nil,arg[5],nil
end
UIDropDownMenu_Initialize,UIDropDownMenu_Refresh,UIDropDownMenu_ClearAll=addonHandler,addonHandler,addonHandler
Shop_ProcessEntries,Shop_ProcessCategories=addonHandler,addonHandler
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a") f:close()
local frames=assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1).."return frames"))()
DFUI:InitTempDB()
local N,C=DFUI.Tweaks,DFUI_Libs.libcast
local reports,failed={},0
local function report(msg) table.insert(reports,msg) end
local function bad() error("injected observer fault") end
geterrorhandler=function() return report end
local function check(label,fn)
    local ok,msg=pcall(fn)
    if ok then log("PASS",label) else failed=failed+1 log("FAIL",label,msg) end
end
local function count() return table.getn(reports) end
local function packed(...) return arg end
check("no global print override",function() assert(print==log) end)
check("compatibility guards preserve arguments, restore the menu limit and return all results",function()
    UIDROPDOWNMENU_MAXLEVELS,UIDROPDOWNMENU_MAXBUTTONS=1,5
    DropDownList1,DropDownList1Button1,DropDownList1Button2={},{},{}
    for _,fn in ipairs({UIDropDownMenu_Initialize,UIDropDownMenu_Refresh,UIDropDownMenu_ClearAll}) do
        local _,err=fn("fault")
        assert(err and UIDROPDOWNMENU_MAXBUTTONS==5)
        local t=packed(fn(1,2,nil,4,5,nil))
        assert(t.n==4 and t[1]==6 and not t[2] and t[3]==5 and not t[4] and UIDROPDOWNMENU_MAXBUTTONS==5)
    end
    UIDROPDOWNMENU_MAXBUTTONS=nil
    for _,fn in ipairs({Shop_ProcessEntries,Shop_ProcessCategories}) do
        fn("fault")
        local t=packed(fn(1,2,nil,4,5,nil))
        assert(t.n==4 and t[1]==6 and t[3]==5 and not t[4])
    end
end)
check("a broken NotGrid probe cannot abort boot or create a second roster",function()
    local oldGrid,oldTweaks=NotGrid,ShaguTweaks
    local baseline=count()
    ShaguTweaks=true
    NotGrid={Container={},UnitFrames={raid1={}},IsActive=bad}
    local ok=pcall(N.CheckOwners,N)
    local owner=N:RaidOwner()
    ShaguTweaks,NotGrid=oldTweaks,oldGrid
    N:CheckOwners()
    assert(ok and owner=="NotGrid" and count()==baseline+1)
end)
check("same-name target and mouseover invalidate stale reverse mappings without a polling frame",function()
    local L=DFUI_Libs.libguid
    local exists,zone=UnitExists,GetSubZoneText
    local guid
    GetSubZoneText=function() return "Here" end
    UnitExists=function(unit) return true,guid end
    assert(not L:GetScript("OnUpdate"))
    for _,u in ipairs({"target","mouseover"}) do
        local prev=L:GetGUID(u)
        assert(L:GetUnitByGUID(prev)==u and prev==L:GetGUID(u))
        event=u=="target" and "PLAYER_TARGET_CHANGED" or "UPDATE_MOUSEOVER_UNIT"
        L:GetScript("OnEvent")()
        assert(L:GetGUID(u)~=prev and not L:GetUnitByGUID(prev))
    end
    guid="0x0000000000000000"
    local target,mouse=L:GetGUID("target"),L:GetGUID("mouseover")
    assert(target and mouse and target~=guid and target~=mouse,"null GUID collapsed two bindings")
    guid="0xA" assert(L:GetGUID("target")==guid)
    guid="0xB" assert(not L:IsValidGUID("0xA") and L:GetGUID("target")==guid)
    local optional=UnitGUID
    guid="0x0000"
    UnitGUID=function() return "0xC" end
    assert(L:GetGUID("target")=="0xC" and DFUI_Libs.libunitscan:Guid("target")=="0xC")
    UnitGUID=bad
    guid="0xD"
    local ok,id=pcall(L.GetGUID,L,"target")
    UnitGUID=optional
    assert(ok and id==guid)
    event="PLAYER_ENTERING_WORLD" L:GetScript("OnEvent")()
    assert(not next(L.guidMap) and not next(L.reverseMap))
    UnitExists,GetSubZoneText=exists,zone
end)
check("a failed callback batch keeps the last working handler",function()
    local ok=pcall(DFUI.NewCallbacks,DFUI,"Batch",{value=bad,other=noop})
    assert(not ok and not DFUI.callbacks.Batch_other_changed and not DFUI.callbacks.Batch_value_changed)
    DFUI:NewCallbacks("Batch",{value=noop})
    assert(not pcall(DFUI.NewCallbacks,DFUI,"Batch",{value=bad}))
    assert(DFUI.callbacks.Batch_value_changed[1]==noop)
end)
check("configuration failure is reported, other callbacks run, next event recovers",function()
    local received,baseline=0,count()
    local cb="Probe_value_changed"
    DFUI.tempDB.Probe={value=5}
    DFUI.callbacks[cb]={bad,function(x) received=received+x end}
    DFUI:TriggerCallback(cb,3)
    DFUI:TriggerAllCallbacks()
    assert(received==8 and count()==baseline+2)
    DFUI.callbacks[cb][1]=noop
    DFUI:TriggerCallback(cb,7)
    assert(received==15)
end)
check("faulting native observers preserve nil holes, all returns, order and idempotency",function()
    local trace={}
    local function orig(...)
        assert(arg.n==12 and arg[1]==3 and not arg[2] and arg[11]==11 and not arg[12])
        table.insert(trace,"original")
        return "one",nil,3,nil
    end
    local function before(...) assert(arg.n==12) table.insert(trace,"before") bad() end
    local function after(...) assert(arg.n==12) table.insert(trace,"after") bad() end
    local o={run=orig}
    N:Before(o,"run",before)
    N:After(o,"run",after)
    N:Before(o,"run",before)
    local function invoke(fn)
        local t=packed(fn(3,nil,3,4,5,6,7,8,9,10,11,nil))
        assert(t.n==4 and t[1]=="one" and t[2]==nil and t[3]==3 and not t[4])
    end
    invoke(o.run)
    assert(table.concat(trace,",")=="before,original,after")
    trace={}
    local hook=DFUI:GetEnv().hooksecurefunc
    P0First,P0Second=orig,orig
    hook("P0First",before)
    hook("P0First",after,true)
    hook("P0Second",before)
    invoke(P0First) invoke(P0Second)
    assert(table.concat(trace,",")=="before,original,after,before,original")
    o.nativeError=bad
    N:After(o,"nativeError",noop)
    assert(not pcall(o.nativeError))
end)
check("sharing a callback cannot redirect another native entry point",function()
    local hook=DFUI:GetEnv().hooksecurefunc
    local oldFirst,oldSecond=P0First,P0Second
    local trace={}
    local function observe(which) table.insert(trace,"observe-"..which) end
    P0First=function() table.insert(trace,"first") return "one" end
    P0Second=function() table.insert(trace,"second") return "two" end
    hook("P0First",observe,true)
    hook("P0Second",observe,true)
    local a,b=P0First("A"),P0Second("B")
    P0First,P0Second=oldFirst,oldSecond
    assert(table.concat(trace,",")=="first,observe-A,second,observe-B",table.concat(trace,","))
    assert(a=="one" and b=="two")
end)
check("an observer does not prevent a later cast or GUID consumer",function()
    local seen,before=0,count()
    C.listeners={bad,function() seen=seen+1 end}
    C:Set("A","Spell",1500,"tex",1)
    C:Clear("A")
    assert(seen==2 and count()==before+2)
    SUPERWOW_VERSION="fixture"
    SpellInfo=function() return "Spell" end
    assert(C:Listen(bad))
    local function other(c,t,k,id,ms)
        assert(c=="A" and t=="B" and k=="START" and id==7 and ms==1000)
        seen=seen+1
    end
    assert(C:Listen(other) and C:Listen(other))
    local handlers=0
    for _,frame in ipairs(frames) do
        if rawget(frame,"UNIT_CASTEVENT") then
            this,event,arg1,arg2,arg3,arg4,arg5=frame,"UNIT_CASTEVENT","A","B","START",7,1000
            frame:GetScript("OnEvent")()
            handlers=handlers+1
        end
    end
    assert(handlers==1 and seen==3 and count()==before+3)
end)
check("delayed events preserve owner, globals and run each listener once",function()
    local L=DFUI_Libs.libevents
    local a,b=CreateFrame(),CreateFrame()
    local old=CreateFrame()
    local seen,before=0,count()
    a:SetScript("OnEvent",bad)
    b:SetScript("OnEvent",function()
        assert(this==b and event=="PLAYER_AFTER_ENTERING_WORLD")
        seen=seen+1
    end)
    for _,frame in ipairs({a,b,b}) do L:RegisterCustomEvent(frame,"PLAYER_AFTER_ENTERING_WORLD") end
    this,event=L,"PLAYER_ENTERING_WORLD"
    L:GetScript("OnEvent")()
    this,event=old,"outer"
    local time=GetTime
    GetTime=function() return 14 end
    L:GetScript("OnUpdate")()
    GetTime=time
    assert(seen==1 and this==old and event=="outer" and count()==before+1)
    assert(not L:GetScript("OnUpdate"))
end)
check("Assist gates before startup, isolates load, update, cancel and event listeners",function()
    local A=DFUI.Assist
    local observed={load=0,step=0,ev=0,cancel=0}
    local function mark(key) return function() observed[key]=observed[key]+1 end end
    local function install(key,handler)
        A:register({key=key,load=handler or mark("load"),onUpdate=handler or mark("step"),
            events={UNIT_HEALTH=handler or mark("ev")},cancel=handler or mark("cancel")})
    end
    install("testBad",bad)
    install("testGood")
    local function find()
        for _,frame in ipairs(frames) do
            if frame==DFUIAssistDispatch and rawget(frame,"UNIT_HEALTH") then return frame end
        end
    end
    assert(not find(),"off module already registered combat events")
    DFUI.tempDB.Assist={enabled=true,masterOn=true,testBad=true,testGood=true,assistMigrated=true}
    DFUI.modules.Assist.func()
    local frame=assert(find())
    local function fire(e,x)
        this,event,arg1=frame,e,x
        frame:GetScript("OnEvent")()
    end
    fire("PLAYER_LOGIN")
    fire("UNIT_HEALTH","player")
    arg1=.05 frame:GetScript("OnUpdate")()
    A:OnSettingChanged("masterOn",true,false)
    assert(observed.load==1 and observed.ev==1 and observed.step==1 and observed.cancel==1)
end)
do
    local clock,calendar,combat=time,date,UnitAffectingCombat
    local saved,days=DFUI_DB_SETUP,DFUI.tempDB.UpdateNotifier.updateDays
    local builder,show,text,drop,button=DFUI.tools.CreateDFUIFrame,DFUI.tools.MoveFrame,
        DFUI.tools.CreateFont,DFUI.tools.CreateDropDown,DFUI.tools.CreateButton
    local version=DFUI:GetInfoOrCons("version")
    local function reminder(stored,setting,due,skip)
        local now,fighting,opened=os.time({year=2026,month=12,day=26,hour=13}),true,0
        function time(t) if t then return os.time(t) end return now end
        function date(fmt,t) return os.date(fmt,t or now) end
        function UnitAffectingCombat() return fighting end
        DFUI_DB_SETUP={lastVersionCheck=stored,keep=37}
        DFUI.tempDB.UpdateNotifier.updateDays=setting
        DFUI.tools.CreateDFUIFrame=function() opened=opened+1 return CreateFrame() end
        DFUI.tools.MoveFrame=noop
        local function widget() return CreateFrame() end
        DFUI.tools.CreateFont,DFUI.tools.CreateDropDown,DFUI.tools.CreateButton=widget,widget,widget
        DFUI.modules.UpdateNotifier.func()
        local f=frames[table.getn(frames)]
        function f:UnregisterEvent(k) self[k]=nil end
        local function fire(k)
            this,event=f,k
            if rawget(f,k) then f:GetScript("OnEvent")() end
        end
        fire("PLAYER_ENTERING_WORLD")
        now=now+3
        f:GetScript("OnUpdate")()
        assert(not f:GetScript("OnUpdate") and not rawget(f,"PLAYER_ENTERING_WORLD"))
        assert(opened==0 and (rawget(f,"PLAYER_REGEN_ENABLED") or false)==due,"dialog during combat")
        local record=DFUI_DB_SETUP.lastVersionCheck
        assert(DFUI_DB_SETUP.keep==37 and record.version==version)
        local valid=type(stored)=="table" and stored.date=="01/12/2026"
        assert(record.date==(valid and "01/12/2026" or "26/12/2026"))
        if skip then DFUI.tempDB.UpdateNotifier.updateDays="never" end
        fighting=false
        fire("PLAYER_REGEN_ENABLED") fire("PLAYER_REGEN_ENABLED") fire("PLAYER_ENTERING_WORLD")
        assert(opened==(due and not skip and 1 or 0) and not rawget(f,"PLAYER_REGEN_ENABLED") and not f:GetScript("OnUpdate"))
    end
    check("invalid update reminder record",function() reminder(4,"7",false) end)
    check("invalid reminder dates cannot break zone entry",function()
        for _,v in ipairs({"invalid","31/02/2026","2026-12-01",{},false}) do
            reminder({date=v,version=version},"7",false)
        end
    end)
    check("one overdue reminder after combat",function()
        reminder({date="01/12/2026",version=version},"7",true)
        reminder({date="01/12/2026",version=version},"7",true,true)
        reminder({date="01/12/2026",version=version},"never",false)
    end)
    DFUI_DB_SETUP,DFUI.tempDB.UpdateNotifier.updateDays=saved,days
    time,date,UnitAffectingCombat=clock,calendar,combat
    DFUI.tools.CreateDFUIFrame,DFUI.tools.MoveFrame=builder,show
    DFUI.tools.CreateFont,DFUI.tools.CreateDropDown,DFUI.tools.CreateButton=text,drop,button
end
check("broken error handler cannot abort module startup or login",function()
    local loaded=false
    local old=geterrorhandler
    geterrorhandler=function() return bad end
    local mods=DFUI.modules
    DFUI.modules={Fail={priority=1,func=bad},Success={priority=2,func=function() loaded=true end}}
    DFUI.tempDB.Fail,DFUI.tempDB.Success={enabled=true},{enabled=true}
    DFUI:RunMods()
    assert(loaded and DFUI.performance.Success and not DFUI.performance.Fail)
    N:Login(bad)
    local login=frames[table.getn(frames)]
    login:GetScript("OnEvent")()
    DFUI.modules,geterrorhandler=mods,old
end)
assert(failed==0,failed.." recovery tests failed")
