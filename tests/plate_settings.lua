-- Lua 5.0.3. Only local code and disposable tables, no game or WTF access.
local log=print
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
local stop=assert(string.find(src,"for line in io.lines",1,true))
assert(loadstring(string.sub(src,1,stop-1)))()
for _,file in ipairs({"core/core","core/tools","core/typography","core/features","core/tweaks","data/plate_settings",
    "core/nameplate_migration","core/migration","modules/gui/tools"}) do
    dofile(file..".lua")
end
local P,N=DFUI.PlateSettings,DFUI.Tweaks
DFUI.Assist={}
DFUI:NewDefaults("Cooldowns",{enabled={true}})
DFUI_PROFILES.Default={Nameplates={classColor=false,castbar=false,width=138,verticalOffset=0,debuffWhitelist=""}}
DFUI_TweaksMigration={Default={native=true}}
local other=DFUI_TweaksMigration.Default
DFUI:InitTempDB()
local c=DFUI.tempDB.Nameplates
assert(c.enabled and c.renderMode=="full" and not c.rightAttack and not c.useSharedTimers and c.showHostile=="inherit")
local ids,colors,count,shared={},0,0,0
for _,d in ipairs(P.fields) do
    if d.id then
        assert(not ids[d.id] and P.bySource[d.source]==d)
        ids[d.id]=true
        count=count+1
        if d.mod=="Cooldowns" then shared=shared+1 end
        if d.kind=="color" then colors=colors+1 assert(c[d.key.."Alpha"]==1) end
    end
    assert(DFUI.defaults[d.mod][d.key] and P:Valid(d,d.default),d.key)
end
assert(count==107 and colors==13 and shared==6)
for i=1,107 do assert(ids[i]) end
assert(not c.legacy and not c.vpos and not P:Preview("current"))
assert(P:FontPath("Expressway","enUS")==DFUI.env.DFUI_FONT_PATHS.Expressway)
assert(P:FontPath("Expressway","zhTW",true)==P:FontPath("client"))
assert(P:BarPath("unknown")==P:BarPath("bar"))
assert(P:Resource(P.keys.healthTexture,"img:bar_striped")=="bar_striped")
assert(P:Resource(P.keys.timerFont,"font:Expressway.ttf")=="Expressway")
local texture,notice=P:Resource(P.keys.healthTexture,"img:../unknown")
assert(texture=="bar" and notice=="fallback")

assert(P:NormalizeList("#B# a #b#a#")=="a#b")
assert(not P:NormalizeList("a\nb") and not P:NormalizeList(string.rep("x",129)))
assert(not N:CheckValue("Nameplates","minImprovements",3))
assert(not N:CheckValue("Nameplates","zoomBonus",.33))
assert(not N:CheckValue("Nameplates","borderColor",{1,0,0,.5}))
assert(not N:CheckValue("Nameplates","inactiveAlpha",0/0))
log("PASS: SP001-107, retired keys, fonts, locale fallbacks and validation")

ShaguPlates_config={nameplates={friendclassc="1",showcastbar="1",vertical_offset="4",width="190",showhostile="0",
    targetzoom="1",targetzoomval=".40",notargalpha=".37",healthtexture="bad/path",showhp="true",
    legacy="0",vpos="20",debuffs={whitelist="#B#A",blacklist=" a #B#A"},rightclick="1"},
    global={font_unit="Interface\\AddOns\\ShaguPlates\\fonts\\Expressway.ttf",language="frFR"},
    appearance={border={nameplates="-1",default="4",background=".1,.2,.3,.5"},cd={foreign="1"}},
    disabled={nameplates="1"}}
local function row(plan,key)
    for _,v in ipairs(plan.rows) do if v.key==key then return v end end
    error(key)
end
local plan=assert(P:Preview("current"))
assert(plan.disabled and not row(plan,"castbar").chosen and not row(plan,"verticalOffset").chosen)
assert(not row(plan,"debuffWhitelist").chosen and row(plan,"debuffBlacklist").chosen)
assert(row(plan,"legacy").note=="obsolete" and row(plan,"vpos").note=="obsolete")
assert(row(plan,"healthTexture").note=="fallback" and row(plan,"inactiveAlpha").note=="invalid")
assert(row(plan,"showHP").note=="invalid" and row(plan,"rightLook").note=="rightAttack")
assert(row(plan,"friendlyClassColor").note=="classColor")
assert(not row(plan,"foreignText").chosen)
ShaguPlates_config.nameplates.width="200"
assert(not P:Commit(plan))
plan=assert(P:Preview("current"))
P:ChooseGroup(plan,6,true)
assert(not row(plan,"foreignText").chosen)
assert(P:Commit(plan))
assert(c.width==138 and c.verticalOffset==0 and c.debuffWhitelist=="" and c.debuffBlacklist=="a#b")
assert(c.targetZoom and c.zoomBonus==.4 and c.borderSize==4 and c.backgroundColorAlpha==.5)
assert(c.showHostile=="hide" and c.unitFont=="Expressway" and c.settingsLanguage=="frFR")
assert(not c.rightAttack and not DFUI.tempDB.Cooldowns.foreignText)
assert(ShaguPlates_config.nameplates.debuffs.blacklist==" a #B#A" and other==DFUI_TweaksMigration.Default)
assert(not row(P:Preview("current"),"zoomBonus").chosen)
assert(not P:Commit(plan))
DFUI:SetTempDBNoCallback("Nameplates","borderSize",3)
plan=assert(P:Preview("undo"))
assert(row(plan,"borderSize").conflict and not row(plan,"borderSize").chosen)
assert(P:Commit(plan))
assert(c.borderSize==3 and c.backgroundColorAlpha==1 and not c.targetZoom and c.showHostile=="inherit")
plan=assert(P:Preview("undo"))
row(plan,"borderSize").chosen=true
assert(P:Commit(plan))
assert(c.borderSize==2 and not P:Preview("undo"))
log("PASS: NP09 non-destructive preview, explicit false/zero/empty, per-key undo conflicts")


