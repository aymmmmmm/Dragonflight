-- Lua 5.0.3, client scripts from the locally supplied FrameXML tree.
local log,stock=print,assert(arg[2])
DFUI_TEST_TOC=arg[3] or "Dragonflight.toc"
local fh=assert(io.open("tests/ui_interaction.lua","r"))
local code=fh:read("*a")
fh:close()
local call=assert(loadstring(string.sub(code,1,assert(string.find(code,"DFUI.gui.Base=",1,true))-1).."\nreturn call"))()
DFUI:InitTempDB()
local old=CreateFrame
local made={}
function CreateFrame(kind,name,parent,template)
    local f=old(kind,name,parent)
    table.insert(made,f)
    f.parts={}
    function f:GetRegions() return unpack(self.parts) end
    function f:GetObjectType() return self.kind end
    function f:SetTexture(p) self.path=p return true end
    function f:GetTexture() return self.path end
    function f:SetTexCoord(...) self.uv=arg end
    function f:SetVertexColor(...) self.tint=arg end
    function f:SetTextColor(...) self.color=arg end
    function f:SetTextInsets(...) self.insets=arg end
    function f:SetScrollChild(child) self.child=child end
    function f:SetVerticalScroll(y) self.scroll=y end
    function f:GetVerticalScroll() return self.scroll end
    function f:SetAlpha(a) self.alpha=a end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetBackdrop(b) self.back=b end
    function f:SetBackdropBorderColor(...) self.edge=arg end
    function f:GetBackdropBorderColor() return .2,.4,.8,.9 end
    function f:CreateTexture(n,l)
        local t=CreateFrame("Texture",n,self)
        t.layer=l
        table.insert(self.parts,t)
        return t
    end
    function f:GetLeft() return 300 end
    function f:GetStringHeight() return self.fontSize or 12 end
    function f:SetJustifyV(v) self.jv=v end
    function f:SetJustifyH(h) self.jh=h end
    function f:SetMinMaxValues(a,b) self.min,self.max=a,b end
    function f:GetMinMaxValues() return self.min,self.max end
    function f:SetValue(n)
        self.value=n
        if self:GetScript("OnValueChanged") then call(self,"OnValueChanged",n) end
    end
    if kind=="Button" then
        f.normal=f:CreateTexture()
        f.pushed=f:CreateTexture()
        f.highlight=f:CreateTexture()
        f.disabledArt=f:CreateTexture()
        f.checked=f:CreateTexture()
        function f:GetPushedTexture() return self.pushed end
        function f:GetHighlightTexture() return self.highlight end
        function f:GetDisabledTexture() return self.disabledArt end
        function f:GetCheckedTexture() return self.checked end
        function f:GetNormalTexture() return self.normal end
    end
    if template=="WorldStateCaptureBarTemplate" then
        for _,suffix in ipairs({"LeftBar","RightBar","MiddleBar","LeftIconHighlight","RightIconHighlight"}) do
            f:CreateTexture(name..suffix)
        end
        local b=f:CreateTexture()
        b:SetWidth(173) b:SetTexture("Interface\\WorldStateFrame\\WorldState-CaptureBar")
        local indicator=CreateFrame("Frame",name.."Indicator",f)
        for _,side in ipairs({"Left","Right"}) do
            local arrow=indicator:CreateTexture(name.."Indicator"..side)
            arrow:SetWidth(8)
            arrow:SetTexture("Interface\\WorldStateFrame\\WorldState-CaptureBar")
        end
    end
    return f
