-- One clean Lua process per profile. Use the real TOC, startup gates and
-- entry points. Frames, native XML objects, events and saved data are simulated.
-- Other arguments after the locale are mode, module (or -), TOC.
local log,scenario,key=print,arg[2] or "all",arg[3]
DFUI_TEST_TOC=arg[4] or "Dragonflight.toc"
local function part(file,first,last)
    local f=assert(io.open("tests/"..file..".lua"))
    local src=f:read("*a") f:close()
    local a=assert(string.find(src,first,1,true))
    return string.sub(src,a,assert(string.find(src,last,a+1,true))-1)
end
local frames,source=assert(loadstring(part("native","local log=print","for line in io.lines")
    .."\nreturn frames,function(s) loading=s end"))()
local errors,messages,bindings={},0,0
local fault,stage,injections
local auraFault=scenario=="aurafault"
if auraFault then injections=0 end
if scenario=="fault" then
    local _,_,module,step=string.find(key,"^(%a+)%-(%a+)$")
    fault,stage,injections=module,step,0
end
local function report(m)
    if (fault or auraFault) and string.find(tostring(m),"injected "..key,1,true) then
        injections=injections+1
        log("EXPECTED",m)
        return
    end
    table.insert(errors,m)
    log("ERROR",event,m)
end
function geterrorhandler() return report end
function seterrorhandler(fn) end -- keep the recording error handler
local createWidget=assert(loadstring(part("ui_settings","local rawCreate,","local function run(name)").."\nreturn makeWidget"))()
function CreateFrame(kind,name,parent,template)
    if template=="UIPanelButtonTemplate" and not name and event=="PLAYER_LOGIN"
        and DFUI and getfenv(2)==DFUI.env then report("anonymous login panel template") end
    if auraFault and key=="button" and name=="DFUI_BuffBar_Weapons1" then error("injected "..key) end
    if auraFault and key=="container" and name=="DFUI_PetAuras" then error("injected "..key) end
    local f=createWidget(kind,name,parent)
    -- native.lua supplies noop methods. Don't turn addon fields into methods.
    local index=getmetatable(f).__index
    setmetatable(f,{__index=function(o,k)
        if k~="Focus" and k~="Presets" and k~="Border" then return index(o,k) end
    end})
    f.events={}
    function f:RegisterEvent(ev)
        if scenario=="rim" and ev=="UNIT_THREAT_SITUATION_UPDATE" then
            if key=="reject" then error("unsupported optional event") end
            if key=="missing" then return false end
        end
        self.events[ev]=true
    end
    function f:UnregisterEvent(ev) self.events[ev]=nil end
    function f:UnregisterAllEvents() self.events={} end
    function f:IsVisible()
        if not self:IsShown() then return false end
        if self.parent and self.parent.IsVisible then return self.parent:IsVisible() end
        return true
    end
    function f:SetID(id) self.id=id end
    function f:GetID() return self.id or 0 end
    function f:GetPoint() return self.anchor,self.relative,self.point,self.x,self.y end
    function f:EnableMouse(on) self.mouse=on end
    function f:CreateTexture(n) return CreateFrame("Texture",n,self) end
    function f:CreateFontString(n,_,font)
        local label=CreateFrame("FontString",n,self)
        label._needsFont=not font or font==""
        return label
    end
    function f:GetStringWidth() return 70 end
    if kind=="GameTooltip" then function f:NumLines() return 0 end end
    local function texture(k)
        return function(o)
            o[k]=o[k] or CreateFrame("Texture",nil,o)
            return o[k]
        end
    end
    f.GetPushedTexture,f.GetNormalTexture,f.GetHighlightTexture=texture("push"),texture("regular"),texture("hlTex")
    if template=="UICheckButtonTemplate" and name then _G[name.."Text"]=CreateFrame() end
    return f
end
UIParent=CreateFrame("Frame","UIParent")
UIParent:SetWidth(1920) UIParent:SetHeight(1080)
function SendAddonMessage() messages=messages+1 end
function SetBinding() bindings=bindings+1 end
function PlaceAction() bindings=bindings+1 end
function SaveBindings() bindings=bindings+1 end
function GetNumPartyMembers() return 0 end
GetNumRaidMembers,GetNumSpellTabs,GetNumMapOverlays=GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers
function UnitName(u) if u=="player" then return "Hero" end end
function UnitExists(u) return u=="player" end
UnitIsPlayer,UnitIsConnected=UnitExists,UnitExists
function UnitIsUnit(a,b) return a==b end
UnitIsDeadOrGhost,UnitIsDead,UnitIsGhost,UnitAffectingCombat,UnitBuff,UnitDebuff,CheckInteractDistance=noop,noop,noop,noop,noop,noop,noop
UnitCanAttack,UnitCanAssist,UnitIsEnemy,UnitIsFriend=noop,UnitExists,noop,UnitExists
function UnitHealthMax() return 1000 end
function UnitHealth() return 500 end
UnitMana,UnitManaMax,UnitPowerType=UnitHealth,UnitHealthMax,GetNumPartyMembers
GetInventoryItemLink,GetMacroInfo,GetUnitPosition,GetMapOverlayInfo=noop,noop,noop,noop
function GetMapInfo() return "Durotar" end
function GetRealZoneText() return "Durotar" end
function GetSubZoneText() return "" end
CastSpell,CastSpellByName,SpellTargetUnit,UseAction,SpellIsTargeting=noop,noop,noop,noop,noop
ActionButton_UpdateHotkeys,SetItemRef,SendChatMessage=noop,noop,noop
UISpecialFrames,UIPanelWindows={},{}
NUM_CHAT_WINDOWS=1
ChatTypeInfo={WHISPER={sticky=0}}
for _,name in ipairs({"GameTooltip","PlayerFrame","TargetFrame","ChatFrameEditBox","ActionButton1","ActionButton1Icon",
    "WorldMapFrame","WorldMapButton","WorldMapDetailFrame","ChatFrame1","ChatFrame1Tab","ChatFrameMenuButton",
    "ChatFrameChannelButton","ChatFrameEditBoxLeft","ChatFrameEditBoxRight","ChatFrameEditBoxMid","CastingBarFrame"}) do
    CreateFrame("Frame",name,UIParent)
end
for i=1,4 do CreateFrame("Frame","PartyMemberFrame"..i):SetID(i) end
-- Only the named native controls used by these entry points are simulated.
-- Interaction, placement and trade safety have dedicated tests.
local function xml(list,hide)
    for name in string.gfind(list,"%S+") do
        local f=CreateFrame("Frame",name,UIParent)
        if hide then f:Hide() end
    end