ShaguPlates_profiles={Alt={appearance={cd={foreign="1"}},nameplates={width="214"}}}
ShaguPlates_profiles.Same={nameplates={targetcastbar="0"}}
local same=P:Preview("profile","Same")
assert(row(same,"castTargetOnly").chosen and c.castTargetOnly==false)
assert(P:Commit(same) and DFUI_NameplateMigration.Default.present.castTargetOnly)
local once=DFUI_NameplateMigration.Default.backup
same=P:Preview("profile","Same")
assert(not row(same,"castTargetOnly").chosen)
row(same,"castTargetOnly").chosen=true
assert(not P:Commit(same) and DFUI_NameplateMigration.Default.backup==once)
assert(P:Commit(P:Preview("undo")) and not DFUI_NameplateMigration.Default.present.castTargetOnly)
plan=assert(P:Preview("profile","Alt"))
plan.shared=true
P:ChooseGroup(plan,6,true)
P:ChooseGroup(plan,2,true)
local save=DFUI.SaveTempDB
local original=DFUI_PROFILES.Default
DFUI.SaveTempDB=function(self) save(self) error("simulated write failure") end
assert(not P:Commit(plan) and DFUI_PROFILES.Default==original and c.width==138 and not DFUI.tempDB.Cooldowns.foreignText)
DFUI.SaveTempDB=save
assert(P:Commit(plan) and c.width==214 and DFUI.tempDB.Cooldowns.foreignText and not c.useSharedTimers)
local edit=P:Begin()
edit.draft.borderColor={.1,.2,.3}
edit.draft.borderColorAlpha=.42
edit.draft.debuffWhitelist="a#b"
edit.draft.renderMode="basic"
assert(P:Commit(edit))
local exported=DFUI:SerializeProfile("Default")
assert(not string.find(exported,"DFUI_NameplateMigration",1,true))
local copy=assert(DFUI:DeserializeProfile(exported))
for key,d in pairs(P.keys) do
    local v=copy[d.mod][key]
    if type(v)=="table" then
        for i=1,3 do assert(v[i]==DFUI.tempDB[d.mod][key][i]) end
    else assert(DFUI.tempDB[d.mod][key]==v,key) end
end
plan=P:Preview("undo")
assert(DFUI:CreateProfile("Second") and DFUI:SwitchProfile("Second",true))
assert(not P:Commit(plan))
assert(not P:Preview("undo") and DFUI.tempDB.Nameplates.renderMode=="full")
assert(DFUI:CopyProfile("Default",nil,nil,true) and DFUI.tempDB.Nameplates.width==214 and not P:Preview("undo"))
assert(DFUI:SwitchProfile("Default",true))
assert(DFUI:DeleteProfile("Second",true) and not DFUI_NameplateMigration.Second)
assert(P:Preview("undo"))
local malformed=P:Begin()
malformed.draft.width=432
malformed.draft.borderColorAlpha=2
assert(not P:Commit(malformed) and DFUI.tempDB.Nameplates.width==214)
for _,name in ipairs({"Legacy","Modern","Slim","Adapta"}) do
    local preset=P:Preview("preset",name)
    assert(preset and (name=="Legacy")== (not next(preset.rows)))
    if name=="Modern" then assert(P:Commit(preset) and DFUI.tempDB.Nameplates.healthTexture=="bar_gradient") end
end
local reset=assert(P:Preview("reset"))
assert(P:Commit(reset))
assert(DFUI.tempDB.Nameplates.renderMode=="full" and DFUI.tempDB.Cooldowns.foreignText)
assert(DFUI_NameplateMigration.Default.backup and DFUI_TweaksMigration.Default==other)
log("PASS: profile lifecycle, DFUI1 round-trip, validation, failure rollback, presets and shared timer opt-in")

-- SaveTempDB used to write "basic" even when nobody chose a mode.
for _,name in ipairs({"Untouched","Disabled","Unknown","Custom"}) do
    DFUI_PROFILES[name]={Nameplates={renderMode="basic",enabled=name~="Disabled",matchScale=false}}
    if name~="Unknown" then P:NewProfile(name) end
end
DFUI_NameplateMigration.Custom.present.renderMode=true
DFUI:SetTempDBNoCallback("Nameplates","renderMode","basic")
DFUI:SaveTempDB()
DFUI:InitTempDB()
assert(DFUI.tempDB.Nameplates.renderMode=="basic")
for _,name in ipairs({"Untouched","Disabled","Unknown","Custom"}) do
    local db=DFUI_PROFILES[name].Nameplates
    assert(db.renderMode==(name=="Untouched" and "full" or "basic") and db.matchScale==false,name)
    assert(db.enabled==(name~="Disabled"))
end
log("PASS: upgrade only a tracked untouched basic default, preserve explicit, disabled and unknown profiles")