end
format=string.format
for _,n in ipairs({"MirrorTimer","QuestLogFrame","WorldStateFrame","DurabilityFrame"}) do dofile(stock.."/"..n..".lua") end
local handle=assert(io.open(stock.."/LFT/LFT.lua","r"))
local lft=handle:read("*a") handle:close()
assert(loadstring(string.sub(lft,assert(string.find(lft,"function LFT_GroupReadyStatusUpdate",1,true)),assert(string.find(lft,"function LFT_ToggleRoleButton",1,true))-1)))()
PlaySoundFile=noop
strfind=string.find
OffhandHasWeapon=function() return false end
local broken=true
GetInventoryAlertStatus=function(i) if broken and i==9 then return 4 end return 0 end
MAINHANDSLOT="Weapon"
GetNumGuildMembers=function() return 8 end
GetGuildRosterInfo=function(i) return "name",nil,nil,nil,nil,nil,nil,nil,i<3 end
for n in string.gfind([[StaticPopup1 StaticPopup1EditBox StaticPopup1WideEditBox StackSplitFrame CoinPickupFrame
    ColorPickerFrame OpacityFrame RaidInfoFrame ScriptErrors LFTGroupReadyFrame LFTGroupReadyStatusFrame
    LFTRoleCheckFrame DropDownList1Backdrop DropDownList1MenuBackdrop ChatMenu EmoteMenu LanguageMenu
    VoiceMacroMenu EBCMinimapDropdown ChatFrameEditBox QuestTimerFrame QuestWatchFrame GameTooltip
    ShoppingTooltip1 ShoppingTooltip2 DFUICompareTooltip1 DFUICompareTooltip2 ItemRefTooltip NewTransmogAlertFrame
    DurabilityFrame TutorialFrame TicketStatusFrame GuildInfoFrame GuildControlPopupFrame StationeryPopupFrame]],"%S+") do
    local f=CreateFrame("Frame",n,UIParent)
    f:SetWidth(300) f:SetHeight(88)
end
local onClick=function() error("skin dispatched a click") end
local popupText=StaticPopup1:CreateFontString("StaticPopup1Text","ARTWORK","GameFontHighlight")
local button=CreateFrame("Button","StaticPopup1Button1",StaticPopup1)
button:SetScript("OnClick",onClick)
local chat=ChatFrameEditBox:CreateTexture("ChatFrameEditBoxLeft")
ChatFrameEditBox.fontSize=14
ChatFrameEditBox:SetHeight(32)
local header=CreateFrame("FontString","ChatFrameEditBoxHeader",ChatFrameEditBox)
function header:GetTextColor() return .4,.9,.2 end
local updates=0
function ChatEdit_UpdateHeader(f) updates=updates+1 end
local splitBG=StackSplitFrame:CreateTexture()
local coinBG=CoinPickupFrame:CreateTexture()
coinBG:SetTexture("Interface\\MoneyFrame\\UI-MoneyFrame")
splitBG:SetTexture("Interface\\MoneyFrame\\UI-MoneyFrame")
for _,s in ipairs({"Okay","Cancel","Left","Right"}) do
    CreateFrame("Button","StackSplit"..s.."Button",StackSplitFrame)
end
CreateFrame("FontString","StackSplitText",StackSplitFrame)
CreateFrame("FontString","StackItemCountText",StackSplitFrame)
dofile(stock.."/StackSplitFrame.lua")
dofile(stock.."/CoinPickupFrame.lua")
floor=math.floor
GetCursorMoney=function() return 0 end
PlaySound=noop
COPPER_PER_SILVER,COPPER_PER_GOLD=100,10000
CreateFrame("FontString","CoinPickupText",CoinPickupFrame)
for _,s in ipairs({"Left","Right"}) do CreateFrame("Button","CoinPickup"..s.."Button",CoinPickupFrame) end
for _,s in ipairs({"Copper","Silver","Gold"}) do CoinPickupFrame:CreateTexture("CoinPickup"..s.."Icon") end
CoinPickupFrame:SetScript("OnHide",CoinPickupFrame_OnHide)
StackSplitFrame:SetScript("OnHide",StackSplitFrame_OnHide)
chat:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Left")
QuestTimerFrame:CreateTexture("QuestTimerHeader")
local weapon=DurabilityFrame:CreateTexture("DurabilityWeapon")
weapon:SetTexCoord(.1,.2,.3,.4)
for _,slot in ipairs(INVENTORY_ALERT_STATUS_SLOTS) do
    local n="Durability"..slot.slot
    if not _G[n] then DurabilityFrame:CreateTexture(n) end
end
DurabilityFrame:CreateTexture("DurabilityOffWeapon")
local check=LFTGroupReadyStatusFrame
for _,v in ipairs({"Tank","Healer","Damage1","Damage2","Damage3"}) do
    check:CreateTexture(check:GetName()..v.."Check"):SetTexture("readycheck-waiting")
