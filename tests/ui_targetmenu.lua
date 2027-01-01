-- Lua 5.0.3, locale, extracted 1.12 FrameXML directory, TOC.
local log,stock=print,assert(arg[2])
local function read(path)
    local file=assert(io.open(path,"r"))
    local text=file:read("*a") file:close()
    return text
end
dofile(stock.."/UIDropDownMenu.lua")
ITEM_QUALITY_COLORS={}
dofile(stock.."/UnitPopup.lua")
local src=read("tests/ui_smallwindows.lua")
local call,made=assert(loadstring(string.sub(src,1,assert(string.find(src,"format=string.format",1,true))-1).."\nreturn call,made"))()
local xml=read(stock.."/UIDropDownMenuTemplates.xml")
local function script(pattern)
    local _,_,body=string.find(xml,pattern)
    return assert(loadstring(assert(body)))
end
local show=script("<OnShow>(.-)</OnShow>")
local enter=script("<OnEnter>(%s*if %( this.hasArrow .-)</OnEnter>")
local leave=script("<OnLeave>(%s*_G%[this:GetName%(%)%.%.\"Highlight\".-)</OnLeave>")
local function glyphs(t)
    local _,count=string.gsub(t:GetText(),"[^\128-\191]","")
    local _,latin=string.gsub(t:GetText(),"[%w ]","")
    return (count-latin*.44)*(t.fontSize or 13)
end
local corner=false
for level=1,UIDROPDOWNMENU_MAXLEVELS do
    local name="DropDownList"..level
    local list=CreateFrame("Button",name,UIParent)
    list:SetID(level) list:Hide()
    list:SetScript("OnShow",show)
    function list:Show()
        self.hidden=false
        local previous=this
        call(self,"OnShow")
        this=previous
    end
    function list:GetLeft() return corner and GetScreenWidth()*UIParent:GetEffectiveScale()-4 or 10 end
    function list:GetTop() return corner and 12 or 520 end
    function list:GetRight() return self:GetLeft()+self:GetWidth() end
    function list:GetCenter() return self:GetLeft()+self:GetWidth()/2,self:GetTop()-self:GetHeight()/2 end
    CreateFrame("Frame",name.."Backdrop",list)
    local bg=CreateFrame("Frame",name.."MenuBackdrop",list)
    local create=bg.CreateFontString
    function bg:CreateFontString(...)
        local t=create(self,unpack(arg))
        t.GetStringWidth=glyphs t.fontSize=13
        return t
    end
    for i=1,UIDROPDOWNMENU_MAXBUTTONS do
        local id=name.."Button"..i
        local b=CreateFrame("Button",id,list)
        b:SetID(i) b:SetHeight(16)
        function b:GetLeft() return self.parent:GetLeft()+self.x end
        function b:GetTop() return self.parent:GetTop()+self.y end
        function b:GetEffectiveScale() return self.parent:GetEffectiveScale() end
        local text=b:CreateFontString(id.."NormalText","ARTWORK","GameFontHighlightSmall")
        function text:GetText() return self.parent:GetText() end
        text.GetWidth=glyphs text.GetStringWidth=glyphs text.fontSize=13
        local hi=b:CreateTexture(id.."Highlight","BACKGROUND")
        function hi:SetDrawLayer(layer) self.layer=layer end
        hi:Hide()
        b:SetScript("OnEnter",enter) b:SetScript("OnLeave",leave)
        for _,part in ipairs({"Icon","ExpandArrow","InvisibleButton","Check","ColorSwatch"}) do
            CreateFrame("Button",id..part,b)
        end
    end
