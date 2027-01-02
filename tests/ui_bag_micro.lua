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
    function t:GetWidth() return self.w end
    function t:GetHeight() return self.h end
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
    assert(DFUI.microMenuContainer.w==9*(20+gap))
    assert(DFUIAdventureMicroButton.x==6*(20+gap) and MainMenuMicroButton.x==7*(20+gap))
end
ShowTWBGQueueMenu,LFT_Toggle,EBCMinimapDropdown,ShowEBCMinimapDropdown=noop,noop,{},noop
menu.microSpacing(3)
assert(DFUI.microMenuContainer.w==12*23 and WorldMapMicroButton.x==8*23)
do
    local b=assert(DFUIAdventureMicroButton)
    assert(b.x==9*23 and b.y==0 and b.w==20 and b.h==30 and b:IsShown())
    assert(b.anchor==DFUI.microMenuContainer and MainMenuMicroButton.x==10*23 and HelpMicroButton.x==11*23)
    for _,color in ipairs({false,true}) do
        menu.switchColor(color)
        local function check(t,suffix,u,v)
            if color then assert(string.find(t.path,"book-"..suffix..".tga",1,true))
            else assert(t.uv[1]==u/256 and t.uv[3]==v/512) end
        end
        check(b:GetNormalTexture(),"regular",1,271)
        check(b:GetPushedTexture(),"faded",201,163)
        check(b:GetHighlightTexture(),"highlight",161,163)
        local p=DFUIPvPMicroButton:GetNormalTexture()
        assert(string.find(p.path,"pvp-swords.tga",1,true) and p.uv[3]==(color and 0 or 80/256))
    end
    local original,tooltip=SlashCmdList.DFUIADVENTURE,GameTooltip
    assert(type(original)=="function" and not DFUIAdventureGuide)
    local calls=0
    SlashCmdList.DFUIADVENTURE=function(msg) assert(msg=="") calls=calls+1 end
    GameTooltip={}
    function GameTooltip:SetOwner(t) self.owner=t end
    function GameTooltip:SetText(t) self.title=t end
    function GameTooltip:AddLine(t) self.hint=t end
    function GameTooltip:Show() self.visible=true end
    function GameTooltip:Hide() self.visible=false end
    b:GetScript("OnEnter")()
    assert(GameTooltip.owner==b and GameTooltip.visible and GameTooltip.title==DFUI.L("冒险指南") and GameTooltip.hint)
    b:GetScript("OnLeave")()
    assert(not GameTooltip.visible and calls==0)
    b:GetScript("OnEnter")()
    b:GetScript("OnClick")()
    b:GetScript("OnClick")()
    assert(not GameTooltip.visible and calls==2)
    SlashCmdList.DFUIADVENTURE,GameTooltip=original,tooltip
end
level=10
fireEvent("PLAYER_LEVEL_UP")
assert(not low:IsShown() and TalentMicroButton:IsShown())
log("PASS micro: low level, four gaps, optional buttons and level transition")

-- Execute the actual binding bodies with the same callbacks as mouse clicks.
do
    local xml=assert(io.open("Bindings.xml"))
    local source=xml:read("*a") xml:close()
    local function binding(key)
        local _,_,body=string.find(source,'<Binding name="DFUI_MICRO_'..key..'"[^>]*>(.-)</Binding>')
        assert(body and _G["BINDING_NAME_DFUI_MICRO_"..key],key)
        return assert(loadstring(body))
    end
    local calls={}
    local function click(button)
        local saved,buttonName=this,arg1
        this,arg1=button,"LeftButton"
        button:GetScript("OnClick")()
        this,arg1=saved,buttonName
    end
    for _,button in ipairs({DFUIPvPMicroButton,DFUILFTMicroButton,DFUIEBCMicroButton}) do button.Click=click end
    local pvp,lft,help,radio=binding("PVP"),binding("LFT"),binding("HELP"),binding("RADIO")
    ToggleHelpFrame=function() table.insert(calls,"help") end
    ShowTWBGQueueMenu=function() table.insert(calls,"pvp") end
    LFT_Toggle=function() table.insert(calls,"lft") end
    help() pvp() lft()
    ShowTWBGQueueMenu,LFT_Toggle=nil,nil
    pvp() lft()
    assert(table.concat(calls,",")=="help,pvp,lft")
    ShowTWBGQueueMenu,LFT_Toggle=noop,noop
    ShowEBCMinimapDropdown,EBCMinimapDropdown=nil,nil
    radio()
    ShowEBCMinimapDropdown,EBCMinimapDropdown=noop,{}
    log("PASS micro: actual XML commands, native help, optional handlers and absent providers")