end
local title="Watch"
GetNumQuestWatches=function() return 1 end
GetQuestIndexForWatch=function() return 3 end
GetNumQuestLeaderBoards=function() return 1 end
GetQuestLogTitle=function() return title end
GetQuestLogLeaderBoard=function() return "objective","item",false end
NORMAL_FONT_COLOR={r=1,g=.8,b=0}
UIParent_ManageFramePositions=noop
QuestLogTrackTracking=CreateFrame("Texture")
QuestWatchFrame:CreateFontString("QuestWatchQuestName","BACKGROUND","GameFontNormal")
for i=1,30 do
    local line=QuestWatchFrame:CreateFontString("QuestWatchLine"..i,"BACKGROUND","GameFontNormal")
    function line:SetAlpha(v) self.opacity=v end
    function line:GetAlpha() return self.opacity or 1 end
    line:Hide()
end
STATICPOPUP_NUMDIALOGS=4
local original=0
for i=1,3 do
    local name="MirrorTimer"..i
    local frame=CreateFrame("Frame",name,UIParent)
    frame:Hide()
    frame:CreateFontString(name.."Text","OVERLAY","GameFontNormal")
    frame:CreateTexture(name.."Border")
    local bar=CreateFrame("StatusBar",name.."StatusBar",frame)
    bar:SetWidth(195)
    bar:SetScript("OnValueChanged",function() original=original+1 end)
end
Transmog={newTransmogAlert={wonItems={}}}
function Transmog:AddWonItem(id)
    if self.newTransmogAlert.wonItems[1] then
        self.newTransmogAlert.wonItems[1].itemLink=id
        return id
    end
    local f=CreateFrame("Frame","NewTransmogAlertFrame1",NewTransmogAlertFrame)
    CreateFrame("Button","NewTransmogAlertFrame1Icon",f)
    f:CreateFontString("NewTransmogAlertFrame1ItemName","OVERLAY","GameFontNormal")
    f.active=true f.itemLink=id f:CreateTexture("NewTransmogAlertFrame1Backdrop")
    self.newTransmogAlert.wonItems[1]=f
    return id
end
local left,right=CreateFrame("Texture","StationeryBackgroundLeft"),CreateFrame("Texture","StationeryBackgroundRight")
function StationeryPopupButton_OnClick(name)
    left:SetTexture("Interface\\Stationery\\"..name.."1")
    right:SetTexture("Interface\\Stationery\\"..name.."2")
    left:SetTexCoord(0,1,0,198/256)
end
for n in string.gfind([[ScriptErrorsButton EBCMinimapDropdownCheckButton1 EBCMinimapDropdownCheckButton2
    GuildInfoSaveButton GuildInfoCancelButton GuildControlPopupFrameCheckbox1 GuildControlPopupAcceptButton
    TutorialFrameAlertButton1 TutorialFrameCheckButton StationeryPopupButton1 StationeryPopupOkayButton
    ChatMenuButton1 EmoteMenuButton1 LanguageMenuButton1 VoiceMacroMenuButton1 QuestTimer1]],"%S+") do
    CreateFrame("Button",n,UIParent)
end
for n in string.gfind([[RaidInfoInstance1Reset RaidInfoInstance2Reset ScriptErrors_Message QuestTimer1Text
    TutorialFrameTitle TutorialFrameText TicketStatusTitleText TicketStatusTime AlwaysUpFrame1Text]],"%S+") do
    UIParent:CreateFontString(n,"ARTWORK","GameFontNormal")
end
CreateFrame("Frame","AlwaysUpFrame1",UIParent)
NUM_ALWAYS_UP_UI_FRAMES=1
CreateFrame("EditBox","GuildControlPopupFrameEditBox",GuildControlPopupFrame)
CreateFrame("Texture","StationeryPopupButton1NameFrame")
CreateFrame("Texture","DropDownList1Button1Highlight")
CreateFrame("Button","DropDownList1Button1")
CreateFrame("Button","DropDownList1Button1ExpandArrow")
CreateFrame("Frame","DropDownList2Backdrop")
CreateFrame("Frame","DropDownList3Backdrop")
local tank=check:CreateTexture()
tank:SetTexture("Interface\\FrameXML\\LFT\\images\\tank2")
for _,n in ipairs({"OpacitySliderFrame","OpacityFrameSlider"}) do
    local s=CreateFrame("Slider",n)
    s.thumb=s:CreateTexture()
    s.thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Vertical")
    function s:GetThumbTexture() return self.thumb end
