-- Exercise the real TOC, saved tables and profile codec without a client.
local log=print
DFUI_TEST_TOC=arg[2]
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a") f:close()
local prefix=string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)
local loginFrames=assert(loadstring(prefix.." return frames"))()
DFUI.modules={}
DFUI_TweaksMigration,DFUI_NameplateMigration={},{}
event,arg1="ADDON_LOADED",DFUI:GetInfoOrCons("name")
DFUI:GetScript("OnEvent")()
local K,P=DFUI.Presets,DFUI.Plates
local equal,copy=DFUI.gui.Workspace.SameSnapshot,DFUI.Tweaks.Clone
local reloads,combat=0,false
function UnitAffectingCombat() return combat end
function ReloadUI() reloads=reloads+1 end
local function forbidden() error("unexpected action") end
SetBinding,PickupAction,PlaceAction,EditMacro,SetCVar=forbidden,forbidden,forbidden,forbidden,forbidden
SaveBindings,LoadBindings=forbidden,forbidden
assert(K.welcome and DFUI_CUR_PROFILE.player=="Default")
do
    local opened,original,gate=0,K.Open
    for _,frame in ipairs(loginFrames) do
        if frame.source=="core/first.lua" and frame.PLAYER_LOGIN then gate=frame end
    end
    assert(gate and gate.PLAYER_REGEN_ENABLED)
    K.Open=function(_,page,first) opened=opened+1 assert(page=="welcome" and first) end
    combat=true event="PLAYER_LOGIN" gate:GetScript("OnEvent")()
    assert(opened==0 and K.welcome)
    combat=false event="PLAYER_REGEN_ENABLED" gate:GetScript("OnEvent")() gate:GetScript("OnEvent")()
    assert(opened==1 and not K.welcome)
    K.Open=original
end
for _,k in ipairs(K.automatic) do assert(not DFUI.tempDB.Assist[k]) end
assert(not DFUI.tempDB.Loot.autoloot and not DFUI.tempDB.SuperWoW.autoloot)
local function path(o)
    return o.layout.."/"..o.class.."/"..o.role.."/"..o.scene
end
local function preview(o)
    local t,why=K:Preview(o)
    assert(t,path(o).." "..tostring(why))
    return t
end
local function state()
    return {DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_PlatesCharacter,DFUI_MeterDB,
        DFUI_TweaksMigration,DFUI_NameplateMigration}
end
DFUI_PlatesCharacter={config={unknown={keep=1},nameplates={width="112"}},selectedScene="scenePvP",sceneOverrides={width=112}}
DFUI_MeterDB={DFUI.Meter:Config(1)}
DFUI_MeterDB[1].font=17
DFUI.tempDB.Collector.buttonOrder={"Personal","本地按钮"}
DFUI.tempDB.Bars.hotkeyShow=false
DFUI.tempDB.Bars.macroScale=1
DFUI.tempDB.KeyBinding.enabled=false
DFUI_PlatesCharacter.config=assert(P:PresetConfig(DFUI_PlatesCharacter.config,{
    settingsLanguage="frFR",rightThreshold=1.2,debuffBlacklist="123",debuffSize=21}))
DFUI.tempDB.Raid.clique=true
DFUI.tempDB.Raid.clickOnDown=false
DFUI.tempDB.Bars.mainBarScale=1.1
DFUI.tempDB["GUI-Dragonflight"].guiFontScale=1.3
DFUI:SaveTempDB()
local initial=copy(state())
do
    local opt=K:Options(true)
    opt.layout="expedition"
    opt.scopes.fonts=true
    opt.skip={class=true,role=true,scene=true}
    local after=preview(opt).after
    local d=after.profile
    assert(not d.KeyBinding.enabled and not d.Bars.hotkeyShow and d.Bars.macroScale==1)
    assert(d["GUI-Dragonflight"].guiFontScale==1.3 and equal(d.Collector.buttonOrder,{"Personal","本地按钮"}))
    local plate=P:PresetFields(after.plate)
    assert(plate.settingsLanguage=="frFR" and plate.rightThreshold==1.2 and plate.debuffBlacklist=="123")
    assert(plate.width==120 and plate.debuffSize==18 and plate.debuffSpacing==2)
    assert(equal(initial,state()))
