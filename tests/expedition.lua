-- Isolated account and character snapshots. No WTF access.
local log=print
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a")
f:close()
assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
local installed=string.gsub(DFUI_TEST_TOC,"%.toc$","")
assert(DFUI:GetInfoOrCons("name")==installed)
assert(DFUI:GetInfoOrCons("tex")=="Interface\\AddOns\\"..installed.."\\media\\tex\\")
local function login()
    DFUI.tempDB={}
    DFUI.Plates.active=nil
    DFUI:InitTempDB()
end
local function check(t,actual,path)
    for key,value in pairs(t) do
        local label=path.."."..key
        if type(value)=="table" then check(value,assert(actual[key],label),label)
        else assert(actual[key]==value,label.." "..tostring(value).." vs "..tostring(actual[key])) end
    end
end
-- Simulate an older TOC without the new data file, both for an existing
-- active template and a normal profile. Exercise the real initialization event.
local function startup(fail)
    local script=string.gsub(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1),
        "dofile%(loading%)",'if loading~="data/expedition.lua" then dofile(loading) end')
    assert(loadstring(script))()
    assert(not DFUI.expedition)
    local name="巨龙远征"
    DFUI_PROFILES[name]={Auras={playerAuraSize=21}}
    DFUI_CUR_PROFILE.player=name
    DFUI_NameplateMigration={[name]={version=1,present={},expedition=true}}
    local slot={active=true,plates={config={}},meter={{width=274}}}
    DFUI_CUR_PROFILE.__expeditionWindows=slot
    local ran=false
    DFUI.modules={}
    DFUI:NewMod("Auras",1,function() ran=true end)
    if fail then DFUI.InitTempDB=function() error("simulated interrupted login") end end
    event,arg1="ADDON_LOADED",installed
    local ok,err=pcall(DFUI:GetScript("OnEvent"))
    if fail then assert(not ok and string.find(err,"simulated interrupted login"))
    else
        assert(ok,err)
        assert(ran and DFUI.tempDB.Auras.playerAuraSize==21 and not DFUI:CreateExpedition())
        assert(DFUI_CUR_PROFILE.__expeditionWindows==slot)
        DFUI.tempDB.Auras.playerAuraSize=22
    end
    event="PLAYER_LOGOUT"
    DFUI:GetScript("OnEvent")()
    assert(DFUI_PROFILES[name].Auras.playerAuraSize==(fail and 21 or 22))
end
local name=DFUI.expedition.name
local alerts={"safeHealth","safeBreath","safeElite","safeZone","uiCombatAlert"}
local indicators={"buffs","dispel","prediction","aggro","feedback"}
-- Neither the built-in layout nor profile activation owns player input.
local function forbidden() error("unexpected binding or action change") end
SetBinding,SaveBindings,LoadBindings=forbidden,forbidden,forbidden
PickupAction,PlaceAction,EditMacro=forbidden,forbidden,forbidden
do
    local t=DFUI.expedition
    local allowed={Assist=true,Auras=true,Bars=true,Map=true,Micro=true,Mini=true,Player=true,
        Target=true,Raid=true,WorldMap=true,_FramePos=true}
    for m in pairs(t.profile) do assert(allowed[m],m) end
    for k in pairs(t.profile.Bars) do
        assert(not string.find(k,"^hotkey") and not string.find(k,"^macro"),k)
    end
    assert(t.profile.Raid.clique==nil and t.profile.Raid.clickOnDown==nil)
    for _,key in ipairs(indicators) do assert(t.profile.Raid[key]==nil,key) end
    local expected={}
    for _,key in ipairs(alerts) do expected[key]=true end
    check(expected,t.profile.Assist,"new profile alerts")
    check(t.profile.Assist,expected,"unexpected Assist setting")
    assert(t.meter[1].x==nil and t.meter[1].y==nil)
    local quest=t.profile._FramePos.DFUI_questframe
    assert(quest~=DFUI.defaultFramePos.DFUI_questframe)
    check(DFUI.defaultFramePos.DFUI_questframe,quest,"quest anchor")
    local plate=DFUI.Plates:PresetFields(t.plates,true)
    for _,k in ipairs({"settingsLanguage","clickThrough","rightLook","rightAttack",
            "rightThreshold","debuffWhitelist","debuffBlacklist"}) do assert(plate[k]==nil,k) end