end
local resets={40,20}
MAX_RAID_INFOS=2
function GetNumSavedInstances() return 2 end
function GetSavedInstanceInfo(i) return "name",i,resets[i] end
function RaidInfoFrame_Update() return 7 end
function TutorialFrame_Update() TutorialFrame:SetHeight(88) end
TicketStatusFrame:SetWidth(208)
TutorialFrameAlertButton1.normal:SetTexCoord(0,34/64,0,44/64)
local oldLogin=DFUI.Tweaks.Login
local login
DFUI.Tweaks.Login=function(self,fn) login=fn end
dofile("modules/panels/smallwindows.lua")
DFUI.Tweaks.Login=oldLogin
DFUI.tempDB.Ui.enabled=false login()
assert(not StaticPopup1.dfSmallMetal)
DFUI.tempDB.Ui.enabled=true login()
local function asset(t,key)
    assert(t and t.path and string.find(t.path,DFUI.SmallWindowArt[key][1]..".tga",1,true),key)
end
assert(button:GetHeight()==21)
asset(button.pushed,"push") asset(button.disabledArt,"disabled") asset(button.highlight,"over")
StaticPopup1:SetHeight(138) call(StaticPopup1,"OnSizeChanged")
assert(StaticPopup1.back.insets.left==7 and StaticPopup1.dfSmallMetal.corners.tl:GetWidth()==64)
StaticPopup1:SetHeight(88) call(StaticPopup1,"OnSizeChanged")
local corner=StaticPopup1.dfSmallMetal.corners.tl
assert(corner:GetWidth()==64 and corner:GetHeight()==43 and corner.uv[4]==43/64)
assert(StaticPopup1.dfSmallMetal.edges.bot.uv[3]==1-43/64 and StaticPopup1.back.insets.bottom==7)
local popupSource=io.open(stock.."/StaticPopup.lua","r")
if popupSource then
    local script=popupSource:read("*a") popupSource:close()
    local function section(a,b)
        local i=assert(string.find(script,a,1,true))
        return string.sub(script,i,assert(string.find(script,b,i+1,true))-1)
    end
    local scope={StaticPopupDialogs={},CAMP_TIMER="%d seconds",CANCEL="cancel",
        ceil=math.ceil,GetText=function() return "s" end}
    setmetatable(scope,{__index=_G})
    local run=assert(loadstring(section('StaticPopupDialogs["CAMP"]','StaticPopupDialogs["QUIT"]')..
        section("function StaticPopup_Resize(","function StaticPopup_Show(")..
        section("function StaticPopup_OnUpdate(","function StaticPopup_EditBoxOnEnterPressed(")))
    setfenv(run,scope) run()
    local camp=scope.StaticPopupDialogs.CAMP
    assert(camp.timeout==20 and camp.button1=="cancel" and not camp.button2)
    local cancel=0
    scope.CancelLogout=function() cancel=cancel+1 end
    local p=StaticPopup1
    p.which="CAMP" p.timeleft=20
    popupText:SetText("20 seconds") popupText:SetHeight(15)
    scope.StaticPopup_Resize(p,"CAMP") call(p,"OnSizeChanged")
    scope.StaticPopup_OnUpdate(p,1)
    assert(popupText:GetText()=="19 seconds" and p:GetWidth()==320 and p:GetHeight()==76)
    assert(corner:GetHeight()==37 and corner.uv[4]==37/64 and corner:GetWidth()==64)
    camp.OnAccept() assert(cancel==1)
    p.which=nil p.timeleft=nil p.maxHeightSoFar=nil p.maxWidthSoFar=nil
    p:SetWidth(300) p:SetHeight(88) call(p,"OnSizeChanged")
    log("PASS: CAMP 20 to 19, cancel, original resize and cropped diamond UV")