end
local list,bg=DropDownList1,DropDownList1MenuBackdrop
local d=CreateFrame("Frame","TargetFrameDropDown",UIParent)
local login
local old=DFUI.Tweaks.Login
DFUI.Tweaks.Login=function(self,fn) login=fn end
dofile("modules/panels/smallwindows.lua")
DFUI.Tweaks.Login=old
DFUI.tempDB.Ui.enabled=true
login()
assert(bg.dfSmallMenu)
local who,party,near,inspected="Tinypala",false,true
local target=read(stock.."/TargetFrame.lua")
local _,_,init=string.find(target,"(function TargetFrameDropDown_Initialize%(%)%s.-\nend)")
assert(loadstring(assert(init)))()
d.displayMode="MENU" d.initialize=TargetFrameDropDown_Initialize
GRAY_FONT_COLOR={r=.5,g=.5,b=.5}
HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1}
NORMAL_FONT_COLOR=HIGHLIGHT_FONT_COLOR
strsub=string.sub strlen=string.len
GameTooltip=CreateFrame("Frame")
GameTooltip_AddNewbieTip=noop PlaySound=noop
function GetScreenWidth() return UIParent:GetWidth() end
function GetCVar(key) if key=="useUiScale" then return "1" end return tostring(UIParent:GetScale()) end
function UnitName(unit) if unit=="target" then return who end return unit end
function UnitInParty() return party end
function GetNumPartyMembers() if party then return 2 end return 0 end
function GetNumRaidMembers() return 0 end
function GetLootMethod() return "group" end
function GetLootThreshold() return 2 end
function CheckInteractDistance(unit,dist) return dist~=1 or near end
function InspectUnit(unit) inspected=UnitName(unit) end
local function yes() return true end
UnitIsPlayer=yes UnitCanCooperate=yes UnitIsConnected=yes HasFullControl=yes
IsPartyLeader=UnitInParty IsRaidOfficer=noop IsGuildLeader=noop GetRaidRosterInfo=noop
UnitIsUnit=noop UnitInRaid=noop UnitIsDeadOrGhost=noop UnitIsDead=noop GetRaidTargetIndex=noop
PetCanBeAbandoned=noop PetCanBeRenamed=noop
local captions={WHISPER="悄悄话",INSPECT="观察",INVITE="邀请",TRADE="交易",FOLLOW="跟随",DUEL="决斗",
    REPORT="报告",IGNORE="屏蔽玩家",CANCEL="取消"}
for key,button in pairs(UnitPopupButtons) do button.text=captions[key] or key end
local focused
DFUI.Focus={}
function DFUI.Focus:HasFocus() return focused end
function DFUI.Focus:SetFocusUnit(unit) focused=UnitName(unit) end
function DFUI.Focus:ClearFocus() focused=nil end
UnitExists=yes UnitPlayerOrPetInParty=UnitInParty UnitPlayerOrPetInRaid=noop
local focus=read("modules/unit/focus.lua")
local start=assert(string.find(focus,"local function MenuHas(",1,true))
local stop=assert(string.find(focus,"function DFUI.ShowFocusPreview(",start,true))
local install=assert(loadstring(string.sub(focus,start,stop-1)))
setfenv(install,DFUI:GetEnv())
install()
assert(UnitPopupButtons.DFUI_SET_FOCUS.text==DFUI.L("设置焦点"))
assert(UnitPopupButtons.DFUI_CLEAR_FOCUS.text==DFUI.L("取消焦点"))
local hide=UnitPopup_HideButtons
function UnitPopup_HideButtons()
    hide()
    for i,k in ipairs(UnitPopupMenus[d.which]) do
        if k=="MOVE" or k=="MOVE_RESET" then UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL][i]=0 end
    end
