-- One typed catalog drives the editor, profile validation and read-only import.
-- SP001..107 follow ShaguPlates 5.4.21 (MIT). The two obsolete keys have no defaults.
local P = { fields={}, keys={}, bySource={}, groups={}, presets={} }
DFUI.PlateSettings = P
local fonts = {"client","BigNoodleTitling","Continuum","DieDieDie","Expressway","Homespun","Hooge",
    "Myriad-Pro","PT-Sans-Narrow-Bold","PT-Sans-Narrow-Regular"}
local regional = {
    enUS={"ARIALN","MORPHEUS","SKURRI"}, koKR={"2002","2002B","ARIALN","K_Damage","K_Pagetext"},
    zhCN={"ARIALN","FZBWJW","FZJZJW","FZLBJW","FZXHJW","FZXHLJW"}
}
regional.zhTW=regional.zhCN
local regionalDefault={zhCN="FZXHLJW",zhTW="FZXHLJW",koKR="2002"}
local regionalIds={}
for _,names in pairs(regional) do for _,id in ipairs(names) do regionalIds[id]=true end end
local function includes(t,v)
    for _,item in ipairs(t) do if item==v then return true end end
end
local region = regional[GetLocale()] or regional.enUS
for _,id in ipairs(region) do table.insert(fonts,id) end
local textures = {"bar","bar_tukui","bar_elvui","bar_gradient","bar_striped","wow_status","wow_skill"}
local builtin = {wow_status="Interface\\TargetingFrame\\UI-StatusBar",
    wow_skill="Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar"}
local languages = {"enUS","esES","frFR","koKR","ruRU","zhCN","zhTW","deDE"}
local locale = includes(languages,GetLocale()) and GetLocale() or "enUS"
local visibility = {"inherit","show","hide"}
local fraction = {0,1,.05}
local pixels = {-500,500,1}
local size = {6,64,1}
local function field(id,group,source,key,default,spec)
    local mod="Nameplates"
    if string.find(key,"^Cooldowns%.") then mod,key="Cooldowns",string.sub(key,11) end
    local kind=type(default)
    if spec=="list" then kind="list"
    elseif type(spec)=="table" and type(spec[1])=="string" then kind="choice"
    elseif kind=="table" then kind="color" end
    local def={id=id,group=group,source=source,mod=mod,key=key,kind=kind,default=default,spec=spec}
    P.keys[key]=def
    if source then P.bySource[source]=def end
    if group then
        P.groups[group]=P.groups[group] or {}
        table.insert(P.groups[group],def)
        table.insert(P.fields,def)
    end
    if not (DFUI.defaults[mod] and DFUI.defaults[mod][key]) then
        -- The custom panel renders these controls in pages and edits a draft.
        DFUI:NewDefaults(mod,{[key]={default}})
    end
    if kind=="color" then field(nil,nil,nil,key.."Alpha",1,{0,1}) end
end

-- Retain the three basic switches and use the ordinary DFUI dropdown for fast rollback.
DFUI:NewDefaults("Nameplates",{renderMode={"full","dropdown",{"basic","full"},nil,
    "原生姓名板",30,"姓名板模式（basic 基础 / full 完整）","切换需重载。完整模式由 DFUI 内置，按角色保存。请停用外部姓名板插件。"}})
field(nil,1,nil,"enabled",true)
field(nil,1,nil,"renderMode","full",{"basic","full"})
field(nil,1,nil,"matchScale",true)
field(nil,1,nil,"classColor",true)
field(nil,6,nil,"useSharedTimers",false)
field(nil,7,nil,"rightAttack",false)
field(nil,2,nil,"plateLayout","legacyLayout",{"legacyLayout","dragonflight"})
field(nil,5,nil,"importantCasts",false)
field(nil,5,nil,"prioritizeDebuffs",false)
field(nil,5,nil,"debuffSpacing",1,{0,12,1})
field(nil,3,nil,"friendlyNameOnly",false)
field(nil,7,nil,"nameOnlyThrough",false)
field(nil,4,nil,"attackMarker",false)
field(nil,4,nil,"controlMarker",false)
P.extensions={rightAttack=true,useSharedTimers=true,plateLayout=true,importantCasts=true,
    debuffSpacing=true,prioritizeDebuffs=true,friendlyNameOnly=true,nameOnlyThrough=true,attackMarker=true,controlMarker=true}