end
local function defaultRoster(d)
    assert(d.groupSortBy=="姓名")
    assert(d.enabled and d.hideParty and d.headers)
    assert(d.partyMode==false and d.collapsed==false and d.combineGroups==false)
end
do
    local profiles,states,plates=DFUI_PROFILES,DFUI_TweaksMigration,DFUI_NameplateMigration
    DFUI_PROFILES={Fix={Chat={enabled=false}},Off={Chat={playerColors=false}},
        Pending={Chat={playerColors=false}},Edited={Chat={playerColors=false}},
        [name]={Chat={playerColors=false}},Custom={Social={classColors=false}}}
    DFUI_TweaksMigration={Pending={pending=true,before={},edits={}},
        Edited={pending=true,before={},edits={["Chat.playerColors"]=true}},[name]={native=true}}
    DFUI_NameplateMigration={[name]={expedition=true}}
    DFUI.Tweaks:BeforeSync()
    local p=DFUI_PROFILES
    assert(p.Fix.Social.classColors and p.Fix.Chat.enabled==false and p.Fix.Chat.playerColors==false)
    assert(p.Off.Social.classColors==false and p.Custom.Social.classColors==false)
    assert(p.Pending.Social.classColors and p.Edited.Social.classColors==false)
    assert(p[name].Social.classColors and p[name].Chat.playerColors==false)
    p[name].Social.classColors=false
    DFUI.Tweaks:BeforeSync()
    assert(p[name].Social.classColors==false)
    DFUI_PROFILES,DFUI_TweaksMigration,DFUI_NameplateMigration=profiles,states,plates
    DFUI.Tweaks.state=nil
end
local oldPlates={config={nameplates={width="153"}},previous={custom=true}}
local oldMeter={{width=244}}
DFUI_PlatesCharacter,DFUI_MeterDB=oldPlates,oldMeter
login()
assert(not DFUI_PROFILES[name] and DFUI_PlatesCharacter==oldPlates)
DFUI.tempDB.Auras.playerAuraSize=21
DFUI_FRAMEPOS.PlayerFrame={point="CENTER",ox=57,oy=42}
DFUI.tempDB.Collector.buttonOrder={"LocalOnly"}
DFUI.tempDB.Bars.hotkeyShow=false
local before=DFUI:ProfileSnapshot()
assert(DFUI:CreateExpedition())
assert(DFUI_CUR_PROFILE.player==name and DFUI_PlatesCharacter==oldPlates)
assert(not DFUI:CreateExpedition())
login()
check(DFUI.expedition.profile,DFUI:ProfileSnapshot(),"profile")
assert(not next(DFUI.tempDB.Collector.buttonOrder))
assert(DFUI.tempDB.Bars.hotkeyShow==DFUI.defaults.Bars.hotkeyShow[1])
assert(not DFUI.tempDB.Assist.autoSell and not DFUI.tempDB.Loot.autoloot)
assert(DFUI.tempDB.Auras.partyAuraX==48 and DFUI.tempDB.Auras.partyAuraY==10)
assert(DFUI.tempDB.Auras.partyEnhanced==false)
assert(DFUI.tempDB.Raid.combineGroups==false and DFUI.tempDB.Raid.sortBy=="职责")
assert(DFUI.tempDB.Raid.buffLayout=="完整优先")
for _,key in ipairs(indicators) do
    assert(DFUI.tempDB.Raid[key]==DFUI.defaults.Raid[key][1],key)
end
DFUI.Assist.FirstRun(DFUI.tempDB.Assist)
for _,key in ipairs(alerts) do assert(DFUI.tempDB.Assist[key]==true,key) end
for key,v in pairs(DFUI.tempDB.Assist) do
    if string.find(key,"^auto") then assert(v==false,key) end
