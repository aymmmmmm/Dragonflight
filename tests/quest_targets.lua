-- Loaded by ui_questlog.lua with the native 1.12 and mock QuestLogFrame fixtures.
return function(state,entry,frames,call,log)
    local N,P=DFUI.Tweaks,DFUI.MapQuestCompat
    local old={}
    local keys={"GetQuestLogLeaderBoard","GetNumQuestLeaderBoards","pfDB","WorldMapFrame","WorldMapButton",
        "ToggleWorldMap","GetMapContinents","GetMapZones","GetCurrentMapContinent","GetCurrentMapZone",
        "SetMapZoom","HideUIPanel","GameTooltip","UIErrorsFrame","GetItemInfo","GetTime"}
    for _,key in ipairs(keys) do old[key]=_G[key] end
    local selected=GetQuestLogSelection()
    local first,second=state.goalRows[1].hit,state.goalRows[2].hit
    local map=CreateFrame("Frame",nil,UIParent)
    local button=CreateFrame("Button",nil,map)
    WorldMapFrame,WorldMapButton=map,button
    button:SetWidth(1000) button:SetHeight(600)
    map:Hide()
    local c,z,opens,hides,now,errors=1,1,0,0,10,0
    GetMapContinents=function() return "West","East" end
    GetMapZones=function(continent) if continent==1 then return "Foothills" end return "Vale","Northwind " end
    GetCurrentMapContinent=function() return c end
    GetCurrentMapZone=function() return z end
    SetMapZoom=function(a,b) c,z=a,b end
    ToggleWorldMap=function() opens=opens+1 map:Show() end
    HideUIPanel=function(f) assert(f==QuestLogFrame) hides=hides+1 end
    UIErrorsFrame={AddMessage=function() errors=errors+1 end}
    GetTime=function() return now end
    local tooltip=CreateFrame("Frame")
    GameTooltip=tooltip
    function tooltip:SetOwner(b) self.owner=b end
    function tooltip:IsOwned(b) return self.owner==b end
    function tooltip:SetHyperlink(item) self.link=item end
    GetItemInfo=function(id) if id==22 then return "Found" end end
    pfDB={
        quests={data={[91]={obj={I={22,11}},["end"]={U={1}}},[41642]={obj={I={41687}}}}},
        items={loc={[11]="Tablet",[22]="Found",[41687]="Broken Locket"},
            data={[11]={U={[1]=10}},[22]={O={[2]=100}},[41687]={}}},
        units={data={[1]={coords={{5,8,10}}}}},objects={data={[2]={coords={{36,27,11}}}}},
        zones={loc={[10]="Foothills",[11]="Vale",[5581]="Northwind"}},
    }
    local marker=DFUI_CharacterDB.mapWaypoint
    call(second,"OnEnter")
    assert(tooltip.link=="item:22:0:0:0" and tooltip:IsShown())
    call(second,"OnLeave")
    assert(not tooltip:IsShown())
    call(first,"OnMouseDown","LeftButton")
    SelectQuestLogEntry(2)
    call(first,"OnClick","LeftButton")
    SelectQuestLogEntry(selected)
    assert(opens==0 and hides==0)
    call(second,"OnClick","LeftButton")
    assert(opens==1 and hides==1 and c==2 and z==1,"completed second item must use its own source")
    local layer,pin
    for _,f in ipairs(frames) do
        if f.parent==button and f.points then layer=f end
        if layer and f.parent==layer and f.ping then pin=f end
    end
    assert(layer and pin and pin.x==360 and pin.y==-162 and layer.count==1)
    local count=table.getn(frames)
    call(first,"OnClick","LeftButton")
    assert(c==1 and z==1 and pin.x==50 and pin.y==-48 and opens==1)
    assert(table.getn(frames)==count,"same row allocated another marker")
    SetMapZoom(2,1)
    call(layer,"OnEvent")
    assert(not layer.points and not layer:IsShown() and not layer:GetScript("OnUpdate"))
    map:Hide()
    local id=pfQuest.questlog[91]
    pfQuest.questlog[91],pfQuest.questlog[41642]=nil,{title="Lonesome Arnold",qlogid=selected}
    entry[1]="Lonesome Arnold"
    GetNumQuestLeaderBoards=function() return 1 end
    GetQuestLogLeaderBoard=function() return "Broken Locket: "..(entry[3] or 0).."/1","item",entry[3] end
    QuestLog_UpdateQuestDetails(true)
    call(first,"OnMouseDown","LeftButton")
    entry[3]=1
    QuestLog_UpdateQuestDetails(true)
    call(first,"OnClick","LeftButton")
    assert(opens==1,"a fresh row inherited a previous mouse press")
    for _,done in ipairs({false,1}) do
        entry[3]=done or nil
        QuestLog_UpdateQuestDetails(true)
        call(first,"OnClick","LeftButton")
        assert(c==2 and z==2 and layer:IsShown() and layer.count==1)
        assert(math.abs(pin.x-359)<.001 and math.abs(pin.y+259.8)<.001)
        button:SetWidth(800)
        call(layer,"OnSizeChanged")
        assert(math.abs(pin.x-287.2)<.001)
        button:SetWidth(1000)
        call(layer,"OnSizeChanged")
        now=now+3
        call(layer,"OnUpdate")
        assert(not layer:GetScript("OnUpdate") and layer:IsShown())
        map:Hide()
        assert(not layer.points and not layer:IsShown())
    end
    assert(next(pfDB.items.data[41687])==nil and DFUI_CharacterDB.mapWaypoint==marker)
    pfQuest.questlog[91],pfQuest.questlog[41642]=id,nil
    entry[1],entry[3]="Lost [A]",nil
    GetNumQuestLeaderBoards,GetQuestLogLeaderBoard=old.GetNumQuestLeaderBoards,old.GetQuestLogLeaderBoard
    QuestLog_UpdateQuestDetails(true)
    pfDB.items.data[22]={}
    call(second,"OnClick","LeftButton")
    assert(errors==1 and not map:IsShown() and opens==3 and hides==4,"missing target must not show turn-in")
    pfDB.items.data[22]={R={[5]=20},V={[1]=0}}
    pfDB.refloot={data={[5]={O={[2]=1}}}}
    local drops=P.GoalLocations({kind="I",id=22})
    assert(drops[10][1][1]==5 and drops[11][1][1]==36)
    pfDB.areatrigger={data={[31]={coords={{41,27,10}}}}}
    pfDB.zones.data={[32]={11,0,0,21,35}}
    pfDB["quests-itemreq"]={data={[33]={[-2]=12,[1]=13}}}
    for _,test in ipairs({{"U",1,"monster",10,5},{"O",2,"object",11,36},{"Z",32,"event",11,21},
        {"A",31,"event",10,41},{"IR",33,"item",11,36}}) do
        local kind,key,goalKind,zone,x=unpack(test)
        pfDB.quests.data[91].obj={[kind]={key}}
        local g={slot=1,kind=goalKind,text="Objective 1/1",done=true}
        local target=P.GoalTarget({id=91,goals={g}},g)
        assert(target and target.id==key and P.GoalLocations(target)[zone][1][1]==x)
    end
    -- 多种怪物和物品混排，日志顺序不同于数据库。已完成行也只看该怪的刷新点。
    pfDB.quests.data[91].obj={I={11},U={62135,62136}}
    pfDB.units.loc={[62135]="Amberfin Murloc",[62136]="Amberfin Lakestalker"}
    pfDB.units.data[62135]={coords={{70.6,84.2,5581},{69.8,82,5581},{29.3,57.6,5581}}}
    pfDB.units.data[62136]={coords={{69.8,83.4,5581},{30.3,56.8,5581}}}
    GetNumQuestLeaderBoards=function() return 3 end
    GetQuestLogLeaderBoard=function(i)
        if i==1 then return "Amberfin Lakestalker slain: 4/4","monster",1 end
        if i==2 then return "Tablet: 1/1","item",1 end
        return entry[3] and "Amberfin Murloc slain: 6/6" or "Amberfin Murloc slain: 1/6","monster",entry[3]
    end
    for _,done in ipairs({false,1}) do
        entry[3]=done or nil
        QuestLog_UpdateQuestDetails(true)
        call(first,"OnClick","LeftButton")
        assert(c==2 and z==2 and layer.count==2 and table.getn(layer.points)==2)
        assert(layer.points[1][1]==69.8 and layer.points[2][1]==30.3)
        call(state.goalRows[3].hit,"OnClick","LeftButton")
        assert(layer.count==2 and table.getn(layer.points)==3,"merge nearby spawns only for display")
        local numbered=0
        for _,f in ipairs(frames) do
            if f.parent==layer and f.ping and f:IsShown() and f.numbered then numbered=numbered+1 end
        end
        assert(numbered==1,"repeated the quest number across distant locations")
        assert(layer.points[1][1]==70.6 and layer.points[3][1]==29.3)
        local current=state.goalRows[3].hit.quest
        assert(N:LocatedJournalGoal(current)==3)
        current.goals[3].text="Amberfin Murloc slain: 2/6"
        assert(N:LocatedJournalGoal(current)==3,"progress change lost the selected goal")
        current.goals[3].text="Other monster slain: 2/6"
        assert(not N:LocatedJournalGoal(current),"recycled slot inherited a location")
        map:Hide()
        assert(not N:IsLocatedQuest(current.index,current.id,current.name) and layer.count==0)
    end
    entry[3]=nil
    for _,key in ipairs(keys) do _G[key]=old[key] end
    QuestLog_UpdateQuestDetails(true)
    log("PASS: goal clicks, stale rows, completed sources, multiple monsters, 41642, map cleanup and missing coordinates")
end