-- Presentation only. One representative per triage.csv row, in display order.
-- SettingRows supplies the other full-mode members, SettingTiers the three folds.
P.commonRows={
    {"plateLayout","姓名板布局"},
    {"showHostile","敌方与友方显示方式"},
    {"friendlyNameOnly","满血友方只显示姓名"},
    {"enemyClassColor","血条用职业色"},
    {"showHP","生命值文字"},
    {"targetGlow","目标强调"},
    {"castbar","头顶施法条"},
    {"castTargetOnly","施法条范围与重要法术高亮"},
    {"showDebuffs","减益图标"},
    {"combatBar","仇恨变色"},
}
-- Short captions keyed by full-mode fields, independent of basic switches.
P.commonOptions={
    showHostile="敌方",showFriendly="友方",enemyClassColor="敌方",friendlyClassColor="友方",
    targetGlow="发光",targetHighlight="边框",targetZoom="放大",
    castbar="施法条",castSpellName="法术名",castTargetOnly="仅目标",importantCasts="高亮重要法术",
    showDebuffs="图标",prioritizeDebuffs="关键优先",ownDebuffs="仅自己施加",
    combatBar="血条",attackMarker="攻击对象标记",combatBorder="边框",
}

-- New characters and explicit style adoption share these values. Preserve interaction,
-- visibility, player offsets, zoom, fonts, lists and shared cooldown settings.
P.dragonflight={
    {plateLayout="dragonflight",width=110-12*2,healthHeight=4,castHeight=8,verticalHealth=false},
    {blizzardBorder=false,borderSize=1,pixelPerfect=true,targetHighlight=true,
        highlightColor={1,1,1},borderEnemy=false,borderNeutral=false,borderFriendlyNPC=false,
        borderFriendly=false,borderColor={.08,.07,.06},targetGlow=false},
    {raidAnchor="LEFT",raidSize=22,raidY=0,debuffPosition="TOP",castSpellName=true,
        importantCasts=true,prioritizeDebuffs=true},
}

-- Role deltas only. The persisted "dragonflight" scene means no role overrides.
-- Group four is optional. Class colours, cast and aura masters stay player-owned.
P.sceneOrder={"dragonflight","sceneTank","sceneDamage","sceneHeal","scenePvP"}
P.scenes={
    dragonflight={},
    sceneTank={attackMarker=true,controlMarker=true,castTargetOnly=false,inactiveAlpha=.85},
    sceneDamage={castTargetOnly=false,debuffTimers=true,inactiveAlpha=.80},
    sceneHeal={friendlyNameOnly=true,showHP=true,hpFormat="percent",friendlyNameClass=true},
    scenePvP={enemyClassColor=true,friendlyClassColor=true,friendlyNameClass=true,
        totemIcons=true,castTargetOnly=false,inactiveAlpha=.90},
}
function P:RequiresEnhanced(d)
    return d.key=="attackMarker" or d.key=="controlMarker" or d.id and d.id>=70 and d.id<=79
end