end
local function open()
    this=d
    ToggleDropDownMenu(1,nil,d,"TargetFrame",120,10)
    assert(list:IsShown() and list.numButtons>5 and bg.dfSmallMenu.x==-3)
    if corner then assert(list.anchorPoint=="BOTTOMRIGHT") end
    local row,occupied={},{}
    for i=1,list.numButtons do
        local id="DropDownList1Button"..i
        local b,t,hi=_G[id],_G[id.."NormalText"],_G[id.."Highlight"]
        assert(b.x==8 and b.width==list.width-16 and t.x==8)
        assert(t:GetStringWidth()+16+(b.hasArrow and 20 or 0)<=b.width)
        for k=1,b.height do
            assert(not occupied[b.y-k])
            occupied[b.y-k]=true
        end
        assert(-b.y+b.height<=list.height-10 and b:GetID()==i)
        assert(hi.layer=="HIGHLIGHT" and string.find(hi.path,"136810.tga",1,true))
        row[b.value]=b
    end
    assert(row[who].y>row.DFUI_SET_FOCUS.y and row.DFUI_SET_FOCUS.y>row.WHISPER.y)
    assert(row.WHISPER.y>row.INSPECT.y and row.DUEL.y>row.REPORT.y+16)
    assert(row.CANCEL.y==-list.height+10+row.CANCEL.height)
    local titles,lines=0,0
    for _,item in ipairs(made) do
        if item.parent==bg and item:IsShown() then
            if item.kind=="FontString" then
                assert(item.x==16 and item:GetStringWidth()+32<=list.width)
                titles=titles+1
            elseif item.path and string.find(item.path,"918860.tga",1,true) then
                assert(item.width==list.width-28 and item.height==8)
                lines=lines+1
            end
        end
    end
    assert(titles==2 and lines==2)
    return row
end
local function check()
    local row=open()
    assert(row.INVITE.y>row.WHISPER.y)
    local b=row.INSPECT
    local hi=_G[b:GetName().."Highlight"]
    call(b,"OnEnter") assert(hi:IsShown())
    call(b,"OnLeave") assert(not hi:IsShown())
    near=false UnitPopup_OnUpdate(.1)
    assert(b.disabled and not row.WHISPER.disabled and not row.INVITE.disabled)
    near=true UnitPopup_OnUpdate(.1)
    assert(not b.disabled)
    this=b inspected=nil UIDropDownMenuButton_OnClick()
    assert(inspected==who and not list:IsShown() and bg.dfSmallMenu.x==-7)
    assert(hi.layer=="BACKGROUND" and not hi:IsShown() and b.x==15 and b.height==16)
    assert(list.width==list.maxWidth+15 and list.height==list.numButtons*16+30)
    row=open()
    assert(not row.DFUI_CLEAR_FOCUS)
    this=row.DFUI_SET_FOCUS UIDropDownMenuButton_OnClick()
    assert(focused==who)
    party=true who="Longplayername" corner=true
    row=open()
    assert(row.RAID_TARGET_ICON.hasArrow and not row.INVITE)
    call(row.RAID_TARGET_ICON,"OnEnter")
    assert(DropDownList2:IsShown() and DropDownList2Button1.height==16)
    CloseDropDownMenus()
    row=open()
    this=row.DFUI_CLEAR_FOCUS UIDropDownMenuButton_OnClick()
    assert(not focused)
    who="Tinypala" party=false corner=false
end
function UIParent:GetWidth() return 1366 end
check()
local count=table.getn(made)
dofile("tests/panel_matrix.lua")(log,"target-menu",check)
assert(table.getn(made)==count)
local other=CreateFrame("Frame","UnrelatedMenu")
function other.initialize() UIDropDownMenu_AddButton({text="Other",notCheckable=1}) end
ToggleDropDownMenu(1,nil,other,"TargetFrame",120,10)
assert(list.numButtons==1 and list.height==46 and DropDownList1Button1.x==15)
assert(DropDownList1Button1NormalText.x==0 and DropDownList1Button1Highlight.layer=="BACKGROUND")
for _,item in ipairs(made) do
    if item.parent==bg and (item.kind=="FontString" or (item.path and string.find(item.path,"918860.tga",1,true))) then
        assert(not item:IsShown())
    end
end
log("PASS: native target popup",GetLocale(),DFUI_TEST_TOC)
