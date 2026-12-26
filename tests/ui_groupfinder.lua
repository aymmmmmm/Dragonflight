-- Lua 5.0.3. Isolated addon beside xml/{LFT.lua,LFT_Data.lua,LFT.xml,
-- LFTTemplates.xml,UIPanelTemplates.lua} extracted from the Octo client.
local log=print
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local function read(path)
    local f=assert(io.open(path,"r"))
    local s=f:read("*a") f:close()
    return s
end
local code=read("tests/ui_interaction.lua")
local call=assert(loadstring(string.sub(code,1,assert(string.find(code,"DFUI.gui.Base=",1,true))-1).."\nreturn call"))()
local xml=read("../xml/LFT.xml")
local templates=read("../xml/LFTTemplates.xml")
local original=CreateFrame
local loginFrame,canonical
-- Exercise the actual files requested by the skin. A successful mock SetTexture
-- alone would accept a missing page or a 1024x1024 TGA.
local pages={}
local function verifyPage(path)
    if type(path)~="string" then return end
    local _,_,file=strfind(path,"\\large\\([^\\]+%.tga)$")
    if not file or pages[file] then return end
    local stream=assert(io.open("media/tex/large/"..file,"rb"))
    local h=stream:read(18)
    local size=stream:seek("end")
    stream:close()
    local w=string.byte(h,13)+256*string.byte(h,14)
    local height=string.byte(h,15)+256*string.byte(h,16)
    assert(w<=512 and height<=512 and size==18+4*w*height,file)
    assert(string.byte(h,3)==2 and string.byte(h,17)==32 and string.byte(h,18)==8,file)
    pages[file]=true
end
do
    local probe={SetTexture=function(self) return self.result end,GetTexture=function(self) return self.file end}
    probe.file="Interface/AddOns/Dragonflight/media/tex/large/1"
    local target="Interface\\AddOns\\Dragonflight\\media\\tex\\large\\1.tga"
    assert(DFUI.TrySetTexture(probe,target))
    probe.file=probe.file..".BLP"
    assert(not DFUI.TrySetTexture(probe,target))
    probe.file="Interface/AddOns/Dragonflight/media/tex/large/2.tga"
    assert(not DFUI.TrySetTexture(probe,target))
    probe.file=target probe.result=0
    assert(not DFUI.TrySetTexture(probe,target))
end
local function parts(parent,list)
    for _,suffix in ipairs(list) do CreateFrame("Frame",parent:GetName()..suffix,parent) end
end
function CreateFrame(kind,name,parent,template)
    local f=original(kind,name,parent)
    f.parts,f.children={},{}
    if parent and parent.parts then
        local region=kind=="Texture" or kind=="FontString"
        tinsert(region and parent.parts or parent.children,f)
    end
    function f:GetRegions() return unpack(self.parts) end
    function f:GetChildren() return unpack(self.children) end
    function f:GetObjectType() return self.kind end
    function f:GetFontString() return self.fs end
    function f:IsShown() if not self.hidden then return 1 end end
    function f:SetDisabledTexture(t) self.disabledFace=t end
    function f:SetTexture(p)
        verifyPage(p)
        if canonical and type(p)=="string" and strfind(p,"\\large\\",1,true) then
            self.path=string.gsub(strlower(p),"\\","/")
            return
        end
        self.path=p return true
    end
    function f:RegisterEvent(key) if key=="PLAYER_LOGIN" then loginFrame=self end end
    function f:GetTexture() return self.path end
    function f:SetParent(p) self.parent=p end
    function f:SetDrawLayer(layer) self.drawLayer=layer end
    function f:SetTexCoord(l,r,t,b) self.coords={l,r,t,b} end
    function f:CreateTexture(n,layer)
        local t=CreateFrame("Texture",n,self)
        t:SetDrawLayer(layer)
        return t
    end
    function f:GetStringWidth() return string.len(self:GetText())*6 end
    function f:SetMinMaxValues(a,b) self.max=b end
    function f:GetMinMaxValues() return 0,self.max end
    function f:IsEnabled() return self.disabled and 0 or 1 end
    function f:SetChecked(v) self.checked=v end
    function f:GetChecked() return self.checked end
    function f:SetNumber(v) self.number=v end
    function f:GetNumber() return self.number end
    function f:SetVerticalScroll(v) self.offset=0 LFTFrameScrollFrameScrollBar:SetValue(v) end
    function f:Show()
        if self.hidden and self:GetScript("OnShow") then
            local old=this
            self.hidden=false
            call(self,"OnShow")
            this=old
        end
        self.hidden=false
    end
    if template=="LFTInstanceEntryTemplate" then
        parts(f,{"Name","Levels","Highlight","CheckButton"})
        local _,_,init=strfind(templates,"(this.name = _G.-)</OnLoad>")
        this=f assert(loadstring(init))()
    elseif template=="LFTGroupEntryTemplate" then
        parts(f,{"Text","SubText","LeaderIcon","LeaderText","Highlight"})
        for i=1,3 do parts(f,{"Role"..i.."Icon","Role"..i.."Number"}) end
        f:Hide()
    end
    return f