end

-- Legacy EBC uses OnMouseUp. Octo later binds OnClick and turns the old
-- dropdown's Show into a no-op. Counted calls alone cannot catch this.
do
    local button=DFUIEBCMicroButton
    local oldWidth,oldHeight,oldScale=UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale
    function UIParent:GetWidth() return 1366 end
    function UIParent:GetHeight() return 768 end
    function UIParent:GetEffectiveScale() return .8 end
    function button:GetEffectiveScale() return .4 end
    function button:GetTop() return 50 end
    function button:GetLeft() return 0 end
    GameTooltip=CreateFrame("GameTooltip")
    EBC_Minimap=CreateFrame("Button","EBC_Minimap")
    EBC_Minimap:Hide()
    EBCMinimapDropdown=CreateFrame("Frame","EBCMinimapDropdown")
    EBCMinimapDropdown:SetWidth(205) EBCMinimapDropdown:SetHeight(130)
    EBCMinimapDropdown:Hide()
    local legacy=0
    function ShowEBCMinimapDropdown()
        legacy=legacy+1
        if EBCMinimapDropdown:IsShown() then EBCMinimapDropdown:Hide() else EBCMinimapDropdown:Show() end
    end
    EBC_Minimap:SetScript("OnMouseUp",ShowEBCMinimapDropdown)
    local function click()
        this,arg1=button,"LeftButton"
        button:GetScript("OnClick")()
        assert(this==button and arg1=="LeftButton")
    end
    click()
    assert(EBCMinimapDropdown:IsShown() and EBCMinimapDropdown.anchor==button)
    click()
    assert(not EBCMinimapDropdown:IsShown() and legacy==2)
    EBCMinimapDropdown.Show=noop
    local note=CreateFrame("FontString")
    function note:GetObjectType() return "FontString" end
    function note:GetText() return "No stations on air yet" end
    local stopped=0
    local function stop() stopped=stopped+1 OctoRadioRadial:Hide() end
    EBC_Minimap:SetScript("OnClick",function()
        assert(this==EBC_Minimap)
        if not OctoRadioRadial then
            local r=CreateFrame("Frame","OctoRadioRadial")
            r:Hide()
            function r:GetRegions() return note end
            local off=CreateFrame("Button","OctoRadioBtn1",r)
            function off:GetParent() return r end
            off:SetWidth(120) off:SetHeight(22)
            off.octoIsOff=true
            off.label=off:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            off.label:SetText("Off")
            off:SetScript("OnClick",stop)
        end
        if OctoRadioRadial:IsShown() then OctoRadioRadial:Hide() else OctoRadioRadial:Show() end
    end)
    EBCMinimapDropdown.CheckButton1,EBCMinimapDropdown.CheckButton2={},{}
    EBCMinimapDropdown.slider,EBCMinimapDropdown.MuteButton={},{}
    EBCMinimapDropdown.dfRadioPanel=true
    click()
    assert(EBCMinimapDropdown:IsShown() and not OctoRadioRadial and EBCMinimapDropdown.Show==noop)
    click()
    assert(not EBCMinimapDropdown:IsShown() and legacy==2 and stopped==0)
    EBCMinimapDropdown.slider=nil
    click()
    local r=assert(OctoRadioRadial,"DFUI did not open the Octo radio")
    assert(r:IsShown() and r.anchor==button and legacy==2 and not EBCMinimapDropdown:IsShown())
    assert(r.x==r.w/2+6-5 and r.y==6)
    assert(OctoRadioBtn1.anchor==r and note.anchor==r and OctoRadioBtn1:GetScript("OnClick")==stop)
    local total=table.getn(frames)
    click()
    assert(not r:IsShown() and stopped==0)
    EBCMinimapDropdown,ShowEBCMinimapDropdown=nil,nil
    menu.microSpacing(3)
    assert(button:IsShown())
    function button:GetTop() return 1536 end
    function button:GetLeft() return 2712 end
    click()
    assert(r:IsShown() and table.getn(frames)==total and legacy==2)
    assert(r.x==5-r.w/2-6 and r.y==-6)
    OctoRadioBtn1:GetScript("OnClick")()
    assert(stopped==1 and not r:IsShown())
    EBC_Minimap:SetScript("OnClick",function() error("native radio error") end)
    local success=pcall(click)
    assert(not success and this==button)
    EBC_Minimap=nil

    UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale=oldWidth,oldHeight,oldScale
    menu.microSpacing(3)
    assert(not button:IsShown())
    log("PASS radio: legacy toggle, late Octo takeover, empty state, native Off, reuse and missing entry")
