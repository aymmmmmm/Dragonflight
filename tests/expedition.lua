-- Isolated account and character snapshots. No WTF access.
local log=print
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a")
f:close()
assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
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
    event,arg1="ADDON_LOADED","Dragonflight"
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
local oldPlates={config={nameplates={width="153"}},previous={custom=true}}
local oldMeter={{width=244}}
DFUI_PlatesCharacter,DFUI_MeterDB=oldPlates,oldMeter
login()
assert(not DFUI_PROFILES[name] and DFUI_PlatesCharacter==oldPlates)
DFUI.tempDB.Auras.playerAuraSize=21
DFUI_FRAMEPOS.PlayerFrame={point="CENTER",ox=57,oy=42}
local before=DFUI:ProfileSnapshot()
assert(DFUI:CreateExpedition())
assert(DFUI_CUR_PROFILE.player==name and DFUI_PlatesCharacter==oldPlates)
assert(not DFUI:CreateExpedition())
login()
check(DFUI.expedition.profile,DFUI:ProfileSnapshot(),"profile")
check(DFUI.expedition.meter,DFUI_MeterDB,"meter")
check(DFUI.expedition.plates,DFUI_PlatesCharacter.config,"plates")
local plates=DFUI.Plates:Read(DFUI_PlatesCharacter.config)
assert(plates.invalid==0,plates.firstInvalid and plates.firstInvalid.path)
assert(plates.config.debuffSize==18 and plates.config.debuffSpacing==2 and plates.config.debuffOffset==5)
assert(DFUI.tempDB.Auras.playerAuraSize==17 and DFUI.tempDB.Auras.buffBarSize==26)
DFUI_MeterDB[1].width=210
DFUI_PlatesCharacter.config.nameplates.width="123"
DFUI.tempDB.Auras.playerAuraSize=23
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
assert(DFUI:SwitchProfile(name,true))
login()
assert(DFUI_MeterDB[1].width==190 and DFUI_PlatesCharacter.config.nameplates.width=="120")
DFUI_MeterDB[1].width=255
DFUI_PlatesCharacter.config.nameplates.width="171"
login()
assert(DFUI_MeterDB[1].width==255 and DFUI_PlatesCharacter.config.nameplates.width=="171")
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
startup(true)
startup(false)
log("PASS: missing template startup and logout after interrupted login",arg[1])