end
xml([[
PetFrame PetFrameHealthBar PetFrameManaBar PetFrameTexture PetName PetPortrait PlayerAttackGlow
PlayerAttackIcon PlayerFrameBackground PlayerFrameHealthBar PlayerFrameManaBar PlayerFrameTexture
PlayerLevelText PlayerRestGlow PlayerRestIcon PlayerStatusTexture TargetDeadText TargetFrameBackground
TargetFrameHealthBar TargetFrameManaBar TargetFrameNameBackground TargetFrameTexture TargetLevelText
TargetofTargetBackground TargetofTargetFrame TargetofTargetFrameDebuff1 TargetofTargetHealthBar
TargetofTargetManaBar TargetofTargetPortrait TargetofTargetTexture ComboFrame QuestTimerFrame UIErrorsFrame
MainMenuBarBackpackButton Minimap MinimapCluster MinimapBackdrop GameTimeFrame MinimapZoneTextButton
MinimapZoomIn MinimapZoomOut MinimapBorder MinimapBorderTop MinimapZoneText MinimapToggleButton
MinimapPing QuestWatchFrame DurabilityFrame MainMenuBar MainMenuBarArtFrame PetActionBarFrame
ExhaustionTick MainMenuExpBar MainMenuBarMaxLevelBar ReputationWatchBar ShapeshiftBarFrame
MultiBarBottomLeft MultiBarBottomRight MultiBarRight MultiBarLeft BonusActionBarFrame
]])
xml([[
GameMenuFrame GossipFrame MailFrame DressUpFrame DressUpFrameCloseButton BankFrame CharacterFrame
QuestLogFrame SpellBookFrame ItemTextFrame MerchantFrame FriendsFrame HelpFrame OpenMailFrame TradeFrame
QuestFrame LootFrame TradeSkillFrame CraftFrame
]],true)
UIPARENT_MANAGED_FRAME_POSITIONS={}
GetNumAddOns,GetCurrentMapContinent,GetCurrentMapZone,GetNumFriends,GetNumGuildMembers=GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers
function GetPlayerBuff() return -1 end
function GetInventorySlotInfo() return 16 end
GetWatchedFactionInfo,GetInventoryItemTexture,UnitIsPVPFreeForAll,PlaySound,UnitIsPVP=noop,noop,noop,noop,noop
xml([[
CharacterMicroButton SpellbookMicroButton TalentMicroButton QuestLogMicroButton SocialsMicroButton
WorldMapMicroButton MainMenuMicroButton HelpMicroButton SlidingActionBarTexture0 SlidingActionBarTexture1
BonusActionBarTexture0 BonusActionBarTexture1 ShapeshiftBarLeft ShapeshiftBarMiddle ShapeshiftBarRight
PlayerPVPIcon TargetPVPIcon MiniMapMailFrame MiniMapMailBorder MiniMapMailIcon PlayerFrameHealthBarText
PlayerFrameManaBarText PlayerFrameManaBarTextLeft PlayerFrameManaBarTextRight
PlayerFrameHealthBarTextLeft PlayerFrameHealthBarTextRight MainMenuBarBackpackButtonNormalTexture MainMenuBarBackpackButtonIconTexture
MailFrameTab1 MailFrameTab2 InboxCloseButton BankCloseButton DressUpFrameTitleText DressUpFramePortrait
DressUpFrameDescriptionText CharacterFrameTab1 CharacterFrameTab2 CharacterFrameTab3 CharacterFrameTab4
CharacterFrameTab5 CharacterFrameCloseButton CharacterFramePortrait CharacterNameText PaperDollFrame
QuestLogFrameCloseButton QuestLogFrameAbandonButton QuestFramePushQuestButton QuestLogDetailScrollFrame
QuestLogRequiredMoneyText QuestLogTimerText MerchantFrameTab1 MerchantFrameTab2 MerchantFrameCloseButton
MerchantPageText MerchantRepairText MerchantRepairAllButton FriendsFrameTopLeft FriendsFrameTopRight
FriendsFrameBottomLeft FriendsFrameBottomRight FriendsFrameCloseButton FriendsFrameTitleText
FriendsFrameTab1 FriendsFrameTab2 FriendsFrameTab3 FriendsFrameTab4 FriendsListFrame IgnoreListFrame
HelpFrameHeader HelpFrameCloseButton TradeFramePlayerPortrait TradeFrameRecipientPortrait
]])
for i=0,3 do xml("CharacterBag"..i.."Slot") end
for i=1,12 do
    for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton",
        "MultiBarRightButton","MultiBarLeftButton","BonusActionButton","ShapeshiftButton","PetActionButton"}) do
        if i<=10 or prefix~="ShapeshiftButton" and prefix~="PetActionButton" then
            local n=prefix..i
            CreateFrame("Button",n,UIParent):SetID(i)
            xml(n.."Icon "..n.."HotKey "..n.."NormalTexture "..n.."Count")
        end
    end
end
UnitPopupButtons,UnitPopupMenus={},{}
TargetofTargetFrame.name=CreateFrame()
PlayerFrame.name,PlayerFrame.portrait=CreateFrame(),CreateFrame()
TargetFrame.name,TargetFrame.portrait=CreateFrame(),CreateFrame()
GetWeaponEnchantInfo,SetCVar,HasPetSpells,IsInGuild,SetItemButtonTexture=noop,noop,noop,noop,noop
GetComboPoints,UnitXP,UnitXPMax=GetNumPartyMembers,GetNumPartyMembers,UnitHealthMax
for i=1,4 do xml("PartyMemberFrame"..i.."HealthBar PartyMemberFrame"..i.."ManaBar") end
xml([[
InboxFrame SendMailFrame SendMailNameEditBox SendMailSubjectEditBox SendMailBodyEditBox DressUpModel
DressUpFrameResetButton PetPaperDollCloseButton SkillFrameCancelButton SkillFrameExpandButtonFrame
TradeFramePlayerNameText TradeFrameRecipientNameText TradeFrameCloseButton TradeFrameTradeButton
TradeFrameCancelButton TradePlayerInputMoneyFrame TradeRecipientMoneyFrame WhoFrame WhoFrameEditBox
WhoFrameTotals WhoListScrollFrame WhoFrameColumnHeader1 FriendsFrameFriendButton1 FriendsFrameFriendsScrollFrame
FriendsFrameIgnoreButton1 FriendsFrameIgnorePlayerButton FriendsFrameIgnoreScrollFrame FriendsFrameStopIgnoreButton
GuildFrame GuildFrameAddMemberButton GuildFrameColumnHeader1 GuildFrameColumnHeader2 GuildFrameColumnHeader3
GuildFrameColumnHeader4 GuildFrameControlButton GuildFrameDemoteButton GuildFrameGuildInformationButton
GuildFrameGuildListToggleButton GuildFrameLFGFrame GuildFrameNotesLabel GuildFrameNotesText GuildFrameOnlineTotals
GuildFramePromoteButton GuildFrameSearchBox GuildFrameTotals GuildInfoFrame GuildListScrollFrame
GuildMemberDetailCloseButton GuildMemberDetailFrame GuildMemberDetailOfficerNoteLabel GuildMemberDetailOnlineText
GuildMOTDEditButton GuildStatusFrame OfficerNoteText RaidFrame RaidFrameRaidDescription RaidFrameReadyCheckButton
]],true)
BOOKTYPE_SPELL,BOOKTYPE_PET="spell","pet"
MERCHANT_ITEMS_PER_PAGE,BUYBACK_ITEMS_PER_PAGE=10,12
IsResting,ContainerIDToInventoryID,GetXPExhaustion,GetShapeshiftFormInfo=noop,GetInventorySlotInfo,noop,noop
GetNumShapeshiftForms,GetNumIgnores,GetNumWhoResults=GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers
INBOXITEMS_TO_DISPLAY=7
xml([[
TargetofTargetName DressUpModelRotateLeftButton DressUpModelRotateRightButton
MerchantBuyBackItem MerchantBuyBackItemItemButton MerchantBuyBackItemName MerchantBuyBackItemMoneyFrame
TradeHighlightPlayer TradeHighlightPlayerEnchant TradeHighlightRecipient TradeHighlightRecipientEnchant
TradeFramePlayerEnchantText TradeFrameRecipientEnchantText ActionBarUpButton ActionBarDownButton MainMenuBarPageNumber
]])
xml("PetPaperDollFrame ReputationFrame SkillFrame HonorFrame",true)
for i=1,7 do
    for _,prefix in ipairs({"TradePlayerItem","TradeRecipientItem"}) do
        local n=prefix..i
        xml(n.." "..n.."Name "..n.."ItemButton "..n.."ItemButtonIconTexture")
    end
end
xml([[
SendMailMoneyFrame SendMailMoneyText SendMailMoney SendMailSendMoneyButton SendMailHorizontalBarLeft
SendMailHorizontalBarRight SendMailScrollFrame SendMailPackageButton SendMailCancelButton SendMailMailButton
]])
for _,p in ipairs({"TradePlayerInputMoneyFrame","SendMailMoney"}) do
    for _,c in ipairs({"Gold","Silver","Copper"}) do xml(p..c.." "..p..c.."Right") end