end
asset(StackSplitLeftButton.disabledArt,"leftOff") asset(CoinPickupRightButton.pushed,"rightDown")
asset(OpacityFrameSlider.thumb,"slider") assert(OpacitySliderFrame.thumb:GetWidth()==32)
assert(RaidInfoFrame_Update()==7 and RaidInfoInstance2Reset.color[3]==0)
resets[1]=10 RaidInfoFrame_Update()
assert(RaidInfoInstance2Reset.color[3]==1 and RaidInfoInstance1Reset.color[3]==0)
local screenHeight=UIParent.GetHeight
function UIParent:GetHeight() return 768 end
ScriptErrors_Message.fontSize=128 call(ScriptErrors,"OnShow")
assert(ScriptErrors:GetHeight()==196 and ScriptErrorsButton:GetHeight()==21)
ScriptErrors_Message.fontSize=900
ScriptErrors_Message:SetText("long traceback")
call(ScriptErrors,"OnShow")
local view
for _,v in ipairs(made) do if v.kind=="ScrollFrame" and v.parent==ScriptErrors then view=v end end
assert(view and view:IsShown() and ScriptErrors_Message.hidden and ScriptErrors:GetHeight()==736)
view.child:SetHeight(900) view:SetHeight(668)
call(view,"OnMouseWheel",-10) assert(view.scroll==232)
call(view,"OnMouseWheel",10) assert(view.scroll==0)
call(ScriptErrors,"OnHide")
assert(not view:IsShown() and ScriptErrors_Message:IsShown())
UIParent.GetHeight=screenHeight
assert(tank:GetWidth()==24 and tank.anchorTarget==LFTGroupReadyStatusFrameTankCheck)
assert(DropDownList2Backdrop.dfSmallMenu and DropDownList3Backdrop.dfSmallMenu)
asset(DropDownList1Button1ExpandArrow.normal,"arrow")
for _,b in ipairs({ChatMenuButton1,EmoteMenuButton1,LanguageMenuButton1,VoiceMacroMenuButton1}) do asset(b.highlight,"hilite") end
asset(EBCMinimapDropdownCheckButton1.checked,"check") asset(EBCMinimapDropdownCheckButton2.pushed,"checkDown")
assert(QuestTimer1Text.jv=="MIDDLE" and QuestTimerHeader:GetHeight()==38)
assert(GameTooltip.dfSmallTip and ShoppingTooltip2.dfSmallTip and DFUICompareTooltip2.dfSmallTip)
assert(AlwaysUpFrame1.dfSmallScore)
TutorialFrameTitle.fontSize=50 TutorialFrame_Update()
assert(TutorialFrame:GetHeight()==112 and TutorialFrameAlertButton1.normal.uv[2]==34/64)
assert(TicketStatusTime:GetWidth()==160 and TicketStatusTitleText:GetWidth()==160)
asset(GuildInfoSaveButton.normal,"btn") asset(GuildControlPopupFrameCheckbox1.checked,"check")
assert(GuildControlPopupFrameEditBox.dfSmallInput and GuildControlPopupFrameEditBox.insets[1]==8)
asset(StationeryPopupButton1NameFrame,"paperName") asset(StationeryPopupOkayButton.disabledArt,"disabled")
StationeryPopupButton_OnClick("StationeryTest")
assert(string.find(left.path,"136859.tga",1,true) and left.uv[4]==198/256)
StationeryPopupButton_OnClick("Custom")
assert(string.find(right.path,"Custom2",1,true))
assert(StaticPopup1.dfSmallMetal and StaticPopup1WideEditBox.dfSmallInput and button:GetScript("OnClick")==onClick)
assert(string.find(button.normal.path,"130763.tga",1,true))
assert(chat.hidden and ChatFrameEditBox.dfSmallInput)
assert(string.find(coinBG.path,"136494.tga",1,true) and not coinBG.hidden and not CoinPickupFrame.dfSmallMetal)
local coinAmount=0
MoneyTypeInfo={QA={PickupFunc=function(amount) coinAmount=amount end}}
local wallet={moneyType="QA"}
for _,unit in ipairs({1,100,10000}) do
    OpenCoinPickupFrame(unit,2*unit,wallet)
    assert(CoinPickupGoldIcon:IsShown()==(unit==10000))
    assert(CoinPickupSilverIcon:IsShown()==(unit==100))
    assert(CoinPickupCopperIcon:IsShown()==(unit==1))
    CoinPickupFrameRight_Click()
    CoinPickupFrameOkay_Click()
    assert(coinAmount==2*unit and wallet.hasPickup==0)
    OpenCoinPickupFrame(unit,unit,wallet)
    CoinPickupFrameCancel_Click()
    assert(coinAmount==2*unit and wallet.hasPickup==0)
