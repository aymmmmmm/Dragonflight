-- Lua 5.0.3. Exercise the Social module with local, mutable rosters only.
local log=print
local failures={}
local function check(ok,reason)
    if not ok then table.insert(failures,reason) end
end
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
-- The settings font multiplier and UIParent zoom are independent.
local pxW,pxH=tonumber(arg[2]) or 1366,tonumber(arg[3]) or 768
local guiScale,zoom=tonumber(arg[4]) or 1,tonumber(arg[5]) or 1
local pixels=pxH/768*zoom
UIParent:SetWidth(pxW/pixels)
UIParent:SetHeight(pxH/pixels)
UIParent:SetScale(zoom)
DFUI:InitTempDB()
DFUI.tempDB["GUI-Dragonflight"].guiFontScale=guiScale
assert(DFUI.tools.ScaledSize(20)==math.floor(20*guiScale+.5))
local saved={layout={x=39},font="custom",keys={"CTRL-G"},profile="sample"}
DFUI_CharacterDB={unrelated=saved}
local mage=assert(({zhCN="法师",zhTW="法師",enUS="Mage",deDE="Magier",frFR="Mage",
    esES="Mago",ruRU="Маг",koKR="마법사"})[GetLocale()])
-- Cover both clients with localized class globals and older clients without them.
if zoom==1 and GetLocale()~="zhCN" and GetLocale()~="enUS" then
    LOCALIZED_CLASS_NAMES_MALE={MAGE=mage}
end
-- Stable UTF-8 width model for overflow tests, not client glyph metrics.
local function width(s,size)
    local n=0
    s=string.gsub(tostring(s),"|c%x%x%x%x%x%x%x%x","")
    s=string.gsub(s,"|r","")
    for i=1,string.len(s) do
        local b=string.byte(s,i)
        if b<128 then n=n+.55 elseif b>=224 then n=n+1 elseif b>=192 then n=n+.65 end
    end
    return n*size
end
local create=CreateFrame
local guildBanner
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    local setPoint=f.SetPoint
    function f:SetPoint(point,relative,other,x,y)
        if relative==DFUI_FriendsBg and relative then
            self.panelAnchors=self.panelAnchors or {}
            self.panelAnchors[point]={x=x,y=y}
            if self==DFUI_FriendsInset and point=="BOTTOMRIGHT" and self.panelAnchors.TOPLEFT then
                self.top=relative.height+self.panelAnchors.TOPLEFT.y-y
            end
        end
        setPoint(self,point,relative,other,x,y)
    end
    local texture=f.CreateTexture
    function f:CreateTexture(...)
        local t=texture(self,unpack(arg))
        t.drawLayer=arg[2]
        function t:SetDrawLayer(v) self.drawLayer=v end
        function t:SetBlendMode(v) self.blend=v end
        function t:SetGradientAlpha(...) self.gradient=arg end
        function t:SetDesaturated(v) self.desat=v end
        local setter=t.SetTexture
        function t:SetTexture(path,...)
            self.path=path
            if type(path)=="number" then self.solid={path,unpack(arg)} end
            if type(path)=="string" and string.find(path,"INV_BannerPVP_",1,true) then guildBanner=self end
            return setter(self,path,unpack(arg))
        end
        function t:SetTexCoord(...) self.uv=arg end
        function t:SetVertexColor(r,g,b) self.red,self.green,self.blue=r,g,b end
        return t
    end
    function f:SetTextColor(r,g,b) self.red,self.green,self.blue=r,g,b end
    function f:SetTextInsets(l,r,t,b) self.rightInset=r end
    function f:EnableMouse(v) self.mouse=v end
    function f:EnableMouseWheel(v) self.wheel=v end
    function f:SetAlpha(a) self.alpha=a end
    function f:Click()
        if not self.disabled then
            self.clicked=(self.clicked or 0)+1
            if self:GetScript("OnClick") then call(self,"OnClick","LeftButton") end
        end
    end
    function f:GetParent() return self.parent end
    function f:SetParent(v) self.parent=v end
    function f:GetObjectType() return self.kind end
    function f:GetFontString() return self.label end
    function f:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.font,self.size,self.flags=path,size,flags end
    function f:GetStringWidth() return width(self:GetText(),self.size or 12) end
    function f:GetFont() return self.font or "font",self.size or 12,self.flags or "" end
    function f:SetFrameLevel(level) self.layer=level end
    function f:SetFrameStrata(strata) self.strata=strata end
    function f:GetFrameStrata()
        if self.strata then return self.strata end
        if self.parent and self.parent~=UIParent then return self.parent:GetFrameStrata() end
        return "MEDIUM"
    end
    function f:GetFrameLevel() return self.layer or (self.parent and self.parent:GetFrameLevel()+1) or 1 end
    function f:GetTop() return self.top or 0 end
    function f:GetBottom() return 0 end
    function f:GetChecked() return self.checked end
    function f:SetChecked(v) self.checked=v end
    function f:IsEnabled() return not self.disabled end
    function f:Show()
        if not self.hidden then return end
        self.hidden=false
        if self:GetScript("OnShow") then call(self,"OnShow") end
    end
    if kind=="Button" then f.label=f:CreateFontString(nil,"OVERLAY","GameFontNormal") end
    return f
end
for name in string.gfind([[
FriendsFrame FriendsFrameTopLeft FriendsFrameTopRight FriendsFrameBottomLeft FriendsFrameBottomRight
FriendsFrameTab1 FriendsFrameTab2 FriendsFrameTab3 FriendsFrameTab4 FriendsFrameCloseButton FriendsDropDown
FriendsFrameToggleTab1 FriendsFrameToggleTab2 IgnoreFrameToggleTab1 IgnoreFrameToggleTab2
FriendsFrameFriendsScrollFrame FriendsFrameIgnoreScrollFrame FriendsFrameIgnorePlayerButton FriendsFrameStopIgnoreButton
GuildFrameGuildInformationButton GuildFrameAddMemberButton GuildFrameControlButton GuildMOTDEditButton
GuildFrameGuildListToggleButton GuildFrameLFGButton GuildFrameLFGFrame GuildFrameSearchBox
GuildListScrollFrame WhoListScrollFrame WhoFrameTotals RaidFrameRaidDescription
RaidFrameConvertToRaidButton RaidFrameRaidInfoButton
]],"%w+") do CreateFrame("Button",name) end
for _,name in ipairs({"FriendsListFrame","IgnoreListFrame","GuildFrame","WhoFrame","RaidFrame","GuildStatusFrame"}) do
    CreateFrame("Frame",name,FriendsFrame):Hide()
end
for i=1,4 do
    CreateFrame("Button","WhoFrameColumnHeader"..i,WhoFrame)
    -- FriendsFrame.xml GuildFrameColumnHeaderTemplate dispatches the current sortType.
    local header=CreateFrame("Button","GuildFrameColumnHeader"..i,GuildFrame)
    header:SetScript("OnClick",function()
        if this.sortType then SortGuildRoster(this.sortType) end
    end)
end
-- Native XML keeps this dropdown under header 2. Its OnShow initializes the sort field.
CreateFrame("Frame","WhoFrameDropDown",WhoFrameColumnHeader2)
CreateFrame("Button","WhoFrameDropDownButton",WhoFrameDropDown)
local parchment=CreateFrame("Texture",nil,FriendsFrame)
function parchment:GetTexture() return "Interface\\FriendsFrame\\FriendsFrameScrollIcon" end
function FriendsFrame:GetRegions() return parchment end
local detail=CreateFrame("Frame","GuildMemberDetailFrame",GuildFrame)
detail:Hide()
CreateFrame("Frame","GuildControlPopupFrame",UIParent):Hide()
CreateFrame("Frame","GuildInfoFrame",FriendsFrame):Hide()
GuildInfoTitle=CreateFrame("FontString",nil,GuildInfoFrame)
for _,name in ipairs({"GuildFramePromoteButton","GuildFrameDemoteButton","GuildMemberRemoveButton","GuildMemberGroupInviteButton"}) do
    CreateFrame("Button",name,detail)
end
CreateFrame("Frame","GuildMemberNoteBackground",detail)
CreateFrame("Frame","GuildMemberOfficerNoteBackground",detail)
CreateFrame("FontString","PersonalNoteText",GuildMemberNoteBackground)
CreateFrame("FontString","OfficerNoteText",GuildMemberOfficerNoteBackground)
CreateFrame("FontString","GuildMemberDetailOnlineText",detail)
CreateFrame("FontString","GuildMemberDetailOfficerNoteLabel",detail)
GuildMemberNoteBackground:SetScript("OnMouseUp",noop)
GuildMemberOfficerNoteBackground:SetScript("OnMouseUp",noop)
GuildMemberGroupInviteButton:SetScript("OnClick",noop)
GuildFramePromoteButton:SetScript("OnClick",noop)
local officer=false
function CanViewOfficerNote() return officer end
function CanEditPublicNote() return true end
function CanEditOfficerNote() return false end
IGNORES_TO_DISPLAY=20
for i=1,20 do CreateFrame("Button","FriendsFrameIgnoreButton"..i,IgnoreListFrame) end
local ignoreSlider=CreateFrame("Slider","FriendsFrameIgnoreScrollFrameScrollBar",FriendsFrameIgnoreScrollFrame)
function ignoreSlider:GetValueStep() return 16 end
function ignoreSlider:GetMinMaxValues() return 0,32 end
local ignoreGlow=FriendsFrameIgnoreButton1:CreateTexture(nil,"HIGHLIGHT")
function FriendsFrameIgnoreButton1:GetHighlightTexture() return ignoreGlow end
function ignoreSlider:SetValue(value)
    self.value=value
    for i=1,20 do _G["FriendsFrameIgnoreButton"..i]:SetID(i+math.floor(value/16+.5)) end
    IgnoreList_Update()
end
local now,selected,member,raid=10,0,0,0
local friend,who,guild={},{},{}
local calls,sends,route,menu,removed,told=0,0,0,{}
for i=1,500 do
    guild[i]="Guild"..i
    if i<=40 then friend[i]="Friend"..i who[i]="Who"..i end
end
function GetTime() return now end
function GetDifficultyColor() return {r=1,g=0,b=0} end
function GetNumFriends() return table.getn(friend) end
function GetFriendInfo(i) return friend[i],60,mage,"Town",friend[i]~="Friend2","" end
function GetSelectedFriend() return selected end
function SetSelectedFriend(i) selected=i end
function GetNumWhoResults() return table.getn(who) end
function GetWhoInfo(i) return who[i],"Guild",60,"Human",mage,"Town" end
function SetWhoToUI(v) route=v end
local lastQuery,sort,unignored
local ignores={"Enemy","Troll"}
function GetNumIgnores() return table.getn(ignores) end
function GetIgnoreName(i) return ignores[i] end
function SetSelectedIgnore(i) FriendsFrame.selectedIgnore=i end
function DelIgnore(name) unignored=name end
function IgnoreList_Update() end
FriendsFrameIgnoreButton1:SetScript("OnClick",function() SetSelectedIgnore(this:GetID()) end)
function GetMapContinents() return "Continent" end
function GetMapZones(i)
    local zones={"Town","City"}
    for k=3,65 do zones[k]="Zone"..k end
    return unpack(zones)
end
function GetNumPartyMembers() return 1 end
function UnitName(unit) return unit=="player" and "Self" or "PartyMate" end
local lastDead=true
function GetRaidRosterInfo(i)
    return "Player"..i,0,math.ceil(i/5),60,"Mage",i==2 and "PRIEST" or "MAGE","City",i~=39,i==40 and lastDead
end
function SortWho(k) sort=k end
function SendWho(q) sends=sends+1 lastQuery=q end
function GetNumGuildMembers() return table.getn(guild) end
function GetGuildRosterInfo(i)
    calls=calls+1
    return guild[i],"Rank",1,60,mage,"Town",i==21 and "" or "Note","Officer "..i,i~=2