end
HasPetUI,GetBindingKey,GetBindingText=noop,noop,noop
xml([[
SendMailScrollChildFrame StationeryBackgroundLeft StationeryBackgroundRight CharacterAttributesFrame
CharacterResistanceFrame CharacterModelFrame CharacterModelFrameRotateLeftButton CharacterModelFrameRotateRightButton
CharacterLevelText CharacterAmmoSlot CharacterRangedSlot CharacterMainHandSlot CharacterSecondaryHandSlot
]])
GetSendMailItem,SetPortraitTexture,GetSendMailMoney,GetSendMailCOD=noop,noop,GetNumPartyMembers,GetNumPartyMembers
assert(loadstring(part("ui_character","function UnitStat(","BOOKTYPE_SPELL=")))()
GetContainerNumSlots,GetNumFactions,GetNumSkillLines=GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers
GetInventoryItemQuality,GetContainerItemLink,GetContainerItemInfo=noop,noop,noop
GetSpellName=noop
local function original(a) return a,nil,9 end
local function nativeUpdate(...) return arg[1],nil,arg[4],arg.n end
PetFrame_Update,PartyMemberFrame_UpdateMember,TargetFrame_UpdateAuras=nativeUpdate,nativeUpdate,nativeUpdate
TargetDebuffButton_Update,RefreshBuffs=nativeUpdate,nativeUpdate
PlayerFrame_UpdateStatus,TargetFrame_CheckDead,TargetFrame_CheckClassification=original,original,original
local playerShow=PlayerFrameHealthBar.Show
xml([[BuffFrame TemporaryEnchantFrame TargetFrameBuff1 PartyMemberFrame1Buff1 PetFrameBuff1]])
for _,b in ipairs({BuffFrame,TemporaryEnchantFrame}) do
    b:SetScript("OnEvent",original)
    b:SetScript("OnUpdate",original)
    b:RegisterEvent("PLAYER_AURAS_CHANGED")
end
local nativeBags={"ToggleBag","ToggleBackpack","OpenBag","OpenBackpack","CloseBag","CloseBackpack","OpenAllBags","CloseAllBags"}
for _,n in ipairs(nativeBags) do _G[n]=original end
IsBagOpen=noop
MultiActionBar_Update,ActionButton_UpdateHotkeys=original,original
SetItemButtonCount=original
CastingBarFrame:SetScript("OnEvent",original)
CastingBarFrame:SetScript("OnUpdate",original)
local external=scenario=="peers" or scenario=="late"
local function peers()
    Bagshui,ShaguPlates={},{}
    SLASH_OLDPROFILES1,SlashCmdList.OLDPROFILES="/AbP",original
    SLASH_OLDTRACK1,SlashCmdList.OLDTRACK="/Track",original
    SLASH_OLDINSPECT1,SlashCmdList.OLDINSPECT=(scenario=="peers" and "/SI" or "/siteminspect"),original
    SLASH_DIAGTRAIN1,SlashCmdList.DIAGTRAIN="/trdump",original
    SLASH_DIAGTABS1,SlashCmdList.DIAGTABS="/DFsBTabs",original
    SLASH_DIAGBOOK1,SlashCmdList.DIAGBOOK="/SbDbg",original
    SLASH_OTHERMAP1,SlashCmdList.OTHERMAP="/WmDump",original
    SLASH_WMSIZE1,SlashCmdList.WMSIZE="/other-size",original
    NotGrid={Container={},UnitFrames={raid1={}},IsActive=function() return true end}
    IsAddOnLoaded=function(n) return n=="Bagshui" or n=="ShaguPlates" or n=="NotGrid" end
end
if scenario=="peers" then peers() end
function GetNetStats() return 0,0,50 end
GetTrackingTexture,CursorHasItem,IsControlKeyDown,IsShiftKeyDown,IsAltKeyDown=noop,noop,noop,noop,noop
IsMouselooking,IsMouseButtonDown,CursorHasSpell,IsActionInRange=noop,noop,noop,noop
function GetFramerate() return 60 end
function GetCursorPosition() return 600,600 end
local now=10
function GetTime() return now end
-- Advance both clocks from the same fixture. An overloaded test host must
-- not change the order of a date-based one-shot and simulated zone entries.
local epoch=os.time({year=2026,month=12,day=26,hour=13})
function time(t) if t then return os.time(t) end return epoch+math.floor(now) end
function date(fmt,t) return os.date(fmt,t or time()) end
function ActionButton_GetPagedID(b) return b:GetID() end
function GetPlayerMapPosition() return 0,0 end
HasAction,GetActionTexture,MouseIsOver=noop,noop,noop
local encounter,restart
if scenario=="restart" then
    encounter=dofile("tests/p0_encounter.lua")(key,log)
    restart=dofile("tests/p0_restart.lua")(key,log)
end
if scenario=="rim" then
    function UnitThreatSituation(unit)
        if key=="reject" or key=="missing" then error("unavailable event must not enable threat") end
        if key=="broken" then error("optional threat API unavailable") end
        return 3
    end
    function IsThreatWarningEnabled() return true end
    function GetThreatStatusColor() return 1,0,0 end
end
if scenario=="battle" then encounter=dofile("tests/p0_encounter.lua")(key,log) end
if scenario=="isolated" then encounter=dofile("tests/p0_encounter.lua")(arg[5],log) end
if scenario=="identity" and (key=="login" or key=="reverse") then
    encounter=dofile("tests/p0_encounter.lua")(key=="reverse" and "enhanced-reverse" or "stock",log)
end
local hover
if scenario=="hover" then hover=dofile("tests/p0_hover.lua")(key,arg[5],arg[6]) end
local oldShow
if fault then
    if arg[5]=="alone" then
        SUPERWOW_VERSION,SpellInfo="test",noop
    end
    TargetFrame_CheckDead,TargetFrame_CheckClassification,TargetFrame_UpdateChallenges=original,original,original
    PlayerFrame_UpdateStatus=original
    local texture=_G[fault.."FrameTexture"]
    texture:SetWidth(232) texture:SetHeight(100)
    texture:SetPoint("CENTER",UIParent,"CENTER",30,36)
    -- The original anchor must remain intact through allocation and callbacks.
    function texture:GetNumPoints() return 1 end
    function texture:GetPoint() report("unexpected native anchor read") end
    if stage=="anchor" then
        local set=texture.SetPoint
        function texture:ClearAllPoints()
            self.anchor,self.relative,self.point,self.x,self.y=nil,nil,nil,nil,nil
        end
        function texture:SetPoint(...)
            self.SetPoint=set
            error("injected "..key)
        end
    end
    texture:SetTexture("native border")
    _G[fault.."Frame"]:SetScale(.96)
    oldShow=_G[fault.."FrameHealthBar"].Show
    TargetFrameHealthBar:SetScript("OnEnter",original)
    TargetFrameHealthBar:SetScript("OnLeave",original)
end
local noUIStrings=scenario=="battle" and arg[5]=="without-ui-locale"
local base={}
for k,v in pairs(_G) do base[k]=v end
for line in io.lines(DFUI_TEST_TOC) do
    if string.find(line,"%.lua$") and not string.find(line,"^#") then
        local path=string.gsub(line,"\\","/")
        source(path)
        if not (noUIStrings and path=="data/ui_locale.lua") then dofile(path) end
    end
end
if noUIStrings then
    assert(type(rawget(DFUI,"L"))=="function" and DFUI.L("戒指")=="戒指")
    assert(DFUI.Lang("QA","deDE")=="QA" and DFUI.LPath("QA / QA")=="QA / QA")
    assert(not next(DFUI.UIStrings))
end
source("profile")
if auraFault and key=="callback" then
    local install=DFUI.NewCallbacks
    function DFUI:NewCallbacks(mod,handlers)
        if mod=="Auras" then handlers.injected=function() error("injected "..key) end end
        return install(self,mod,handlers)
    end
elseif auraFault and key=="paint" then
    local debuff=DFUI_Libs.libdebuff
    local slot=debuff.Slot
    function debuff:Slot(unit,index)
        if unit=="target" then error("injected "..key) end
        return slot(self,unit,index)
    end