end
local parts=ChatFrameEditBox.parts
assert(table.getn(parts)==7 and parts[2]:GetHeight()==32 and parts[3].hidden)
assert(header.x==15 and header:GetHeight()==14 and header.jv=="MIDDLE")
call(ChatFrameEditBox,"OnEditFocusGained")
ChatEdit_UpdateHeader(ChatFrameEditBox)
assert(updates==1 and not parts[3].hidden and parts[5].tint[2]==.9)
call(ChatFrameEditBox,"OnEditFocusLost")
assert(parts[7].hidden and parts[5].hidden and not parts[4].hidden)
ChatFrameEditBox.fontSize=20
call(ChatFrameEditBox,"OnUpdate",.11)
assert(parts[7]:GetHeight()==48 and parts[4].uv[2]==236/32 and table.getn(parts)==7)
local ordered=0
local owner={SplitStack=function(self,n) ordered=ordered+n end}
local function splitTest()
    OpenStackSplitFrame(20,owner,"BOTTOM","TOP",5)
    assert(StackSplitFrame.owner==owner and StackSplitFrame:GetHeight()==120)
    assert(string.find(splitBG.path,"1667824.tga",1,true) and not splitBG.hidden)
    local oldThis=this
    this=StackSplitFrame
    StackSplitFrameRight_Click() StackSplitFrameRight_Click()
    StackSplitFrameRight_Click()
    assert(StackSplitFrame.split==20)
    StackSplitFrameLeft_Click()
    this=oldThis
    assert(string.find(StackItemCountText:GetText(),"15") and string.find(StackSplitText:GetText(),"3"))
    assert(StackSplitText.y==30 and StackItemCountText.y==-25 and StackItemCountText.anchorTarget==StackSplitText and StackSplitOkayButton.y==40)
    local before=ordered
    StackSplitFrameOkay_Click()
    assert(ordered==before+15 and owner.hasStackSplit==0)
    OpenStackSplitFrame(20,owner,"BOTTOM","TOP")
    assert(StackSplitFrame:GetHeight()==96 and StackItemCountText.hidden)
    assert(string.find(splitBG.path,"136494.tga",1,true) and StackSplitText.y==18)
    assert(StackSplitCancelButton.y==32 and StackSplitRightButton.y==18)
    OpenStackSplitFrame(20,owner,"BOTTOM","TOP",5)
    assert(StackSplitFrame:GetHeight()==120 and not StackItemCountText.hidden)
    StackSplitFrameCancel_Click()
    assert(ordered==before+15 and owner.hasStackSplit==0)
end
splitTest()
do
    local saved=ordered
    OpenStackSplitFrame(100,owner,"BOTTOM","TOP",5)
    this=StackSplitFrame
    arg1="1" StackSplitFrame_OnChar()
    arg1="3" StackSplitFrame_OnChar()
    assert(this.split==65)
    arg1="BACKSPACE" StackSplitFrame_OnKeyDown()
    assert(this.split==5 and StackItemCountText:IsShown())
    StackSplitFrameLeft_Click() StackSplitFrameLeft_Click()
    assert(this.split==5)
    StackSplitFrameCancel_Click()
    OpenStackSplitFrame(10,owner,"BOTTOM","TOP")
    StackSplitFrameRight_Click() StackSplitFrameRight_Click()
    arg1="0" StackSplitFrame_OnChar()
    assert(this.split==1 and tonumber(StackSplitText:GetText())==1)
    StackSplitFrameOkay_Click()
    assert(ordered==saved+1)
    OpenStackSplitFrame(5,owner,"BOTTOM","TOP")
    StackSplitFrameRight_Click()
    arg1="9" StackSplitFrame_OnChar()
    assert(this.split==2 and tonumber(StackSplitText:GetText())==2)
    StackSplitFrameOkay_Click()
    assert(ordered==saved+3)
    OpenStackSplitFrame(18,owner,"BOTTOM","TOP",5)
    for i=1,3 do StackSplitFrameRight_Click() end
    assert(this.split==15 and StackSplitRightButton.disabled)
    arg1="3" StackSplitFrame_OnChar()
    assert(this.split==15 and StackSplitRightButton.disabled)
    UpdateStackSplitFrame(12)
    assert(this.split==10 and StackSplitRightButton.disabled)
    StackSplitFrameCancel_Click()
