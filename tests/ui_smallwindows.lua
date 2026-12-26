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
local pendingGlyphs=false
local function chatWidth(fs)
    if pendingGlyphs then return 0 end
    local _,glyphs=string.gsub(fs:GetText(),"[^\128-\191]","")
    return glyphs*fs.fontSize
end
function CreateFrame(kind,name,parent,template)
    local f=old(kind,name,parent)
    table.insert(made,f)
    f.parts={}
    function f:GetRegions() return unpack(self.parts) end
    if kind=="FontString" then
        local previous=f.GetStringWidth
        function f:GetStringWidth()
            if self.fontPath=="chat-test" or self.fontPath=="chat-new" then return chatWidth(self) end
            return previous(self)
        end
    end
    function f:GetObjectType() return self.kind end
    function f:SetTexture(p) self.path=p return true end
    function f:GetTexture() return self.path end
    function f:SetTexCoord(...) self.uv=arg end
    function f:SetVertexColor(...) self.tint=arg end
    function f:SetTextColor(...) self.color=arg end
    function f:SetTextInsets(...) self.insets=arg end
    function f:GetTextInsets() if self.insets then return unpack(self.insets) end end
    function f:SetAllPoints(owner) self.allPoints=owner end
    function f:SetFrameLevel(level) self.level=level end
    function f:EnableMouse(enabled) self.mouse=enabled end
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
for n in string.gfind([[StaticPopup1 StaticPopup2 StaticPopup3 StaticPopup4 StaticPopup1EditBox StaticPopup1WideEditBox StackSplitFrame CoinPickupFrame
    ColorPickerFrame OpacityFrame RaidInfoFrame ScriptErrors LFTGroupReadyFrame LFTGroupReadyStatusFrame
    LFTRoleCheckFrame DropDownList1Backdrop DropDownList1MenuBackdrop ChatMenu EmoteMenu LanguageMenu
    VoiceMacroMenu EBCMinimapDropdown ChatFrameEditBox QuestTimerFrame QuestWatchFrame GameTooltip
    ShoppingTooltip1 ShoppingTooltip2 DFUICompareTooltip1 DFUICompareTooltip2 ItemRefTooltip NewTransmogAlertFrame
    DurabilityFrame TutorialFrame TicketStatusFrame GuildInfoFrame GuildControlPopupFrame StationeryPopupFrame]],"%S+") do
    local f=CreateFrame("Frame",n,UIParent)
    f:SetWidth(300) f:SetHeight(88)
end
for i=1,4 do
    local p=_G["StaticPopup"..i]
    p:CreateTexture(p:GetName().."AlertIcon")
end
StaticPopup1EditBox.parent=StaticPopup1
StaticPopup1EditBox:SetHeight(32)
StaticPopup1WideEditBox:SetHeight(64)
function StaticPopup1EditBox:SetFocus() self.focused=true end
function StaticPopup1EditBox:SetMaxLetters(n) self.maxLetters=n end
for _,key in ipairs({"CloseButton","MoneyFrame","MoneyInputFrame","ItemFrame"}) do
    CreateFrame("Frame","StaticPopup1"..key,StaticPopup1)
end
local onClick=function() error("skin dispatched a click") end
local popupText=StaticPopup1:CreateFontString("StaticPopup1Text","ARTWORK","GameFontHighlight")
local button=CreateFrame("Button","StaticPopup1Button1",StaticPopup1)
button:SetScript("OnClick",onClick)
for i=1,3 do
    local b=i==1 and button or CreateFrame("Button","StaticPopup1Button"..i,StaticPopup1)
    function b:GetTextWidth() return 50 end
end
local chat=ChatFrameEditBox:CreateTexture("ChatFrameEditBoxLeft")
ChatFrameEditBox.fontSize=14
ChatFrameEditBox:SetHeight(32)
local header=CreateFrame("FontString","ChatFrameEditBoxHeader",ChatFrameEditBox)
ChatFrameEditBox:CreateTexture("ChatFrameEditBoxRight"):SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right")
ChatFrameEditBox:CreateTexture():SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right")
local focusLost=function() end
ChatFrameEditBox:SetScript("OnEditFocusLost",focusLost)
ChatFrameEditBox:SetPoint("BOTTOM",UIParent,"BOTTOM",0,80)
header:SetFont("chat-test",14)
function header:GetTextColor()
    if self.color then return unpack(self.color) end
    return .4,.9,.2
