-- Lua 5.0.3, isolated addon copy. No player profiles or game client required.
local log=print
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
local stop=assert(string.find(src,"local N=DFUI.Tweaks",1,true))
assert(loadstring(string.sub(src,1,stop-1)))()
DFUI:InitTempDB()
local lang=GetLocale()
local A,C,D=DFUI_Libs.libabsorb,DFUI_Libs.libcast,DFUI_Libs.libdebuff
local T=DFUI.ItemInfo
local O=assert(DFUI_Libs.octoSpells)
-- The spell ID fallback must work even if SpellInfo is not installed or localized.
A.ScanSpellID=function() end
local n,source=A:GetInitial("test shield",1,nil,10193,true)
assert(n==570 and source=="sid#")
assert(A:GetInitial("test shield",1,590,10193,true)==590)
A.ScanSpellID=function() return 600 end
assert(A:GetInitial("test shield",1,nil,10193,true)==600)
assert(DFUI_ShieldByID[19443]==1905 and DFUI_ShieldByID[28609]==920)
assert(DFUI_ShieldByID[10225]==920 and DFUI_ShieldByID[13033]==818)
assert(DFUI_ShieldByID[10901]==942 and not DFUI_ShieldByID[999999])
local frost=({enUS="Frostbolt",zhCN="寒冰箭",zhTW="寒冰箭",frFR="Eclair de givre",
    deDE="Frostblitz",esES="Descarga de Escarcha",koKR="얼음 화살",ruRU="Ледяная стрела"})[lang]
assert(O.casts[frost][1]==1500 and O.casts[frost][5]==3000)
assert(O.castMS[116]==1500 and not O.castMS[8924] and not O.castMS[478])
assert(D:GetDuration(frost,"Rank 1",true,nil,116)==5)
assert(D:GetDuration("unlocalized",nil,true,nil,8924)==12)
assert(D:GetDuration("unknown",nil,true,nil,999999)==0)
local beforeHP,beforePercent,adjust=TargetHPText,TargetHPPercText,DFUI.tempDB.Ui.turtleAdjustments
TargetHPText,TargetHPPercText,DFUI.tempDB.Ui.turtleAdjustments=true,true,true
assert(D:GetDuration("unlocalized",nil,true,nil,8921)==9)
assert(D:GetDuration("unlocalized",nil,true,nil,8924)==18)
assert(D:GetDuration("unlocalized",nil,true,nil,24977)==18)
TargetHPText,TargetHPPercText,DFUI.tempDB.Ui.turtleAdjustments=beforeHP,beforePercent,adjust
SpellInfo=function(i) return frost,"Rank 1","test icon" end
C:Event("guid","START",116,nil)
local cast=assert(C:Get("guid"))
assert(cast.estimated and cast.finish-cast.start==1.5)
C:Event("guid","CAST",116,1250)
cast=assert(C:Get("guid"))
assert(not cast.estimated and cast.finish-cast.start==1.25)
C:Event("guid","FAIL",116)
assert(not C:Get("guid"))
C:Event("guid","START",116,0)
assert(not C:Get("guid"))
C:Event("guid","CHANNEL",116,nil)
assert(not C:Get("guid"))
-- Real item fields precede the snapshot. The optional, stale book cannot mask it.
LibItem_Level={[83427]=66,[999998]=71}
assert(T:Level(83427)==78 and T:Level(70589)==66 and T:Level(999998)==71)
assert(not T:Level(999999))
GetItemStatsField=function(id,field) if id==83427 and field=="itemLevel" then return 79 end end
assert(T:Level(83427)==79)
GetItemStatsField=nil
local v=DFUI_Libs.loadVendorTurtle()
assert(v[70589]==34199 and v[83427]==16656 and v[83005]==8048)
assert(not DFUI_Libs.loadVendorVanilla()[70589])
v[70589]=1
assert(DFUI_Libs.loadVendorTurtle()[70589]==34199)
log("PASS: OCTO shields, rank, observed timings, level and sell prices",lang)

-- No companion files or character saves. Exercise the real DFUI pin adapter
-- with the same stale metadata that a pre-existing marker can contain.
local P=DFUI.MapQuestCompat
local rows={[41645]={lvl=33,min=33,skill=123},[41787]={min=21},[41956]={lvl=55,min=50},
    [41699]={pre={41696,41697,41698}},[41181]={race=256},[999999]={min=27},
    [80705]={},[80706]={},[80707]={pre={80705}},[60041]={pre={60040}},
    [8223]={pre={8223}},[41291]={}}
local pin={node={},IsShown=function() return true end, GetAlpha=function() return 1 end,
    GetParent=function() return WorldMapButton end}
for id,q in pairs(rows) do
    pin.node[id]={questid=id,QTYPE="NPC_START",quest="Test",qmin=q.min,qlvl=q.lvl}
end
pfDB={quests={data=rows}}
pfMap={pins={pin}}
pfDatabase={GetBitByClass=function() return 1 end,GetBitByRace=function() return 1 end,
    QuestFilter=function(self,id,level) return rows[id] and (rows[id].min or 0)<=level end}
pfQuest,pfQuest_history,pfQuest_config={questlog={}},{[41644]=true,[41761]=true,[41696]=true},{}
UnitLevel=function() return 22 end
SLASH_OCTORESTED1=nil
P.IndexPins()
assert(rows[41645].min==33)
SLASH_OCTORESTED1="/rested"
local _,offers=P.IndexPins()
assert(rows[41645].min==22 and rows[41645].skill==123 and rows[41787].min==32)
assert(rows[41956].lvl==60 and rows[41956].min==60 and rows[41181].race==256)
assert(rows[41645].race==589 and rows[41181].class==128)
assert(rows[999999].min==27 and not rows[42201])
assert(offers[41645] and not offers[41787] and not offers[41699])
assert(P.Offer(41645,offers[41645],true).minLevel==22 and pin.node[41645].qmin==33)
pfQuest_history[41697],pfQuest_history[41698]=true,true
_,offers=P.IndexPins()
assert(offers[41699])
UnitLevel=function() return 60 end
pfQuest_history[80704]=true
_,offers=P.IndexPins()
assert(offers[80705] and offers[80706] and not offers[80707])
assert(not rows[80707].pre and not pfQuest_history[80705])
assert(not rows[60041].pre and not offers[60041])
assert(rows[8223].pre[1]==8222 and not offers[8223] and not offers[41291])
pfQuest_history[8222],pfQuest_history[41290]=true,true
pfQuest.questlog[60040]={}
pfQuest_history[80706]=true
_,offers=P.IndexPins()
assert(offers[60041] and offers[80707] and not offers[80705])
assert(offers[8223] and offers[41291])
assert(not pfQuest_history[80705])
pfQuest.questlog[60040]=nil
pfQuest_history[60040]=true
_,offers=P.IndexPins()
assert(not offers[60041])
log("PASS: OCTO minimum, level, all prerequisites, retained metadata and stale pin",lang)
assert(DFUI_QuestXPDB[41645][1]==2950 and DFUI_QuestXPDB[40448][1]==750)
assert(DFUI_QuestXPDB[41087][1]==9550 and DFUI_QuestXPDB[41087][3]==57300)
assert(DFUI_QuestXPDB[41927][1]==2300)
assert(DFUI_QuestXPNames["布莱克沃尔德勋爵二世的骑哨"]==41927)
log("PASS: OCTO updated and newly published rewards",lang)