end
assert(DropDownList1MenuBackdrop.dfSmallMenu and EBCMinimapDropdown.dfSmallMenu and ChatMenu.dfSmallMenu)
assert(DFUICompareTooltip1.edge[3]==.8 and ItemRefTooltip.back.edgeFile)
local url=CreateFrame("Frame","DFUI_URLCopyDialog")
url.editBox=CreateFrame("EditBox",nil,url)
DFUI.StyleSmallURL(url)
assert(url.dfSmallMetal and url.editBox.dfSmallInput and url.editBox.insets[1]==8)
local ready=CreateFrame("Frame","ReadyCheckFrame")
CreateFrame("Button","ReadyCheckFrameYesButton",ready)
CreateFrame("Button","ReadyCheckFrameNoButton",ready)
ready:CreateFontString("ReadyCheckFrameText","ARTWORK","GameFontNormal")
CreateFrame("Button","GMSurveyQuestion1RadioButton1")
CreateFrame("Texture","BattlefieldMinimapCorner")
local back=ready:CreateTexture()
back:SetTexture("Interface\\RaidFrame\\UI-ReadyCheckFrame")
CreateFrame("Frame","GMSurveyFrame")
CreateFrame("Texture","BattlefieldMinimapBackground")
local count=table.getn(made)
for i=1,count do
    if rawget(made[i],"ADDON_LOADED") then
        call(made[i],"OnEvent","Blizzard_RaidUI")
        local before=table.getn(made)
        call(made[i],"OnEvent","Blizzard_RaidUI")
        assert(table.getn(made)==before)
    end
end
assert(ready.dfSmallReady and GMSurveyFrame.dfSmallMetal and BattlefieldMinimapBackground.path)
assert(ready:GetHeight()==100 and ReadyCheckFrameText:GetWidth()==240 and ReadyCheckFrameText.y==-35)
assert(ReadyCheckFrameYesButton:GetWidth()==119 and ReadyCheckFrameNoButton.x==17)
asset(GMSurveyQuestion1RadioButton1.checked,"radio") asset(BattlefieldMinimapCorner,"mapCorner")
local getItem=GetItemInfo
function GetItemInfo(link) if link=="item:7" then return "test",link,4 end end
assert(Transmog:AddWonItem("item:7")=="item:7" and NewTransmogAlertFrame1.dfSmallToast and NewTransmogAlertFrame1Backdrop.hidden)
local q=NewTransmogAlertFrame1.dfSmallQuality
assert(q:IsShown() and q.uv[1]==279/1024 and q.uv[3]==360/512)
Transmog:AddWonItem("item:8")
assert(q.hidden and NewTransmogAlertFrame1.dfSmallQuality==q)
GetItemInfo=getItem
LFT_GroupReadyStatusUpdate(false,"1","0",2)
local countLabel
for _,v in ipairs(made) do
    if v.parent==check and v.kind=="FontString" and v:GetText()=="3/5" then countLabel=v end
end
assert(countLabel and countLabel.relativePoint=="BOTTOMRIGHT" and countLabel.x==-9 and countLabel.y==23)
assert(string.find(LFTGroupReadyStatusFrameTankCheck.path,"readycheck",1,true)==nil)
assert(string.find(LFTGroupReadyStatusFrameHealerCheck.path,DFUI.SmallWindowArt.wait[1],1,true))
local cap=ExtendedUI.CAPTUREPOINT.create(1)
assert(NewTransmogAlertFrame1ItemName.anchorTarget==NewTransmogAlertFrame1Icon)
assert(WorldStateCaptureBar1IndicatorLeft:GetWidth()==9 and WorldStateCaptureBar1IndicatorRight.uv[1]>WorldStateCaptureBar1IndicatorRight.uv[2])
assert(cap==WorldStateCaptureBar1 and cap.dfSmallCapture)
CaptureBar_Update(1,60)
CaptureBar_Update(1,70)
assert(WorldStateCaptureBar1IndicatorLeft:IsShown() and not WorldStateCaptureBar1IndicatorRight:IsShown())
DurabilityFrame_SetAlerts()
assert(weapon.uv[1]==.1 and weapon.tint[1]==.93 and DurabilityFrame:IsShown())
broken=false DurabilityFrame_SetAlerts()
assert(not DurabilityFrame:IsShown())
local frame=MirrorTimer_Show("BREATH",52000,100000,-1,0,"Breath")
assert(frame==MirrorTimer1 and original==1)
local fill=frame.parts[3]
local clock
for _,f in ipairs(made) do
    if f.parent==frame and f.kind=="FontString" and not f:GetName() then clock=f end