end
function SetGuildRosterSelection(i) member=i end
function GetGuildRosterSelection() return member end
function GetNumRaidMembers() return raid end
local inGuild=true
function IsInGuild() return inGuild end
local popup,ignored
function StaticPopup_Show(id,question,_,data)
    assert(id=="DFUI_SOCIAL_CONFIRM" and string.find(question,data.name,1,true))
    popup=data
end
local function accept(name,action)
    assert(popup and popup.name==name and popup.action==action)
    StaticPopupDialogs.DFUI_SOCIAL_CONFIRM.OnAccept(popup)
    popup=nil
end
function AddIgnore(n) ignored=n end
function RemoveFriend(n) removed=n end
function ChatFrame_SendTell(n) told=n end
function UIDropDownMenu_AddButton(info) table.insert(menu,info) end
function ToggleDropDownMenu() menu={} FriendsDropDown.initialize() end
function FriendsFrame_ShowSubFrame(name)
    for _,f in ipairs({FriendsListFrame,IgnoreListFrame,GuildFrame,WhoFrame,RaidFrame}) do
        if f:GetName()==name then f:Show() else f:Hide() end
    end
end
function GuildStatus_Update()
    GuildFrameColumnHeader2:SetWidth(120)
    detail:SetHeight(officer and 255 or 195)
    GuildMemberDetailOfficerNoteLabel:Show()
    GuildMemberOfficerNoteBackground:Show()
end
function SortGuildRoster(key)
    GuildFrame.lastSort=key
    guild[1],guild[2]=guild[2],guild[1]
end
local nativeRefreshes=0
function FriendsFrame_Update()
    nativeRefreshes=nativeRefreshes+1
    if FriendsFrame.selectedTab==3 then GuildStatus_Update() end
    if FriendsFrame.selectedTab==2 then WhoList_Update() end
end
FriendsList_Update,WhoList_Update,RaidFrame_Update,PanelTemplates_SetTab=noop,noop,noop,noop
DFUI:GetEnv().CenterFrame=noop
DFUI.tempDB.Social.classColors=true
DFUI.tempDB.Chat.playerColors=false
DFUI.Tweaks.SocialMatch=noop
DFUI_Libs.libunitscan.Friend=function(_,name,level,class) return class,level end
local function tick()
    for _,f in ipairs(frames) do
        if f:IsVisible() and f:GetScript("OnUpdate") then call(f,"OnUpdate",1/60) end
    end
end
local function fire(key,value)
    event=key
    for _,f in ipairs(frames) do
        if f[key]==true and f:GetScript("OnEvent") then call(f,"OnEvent",value) end
    end
    event=nil
end
local function button(parent,text)
    for _,f in ipairs(frames) do
        if f.parent==parent and f.label and f.label.content==text then return f end
    end
    error(text)
end
local editMOTD=false
function CanEditMOTD() return editMOTD end
GuildFrameGuildInformationButton:SetText("公会信息")
GuildFrameAddMemberButton:SetText("添加成员")
GuildFrameControlButton:SetText("公会控制")
GuildFrameAddMemberButton:Disable()
GuildFrameControlButton:Disable()
GuildFrameGuildListToggleButton:SetScript("OnClick",function()
    if GuildStatusFrame:IsShown() then GuildStatusFrame:Hide() else GuildStatusFrame:Show() end
    GuildStatus_Update()
end)
FriendsFrame.showFriendsList=true
FriendsFrame:SetScript("OnShow",function()
    if FriendsFrame.selectedTab then FriendsFrame_Update() end
end)
PlaySound=noop
local skinDrivers={}
do
    local first=table.getn(frames)+1
    run("Scrollbar")
    for i=first,table.getn(frames) do
        local f=frames[i]
        for _,key in ipairs({"PLAYER_ENTERING_WORLD","ADDON_LOADED"}) do
            if rawget(f,key) then skinDrivers[key]=f end
        end
    end
end
local earlySkin=arg[5]=="0.8"
if earlySkin then
    DFUI.SkinDropDown(WhoFrameDropDown)
    assert(WhoFrameDropDown._dfBg)
end
function SetPortraitToTexture(tex,path) tex.portraitInput=path end
-- Some client XML variants declare the native checkbox as a virtual template.
if arg[6]=="checklist" then GuildFrameLFGButton=nil end
run("Social")
local bg=DFUI_FriendsBg
local screen=UIParent:GetWidth()
local left,top=(screen-FriendsFrame.width)/2+12,(UIParent:GetHeight()-FriendsFrame.height)/2+12
function bg:GetEffectiveScale() return zoom end
function bg:GetLeft() return left end
function bg:GetRight() return left+self.width end
assert(bg:GetFrameLevel()>FriendsFrame:GetFrameLevel())
for _,frame in ipairs({FriendsFrame,bg,DFUI_FriendsInset,DFUI_WhoInset,DFUI_GuildInset,
        DFUI_RaidInset,GuildControlPopupFrame,DFUI_EditFriendNote:GetParent(),DFUI_EditFriendNote}) do
    assert(frame:GetFrameStrata()=="HIGH","social content below chat shortcuts")
end
assert((left-13)*pixels>=0 and (top-18)*pixels>=0)
assert((bg:GetRight()+258)*pixels<=pxW and (top+bg.height+32)*pixels<=pxH)
assert(FriendsFrame.width-12-32==bg.width and FriendsFrame.height-12-75==bg.height)
assert(guildBanner and guildBanner.uv and guildBanner.uv[1]==4/64 and guildBanner.uv[2]==60/64
    and guildBanner.uv[3]==4/64 and guildBanner.uv[4]==60/64)
-- Measured against the 460 x 575 prototype, in logical pixels before UI scale.
for _,spec in ipairs({{DFUI_FriendsInset,102,370},{DFUI_WhoInset,68,395},
    {DFUI_GuildInset,136,360},{DFUI_RaidInset,90,440}}) do
    local inset=spec[1]
    local tl,br=inset.panelAnchors.TOPLEFT,inset.panelAnchors.BOTTOMRIGHT
    assert(tl.x==10 and br.x==-10 and -tl.y==spec[2],inset:GetName())
    inset.top=DFUI_FriendsBg.height+tl.y-br.y
    assert(inset.top==spec[3] and spec[2]+inset.top<=530)
end
local function tab(i)
    call(DFUI_FriendsBg.Tabs[i],"OnClick")
    tick()
    assert(bg.dfEmblem.art==(i==4 and "ui-lfr-portrait" or "battlenet-portrait"))
    assert(string.find(bg.dfEmblem.icon.path,bg.dfEmblem.art..".blp",1,true))
    for j,panel in ipairs({DFUI_FriendsInset,DFUI_WhoInset,DFUI_GuildInset,DFUI_RaidInset}) do
        assert(panel:IsVisible()==(i==j),panel:GetName())
    end
end
-- The active tab is inert. Initialize the first page through the native show event.
call(FriendsFrame,"OnShow")
tab(1)
assert(DFUI_FriendRow1.name=="Friend1")
local friendFooter
for _,f in ipairs(frames) do
    if f.parent and f.parent.parent==DFUI_FriendsInset and f.label and f.label.content==DFUI.L("发送信息") then
        friendFooter=f.parent
    end
end
assert(friendFooter and not DFUI_FriendMore)
local tell=button(friendFooter,DFUI.L("发送信息"))
do
    local add=button(friendFooter,DFUI.L("添加好友"))
    assert(add.width==214 and tell.width==add.width and add.height==27 and tell.height==27)
    assert(add.panelAnchors.BOTTOM.x==-110 and tell.panelAnchors.BOTTOM.x==110)
    assert(add.panelAnchors.BOTTOM.y==10 and tell.panelAnchors.BOTTOM.y==10)
end
-- Optional checklist runner uses the same frame stubs and native hooks as the matrix.
if arg[6]=="checklist" then
    local suite=dofile("tests/social_checklist.lua")
    suite({
        call=call,tab=tab,tick=tick,fire=fire,button=button,log=log,frames=frames,
        friendFooter=friendFooter,bg=bg,saved=saved,mage=mage,friend=friend,who=who,guild=guild,ignores=ignores,
        ignoreSlider=ignoreSlider,accept=accept,detail=detail,
        advance=function(t) now=now+t end,
        setRaid=function(n) raid=n end,
        setGuild=function(v) inGuild=v end,
        setOfficer=function(v) officer=v end,
        editMOTD=function(v) editMOTD=v end,
        setLeft=function(x) left=x end,
        told=function() return told end,
        resetTell=function() told=nil end,
        menu=function() return menu end,
        unignored=function() return unignored end,
        removed=function() return removed end,
        ignored=function() return ignored end,
        cancel=function() popup=nil end,
        sends=function() return sends end,
        query=function() return lastQuery end,
        sort=function() return sort end,
        route=function() return route end,
        resetReads=function() calls=0 end,
        reads=function() return calls end
    })
    assert(table.getn(failures)==0,table.concat(failures,", "))
    log("PASS: social checklist complete")
    return
end
local function checkLevel(fs)
    local r,g,b=DFUI.Typography.Color("rowSub")
    check(fs.red==r and fs.green==g and fs.blue==b,"roster level must use the secondary row colour")
end
checkLevel(DFUI_FriendRow1.lc)
for _,edit in ipairs({DFUI_FriendSearchBox,DFUI_WhoSearchBox,DFUI_GuildSearchBox}) do
    check(edit.rightInset and edit.rightInset>=22,"search text touches clear button")
end
for _,b in ipairs({DFUI_WhoClass,DFUI_WhoLevel,DFUI_WhoZone,DFUI_WhoHistory,DFUI_GuildClass}) do
    local a=b.arrow
    check(a and a.x>=b.label.x+b.label.width+2 and a.x+a.width<=b.width-4
        and math.abs(-a.y+a.height/2-b.height/2)<=.5,"dropdown arrow padding")
end
assert(DFUI_FriendRow1:GetFrameLevel()>DFUI_FriendsInset:GetFrameLevel())
assert(DFUI_FriendRow1.title.size==DFUI.Typography.style.rowMain.size)
local emblem=DFUI_FriendsBg.dfEmblem
assert(emblem and not parchment:IsShown() and emblem.ring.width==78 and emblem.art=="battlenet-portrait")
assert(emblem.fallback.path==parchment:GetTexture() and emblem.fallback.drawLayer=="BORDER")
assert(emblem.icon.drawLayer=="ARTWORK" and emblem.fallback.width<emblem.width)
assert(-emblem.y+emblem.ring.height/2<72 and emblem.x+emblem.ring.width/2<84)
assert(emblem.x==26 and emblem.y==-21 and emblem.x^2+emblem.y^2<(emblem.width/2)^2)
assert(DFUI_FriendsInset.scrollbar:IsVisible())
assert(DFUI_FriendSearchBox:GetParent().width==254 and DFUI_FriendSearchBox:GetParent().x==86)
assert(DFUI_FriendsBg.Tabs[1].x==5 and DFUI_FriendsBg.Tabs[2].x==10)
assert(DFUI_FriendSub1.LeftActive.height==31.5 and DFUI_FriendSub2.Left.height==27)
local function tabCenters()
    local box=DFUI_FriendSearchBox:GetParent()
    local last=0
    for _,tab in ipairs({DFUI_FriendSub1,DFUI_FriendSub3,DFUI_FriendSub2}) do
        check(tab.height-tab.y==102 and tab.label.y==(tab._dfSelState and -3 or -7),"friend tab baseline")
        check(tab.x>=last and -tab.y>=box.height-box.y,"friend tabs overlap search or each other")
        last=tab.x+tab.width+6
    end