end
local f=CreateFrame("Frame","LFTFrame",UIParent)
f:SetWidth(384) f:SetHeight(512)
local _,_,main=strfind(xml,'(<Frame name="LFTFrame".+)')
for kind,name in string.gfind(main,'<(%w+) name="([^"]+)"') do
    if not strfind(name,"$parent",1,true) and not _G[name] then CreateFrame(kind,name,f) end
end
local close=CreateFrame("Button",nil,f)
local closeIcon=close:CreateTexture()
closeIcon:SetTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
function close:GetNormalTexture() return closeIcon end
local b=LFTNewGroupFrame
local assets={}
b:Hide() b:SetWidth(290) b:SetHeight(350)
for part in string.gfind(main,'<Texture file="([^"]+)"') do
    local holder=strfind(part,"NewGroupFrame") and b or f
    local t=holder:CreateTexture()
    t:SetTexture(part)
    assets[string.lower(string.gsub(part,"^.*\\",""))]=t
end
LFT_MINIMAP_TOOLTIP_LINE_1="Finder"
local title=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
title:SetText(LFT_MINIMAP_TOOLTIP_LINE_1)
parts(f,{"Role1","Role2","Role3","WarningText","Tab1","Tab2","DropDown","RefreshButton","MainButton",
    "NewGroupButton","SendMessageButton","MainButtonText","ScrollFrame","ScrollFrameScrollChildFrame",
    "ScrollFrameScrollBar","ScrollFrameScrollBarScrollUpButton","ScrollFrameScrollBarScrollDownButton","ScrollFrameScrollBarThumbTexture"})
parts(b,{"PresetDropDown","SavePresetButton","DeletePresetButton","RoleCheckButton","DeleteButton"})
for _,d in ipairs({LFTFrameDropDown,LFTNewGroupFramePresetDropDown}) do parts(d,{"Text","Button"}) end
for i,role in ipairs({"tank","healer","damage"}) do
    local r=_G["LFTFrameRole"..i]
    parts(r,{"Icon","Background","CheckButton"})
    _G[r:GetName().."Icon"]:SetTexture("Interface\\FrameXML\\LFT\\images\\"..role.."2")
    parts(_G["LFTNewGroupRole"..i.."EditBox"],{"Icon"})
end
for i=1,2 do _G["LFTFrameTab"..i].fs=CreateFrame("FontString") end
CreateFrame("Frame","LFTRoleCheckFrame"):Hide()
CreateFrame("Button","LFTRoleCheckFrameConfirmButton")
UIPanelWindows,UIChildWindows={},{}
UIDropDownMenu_SetText,UIDropDownMenu_SetSelectedID,UIDropDownMenu_Initialize=noop,noop,noop
PanelTemplates_SetNumTabs,CloseDropDownMenus,PlaySound,UpdateUIPanelPositions=noop,noop,noop,noop
function PanelTemplates_SetTab(frame,id) frame.selectedTab=id end
sort,min,strsub=table.sort,math.min,string.sub
PlaySoundFile=noop
for _,n in ipairs({"LFTGroupReadyFrame","LFTGroupReadyStatusFrame","LFTMinimapButton","LFTMinimapButtonEye"}) do
    CreateFrame("Frame",n)