end
local o=K:Options(true)
assert(o.role=="ranged" and o.fork)
o.role,o.scene,o.class="healer","raid","PRIEST"
local plan=preview(o)
do
    local opt=K:Options(true)
    for _,class in ipairs({"ROGUE","DRUID"}) do
        opt.class=class
        for _,location in ipairs({"center","plate","hints"}) do
            opt.comboDisplay=location
            local nextState=preview(opt).after
            assert(nextState.profile.ComboPoints.enabled==(location=="center"))
            assert(P:Read(nextState.plate).config.comboPoints==(location=="plate"))
            assert(nextState.selection.classHints==class)
        end
        opt.comboDisplay=nil
        local prior=preview(opt).after
        assert(prior.profile.ComboPoints.enabled and P:Read(prior.plate).config.comboPoints)
    end
    opt.comboDisplay="hints"
    opt.scopes.bars,opt.scopes.plates=false,false
    local scoped=preview(opt)
    assert(scoped.after.profile.ComboPoints.enabled==scoped.before.profile.ComboPoints.enabled)
    assert(equal(scoped.after.plate,scoped.before.plate))
end
assert(plan.after.profile.Raid.prediction and plan.after.profile.Raid.dispel)
assert(plan.after.meter[1].mode=="healing" and plan.after.meter[1].font==17)
assert(plan.after.plate.unknown.keep==1 and plan.after.profile.Raid.clique)
local code=assert(K:Export(nil,plan.after))
local decoded=assert(K:Import(code))
assert(decoded.selection.classHints=="PRIEST" and decoded.selection.class=="PRIEST" and decoded.meter[1].mode=="healing")
assert(not decoded.profile.Assist and decoded.profile.Raid.clique==nil and not decoded.fields.rightAttack)
assert(not decoded.profile.Collector or not decoded.profile.Collector.buttonOrder)
assert(not decoded.profile.KeyBinding and not decoded.profile.SuperWoW)
local justPlates=assert(K:Import(K:Export({plates=true},plan.after)))
assert(justPlates.selection.classHints==nil)
assert(justPlates.fields.width and not justPlates.meter and not justPlates.profile.Raid)
assert(K:Import(DFUI:SerializeProfile("Default")))
do
    local names="真言术：韧|恢复"
    local profile={Auras={watchNames=names}}
    local s=assert(K:Export(nil,{profile=profile,plate={},meter={}}))
    assert(not string.find(s,"|") and assert(K:Import(s)).profile.Auras.watchNames==names)
    local bad,err=K:Import(s..s)
    assert(not bad and err==K.L("分享码重复，请清空后只粘贴一次"))
    local raw=DFUI:PackPreset(profile,{note="a|b%7C\n"})
    local p,extension=DFUI:UnpackPreset(raw)
    assert(not string.find(raw,"[|%c]") and p.Auras.watchNames==names and extension.note=="a|b%7C\n")
    -- The outer checksum must pass before slicing the byte-counted extension.
    local function wrap(inner,section)
        local body=string.len(section).."~"..section..inner
        local n=0
        for i=1,string.len(body) do n=n+string.byte(body,i) end
        return "DFUI2#"..math.mod(n,65536).."~"..body
    end
    local inner='DFUI1#5684~Auras:watchNames="真言术：韧|恢复"'
    local old=wrap(inner,"{}")
    local pasted=string.gsub(old,"|","||")
    assert(assert(K:Import(pasted)).profile.Auras.watchNames==names)
    local restored,extra=DFUI:UnpackPreset((string.gsub(wrap(inner,'{note="A|B"}'),"|","||")))
    assert(restored.Auras.watchNames==names and extra.note=="A|B")
    assert(not K:Import(pasted.."x"))
    assert(not K:Import(wrap(inner.."x","{}")))