end
local drawn={}
if fault then
    local parent=_G[fault.."Frame"]
    local bar,install=DFUI.env.CreateStatusBar,DFUI.NewCallbacks
    DFUI.env.CreateStatusBar=function(p,w,h,options)
        if p==parent and stage=="allocate" and drawn[1] then error("injected "..key) end
        local f=bar(p,w,h,options)
        if p==parent then table.insert(drawn,f) end
        return f
    end
    function DFUI:NewCallbacks(mod,handlers)
        if mod==fault and stage=="callback" then
            handlers.injected=function() error("injected "..key) end
        end
        return install(self,mod,handlers)
    end
end
local expected,profile={},{}
for k,entry in pairs(DFUI.modules) do
    local fn,owner=entry.func,k
    entry.func=function()
        source(owner)
        if owner==fault and stage=="startup" then error("injected "..key) end
        setfenv(fn,DFUI:GetEnv())
        fn()
    end
    if fault and arg[5]=="nested" then
        -- Vary the Lua caller's register use without modifying the addon.
        -- This reproduced a process exit after the Target rollback on 5.0.3.
        entry.func=function()
            source(owner)
            setfenv(fn,DFUI:GetEnv())
            local a,b,c,d,e,f,g,h,i,j,l,m
            fn()
        end
    end
    local gui=string.find(string.lower(k),"^gui%-")
    local enabled=gui~=nil or scenario=="all" or scenario=="battle" or scenario=="identity"
        or scenario=="isolated" and string.find("_"..key.."_","_"..k.."_",1,true)~=nil
        or fault and (arg[5]~="alone" or k==fault or fault=="Player" and k=="Shield")
        or auraFault and k=="Auras"
        or scenario=="early" and (key~="alone" or k=="Player")
        or scenario=="rim" and k=="Player"
        or scenario=="corrupt" or external and (not key or key=="-" or k==key)
        or scenario=="only" and k==key or scenario=="except" and k~=key
    expected[k]=enabled
    profile[k]={enabled=enabled}
end
if scenario=="only" or scenario=="except" then assert(DFUI.modules[key],"unknown module") end
if encounter then
    -- Missing legacy options remain off during migration. Exercise explicit opt-in.
    profile.SuperWoW={enabled=true,castTracking=true}
    profile.Raid.prediction=true
end
DFUI_PROFILES={Default=profile}
DFUI_CUR_PROFILE={Hero="Default"}
DFUI_DB_SETUP={Hero=true}
if restart then restart.prepare(expected,profile) end
if scenario=="new" then
    DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_DB_SETUP={},{},{}
end
if scenario=="corrupt" then
    profile.Player.playerColor={1,"red",0}
    profile.Target.targetColor={1}
    profile.Cast.barWidth=-1
    profile.HealPredict.predictColor={1,false}
    for _,k in ipairs({"DFUI_BUGS","DFUI_HealthDB","DFUI_TrainerSpells","DFUI_ShieldDB","DFUI_PredictDB",
        "DFUI_TweaksMigration","DFUI_NameplateMigration","DFUI_PlatesAccount","DFUI_InventoryDB","DFUI_ActionLayouts",
        "DFUI_ChatHistory","DFUI_PlatesCharacter","DFUI_CharacterDB","DFUI_SettingsHistory","DFUI_MeterDB","DFUI_TalentBars"}) do
        _G[k]="torn"
    end
end
local reverse=false
local function emit(e,a,b,c,d,x)
    local count=table.getn(frames)
    for i=1,count do
        local f=frames[reverse and count+1-i or i]
        if f.events and f.events[e] then
            source(f.source)
            this,event,arg1,arg2,arg3,arg4,arg5=f,e,a,b,c,d,x
            local handler=f:GetScript("OnEvent")
            if handler then
                local ok,err=pcall(handler)
                if not ok then report((f.source or "?").." "..err) end
            end
        end
    end
end
local addon=DFUI:GetInfoOrCons("name")
local realName=UnitName
local opened,observer=0,0
if scenario=="identity" then
    UNKNOWN="Unknown"
    function UnitName(u) if u=="player" then return UNKNOWN end end
    DFUI_PROFILES.Keep={marker={value=127}}
    DFUI_CUR_PROFILE.Other="Keep"
    profile.Raid.width=78
    if key=="welcome" then
        DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_DB_SETUP={},{},{}
        local open=DFUI.Presets.Open
        function DFUI.Presets:Open(page,first)
            assert(page=="welcome" and first)
            opened=opened+1
            return open(self,page,first)
        end
    end
end
emit("ADDON_LOADED",addon)
emit("ADDON_LOADED",addon)
if scenario=="late" then
    peers()
    for _,addon in ipairs({"ShaguPlates","Bagshui","NotGrid"}) do emit("ADDON_LOADED",addon) end
end
if scenario=="identity" then
    assert(not DFUI.profileCharacter and not DFUI_CUR_PROFILE.Unknown)
    -- An integration can register after ADDON_LOADED but before a name exists.
    DFUI.Tweaks:Login(function()
        assert(DFUI.profileCharacter=="Hero" and DFUI.tempDB.Assist)
        observer=observer+1
    end)
    if key=="variables" then UnitName=realName end
end
local function repeatSetup()
    if scenario~="only" or key~="Trainer" and key~="SpellBook" and key~="Map" then return end
    local count=table.getn(frames)
    DFUI.modules[key].func()
    assert(table.getn(frames)==count,key.." created extra frames on repeat setup")
end
repeatSetup()
emit("VARIABLES_LOADED")
if scenario=="new" then
    for k in pairs(expected) do expected[k]=DFUI.tempDB[k].enabled==true end
end
if scenario=="identity" and (key=="login" or key=="reverse" or key=="welcome") then
    UnitName=realName
    reverse=key~="login"
end
emit("PLAYER_LOGIN")
if noUIStrings then
    assert(DFUI.gui.Base and DFUI.gui.Settings.RefreshPlateButton,"locale failure disabled settings")
end
if scenario=="identity" then
    reverse=false
    if key=="missing" then
        UnitName=realName
        emit("PLAYER_ENTERING_WORLD")
        emit("PLAYER_REGEN_ENABLED")
        emit("PLAYER_LOGOUT")
        assert(not errors[1],table.concat(errors,"\n"))
        assert(not DFUI.profileCharacter and not DFUI.loginQueue and not next(DFUI.tempDB))
        assert(DFUI_PROFILES.Default==profile and not DFUI_CUR_PROFILE.Unknown and DFUI_PROFILES.Keep.marker.value==127)
        assert(not DFUI.Meter.driver and not DFUIAssistDispatch and not DFUI.predictBars.player)
        assert(bindings==0 and observer==0)
        assert(messages==0 and CastSpellByName==noop and MultiActionBar_Update==original)
        log("PASS: profile startup",scenario,key,DFUI_TEST_TOC,table.getn(frames),messages,bindings)
        return
    end
    assert(DFUI.profileCharacter=="Hero" and not DFUI.loginQueue and not DFUI_CUR_PROFILE.Unknown)
    if key=="welcome" then
        assert(opened==1 and DFUI.Presets.first and not DFUI.Presets.welcome,"late welcome")
        emit("PLAYER_REGEN_ENABLED")
        assert(opened==1 and not DFUI.tempDB.Assist.autoSell and not DFUI.tempDB.Assist.autoAttack)
        for k in pairs(expected) do expected[k]=DFUI.tempDB[k].enabled==true end
    else
        assert(DFUI.tempDB.Raid.width==78 and DFUI_CUR_PROFILE.Other=="Keep" and DFUI_PROFILES.Keep.marker.value==127)
        assert(DFUI.Meter.driver:GetScript("OnUpdate") and DFUIAssistDispatch and not DFUIAssistDispatch.events.PLAYER_LOGIN)
        assert(DFUI.Raid.grid and DFUI_Libs.libpredict.started and DFUI.rollAnchor)
    end
    assert(not DFUI.events.PLAYER_LOGIN and observer==1,"late login observer")
end
if scenario=="early" then
    if key=="dead" then
        function UnitIsDeadOrGhost(u) return u=="player" end
        UnitIsDead=UnitIsDeadOrGhost
        emit("PLAYER_DEAD")
    elseif key=="waiting" or key=="alone" then
        function UnitHealth() return 0 end
        function UnitHealthMax() return 0 end
    end
    emit("UNIT_HEALTH","player")
    emit("UNIT_MAXHEALTH","player")
    emit("UNIT_MANA","player")