-- 上级关闭时，这些设置不影响画面。列出多个上级时，任意一个开启即可生效。
-- 只供设置界面显示原因和置灰，渲染代码不读取此表。
local combat={"combatBorder","combatBar"}
P.parents={
    enemyClassColor={"classColor"},friendlyClassColor={"classColor"},friendlyNameClass={"classColor"},
    unitFont={"useUnitFont"},unitFontSize={"useUnitFont"},hiDPI={"pixelPerfect"},
    hpAlign={"showHP"},hpFormat={"showHP"},shortNumbers={"showHP"},estimateHP={"showHP"},
    minImprovements={"estimateHP"},minDamageFraction={"estimateHP"},
    stateOnMe=combat,stateOnOther=combat,stateNoTarget=combat,stateCasting=combat,
    onMeColor={"stateOnMe"},onOtherColor={"stateOnOther"},noTargetColor={"stateNoTarget"},castingColor={"stateCasting"},
    castTargetOnly={"castbar"},castSpellName={"castbar"},castHeight={"castbar"},importantCasts={"castbar"},
    debuffPosition={"showDebuffs"},debuffOffset={"showDebuffs"},debuffSize={"showDebuffs"},debuffSpacing={"showDebuffs"},
    debuffStacks={"showDebuffs"},estimateDebuffs={"showDebuffs"},ownDebuffs={"showDebuffs"},debuffFilter={"showDebuffs"},
    debuffBlacklist={"showDebuffs"},debuffWhitelist={"showDebuffs"},prioritizeDebuffs={"showDebuffs"},debuffTimers={"showDebuffs"},
    zoomBonus={"targetZoom"},glowColor={"targetGlow"},highlightColor={"targetHighlight"},
    rightThreshold={"rightLook"},rightAttack={"rightLook"},nameOnlyThrough={"friendlyNameOnly"},
}
P.isParent={plateLayout=true,debuffFilter=true}
for _,list in pairs(P.parents) do
    for _,key in ipairs(list) do P.isParent[key]=true end
end
-- 返回需要先开启的最上层设置。classColor 属于通用设置，由调用方传入。
function P:Parent(key,config,classColor)
    local list=self.parents[key]
    if not list then return end
    local first
    for _,name in ipairs(list) do
        local above=self:Parent(name,config,classColor)
        local on=config[name]
        if name=="classColor" then on=classColor end
        if on and not above then return end
        first=first or above or name
    end
    return first
end