end
-- The native header has text but no usable bounds.
function header:GetStringWidth() return 0 end
function header:GetWidth() return 0 end
CHAT_SAY_SEND="说： "
CHAT_RAID_SEND="团队： "
CHAT_PARTY_SEND="小队： "
CHAT_GUILD_SEND="公会： "
local updates=0
local nativeHeader,nativeChat
CHAT_WHISPER_SEND="告诉%s： "
CHAT_CHANNEL_SEND="[%d. %s]： "
local world="世界"
function GetChannelName(to)
    if to==4 or to=="4" or to=="world" then return 4,world,0 end
    if to==2 or to=="2" then return 2,"综合",1 end
    return 0,nil,0
end
do
    local file=io.open(stock.."/ChatFrame.lua","r")
    if file then
        local s=file:read("*a") file:close()
        local i=assert(string.find(s,"function ChatEdit_GetLastTellTarget(",1,true))
        local j=assert(string.find(s,"function ChatMenu_SetChatType(",i,true))
        local env={format=string.format,CHAT_WHISPER_SEND=CHAT_WHISPER_SEND,CHAT_CHANNEL_SEND=CHAT_CHANNEL_SEND,
            ChatTypeInfo={SAY={r=.4,g=.9,b=.2},WHISPER={r=1,g=.5,b=1},CHANNEL4={r=1,g=.7,b=.5},
                RAID={r=1,g=.5,b=0},PARTY={r=.67,g=.67,b=1},GUILD={r=.25,g=1,b=.25}},
            GetChannelName=GetChannelName,strlen=string.len,strsub=string.sub,strupper=string.upper,
            gsub=string.gsub,NUM_REMEMBERED_TELLS=2,SLASH_CHANNEL1="/c",SLASH_SAY1="/s",
            SLASH_PARTY1="/p",SLASH_RAID1="/团队",SLASH_WHISPER1="/w",SLASH_GUILD1="/g",SLASH_REPLY1="/r"}
        env.ChatTypeInfo.REPLY={}
        env.ChatTypeInfo.CHANNEL={}
        env._G=setmetatable(env,{__index=_G})
        local run=assert(loadstring(string.sub(s,i,j-1)))
        setfenv(run,env) run()
        nativeHeader=env.ChatEdit_UpdateHeader
        nativeChat=env
    end
end
function ChatEdit_UpdateHeader(f)
    updates=updates+1
    if nativeHeader then nativeHeader(f) end
end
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
local radioFirst=CreateFrame("Button",DFUI_TEST_TOC=="Dragonflight.toc" and "EBCMinimapDropdownCheckButton"
    or "EBCMinimapDropdownCheckButton1",EBCMinimapDropdown)
