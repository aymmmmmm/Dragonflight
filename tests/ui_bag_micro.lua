-- Offline button fixtures. Use the real module initializers, layout callbacks and BAG_UPDATE.
local log=print
local file=assert(io.open("tests/native.lua","r"))
local src=file:read("*a")
file:close()
assert(loadstring(string.sub(src,1,string.find(src,"local N=DFUI.Tweaks",1,true)-1)))()
DFUI:InitTempDB()
local base,frames=CreateFrame,{}
function CreateFrame(kind,name,parent)
    local t=base(kind,name)
    table.insert(frames,t)
    function t:Show() self.hidden=false end
    function t:Hide() self.hidden=true end
    function t:IsShown() return not self.hidden end
    function t:SetPoint(a,b,c,x,y) self.anchor=b self.x=x self.y=y end
    function t:SetWidth(w) self.w=w end
    function t:SetHeight(h) self.h=h end
    function t:SetTexture(path) self.path=path end
    function t:SetTexCoord(...) self.uv=arg end
    function t:GetRegions() end
    if kind=="Button" then
        -- Suppress the generic native fixture's uppercase method stubs.
        t.Border,t.Icon=false,false
        for _,key in ipairs({"Normal","Highlight","Pushed","Checked"}) do
            local r=CreateFrame("Texture")
            t["Get"..key.."Texture"]=function() return r end
            t["Set"..key.."Texture"]=function(self,path) r:SetTexture(path) end
        end
    end
    return t
end
local registered={}
function DFUI:NewCallbacks(name,c) registered[name]=c end
local function loadModule(name)
    local fn=DFUI.modules[name].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
local function fireEvent(key)
    event=key
    for _,f in ipairs(frames) do
        if rawget(f,key) and f:GetScript("OnEvent") then
            this=f
            f:GetScript("OnEvent")()
        end
    end
end
hooksecurefunc=noop
UIPARENT_MANAGED_FRAME_POSITIONS={}
for _,key in ipairs({"Character","Spellbook","Talent","QuestLog","Socials","WorldMap","MainMenu","Help"}) do
    CreateFrame("Button",key.."MicroButton")
end
local level=9
UnitLevel=function() return level end
loadModule("Micro")
local menu=registered.Micro
menu.switchColor(true)
local low=DFUI.lowLevelTalentsButton
assert(low:IsShown() and not TalentMicroButton:IsShown())
assert(string.find(low:GetNormalTexture().path,"talents-disabled.tga",1,true))
for _,gap in ipairs({0,2,3,15}) do
    menu.microSpacing(gap)
    assert(low.anchor==TalentMicroButton and low.x==0 and low.y==0)
    assert(TalentMicroButton.x==2*(20+gap) and QuestLogMicroButton.x==3*(20+gap))
    assert(DFUI.microMenuContainer.w==8*(20+gap))
end
ShowTWBGQueueMenu,LFT_Toggle,EBCMinimapDropdown,ShowEBCMinimapDropdown=noop,noop,{},noop
menu.microSpacing(3)
assert(DFUI.microMenuContainer.w==11*23 and WorldMapMicroButton.x==8*23)
level=10
fireEvent("PLAYER_LEVEL_UP")
assert(not low:IsShown() and TalentMicroButton:IsShown())
log("PASS micro: low level, four gaps, optional buttons and level transition")

for i=0,3 do
    CreateFrame("Button","CharacterBag"..i.."Slot")
    CreateFrame("Texture","CharacterBag"..i.."SlotIconTexture")
end
CreateFrame("Button","MainMenuBarBackpackButton")
CreateFrame("Texture","MainMenuBarBackpackButtonNormalTexture")
CreateFrame("Button","KeyRingButton")
SetItemButtonTexture=noop
HasKey=function() return true end
ContainerIDToInventoryID=function(i) return i end
GetInventoryItemTexture=function(_,i) if i<4 then return "bag"..i end end
DFUI.Inventory.Init=noop
DFUI.Inventory.Active=function() return true end
DFUI.Inventory.HookBagBar=noop
SetPortraitToTexture=nil
loadModule("Bags")
fireEvent("PLAYER_ENTERING_WORLD")
local pic=CharacterBag0SlotIconTexture
assert(pic.path=="bag1" and pic.w*math.sqrt(2)<=22.001 and pic.uv[1]==4/64)
assert(KeyRingButton.Icon.w==pic.w and KeyRingButton.Icon.path)
assert(not CharacterBag3SlotIconTexture:IsShown())
local function refresh()
    fireEvent("BAG_UPDATE")
    for _,f in ipairs(frames) do
        if rawget(f,"BAG_UPDATE") and f:GetScript("OnUpdate") then f:GetScript("OnUpdate")() end
    end
end
SetPortraitToTexture=function() error("portrait API unavailable") end
refresh()
assert(pic.w==KeyRingButton.Icon.w and pic.path=="bag1")
local calls=0
SetPortraitToTexture=function(icon,path) calls=calls+1 icon:SetTexture(path) end
refresh()
assert(calls==3 and pic.w==22 and pic.h==22 and pic.uv[1]==0 and pic.uv[2]==1)
assert(CharacterBag0Slot.Border.uv[1]==295/512)
log("PASS bags: missing and throwing masks, keyring, empty slot, recovery and border")