end
tabCenters()
assert(DFUI_FriendRow1.edge:IsVisible() and selected==1 and DFUI_EditFriendNote:IsVisible())
assert(string.find(DFUI_FriendsInset.card.heading:GetText(),"Friend1",1,true))
local atlas="Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
local function checkRim(row)
    local r,p=row.iconRim,row.icon
    assert(r and string.find(r.path,"slot_neutral.tga",1,true))
    assert(r.x==p.x-1 and r.y==p.y+1 and r.width==p.width+2 and r.height==p.height+2)
    assert(r.x+r.width<row.title.x and -r.y+r.height<=row.height)
end
checkRim(DFUI_FriendRow1)
local function classArt(tex,class)
    assert(tex.path==atlas,tostring(tex.path))
    for i=1,4 do assert(tex.uv[i]==DFUI:GetEnv().DFUI_CLASS_ICON_COORDS[class][i]) end
end
classArt(DFUI_FriendRow1.icon,"MAGE")
do
    -- Recycle the same selected row across uncached, cached and live data.
    local info,calendar,lookup,unknown=GetFriendInfo,date,DFUI_Libs.libunitscan.Friend,UNKNOWN
    local notes=DFUI_CharacterDB.social.notes
    local r,card=DFUI_FriendRow1,DFUI_FriendsInset.card
    local placeholder,seen
    UNKNOWN="Unbekannt"
    date=function() return "26-12-22" end
    function GetFriendInfo(i) return friend[i],0,placeholder,"",nil,"" end
    for _,v in ipairs({"未知",UNKNOWN,"?","",false}) do
        placeholder=v or nil
        FriendsList_Update()
        assert(r.name=="Friend1" and r.icon:IsShown() and r.iconRim:IsShown())
        assert(r.icon.path=="Interface\\CharacterFrame\\TempPortrait" and r.icon.desat)
        assert(r.title.height==19 and r.job:GetText()=="" and r.lc:GetText()=="" and r.zoneText:GetText()==DFUI.L("离线"))
        assert(r.dot:IsShown() and r.star:IsShown() and r.title.x==44)
        assert(card.face:IsShown() and card.faceRim:IsShown() and card.heading.x==58 and card.note.x==58)
        assert(card.face.path==r.icon.path and card.face.desat)
        assert(card.heading:GetText()=="Friend1" and string.find(card.note:GetText(),DFUI.L("离线"),1,true))
        assert(DFUI_EditFriendNote:IsVisible() and tell.dfDisabled)
    end
    notes.Friend1="Offline note"
    FriendsList_Update()
    assert(r.title.height==19 and r.note.x==200 and r.note.width==156 and r.note:GetText()==notes.Friend1)
    placeholder=UNKNOWN
    DFUI_Libs.libunitscan.Friend=function(_,name,level,class)
        if name=="Friend1" then return mage,60,seen end
        return class,level
    end
    seen="26-12-20"
    FriendsList_Update()
    assert(r.icon:IsShown() and r.iconRim:IsShown() and r.icon.desat and r.job:GetText()==mage)
    assert(r.note.x==200 and r.note.width==156 and r.zoneText:GetText()==DFUI.L("离线").." · 12/20")
    assert(r.hint==DFUI.L("上次见到").."  26-12-20")
    classArt(r.icon,"MAGE")
    classArt(card.face,"MAGE")
    assert(card.face:IsShown() and card.face.desat and card.faceRim:IsShown() and card.heading.x==58)
    seen="26-12-22"
    FriendsList_Update()
    assert(r.zoneText:GetText()==DFUI.L("离线 · 今天"))
    notes.Friend1=nil
    GetFriendInfo,date,DFUI_Libs.libunitscan.Friend,UNKNOWN=info,calendar,lookup,unknown
    FriendsList_Update()
    assert(r.zoneText:GetText()=="Town" and not r.icon.desat and not card.face.desat)
    assert(card.faceRim.alpha==.96 and r.note:GetText()=="" and r.job.height==19)
end
-- Relative edges of the static HTML reference, calibrated at 460 x 575.
-- This checks projection math only. Actual texture edges require a client capture.
local function edges(f,x,y,w,h)
    for _,d in ipairs({f.x-x,-f.y-y,f.x+f.width-x-w,-f.y+f.height-y-h}) do
        assert(math.abs(d*pixels)<=1,f:GetName() or "edge")
    end
end
edges(DFUI_FriendGrouponline,5,6,420,22)
edges(DFUI_FriendRow1,5,30,420,36)
edges(DFUI_FriendStar1,363,6,22,24)
edges(DFUI_FriendRow1.icon,7,4,28,28)
edges(DFUI_FriendRow1.job,232,0,124,19)
edges(DFUI_FriendRow1.note,200,18,156,17)
edges(DFUI_FriendRow1.zoneText,44,18,151,17)
assert(DFUI_FriendRow1.job:GetText()==mage)
edges(DFUI_FriendsInset.card,10,479,440,51)
local function inside(row,last)
    assert(row.x==5 and row.width==420 and -row.y+row.height<=last)
end
inside(DFUI_FriendRow9,370)
do
    local exists,player,visible,portrait,unitName=UnitExists,UnitIsPlayer,UnitIsVisible,SetPortraitTexture,UnitName
    local seen=true
    function UnitExists(u) return u=="target" end
    function UnitIsPlayer(u) return u=="target" end
    function UnitIsVisible(u) return seen end
    function UnitName(u) if u=="target" then return "Friend1" end return unitName(u) end
    function SetPortraitTexture(tex,u) tex:SetTexture("portrait:"..u) end
    FriendsList_Update()
    assert(DFUI_FriendsInset.card.face.path=="portrait:target")
    seen=false
    FriendsList_Update()
    classArt(DFUI_FriendsInset.card.face,"MAGE")
    UnitExists,UnitIsPlayer,UnitIsVisible,SetPortraitTexture,UnitName=exists,player,visible,portrait,unitName
end
do
    local original=GetFriendInfo
    local r=DFUI_FriendRow1
    check(not r.dot.portraitInput and r.dot.path==DFUI:GetInfoOrCons("media").."map\\circleraid.tga",
        "presence dot must use a dedicated texture without portrait conversion")
    check(r.dot.x+r.dot.width/2==402 and -r.dot.y+r.dot.height/2==18 and r.dot.width==14 and r.dot.height==14,
        "presence dot geometry")
    check(r.dot.green>r.dot.red and not r.clockH:IsShown() and not r.clockV:IsShown(),"online dot")
    function GetFriendInfo(i)
        if i==1 then return "Friend1",60,mage,"Town",true,"<AFK>" end
        return original(i)
    end
    FriendsList_Update()
    check(r.dot.red>r.dot.green and r.dot.green>r.dot.blue and r.clockH:IsShown() and r.clockV:IsShown(),"AFK clock")
    local long=string.rep("珊",12)
    friend[1]=long
    DFUI_CharacterDB.social.notes[long]=string.rep("備註",20)
    CHAT_FLAG_DND="<Не беспокоить>"
    function GetFriendInfo(i)
        if i==1 then return long,60,"Death Knight Test Class","Town",true,CHAT_FLAG_DND end
        return original(i)
    end
    FriendsList_Update()
    tick()
    call(DFUI_FriendRow1,"OnClick","LeftButton")
    local card=DFUI_FriendsInset.card
    check(card.heading:GetStringWidth()<=card.heading.width,"friend heading overflow")
    check(card.note:GetStringWidth()<=card.note.width,"friend status overflow")
    check(not r.clockV:IsShown() and r.clockH:IsShown() and r.clockH.width==6 and r.dot.red>r.dot.green and r.dot.green<.3,
        "localized DND should be a red minus")
    friend[1],GetFriendInfo="Friend1",original
    FriendsList_Update()
    tick()
end
log("PASS: Social initialized, shared portrait clears title and all four toolbars")
local db=DFUI_CharacterDB.social
local row=DFUI_FriendRow1
local function removeFriend()
    call(DFUI_FriendRow2,"OnClick","RightButton")
    assert(menu[4] and not menu[4].disabled)
    menu[4].func()
end
call(row,"OnClick","LeftButton")
call(tell,"OnMouseDown","LeftButton")
now=now+.05
call(DFUI_FriendRow2,"OnClick","LeftButton")
call(tell,"OnClick","LeftButton")
assert(not told,"whisper went to a different selection")
now=now+.05
call(row,"OnClick","LeftButton")
assert(not told,"A-B-A was treated as a double click")
now=now+1
call(row,"OnClick","RightButton")
assert(selected==1 and row.sel:IsShown() and not menu[2].disabled)
call(row.star,"OnMouseDown","LeftButton")
call(row,"OnMouseDown","LeftButton")
friend[1],friend[3]=friend[3],friend[1]
FriendsList_Update()
tick()
call(row,"OnClick","LeftButton")
assert(DFUI_FriendRow2.sel:IsShown() and not row.sel:IsShown() and selected==3)
call(row.star,"OnClick","LeftButton")
assert(not db.stars.Friend1 and not db.stars.Friend3)
local function hoverCheck(b,hot,selected)
    local gold=b.sel or b.dfHighlight
    local g=gold and gold.gradient
    check(gold and gold.drawLayer=="BORDER" and gold.blend=="BLEND" and g and g[1]=="HORIZONTAL"
        and g[2]>g[3] and g[3]>g[4] and g[5]<=.7 and g[6]>g[7] and g[7]>g[8] and g[9]<=.5,
        "selected gradient must stay below text and icons: "..b:GetName())
    check(hot and hot.drawLayer=="BORDER" and hot.blend=="BLEND" and hot.solid
        and hot.solid[1]<.3 and hot.solid[2]<.5 and hot.solid[3]<.6 and hot.solid[4]<=.7,
        "hover must be a muted underlay: "..b:GetName())
    if not hot or not b:GetScript("OnEnter") then return end
    call(b,"OnEnter")
    check(hot:IsShown()==not selected,"hover/selection collision: "..b:GetName())
    call(b,"OnLeave")
    check(not hot:IsShown(),"stale hover: "..b:GetName())
end
hoverCheck(row,row.hover,false)
local function controlCheck(b)
    local t=b.dfFeedback
    assert(t and not t:IsShown() and t.blend=="BLEND" and t.drawLayer=="BORDER")
    call(b,"OnEnter")
    assert(t:IsShown() and t.solid[4]<.2)
    call(b,"OnMouseDown","LeftButton")
    assert(t.solid[4]>.2 and t.solid[4]<.4)
    call(b,"OnMouseUp","LeftButton")
    assert(t.solid[4]<.2)
    call(b,"OnLeave")
    assert(not t:IsShown())
    call(b,"OnEnter")
    call(b,"OnMouseDown","LeftButton")
    call(b,"OnHide")
    assert(not t:IsShown() and t.solid[4]<.2)
end
local function scrollCheck(panel,first)
    local bar=panel.scrollbar
    local track,thumb=bar.track,bar.thumb
    local name=first.name
    assert(bar:IsVisible() and bar.lastOffset==0 and bar.lastMaxOffset>0)
    assert(first.x+first.width+1<=440+bar.x-bar.width,"scrollbar intersects row")
    local arrows={}
    for _,b in ipairs(frames) do
        if b.parent==bar and b.kind=="Button" then arrows[b.anchorPoint]=b end
    end
    call(arrows.BOTTOM,"OnClick","LeftButton")
    assert(bar.lastOffset==1)
    call(arrows.TOP,"OnClick","LeftButton")
    assert(bar.lastOffset==0)
    local prev,y=GetCursorPosition,800
    function GetCursorPosition() return 0,y end
    track.top=300
    track:SetScale(pixels)
    call(first,"OnEnter")
    call(bar,"OnMouseWheel",-3)
    assert(bar.lastOffset==3 and first.name~=name)
    assert(first.hover:IsShown() and not first.sel:IsShown())
    call(first,"OnLeave")
    call(panel,"OnMouseWheel",3)
    assert(bar.lastOffset==0 and first.name==name)
    call(thumb,"OnMouseDown","RightButton")
    assert(not thumb.dragging)
    call(thumb,"OnMouseDown","LeftButton")
    assert(thumb.dragging)
    y=y-(track.top-thumb.height)*pixels*.5
    call(thumb,"OnUpdate")
    assert(math.abs(bar.lastOffset-bar.lastMaxOffset*.5)<=.51)
    y=-1000
    call(thumb,"OnUpdate")
    assert(bar.lastOffset==bar.lastMaxOffset)
    call(bar,"OnMouseWheel",-2)
    assert(bar.lastOffset==bar.lastMaxOffset)
    y=1500
    call(thumb,"OnUpdate")
    assert(bar.lastOffset==0 and first.name==name)
    call(thumb,"OnMouseUp","LeftButton")
    assert(not thumb.dragging and not thumb:GetScript("OnUpdate"))
    GetCursorPosition=prev