end
do
    local imported=K:Options(false)
    imported.scopes.other=true
    imported.code=DFUI:SerializeProfile(nil,{Raid={width=49},Collector={buttonOrder={"foreign"}}})
    local candidate=preview(imported)
    assert(equal(candidate.after.profile.Collector.buttonOrder,{"Personal","本地按钮"}))
    assert(candidate.info.skipped>=1)
end
local minimal={Raid={width=60}}
for _,bad in ipairs({"","DFUI2#0~",string.sub(code,1,-2),"not a code",code.."1",string.rep("x",131073),
    DFUI:PackPreset(minimal,{plate={width=90000}}),DFUI:PackPreset(minimal,{plate={rightAttack=true}}),
    DFUI:PackPreset(minimal,{meter={{mode="bad"}}}),DFUI:PackPreset(minimal,{extra="unknown"}),
    DFUI:PackPreset(minimal,{selection={class="MAGE",role="tank",layout="compact",scene="raid",classHints="invalid"}}),
    DFUI:PackPreset(minimal,{selection={class="invalid"}})}) do assert(not K:Import(bad)) end
assert(equal(initial,state()) and reloads==0)

-- Every sparse layer must address real settings. Validate all combinations
-- through the same preview and normalization path used at confirmation.
local total=0
if arg[1]=="zhCN" then
    local function checkKeys(layers)
        for name,t in pairs(layers) do
            for m,options in pairs(t) do
                if type(options)=="table" then
                    for k in pairs(options) do
                        assert(m=="_FramePos" or m=="Plate" and DFUI.PlateSettings.keys[k] or
                            DFUI.defaults[m] and DFUI.defaults[m][k],name.."."..m.."."..k)
                    end
                end
            end
        end
    end
    checkKeys(K.classLayer) checkKeys(K.roleLayer) checkKeys(K.sceneLayer) checkKeys({compact=K.compact})
    local a=K:Options(true)
    for _,layout in ipairs(K.layouts) do
        for _,class in ipairs(K.classes) do
            for _,role in ipairs(K.roles) do
                for _,scene in ipairs(K.scenes) do
                    a.layout,a.class,a.role,a.scene=layout,class,role,scene
                    local t=preview(a).after
                    assert(t.selection.classHints==class,path(a))
                    local d=t.profile
                    assert(equal(d.Collector.buttonOrder,{"Personal","本地按钮"}),path(a))
                    assert(d.Raid.enabled and d.Nameplates.renderMode=="full" and d.TargetCast.showBar,path(a))
                    assert(d.Raid.clique and d.Raid.clickOnDown==false and d["GUI-Dragonflight"].guiFontScale==1.3)
                    assert(not d.Assist.autoSell and not d.Assist.autoRepair and not d.Assist.autoAttack and
                        not d.Assist.autoLearnReplace and not d.Loot.autoloot and not d.Loot.autopickup_bop)
                    assert(t.meter[1].mode==(K.roleLayer[role].mode or "damage"),path(a).." mode")
                    if scene=="arena" or role=="pvp" then
                        for _,w in ipairs(t.meter) do assert(w.mode~="threat" or w.visibility==4) end
                    end
                    if role=="healer" then assert(d.Raid.prediction and d.HealPredict.enabled and d.Raid.dispel) end
                    if layout=="compact" then assert(d.Player.frameScale==.9 and d._FramePos.PlayerFrame.ox==200) end
                    local checked=DFUI:ImportCandidate(d,false)
                    for m,items in pairs(d) do for k,v in pairs(items) do
                        assert(equal(checked[m][k],v),path(a).." normalized "..m.."."..k)
                    end end
                    total=total+1
                end
            end
        end
    end
    assert(total==540 and equal(initial,state()))
end