end
emit("PLAYER_ENTERING_WORLD")
if scenario=="early" then
    local bar=DFUI.predictBars.player
    if not bar or bar.val~=0 then report("expected zero on world entry") end
    function UnitHealth() return 711 end
    function UnitHealthMax() return 1000 end
    UnitIsDead,UnitIsDeadOrGhost=noop,noop
    if key=="dead" then emit("PLAYER_ALIVE") end
end
local function describe(stage)
    local seen={}
    for _,f in ipairs(frames) do
        local src=f.source or "native"
        seen[src]=seen[src] or {frames=0}
        local t=seen[src]
        t.frames=t.frames+1
        if f.events then
            if f:GetScript("OnUpdate") and f:IsVisible() then t.update=(t.update or 0)+1 end
            if f.mouse and f:IsVisible() then t.mouse=(t.mouse or 0)+1 end
            for k in pairs(f.events) do t[k]=(t[k] or 0)+1 end
        end
    end
    for owner,t in pairs(seen) do
        local items={}
        for k,v in pairs(t) do table.insert(items,k.."="..v) end
        table.sort(items)
        log(stage,owner,table.concat(items," "))
    end
    return seen
end
-- Exercise visible handlers for more than the delayed SuperWoW check.
local function tick(dt)
    dt=dt or .016
    now=now+dt
    local count=table.getn(frames)
    for i=1,count do
        local f=frames[i]
        local update=f.events and f:IsVisible() and f:GetScript("OnUpdate")
        if update then
            source(f.source)
            this,event,arg1,arg2,arg3,arg4,arg5=f,"OnUpdate",dt,nil,nil,nil,nil
            local ok,err=pcall(update)
            if not ok then report((f.source or "?").." "..err) end
        end
    end
end
local function zone()
    emit("PLAYER_LEAVING_WORLD")
    emit("PLAYER_ENTERING_WORLD")
    tick()
end
for i=1,35 do tick() end
if scenario=="early" then
    local bar,t=DFUI.predictBars.player,DFUI.unitTexts.player
    if not bar or bar.val~=711 or not t or not string.find(t.healthValue:GetText() or "","711",1,true) then
        report("missing health or text after early "..key)
    end
end
zone()
local before=describe("WARM")
for i=1,5 do zone() end
local after=describe("AFTER")
if scenario=="all" then
    for name,mod in pairs(DFUI.Assist.modules) do
        local events,methods={},{}
        for e in pairs(mod.events or {}) do table.insert(events,e) end
        for _,kind in ipairs({"load","onUpdate","cancel","refresh"}) do
            if type(mod[kind])=="function" then table.insert(methods,kind) end
        end
        table.sort(events)
        log("FEATURE",name,table.concat(events," "),table.concat(methods," "))
    end
end
for k,t in pairs(after) do
    for m,v in pairs(t) do
        if not before[k] or v~=(before[k][m] or 0) then
            report("changed on re-entry "..k.." "..m.." "..v.." vs "..tostring(before[k] and before[k][m]))
        end
    end
end
for k,t in pairs(before) do
    for m in pairs(t) do
        if not after[k] or not after[k][m] then report("lost on re-entry "..k.." "..m) end
    end
end
for k,v in pairs(expected) do
    if not v and after[k] then report("disabled module created objects "..k) end
    if k~=fault and not (auraFault and k=="Auras") and (DFUI.performance[k]~=nil)~=v then
        report("startup mismatch "..k)
    end
end
local function verify(ok,msg)
    if not ok then report(msg) end
end
if external and key=="Nameplates" then
    verify(not DFUI_Libs.libdebuff.started and not DFUI_Libs.libunitscan.started,"external plate collectors")
    verify(CastSpellByName==noop and UseAction==noop,"external plate spell hooks")
end
for _,f in ipairs(frames) do
    if f.events and (f.source=="Gui-info" or f.source=="GUI-Dragonflight" or f.source=="Gui-base")
        and f:GetScript("OnUpdate") and f:IsVisible() then report("hidden settings timer "..f.source) end
end
verify((MultiActionBar_Update~=original)==expected.Bars,"action bar update ownership")
if scenario=="rim" then
    verify(DFUI.predictBars.player and DFUI.predictBars.player.val==500,"optional threat broke the player bar")
    local driver,rim
    for _,f in ipairs(frames) do
        if f.events and f.events.UNIT_THREAT_SITUATION_UPDATE then
            verify(not driver,"duplicate threat listener")
            driver=f
        elseif driver and f.parent==driver then rim=f end
    end
    if key=="live" then
        assert(driver and rim and rim:IsVisible(),"active threat rim")
        UnitThreatSituation=function() error("optional provider stopped") end
        emit("UNIT_THREAT_SITUATION_UPDATE","player")
        verify(not rim:IsShown(),"stale threat after provider failure")
        local equal=UnitIsUnit
        UnitIsUnit=function(a,b) return a=="raid7" and b=="player" or equal(a,b) end
        UnitThreatSituation=function() return 3 end
        emit("UNIT_THREAT_SITUATION_UPDATE","raid7")
        UnitIsUnit=equal
        verify(rim:IsShown(),"threat rim failed to recover")
        UnitThreatSituation=function() return 0 end
        emit("UNIT_THREAT_SITUATION_UPDATE","player")
        verify(not rim:IsShown(),"threat rim did not clear")
    elseif key=="broken" then
        verify(not rim or not rim:IsShown(),"broken provider left a threat rim")
    else
        verify(not driver,"unsupported threat event retained")
    end
end
if not expected.Player or fault=="Player" then
    verify(not DFUI_Libs.libabsorb.started and not DFUI.activeScripts.ShieldPoller,
        "shield tracker without a player bar")
    verify(not after.Shield or not after.Shield.UNIT_COMBAT and not after.Shield.UNIT_AURA,
        "shield combat listeners without a player bar")
    verify(PlayerFrameHealthBar:IsShown() and PlayerFrameManaBar:IsShown() and PlayerFrameHealthBar.Show==playerShow
        and PlayerFrame_UpdateStatus==original and not DFUI.predictBars.player,"native player frame")
end
if not expected.Target then
    verify(TargetFrameHealthBar:IsShown() and TargetFrameManaBar:IsShown() and TargetFrame_CheckDead==original
        and TargetFrame_CheckClassification==original and not DFUI.predictBars.target,"native target frame")
end
if not expected.Auras or auraFault then
    for _,b in ipairs({BuffFrame,TemporaryEnchantFrame}) do
        verify(b:IsShown() and b:GetScript("OnEvent")==original and b:GetScript("OnUpdate")==original
            and b.events.PLAYER_AURAS_CHANGED,"native buff and enchant frames")
    end
    for _,f in ipairs(frames) do
        if f._name and string.find(f._name,"^DFUI_BuffBar_") then
            verify(not f:IsVisible() and not f:GetScript("OnUpdate"),"orphan buff row "..f._name)
        end
    end
end
if not expected.Auras or auraFault and key~="button" then
    verify(RefreshBuffs==nativeUpdate and TargetFrame_UpdateAuras==nativeUpdate and TargetDebuffButton_Update==nativeUpdate
        and TargetFrameBuff1:IsShown() and PetFrameBuff1:IsShown() and PartyMemberFrame1Buff1:IsShown(),"native unit auras")
end
if auraFault then
    verify(injections==1,"missing or repeated aura failure")
    if key~="button" then
        verify(not rawget(DFUI,"PreviewAuraLayout") and not rawget(DFUI,"RefreshTargetAuras") and not rawget(DFUI,"RefreshPartyAuras") and not after.Auras.update
            and not after.Auras.UNIT_AURA and not DFUI_Libs.libdebuff.started,"retained failed unit aura state")
        verify(not DFUI_AuraAnchor_Target and not DFUI_PlayerAuras,"failed aura anchor still published")
        verify(not DFUI_Libs.libdebuff.onCastReverted and not DFUI_Libs.libdebuff.onExactAura and not DFUI_Libs.libdebuff.onAuraUpdate
            and not DFUI.callbacks.Auras_targetDebuffs_changed,"failed aura callbacks still published")
    else
        verify(rawget(DFUI,"RefreshTargetAuras") and rawget(DFUI,"RefreshPartyAuras") and DFUI.performance.Auras,
            "unit auras blocked")
    end