end
assert(clock and clock:GetText()=="0:52")
assert(fill.uv[1]==268/512 and fill.uv[3]==111/256)
MirrorTimerFrame_OnUpdate(frame,3)
assert(fill.tint[2]==.55 and frame.value==49 and clock:GetText()=="0:49")
MirrorTimerFrame_OnUpdate(frame,17)
assert(fill.tint[2]==.18 and frame.value==32)
frame.paused=true MirrorTimerFrame_OnUpdate(frame,5) assert(frame.value==32)
this,event,arg1=frame,"MIRROR_TIMER_STOP","BREATH"
MirrorTimerFrame_OnEvent()
assert(not frame:IsShown())
assert(MirrorTimer_Show("FEIGNDEATH",32000,60000,-1,0,"Feign")==frame)
assert(fill.uv[1]==57/512 and fill.tint[2]==1)
assert(MirrorTimer_Show("EXHAUSTION",20000,60000,-1,0,"Fatigue")==MirrorTimer2)
local function verify()
    QuestWatch_Update()
    assert(QuestWatchLine1:GetText()==title and QuestWatchLine2:GetText()==" - objective")
    assert(table.getn(QuestWatchFrame.parts)==1)
    assert(string.find(QuestWatchFrame.parts[1].path,"8268356.tga",1,true))
    assert(frame:GetHeight()==32 and frame:GetWidth()==206 and MirrorTimer1StatusBar:GetWidth()==195)
    assert(MirrorTimer1StatusBar:GetHeight()==13 and MirrorTimer1StatusBar.y==-2)
    local px=({zhCN=15,zhTW=15,koKR=11})[GetLocale()] or 10
    local inset=px==15 and 0 or 2
    assert(MirrorTimer1Text.jv=="MIDDLE" and MirrorTimer1Text.y==inset and clock.y==inset and clock.jv=="MIDDLE")
    assert(MirrorTimer1Text.fontSize==px and clock.fontSize==px and clock.fontPath==MirrorTimer1Text.fontPath)
    assert(frame.parts[4].y==-math.max(14,px+2))
    assert(StaticPopup1:GetWidth()==300 and StaticPopup1:GetHeight()==88)
end
verify()
local fold
for _,f in ipairs(made) do
    if f.kind=="Button" and f.parent==QuestWatchFrame then fold=f end
end
assert(fold and fold:IsShown())
call(fold,"OnClick")
assert(QuestWatchLine1:GetAlpha()==0 and QuestWatchLine2:GetAlpha()==0)
title="New quest" QuestWatch_Update()
call(fold,"OnClick")
assert(QuestWatchLine1:GetText()==title and QuestWatchLine1:GetAlpha()==1)
do
    local line,shade=QuestWatchLine1,QuestWatchFrame.parts[1]
    local left,scale,width=line.GetLeft,line.GetEffectiveScale,UIParent:GetWidth()
    UIParent:SetWidth(1366)
    line.GetEffectiveScale=function() return UIParent:GetEffectiveScale()*1.25 end
    line.GetLeft=function() return 1040 end
    call(QuestWatchFrame,"OnDragStop")
    assert(math.abs((1035+shade:GetWidth())*1.25-1366)<.001)
    line.GetLeft=function() return 1100 end
    call(QuestWatchFrame,"OnSizeChanged")
    assert(not shade:IsShown())
    line.GetLeft,line.GetEffectiveScale=left,scale
    UIParent:SetWidth(width)
    QuestWatch_Update()
    assert(shade:IsShown())
end
local before=table.getn(made)
dofile("tests/panel_matrix.lua")(log,"small-windows",function()
    verify()
    splitTest()
    local h=DFUI.tools.ScaledSize(14)
    ChatFrameEditBox.fontSize=h
    call(ChatFrameEditBox,"OnShow")
    assert(parts[7]:GetHeight()==(h<=14 and 32 or 2*math.ceil(h+4)))
    assert(parts[2]:GetHeight()==parts[7]:GetHeight() and ChatFrameEditBox:GetHeight()==parts[2]:GetHeight())
end)
assert(table.getn(made)==before)
log("PASS: small windows",GetLocale(),DFUI_TEST_TOC)
