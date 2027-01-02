-- Lua 5.0.3. Run from an isolated TOC snapshot with locale and settings font scale.
local log=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local cfg=DFUI.tempDB.PersonalResource
assert(cfg.enabled and cfg.combatOnly and not cfg.combo)
for _,key in ipairs({"enabled","combatOnly","combo"}) do
    local id="PersonalResource."..key
    assert(S.entries[id] and W.routes[id],id)
    local label=S:Title(S.entries[id])
    assert(label and label~="" and not string.find(label,"PersonalResource"),label)
end
local hp,cap,power,maxPower,kind,combat,dead,target,combo=80,100,42,100,0,false,false,true,0
function UnitIsUnit(a,b) return a==b or a=="raid7" and b=="player" end
function UnitIsDeadOrGhost(u) if u=="player" then return dead end return false end
function UnitAffectingCombat(u) return combat end
function UnitExists(u) return u~="target" or target end
function UnitHealth(u) assert(u=="player") return hp end
function UnitHealthMax(u) assert(u=="player") return cap end
function UnitMana(u) assert(u=="player") return power end
function UnitManaMax(u) assert(u=="player") return maxPower end
function UnitPowerType(u) assert(u=="player") return kind end
function GetComboPoints(u) assert(u=="target") return combo end
local cat=arg[4]=="fix"
function UnitClass(u) return "test",cat and "DRUID" or "ROGUE" end
local create,bars,dots,sockets,retry=CreateFrame,{},{},{}
function CreateFrame(t,name,parent)
    local f=create(t,name,parent)
    if t=="StatusBar" then
        table.insert(bars,f)
        function f:SetStatusBarTexture(path) self.barPath=path end
        function f:SetStatusBarColor(r,g,b) self.rgb={r,g,b} end
    elseif t=="Frame" and not name and parent==UIParent then retry=f
    elseif name=="DFUIPersonalResource" then
        function f:CreateTexture()
            local tex=create("Texture",nil,self)
            function tex:SetTexture(path)
                if not self.path and type(path)=="string" then
                    if string.find(path,"point.tga",1,true) then table.insert(dots,self) end
                    if string.find(path,"empty.tga",1,true) then table.insert(sockets,self) end
                end
                self.path=path
            end
            return tex
        end
    end
    return f
end
DFUI_ComboPoints=CreateFrame("Frame")
run("PersonalResource")
CreateFrame=create
local hud,health,resource=DFUIPersonalResource,bars[1],bars[2]
local function send(e,unit)
    assert(hud[e],e)
    event,arg1=e,unit
    fire(hud,"OnEvent")
    event,arg1=nil,nil
end
assert(not hud:IsShown() and not hud:GetScript("OnUpdate"))
assert(health.barPath==resource.barPath and string.find(health.barPath,"personal\\barfill.tga",1,true))
assert(health.rgb[1]==0 and health.rgb[2]==1 and health.rgb[3]==0)
send("PLAYER_ENTERING_WORLD")
assert(not hud:IsShown())
send("PLAYER_REGEN_DISABLED")
assert(hud:IsShown() and health.v==80 and health.high==100 and resource.v==42)
hp=15 send("UNIT_HEALTH","raid7") assert(health.v==15)
hp=65 send("UNIT_HEALTH","party2") assert(health.v==15)
send("UNIT_HEALTH","player") assert(health.v==65)
cap=150 send("UNIT_MAXHEALTH","player") assert(health.high==150)
for i,e in ipairs({"RAGE","FOCUS","ENERGY","MANA"}) do
    kind=math.mod(i,4)
    power,maxPower=0,0 send("UNIT_DISPLAYPOWER","player")
    assert(not resource:IsShown())
    maxPower=100+i send("UNIT_MAX"..e,"player")
    assert(resource:IsShown() and resource.v==0 and resource.high==maxPower)
    power=33+i send("UNIT_"..e,"player") assert(resource.v==power)
    if kind==0 then
        assert(resource.rgb[1]==.1 and resource.rgb[2]==.25 and resource.rgb[3]==1)
    else assert(resource.rgb[1]==DFUI:GetEnv().DFUI_POWER_COLORS[kind][1]) end