end
for _,fn in ipairs({RefreshBuffs,PetFrame_Update,PartyMemberFrame_UpdateMember,TargetFrame_UpdateAuras}) do
    local a,b,c,n=fn(4,nil,"targettarget",8,nil)
    verify(a==4 and not b and c==8 and n==5,"lost unit update arguments or returns")
end
verify((ActionButton_UpdateHotkeys~=original)==expected.Bars,"hotkey update ownership")
verify(SetItemButtonCount==original,"bag bar captured the shared item count function")
local btn,mid,ret=ActionButton_UpdateHotkeys(ActionButton1)
verify(btn==ActionButton1 and mid==nil and ret==9,"native hotkey callback results")
verify((CastingBarFrame:GetScript("OnEvent")~=original)==expected.Cast,"cast event ownership")
verify((CastingBarFrame:GetScript("OnUpdate")~=original)==expected.Cast,"cast update ownership")
verify((DFUI.Meter.driver~=nil)==expected.Meter,"meter driver")
verify((DFUI_Libs.libpredict.started==true)==expected.HealPredict,"heal prediction")
verify((DFUI.Inventory.ready==true)==(expected.Bags and not external and scenario~="corrupt"),"bag activation")
for _,n in ipairs(nativeBags) do
    verify((_G[n]~=original)==(expected.Bags and not external and scenario~="corrupt"),"unexpected bag ownership "..n)
    if not expected.Bags or external or scenario=="corrupt" then
        local a,b,c=_G[n](4)
        verify(a==4 and b==nil and c==9,n.." lost return values")
    end
end
if not expected.Raid or external then
    verify(not DFUI.Raid.grid and not DFUI.raidHidesParty,"unexpected raid grid")
end
if not expected.Nameplates or external then
    verify(not DFUI_Libs.libnameplate.driver,"unexpected plate driver")
else
    verify(DFUI_Libs.libnameplate.driver,"missing plate driver")
end
if not expected.Cast then verify(CastingBarFrame:IsVisible() and not DFUI.castbar,"native casting bar") end
verify(bindings==0 and messages==0,"unexpected slot, binding or communication")
verify(not INVTYPE_WAND and not INVTYPE_GUN and not INVTYPE_PROJECTILE,"compare leaked localization")
if external then
    verify(SLASH_OLDPROFILES1=="/AbP" and SlashCmdList.OLDPROFILES==original
        and not SLASH_DFUIACTIONPROFILES1 and not SlashCmdList.DFUIACTIONPROFILES,"profile alias already in use")
    verify(SLASH_OLDTRACK1=="/Track" and SlashCmdList.OLDTRACK==original
        and not SLASH_DFUITRACK1 and not SlashCmdList.DFUITRACK,"tracking alias already in use")
    local other=scenario=="peers" and "/siteminspect" or "/si"
    verify(SlashCmdList.OLDINSPECT==original and SLASH_DFUIITEMINSPECT1==other
        and not SLASH_DFUIITEMINSPECT2 and type(SlashCmdList.DFUIITEMINSPECT)=="function","inspect alias already in use")
    verify(SLASH_DIAGTRAIN1=="/trdump" and SlashCmdList.DIAGTRAIN==original
        and not SLASH_DFTRDUMP1 and not SlashCmdList.DFTRDUMP,"trainer diagnostic already in use")
    verify(SLASH_DIAGTABS1=="/DFsBTabs" and SlashCmdList.DIAGTABS==original
        and not SLASH_DFSBTABS1 and not SlashCmdList.DFSBTABS,"another addon owns the spellbook tabs command")
    verify(SLASH_DIAGBOOK1=="/SbDbg" and SlashCmdList.DIAGBOOK==original
        and not SLASH_DFSBDBG1 and not SlashCmdList.DFSBDBG,"spellbook diagnostic already in use")
    verify(SLASH_OTHERMAP1=="/WmDump" and SlashCmdList.OTHERMAP==original
        and not SLASH_DFUIWMDUMP1 and not SLASH_WMDUMP1,"existing map command alias")
    verify(SLASH_WMSIZE1=="/other-size" and SlashCmdList.WMSIZE==original,"existing map command handler")
else
    verify(SLASH_DFUIACTIONPROFILES1=="/abp" and SlashCmdList.DFUIACTIONPROFILES==DFUI.ActionProfiles.Command,"manual profiles")
    verify((SLASH_DFUITRACK1=="/track")==expected.Map and (type(SlashCmdList.DFUITRACK)=="function")==expected.Map,"tracking command")
    verify((SLASH_DFTRDUMP1=="/trdump")==expected.Trainer and (type(SlashCmdList.DFTRDUMP)=="function")==expected.Trainer,"trainer diagnostic")
    verify((SLASH_DFSBTABS1=="/dfsbtabs")==expected.SpellBook and (type(SlashCmdList.DFSBTABS)=="function")==expected.SpellBook,"spellbook tabs")
    verify((SLASH_DFSBDBG1=="/sbdbg")==expected.SpellBook and (type(SlashCmdList.DFSBDBG)=="function")==expected.SpellBook,"spellbook diagnostic")
    verify(SLASH_DFUIITEMINSPECT1=="/si" and SLASH_DFUIITEMINSPECT2=="/siteminspect"
        and type(SlashCmdList.DFUIITEMINSPECT)=="function","inspect aliases")
    verify(SLASH_DFUIWMDUMP1=="/wmdump" and SLASH_DFUIWMSIZE1=="/wmsize"
        and type(SlashCmdList.DFUIWMSIZE)=="function" and type(SlashCmdList.DFUIWMDUMP)=="function","map diagnostics")
end
for k,v in pairs(_G) do
    if base[k]~=v and not (type(v)=="table" and v._scripts) then
        log("GLOBAL",k,base[k] and "changed" or "added",type(v))
        if scenario=="off" then
            verify(type(k)=="string" and (k=="event" or k=="arg1" or string.find(k,"^DFUI") or string.find(k,"^SLASH_DF")
                or string.find(k,"^BINDING_")),"unexpected global "..tostring(k))
        end
    end
end
if scenario=="new" then
    verify(not DFUI.tempDB.Assist.autoSell and not DFUI.tempDB.Assist.autoAttack,"new automation opt-in")
end
if hover then
    hover(verify,emit)
    verify(not after["core/compat.lua"].PLAYER_TARGET_CHANGED,"compat repeatedly scans static buttons")
    local nav=DFUI.gui.Settings.raidCard.nav
    verify(not nav:IsVisible() and not next(nav.events),"hidden roster settings subscriptions")
    this=nav
    nav:GetScript("OnShow")()
    verify(nav.events.RAID_ROSTER_UPDATE and nav.events.PARTY_MEMBERS_CHANGED,"visible roster settings")
    nav:GetScript("OnHide")()
    verify(not next(nav.events),"roster settings cleanup")
end
if scenario=="corrupt" then
    verify(type(DFUI_CharacterDB)=="table" and DFUI_InventoryDB=="torn","isolate damaged saved sections")
    verify(not DFUI.Inventory:CanSellJunk("item:42",0),"sale without protection data")
