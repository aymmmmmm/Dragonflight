-- Offline only. Both actual manifests, client clock and private tooltip fixtures.
local log=print
DFUI_TEST_TOC=arg[2]
arg[2],arg[3]="1.0","all"
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,plates,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local now=0
function GetTime() return now end
local map,label=CreateFrame(),CreateFrame()
WorldMapFrame,WorldMapFrameAreaLabel=map,label
local zone,level=0,10
function GetCurrentMapContinent() return 1 end
function GetCurrentMapZone() return zone end
function UnitLevel() return level end
do
    local get,alert=GetZoneText,DFUI.Assist.Alert
    local calls,name=0,({zhCN="贫瘠之地",enUS="The Barrens",zhTW="貧瘠之地",deDE="Brachland",
        frFR="Les Tarides",esES="Los Baldíos",ruRU="Степи",koKR="불모의 땅"})[GetLocale()]
    local events=DFUI.Assist.modules.safeZone.events
    GetZoneText=function() return name end
    DFUI.Assist.Alert=function() calls=calls+1 end
    now,level=30,3
    events.ZONE_CHANGED_NEW_AREA()
    events.ZONE_CHANGED()
    assert(calls==1,"localized warning count: "..calls)
    for _,alias in ipairs({"Les Tarides (the Barrens)","Gilneas"}) do
        now,name=now+15,alias
        events.ZONE_CHANGED()
    end
    assert(calls==1,"map-only entry caused a warning")
    GetZoneText,DFUI.Assist.Alert=get,alert
    now,level=0,10
end
local function hover(name)
    map.areaName=name label:SetText(name)
    DFUI.ShowZoneLevels()
    local text=label:GetText()
    DFUI.ShowZoneLevels()
    assert(label:GetText()==text and map.areaName==name)
    return text
end
local localName=({zhCN="赤脊山",enUS="Redridge Mountains",zhTW="赤脊山",deDE="Rotkammgebirge",
    frFR="Les Carmines",esES="Montañas Crestagrana",ruRU="Красногорье",koKR="붉은마루 산맥"})[GetLocale()]
assert(not DFUI.tempDB.WorldMap.zoneLevels and hover(localName)==localName)
DFUI.tempDB.WorldMap.zoneLevels=true
assert(string.find(hover("黑石岛"),"~1–10",1,true))
assert(string.find(hover("Gilneas"),"~39–46",1,true))
DFUI.tempDB.WorldMap.zoneLevels=false DFUI.ShowZoneLevels() assert(label:GetText()=="Gilneas")
DFUI.tempDB.WorldMap.zoneLevels=true
label:SetText("Other map addon") DFUI.ShowZoneLevels() assert(label:GetText()=="Other map addon")
-- OCTO AreaTable names and the older client spellings must both work.
for name,expected in pairs({
    ["北风领"]="~28–34",["Northwind "]="~28–34",["巴洛"]="~29–34",
    ["冷酷海岸"]="~33–38",["月语海岸"]="~52–58",["冰点岩"]="~45–48",
    ["东瘟疫之地"]="ff665953–60",["西瘟疫之地"]="ff665951–58",
    ["东部瘟疫之地"]="ff665953–60",["西部瘟疫之地"]="ff665951–58",
    ["冬泉谷"]="ff665953–60",["逆风小径"]="ff665955–60",
}) do
    assert(string.find(hover(name),expected,1,true),name)
end
local winter=({zhTW="冬泉谷",deDE="Winterquell",frFR="Berceau-de-l'Hiver (Winterspring)",
    esES="Cuna del Invierno",ruRU="Зимние Ключи",koKR="여명의 설원"})[GetLocale()] or "Winterspring"
assert(string.find(hover(winter),"53–60",1,true),winter)
assert(hover("暴风城")=="暴风城" and hover("北风领哨塔")=="北风领哨塔")
assert(string.find(hover(localName),"ff665915–25",1,true))
level=15 assert(string.find(hover("Redridge Mountains"),"79e69915–25",1,true))
level=35 assert(string.find(hover("赤脊山"),"aaaaaa15–25",1,true))
map.poiHighlight=true assert(hover("赤脊山")=="赤脊山")
map.poiHighlight=nil zone=1 assert(hover("赤脊山")=="赤脊山")
zone=0 assert(hover("Unknown")=="Unknown")
local values={[1]="耐久度 51 / 100",[5]="Charges 1 / 2",[17]="耐久度 12 / 80"}
DURABILITY_TEMPLATE="耐久度 %d / %d"
function GetInventoryItemLink(unit,slot) return values[slot] end
local tip={}
function DFUI_Libs.libtipscan:GetScanner() return tip end
function tip:SetInventoryItem(unit,slot) self.line=values[slot] end
function tip:FindText(pattern)
    local i,j,a,b=string.find(self.line,pattern)
    return i,a,b