for n in string.gfind([[ScriptErrorsButton EBCMinimapDropdownCheckButton2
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
TicketStatusFrame:SetWidth(208) TicketStatusFrame:SetHeight(52)
TutorialFrame:SetWidth(230)
CreateFrame("Button","TutorialFrameOkayButton",TutorialFrame)
TutorialFrame:CreateFontString("TutorialFrameCheckboxText","ARTWORK","GameFontNormalSmall")
LFTGroupReadyFrame:SetWidth(308)
LFTGroupReadyFrame:CreateFontString("LFTGroupReadyFrameInstanceName","ARTWORK","GameFontNormalLarge")
ScriptErrors:SetWidth(384)
TutorialFrameAlertButton1.normal:SetTexCoord(0,34/64,0,44/64)
-- Load the complete native controls and a variant with only the global checkbox names.
if DFUI_TEST_TOC=="Dragonflight.toc" then
    local r=EBCMinimapDropdown
    r.title=CreateFrame("Frame",nil,r)
    r.CheckButton1,r.CheckButton2=radioFirst,EBCMinimapDropdownCheckButton2
    r.MuteButton=CreateFrame("Frame",nil,r)
    r.slider=CreateFrame("Slider",nil,r)
    r.slider:SetValue(20)
    r.discordBtn=CreateFrame("Button",nil,r)
    r.RaidoText=CreateFrame("Frame",nil,r.CheckButton1)
    r.RaidoText2=CreateFrame("Frame",nil,r.CheckButton2)
    r.VolText=CreateFrame("Frame",nil,r)
    for holder,name in pairs({[r.title]="Everlook",[r.RaidoText]="|cffffffffTower NX78",
        [r.RaidoText2]="|cffffffffTower LG87",[r.VolText]="20"}) do
        holder.text=holder:CreateFontString(nil,"OVERLAY","GameFontNormal")
        holder.text:SetText(name)
    end
    function radioFirst:GetChecked() return self.selected end
    radioFirst:SetScript("OnClick",function() this.selected=1 end)
    r.MuteButton:SetScript("OnMouseDown",function() radioFirst.selected=nil end)
    r.slider:SetScript("OnValueChanged",function() r.VolText.text:SetText(this:GetValue()) end)
end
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
assert(StaticPopup1.back.insets.left==7 and StaticPopup1.dfSmallMetal.corners.tl:GetWidth()==36)
StaticPopup1:SetHeight(68) call(StaticPopup1,"OnSizeChanged")
local corner=StaticPopup1.dfSmallMetal.corners.tl
assert(corner:GetWidth()==36 and corner:GetHeight()==33 and corner.uv[4]==33/36)
assert(StaticPopup1.dfSmallMetal.edges.bot.uv[3]==1-33/36 and StaticPopup1.back.insets.bottom==7)
local function checkPopupBorders(lineHeight)
    for i=1,4 do
        local p=_G["StaticPopup"..i]
        local border=p.dfSmallMetal
        local height=32+lineHeight+8+21
        p:SetHeight(height)
        local alert=_G[p:GetName().."AlertIcon"]
        asset(alert,"alert")
        assert(alert.anchorTarget==p and alert.x==22 and alert:GetWidth()==32 and alert:GetHeight()==32)
        assert(36*53/128<16 and (height-32)/2-math.abs(alert.y)>=16)
        for _,kind in ipairs({"CAMP","QUIT","CONFIRM_BATTLEFIELD_ENTRY","DELETE_ITEM","DELETE_GOOD_ITEM","LOOT_BIND"}) do
            p.which=kind
            call(p,"OnSizeChanged")
            local c=36
            local h=math.min(c,math.floor((height-1)/2))
            assert(p:GetHeight()==height and p:GetWidth()==300)
            for _,t in pairs(border.corners) do
                assert(t:GetHeight()==h and t:GetWidth()==c)
            end
            assert(border.edges.top:GetHeight()==h and border.edges.bot:GetHeight()==h)
            assert(border.edges.top.uv[4]==h/c and border.edges.bot.uv[3]==1-h/c)
            assert(border.edges.left:GetWidth()==c and border.edges.right:GetWidth()==c)
        end
        p.which=nil
        p:SetHeight(88) call(p,"OnSizeChanged")
    end
end
local function checkUtilityBorders()
    for _,f in ipairs({ColorPickerFrame,OpacityFrame,RaidInfoFrame,LFTGroupReadyFrame,
        LFTGroupReadyStatusFrame,LFTRoleCheckFrame,TutorialFrame,TicketStatusFrame,
        GuildInfoFrame,GuildControlPopupFrame,StationeryPopupFrame,QuestTimerFrame,GMSurveyFrame}) do
        local tl=f.dfSmallMetal.corners.tl
        assert(tl:GetWidth()==24 and tl.x==-3 and tl.y==3 and f.back.insets.top==2,f:GetName())
        assert(tl:GetWidth()*58/128+tl.x<8,f:GetName())
    end
    -- The client resizes a ticket to the measured title plus 20 on survey.
    local f=TicketStatusFrame
    for _,height in ipairs({32,41,52,78,32,52}) do
        f:SetHeight(height) call(f,"OnSizeChanged")
        local metal=f.dfSmallMetal
        local h=metal.corners.tl:GetHeight()
        assert(h==math.min(24,math.floor((height+6-1)/2)))
        assert(metal.edges.top.uv[4]==h/24 and metal.edges.bot.uv[3]==1-h/24)
        assert(2*h<height+6)
    end
end
checkPopupBorders(10)
local popupSource=io.open(stock.."/StaticPopup.lua","r")
if popupSource then
    local script=popupSource:read("*a") popupSource:close()
    local scope={CAMP_TIMER="%d seconds",QUIT_TIMER="%d seconds",QUIT_NOW="quit",CANCEL="cancel",
        REMOVE_GUILDMEMBER_LABEL="%s",ceil=math.ceil,GetText=function() return "s" end}
    setmetatable(scope,{__index=_G})
    local run=assert(loadstring(script))
    setfenv(run,scope) run()
    local camp=scope.StaticPopupDialogs.CAMP
    assert(camp.timeout==20 and camp.button1=="cancel" and not camp.button2)
    local cancel=0
    scope.CancelLogout=function() cancel=cancel+1 end
    local p=StaticPopup1
    local quit=scope.StaticPopupDialogs.QUIT
    assert(quit.timeout==20 and quit.button1=="quit" and quit.button2=="cancel")
    for _,kind in ipairs({"CAMP","QUIT"}) do
        p.which=kind p.timeleft=20
        popupText:SetText("20 seconds") popupText:SetHeight(15)
        scope.StaticPopup_Resize(p,kind) call(p,"OnSizeChanged")
        for _,seconds in ipairs({19,10,1}) do
            scope.StaticPopup_OnUpdate(p,p.timeleft-seconds)
            assert(popupText:GetText()==seconds.." seconds" and p:GetWidth()==320 and p:GetHeight()==76)
            assert(corner:GetHeight()==36 and corner.uv[4]==1 and corner:GetWidth()==36)
        end
        if kind=="CAMP" then camp.OnAccept() assert(cancel==1) end
    end
    -- Exercise the client sizing code for every local definition. No dialog
    -- handler is invoked during enumeration. Include add-on layout flags too.
    local total,alerts=0,0
    local function checkSize(kind,info)
        for _,lines in ipairs({1,4}) do
            local h=lines*15
            popupText:SetHeight(h)
            p.which=kind p.maxHeightSoFar=nil p.maxWidthSoFar=nil
            scope.StaticPopup_Resize(p,kind) call(p,"OnSizeChanged")
            local w=p:GetWidth()
            assert(p:GetHeight()-16-button:GetHeight()>=16+h+8,kind)
            assert(p.dfSmallMetal.edges.top:GetHeight()<=36 and corner:GetWidth()==36,kind)
            if info.showAlert then
                local a=StaticPopup1AlertIcon
                assert(a.x+a:GetWidth()<(w-290)/2,kind)
                assert((p:GetHeight()-a:GetHeight())/2-math.abs(a.y)>=16,kind)
            end
            if info.hasWideEditBox then
                local wide=StaticPopup1WideEditBox
                assert(wide.y>=16+button:GetHeight()+8 and p:GetHeight()-wide.y-wide:GetHeight()>=16+h+8)
            end
        end
    end
    for kind,info in pairs(scope.StaticPopupDialogs) do
        total=total+1
        if info.showAlert then alerts=alerts+1 end
        checkSize(kind,info)
    end
    -- Same two-button layout as the add-on's confirmations, without calling
    -- the actual profile, equipment, mail or social callbacks.
    for _,kind in ipairs({"DFUI_DELETE_OUTFIT","DFUI_SAVE_EQUIPMENT_SET","DFUI_PROFILE_ACTION",
        "DFUI_SEND_MAIL_BATCH","DFUI_SOCIAL_CONFIRM"}) do
        scope.StaticPopupDialogs[kind]={button1="yes",button2="no"}
        checkSize(kind,scope.StaticPopupDialogs[kind])
    end
    for _,flag in ipairs({"button3","hasItemFrame","hasMoneyInputFrame"}) do
        scope.StaticPopupDialogs.TEST={[flag]=1}
        checkSize("TEST",scope.StaticPopupDialogs.TEST)
    end
    assert(total>0 and alerts>0)
    log("PASS: native popup sizing",total,"definitions",alerts,"alerts")
    -- Reuse one slot for ordinary and typed destruction. Only simulate
    -- the text-change gate. Fail immediately on a destructive action.
    scope.DeleteCursorItem=onClick
    scope.UnitIsDeadOrGhost=noop scope.InCinematic=noop scope.PlaySound=noop
    scope.tContains=function() return false end
    scope.tinsert=table.insert scope.getn=table.getn
    scope.format=string.format scope.strupper=string.upper
    scope.DELETE_ITEM_CONFIRM_STRING="DELETE"
    for i=1,4 do _G["StaticPopup"..i]:Hide() end
    for _,kind in ipairs({"DELETE_ITEM","DELETE_GOOD_ITEM","LOOT_BIND"}) do
        local info=scope.StaticPopupDialogs[kind]
        info.text="Confirm %s?" info.button1="Yes" info.button2="No"
        scope.StaticPopup_DisplayedFrames={}
        popupText:SetHeight(15)
        assert(scope.StaticPopup_Show(kind,"item")==p)
        call(p,"OnSizeChanged")
        assert(button.y==16 and button:GetScript("OnClick")==onClick)
        assert((not not StaticPopup1AlertIcon:IsShown())==(not not info.showAlert))
        if kind=="DELETE_GOOD_ITEM" then
            local edit=StaticPopup1EditBox
            assert(edit:IsShown() and not StaticPopup1WideEditBox:IsShown())
            scope.this=p scope.StaticPopup_OnShow()
            assert(button.disabled and edit.focused)
            scope.this=edit
            edit:SetText("wrong") scope.StaticPopup_EditBoxOnTextChanged() assert(button.disabled)
            edit:SetText("delete") scope.StaticPopup_EditBoxOnTextChanged() assert(not button.disabled)
            edit:SetText("") scope.StaticPopup_EditBoxOnTextChanged() assert(button.disabled)
        else
            assert(not StaticPopup1EditBox:IsShown())
        end
        p:Hide()
    end
    assert(not StaticPopup1AlertIcon:IsShown())
    log("PASS: DELETE_ITEM, DELETE_GOOD_ITEM input gate, LOOT_BIND slot reuse")
    p:Show()
    p.which=nil p.timeleft=nil p.maxHeightSoFar=nil p.maxWidthSoFar=nil
    p.data=nil
    p:SetWidth(300) p:SetHeight(88) call(p,"OnSizeChanged")
    log("PASS: CAMP and QUIT 20/19/10/1, CAMP cancel, native size, 36-unit corners and slot reuse")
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
asset(radioFirst.checked,"check") asset(EBCMinimapDropdownCheckButton2.pushed,"checkDown")
assert(QuestTimer1Text.jv=="MIDDLE" and QuestTimerHeader:GetHeight()==38)
assert(GameTooltip.dfSmallTip and ShoppingTooltip2.dfSmallTip and DFUICompareTooltip2.dfSmallTip)
assert(AlwaysUpFrame1.dfSmallScore)
TutorialFrameTitle.fontSize=50 TutorialFrame_Update()
assert(TutorialFrame:GetHeight()==113 and TutorialFrameAlertButton1.normal.uv[2]==34/64)
assert(TutorialFrameCheckButton.x==10 and TutorialFrameCheckButton.y==10)
assert(TutorialFrameOkayButton.x==-10 and TutorialFrameOkayButton.y==11)
assert(TutorialFrameCheckboxText:GetWidth()==104)
TutorialFrameCheckboxText.fontSize=44 TutorialFrame_Update()
assert(TutorialFrame:GetHeight()==133 and TutorialFrameCheckButton.y==20 and TutorialFrameOkayButton.y==21)
TutorialFrameCheckboxText.fontSize=12 TutorialFrameTitle.fontSize=12 TutorialFrame_Update()
assert(TutorialFrame:GetHeight()==88 and TutorialFrameCheckButton.y==10)
assert(ScriptErrors_Message:GetWidth()==352 and ScriptErrors.dfSmallMetal.corners.tl:GetWidth()==36)
assert(LFTGroupReadyFrameInstanceName:GetWidth()==288)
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
local function checkInput(height)
    assert(table.getn(parts)==6 and parts[1].hidden and parts[2].hidden and parts[3].hidden)
    for i,key in ipairs({"editL","editM","editR"}) do
        local t,uv=parts[i+3],DFUI.SmallWindowArt[key]
        asset(t,key)
        assert(not t.hidden and t:GetHeight()==height and uv[1]=="3281887")
        for j=1,4 do assert(t.uv[j]==uv[j+1]) end
    end
    assert(parts[4]:GetWidth()==8 and parts[6]:GetWidth()==8)
    assert(ChatFrameEditBox.anchorPoint=="BOTTOM" and ChatFrameEditBox.y==80)
end
checkInput(24)
assert(StaticPopup1EditBox.parts[1]:GetHeight()==20)
do
    local edit=ChatFrameEditBox
    local prefix=assert(edit.dfChatPrefix)
    local layer=prefix:GetParent()
    assert(layer:GetParent()==edit and layer.allPoints==edit and layer.mouse==false)
    assert(layer.level>edit:GetFrameLevel())
    local function checkPrefix(expected)
        assert(prefix:IsVisible() and prefix.anchorTarget==layer and prefix.x==15 and prefix.jh=="LEFT")
        assert(prefix:GetText()==expected and header:GetAlpha()==0)
        assert(prefix.width>=chatWidth(prefix) and prefix.height==edit:GetHeight())
        assert(edit.insets[1]==17+math.ceil(chatWidth(prefix)) and edit.insets[2]==13)
        assert(chatWidth(prefix)<=edit:GetWidth()/2)
    end
    edit.chatType="SAY"
    call(edit,"OnEditFocusGained")
    ChatEdit_UpdateHeader(edit)
    assert(updates==1 and edit:GetScript("OnEditFocusLost")==focusLost)
    checkPrefix("说： ")
    checkInput(24)
    -- FloatingChatFrame.xml declares width 5, with the usable span set by two anchors.
    edit:SetWidth(5)
    function edit:GetRight() return self:GetLeft()+300 end
    call(edit,"OnShow")
    assert(prefix:GetText()=="说： ","template width erased the prefix")
    checkInput(24)
    edit.GetRight=nil
    call(edit,"OnShow")
    assert(prefix:GetText()=="说： " and edit.insets[1]>17)
    edit:SetWidth(300)
    call(edit,"OnUpdate",.11)
    checkPrefix("说： ")
    edit:SetTextInsets(15,13,0,0)
    call(edit,"OnUpdate",.11)
    checkPrefix("说： ")
    edit:SetText("打字输入")
    edit.chatType="WHISPER" edit.tellTarget="LongRecipient"
    ChatEdit_UpdateHeader(edit)
    assert(string.find(prefix:GetText(),"^告诉.+…： $") and chatWidth(prefix)<=150)
    assert(edit.tellTarget=="LongRecipient")
    if nativeHeader then assert(header:GetText()=="告诉LongRecipient： " and prefix.color[2]==.5) end
    edit.tellTarget="艾琳"
    call(edit,"OnUpdate",.11)
    assert(prefix:GetText()=="告诉艾琳： ","old whisper recipient still visible")
    edit.tellTarget="LongRecipient"
    edit:SetWidth(340) call(edit,"OnSizeChanged")
    assert(chatWidth(prefix)>150 and chatWidth(prefix)<=170)
    edit.chatType="CHANNEL" edit.channelTarget="world"
    if not nativeHeader then header:SetText("[4. 世界]： ") end
    ChatEdit_UpdateHeader(edit)
    checkPrefix("[4. 世界]： ")
    if nativeHeader then assert(edit.channelTarget==4 and edit.color[2]==.7) end
    edit.channelTarget=2
    call(edit,"OnUpdate",.11)
    checkPrefix("[2. 综合 1]： ")
    edit.channelTarget=4
    world=nil
    call(edit,"OnUpdate",.11)
    checkPrefix("[4] ")
    world="世界频道 · 艾泽拉斯冒险者"
    call(edit,"OnUpdate",.11)
    assert(string.find(prefix:GetText(),"^%[4%. .+…%]： $") and chatWidth(prefix)<=170)
    header:SetFont("chat-new",24)
    call(edit,"OnUpdate",.11)
    assert(prefix.fontPath=="chat-new" and prefix.fontSize==24 and parts[4]:GetHeight()==34)
    assert(edit:GetHeight()==34 and edit:GetText()=="打字输入" and updates==3)
    world="世界"
    header:SetFont("chat-test",14)
    edit:SetWidth(300) call(edit,"OnSizeChanged")
    edit.tellTarget="艾琳"
    for _,row in ipairs({{"WHISPER","告诉艾琳： "},{"RAID","团队： "},
        {"PARTY","小队： "},{"GUILD","公会： "},{"SAY","说： "}}) do
        edit.chatType=row[1]
        edit:SetText("")
        if not nativeHeader then header:SetText("") end
        ChatEdit_UpdateHeader(edit)
        checkPrefix(row[2])
        if nativeHeader then
            assert(header:GetText()==row[2])
            for i=1,3 do assert(edit.color[i]==prefix.color[i]) end
        end
        header:SetText(row[1]=="WHISPER" and "： " or "")
        edit:SetText("打") call(edit,"OnEditFocusGained")
        checkPrefix(row[2])
        assert(edit:GetText()=="打" and edit.tellTarget=="艾琳")
    end
    pendingGlyphs=true
    call(edit,"OnShow")
    assert(edit.insets[1]==165 and prefix:GetText()=="说： ")
    local previousWidth=header.GetWidth
    function header:GetWidth() return 33 end
    header:SetText("说： ")
    call(edit,"OnUpdate",.11)
    assert(header:GetAlpha()==1 and not prefix:IsShown() and edit.insets[1]==50)
    header:SetText("公会： ")
    call(edit,"OnUpdate",.11)
    assert(header:GetAlpha()==0 and prefix:IsShown() and prefix:GetText()=="说： ")
    header.GetWidth=previousWidth
    pendingGlyphs=false
    call(edit,"OnUpdate",.11)
    checkPrefix("说： ")
    local say,label=CHAT_SAY_SEND,CHAT_MSG_SAY
    CHAT_SAY_SEND,CHAT_MSG_SAY="： ","说"
    header:SetText("： ")
    call(edit,"OnShow")
    checkPrefix("说: ")
    CHAT_SAY_SEND,CHAT_MSG_SAY=say,label
    if nativeHeader then
        -- Replay real commands through the hooked native path. No network or history.
        local sent
        nativeChat.ChatEdit_UpdateHeader=ChatEdit_UpdateHeader
        nativeChat.SendChatMessage=function(body,kind,language,to) sent={body,kind,to} end
        edit.lastTell={"艾琳","林风"}
        for _,row in ipairs({{"/s","SAY","说： "},{"/g","GUILD","公会： "},
            {"/团队","RAID","团队： "},{"/p","PARTY","小队： "},
            {"/w 艾琳","WHISPER","告诉艾琳： ","艾琳"},{"/r","WHISPER","告诉艾琳： ","艾琳"},
            {"/4","CHANNEL","[4. 世界]： ",4},{"/c world","CHANNEL","[4. 世界]： ",4}}) do
            sent=nil
            edit:SetText(row[1].." test")
            nativeChat.ChatEdit_ParseText(edit,0)
            assert(not sent and edit:GetText()=="test" and edit.chatType==row[2],row[1])
            checkPrefix(row[3])
            nativeChat.ChatEdit_SendText(edit,false)
            assert(sent[1]=="test" and sent[2]==row[2] and sent[3]==row[4])
            if row[1]=="/r" then
                nativeChat.this=edit
                nativeChat.ChatEdit_OnTabPressed()
                checkPrefix("告诉林风： ")
                assert(edit.tellTarget=="林风" and edit:GetText()=="test")
            end
        end
        edit.chatType="SAY"
        ChatEdit_UpdateHeader(edit)
        log("PASS: native chat commands, reply, Tab, destinations, body, width, clipping and delayed measurements")
    end
end
call(ChatFrameEditBox,"OnEditFocusLost")
ChatFrameEditBox.fontSize=20
call(ChatFrameEditBox,"OnUpdate",.11)
checkInput(30)
assert(ChatFrameEditBox:GetHeight()==32)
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
assert(DropDownList1MenuBackdrop.dfSmallMenu and ChatMenu.dfSmallMenu)
if DFUI_TEST_TOC=="Dragonflight.toc" then
    local r=EBCMinimapDropdown
    assert(r.dfRadioPanel and not r.dfSmallMenu and r:GetWidth()==278 and r:GetHeight()==200)
    assert(r.slider.dfThumb and r.VolText.text:GetText()=="20%")
    r.slider:SetValue(38)
    assert(r.VolText.text:GetText()=="38%")
    call(radioFirst,"OnClick")
    assert(radioFirst.selected and r.RaidoText.text.color[2]==DFUI.Typography.gold[2])
    call(r.MuteButton,"OnMouseDown")
    assert(not radioFirst.selected and r.RaidoText.text.color[2]==1)
    call(r.dfRadioPanel.close,"OnClick")
    assert(not r:IsShown())
else
    assert(EBCMinimapDropdown.dfSmallMenu and not EBCMinimapDropdown.dfRadioPanel)
end
assert(DFUICompareTooltip1.edge[3]==.8 and ItemRefTooltip.back.edgeFile)
local url=CreateFrame("Frame","DFUI_URLCopyDialog")
url:SetWidth(350) url:SetHeight(80)
url.editBox=CreateFrame("EditBox",nil,url)
DFUI.StyleSmallURL(url)
assert(url.dfSmallMetal.edges.top:GetHeight()==36 and url.editBox.dfSmallInput and url.editBox.insets[1]==8)
local ready=CreateFrame("Frame","ReadyCheckFrame")
CreateFrame("Button","ReadyCheckFrameYesButton",ready)
CreateFrame("Button","ReadyCheckFrameNoButton",ready)
ready:CreateFontString("ReadyCheckFrameText","ARTWORK","GameFontNormal")
CreateFrame("Button","GMSurveyQuestion1RadioButton1")
CreateFrame("Texture","BattlefieldMinimapCorner")
local back=ready:CreateTexture()
back:SetTexture("Interface\\RaidFrame\\UI-ReadyCheckFrame")
CreateFrame("Frame","GMSurveyFrame")
GMSurveyFrame:SetWidth(645) GMSurveyFrame:SetHeight(562)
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
-- Locale fixtures exercise formatting and spacing, not the client's glyph metrics.
local labels=({
    zhCN={"说： ","告诉%s： ","团队： ","小队： ","公会： ","[%d. %s]： "},
    zhTW={"說： ","告訴%s： ","團隊： ","小隊： ","公會： ","[%d. %s]： "},
    enUS={"Say: ","Tell %s: ","Raid: ","Party: ","Guild: ","[%d. %s]: "},
    deDE={"Sagen: ","Flüstern %s: ","Schlachtzug: ","Gruppe: ","Gilde: ","[%d. %s]: "},
    esES={"Decir: ","Decir a %s: ","Banda: ","Grupo: ","Hermandad: ","[%d. %s]: "},
    frFR={"Dire : ","À %s : ","Raid : ","Groupe : ","Guilde : ","[%d. %s] : "},
    ruRU={"Сказать: ","Шепнуть %s: ","Рейд: ","Группа: ","Гильдия: ","[%d. %s]: "},
    koKR={"일반: ","%s에게 귓속말: ","공격대: ","파티: ","길드: ","[%d. %s]: "}
})[GetLocale()]
local kinds={"SAY","WHISPER","RAID","PARTY","GUILD","CHANNEL"}
for i,kind in ipairs(kinds) do _G["CHAT_"..kind.."_SEND"]=labels[i] end
world="World"
local edit=ChatFrameEditBox
edit.tellTarget,edit.channelTarget="Ada",4
edit:SetText("test")
function edit:GetEffectiveScale() return UIParent:GetEffectiveScale() end
local before=table.getn(made)
dofile("tests/panel_matrix.lua")(log,"small-windows",function(w)
    verify()
    splitTest()
    local h=DFUI.tools.ScaledSize(14)
    checkPopupBorders(h)
    checkUtilityBorders()
    edit.fontSize=h
    edit:SetWidth(math.floor(w/2))
    header:SetFont("chat-test",h)
    local prefix=edit.dfChatPrefix
    for i,kind in ipairs(kinds) do
        edit.chatType=kind
        call(edit,"OnShow")
        local expected=labels[i]
        if kind=="WHISPER" then expected=string.format(expected,"Ada") end
        if kind=="CHANNEL" then expected=string.format(expected,4,world) end
        assert(prefix:GetText()==expected and prefix.fontSize==h and prefix:IsVisible(),kind)
        assert(edit.insets[1]==17+math.ceil(chatWidth(prefix)) and edit.insets[2]==13)
        assert(chatWidth(prefix)<=edit:GetWidth()/2 and edit:GetText()=="test")
        assert(edit.channelTarget==4 and edit.tellTarget=="Ada" and header:GetAlpha()==0)
    end
    checkInput(math.max(24,math.ceil(h)+10))
    assert(ChatFrameEditBox:GetHeight()==math.max(32,math.ceil(h)+10))
end)
assert(table.getn(made)==before)
log("PASS: small windows",GetLocale(),DFUI_TEST_TOC)