end
controlCheck(DFUI_FriendGrouponline)
controlCheck(DFUI_EditFriendNote)
scrollCheck(DFUI_FriendsInset,row)
hoverCheck(DFUI_FriendRow2,DFUI_FriendRow2.hover,true)
assert(DFUI_FriendRow2.sel:IsShown() and DFUI_FriendRow2.edge:IsShown())
call(row,"OnEnter")
assert(row.hover:IsShown() and DFUI_FriendRow2.sel:IsShown() and not DFUI_FriendRow2.hover:IsShown())
call(row,"OnLeave")
do
    local oldTip,show=GameTooltip,DFUI.tools.ShowPanelTip
    local current
    GameTooltip={IsOwned=function() return false end}
    DFUI.tools.ShowPanelTip=function(_,_,_,body) current=body end
    call(row.star,"OnEnter")
    assert(row.hover:IsShown())
    assert(current==row.name)
    call(row.star,"OnMouseWheel",-2)
    check(current==row.name,"star tooltip kept the previous name on scroll")
    call(row.star,"OnMouseWheel",2)
    call(row.star,"OnLeave")
    GameTooltip,DFUI.tools.ShowPanelTip=oldTip,show
end
removeFriend()
assert(not removed and popup.name=="Friend1")
popup=nil -- cancel
assert(not removed)
removeFriend()
call(row,"OnMouseWheel",-2)
accept("Friend1","remove")
assert(removed=="Friend1")
call(row,"OnMouseWheel",2)
local function search(edit,value)
    edit:SetText(value)
    call(edit,"OnTextChanged")
end
assert(DFUI_FriendsBg.width==460 and DFUI_FriendsBg.height==575)
assert(row.y==-30 and DFUI_FriendRow9:IsVisible() and not DFUI_FriendRow10:IsVisible())
call(DFUI_EditFriendNote,"OnClick")
assert(not DFUI_FriendNoteInput,"a hidden note button retained its previous press")
call(DFUI_EditFriendNote,"OnMouseDown","LeftButton")
call(DFUI_EditFriendNote,"OnMouseUp","LeftButton")
call(DFUI_EditFriendNote,"OnClick")
now=now+.2
call(row,"OnClick","LeftButton")
assert(not told and selected==1)
DFUI_FriendNoteInput:SetText("  Frost spec  ")
assert(DFUI_FriendNoteEditor:GetFrameStrata()=="DIALOG")
call(DFUI_FriendNoteInput,"OnEnterPressed")
assert(db.notes.Friend1=="Frost spec" and not db.notes.Friend3)
db.notes.Friend1="A\r\nB\tC"
search(DFUI_FriendSearchBox,"Friend1")
now=now+1
call(row,"OnClick","LeftButton")
assert(row.note:GetText()=="A B C" and string.find(DFUI_FriendsInset.card.note:GetText(),"A B C",1,true))
assert(db.notes.Friend1=="A\r\nB\tC")
db.notes.Friend1="Frost spec"
search(DFUI_FriendSearchBox,"FROST")
assert(row.name=="Friend1" and not DFUI_FriendRow2:IsVisible() and not DFUI_FriendsInset.scrollbar:IsVisible())
call(DFUI_FriendStar1,"OnClick")
search(DFUI_FriendSearchBox,"")
assert(db.stars.Friend1 and row.name=="Friend1" and DFUI_FriendGroupstar:IsVisible())
call(DFUI_FriendGroupstar,"OnClick")
assert(db.folded.star and row.name=="Friend3")
call(DFUI_FriendGroupstar,"OnClick")
call(DFUI_FriendStar1,"OnClick")
assert(not db.stars.Friend1)
call(DFUI_FriendGrouponline,"OnClick")
assert(row.name=="Friend2" and row.iconRim.alpha==.55)
check(row.dot:IsShown() and row.dot.red==row.dot.green and row.dot.green==row.dot.blue
    and not row.clockH:IsShown() and not row.clockV:IsShown(),"offline dot after recycling")
now=now+.2
call(row,"OnClick","LeftButton")
call(row,"OnClick","RightButton")
assert(tell.dfDisabled and menu[1].disabled and menu[2].disabled and not menu[4].disabled and not told)
call(DFUI_FriendGrouponline,"OnClick")
call(row,"OnMouseWheel",-2)
assert(row.name=="Friend1" and row.iconRim.alpha==.96)
menu[4].func()
assert(removed=="Friend1")
accept("Friend2","remove")
assert(removed=="Friend2")
table.remove(friend,2)
FriendsList_Update()
tick()
assert(tell.dfDisabled and not DFUI_FriendsInset.card:IsVisible())
call(DFUI_FriendSub2,"OnClick")
tick()
assert(row.name=="PartyMate" and row.item.recent and not row.star:IsVisible())
tabCenters()
assert(not row.dot:IsShown() and not row.clockH:IsShown() and not row.clockV:IsShown())
assert(not DFUI_EditFriendNote:IsVisible() and table.getn(db.recent)==1)
do
    local older=db.recent
    db.recent={{name="Past",recent=true},{name="Past",recent=true},false,{},42}
    fire("PARTY_MEMBERS_CHANGED")
    tick()
    tick()
    assert(table.getn(db.recent)==2 and db.recent[2].name=="Past")
    db.recent=older
    fire("PARTY_MEMBERS_CHANGED")
    tick()
    tick()
end
call(row,"OnClick","RightButton")
menu[4].func()
assert(not ignored)
accept("PartyMate","ignore")
assert(ignored=="PartyMate")
call(DFUI_FriendSub3,"OnClick")
tick()
assert(not row:IsVisible() and FriendsFrameIgnoreButton20:IsVisible())
assert(DFUI_FriendsInset.top==428)
assert(math.abs(FriendsFrameIgnoreButton20.y-FriendsFrameIgnoreButton20.height+420)<.01)
do
    local a,b=FriendsFrameIgnoreButton1,FriendsFrameIgnoreButton2
    for i=3,22 do ignores[i]="Ignore"..i end
    SetSelectedIgnore(2)
    ignoreSlider:SetValue(0)
    tick()
    assert(ignoreGlow.alpha==0 and a.width<=419 and b.dfEdge:IsShown())
    do
        call(a,"OnMouseDown","LeftButton")
        ignoreSlider:SetValue(32)
        tick()
        call(a,"OnClick","LeftButton")
        assert(FriendsFrame.selectedIgnore==2,"press on a recycled ignore row changed selection")
        SetSelectedIgnore(2)
        ignoreSlider:SetValue(0)
        tick()
    end
    call(a,"OnEnter")
    assert(a.dfHover:IsShown() and b.dfHighlight:IsShown())
    call(a,"OnMouseWheel",-1)
    tick()
    assert(ignoreSlider:GetValue()==16 and a.dfHighlight:IsShown() and not a.dfHover:IsShown() and not b.dfEdge:IsShown())
    call(a,"OnMouseWheel",1)
    tick()
    assert(a.dfHover:IsShown() and b.dfEdge:IsShown())
    call(a,"OnLeave")
    for i=22,3,-1 do ignores[i]=nil end
    db.notes.Troll="Old private note"
end
search(DFUI_FriendSearchBox,"troll")
assert(row.name=="Troll" and FriendsFrameStopIgnoreButton.disabled)
assert(not row.extra,"private friend note leaked into filtered ignores")
db.notes.Troll=nil
assert(not row.dot:IsShown() and not row.clockH:IsShown() and not row.clockV:IsShown())
call(row,"OnClick","LeftButton")
assert(FriendsFrame.selectedIgnore==2 and not FriendsFrameStopIgnoreButton.disabled)
ignores[2]="Other"
call(FriendsFrameStopIgnoreButton,"OnClick")
assert(not unignored)
ignores[2]="Troll"
call(FriendsFrameStopIgnoreButton,"OnClick")
assert(not unignored)
ignores[2]="Other"
accept("Troll","allow")
assert(not unignored)
ignores[2]="Troll"
call(FriendsFrameStopIgnoreButton,"OnClick")
accept("Troll","allow")
assert(unignored=="Troll")
call(DFUI_FriendSub1,"OnClick")
tick()
assert(row:IsVisible())
search(DFUI_FriendSearchBox,"zzzzzzzz")
assert(DFUI_FriendsInset.emptyReset:IsVisible())
do
    local card=DFUI_FriendsInset.card
    check(not card.face:IsShown() and card.faceRim and not card.faceRim:IsShown(),"empty portrait frame")
    check(card.heading.x==10 and card.heading.width==420 and card.heading.y==-15.5,"empty card label")
end
call(DFUI_FriendsInset.emptyReset,"OnClick")
assert(DFUI_FriendSearchBox:GetText()=="")
call(DFUI_FriendSearchBox,"OnTextChanged")
assert(row:IsVisible() and not DFUI_FriendsInset.emptyReset:IsShown())
call(row,"OnClick","LeftButton")
do
    local card=DFUI_FriendsInset.card
    check(card.face:IsVisible() and card.faceRim and card.faceRim:IsVisible(),"portrait did not restore")
    check(card.heading.x==58 and card.heading.width==294,"portrait text did not restore")
end
search(DFUI_FriendSearchBox,"FROST")
call(DFUI_FriendSearchBox,"OnEscapePressed")
assert(DFUI_FriendSearchBox:GetText()=="")
call(DFUI_FriendSearchBox,"OnTextChanged")
log("PASS: notes, stars, folding, recent party, filtered ignores, identity across reorder and double clicks, offline actions, menu snapshot, removal and ignore row 20")
SendWho("outside")
assert(route==0 and sends==1)
tab(2)
do
    -- Exercise both global skin passes and a page switch. A muted parent alone
    -- doesn't prevent the extra backdrop from being drawn by the client.
    local control=CreateFrame("Frame","ClassTrainerFrameFilterDropDown")
    for _,key in ipairs({"PLAYER_ENTERING_WORLD","ADDON_LOADED"}) do
        -- The initial skin pass unsubscribes during OnEvent. Its deferred
        -- OnUpdate remains active independently of that subscription.
        local driver=assert(skinDrivers[key],key)
        fire(key,"Blizzard_RaidUI")
        assert((rawget(driver,key)==true)==(key=="ADDON_LOADED"))
        assert(driver:GetScript("OnUpdate"))
        call(driver,"OnUpdate",.1)
        assert(driver:GetScript("OnUpdate"))
        call(driver,"OnUpdate",.5)
        assert(not driver:GetScript("OnUpdate"))
        check(not WhoFrameDropDown._dfBg or not WhoFrameDropDown._dfBg:IsShown(),"ghost Who backdrop on "..key)
        assert(control._dfBg and control._dfBg:IsShown())
        assert(WhoFrameDropDown.alpha==0 and WhoFrameDropDown.mouse==false and WhoFrameDropDownButton.mouse==false)
    end
    tab(1)
    tab(2)
    check(not WhoFrameDropDown._dfBg or not WhoFrameDropDown._dfBg:IsShown(),"Who backdrop on reopen")