end

for i=0,3 do
    CreateFrame("Button","CharacterBag"..i.."Slot").isBag=1
    CreateFrame("Texture","CharacterBag"..i.."SlotIconTexture")
end
CreateFrame("Button","MainMenuBarBackpackButton")
CreateFrame("Texture","MainMenuBarBackpackButtonIconTexture")
CreateFrame("Texture","MainMenuBarBackpackButtonNormalTexture")
CreateFrame("Button","KeyRingButton")
function SetItemButtonTexture(button,path) _G[button:GetName().."IconTexture"]:SetTexture(path) end
HasKey=function() return true end
ContainerIDToInventoryID=function(i) return i end
GetInventoryItemTexture=function(_,i) if i<4 then return "bag"..i end end
DFUI.Inventory.Init=noop
DFUI.Inventory.Active=function() return true end
local bagBarHooks,enters,leaves=0,0,0
DFUI.Inventory.HookBagBar=function(_,button)
    bagBarHooks=bagBarHooks+1
    DFUI.env.HookScript(button,"OnEnter",noop)
    DFUI.env.HookScript(button,"OnLeave",noop)
end
local slot=CharacterBag0Slot
slot:SetScript("OnEnter",function() enters=enters+1 end)
slot:SetScript("OnLeave",function() leaves=leaves+1 end)
local function quantity(button)
    local label=CreateFrame("FontString",button:GetName().."Count")
    function label:SetDrawLayer(layer) self.layer=layer end
    function label:SetText(text) self.value=text end
    return label
end
local own=quantity(slot)
local other=CreateFrame("Button","PeerSlot")
other.isBag=1
local peer=quantity(other)
local bank=CreateFrame("Button","BankFrameBag1")
bank.isBag=1
local bankCount=quantity(bank)
local stock
if arg[2]=="item-button" then
    dofile(assert(arg[3]))
    stock=assert(SetItemButtonCount)
end
if arg[4]=="external" then Bagshui={} end
local function original(button,n)
    if stock then stock(button,n) end
    return button,nil,n
end
SetItemButtonCount=original
SetPortraitToTexture=nil
loadModule("Bags")
fireEvent("PLAYER_ENTERING_WORLD")
do
    local main=MainMenuBarBackpackButtonIconTexture
    assert(string.find(main.path,"bagslots2x.blp",1,true))
    assert(main.uv[1]==1/512 and main.uv[2]==97/512 and main.uv[3]==1/128 and main.uv[4]==97/128)
    for _,key in ipairs({"Highlight","Pushed","Checked"}) do
        local tex=MainMenuBarBackpackButton["Get"..key.."Texture"]()
        assert(tex.path==main.path and tex.uv[1]==99/512 and tex.uv[2]==195/512)
        assert(tex.uv[3]==main.uv[3] and tex.uv[4]==main.uv[4])
    end
    registered.Bags.bagColor({1,1,1})
    assert(not MainMenuBarBackpackButton.Border:IsShown())
    registered.Bags.bagColor({.6,.7,.8})
    assert(MainMenuBarBackpackButton.Border:IsShown())
    registered.Bags.bagColor({1,1,1})
    log("PASS: backpack 10.1 atlas and highlight states")