end
if scenario=="only" and key=="Assist" then
    local A=DFUI.Assist
    local function set(k,v) DFUI:SetTempDB("Assist",k,v) end
    local function idle()
        verify(not next(DFUIAssistDispatch.events) and not DFUIAssistDispatch:GetScript("OnUpdate"),"idle dispatch")
        verify(not DFUIAssistTargetArrow or not DFUIAssistTargetArrow:GetScript("OnUpdate"),"idle arrow")
        verify(not next(A.AttackBarFrame.events) and not A.AttackBarFrame:GetScript("OnUpdate"),"idle swing")
    end
    idle()
    verify(not after.Assist.update,"unexpected visible Assist timer")
    local function seller(wanted)
        local active=false
        for _,f in ipairs(frames) do
            if f.source=="modules/assist/sell.lua" and f.events and next(f.events) then
                verify(not active and f.events.MERCHANT_SHOW and f.events.MERCHANT_CLOSED,"seller events")
                active=true
            end
        end
        verify(active==wanted,"seller listener without a matching consumer "..tostring(wanted))
    end
    seller(false)
    verify(table.getn(A.order)==28,"Assist feature inventory")
    for _,name in ipairs(A.order) do
        local m=A.modules[name]
        set(name,true)
        verify(A:IsEnabled(name),"failed to enable "..name)
        local expected={}
        for ev in pairs(m.events or {}) do expected[ev]=true end
        if m.cancel then expected.PLAYER_ENTERING_WORLD,expected.PLAYER_LEAVING_WORLD=true,true end
        for ev in pairs(expected) do verify(DFUIAssistDispatch.events[ev],"missing "..name.." "..ev) end
        for ev in pairs(DFUIAssistDispatch.events) do verify(expected[ev],"unexpected "..name.." "..ev) end
        verify((DFUIAssistDispatch:GetScript("OnUpdate")~=nil)==(m.onUpdate~=nil),"update "..name)
        if name=="autoSell" then
            seller(true)
            set("masterOn",false)
            seller(false)
            set("masterOn",true)
            seller(true)
        end
        set(name,false)
        verify(not A:IsEnabled(name),"failed to disable "..name)
        idle()
    end
    seller(false)
    log("Assist gates",table.getn(A.order),"individual settings restored")
    local prior=TargetFrame:GetScript("OnClick")
    set("uiQuickMark",true)
    tick(1.1)
    verify(TargetFrame:GetScript("OnClick")~=prior,"no quick mark hook")
    set("uiQuickMark",false)
    verify(TargetFrame:GetScript("OnClick")==prior,"quick mark hook not released")
    set("uiQuickMark",true)
    tick(1.1)
    local hook=TargetFrame:GetScript("OnClick")
    local function other() hook() end
    TargetFrame:SetScript("OnClick",other)
    set("uiQuickMark",false)
    verify(TargetFrame:GetScript("OnClick")==other,"replaced external click script")
    set("uiQuickMark",true)
    tick(1.1)
    verify(TargetFrame:GetScript("OnClick")==other,"duplicate quick mark hook")
    set("uiQuickMark",false)
    set("safeHealth",true)
    verify(DFUIAssistDispatch.events.UNIT_HEALTH and not DFUIAssistDispatch.events.MIRROR_TIMER_START,"health only")
    A.SetDangerFlash("health",true)
    verify(DFUIAssistDispatch:GetScript("OnUpdate"),"danger pulse stopped")
    set("safeHealth",false)
    idle()
    set("uiTargetArrow",true)
    set("uiAttackBar",true)
    set("safeBreath",true)
    local function active()
        verify(DFUIAssistDispatch.events.MIRROR_TIMER_START and DFUIAssistDispatch:GetScript("OnUpdate"),"breath")
        verify(DFUIAssistTargetArrow and DFUIAssistTargetArrow:GetScript("OnUpdate"),"target arrow")
        verify(A.AttackBarFrame.events.CHAT_MSG_COMBAT_SELF_HITS,"swing")
    end
    active()
    set("masterOn",false)
    idle()
    set("masterOn",true)
    active()
    DFUI.tempDB.Assist.masterOn=false
    A:OnProfileChanged()
    idle()
end
if encounter then
    local bagHandlers={}
    for _,n in ipairs(nativeBags) do bagHandlers[n]=_G[n] end
    reverse=string.find(scenario=="isolated" and arg[5] or key,"reverse")~=nil
    encounter(emit,tick,frames,verify,expected,restart)
    if scenario=="isolated" then
        verify(messages==0 and bindings==0,"unexpected outgoing traffic or binding writes")
        verify((CastingBarFrame:GetScript("OnEvent")~=original)==expected.Cast,"player cast takeover after combat")
        verify((ActionButton_UpdateHotkeys~=original)==expected.Bars,"hotkey takeover after combat")
        for _,n in ipairs(nativeBags) do
            verify(_G[n]==bagHandlers[n] and ((_G[n]~=original)==expected.Bags),"bag ownership changed during combat "..n)
        end
        local replayed=describe("FINISH")
        for k,v in pairs(expected) do
            if not v then verify(not replayed[k],"disabled module created runtime objects "..k) end
        end
    end
end
if fault then
    local h,m=_G[fault.."FrameHealthBar"],_G[fault.."FrameManaBar"]
    local texture=_G[fault.."FrameTexture"]
    for cb in pairs(DFUI.callbacks) do
        verify(string.sub(cb,1,string.len(fault)+1)~=fault.."_","retained failed callback "..cb)
    end
    DFUI:TriggerCallback(fault.."_frameScale_changed",1.21)
    verify(texture:GetWidth()==232 and texture:GetHeight()==100 and texture:GetTexture()=="native border"
        and texture.anchor=="CENTER" and texture.relative==UIParent and texture.x==30 and texture.y==36
        and _G[fault.."Frame"]:GetScale()==.96,"native appearance not restored")
    verify(injections==1 and (stage=="startup" or drawn[1]),"failed setup missing or repeated")
    verify(h:IsShown() and m:IsShown() and h.Show==oldShow,"native bars lost")
    verify(not DFUI.predictBars[string.lower(fault)],"partial prediction bar")
    for _,f in ipairs(drawn) do verify(not f:IsShown(),"unfinished custom bar") end
    for k,n in pairs(after[fault] or {}) do
        if k~="frames" and n>0 then report("orphan "..fault.." "..k) end
    end
    if fault=="Target" then
        verify(TargetFrame_CheckDead==original and TargetFrame_CheckClassification==original
            and TargetFrame_UpdateChallenges==original and h:GetScript("OnEnter")==original
            and h:GetScript("OnLeave")==original,"target callbacks replaced")
        if expected.Player then
            verify(DFUI.predictBars.player and DFUI.unitTexts.player,"player blocked by failed target")
            verify(DFUI.libhealth.started,"shared health observer removed")
        else
            verify(not DFUI.libhealth.started and not next(DFUI_LibHealthFrame.events),"orphan target health observer")
        end
    else
        verify(PlayerFrame_UpdateStatus==original,"lost native status handler")
        verify(not DFUI.unitTexts.player and (not expected.Target or DFUI.predictBars.target),
            "player failed but published text or blocked target")
        verify(not next(DFUIShieldMonitor.events),"shield still monitors failed player")
        if arg[5]=="alone" then
            for _,w in ipairs(frames) do
                verify(not w.events or not w.events.UNIT_CASTEVENT,"orphan enhanced shield cast listener")
            end
        end
    end
    emit("UNIT_HEALTH","player")
    emit("PLAYER_TARGET_CHANGED")
    tick()