end
hoverCheck(DFUI_WhoRow1,DFUI_WhoRow1.hover,false)
controlCheck(DFUI_WhoHeaderzone)
controlCheck(DFUI_WhoClass)
scrollCheck(DFUI_WhoInset,DFUI_WhoRow1)
local refresh=button(DFUI_WhoInset,DFUI.L("刷新"))
local add=button(DFUI_WhoInset,DFUI.L("添加好友"))
do
    local info,prior=GetWhoInfo,who
    local z,real,tip,show=DFUI_WhoZone,GetRealZoneText,GameTooltip,DFUI.tools.ShowPanelTip
    GetRealZoneText=function() return "New town" end
    call(z,"OnClick")
    local last=menu[table.getn(menu)].value
    UIDROPDOWNMENU_MENU_VALUE=last
    menu={}
    FriendsDropDown.initialize(2)
    assert(menu[table.getn(menu)].text=="New town")
    local owner
    GameTooltip={IsOwned=function(_,b) return owner==b end,Hide=function() owner=nil end}
    DFUI.tools.ShowPanelTip=function(b) owner=b end
    z:Select(string.rep("长",22),true)
    call(z,"OnEnter")
    assert(owner==z)
    z:Select("全部地区",true)
    local shown=DFUI.L("全部地区")
    assert(z.value=="全部地区" and z.label:GetText()==DFUI.TruncateToWidth(shown,z.label.width,z.label))
    assert((owner==z)==(z.label:GetText()~=shown))
    z:Select("Town",true)
    assert(not owner)
    call(z,"OnLeave")
    GameTooltip,DFUI.tools.ShowPanelTip,GetRealZoneText=tip,show,real
    who={"Special"}
    function GetWhoInfo(i) return who[i],"",60,"Human",mage,"Town" end
    fire("WHO_LIST_UPDATE")
    tick()
    call(DFUI_WhoHeaderzone,"OnClick","RightButton")
    menu[3].func()
    assert(DFUI_WhoRow1.zoneText:GetText()==DFUI.L("无公会"))
    menu={}
    call(DFUI_WhoHeaderzone,"OnClick","RightButton")
    menu[1].func()
    GetWhoInfo,who=info,prior
    fire("WHO_LIST_UPDATE")
    tick()
end
do
    local hint=DFUI_WhoInset.hint
    check(hint and hint:GetText()==DFUI.L("悬停查看资料 · 双击密语"),"Who results hint")
    local previous=SortWho
    function SortWho(k) who[1],who[2]=who[2],who[1] end
    call(DFUI_WhoRow1,"OnClick","LeftButton")
    call(DFUI_WhoHeadername,"OnClick","LeftButton")
    check(WhoFrame.selectedWho==2 and DFUI_WhoRow2.sel:IsShown() and not add.dfDisabled,"Who selection lost after sort")
    call(DFUI_WhoHeadername,"OnClick","LeftButton")
    SortWho=previous
end
call(DFUI_WhoRow1,"OnMouseWheel",-6)
assert(DFUI_WhoRow1.name=="Who7" and DFUI_WhoRow1.hint==DFUI.L("双击密语"))
assert(DFUI_WhoHeadername.x+DFUI_WhoHeadername.width+24<=DFUI_WhoHeaderlevel.x)
call(DFUI_WhoRow1,"OnClick","RightButton")
call(DFUI_WhoRow1,"OnMouseWheel",-1)
menu[1].func()
assert(told=="Who7" and not add.dfDisabled)
assert(DFUI_WhoRow14:IsVisible() and not DFUI_WhoRow15)
inside(DFUI_WhoRow14,395)
for i=1,14 do edges(_G["DFUI_WhoRow"..i],5,30+(i-1)*360/14,420,360/14) end
call(DFUI_WhoRow1,"OnMouseWheel",-100)
assert(DFUI_WhoRow14.name=="Who40" and DFUI_WhoRow14.whoIdx==40)
call(DFUI_WhoRow1,"OnMouseWheel",19)
assert(DFUI_WhoRow1.name=="Who8")
edges(DFUI_WhoSearchBox:GetParent(),10,495,270,30)
edges(DFUI_WhoHistory,285,496.5,70,27)
edges(button(DFUI_WhoInset,DFUI.L("查找")),360,496.5,90,27)
-- The reference distributes the spare unit across all three filters.
edges(DFUI_WhoClass,84,33,99.67,27)
edges(DFUI_WhoLevel,188.67,33,99.66,27)
edges(DFUI_WhoZone,293.33,33,99.67,27)
do
    local prev=DFUI_WhoClass
    for _,b in ipairs({DFUI_WhoLevel,DFUI_WhoZone,DFUI_WhoReset}) do
        assert(math.abs(b.x-prev.x-prev.width-5)<.01,"Who filter gap")
        prev=b
    end
end
assert(DFUI_WhoRow1.guild.x+5==DFUI_WhoHeaderguild.x and DFUI_WhoRow1.zoneText.x+5==DFUI_WhoHeaderzone.x)
classArt(DFUI_WhoRow1.icon,"MAGE")
local mageColor=DFUI:GetClassColor("MAGE")
for _,text in ipairs({DFUI_WhoRow1.title,DFUI_WhoRow1.class}) do
    assert(text.red==mageColor.r and text.green==mageColor.g and text.blue==mageColor.b,"Who class colour")
end
checkLevel(DFUI_WhoRow1.lvl)
checkRim(DFUI_WhoRow1)
check(DFUI_WhoRow1.zoneText.width+DFUI_WhoRow1.zoneText.x<DFUI_WhoRow1.guild.x,"Who fields touching")
call(DFUI_WhoClass,"OnClick")
menu[3].func()
DFUI_WhoLevel:Select("60 级")
call(DFUI_WhoZone,"OnClick")
assert(table.getn(menu)==6 and menu[6].hasArrow)
UIDROPDOWNMENU_MENU_VALUE=menu[6].value
menu={}
FriendsDropDown.initialize(2)
menu[1].func()
assert(DFUI_WhoZone.value=="Zone65")
DFUI_WhoZone:Select("Town")
DFUI_WhoSearchBox:SetText("  Test ")
call(DFUI_WhoSearchBox,"OnEnterPressed")
local localized=mage
assert(lastQuery=='Test c-"'..localized..'" 60-60 z-"Town"',lastQuery)
assert(db.queries[1]==lastQuery and button(DFUI_WhoInset,DFUI.L("查找")).dfDisabled)
call(DFUI_WhoReset,"OnClick")
assert(DFUI_WhoClass.value=="全部职业" and DFUI_WhoSearchBox:GetText()=="")
call(DFUI_WhoHistory,"OnClick")
menu[1].func()
assert(DFUI_WhoSearchBox:GetText()==lastQuery)
call(DFUI_WhoHeaderzone,"OnClick","RightButton")
menu[3].func()
assert(sends==2 and route==1 and add.dfDisabled)
check(DFUI_WhoInset.hint and DFUI_WhoInset.hint:GetText()~="悬停查看资料 · 双击密语","old hint during request")
call(DFUI_WhoRow1,"OnClick","LeftButton")
check(not DFUI_WhoRow1:IsShown() and add.dfDisabled and not WhoFrame.selectedWho,"stale Who result selectable")
fire("WHO_LIST_UPDATE")
tick()
assert(DFUI_WhoRow1.name=="Who1" and DFUI_WhoRow1:IsShown() and add.dfDisabled)
check(DFUI_WhoInset.hint and DFUI_WhoInset.hint:GetText()==DFUI.L("悬停查看资料 · 双击密语"),"missing results hint after request")
assert(sort=="guild" and DFUI_WhoRow1.zoneText:GetText()=="Guild" and DFUI_WhoHeaderguild.label:GetText()==DFUI.L("地区"))
assert(refresh.dfDisabled and refresh.label.content==DFUI.L("刷新").." 5"..DFUI.L("秒"))
now=now+3
tick()
call(DFUI_WhoSearchBox,"OnEnterPressed")
assert(sends==2 and refresh.label.content==DFUI.L("刷新").." 2"..DFUI.L("秒"))
now=now+2
tick()
assert(not refresh.dfDisabled and refresh.label.content==DFUI.L("刷新"))
call(refresh,"OnClick")
assert(sends==3 and calls==0)
call(DFUI_WhoRow1,"OnClick","LeftButton")
who={"New"}
fire("WHO_LIST_UPDATE")
tick()
assert(add.dfDisabled and DFUI_WhoRow1.name=="New" and not DFUI_WhoRow2:IsShown())
assert(not DFUI_WhoInset.scrollbar:IsShown())
who={}
fire("WHO_LIST_UPDATE")
tick()
assert(DFUI_WhoInset.empty:IsVisible() and not DFUI_WhoRow1:IsShown())
check(DFUI_WhoInset.hint and DFUI_WhoInset.hint:GetText()=="","no results must not offer whisper")
assert(string.find(DFUI_WhoInset.empty:GetText(),DFUI.L("没有符合条件的玩家，试试其他条件"),1,true))
assert(DFUI_WhoInset.emptyReset:IsVisible() and DFUI_WhoHistory.y==-496.5)
call(DFUI_WhoInset.emptyReset,"OnClick")
assert(sends==3 and not DFUI_WhoInset.emptyReset:IsShown() and DFUI_WhoSearchBox:GetText()=="")
log("PASS: Who cooldown, reset, selection and external query routing")
tab(3)
assert(DFUI_GuildRow1.name=="Guild1" and calls>=500 and calls<530)
assert(not GuildFrameLFGButton:GetChecked() and DFUI_GuildRow2.name=="Guild3")
assert(DFUI_GuildSearchBox:GetParent().width==265 and DFUI_GuildClass.x==281)
local function aligned(row,w1,w2,w3)
    assert(row.lvl.width==w1 and row.class.width==w2 and row.zoneText.width==w3)
    assert(row.x+row.lvl.x==GuildFrameColumnHeader3.x and row.x+row.class.x==GuildFrameColumnHeader4.x)
    assert(row.x+row.zoneText.x==GuildFrameColumnHeader2.x)
    assert(row.title.x+row.title.width<=row.lvl.x and row.lvl.x+w1<=row.class.x and row.class.x+w2<=row.zoneText.x)
    assert(row.zoneText.x+w3<=row.width)
end
edges(DFUI_GuildMOTD:GetParent(),84,33,366,58)
edges(DFUI_GuildMOTD,58,0,308,58)
aligned(DFUI_GuildRow1,42,75,145)
inside(DFUI_GuildRow13,360)
assert(math.abs(DFUI_GuildRow13.height-DFUI_GuildRow13.y-355)<.01)
for i=1,13 do edges(_G["DFUI_GuildRow"..i],5,30+(i-1)*25,420,25) end
classArt(DFUI_GuildRow1.icon,"MAGE")
hoverCheck(DFUI_GuildRow1,DFUI_GuildRow1.hover,false)
controlCheck(GuildFrameColumnHeader1)
do
    local toggle,info=DFUI_GuildMode,button(DFUI_GuildInset,"公会信息")
    edges(toggle,357,503,88,27)
    assert(not toggle.arrow and toggle.SetLabel and toggle.SetEnabledDF)
    assert(toggle.label:GetText()==DFUI.L("玩家状态") and toggle.label:GetStringWidth()<=toggle.width-16)
    for _,event in ipairs({"OnEnter","OnMouseDown","OnMouseUp","OnLeave"}) do
        call(toggle,event,"LeftButton")
        call(info,event,"LeftButton")
        assert(toggle.label.red==info.label.red and toggle.label.green==info.label.green and toggle.label.blue==info.label.blue)
    end