end
function wipe(t) for i in pairs(t) do t[i]=nil end table.setn(t,0) end
function explode(s) return {s} end
function trim(s) return s end
function GetNumPartyMembers() return 0 end
GetNumRaidMembers=GetNumPartyMembers
LFT_GROUPS_TYPE1,LFT_NEW_GROUP,LFT_EDIT_GROUP,LFT_GENERAL_LOW_LEVEL_TEXT="Category","New","Edit","Level"
local sent,whisper={}
function SetItemRef(link) whisper=link end
function SendAddonMessage(prefix,data) assert(prefix=="TW_LFG") tinsert(sent,data) end
json={decode=function(s)
    return {id=s,title="Party "..s,description="Quest",category=1,creator="Lead",class="MAGE",limit={1,1,3},numConfirmed={0,1,2}}
end}
local ui=read("../xml/UIPanelTemplates.lua")
local _,_,scroll=strfind(ui,"(function FauxScrollFrame_Update.-function FauxScrollFrame_SetOffset.-\nend)")
assert(loadstring(scroll))()
dofile("../xml/LFT_Data.lua")
for k,v in pairs(LFT_Instances) do v.name=k end
dofile("../xml/LFT.lua")
LFTFrame_OnLoad()
f:SetScript("OnEvent",LFTFrame_OnEvent)
local _,_,onShow=strfind(main,'<Frame name="LFTNewGroupFrame".-<OnShow>(.-)</OnShow>')
b:SetScript("OnShow",assert(loadstring(onShow)))
LFT_Tab_OnClick(1)
local nativeOpen=f:GetScript("OnShow")
local minimal,bar,callbacks=DFUI.CreateMinimalScrollbar
DFUI.CreateMinimalScrollbar=function(parent,area,options)
    bar=minimal(parent,area,options)
    callbacks=options
    return bar
end
local shownCount,errors=0,{}
f:SetScript("OnShow",function() if nativeOpen then nativeOpen() end shownCount=shownCount+1 end)
f:Hide()
local last=LFTFrameInstanceEntry12
LFTFrameInstanceEntry12=nil
local handler=geterrorhandler
geterrorhandler=function() return function(err) tinsert(errors,err) end end
dofile("modules/panels/largewindows.lua")
DFUI.tempDB.Ui.enabled=true
event="PLAYER_LOGIN"
call(assert(loginFrame),"OnEvent")
assert(f.dfFinderHook and not f.dfLargeArt)
local wall,rim,portrait=assets["ui-lfg-background-dungeonwall"],assets["ui-lfg-frame"],assets["ui-lfg-portrait"]
local sheet=assets["newgroupframe"]
assert(wall and rim and portrait and sheet)
f:Show()
assert(not f.dfLargeArt and wall:IsShown() and rim:IsShown() and sheet:IsShown())
assert(getn(errors)==1 and strfind(errors[1],"instance row 12",1,true))
f:Hide()
LFTFrameInstanceEntry12=last
if DFUI_TEST_TOC=="Dragonflight-Fix.toc" then
    -- Simulate a client returning normalized paths and an unavailable asset name.
    wall.path="Interface/FrameXML/LFT/images/ui-lfg-background-dungeonwall.TGA"
    sheet.path="Interface/FrameXML/LFT/images/NewGroupFrame.BLP"
    portrait.path=nil portrait:SetWidth(64) portrait:SetHeight(64)
    canonical=true
end
f:Show()
assert(f.dfLargeArt,errors[2] or "first show did not apply")
assert(wall.hidden and rim.hidden and sheet.hidden and portrait:IsShown())
local count=getn(f.parts)
f:Hide() f:Show()
assert(shownCount==3 and getn(f.parts)==count and getn(errors)==1)
geterrorhandler=handler
DFUI.CreateMinimalScrollbar=minimal
assert(f.dfLargeArt and b.x==354 and LFTFrameGroupEntry8.y==-363,"full skin did not load")
assert(not LFTFrameRole1:IsShown() and LFTFrameSearch:IsShown())
assert(close.hidden and LFTFrameRefreshButton.disabledFace.path)
assert(pages["1.tga"] and pages["2.tga"] and pages["refresh.tga"])
for name in pairs(pages) do assert(name=="1.tga" or name=="2.tga" or name=="refresh.tga",name) end
-- Identify the actual bound regions by page and crop, independent of
-- creation order. An opaque BACKGROUND rock can cover any sibling on that layer.
local function art(parent,key,layer,y)
    local a=DFUI.LargeWindowArt[key]
    for _,t in ipairs(parent.parts) do
        local uv=t.coords
        if uv and t.path and strfind(strlower(t.path),"large[/\\]"..a[1].."%.")
            and uv[1]==a[2] and uv[2]==a[3] and uv[3]==a[4] and uv[4]==a[5]
            and (not y or t.y==-y) then
            assert(t.drawLayer==layer,key.." layer "..tostring(t.drawLayer))
            return t
        end
    end
    error("missing art "..key)