end
DFUI.powerColors={[0]={.12,.28,.74}}
DFUI:TriggerCallback("Colors_colorRefresh_changed",true)
assert(resource.rgb[1]==.12)
kind=3 send("UNIT_DISPLAYPOWER","player")
combo=3 send("PLAYER_COMBO_POINTS")
assert(DFUI_ComboPoints:IsShown() and not dots[1])
DFUI:SetTempDB("PersonalResource","combo",true)
assert(not DFUI_ComboPoints:IsShown() and dots[3]:IsShown() and not dots[4]:IsShown())
assert(string.find(dots[1].path,cat and "druid-point.tga" or "rogue-point.tga",1,true))
assert(string.find(sockets[3].path,"active.tga",1,true) and string.find(sockets[4].path,"empty.tga",1,true))
if cat then
    kind=1 send("UNIT_DISPLAYPOWER","player") assert(not dots[1]:IsShown() and DFUI_ComboPoints:IsShown())
    kind=3 send("UNIT_DISPLAYPOWER","player") assert(dots[1]:IsShown() and not DFUI_ComboPoints:IsShown())
end
combo=5 send("PLAYER_COMBO_POINTS") assert(dots[5]:IsShown())
target=false send("PLAYER_TARGET_CHANGED")
assert(not dots[2]:IsShown() and DFUI_ComboPoints:IsShown())
target=true combo=1 send("PLAYER_TARGET_CHANGED")
assert(dots[1]:IsShown() and not dots[2]:IsShown())
send("PLAYER_DEAD") send("UNIT_MANA","player")
assert(not hud:IsShown() and DFUI_ComboPoints:IsShown())
dead=true send("PLAYER_ALIVE") assert(not hud:IsShown())
dead=false send("PLAYER_UNGHOST") assert(hud:IsShown())
hp=0 send("UNIT_HEALTH","player") assert(not hud:IsShown())
hp=90 send("UNIT_HEALTH","player") assert(hud:IsShown() and health.v==90)
send("PLAYER_REGEN_ENABLED") assert(not hud:IsShown() and DFUI_ComboPoints:IsShown())
DFUI:SetTempDB("PersonalResource","combatOnly",false) assert(hud:IsShown())
DFUI:SetTempDB("PersonalResource","combo",false) assert(DFUI_ComboPoints:IsShown())
send("PLAYER_LEAVING_WORLD") assert(not hud:IsShown())
DFUI:SetTempDB("PersonalResource","combatOnly",true)
combat=true cap=0 send("PLAYER_ENTERING_WORLD")
assert(not hud:IsShown() and retry:IsShown())
cap=150 arg1=.5 fire(retry,"OnUpdate")
assert(hud:IsShown() and health.high==150 and not retry:IsShown())
maxPower=0 send("UNIT_MAXMANA","player")
assert(retry:IsShown() and not resource:IsShown())
arg1=8 fire(retry,"OnUpdate") assert(not retry:IsShown())
maxPower=250 send("UNIT_MAXMANA","player") assert(resource:IsShown() and resource.high==250)
for _,wh in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,s in ipairs({1,.8}) do
        viewport(wh[1],wh[2],s)
        send("DISPLAY_SIZE_CHANGED")
        W:Open("战斗提示","PersonalResource.combatOnly")
        assert(A.kind=="Cooldown" and A.mode==4 and A.nt==8)
        assert(A.textures[6].path==health.barPath and A.textures[7].path==resource.barPath)
        for _,k in ipairs({"combo","combatOnly"}) do
            local row=assert(W.rows["PersonalResource."..k],k)
            assert(row:IsShown() and row.input and row.input:IsShown(),k)
        end
        local w,h=DFUI:GetScreenSizeFor(UIParent)
        assert(hud.relative==UIParent and hud.anchor=="TOP" and hud.point=="CENTER" and hud.y==-70)
        assert(math.abs(hud.x)*2+hud.w<=w and math.abs(hud.y)*2+hud.h<=h)
        local pixel=768/wh[2]/s
        local edge=math.max(2,math.floor(1/pixel+.5))*pixel
        local body=121-2*math.floor(12/pixel+.5)*pixel
        assert(math.abs(health.w-body)<.001 and health.w==resource.w)
        assert(health.h==resource.h and math.abs(health.h-math.floor(4.8/pixel+.5)*pixel)<.001)
        assert(math.abs(health.y+edge)<.001 and resource.relative==health and resource.point=="BOTTOM" and resource.y==0)
        assert(math.abs(hud.w-body-2*edge)<.001 and dots[3].relative==resource and dots[3].x==0)
        local regions=0
        DFUI.DrawPersonalResourceSample(function(x,y,width,height,r,g,b,path)
            regions=regions+1
            if regions==6 or regions==7 then
                assert(path==health.barPath and height==health.h and x==-health.w/2)
                assert(math.abs(y-edge-(regions-6)*health.h)<.001)
            elseif regions==11 then
                assert(path==dots[1].path and x+width/2==dots[1].x)
            end
        end,true)
        assert(regions==21)
    end
end
log("PASS personal resource",GetLocale(),arg[2],arg[4] or "main")