end
check(GuildFrameLFGButton.areaGlow.drawLayer=="BORDER" and GuildFrameLFGButton.areaGlow.blend=="BLEND","offline checkbox covers its label")
if GuildFrameLFGButton.dfFeedback then controlCheck(GuildFrameLFGButton) end
do
    local oldTip,show,get=GameTooltip,DFUI.tools.ShowPanelTip,GetGuildRosterMOTD
    local msg,current="First"
    GameTooltip={IsOwned=function() return false end}
    DFUI.tools.ShowPanelTip=function(_,_,_,body) current=body end
    function GetGuildRosterMOTD() return msg end
    call(DFUI_GuildMOTD,"OnEnter")
    assert(current==msg)
    msg="Second"
    fire("GUILD_MOTD")
    check(current==msg,"stale MOTD tooltip")
    call(DFUI_GuildMOTD,"OnLeave")
    GameTooltip,DFUI.tools.ShowPanelTip,GetGuildRosterMOTD=oldTip,show,get
end
scrollCheck(DFUI_GuildInset,DFUI_GuildRow1)
checkLevel(DFUI_GuildRow1.lvl)
checkRim(DFUI_GuildRow1)
GuildFrameLFGButton:SetChecked(1)
call(GuildFrameLFGButton,"OnClick")
assert(db.guildOffline==1 and GuildFrameLFGButton:GetChecked()==1 and DFUI_GuildRow2.name=="Guild2")
assert(button(DFUI_GuildInset,"公会控制").dfDisabled and button(DFUI_GuildInset,"添加成员").dfDisabled)
call(DFUI_GuildMOTD,"OnClick")
assert(not GuildMOTDEditButton.clicked)
editMOTD=true
call(DFUI_GuildMOTD,"OnClick")
assert(GuildMOTDEditButton.clicked==1)
GuildFrameAddMemberButton:Enable()
GuildStatus_Update()
tick()
call(button(DFUI_GuildInset,"添加成员"),"OnClick")
assert(GuildFrameAddMemberButton.clicked==1 and button(DFUI_GuildInset,"公会控制").dfDisabled)
calls=0
call(DFUI_GuildRow1,"OnMouseWheel",-2)
assert(DFUI_GuildRow1.name=="Guild3" and calls==13)
call(DFUI_GuildRow1,"OnClick","RightButton")
assert(member==0 and not detail:IsVisible() and not DFUI_GuildRow1.sel:IsShown())
call(DFUI_GuildRow1,"OnMouseWheel",1)
menu[1].func()
assert(told=="Guild3")
-- 公会页右键：自己只有「离开公会」，会长对他人多「转让会长」，都交给原生确认框。
do
    local name,show,guild,leader,target=UnitName,StaticPopup_Show,GetGuildInfo,IsGuildLeader,TargetByName
    local asked,targeted,me,lead
    local dialog={}
    function UnitName(u) if u=="player" and me then return me end return name(u) end
    function StaticPopup_Show(id,text) asked={id,text} return dialog end
    function GetGuildInfo() return "Test Guild" end
    function IsGuildLeader() return lead end
    function TargetByName(n,exact) targeted={n,exact} end
    local row=DFUI_GuildRow1
    local function open()
        call(row,"OnClick","RightButton")
        local list={}
        for _,item in ipairs(menu) do list[item.text]=item end
        return list,table.getn(menu)
    end
    local leave,promote,select="Leave Guild","Promote to Guildmaster","Target"
    GUILD_LEAVE,GUILD_PROMOTE,TARGET=leave,promote,select
    call(row,"OnMouseWheel",-1)
    local list,n=open()
    check(n==6 and not list[leave] and not list[promote] and list[select],"guild menu for a member")
    if list[select] then
        list[select].func()
        check(targeted and targeted[1]==row.name and targeted[2]==1,"guild menu target")
    end
    lead=1
    list,n=open()
    check(n==7 and list[promote] and not list[leave],"guild menu for the leader")
    if list[promote] then
        list[promote].func()
        check(asked and asked[1]=="CONFIRM_GUILD_PROMOTE" and asked[2]==row.name and dialog.data==row.name,"promotion confirmation")
    end
    me=row.name
    list,n=open()
    check(n==2 and list[leave] and not list[promote],"guild menu on yourself")
    if list[leave] then
        list[leave].func()
        check(asked and asked[1]=="CONFIRM_GUILD_LEAVE" and asked[2]=="Test Guild","leave confirmation")
    end
    call(row,"OnMouseWheel",1)
    GUILD_LEAVE,GUILD_PROMOTE,TARGET=nil,nil,nil
    UnitName,StaticPopup_Show,GetGuildInfo,IsGuildLeader,TargetByName=name,show,guild,leader,target
end
do
    local prior=menu
    call(DFUI_GuildMode,"OnClick","LeftButton")
    assert(menu==prior and GuildFrameGuildListToggleButton.clicked==1)
end
assert(GuildStatusFrame:IsShown() and DFUI_GuildMode.label:GetText()==DFUI.L("公会状态"))
aligned(DFUI_GuildRow1,63,133,72)
assert(GuildFrameColumnHeader1.x+GuildFrameColumnHeader1.width<GuildFrameColumnHeader3.x)
GuildStatus_Update()
fire("GUILD_ROSTER_UPDATE")
fire("GUILD_ROSTER_UPDATE")
assert(GuildFrameColumnHeader2.width==72 and GuildFrameColumnHeader2.sortType=="online")
assert(GuildFrameColumnHeader3.sortType=="rank" and GuildFrameColumnHeader4.sortType=="note")
calls=0
tick()
assert(calls==513)
do
    local prev,n=GetGuildRosterLastOnline,0
    GetGuildRosterLastOnline=function() n=n+1;return 0,0,2,0 end
    GuildStatus_Update()
    tick()
    assert(n==1 and DFUI_GuildRow2.zoneText:GetText()==string.format(DFUI.L("%d 天前"),2))
    GetGuildRosterLastOnline=prev
end
call(DFUI_GuildMode,"OnClick","LeftButton")
assert(GuildFrameGuildListToggleButton.clicked==2 and not GuildStatusFrame:IsShown())
assert(DFUI_GuildMode.label:GetText()==DFUI.L("玩家状态"))
aligned(DFUI_GuildRow1,42,75,145)
tick()
assert(GuildFrameColumnHeader2.sortType=="zone" and GuildFrameColumnHeader3.sortType=="level")
do
    local filter=DFUI_GuildClass
    local popup=filter.popup
    local function open()
        call(filter,"OnClick","LeftButton")
        assert(popup:IsVisible() and DFUIChoiceDismiss:IsVisible())
        assert(popup:GetFrameStrata()=="FULLSCREEN_DIALOG" and popup.mouse and popup.wheel)
    end
    local function closed()
        assert(not popup:IsShown() and not DFUIChoiceDismiss:IsShown() and not DFUI.tools.DropDownOpen())
    end
    local function entry(value)
        for _,f in ipairs(frames) do
            if f.parent==popup and f.itemText==value then
                assert(f:IsVisible() and f.wheel and f.height>=22)
                assert(f.text:GetStringWidth()<=f.width and f.text.size<=f.height)
                return f
            end
        end
        error("Missing guild class "..value)
    end
    function filter:GetTop() return 638 end
    function filter:GetBottom() return 611 end
    local first,prior,selection=DFUI_GuildRow1.name,menu,member
    open()
    assert(popup.anchorPoint=="TOP" and popup.anchorTarget==filter)
    call(filter,"OnClick","LeftButton")
    closed()
    open()
    call(DFUIChoiceDismiss,"OnMouseDown","LeftButton")
    closed()
    open()
    call(entry("法师"),"OnMouseWheel",-1)
    assert(DFUI_GuildRow1.name==first and member==selection and prior==menu)
    fire("GUILD_ROSTER_UPDATE")
    tick()
    assert(popup:IsVisible())
    call(entry("法师"),"OnClick","LeftButton")
    closed()
    assert(filter.value=="法师" and DFUI_GuildRow1:IsVisible() and menu==prior)
    open()
    assert(entry("法师").dfSelected)
    call(entry("全部职业"),"OnClick","LeftButton")
    closed()
    assert(filter.value=="全部职业" and db.guildOffline==1)
    -- Drive the real buttons for all nine classes, not just :Select on the trigger.
    local original=GetGuildRosterInfo
    local names={"战士","法师","牧师","盗贼","猎人","圣骑士","德鲁伊","术士","萨满祭司"}
    function GetGuildRosterInfo(i)
        return guild[i],"Rank",1,60,names[math.mod(i-1,9)+1],"Town","Note","",i~=2
    end
    for i,name in ipairs(names) do
        open()
        call(entry(name),"OnClick","LeftButton")
        closed()
        assert(filter.value==name and filter.selectedValue==name)
        assert(DFUI_GuildRow1.name==guild[i] and DFUI_GuildRow2.name==guild[i+9])
    end
    search(DFUI_GuildSearchBox,"Guild2")
    open()
    call(entry("法师"),"OnClick","LeftButton")
    assert(DFUI_GuildRow1.name=="Guild2" and DFUI_GuildSearchBox:GetText()=="Guild2")
    GuildFrameLFGButton:SetChecked(false)
    call(GuildFrameLFGButton,"OnClick")
    assert(DFUI_GuildRow1.name=="Guild20" and filter.value=="法师")
    GuildFrameLFGButton:SetChecked(1)
    call(GuildFrameLFGButton,"OnClick")
    assert(DFUI_GuildRow1.name=="Guild2")
    GetGuildRosterInfo=original
    search(DFUI_GuildSearchBox,"")
    function filter:GetTop() return 120 end
    function filter:GetBottom() return 93 end
    open()
    assert(popup.anchorPoint=="BOTTOM")
    tab(1)
    closed()
    tab(3)
    tick()
    open()
    call(entry("牧师"),"OnClick","LeftButton")
    closed()
    assert(filter.value=="牧师")
    log("PASS: guild class popup toggles, consumes wheel, survives roster update, selects, resets and closes on tab switch")
end
assert(not DFUI_GuildRow1:IsShown())
assert(DFUI_GuildInset.emptyReset:IsVisible())
call(DFUI_GuildInset.emptyReset,"OnClick")
assert(DFUI_GuildClass.value=="全部职业" and DFUI_GuildClass.selectedValue=="全部职业")
assert(DFUI_GuildRow1:IsVisible() and db.guildOffline==1)
assert(not DFUI_GuildInset.emptyReset:IsShown())
DFUI_GuildClass:Select("法师")
search(DFUI_GuildSearchBox,"RANK")
assert(DFUI_GuildRow13:IsVisible() and not DFUI_GuildRow14)
search(DFUI_GuildSearchBox,"note")
assert(DFUI_GuildRow1.name=="Guild1")
DFUI_GuildSearchBox:SetText("guild2")
call(DFUI_GuildSearchBox,"OnTextChanged")
assert(DFUI_GuildRow1.name=="Guild2")
GuildFrameLFGButton:SetChecked(false)
call(GuildFrameLFGButton,"OnClick")
assert(DFUI_GuildRow1.name=="Guild20")
GuildInfoFrame:Show()
do
    local old,show=GameTooltip,DFUI.tools.ShowPanelTip
    local owner,anchor
    GameTooltip={IsOwned=function(_,b) return owner==b end,Hide=function() owner=nil end}
    DFUI.tools.ShowPanelTip=function(b,a) owner,anchor=b,a end
    call(DFUI_GuildRow1,"OnEnter")
    assert(owner==DFUI_GuildRow1)
    call(DFUI_GuildRow1,"OnClick","LeftButton")
    assert(not owner and not DFUI_GuildRow1.hover:IsShown())
    call(DFUI_GuildRow1,"OnLeave")
    call(DFUI_GuildRow2,"OnEnter")
    assert(owner==DFUI_GuildRow2 and anchor=="ANCHOR_LEFT")
    call(DFUI_GuildRow2,"OnLeave")
    GameTooltip,DFUI.tools.ShowPanelTip=old,show
end
check(not GuildInfoFrame:IsShown(),"guild info overlaps detail")
GuildInfoFrame:Hide()
assert(member==20)
local side=assert(DFUI_GuildMemberPanel)
assert(side:IsVisible() and detail.width==252 and detail.height==281 and detail.x==6)
check(GuildFramePromoteButton.x+GuildFramePromoteButton.width+2<=GuildFrameDemoteButton.x,
    "overlapping promotion and demotion hit boxes")