field(1,2,"appearance.border.force_blizz","blizzardBorder",true)
field(2,2,"global.font_unit","unitFont","client",fonts)
field(3,2,"global.font_unit_size","unitFontSize",12,size)
field(4,1,"global.font_default","menuFont","client",fonts)
field(5,1,"global.font_size","menuFontSize",12,size)
field(6,2,"nameplates.name.fontstyle","fontStyle","OUTLINE",{"NONE","OUTLINE","THICKOUTLINE","MONOCHROME"})
field(7,2,"appearance.border.background","backgroundColor",{0,0,0})
field(8,2,"appearance.border.color","borderColor",{0.2,0.2,0.2})
field(9,2,"appearance.border.nameplates","borderSize",2,{-1,5,1})
field(10,2,"appearance.border.pixelperfect","pixelPerfect",true)
field(11,2,"appearance.border.hidpi","hiDPI",true)
field(12,7,"nameplates.vertical_offset","verticalOffset",0,pixels)
field(13,1,"nameplates.showhostile","showHostile","inherit",visibility)
field(14,1,"nameplates.showfriendly","showFriendly","inherit",visibility)
field(15,2,"nameplates.targetglow","targetGlow",true)
field(16,2,"nameplates.glowcolor","glowColor",{1,1,1})
field(17,2,"nameplates.targetzoom","targetZoom",false)
field(18,2,"nameplates.targetzoomval","zoomBonus",.40,fraction)
field(19,2,"nameplates.notargalpha","inactiveAlpha",.75,fraction)
field(20,4,"nameplates.namefightcolor","combatName",true)
field(21,2,"nameplates.width","width",120,{10,600,1})
field(22,2,"nameplates.enemyclassc","enemyClassColor",true)
field(23,2,"nameplates.friendclassc","friendlyClassColor",true)
field(24,4,"nameplates.cpdisplay","comboPoints",false)
field(25,7,"nameplates.clickthrough","clickThrough",false)
field(26,7,"nameplates.overlap","overlap",false)
field(27,7,"nameplates.rightclick","rightLook",true)
field(28,7,"nameplates.clickthreshold","rightThreshold",0.5,{0,5,.01})
field(29,2,"nameplates.totemicons","totemIcons",false)
field(30,2,"nameplates.raidiconpos","raidAnchor","CENTER",{"TOPLEFT","TOP","TOPRIGHT","LEFT","CENTER","RIGHT","BOTTOMLEFT","BOTTOM","BOTTOMRIGHT"})
field(31,2,"nameplates.raidiconoffx","raidX",0,pixels)
field(32,2,"nameplates.raidiconoffy","raidY",-5,pixels)
field(33,2,"nameplates.raidiconsize","raidSize",16,{1,128,1})
field(34,5,"nameplates.showcastbar","castbar",true)
field(35,5,"nameplates.targetcastbar","castTargetOnly",false)
field(36,5,"nameplates.spellname","castSpellName",false)
field(37,5,"nameplates.heightcast","castHeight",8,{1,128,1})
field(38,5,"nameplates.showdebuffs","showDebuffs",true)
field(39,5,"nameplates.debuffs.position","debuffPosition","BOTTOM",{"TOP","BOTTOM"})
field(40,5,"nameplates.guessdebuffs","estimateDebuffs",true)
field(41,5,"nameplates.debuffoffset","debuffOffset",4,pixels)
field(42,5,"nameplates.debuffsize","debuffSize",14,{1,128,1})
field(43,5,"nameplates.debuffs.showstacks","debuffStacks",false)
field(44,5,"nameplates.selfdebuff","ownDebuffs",false)
field(45,5,"nameplates.debuffs.filter","debuffFilter","none",{"none","whitelist","blacklist"})
field(46,5,"nameplates.debuffs.blacklist","debuffBlacklist","","list")
field(47,5,"nameplates.debuffs.whitelist","debuffWhitelist","","list")
field(48,2,"nameplates.outfriendly","borderFriendly",false)
field(49,2,"nameplates.outfriendlynpc","borderFriendlyNPC",true)
field(50,2,"nameplates.outneutral","borderNeutral",true)
field(51,2,"nameplates.outenemy","borderEnemy",true)
field(52,2,"nameplates.targethighlight","targetHighlight",false)
field(53,2,"nameplates.highlightcolor","highlightColor",{1,1,1})
field(54,2,"nameplates.health.offset","healthOffset",-4,pixels)
field(55,2,"nameplates.heighthealth","healthHeight",8,{1,128,1})
field(56,2,"nameplates.healthtexture","healthTexture","bar",textures)
field(57,4,"nameplates.showhp","showHP",false)
field(58,4,"nameplates.hptextpos","hpAlign","RIGHT",{"LEFT","CENTER","RIGHT"})
field(59,4,"nameplates.hptextformat","hpFormat","curmaxs",{"percent","cur","curperc","curmax","curmaxs","curmaxperc","curmaxpercs","deficit"})
field(60,3,"nameplates.enemynpc","hideEnemyNPC",false)
field(61,3,"nameplates.enemyplayer","hideEnemyPlayer",false)
field(62,3,"nameplates.neutralnpc","hideNeutral",false)
field(63,3,"nameplates.friendlynpc","hideFriendlyNPC",false)
field(64,3,"nameplates.friendlyplayer","hideFriendlyPlayer",false)
field(65,3,"nameplates.critters","hideCritter",true)
field(66,3,"nameplates.totems","hideTotem",true)
field(67,3,"nameplates.fullhealth","keepInjured",true)
field(68,3,"nameplates.target","keepTarget",true)
field(69,2,"nameplates.verticalhealth","verticalHealth",false)
field(70,4,"nameplates.outcombatstate","combatBorder",true)
field(71,4,"nameplates.barcombatstate","combatBar",false)
field(72,4,"nameplates.ccombatthreat","stateOnMe",true)
field(73,4,"nameplates.ccombatnothreat","stateOnOther",true)
field(74,4,"nameplates.ccombatstun","stateNoTarget",true)
field(75,4,"nameplates.ccombatcasting","stateCasting",false)
field(76,4,"nameplates.combatthreat","onMeColor",{.7,.2,.2})
field(77,4,"nameplates.combatnothreat","onOtherColor",{.7,.7,.2})
field(78,4,"nameplates.combatstun","noTargetColor",{.2,.7,.7})
field(79,4,"nameplates.combatcasting","castingColor",{.7,.2,.7})
field(80,4,"global.libhealth","estimateHP",true)
field(81,4,"global.libhealth_hit","minImprovements",4,{1,2,4,8,16})
field(82,4,"global.libhealth_dmg","minDamageFraction",.05,fraction)
field(83,4,"unitframes.abbrevnum","shortNumbers",true)
field(84,2,"unitframes.abbrevname","shortNames",true)
field(85,6,"appearance.cd.milliseconds","timerTenths",true)
field(86,6,"appearance.cd.lowcolor","timerLow",{1,.2,.2})
field(87,6,"appearance.cd.normalcolor","timerSeconds",{1,1,1})
field(88,6,"appearance.cd.minutecolor","timerMinutes",{.2,1,1})
field(89,6,"appearance.cd.hourcolor","timerHours",{.2,.5,1})
field(90,6,"appearance.cd.daycolor","timerDays",{.2,.2,1})
field(91,6,"appearance.cd.threshold","Cooldowns.totalThreshold",2,{0,86400,.01})
field(92,6,"appearance.cd.font","timerFont","BigNoodleTitling",fonts)
field(93,6,"appearance.cd.font_size","timerSize",12,size)
field(94,6,"appearance.cd.font_size_blizz","Cooldowns.blizzardSize",12,size)
field(95,6,"appearance.cd.font_size_foreign","Cooldowns.foreignSize",12,size)
field(96,6,"appearance.cd.debuffs","debuffTimers",true)
field(97,6,"appearance.cd.blizzard","Cooldowns.blizzardText",false)
field(98,6,"appearance.cd.foreign","Cooldowns.foreignText",false)
field(99,6,"appearance.cd.hideanim","Cooldowns.hideForeignSwipe",false)
field(100,6,"appearance.cd.dynamicsize","dynamicTimer",true)
field(101,1,"global.language","settingsLanguage",locale,languages)
field(102,1,"global.force_region","regionFont",true)
field(103,1,"gui.reloadmarker","reloadMarker",false)
field(104,1,"gui.showdisabled","showUnsupported",false)
field(105,2,"nameplates.use_unitfonts","useUnitFont",true)
field(106,2,"nameplates.friendclassnamec","friendlyNameClass",false)
field(107,2,"nameplates.showguildname","guildName",false)