-- A plan is invalidated by combat, changed settings, providers or pending work.
combat=true assert(not K:Commit(plan)) combat=false
DFUI.tempDB.Raid.width=99 assert(not K:Commit(plan)) DFUI.tempDB.Raid.width=initial[1].Raid.width
DFUI_PlatesCharacter.pendingStyle={} assert(not K:Commit(plan)) DFUI_PlatesCharacter.pendingStyle=nil
local loaded=IsAddOnLoaded
GetNumAddOns=function() return 2 end
GetAddOnInfo=function(i) if i==1 then return "Clique","","",0 end return "TWThreat","","",1 end
IsAddOnLoaded=function(id) return id=="ShaguDPS" or id=="TWThreat" or id=="pfQuest" end
Bagshui,ShaguPlates,Clique={},{},{OnClick=forbidden}
assert(not K:Commit(plan))
local ext=K:Options(true)
ext.owners.quest=true ext.owners.clique=false
local result=preview(ext)
assert(result.env.bag and result.env.threat and result.env.plates=="ShaguPlates" and result.env.clique)
assert(result.env.installed.Clique=="disabled" and result.env.loaded.TWThreat)
assert(equal(result.before.plate,result.after.plate) and not result.after.profile.Meter.enabled)
assert(result.after.profile.Assist.linkPfQuest and not result.after.profile.Raid.clique)
-- DFUI1 has no window extension. Its Meter.enabled alone can still start
-- a seeded DFUI window over ShaguDPS unless the provider check runs.
local legacy=K:Options(false)
legacy.code=DFUI:SerializeProfile(nil,{Meter={enabled=true}})
assert(not preview(legacy).after.profile.Meter.enabled,"legacy meter ownership")
legacy.owners.meter=true
assert(preview(legacy).after.profile.Meter.enabled)
legacy.code=DFUI:SerializeProfile(nil,{Raid={width=70}})
legacy.owners={}
assert(preview(legacy).after.profile.Meter.enabled==DFUI.tempDB.Meter.enabled,"unrelated import")
ext.owners.meter=true ext.owners.plates=false ext.owners.bags=false
result=preview(ext)
assert(result.after.profile.Meter.enabled and not result.after.profile.Bags.enabled and not result.after.profile.Nameplates.enabled)
ext.scopes={plates=true}
local restricted=preview(ext)
assert(equal(restricted.before.profile.Bags,restricted.after.profile.Bags))
assert(equal(restricted.before.profile.Meter,restricted.after.profile.Meter))
assert(equal(restricted.before.profile.Raid,restricted.after.profile.Raid))
assert(equal(restricted.before.owners.meter,restricted.after.owners.meter))
IsAddOnLoaded,Bagshui,ShaguPlates,Clique=loaded,nil,nil,nil
GetNumAddOns,GetAddOnInfo=nil,nil
SUPERWOW_VERSION,SetAutoloot="test",forbidden
local enhanced=K:Options(true)
enhanced.role="tank" enhanced.auto.autoloot=true
local withExtension=preview(enhanced)
assert(withExtension.env.loot and withExtension.after.profile.SuperWoW.autoloot)
assert(P:PresetFields(withExtension.after.plate).attackMarker)
SUPERWOW_VERSION,SetAutoloot=nil,nil
local plain=preview(enhanced)
assert(not plain.env.loot and not plain.after.profile.SuperWoW.autoloot and plain.after.profile.Loot.autoloot)
assert(not P:PresetFields(plain.after.plate).attackMarker)
assert(equal(initial,state()))
local function failure(name,fn)
    local original=DFUI[name]
    DFUI[name]=fn
    assert(not K:Commit(plan),name)
    DFUI[name]=original
    assert(equal(initial,state()) and reloads==0,name)