end
assert(not DFUI.tempDB.SuperWoW.autoloot)
defaultRoster(DFUI.tempDB.Raid)
check(DFUI.expedition.meter,DFUI_MeterDB,"meter")
check(DFUI.expedition.plates,DFUI_PlatesCharacter.config,"plates")
local plates=DFUI.Plates:Read(DFUI_PlatesCharacter.config)
assert(plates.invalid==0,plates.firstInvalid and plates.firstInvalid.path)
assert(plates.config.debuffSize==18 and plates.config.debuffSpacing==2 and plates.config.debuffOffset==5)
assert(DFUI.tempDB.Auras.playerAuraSize==17 and DFUI.tempDB.Auras.buffBarSize==26)
DFUI_MeterDB[1].width=210
DFUI_PlatesCharacter.config.nameplates.width="123"
DFUI.tempDB.Auras.playerAuraSize=23
for i,key in ipairs(alerts) do DFUI.tempDB.Assist[key]=math.mod(i,2)==0 end
for i,key in ipairs(indicators) do DFUI.tempDB.Raid[key]=math.mod(i,2)==1 end
assert(DFUI:SwitchProfile("Default",true))
login()
check(before,DFUI:ProfileSnapshot(),"restored")
check(DFUI:ProfileSnapshot(),before,"no extra settings")
-- A second character shares the account profiles but owns its own windows.
local firstChar,firstPos=DFUI_CUR_PROFILE,DFUI_FRAMEPOS
local unit=UnitName
UnitName=function(id) if id=="player" then return "second" end return unit(id) end
local otherPlates={config={nameplates={width="177"}},pendingScene="sceneTank"}
local otherMeter={{width=333}}
DFUI_CUR_PROFILE,DFUI_FRAMEPOS={},{}
DFUI_PlatesCharacter,DFUI_MeterDB=otherPlates,otherMeter
login()
assert(DFUI_CUR_PROFILE.second=="Default" and DFUI_PlatesCharacter==otherPlates)
local external=IsAddOnLoaded
IsAddOnLoaded=function(addon) return addon=="ShaguDPS" or external(addon) end
assert(DFUI:SwitchProfile(name,true))
login()
assert(DFUI_MeterDB[1].width==190 and DFUI_PlatesCharacter.config.nameplates.width=="120")
assert(DFUI_MeterDB[1].visibility==4)
DFUI_MeterDB[1].visibility=1
DFUI_MeterDB[1].width=255
DFUI_PlatesCharacter.config.nameplates.width="171"
login()
assert(DFUI_MeterDB[1].width==255 and DFUI_PlatesCharacter.config.nameplates.width=="171")
assert(DFUI_MeterDB[1].visibility==1)
IsAddOnLoaded=external
assert(DFUI:SwitchProfile("Default",true))
login()
assert(DFUI_PlatesCharacter==otherPlates and DFUI_MeterDB==otherMeter)
assert(otherPlates.pendingScene=="sceneTank" and otherMeter[1].width==333)
UnitName=unit
DFUI_CUR_PROFILE,DFUI_FRAMEPOS=firstChar,firstPos
DFUI_PlatesCharacter,DFUI_MeterDB=oldPlates,oldMeter
login()
check(before,DFUI:ProfileSnapshot(),"first character restored")
assert(DFUI_PlatesCharacter==oldPlates and DFUI_MeterDB==oldMeter)
assert(DFUI:SwitchProfile(name,true))
login()
assert(DFUI_MeterDB[1].width==210 and DFUI_PlatesCharacter.config.nameplates.width=="123")
assert(DFUI.tempDB.Auras.playerAuraSize==23 and DFUI.expedition.profile.Auras.playerAuraSize==17)
assert(not DFUI:CreateExpedition())
for i,key in ipairs(alerts) do assert(DFUI.tempDB.Assist[key]==(math.mod(i,2)==0),key) end
for i,key in ipairs(indicators) do assert(DFUI.tempDB.Raid[key]==(math.mod(i,2)==1),key) end
assert(DFUI.expedition.meter[1].width==190 and DFUI.expedition.plates.nameplates.width=="120")
assert(DFUI:DeleteProfile(name,true))
login()
assert(DFUI_PlatesCharacter==oldPlates and DFUI_MeterDB==oldMeter)
assert(DFUI:CreateExpedition())
login()
assert(DFUI_MeterDB[1].width==190 and DFUI_PlatesCharacter.config.nameplates.width=="120")
assert(DFUI:DeleteProfile(name,true))
login()
assert(DFUI:CreateProfile(name) and DFUI:SwitchProfile(name,true))
login()
assert(DFUI_PlatesCharacter==oldPlates and not DFUI:CreateExpedition())
assert(DFUI:SwitchProfile("Default",true) and DFUI:DeleteProfile(name,true))
local originalSwitch=DFUI.SwitchProfile
DFUI.SwitchProfile=function() return false end
assert(not DFUI:CreateExpedition())
DFUI.SwitchProfile=originalSwitch
assert(not DFUI_PROFILES[name] and not DFUI_NameplateMigration[name] and not DFUI_TweaksMigration[name])
assert(DFUI_CUR_PROFILE.player=="Default" and DFUI_PlatesCharacter==oldPlates and DFUI_MeterDB==oldMeter)
log("PASS: two characters, pending preset preservation and failed activation",arg[1])
log("PASS: expedition template, all profile fields, character windows, switching, deletion and name collision",arg[1])
-- The Fix account and character tables are copied byte for byte by Upgrade.ps1.
DFUI_PROFILES={Main={Chat={enabled=false},Auras={playerAuraSize=21},
    Raid={headers=true,width=78,rows=15,flow="向左，向上换行",hideParty=false},
    ["GUI-Dragonflight"]={guiFontScale=1.3},_FramePos={PlayerFrame={x=123,y=456}}},
    Alt={Auras={playerAuraSize=22}}}