-- Only keys consumed by the standalone nameplate module are retained. Legacy
-- only changes chat and cannot reset an existing nameplate configuration.
P.presets.Modern={unitFont="Myriad-Pro",menuFontSize=11,unitFontSize=11,borderColor={.1,.1,.1},
    healthHeight=10,healthTexture="bar_gradient",healthOffset=10}
P.presets.Legacy={}
P.presets.Slim={borderColor={0,0,0},backgroundColor={.1,.1,.1},backgroundColorAlpha=.8,useUnitFont=true}
P.presets.Adapta={borderColor={0,0,0},backgroundColor={.05,.15,.15},backgroundColorAlpha=.75}

P.media=DFUI:GetInfoOrCons("media").."plates\\img\\"

function P:BarPath(id)
    if not includes(textures,id) then id="bar" end
    return builtin[id] or self.media..id
end

function P:FontPath(id,lang,force)
    local db=DFUI.tempDB.Nameplates
    if force==nil then force=db and db.regionFont end
    local language=lang or GetLocale()
    local localFont=regionalDefault[GetLocale()]
    local client=STANDARD_TEXT_FONT or (localFont and "Fonts\\"..localFont..".TTF") or "Fonts\\FRIZQT__.TTF"
    if id=="client" then return client end
    if not includes(fonts,id) then return client,true end
    if includes(region,id) then
        if not force or not regionalDefault[language] or (id~="ARIALN" and includes(regional[language],id)) then
            return "Fonts\\"..id..".TTF"
        end
    elseif not force or not (language=="zhCN" or language=="zhTW" or language=="koKR" or language=="ruRU") then
        local paths=DFUI.env.DFUI_FONT_PATHS
        if paths and paths[id] then return paths[id] end
    end
    return client,true