end
failure("SaveTempDB",function() return false end)
failure("CopyProfile",function() error("copy failure") end)
local reload=ReloadUI
ReloadUI=function() error("reload failure") end
assert(not K:Commit(plan) and equal(initial,state()))
ReloadUI=reload
assert(K:Commit(plan))
assert(reloads==1 and DFUI_CUR_PROFILE.player==plan.destination and DFUI_CUR_PROFILE.__simple)
assert(not DFUI_CUR_PROFILE.__setupPending and DFUI_CUR_PROFILE.player_firstRun)
assert(equal(initial[3].Default,DFUI_PROFILES.Default))
assert(K:State().selection.role=="healer" and K:State().install and K:State().last)
local firstUndo=K:Options(false) firstUndo.restore="last"
local previous=preview(firstUndo).after
assert(previous.plateScene=="scenePvP" and previous.plateOverrides.width==112)
assert(equal(DFUI:ProfileSnapshot(),plan.after.profile))
K:PrepareLogin("player") assert(not K.welcome)
DFUI.tempDB={} DFUI:InitTempDB("player")
assert(DFUI.tempDB.Raid.prediction and K:State().selection.role=="healer")
assert(K:State().selection.classHints=="PRIEST")
do
    local no=K:Options(false)
    no.skip.class=true
    local off=preview(no).after
    assert(off.selection.classHints==false)
    assert(K:Import(K:Export(nil,off)).selection.classHints==false)
    local old=K:Options(false)
    old.code=DFUI:PackPreset(minimal,{selection={role="tank",scene="raid",layout="classic",class="WARRIOR"}})
    assert(preview(old).after.selection.classHints=="PRIEST")
    local reset=K:Options(false) reset.reset="combat"
    assert(preview(reset).after.selection.classHints==false)
    K:State().selection.classHints=false
    assert(K:Options(false).skip.class)
    K:State().selection.classHints="PRIEST"
end
local skipped=K:Options(false)
assert(skipped.class=="PRIEST")
skipped.skip={class=true,role=true,scene=true}
local samePlan=preview(skipped)
assert(equal(samePlan.before,samePlan.after) and not K:Commit(samePlan))
-- Simulate manual edits before switching roles.
DFUI.tempDB.Raid.width=79
DFUI.tempDB.Bars.mainBarScale=1.2
DFUI_FRAMEPOS.PlayerFrame={point="LEFT",ox=91,oy=-38}
DFUI_PlatesCharacter.config=assert(P:PresetConfig(DFUI_PlatesCharacter.config,{castHeight=15}))
local partial=K:Options(false)
partial.scopes={raid=true,plates=true,meter=true}
partial.role,partial.class="tank","WARRIOR"
local switch=preview(partial)
assert(switch.after.selection.classHints=="PRIEST")
assert(not partial.fork and switch.after.profile.Raid.width==79)
assert(switch.after.profile.Raid.compact and switch.after.meter[1].mode=="taken")
assert(switch.after.meter[2].mode=="threat")
assert(P:PresetFields(switch.after.plate).castHeight==15)
assert(equal(switch.after.profile.Bars,switch.before.profile.Bars))
assert(equal(switch.after.profile._FramePos,switch.before.profile._FramePos))
assert(equal(switch.after.profile.HealPredict,switch.before.profile.HealPredict))
assert(K:Save("Tank",switch) and not K:Save("Tank",switch) and not K:Save("",switch))
local stored=assert(K:Import(DFUI_CUR_PROFILE.__recipes.Tank))
assert(stored.fields and stored.meter and not stored.profile.Bars and not stored.profile._FramePos)
assert(K:Commit(switch) and reloads==2)
DFUI_MeterDB[1].mode="damage"
local edited=K:Options(false) edited.role="healer"
assert(preview(edited).after.meter[1].mode=="damage")
edited.preserve=false
assert(preview(edited).after.meter[1].mode=="healing")
local restore=K:Options(false)
restore.restore="last"
do
    local gui=DFUI.tempDB["GUI-Dragonflight"]
    gui.globalDarkMode=.5
    gui.globalLookOverrides={["Target.targetDarkMode"]=true,["Player.frameFont"]=true}
    local use=K:Options(false)
    use.preserve=false
    use.code=DFUI:PackPreset({
        ["GUI-Dragonflight"]={globalDarkMode=.4,globalLookOverrides={["Player.playerDarkMode"]=true}},
        Player={playerDarkMode=.4},Target={targetDarkMode=.4},
    },{})
    use.scopes={units=true}
    local selected=preview(use).after.profile["GUI-Dragonflight"]
    assert(selected.globalDarkMode==.5)
    assert(equal(selected.globalLookOverrides,{["Player.frameFont"]=true,["Player.playerDarkMode"]=true}))
    use.scopes.other=true
    assert(preview(use).after.profile["GUI-Dragonflight"].globalDarkMode==.4)
    assert(equal(gui.globalLookOverrides,{["Target.targetDarkMode"]=true,["Player.frameFont"]=true}))