DFUI_CUR_PROFILE,DFUI_FRAMEPOS={player="Main"},{}
DFUI_TweaksMigration,DFUI_NameplateMigration={},{}
for cycle=1,2 do
    login()
    assert(DFUI_CUR_PROFILE.player=="Main" and not DFUI_PROFILES[name])
    assert(DFUI.tempDB.Chat.enabled==false and DFUI.tempDB.Auras.playerAuraSize==21)
    local raid=DFUI.tempDB.Raid
    assert(raid.headers and not raid.hideParty and raid.width==78 and raid.rows==15 and raid.flow=="向左，向上换行")
    assert(raid.combineGroups==(cycle==2) and raid.sortBy==(cycle==1 and "职责" or "姓名"))
    assert(raid.groupSortBy==(cycle==1 and "姓名" or "团队名单"))
    -- Sync fills missing defaults on every profile. Main's edits stay local.
    local alt=DFUI_PROFILES.Alt.Raid
    assert(alt.buffLayout=="完整优先" and raid.buffLayout==(cycle==1 and "完整优先" or "姓名优先"))
    DFUI:SetTempDB("Raid","buffLayout","姓名优先")
    assert(alt.combineGroups==false and alt.sortBy=="职责" and alt.width==64 and alt.groupSortBy=="姓名")
    DFUI:SetTempDB("Raid","groupSortBy","团队名单")
    DFUI:SetTempDB("Raid","combineGroups",true)
    DFUI:SetTempDB("Raid","sortBy","姓名")
    assert(DFUI.tempDB["GUI-Dragonflight"].guiFontScale==1.3)
    assert(DFUI_FRAMEPOS.PlayerFrame.x==123 and DFUI_FRAMEPOS.PlayerFrame.y==456)
    assert(DFUI_PROFILES.Alt.Auras.playerAuraSize==22)
    assert(DFUI.tempDB.Social.classColors==(cycle==1))
    assert(not DFUI_TweaksMigration.Main.before.Social)
    DFUI:SetTempDB("Social","classColors",false)
    DFUI:SaveTempDB()