end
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
-- A bank or third-party bag slot also has isBag. Its count belongs to its
-- own renderer. The native count routine also accepts a missing button.
local failures={}
local function check(ok,msg)
    if not ok then table.insert(failures,msg) end
end
check(SetItemButtonCount==original,"replaced global count function")
check(pcall(SetItemButtonCount,nil,2),"nil button")
local b,middle,n=SetItemButtonCount(other,1)
check(b==other and middle==nil and n==1,"lost provider return tuple")
SetItemButtonCount(bank,2)
SetItemButtonCount(slot,2)
check(not peer.layer and not bankCount.layer,"foreign count layer")
check(own.layer=="ARTWORK","bag bar count layer")
if stock then
    assert(own.value==2 and peer.value==1 and bankCount.value==2)
    SetItemButtonCount(slot,1000) assert(own.value=="*")
    SetItemButtonCount(slot,nil) assert(not own:IsShown())
end
local fade=registered.Bags.hoverShow
local fadeIns=0
UIFrameFadeIn=function(b) if b==MainMenuBarBackpackButton then fadeIns=fadeIns+1 end end
UIFrameFadeOut=noop
local function hover()
    this=slot
    local enter,leave=slot:GetScript("OnEnter"),slot:GetScript("OnLeave")
    if enter then enter() end
    if leave then leave() end
end
fade(false)
local previous=slot:GetScript("OnEnter")
hover()
fade(true) hover()
fade(false)
check(slot:GetScript("OnEnter")==previous,"hover did not restore prior script")
fade(true)
local wrapped,extra=slot:GetScript("OnEnter"),0
local function later() extra=extra+1 wrapped() end
slot:SetScript("OnEnter",later)
fade(false) hover()
fade(true) hover()
fade(false) hover()
check(enters==5 and leaves==5,"original hover callbacks lost or repeated")
check(extra==3 and slot:GetScript("OnEnter")==later,"later addon replaced")
check(fadeIns==2,"stale or repeated fade")
check(bagBarHooks==(Bagshui and 0 or 5),"stacked or unexpected inventory hooks")
do
    local db=DFUI.tempDB.Bags
    db.showBags,db.hoverShow=true,true
    local removed,expired=0,0
    local function setup(button)
        button.IsVisible=button.IsShown
        function button:GetAlpha() return self.alpha end
        function button:SetAlpha(value) self.alpha=value end
        button.alpha=0
    end
    for _,b in ipairs({MainMenuBarBackpackButton,slot,CharacterBag1Slot,CharacterBag2Slot,CharacterBag3Slot,KeyRingButton}) do
        setup(b) b:Show()
    end
    CharacterBag3Slot:Hide()
    function UIFrameFadeRemoveFrame() removed=removed+1 end
    function UIFrameFadeOut(b) if b==slot then expired=expired+1 end end
    local now=1
    function GetTime() return now end
    fade(true)
    local timer
    for _,f in ipairs(frames) do if f.untilTime then timer=f end end
    assert(timer and timer:IsShown())
    DFUI.SetBagBindingMode(true)
    assert(removed==5 and not timer:IsShown() and slot.alpha==1 and MainMenuBarBackpackButton.alpha==1)
    assert(CharacterBag3Slot.alpha==0 and not CharacterBag3Slot:IsShown())
    DFUI.SetBagBindingMode(false)
    assert(timer:IsShown() and db.hoverShow and slot:GetScript("OnEnter")==later)
    now=2 timer:GetScript("OnUpdate")()
    assert(expired==1 and not timer:IsShown())
    db.showBags=false
    DFUI.SetBagBindingMode(true) DFUI.SetBagBindingMode(false)
    assert(removed==5 and not timer:IsShown())
    log("PASS bags: binding reveal, hidden controls, hover fade resumption and retained hooks")
end
assert(not failures[1],table.concat(failures,", "))
log("PASS bags: local counts, native and third-party scripts, repeated hover settings")