GuildFramePromoteButton:Hide()
GuildFrameDemoteButton:Hide()
GuildStatus_Update()
check(side.rank.width==side.zone.width,"rank clipped despite hidden controls")
GuildFramePromoteButton:Show()
GuildFrameDemoteButton:Show()
GuildStatus_Update()
assert(side.rank.x+side.rank.width<=GuildFramePromoteButton.x)
assert(side.member:GetText()=="Guild20" and side.rank:GetText()=="Rank" and side.zone:GetText()=="Town")
assert(PersonalNoteText:GetText()=="Note" and OfficerNoteText:GetText()=="")
assert(not side.officer:IsVisible() and not GuildMemberOfficerNoteBackground:IsVisible())
assert(GuildMemberNoteBackground:GetScript("OnMouseUp")==noop and GuildMemberOfficerNoteBackground:GetScript("OnMouseUp")==noop)
assert(GuildFramePromoteButton:GetScript("OnClick")==noop and GuildMemberGroupInviteButton:GetScript("OnClick")==noop)
assert(GuildMemberGroupInviteButton.y==GuildMemberRemoveButton.y and GuildMemberGroupInviteButton.x==-GuildMemberRemoveButton.x)
assert(not GuildFrameLFGButton:GetChecked() and db.guildOffline==0)
officer=true
GuildStatus_Update()
assert(detail.height==350 and side.officer:IsVisible() and GuildMemberOfficerNoteBackground:IsVisible())
assert(not GuildMemberDetailOfficerNoteLabel:IsVisible() and OfficerNoteText:GetText()=="Officer 20")
do
    local old,show,info=GameTooltip,DFUI.tools.ShowPanelTip,GetGuildRosterInfo
    local owner,full
    local reader=OfficerNoteText.dfReader
    local note=string.rep("多行官员备注",16)
    GameTooltip={IsOwned=function(_,b) return owner==b end,Hide=function() owner,full=nil,nil end}
    DFUI.tools.ShowPanelTip=function(b,anchor,title,value) owner,full=b,value end
    function GetGuildRosterInfo(i)
        if i==20 then return "Guild20","Rank",1,60,mage,"Town","Note",note,true end
        return info(i)
    end
    GuildStatus_Update()
    assert(reader:IsShown())
    call(reader,"OnEnter")
    assert(owner==reader and full==note)
    officer=false
    GuildStatus_Update()
    assert(not owner and not reader:IsShown() and not OfficerNoteText.dfFullNote)
    officer=true
    GameTooltip,DFUI.tools.ShowPanelTip,GetGuildRosterInfo=old,show,info
    GuildStatus_Update()
end
assert(-GuildMemberOfficerNoteBackground.y+GuildMemberOfficerNoteBackground.height<detail.height-36)
assert(GuildFramePromoteButton:GetFrameLevel()>side:GetFrameLevel())
assert(GuildMemberOfficerNoteBackground:GetFrameLevel()>side:GetFrameLevel())
left=screen-bg.width-2
detail:Hide()
GuildControlPopupFrame:Show()
call(DFUI_GuildRow2,"OnClick","LeftButton")
check(not GuildControlPopupFrame:IsShown(),"guild controls overlap detail")
GuildControlPopupFrame:Hide()
assert(detail.x==-6 and side==detail.dfPanel and side.member:GetText()=="Guild21")
assert(PersonalNoteText:GetText()==DFUI.L("点击添加备注") and OfficerNoteText:GetText()=="Officer 21")
officer=false
fire("GUILD_ROSTER_UPDATE")
tick()
check(not side.officer:IsVisible() and OfficerNoteText:GetText()=="","roster-only permission change left officer note visible")
officer=true
GuildStatus_Update()
detail:Hide()
check(OfficerNoteText:GetText()=="","closed detail retained officer note")
assert(PersonalNoteText:GetText()=="" and not OfficerNoteText.dfFullNote)
call(DFUI_GuildRow2,"OnClick","LeftButton")
assert(OfficerNoteText:GetText()=="Officer 21")
officer=false
GuildStatus_Update()
assert(detail.height==281 and not side.officer:IsVisible() and OfficerNoteText:GetText()=="")
assert(-GuildMemberNoteBackground.y+GuildMemberNoteBackground.height<detail.height-36)
left=2
call(DFUI_GuildRow1,"OnClick","LeftButton")
assert(detail.x==6 and (bg:GetRight()+258)*pixels<=pxW)
assert(member==20 and side.member:GetText()=="Guild20")
do
    local row=DFUI_GuildRow1
    local function closed()
        assert(not detail:IsShown() and member==0 and GuildFrame.selectedGuildMember==0 and not GuildFrame.selectedName)
        assert(not row.sel:IsShown() and not row.edge:IsShown() and not PersonalNoteText.dfFullNote)
    end
    told=nil
    now=now+.1
    call(row,"OnClick","LeftButton")
    assert(not told,"rapid guild clicks must never whisper")
    closed()
    call(row,"OnClick","LeftButton")
    assert(member==20 and side:IsVisible() and row.sel:IsShown() and row.edge:IsShown())
    call(DFUI_GuildRow2,"OnClick","RightButton")
    assert(member==20 and side.member:GetText()=="Guild20" and row.sel:IsShown() and not told)
    menu[1].func()
    assert(told=="Guild21" and GuildFrame.selectedName=="Guild20")
    now=now+1
    call(row,"OnClick","LeftButton")
    closed()
    call(row,"OnClick","LeftButton")
    for _,b in ipairs(frames) do
        if b.parent==side and b.currentType=="close" then call(b,"OnClick","LeftButton") end
    end
    closed()
    call(row,"OnClick","LeftButton")
    assert(member==20 and side:IsVisible())
end
do
    local previous=GetGuildRosterInfo
    told=nil
    function GetGuildRosterInfo(i)
        if i==20 then return guild[i],"Rank",1,60,mage,"Town","N","officer",nil end
        return previous(i)
    end
    now=now+.1
    call(DFUI_GuildRow1,"OnClick","LeftButton")
    assert(not told and not detail:IsShown() and member==0,"offline guild member click did not close detail safely")
    GetGuildRosterInfo=previous
    call(DFUI_GuildRow1,"OnClick","LeftButton")
    assert(member==20 and side:IsVisible())
end
log("PASS: guild detail layout, side placement, officer permissions, native actions, note reset and member switch")
guild[20]="Other"
GuildStatus_Update()
fire("GUILD_ROSTER_UPDATE")
tick()
assert(member==0 and DFUI_GuildRow1.name=="Guild21" and not side:IsVisible())
SortGuildRoster("name")
tick()
assert(DFUI_GuildRow1.name=="Guild2")
inGuild=false
fire("PLAYER_GUILD_UPDATE")
tick()
assert(bg.Tabs[3].mouse==0 and FriendsFrame.selectedTab==1 and DFUI_FriendsInset:IsVisible())
-- ShowWhoPanel refreshes an already visible FriendsFrame without ToggleFriendsFrame.
FriendsFrame.selectedTab=2
FriendsFrame_Update()
assert(bg.selectedTab==bg.Tabs[2] and DFUI_WhoInset:IsVisible() and not DFUI_FriendsInset:IsVisible())
FriendsFrame_Update()
assert(bg.selectedTab==bg.Tabs[2] and DFUI_WhoInset:IsVisible())
nativeRefreshes=0
call(FriendsFrame,"OnShow")
assert(nativeRefreshes==1 and bg.selectedTab==bg.Tabs[2] and DFUI_WhoInset:IsVisible())
inGuild=true
fire("PLAYER_GUILD_UPDATE")
assert(bg.Tabs[3].mouse==1)
log("PASS: guild mode sort keys, header width, single scan per change, 13 reads per scroll, selection and filters")
tab(4)
calls=0
GuildStatus_Update()
tick()
assert(calls==0 and RaidFrameConvertToRaidButton.width==134)
edges(RaidFrameRaidDescription,16,14,408,404)
assert(RaidFrameRaidInfoButton.x==70 and RaidFrameConvertToRaidButton.x==-70)
for i,key in ipairs({"WARRIOR","MAGE","PRIEST","ROGUE","HUNTER","PALADIN","DRUID","WARLOCK","SHAMAN"}) do
    local b=_G["DFUI_RaidClass"..key]
    edges(b,84+(i-1)*41,33,40,29)
    assert(b:IsVisible() and b.count:GetText()==0 and not b.hasMembers and not b.mark:IsShown())
    call(b,"OnClick")
    assert(not b.mark:IsShown())
end
raid=40
for i=1,8 do
    CreateFrame("Frame","RaidGroup"..i,RaidFrame):SetID(i)
    local title=CreateFrame("Button","RaidGroup"..i.."Label",RaidFrame)
    local make=title.CreateTexture
    function title:CreateTexture(...)
        local t=make(self,unpack(arg))
        if arg[2]=="BACKGROUND" then self.lastBackground=t end
        return t
    end
    for j=1,5 do
        local k=(i-1)*5+j
        local slot=CreateFrame("Button","RaidGroup"..i.."Slot"..j,_G["RaidGroup"..i])
        local key="RaidGroupButton"..k
        local b=CreateFrame("Button",key,RaidFrame)
        b.unit="raid"..k; b:SetID(k); b:SetScript("OnDragStart",noop)
        b.slot=slot:GetName(); slot.button=key
        b.name,b.subgroup="Player"..k,i
        local line=slot:CreateTexture(nil,"HIGHLIGHT")
        function slot:GetHighlightTexture() return line end
        local empty=CreateFrame("FontString",nil,slot)
        function slot:GetRegions() return empty end
        function slot:UnlockHighlight() self.locked=false end
        CreateFrame("Button",key.."Class",b)
        CreateFrame("Texture",key.."RankIcon",b)
        CreateFrame("FontString",key.."Name",b)
    end
end
local drops=0
RaidGroupButton1:SetScript("OnDragStart",function() MOVING_RAID_MEMBER=this end)
RaidGroupButton1:SetScript("OnDragStop",function()
    if TARGET_RAID_SLOT then drops=drops+1 end
    MOVING_RAID_MEMBER=nil
end)
RaidFrame:SetScript("OnHide",function()
    if MOVING_RAID_MEMBER then MOVING_RAID_MEMBER:GetScript("OnDragStop")() end
end)
local nativeHover=RaidGroupButton1:CreateTexture(nil,"HIGHLIGHT")
function RaidGroupButton1:GetHighlightTexture() return nativeHover end
local fullName=string.rep("隊",12)
RaidGroupButton1.name=fullName
RaidGroupButton1Name:SetText(fullName)
RaidGroupButton1Class:SetText("ОченьДлинныйКласс")
RaidGroupButton1Class:SetScript("OnDragStart",noop)
CreateFrame("Button","RaidFrameReadyCheckButton",RaidFrame)
local readyHandler=function() error("visual refresh must not issue a ready check") end
RaidFrameReadyCheckButton:SetScript("OnClick",readyHandler)
CreateFrame("Button","RaidFrameAddMemberButton",RaidFrame)
RaidFrame_Update()
tick()
check(RaidGroupButton1Name:GetStringWidth()<=82 and RaidGroupButton1.name==fullName,"raid name overflow or drag identity changed")
check(RaidGroupButton1Class.alpha==0 and RaidGroupButton1.dfState:GetStringWidth()<=59
    and RaidGroupButton1.dfState:GetText()~="","raid class overflow")