end

-- Resolved identically for the plate and the settings sample.
function P:TextStyle(c)
    local id=c.useUnitFont and c.unitFont or c.menuFont
    local size=c.useUnitFont and c.unitFontSize or c.menuFontSize
    -- The configured size belongs to the name. Preserve small user-selected sizes.
    local level=math.min(size,math.max(10,size-1))
    local guild=math.min(size,math.max(10,size-2))
    return self:FontPath(id,GetLocale(),c.regionFont),size,c.fontStyle=="NONE" and "" or c.fontStyle,level,guild
end

function P:LevelColor(r,g,b)
    return math.min(1,r+.3),math.min(1,g+.3),math.min(1,b+.3)
end

function P:GuildColor(sameGuild)
    if sameGuild then return 0,.9,0 end
    return .8,.8,.8
end

function P:HealthTextSize(size)
    return math.max(6,size-2)
end

function P:Resource(def,raw)
    if type(raw)~="string" then return nil end
    local path=string.lower(string.gsub(raw,"/","\\"))
    local old="interface\\addons\\shaguplates\\"
    -- Expand the old media aliases before checking the same local whitelist.
    path=string.gsub(path,"^img:",old.."img\\")
    path=string.gsub(path,"^font:",old.."fonts\\")
    if def.spec==fonts and path=="fonts\\frizqt__.ttf" then return "client" end
    for _,id in ipairs(def.spec) do
        local candidate
        if def.spec==fonts then
            candidate=(includes(region,id) and "fonts\\" or old.."fonts\\")..id..".ttf"
        else
            candidate=builtin[id] or old.."img\\"..id
        end
        if path==string.lower(candidate) then return id end
    end
    return def.spec==fonts and "client" or "bar","fallback"
end

function P:NormalizeList(text)
    if type(text)~="string" or string.len(text)>4096 or string.find(text,"[%c|]") then return nil end
    local names,seen={},{}
    for name in string.gfind(text,"[^#]+") do
        name=string.lower(string.gsub(string.gsub(name,"^%s+",""),"%s+$",""))
        if string.len(name)>128 then return nil end
        if name~="" and not seen[name] then
            table.insert(names,name)
            seen[name]=true
        end
    end
    table.sort(names)
    return table.concat(names,"#")
end

function P:Valid(def,v)
    if type(v)~=type(def.default) then return false end
    local spec=def.spec
    if def.kind=="list" then return self:NormalizeList(v)==v end
    -- A profile exported on a different client may use a regional font.
    -- Keep its ID but resolve to the local client font when unavailable.
    if spec==fonts and regionalIds[v] then return true end
    if def.kind=="choice" or def.key=="minImprovements" then return includes(spec,v) or false end
    if def.kind=="number" then
        if not (v>=spec[1] and v<=spec[2]) then return false end
        if not spec[3] then return true end
        local steps=(v-spec[1])/spec[3]
        return math.abs(steps-math.floor(steps+.5))<.000001
    end
    if def.kind=="color" then
        for k in pairs(v) do if k~=1 and k~=2 and k~=3 then return false end end
        for i=1,3 do
            if type(v[i])~="number" or not (v[i]>=0 and v[i]<=1) then return false end
        end
    end
    return true
end

