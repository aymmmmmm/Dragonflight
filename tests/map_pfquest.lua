-- Lua 5.0.3, run in the addon root. No game data or other addons required.
local log=print
dofile("tests/native.lua")
for _,case in ipairs({{20,40},{25,40},{40,40},{50,50},{20,20,true},{25,25,true}}) do
    local globals={MAX_QUESTLOG_QUESTS=case[1]}
    if not case[3] then globals.SLASH_OCTORESTED1="/rested" end
    local env=setmetatable({_G=globals},{__index=_G})
    env.DFUI={GetEnv=function() return env end,Tweaks={}}
    local loadCompat=assert(loadfile("modules/map/pfquest.lua"))
    setfenv(loadCompat,env)
    loadCompat()
    assert(globals.MAX_QUESTLOG_QUESTS==case[2])
end
local N,P=DFUI.Tweaks,DFUI.MapQuestCompat
local function changed() error("incompatible interface") end
local selected,reads,clicks=2,0,0
GetQuestLogSelection=function() return selected end
SelectQuestLogEntry=function(i) selected=i end
GetQuestLogTitle=function(i) return "Native",20,nil,false,false,1 end
pfQuest,pfMap,pfDatabase,pfQuestCompat,pfDB,pfQuest_config,pfQuest_history=nil,nil,nil,nil,nil,nil,nil
assert(not P.HasMap() and not P.Available() and N.JournalTitle(2)=="Native")
assert(not P.Click("buttonShow") and not P.SelectedID(2))
assert(not N:SkipMapObjectives(nil,"Native"))
for _,id in ipairs({42065,42066,42067,42069,70033}) do assert(N:SkipMapObjectives(id,"fallback")) end
assert(N:SkipMapObjectives(nil,"人头落地") and N:SkipMapObjectives(nil,"The Seeker's Demise"))

-- Version numbers cannot identify local patches. Probe the callable methods.
pfQuest={TurtleUnsafeQuest=function(_,id) return id==333 end,questlog={
    [40]={title="Native",qlogid=2},junk=7,[50]={qlogid={},title="Bad"}}}
assert(N:SkipMapObjectives(333,"Other") and not N:SkipMapObjectives(40,"Native"))
pfQuest.TurtleSafeQuestID=changed
assert(N:SkipMapObjectives(40,"Native"))
pfQuest.TurtleSafeQuestID=nil
pfQuestCompat={GetQuestLogTitle=function() return {} end,InsertQuestLink=changed}
assert(N.JournalTitle(2)=="Native" and not P.InsertLink(40,"Native"))
pfDatabase={GetQuestIDs=function() reads=reads+1 return {"40"} end}
local lookup=N:JournalIDs()
assert(N.JournalID(2,"Native",lookup)==40 and not N.JournalID(2,"Old",lookup))
assert(not P.SelectedID(1) and reads==0)
assert(P.SelectedID(2)==40 and reads==1)
pfDatabase.GetQuestIDs=function() selected=5 changed() end
assert(not P.SelectedID(2) and selected==2)
pfDatabase.GetQuestIDs=function() return "not an array" end
assert(not P.SelectedID(2))
pfQuest.questlog={[41]={title="Next",qlogid=2}}
assert(not N.JournalID(2,"Native") and N.JournalID(2,"Next")==41)
pfQuest.buttonShow={Click=function() clicks=clicks+1 end,IsEnabled=function() return 0 end}
assert(not P.Click("buttonShow") and clicks==0)
pfQuest.buttonShow.IsEnabled=function() return 1 end
assert(P.Click("buttonShow") and clicks==1)
pfQuest.buttonShow={Click=changed}
assert(not P.Click("buttonShow"))
pfQuest.buttonShow={Click="removed"}
assert(not P.Button("buttonShow"))

-- Mixed nodes must keep valid sibling targets. Never hide unknown or foreign pins.
WorldMapButton={}
local tex={GetAlpha=function() return .8 end,SetAlpha=changed}
local point={questid="41",x=10,y=20,QTYPE="UNIT_OBJECTIVE",item={"Box","Key"}}
local pin={node={point=point,bad=false,badID={questid={}}},tex=tex,
    IsShown=function() return true end,GetParent=function() return WorldMapButton end,
    GetAlpha=function() return 1 end,GetScript=function() return noop end,SetScript=changed}
pfMap={NodeClick=noop,pins={42,pin,false,{}}}
local targets=P.IndexPins()
assert(targets[41].item.Key[1]==pin and P.Matches(pin,41) and not P.AreaPoint(pin))
pin.node={point=point}
assert(P.AreaPoint(pin)==41)
pfMap.NodeClick=nil
assert(not P.AreaPoint(pin))
pfMap.NodeClick=noop
point.QTYPE={}
assert(not P.AreaPoint(pin))
point.QTYPE="UNIT_OBJECTIVE"
point.x=101
assert(not P.AreaPoint(pin))
point.x=50
pin.tex=true
assert(not P.AreaPoint(pin))
pin.tex=tex
pin.node.a={questid=70,QTYPE="NPC_START",quest="Available"}
pin.node.b={questid=71,QTYPE="OBJECT_START",quest="Blocked"}
pin.node.c={questid=72,QTYPE="NPC_START",quest={}}
pfDB={quests={data={[70]={},[71]={}},enUS={[70]={D="translated",O="bad"}}}}
pfQuest_config,pfQuest_history={translate="enUS"},{}
pfDatabase.FormatQuestText=function(_,s) if s=="bad" then changed() end return s end
local body,objective=P.Detail(70,"original","native")
assert(body=="translated" and objective=="native")
pfDatabase.GetBitByClass=function() return 1 end
pfDatabase.GetBitByRace=function() return 2 end
pfDatabase.QuestFilter=function(_,id) if id==71 then changed() end return true end
local byID,offers=P.IndexPins()
assert(byID[41] and offers[70] and not offers[71] and not offers[72])
pfDatabase.GetBitByClass=changed
byID,offers=P.IndexPins()
assert(byID[41] and not next(offers))
pfMap.UpdateNodes=changed
P.Refresh()
pfMap.pins,pfMap.mpins,pfMap.minimap_zoom="old",12,{[1]={[2]=0}}
assert(not P.Pins() and not P.MiniPins() and not P.Diameter(false,2))
pfQuest,pfMap,pfQuestMapDropdown,pfQuestCompat,pfDB,pfQuest_config=1,true,"old",true,1,42
assert(not P.HasMap() and not P.Available() and not P.Dropdown() and not P.Tracker())
assert(N.JournalTitle(2)=="Native" and P.Detail(70,"native")=="native")
log("PASS: pfQuest compatibility, missing and changed APIs, safe selection, mixed nodes and filter failures")