end
for _,panel in ipairs({f,b}) do
    assert(art(panel,"rock","BACKGROUND"):IsShown())
    for _,key in ipairs({"mt","mtr","ml","mr","mb","mbl","mbr"}) do
        assert(art(panel,key,"ARTWORK"):IsShown())
    end
end
assert(art(f,"mtl","ARTWORK"):IsShown() and portrait.drawLayer=="BORDER")
local holder=portrait:GetParent()
assert(holder~=f and holder:GetParent()==f and holder:GetWidth()==44)
local ring=holder.parts[1]
assert(ring.drawLayer=="OVERLAY" and ring:GetWidth()==51)
assert(art(b,"mtl","ARTWORK"):IsShown() and art(b,"dark","BORDER"):IsShown())
assert(art(b,"it","ARTWORK",126):IsShown() and art(b,"ib","ARTWORK",218):IsShown())
local browse=art(f,"lfg","BORDER",79)
local queue=art(f,"lfg","BORDER",112)
local dungeon=art(f,"dungeon","BORDER")
local browseEdge=art(f,"it","ARTWORK",79)
local queueEdge=art(f,"it","ARTWORK",112)
local bannerEdge=art(f,"ib","ARTWORK",104)
assert(title.y==-18 and b.y==-16 and LFTFrameTab1.y==-445)
local refresh=LFTFrameRefreshButton
assert(refresh.x>holder.x+(holder:GetWidth()+ring:GetWidth())/2)
assert(refresh.x+refresh:GetWidth()<LFTFrameSearch.x)
assert(LFTFrameSearch.x+LFTFrameSearch:GetWidth()<LFTFrameDropDown.x)
local function shown(text)
    for _,v in ipairs(f.parts) do if v:IsShown() and v:GetText()==text then return true end end
end
local function receive(id)
    event,arg2="CHAT_MSG_ADDON","S2C_GROUPS_LIST_UPDATE;"..id
    call(f,"OnEvent","TW_LFG")