end
local undo=preview(restore)
assert(equal(undo.after.profile,switch.before.profile) and equal(undo.after.plate,switch.before.plate))
assert(K:Commit(undo) and K:State().selection.role=="healer" and K:State().selection.classHints=="PRIEST")
restore.restore="install"
local install=preview(restore)
assert(equal(install.after.profile,plan.after.profile) and equal(install.after.meter,plan.after.meter))
assert(K:Commit(install))
local scoped=K:Options(false)
scoped.code=code scoped.scopes={raid=true}
DFUI.tempDB.Raid.width=75
scoped.preserve=false
local import=preview(scoped)
assert(import.after.profile.Raid.width==58 and import.after.profile.Raid.clique)
assert(equal(import.after.plate,import.before.plate) and equal(import.after.meter,import.before.meter))
assert(K:Commit(import))
local reset=K:Options(false)
reset.module="Player" reset.reset="units"
DFUI.tempDB.Player.frameScale=.8 DFUI.tempDB.Target.frameScale=.8
local single=preview(reset)
assert(single.after.profile.Player.frameScale==DFUI.defaults.Player.frameScale[1] and single.after.profile.Target.frameScale==.8)
reset.module=nil
for _,g in ipairs(K.scopes) do reset.reset=g assert(preview(reset)) end
for _,m in ipairs(K:ResetModules()) do
    reset.module=m reset.reset=K.groups[m] or "other"
    assert(preview(reset))