end
log("PASS: Fix profile selection, false, layout, font, second profile and repeat login",arg[1])
do
    local function oldRaid()
        return {Raid={enabled=false,hideParty=false,headers=false,width=93,sortBy="姓名"}}
    end
    DFUI_PROFILES={Main=oldRaid(),Custom=oldRaid(),Edited=oldRaid(),Partial=oldRaid(),Native=oldRaid(),Fresh=oldRaid()}
    DFUI_PROFILES.Custom.Raid.partyMode=true
    DFUI_TweaksMigration={
        Main={pending=true,before={},edits={}},
        Custom={pending=true,before=oldRaid(),edits={}},
        Edited={pending=true,before={},edits={["Raid.enabled"]=true,["Raid.hideParty"]=true}},
        Partial={pending=true,before={},edits={["Raid.enabled"]=true}},
        Native={native=true},Fresh={pending=true,fresh=true,before={},edits={}},
    }
    DFUI_NameplateMigration={}
    DFUI_CUR_PROFILE={player="Main"}
    login()
    local r=DFUI.tempDB.Raid
    assert(r.enabled and r.hideParty and not r.partyMode and not r.headers and r.width==93 and r.sortBy=="姓名")
    for _,key in ipairs({"Custom","Edited","Native","Fresh"}) do
        local d=DFUI_PROFILES[key].Raid
        assert(d.enabled==false and d.hideParty==false and d.headers==false,key)
    end
    assert(DFUI_PROFILES.Custom.Raid.partyMode)
    assert(not DFUI_PROFILES.Partial.Raid.enabled and DFUI_PROFILES.Partial.Raid.hideParty)
    assert(not DFUI_TweaksMigration.Main.before.Raid and not next(DFUI_TweaksMigration.Main.edits))
    DFUI:SetTempDB("Raid","hideParty",false)
    DFUI:SaveTempDB()
    login()
    assert(DFUI.tempDB.Raid.enabled and not DFUI.tempDB.Raid.hideParty)
    assert(DFUI:CreateProfile("RaidNew"))
    defaultRoster(DFUI_PROFILES.RaidNew.Raid)
    log("PASS: raid default routing, inherited false, explicit overrides, independent profiles, reload")
end
local function boot(mode)
    assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
    -- Each boot simulates a separate character, with no prior character windows.
    DFUI_PlatesCharacter,DFUI_MeterDB=nil,nil
    DFUI.modules={}
    DFUI_TweaksMigration,DFUI_NameplateMigration={},{}
    if mode=="legacy" then
        DFUI_PROFILES.Main={Auras={playerAuraSize=22}}
        DFUI_CUR_PROFILE.player="Main"
    elseif mode=="alt" or mode=="switched" then
        DFUI_PROFILES[name]={Auras={playerAuraSize=23}}
        DFUI_NameplateMigration[name]={version=1,present={},expedition=true,newAccount=true}
        if mode=="switched" then DFUI_CUR_PROFILE.player="Default" end
    end
    event,arg1="ADDON_LOADED",installed
    DFUI:GetScript("OnEvent")()
    defaultRoster(DFUI.tempDB.Raid)
    if mode=="legacy" then
        assert(DFUI_CUR_PROFILE.player=="Main" and not DFUI_PROFILES[name])
        assert(DFUI.tempDB.Auras.playerAuraSize==22)
    elseif mode=="switched" then
        assert(DFUI_CUR_PROFILE.player=="Default")
    else
        assert(DFUI_CUR_PROFILE.player=="Default" and DFUI.Presets.welcome)
        assert(not DFUI.tempDB.Assist.autoSell and not DFUI.tempDB.Assist.autoRepair)
        assert(not DFUI.tempDB.Assist.autoAttack and not DFUI.tempDB.Assist.autoLearnReplace)
        assert(not DFUI.tempDB.Loot.autoloot and not DFUI.tempDB.SuperWoW.autoloot)
        if mode=="alt" then
            assert(DFUI_PROFILES[name].Auras.playerAuraSize==23 and DFUI_NameplateMigration[name].newAccount)
        else assert(DFUI_PROFILES.Default and not DFUI_PROFILES[name]) end
    end
end
for _,mode in ipairs({"fresh","legacy","alt","switched"}) do boot(mode) end
log("PASS: fresh account, Fix login, alt and explicit selection",arg[1])
startup(true)
startup(false)
log("PASS: missing template startup and logout after interrupted login",arg[1])