end
this=LFTFrameRefreshButton
LFT_RefreshButton_OnClick()
assert(getn(sent)==1 and sent[1]=="C2S_GET_GROUPS_LIST")
local expected={
    zhCN={"正在刷新…","暂时没有队伍","未找到匹配的队伍"},
    zhTW={"正在重新整理…","目前沒有隊伍","找不到符合的隊伍"},
    enUS={"Refreshing...","No groups available","No matching groups"},
    deDE={"Aktualisierung…","Keine Gruppen verfügbar","Keine passende Gruppe"},
    frFR={"Actualisation…","Aucun groupe disponible","Aucun groupe correspondant"},
    esES={"Actualizando…","No hay grupos disponibles","No hay coincidencias"},
    ruRU={"Обновление…","Нет доступных групп","Нет подходящих групп"},
    koKR={"새로고침 중…","현재 파티가 없습니다","일치하는 파티가 없습니다"},
}
local states=assert(expected[GetLocale()])
assert(shown(states[1]))
receive("start") receive("end")
assert(shown(states[2]))
assert(not LFTFrameGroupEntry1:IsShown())
receive("start")
for i=1,11 do receive(i) end
receive("end")
local function verify()
    LFT_Tab_OnClick(1)
    assert(LFTFrameGroupEntry1.title=="Party 1" and not LFTFrameRole1:IsShown())
    assert(browse:IsShown() and browseEdge:IsShown() and not queue:IsShown() and not queueEdge:IsShown())
    assert(not dungeon:IsShown() and not bannerEdge:IsShown())
    assert(LFTFrameGroupEntry1Role3Number:GetText()=="2/3")
    assert(LFTFrameScrollFrameScrollBar.max==93, tostring(LFTFrameScrollFrameScrollBar.max).." "..tostring(LFTFrameScrollFrame:IsVisible()).." "..tostring(LFTFrameGroupEntry8.title))
    assert(bar:IsShown())
    callbacks.onScrollDelta(1)
    assert(LFTFrameScrollFrameScrollBar:GetValue()==31)
    callbacks.onScrollAbs(1)
    this,arg1=LFTFrameScrollFrame,LFTFrameScrollFrameScrollBar:GetValue()
    LFTFrameScrollFrame_OnVerticalScroll()
    assert(LFTFrameGroupEntry8.title=="Party 11")
    this,arg1=LFTFrameGroupEntry8,"LeftButton" LFTGroupEntry_OnClick()
    assert(sent[getn(sent)]=="C2S_GET_GROUP_DETAILS;11" and not LFTFrameSendMessageButton.disabled)
    LFTFrameSendMessageButton_OnClick()
    assert(whisper=="player:Lead")
    LFTGroupEntry_OnClick()
    LFTFrameScrollFrame:SetVerticalScroll(0)
    LFTFrameSearch:SetText("party 6") LFT_Search()
    assert(LFTFrameGroupEntry1.title=="Party 6" and not LFTFrameGroupEntry2:IsShown())
    assert(not bar:IsShown())
    LFTFrameSearch:SetText("none") LFT_Search()
    assert(shown(states[3]))
    LFTFrameSearch:SetText("") LFT_Search()
    LFTFrameNewGroupButton_OnClick()
    assert(b:IsShown() and b.mode=="new" and UIPanelWindows.LFTFrame.width==644)
    LFT_Tab_OnClick(2)
    assert(not b:IsShown() and LFTFrameRole1:IsShown() and not LFTFrameSearch:IsShown())
    assert(not browse:IsShown() and not browseEdge:IsShown() and queue:IsShown() and queueEdge:IsShown())
    assert(dungeon:IsShown() and bannerEdge:IsShown())
    assert(LFTFrameRole1CheckButton.disabled and not LFTFrameRole3CheckButton.disabled)
    local max=LFTFrameScrollFrameScrollBar.max
    assert(max>0 and mod(max,21)==0)
    assert(bar:IsShown())
    callbacks.onScrollDelta(1)
    assert(LFTFrameScrollFrameScrollBar:GetValue()==21)
    callbacks.onScrollAbs(1)
    this,arg1=LFTFrameScrollFrame,LFTFrameScrollFrameScrollBar:GetValue()
    assert(arg1==max)
    LFTFrameScrollFrame_OnVerticalScroll()
    local item=LFTFrameInstanceEntry12
    assert(item:IsShown() and item.name:GetText()==item.instance and item.y==-380)
    this=item.checkButton this:SetChecked(1) LFT_QueueFor(item.instance)
    assert(not LFTFrameMainButton.disabled)
    local first=LFTFrameInstanceEntry1
    this=first.checkButton this:SetChecked(1) LFT_QueueFor(first.instance)
    this:SetChecked(nil) LFT_QueueFor(first.instance)
    assert(not LFTFrameMainButton.disabled)
    this=item.checkButton
    this:SetChecked(nil) LFT_QueueFor(item.instance)
    assert(LFTFrameMainButton.disabled)
end
dofile("tests/panel_matrix.lua")(log,"groupfinder",verify)
this=LFTFrameInstanceEntry12.checkButton
this:SetChecked(1) LFT_QueueFor(LFTFrameInstanceEntry12.instance)
LFT_MainButtonClick()
assert(sent[getn(sent)]=="C2S_QUEUE_JOIN;"..LFTFrameInstanceEntry12.instance..";d")
assert(LFTFrameMainButton.disabled)
arg2="S2C_QUEUE_JOINED" call(f,"OnEvent","TW_LFG")
assert(LFTFrameMainButton:GetID()==2 and not LFTFrameMainButton.disabled)
LFT_MainButtonClick()
assert(sent[getn(sent)]=="C2S_QUEUE_LEAVE")
arg2="S2C_QUEUE_LEFT" call(f,"OnEvent","TW_LFG")
assert(LFTFrameMainButton:GetID()==1)
UnitLevel=function() return 5 end
LFT_UpdateInstances()
assert(not LFTFrameInstanceEntry1:IsShown() and LFTFrameWarningText:GetText()=="Level")
LFT_Tab_OnClick(1)
LFTFrameNewGroupButton_OnClick()
LFTPresets[1]={presetName="Example",title="Demo",description="Test",roles={1,1,3}}
LFT_PresetSelect(1)
assert(LFTNewGroupFrameSavePresetButton.disabled and LFTNewGroupFrameDeletePresetButton:IsShown())
LFTNewGroupUseRolesButton:SetChecked(nil) LFTNewGroupUseRolesButton_OnClick()
assert(not LFTNewGroupFrameSavePresetButton.disabled)
LFT_PresetSelect(1)
LFTNewGroupOkButton_OnClick()
assert(sent[getn(sent)]=="C2S_NEW_GROUP;Demo;Test;1;1:1:3;0")
assert(getn(sent)==76)
log("PASS: Octo",GetLocale(),DFUI_TEST_TOC)