end
local empty=K:Options(false)
for k in pairs(empty.scopes) do empty.scopes[k]=false end
assert(not K:Preview(empty))
local opts=K:Options(false)
opts.compatOnly=true opts.auto.autoSell=true opts.auto.autoloot=true opts.auto.autoAttack=true
local enabled=preview(opts).after.profile
assert(enabled.Assist.autoSell and enabled.Assist.autoAttack and enabled.Loot.autoloot and not enabled.Assist.autoRepair)
-- Existing character unchanged. New alt cannot inherit automation or write it
-- back to the account even if the account has reached its profile limit.
DFUI_PROFILES.Default.Assist.autoSell=true
DFUI_PROFILES.Default.Assist.autoAttack=true
DFUI_PROFILES.Default.Assist.assistMigrated=true
DFUI_PROFILES.Default.SuperWoW.autoloot=true
DFUI_PROFILES.Default.Loot.autopickup_bop=true
for i=3,10 do DFUI_PROFILES["old"..i]={} end
DFUI_CUR_PROFILE={player="Default"} DFUI_FRAMEPOS={} DFUI.tempDB={}
K:PrepareLogin("player") DFUI:InitTempDB("player")
assert(not K.welcome and DFUI.tempDB.Assist.autoSell and DFUI.tempDB.Assist.autoAttack)
DFUI_CUR_PROFILE={} DFUI_FRAMEPOS={} DFUI_PlatesCharacter=nil DFUI_MeterDB=nil DFUI.tempDB={}
K:PrepareLogin("player") DFUI:InitTempDB("player")
assert(K.welcome and not K:Options(true).fork)
assert(not DFUI.tempDB.Assist.autoSell and not DFUI.tempDB.Assist.autoAttack)
assert(not DFUI.tempDB.Loot.autopickup_bop and not DFUI.tempDB.SuperWoW.autoloot)
DFUI.tempDB.Assist.autoRepair=true
DFUI:SaveTempDB()
assert(DFUI_PROFILES.Default.Assist.autoSell and not DFUI_PROFILES.Default.Assist.autoRepair)
DFUI.tempDB={} K:PrepareLogin("player") DFUI:InitTempDB("player")
assert(K.welcome and DFUI.tempDB.Assist.autoRepair and not DFUI.tempDB.Assist.autoAttack)
-- Expedition overlays the selected visual fields on a character's live windows.
do
    local alerts={"safeHealth","safeBreath","safeElite","safeZone","uiCombatAlert"}
    local indicators={"buffs","dispel","prediction","aggro","feedback"}
    local opt=K:Options(false)
    opt.base,opt.layout,opt.fork=true,"expedition",false
    opt.skip={class=true,role=true,scene=true}
    opt.scopes={layout=true,meter=true,raid=true,plates=true,fonts=true}
    DFUI_MeterDB={}
    local fresh=preview(opt)
    assert(equal(fresh.after.meter,{DFUI.Meter:Config(1,DFUI.expedition.meter[1])}))
    local first=DFUI.Meter:Config(1)
    first.x,first.y,first.hudScale=-271,-245,.8
    first.lock,first.pass,first.overall,first.visibility=true,true,true,4
    first.font,first.titleSize,first.mode=17,15,"healing"
    DFUI_MeterDB={first,DFUI.Meter:Config(2),DFUI.Meter:Config(3)}
    DFUI_MeterDB[2].x=-420
    DFUI_MeterDB[3].visibility=2
    for i,k in ipairs(alerts) do DFUI.tempDB.Assist[k]=math.mod(i,2)==0 end
    for i,k in ipairs(indicators) do DFUI.tempDB.Raid[k]=math.mod(i,2)==1 end
    DFUI:SaveTempDB()
    local old=copy(state())
    local expected=copy(DFUI_MeterDB)
    for k,v in pairs(DFUI.expedition.meter[1]) do expected[1][k]=v end
    local function unchanged(db,prior)
        for _,k in ipairs(alerts) do assert(db.Assist[k]==prior.Assist[k],k) end
        for _,k in ipairs(indicators) do assert(db.Raid[k]==prior.Raid[k],k) end
    end
    for _,scope in ipairs({"meter","layout"}) do
        opt.scopes[scope]=false
        assert(equal(preview(opt).after.meter,DFUI_MeterDB),scope)
        opt.scopes[scope]=true
    end
    local layout=preview(opt)
    assert(equal(layout.after.meter,expected),"layout replaced window preferences")
    unchanged(layout.after.profile,layout.before.profile)
    opt.skip={class=true}
    opt.role,opt.class,opt.scene="healer","PRIEST","raid"
    local healer=preview(opt)
    assert(healer.after.profile.Raid.dispel and healer.after.profile.Raid.prediction)
    assert(equal(healer.after.meter,expected),"role reset hidden or extra windows")
    opt.skip={class=true,role=true,scene=true}
    assert(equal(old,state()),"preview changed live data")
    assert(K:Commit(layout))
    DFUI.tempDB={} DFUI:InitTempDB("player")
    assert(equal(DFUI_MeterDB,expected),"window settings lost on reload")
    unchanged(DFUI.tempDB,layout.before.profile)
    local back=K:Options(false)
    back.restore,back.fork="last",false
    assert(K:Commit(preview(back)))
    DFUI.tempDB={} DFUI:InitTempDB("player")
    assert(equal(DFUI_MeterDB,layout.before.meter),"undo did not restore all windows")
    unchanged(DFUI.tempDB,layout.before.profile)
end
log("PASS presets",arg[1],arg[2],total,"combinations",reloads,"commits")