end
assert(DFUI.LowestDurability()==15)
values[17]="耐久度 0 / 80" assert(DFUI.LowestDurability()==0)
values[17]="耐久度 80 / 80" assert(DFUI.LowestDurability()==51)
values[17],values[1]=nil,nil assert(not DFUI.LowestDurability())

local P=DFUI.Profiler
local native=debug
debug=nil assert(P:Start()=="unsupported")
debug=native
local foreign=function() end
debug.sethook(foreign,"",5000)
assert(P:Start()=="busy" and debug.gethook()==foreign)
debug.sethook()
local function work(name,n)
    local fn=assert(loadstring("local n=0 for i=1,"..n.." do n=n+i end return n","@Interface\\AddOns\\"..name.."\\test.lua"))
    fn()
end
assert(not P:Start())
work("DFUITestA",600000)
now=2 work("DFUITestB",200000)
local rows,total,age=P:Read()
assert(age==2 and total>50 and rows[1].name=="DFUITestA" and rows[2].name=="DFUITestB")
assert(rows[1].share>.71 and rows[1].share<.79)
now=30 rows,total,age=P:Read()
assert(age==30 and rows[1].name=="DFUITestB" and rows[1].share==1)
now=35 rows,total=P:Read() assert(total==0)
debug.sethook(foreign,"",5000)
assert(not P:Read() and P:Stop()=="busy" and debug.gethook()==foreign)
debug.sethook()
P:Toggle()
local f=assert(DFUIProfiler)
assert(f:IsShown() and f:GetScript("OnUpdate") and debug.gethook())
for i=1,10 do work("Example"..i,50000) end
now=37 fire(f,"OnUpdate")
assert(f.rows[1].name:GetText()~="")
arg1=-1 fire(f,"OnMouseWheel") assert(f.offset==1)
P:Toggle()
if debug.gethook() then fire(f,"OnHide") end
assert(not f:IsShown() and not f:GetScript("OnUpdate") and not debug.gethook())
P:Toggle()
now=now+60 fire(f,"OnUpdate")
assert(not debug.gethook() and not f:GetScript("OnUpdate") and f.status:GetText()==DFUI.L("采样已结束"))
P:Toggle() P:Toggle()
fire(f,"OnEvent")
assert(not f:IsShown() and not debug.gethook())
P:Toggle()
local read=P.Read
P.Read=function() error("draw failure") end
now=now+1 fire(f,"OnUpdate") P.Read=read
assert(not debug.gethook() and not f:GetScript("OnUpdate"))
P:Toggle()
-- Simulate the native call hook independently of the actual Lua count tests.
do
local api=debug
local hook,mask,count="external hook","c",0
local installs,restores=0,0
function reset()
    hook,mask,count="external hook","c",0
    restores=restores+1
end
debug={}
function debug.gethook() return hook,mask,count end
function debug.sethook(fn,m,n) installs=installs+1 hook,mask,count=fn,m,n end
debug.getinfo=api.getinfo
assert(P:Start()=="busy")
SetupHook=assert(loadstring("reset()","@Interface/AddOns/Other/extra.lua"))
assert(P:Start()=="busy" and installs==0)
SetupHook=assert(loadstring("reset()","_g"))
mask="l" assert(P:Start()=="busy" and installs==0)
mask="c"
assert(not P:Start() and type(hook)=="function")
local run=assert(loadstring("for i=1,10 do callback() end","@Interface/AddOns/Foo/main.lua"))
callback=hook
run()
local rows,total=P:Read()
assert(total==10 and rows[1].name=="Foo")
assert(not P:Stop() and hook=="external hook" and restores==1)
assert(not P:Stop() and restores==1)
local set=debug.sethook
debug.sethook=function() error("unsupported") end
assert(P:Start()=="unsupported" and hook=="external hook")
debug.sethook=set
assert(not P:Start())
hook=function() end
local foreign=hook
assert(P:Stop()=="reload" and hook==foreign and restores==1)
reset()
SetupHook=assert(loadstring("error('cannot restore')","_g"))
assert(not P:Start() and P:Stop()=="reload")
debug=api
SetupHook=nil
end
log("PASS map levels, durability and 30s Lua sampler",arg[1],DFUI_TEST_TOC)