end
-- Second or later writes can also fail after earlier regions have moved.
if scenario=="all" then
    local prior={noop}
    DFUI.callbacks.AnchorProbe_scale_changed=prior
    for _,mode in ipairs({"multiple","missing","later","unresolved","persistent","hook"}) do
        local frame=CreateFrame("Frame",nil,UIParent)
        frame:SetScale(.96)
        frame:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",10,12)
        local border,background=frame:CreateTexture(),frame:CreateTexture()
        border:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",40,48)
        border:SetWidth(232)
        local set=border.SetPoint
        function border:ClearAllPoints()
            self.anchor,self.relative,self.point,self.x,self.y=nil,nil,nil,nil,nil
        end
        if mode=="unresolved" then border.GetLeft=noop end
        if mode=="multiple" or mode=="unresolved" or mode=="persistent" then
            function border:GetNumPoints() return self.anchor and 2 or 0 end
        elseif mode=="missing" then border.GetNumPoints=false end
        function border:GetPoint() report("unexpected anchor probe read") end
        local reject=mode=="later" and background or border
        function reject:SetPoint(...)
            if mode=="hook" then set(self,unpack(arg)) end
            if mode=="hook" or not self.anchor then
                if mode~="persistent" then self.SetPoint=set end
                error("rejected anchor write")
            end
            return set(self,unpack(arg))
        end
        local setup={texts={}}
        function setup:Run()
            border:SetWidth(256)
            DFUI:PlaceUnitRegion(self,border,"TOPLEFT",frame,"TOPLEFT",0,0)
            DFUI:PlaceUnitRegion(self,background,"TOPLEFT",frame,"TOPLEFT",0,0)
        end
        local ok,reason=DFUI:InitUnitBars("AnchorProbe",setup,
            {scale=function() frame:SetScale(1.2) end},nil,frame,border,background)
        assert(not ok and string.find(tostring(reason),"rejected anchor write",1,true),mode)
        assert(DFUI.callbacks.AnchorProbe_scale_changed==prior and frame:GetScale()==.96)
        assert(not setup.pendingPoints and border:GetWidth()==232)
        if mode=="unresolved" or mode=="persistent" then
            assert(border.allPointsTarget==frame,mode)
        else
            assert(border.anchor=="BOTTOMLEFT" and border.relative==frame and border.x==30 and border.y==36,mode)
        end
    end
    DFUI.callbacks.AnchorProbe_scale_changed=nil
    log("PASS: native anchor commit rollback and callback restoration")
end
-- 完整启动后的头像设置：缩放不改变已保存的屏幕位置，单独调色不覆盖统一暗化，两个目标框的反应颜色一致。
if scenario=="all" then
    local function near(value,want,label) assert(math.abs(value-want)<.001,label.." "..value.." ~= "..want) end
    local function same(a,b) return a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
    local parents={PetFrame=PlayerFrame,TargetofTargetFrame=TargetFrame}
    local saved={}
    for i,name in ipairs({"PlayerFrame","TargetFrame","PetFrame","TargetofTargetFrame","PartyMemberFrame1","PartyMemberFrame4","DFUIFocusFrame"}) do
        local f=assert(_G[name],name)
        f.testScale=1
        function f:SetScale(v) self.testScale=v end
        function f:GetEffectiveScale() return self.testScale*(parents[name] and parents[name].testScale or 1) end
        function f:SetPoint(...) self.testPoint=arg end
        saved[name]=DFUI_FRAMEPOS[name] or false
        DFUI_FRAMEPOS[name]={point="TOPLEFT",ox=100*i,oy=-50}
    end
    local function placed(label)
        for name in pairs(saved) do
            local f,pos=_G[name],DFUI_FRAMEPOS[name]
            assert(f.testPoint and f.testPoint[1]=="TOPLEFT" and f.testPoint[2]==UIParent,label.." "..name.." not placed")
            near(f.testPoint[4]*f:GetEffectiveScale(),pos.ox,label.." "..name)
            near(f.testPoint[5]*f:GetEffectiveScale(),pos.oy,label.." "..name)
        end
    end
    for _,name in ipairs({"Player.frameScale","Target.frameScale","Mini.petFrameScale","Mini.totFrameScale","Mini.partyFrameScale","Focus.focusFrameScale"}) do
        local _,_,m,k=string.find(name,"(%a+)%.(%a+)")
        local old=DFUI.tempDB[m][k]
        for frame in pairs(saved) do DFUI:ApplyFramePos(_G[frame],DFUI_FRAMEPOS[frame]) end
        DFUI:SetTempDB(m,k,1.3)
        placed(name)
        DFUI:SetTempDB(m,k,old)
        placed(name.." restored")
    end
    -- 没有保存位置、旧格式坐标或停用布局模块时，只改缩放，不移动框体。
    local function untouched(pos,enabled)
        local on=DFUI.tempDB.Frames.enabled
        DFUI_FRAMEPOS.PlayerFrame,DFUI.tempDB.Frames.enabled=pos,enabled
        PlayerFrame.testPoint=nil
        DFUI:SetTempDB("Player","frameScale",1.2)
        assert(PlayerFrame.testScale==1.2 and not PlayerFrame.testPoint)
        DFUI:SetTempDB("Player","frameScale",1)
        DFUI.tempDB.Frames.enabled=on
    end
    untouched(nil,true) untouched({x=10,y=20},true) untouched({point="TOPLEFT",ox=1,oy=1},false)
    for name,pos in pairs(saved) do DFUI_FRAMEPOS[name]=pos or nil end

    local ui=DFUI.tempDB.Ui
    local dark,shade=ui.darkFrames,ui.darkTint
    for _,row in ipairs({{"PlayerFrameTexture","Player","player"},{"TargetFrameTexture","Target","target"},{"PetFrameTexture","Mini","mini"}}) do
        local texture=_G[row[1]]
        texture.testColor={1,1,1}
        function texture:SetVertexColor(...) self.testColor=arg end
        function texture:GetVertexColor() return unpack(self.testColor) end
    end
    DFUI:SetTempDB("Ui","darkTint",{.5,.5,.5})
    DFUI:SetTempDB("Ui","darkFrames",true)
    for _,row in ipairs({{"PlayerFrameTexture","Player","player"},{"TargetFrameTexture","Target","target"},{"PetFrameTexture","Mini","mini"}}) do
        local texture,m,k=_G[row[1]],row[2],row[3]
        local color,mode=DFUI.tempDB[m][k.."Color"],DFUI.tempDB[m][k.."DarkMode"]
        DFUI:SetTempDB(m,k.."DarkMode",.5)
        near(texture.testColor[1],.25,m.." dark mode dropped the shared tint")
        DFUI:SetTempDB(m,k.."DarkMode",0)
        DFUI:SetTempDB(m,k.."Color",{.8,.6,.4})
        near(texture.testColor[1],.4,m.." color dropped the shared tint")
        DFUI:SetTempDB("Ui","darkFrames",false)
        near(texture.testColor[1],.8,m.." base color lost")
        DFUI:SetTempDB("Ui","darkFrames",true)
        DFUI:SetTempDB(m,k.."Color",color)
        DFUI:SetTempDB(m,k.."DarkMode",mode)
    end
    DFUI:SetTempDB("Ui","darkTint",shade)
    DFUI:SetTempDB("Ui","darkFrames",dark)

    local tot
    for _,f in ipairs(frames) do
        if f.parent==TargetofTargetFrame and rawget(f,"SetFillColor") and f:GetHeight()==13 then tot=f end
    end
    local target=assert(DFUI.predictBars.target)
    assert(tot,"target of target bar")
    local exists,relation,person,tapped=UnitExists,UnitReaction,UnitIsPlayer,UnitIsTapped
    local fill={target.SetFillColor,tot.SetFillColor}
    function target:SetFillColor(...) self.testFill=arg end
    function tot:SetFillColor(...) self.testFill=arg end
    UnitExists=function() return 1 end
    UnitIsPlayer,UnitIsTapped=noop,noop
    for value=1,8 do
        UnitReaction=function() return value end
        DFUI:TriggerCallback("Target_colorReaction_changed",true)
        DFUI:TriggerCallback("Mini_colorReaction_changed",true)
        local want=value<=2 and {1,0,0} or value<=4 and {1,1,0} or {0,1,0}
        assert(target.testFill and same(target.testFill,want),"target reaction "..value)
        assert(tot.testFill and same(tot.testFill,want),"target of target reaction "..value)
    end
    UnitExists,UnitReaction,UnitIsPlayer,UnitIsTapped=exists,relation,person,tapped
    target.SetFillColor,tot.SetFillColor=unpack(fill)
    log("PASS: portrait scale keeps saved positions, shared tint and reaction colors")
end
repeatSetup()
emit("PLAYER_LOGOUT")
if restart then
    assert(bindings==0 and messages==0,"reload wrote bindings or sent traffic")
    restart.save()
end
assert(not errors[1],table.getn(errors).." errors")
log("PASS: profile startup",scenario,key,DFUI_TEST_TOC,table.getn(frames),messages,bindings)