assert(RaidGroupButton1Class:GetText()=="ОченьДлинныйКласс" and RaidGroupButton1Class:GetScript("OnDragStart")==noop)
RaidGroupButton1.name="Player1"
RaidGroupButton1Class:SetText("Mage")
RaidFrame_Update()
tick()
assert(RaidGroupButton1RankIcon.x<109 and RaidGroupButton1RankIcon.x>31)
check(RaidGroupButton1Name:GetText()=="Player1" and RaidGroupButton1Class.alpha==1
    and RaidGroupButton1.dfState:GetText()=="","recycled raid slot retains truncated label")
assert(RaidGroup8.dfSocialGrid and RaidGroup8.x+RaidGroup8.width==440 and -RaidGroup8.y+RaidGroup8.height==440)
assert(RaidFrameRaidInfoButton.x==140 and RaidFrameReadyCheckButton.width==134)
assert(RaidFrameReadyCheckButton:GetScript("OnClick")==readyHandler)
assert(RaidGroup8Slot5.dfEmpty.red==.78 and RaidGroup8Slot5.dfEmpty.green==.74)
assert(string.find(RaidGroup8Label.lastBackground.path,"hdr_mid.tga",1,true))
assert(RaidGroup8Slot5.y==-88 and RaidGroup8Slot5.width==208.5 and RaidGroup8.dfCount:GetText()=="5 / 5")
assert(RaidGroupButton39.dfState:GetText()==DFUI.L("离线") and RaidGroupButton40.dfState:GetText()==DFUI.L("阵亡"))
do
    local info=GetRaidRosterInfo
    local reads=0
    function GetRaidRosterInfo(i) reads=reads+1;return info(i) end
    fire("UNIT_HEALTH","raid40")
    tick()
    assert(reads==1,"steady health event scanned full raid")
    reads=0
    lastDead=false
    fire("UNIT_HEALTH","raid40")
    tick()
    assert(reads==1 and RaidGroupButton40.dfState:GetText()=="","single health change rebuilt the raid")
    lastDead=true
    GetRaidRosterInfo=info
    fire("UNIT_HEALTH","raid40")
    tick()
end
lastDead=false
fire("UNIT_HEALTH","raid40")
tick()
assert(RaidGroupButton40.dfState:GetText()=="")
lastDead=true
fire("UNIT_HEALTH","raid40")
tick()
assert(RaidGroupButton40.dfState:GetText()==DFUI.L("阵亡"))
assert(RaidGroupButton40:GetScript("OnDragStart")==noop and RaidGroupButton40:GetID()==40)
assert(DFUI_RaidClassMAGE.count:GetText()==39)
do
    local leader,officer=IsRaidLeader,IsRaidOfficer
    local hint=DFUI_RaidInset.hint
    function IsRaidLeader() return 1 end
    RaidFrame_Update()
    tick()
    check(hint and hint:GetText()==DFUI.L("拖动成员调整小队") and hint:GetStringWidth()<=hint.width,"raid leader hint")
    function IsRaidLeader() return nil end
    function IsRaidOfficer() return nil end
    RaidFrame_Update()
    tick()
    check(hint and hint:GetText()==DFUI.L("拖动组名创建框体") and hint:GetStringWidth()<=hint.width,"raid member hint")
    IsRaidLeader,IsRaidOfficer=leader,officer
end
for _,class in ipairs({"WARRIOR","MAGE","ROGUE","PRIEST","HUNTER","PALADIN","WARLOCK","DRUID","SHAMAN"}) do
    classArt(_G["DFUI_RaidClass"..class].icon,class)
end
classArt(RaidGroupButton2.dfIcon,"PRIEST")
do
    local b,slot=RaidGroupButton1,RaidGroup8Slot5
    local level=b:GetFrameLevel()
    local prevLeader,prevOver,info=IsRaidLeader,MouseIsOver,GetRaidRosterInfo
    local leader,over,online=true,true,false
    function IsRaidLeader() return leader end
    function MouseIsOver(f) return over and f==slot end
    assert(RaidGroupButton39.dfIcon.desat and RaidGroupButton39Name.red==DFUI.Typography.style.rowSub.color[1])
    function GetRaidRosterInfo(i)
        if i==39 then return "Player39",0,8,60,"Mage","MAGE","City",online,false end
        return info(i)
    end
    online=true
    fire("UNIT_HEALTH","raid39")
    tick()
    assert(not RaidGroupButton39.dfIcon.desat and RaidGroupButton39.dfState:GetText()=="")
    local function begin()
        call(b,"OnMouseDown","LeftButton")
        call(b,"OnDragStart")
        assert(MOVING_RAID_MEMBER==b and b.dfDragBg:IsShown() and b:GetFrameLevel()>level)
        assert(not TARGET_RAID_SLOT)
        TARGET_RAID_SLOT,slot.locked,RaidGroup8Slot4.locked=slot,true,true
    end
    local function released(n)
        assert(not MOVING_RAID_MEMBER and not TARGET_RAID_SLOT and not slot.locked and not RaidGroup8Slot4.locked and drops==n)
        assert(not b.dfDragBg:IsShown() and b:GetFrameLevel()==level)
    end
    call(b,"OnMouseDown","LeftButton")
    local previousInfo=GetRaidRosterInfo
    b.name="Replacement"
    function GetRaidRosterInfo(i)
        if i==1 then return "Replacement",0,1,60,"Mage","MAGE","City",true,false end
        return previousInfo(i)
    end
    call(b,"OnDragStart")
    released(0)
    b.name="Player1"
    GetRaidRosterInfo=previousInfo
    begin()
    call(RaidFrame,"OnHide")
    call(b,"OnDragStop")
    released(0)
    begin()
    leader=false
    call(b,"OnDragStop")
    released(0)
    leader=true
    begin()
    over=false
    call(b,"OnDragStop")
    released(0)
    over=true
    begin()
    function GetRaidRosterInfo(i)
        if i==40 then return "Replacement",0,8,60,"Mage","MAGE","City",true,false end
        return info(i)
    end
    RaidFrame_Update()
    tick()
    released(0)
    call(b,"OnDragStop")
    released(0)
    GetRaidRosterInfo=info
    begin()
    RaidFrame_Update()
    tick()
    call(b,"OnDragStop")
    released(1)
    IsRaidLeader,MouseIsOver=prevLeader,prevOver
end
log("PASS: drag cancellation on hide, demotion, stale target and recycled roster, normal drop and frame restoration")
local target="raid2"
function UnitIsUnit(u,other) return u==target and other=="target" end
fire("PLAYER_TARGET_CHANGED")
assert(RaidGroupButton2.dfEdge:IsVisible() and not RaidGroupButton1.dfHighlight:IsVisible())
hoverCheck(RaidGroupButton1,RaidGroupButton1.dfHover,false)
check(nativeHover.alpha==0,"native raid additive highlight still active")
call(RaidGroupButton1,"OnEnter")
target="raid1"
fire("PLAYER_TARGET_CHANGED")
assert(not RaidGroupButton1.dfHover:IsShown())
hoverCheck(RaidGroupButton1,RaidGroupButton1.dfHover,true)
assert(RaidGroupButton1.dfEdge:IsVisible() and not RaidGroupButton2.dfHighlight:IsVisible())
log("PASS: four design layouts, live portrait fallback, class atlas, selected raid member and confirmation snapshots")
call(DFUI_RaidClassMAGE,"OnClick")
assert(RaidGroupButton2.alpha==.28 and RaidGroupButton1.alpha==1)
call(DFUI_RaidClassWARRIOR,"OnClick")
assert(RaidGroupButton2.alpha==.28 and DFUI_RaidClassMAGE.mark:IsShown())
controlCheck(DFUI_RaidClassMAGE)
call(RaidGroupButton2Class,"OnEnter")
assert(RaidGroupButton2.alpha==1 and RaidGroupButton2.dfHover:IsShown())
call(RaidGroupButton2Class,"OnLeave")
assert(RaidGroupButton2.alpha==.28 and not RaidGroupButton2.dfHover:IsShown())
call(DFUI_RaidClassMAGE,"OnClick")
assert(RaidGroupButton2.alpha==1)
fire("RAID_ROSTER_UPDATE")
tick()
assert(table.getn(db.recent)==40 and db.recent[40].name=="Player40")
RaidFrameReadyCheckButton:Hide()
RaidFrame_Update()
tick()
assert(RaidFrameRaidInfoButton.x==70 and RaidFrameAddMemberButton.width==134)
for i=1,8 do
    local group=_G["RaidGroup"..i]
    for j=1,5 do
        local slot=_G["RaidGroup"..i.."Slot"..j]
        edges(group,math.mod(i-1,2)*223.5,math.floor((i-1)/2)*111,216.5,107)
        edges(slot,4,20+(j-1)*17,208.5,17)
        local member,line=_G[slot.button],slot:GetHighlightTexture()
        assert(member.width==slot.width)
        assert(line.blend=="BLEND" and line.height==1 and line.solid[1]<.4 and line.solid[4]<1)
        assert(slot.dfEmpty:GetText()=="+ "..DFUI.L("空位") and not slot.dfEmpty:IsShown())
        checkRim({icon=member.dfIcon,iconRim=member.dfIconRim,title=_G[slot.button.."Name"],height=member.height})
        local rank=_G[slot.button.."RankIcon"]
        assert(rank.x+rank.width<=125 and rank.x>=26+_G[slot.button.."Name"]:GetStringWidth())
        assert(slot.x+slot.width<=group.width and -slot.y+slot.height<=group.height)
    end
end
local footers=0
for _,f in ipairs(frames) do
    local pos=f.panelAnchors and f.panelAnchors.BOTTOM
    if pos and f.height==27 then
        local left=230+pos.x-f.width/2
        assert(575-pos.y-f.height==538 and left>=12 and left+f.width<=448)
        footers=footers+1
    end
end
assert(footers>=13)
log("PASS: hidden roster idle, all 40 raid slots, footer bounds and leader/member buttons")

assert(RaidGroupButton1:GetFrameLevel()>RaidFrame:GetFrameLevel())
call(DFUI_RaidClassWARRIOR,"OnClick")
check(RaidGroupButton1.alpha==1 and not DFUI_RaidClassWARRIOR.mark:IsShown(),"empty class dims raid")
call(DFUI_RaidClassPRIEST,"OnClick")
assert(RaidGroupButton1.alpha==1 and RaidGroupButton1.dfEdge:IsShown())
target=nil
fire("PLAYER_TARGET_CHANGED")
assert(RaidGroupButton1.alpha==.28 and RaidGroupButton2.alpha==1)
raid=1
fire("RAID_ROSTER_UPDATE")
tick()
check(RaidGroupButton1.alpha==1 and not DFUI_RaidClassPRIEST.mark:IsShown(),"class left raid but filter stayed active")
raid=0
fire("RAID_ROSTER_UPDATE")
tick()
assert(DFUI_RaidClassMAGE:IsVisible() and DFUI_RaidClassMAGE.count:GetText()==0 and not DFUI_RaidClassMAGE.mark:IsShown())
check(DFUI_RaidInset.hint and DFUI_RaidInset.hint:GetText()=="","raid hint retained after leaving")
assert(table.getn(failures)==0,table.concat(failures,", "))
assert(DFUI_CharacterDB.unrelated==saved and saved.layout.x==39 and saved.font=="custom"
    and saved.keys[1]=="CTRL-G" and saved.profile=="sample")
assert(DFUI.tempDB["GUI-Dragonflight"].guiFontScale==guiScale and UIParent:GetScale()==zoom)
do
    local closes=0
    function HideDropDownMenu(level) assert(level==1) closes=closes+1 end
    UIDROPDOWNMENU_OPEN_MENU="OtherPanelMenu"
    FriendsFrame.selectedTab=1
    FriendsFrame_Update()
    assert(closes==0,"native social refresh closed a different panel's menu")
    UIDROPDOWNMENU_OPEN_MENU="FriendsDropDown"
    FriendsFrame:Hide()
    assert(closes==1,"social menu remained open after the owner was closed")
end
log("PASS: social acceptance complete",GetLocale(),pxW,pxH,guiScale,zoom)
