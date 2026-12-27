-- Lua 5.0.3, tests/ui_trainer.lua <locale> <Blizzard_TrainerUI.lua> [UIPanelTemplates.lua] [MoneyFrame.lua] [toc] [metrics.lua]
local log=print
DFUI_TEST_TOC=arg[5]
if arg[4]=="-" then arg[4]=nil end -- TOC-only run with the built-in money fixture
local f=assert(io.open("tests/ui_interaction.lua","r"))
local source=f:read("*a")
f:close()
local prefix=string.sub(source,1,assert(string.find(source,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
function DFUI:ReportError(context,err) error(context..": "..tostring(err),2) end
local makeFont=UIParent.CreateFontString
local metrics=arg[6] and dofile(arg[6])
local function width(text,size)
    if not metrics then
        local _,length=string.gsub(text,"[^\128-\191]","")
        return length*8
    end
    local w=0
    for ch in string.gfind(text,"[%z\001-\127\194-\244][\128-\191]*") do
        w=w+assert(metrics[ch],"missing test glyph: "..ch)
    end
    return w*size
end
function UIParent:CreateFontString()
    local fs=makeFont(self)
    function fs:GetStringWidth()
        return width(self:GetText(),self.fontSize or 13)
    end
    return fs
end
UIPanelWindows,StaticPopupDialogs={},{}
function TEXT(value) return value end
PROFESSION_CONFIRMATION1,PARENS_TEMPLATE="%s","(%s)"
TRAINER_REQ_SKILL_RANK,TRAINER_REQ_SKILL_RANK_RED,REQUIRES_LABEL="%s (|cffffffff%d|r)","%s %d","Requires"
TRAINER_REQ_LEVEL,TRAINER_REQ_LEVEL_RED,TRAINER_REQ_ABILITY,TRAINER_REQ_ABILITY_RED="level %d","level %d","%s","%s"
TRAINER_PET_LEVEL,TRAINER_PET_LEVEL_RED,TRAINER_PET_SPELL_LABEL="pet %d","pet %d"," pet"
dofile(assert(arg[2]))
NORMAL_FONT_COLOR,GRAY_FONT_COLOR,HIGHLIGHT_FONT_COLOR={r=1,g=.82,b=0},{r=.6,g=.6,b=.6},{r=1,g=1,b=1}
AVAILABLE,UNAVAILABLE,USED,ALL="Available","Unavailable","Learned","All"
ERR_NOT_ENOUGH_MONEY,LEVEL_UP_SKILL_POINTS_P1="Not enough money","Free professions: %d"
if metrics and metrics.strings then
    for k,v in pairs(metrics.strings) do setglobal(k,v) end
end
SetPortraitTexture=noop
function UIDropDownMenu_SetWidth(w,d) d:SetWidth(w+50) end
local popup,bought
function StaticPopup_Visible(name) return popup==name end
function StaticPopup_Show(name) popup=name end
function StaticPopup_Hide(name) if popup==name then popup=nil end end
function BuyTrainerService(id) assert(not bought) bought=id end -- record the native target only
local trade,total,selected,cash=true,14,2,162157
local profession=({zhCN="炼金术",zhTW="鍊金術",enUS="Alchemy",deDE="Alchemie",frFR="Alchimie",
    esES="Alquimia",ruRU="Алхимия",koKR="연금술"})[GetLocale()]
local long=string.rep(profession,12)
local name,rank,kind,cost={}, {}, {}, {}
local closed={}
local folded,cp2,progress,goblin,tooltipLines=false,0,150,false,2
local focus,readSkills=nil,0
function GetMouseFocus() return focus end
name[1],kind[1]=profession,"header"
name[2],rank[2],cost[2]="次级法力药水","Rank 2",10203
name[3],rank[3],kind[3],cost[3]=long,"Rank 3","unavailable",99887766
name[4],kind[4],cost[4]="火焰之油","used",cash
name[5],cost[5]="防御药剂",0
name[6],cost[6]="火力药剂",270000
local function checkId(i) assert(i and i>0 and i<=total,"bad service ID "..tostring(i)) end
function GetTrainerGreetingText() return long end
function IsTradeskillTrainer() return trade end
function GetTrainerSelectionIndex() return selected end
function SelectTrainerService(i) checkId(i) selected=i end
function GetNumTrainerServices() return total end
function GetTrainerServiceInfo(i)
    checkId(i)
    if goblin and (i==2 or i==3) then return i==2 and "地精龙枪" or "地精火箭头盔","","available" end
    return name[i] or "Skill"..i,rank[i] or "",kind[i] or "available",kind[i]=="header" and not folded and not closed[i]
end
function GetTrainerServiceIcon(i) checkId(i) return goblin and "Interface\\Icons\\Temp" or "icon"..i end
function GetTrainerServiceSkillLine(i) checkId(i) readSkills=readSkills+1 return trade and "Alchemy" or nil end
function GetNumSkillLines() return 2 end
function GetSkillLineInfo(i)
    if i==1 then return "Professions",1,1 end
    return profession,nil,nil,progress,nil,5,300
end
function GetTrainerServiceSkillReq(i)
    if goblin and (i==2 or i==5) then return "工程学",240,1 end
    if i==3 then return "锻造",10,nil end
end
function GetTrainerServiceDescription(i) checkId(i) return "Description "..i end
function GetTrainerServiceLevelReq(i) return i==7 and 61 or 1 end
function GetTrainerServiceNumAbilityReq(i) return i==7 and 1 or 0 end
function GetTrainerServiceAbilityReq(i) assert(i==7) return "Ability",nil end
function GetTrainerServiceStepReq(i) if i==7 then return "Artisan",1 end end
function IsTrainerServiceLearnSpell(i) if i==7 then return 1,1 end end
function GetTrainerServiceCost(i)
    checkId(i)
    assert(kind[i]~="header")
    return cost[i] or 50,0,i==2 and cp2 or 0
end
function GetMoney() return cash end
local slotCount=1
function UnitCharacterPoints() return 0,slotCount end
function GetCursorMoney() return 0 end
function GetPlayerTradeMoney() return 0 end
function ExpandTrainerSkillLine() folded=false total=14 end
function CollapseTrainerSkillLine() folded=true total=1 end
local filter,booleanFilter
function UIDropDownMenuButton_GetChecked() return filter end
function GetTrainerServiceTypeFilter(key)
    if key=="used" then return filter end
    return true
end
function SetTrainerServiceTypeFilter(key,state)
    if key=="used" then
        if booleanFilter then filter=state and true or false
        else filter=state==1 end
    end
end
strupper=string.upper
function FauxScrollFrame_GetOffset(s) return s.offset or 0 end
function FauxScrollFrame_SetOffset(s,v) s.offset=v end
function FauxScrollFrame_Update(s,n,vis,step)
    local bar=ClassTrainerListScrollFrameScrollBar
    bar:SetMinMaxValues(0,math.max(n-vis,0)*step)
    bar:SetValueStep(step)
    if n>vis then s:Show() else s:Hide() end
end
function FauxScrollFrame_OnVerticalScroll(height,fn) this.offset=floor(arg1/height+.5) fn() end
if arg[3] then
    local file=assert(io.open(arg[3],"r"))
    local code=file:read("*a")
    file:close()
    local start=assert(string.find(code,"function FauxScrollFrame_Update(",1,true))
    local finish=assert(string.find(code,"function ScrollFrame_OnLoad(",start,true))
    assert(loadstring(string.sub(code,start,finish-1)))()
end
if arg[4] then
    dofile(arg[4])
else
    function SmallMoneyFrame_OnLoad() this.moneyType="PLAYER" end
    function MoneyFrame_SetType(t) this.moneyType=t end
    function MoneyFrame_Update(key,v)
        local m=getglobal(key)
        m.staticMoney=v
        m:SetWidth(v>=10000 and 110 or 38)
    end
    function SetMoneyFrameColor(key,r,g,b) getglobal(key.."GoldButton"):SetTextColor(r,g,b) end
end

local create=CreateFrame
function CreateFrame(cls,key,parent,template)
    local obj=create(cls,key,parent,template)
    function obj:SetTextColor(r,g,b) self.red,self.green,self.blue=r,g,b end
    function obj:GetTextColor() return self.red,self.green,self.blue end
    function obj:SetNormalTexture(path) self.normalPath=path end
    function obj:SetHighlightTexture(path) self.highlightPath=path end
    function obj:GetRegions() return unpack(self.regions or {}) end
    function obj:CreateTexture(_,layer)
        local tex=CreateFrame("Texture",nil,self)
        self.regions=self.regions or {}
        table.insert(self.regions,tex)
        tex.layer=layer
        function tex:GetObjectType() return "Texture" end
        function tex:GetTexture() return self.path end
        function tex:SetTexture(path) self.path=path end
        function tex:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
        function tex:SetAllPoints(o) self.cover=o end
        function tex:SetBlendMode(mode) self.blend=mode end
        function tex:SetAlpha(a) self.opacity=a end
        function tex:SetDesaturated(v) self.gray=v end
        function tex:SetVertexColor(r,g,b) self.tint={r,g,b} end
        return tex
    end
    if template=="SmallMoneyFrameTemplate" then
        for _,coin in ipairs({"Gold","Silver","Copper"}) do
            local b=CreateFrame("Button",key..coin.."Button",obj)
            function b:GetTextWidth() return width(tostring(self:GetText()),12) end
            function b:EnableMouse(v) self.mouse=v end
        end
        local old=this
        this=obj
        SmallMoneyFrame_OnLoad()
        obj:SetScript("OnShow",MoneyFrame_UpdateMoney or noop)
        obj:SetScript("OnEvent",MoneyFrame_OnEvent or noop)
        this=old
        local show=obj.Show
        function obj:Show()
            local hidden=self.hidden
            show(self)
            if hidden and self:IsVisible() then
                local old=this
                this=self
                self:GetScript("OnShow")()
                this=old
            end
        end
    end
    return obj
end
-- Exercise both the Blizzard load-on-demand event and a pre-loaded trainer.
local loader
if DFUI_TEST_TOC=="Dragonflight-Fix.toc" then
    local first=table.getn(frames)+1
    run("Trainer")
    local count=table.getn(frames)
    run("Trainer")
    assert(table.getn(frames)==count,"loader duplicated before trainer became available")
    for index=first,count do
        local candidate=frames[index]
        if rawget(candidate,"ADDON_LOADED") then
            assert(not loader,"duplicate trainer loader")
            loader=candidate
        end
    end
    assert(loader and loader:GetScript("OnEvent"))
end
local frame=dofile("tests/trainer_fixture.lua")
this=frame
ClassTrainerFrame_OnLoad()
this=nil
frame:SetScript("OnShow",function()
    SetTrainerServiceTypeFilter("available",TRAINER_FILTER_AVAILABLE)
    SetTrainerServiceTypeFilter("unavailable",TRAINER_FILTER_UNAVAILABLE)
    SetTrainerServiceTypeFilter("used",TRAINER_FILTER_USED)
end)
local scroll,bar=ClassTrainerListScrollFrame,ClassTrainerListScrollFrameScrollBar
local train=ClassTrainerTrainButton
function train:IsEnabled() return self.disabled and 0 or 1 end
local a,b,c,d,e=ClassTrainerSkill1,ClassTrainerSkill2,ClassTrainerSkill3,ClassTrainerSkill4,ClassTrainerSkill5
local function sync(v)
    local old,previous=this,arg1
    this,arg1=scroll,v
    FauxScrollFrame_OnVerticalScroll(CLASS_TRAINER_SKILL_HEIGHT,ClassTrainerFrame_Update)
    this,arg1=old,previous
end
function bar:SetValue(v)
    if self.value==v then return end
    self.value=v
    if self.step then sync(v) end
end
local tt=CreateFrame("GameTooltip","GameTooltip")
function tt:SetOwner(o) self.owner=o end
function tt:IsOwned(o) return self.owner==o end
function tt:ClearLines() self.lines={} end
function tt:SetTrainerService(id)
    checkId(id)
    self.id=id
    for i=1,tooltipLines do table.insert(self.lines,"native "..i) end
end
function tt:NumLines() return table.getn(self.lines) end
function tt:AddLine(line) table.insert(self.lines,line) end
function tt:SetText(line) self.lines={line} end
function tt:Hide() self.owner=nil self.hidden=true end
local function fire(ev)
    event=ev
    call(frame,"OnEvent")
    event=nil
end
local function click(button) call(button,"OnClick","LeftButton") end
local function selectRow(button)
    click(button)
    assert(selected==button:GetID() and frame.selectedService==selected)
    assert(button.dfTrainer.selected:IsShown() and not button.dfTrainer.hover:IsShown())
    assert(ClassTrainerSkillHighlightFrame:IsShown() and not ClassTrainerDetailScrollFrame:IsVisible())
    assert(ClassTrainerSkillHighlightFrame.width==button.width,"selection wider than indented row")
end
local function verifyToggle(expanded)
    local all=ClassTrainerCollapseAllButton
    local icon,glow=all:GetRegions()
    assert(all.normalPath=="" and all.highlightPath=="","stock collapse-all graphics returned")
    assert(icon and glow and icon.layer=="ARTWORK" and glow.layer=="HIGHLIGHT" and glow.blend=="ADD")
    assert(icon.path==a.dfTrainer.arrow.path and glow.path==icon.path and glow.cover==icon)
    assert(icon.width==22 and icon.height==16 and icon.width==a.dfTrainer.arrow.width and icon.height==a.dfTrainer.arrow.height)
    assert(string.find(icon.path,expanded and "collapse.tga" or "expand.tga",1,true))
    assert(all.height==25 and all.width>=icon.width)
    if DFUI_TrainerRank:IsShown() then
        assert(all:GetText()=="" and ClassTrainerExpandButtonFrame.x+all.width<=DFUI_TrainerRank.x)
    else
        local label=all:GetFontString()
        assert(label.height>=label.fontSize and all:GetText()==ALL and label.x>=icon.width)
        assert(label.x+DFUI.MeasureWidth(ALL,label)<=all.width)
    end
end
if loader then
    event="ADDON_LOADED"
    call(loader,"OnEvent","Blizzard_TrainerUI")
    event=nil
    assert(not rawget(loader,"ADDON_LOADED"))
else run("Trainer") end
function ShowUIPanel(panel)
    local visible=panel:IsVisible()
    panel:Show()
    if not visible then call(panel,"OnShow") end
end
UpdateMicroButtons=noop
ClassTrainerFrame_Show()
assert(DFUI_TrainerBg.width==338 and DFUI_TrainerBg.height==424)
assert(not ClassTrainerDetailScrollFrame:IsShown() and not DFUI_TrainerDetailInset)
assert(not ClassTrainerCancelButton:IsShown() and train:IsShown())
assert(ClassTrainerMoneyFrame.anchorTarget==DFUI_TrainerBg and train.anchorTarget==DFUI_TrainerBg)
assert(scroll.x==9 and scroll.y==-65 and scroll.width==302 and scroll.height==330)
assert(train.width==90 and train.x==-4 and train.y==3 and ClassTrainerMoneyFrame.y==14)
assert(DFUI_TrainerRank.height==18 and DFUI_TrainerRank.x+DFUI_TrainerRank.width<=338+6-140+16)
assert(not ClassTrainerGreetingText:IsShown() and ClassTrainerGreetingText:GetText()==long)
do
    local portrait
    for _,v in ipairs(frames) do
        if v.parent==frame and v.anchorTarget==ClassTrainerFramePortrait and v:GetScript("OnEnter") then portrait=v end
    end
    call(assert(portrait),"OnEnter")
    assert(tt:IsOwned(portrait) and tt.lines[1]==long and selected==2)
    call(portrait,"OnLeave")
    assert(not tt:IsShown())
end
assert(DFUI_TrainerRank:IsShown() and DFUI_TrainerRank.value==150 and ClassTrainerExpandButtonFrame:IsShown())
assert(a.dfTrainer.header[1]:IsShown() and not a.dfTrainer.icon:IsShown() and a.height==25)
assert(string.find(a.dfTrainer.header[2].path,"hdr_mid.tga",1,true))
assert(string.find(a.dfTrainer.arrow.path,"collapse.tga",1,true))
assert(a.dfTrainer.arrow.x==-10 and a.dfTrainer.arrowGlow.path==a.dfTrainer.arrow.path)
assert(a.dfTrainer.arrowGlow.layer=="HIGHLIGHT" and not a.dfTrainer.hover:IsShown() and not a.dfTrainer.selected:IsShown())
verifyToggle(true)
assert(a.x==0 and a.width==298 and b.x==10 and b.width==288)
assert(b.y==-28 and ClassTrainerSkill7.y==-278 and ClassTrainerSkill7.height==47)
assert(d.dfTrainer.state.red==DFUI.Typography.light[1] and d.dfTrainer.state.green==d.dfTrainer.state.red)
assert(b.dfTrainer.icon.width==36 and b.dfTrainer.icon.height==36 and b.dfTrainer.icon.path=="icon2")
assert(b.dfTrainer.bg.uv[3]==337/512 and b.dfTrainer.hover.uv[3]==386/512 and b.dfTrainer.selected.uv[3]==435/512)
assert(b.dfTrainer.money.moneyType=="STATIC" and b.dfTrainer.money.staticMoney==10203)
assert(b.dfTrainer.money:IsShown() and not b.dfTrainer.header[1]:IsShown())
assert(not d.dfTrainer.money:IsShown() and d.dfTrainer.state:GetText()==USED)
assert(not e.dfTrainer.money:IsShown() and e.dfTrainer.state:GetText()==AVAILABLE)
assert(c.dfTrainer.icon.gray and c.dfTrainer.cut and c:GetText()~=long)
assert(c.dfTrainer.bg.tint[1]==.55 and b.dfTrainer.bg.tint[1]==1)
assert(c.dfTrainer.note==REQUIRES_LABEL.." 锻造 (10)" and c.dfTrainer.state.green<.5)
local petText=string.gsub(format(TRAINER_PET_LEVEL,61),"|c%x%x%x%x%x%x%x%x","")
assert(ClassTrainerSkill7.dfTrainer.note==REQUIRES_LABEL.." "..string.gsub(petText,"|r","")..", Ability, Artisan")
assert(DFUI_TrainerPrice6GoldButton.green<.5)
assert(DFUI_TrainerPrice2GoldButton.green==1)
if arg[4] then
    assert(DFUI_TrainerPrice2GoldButton:GetText()==1 and DFUI_TrainerPrice2SilverButton:GetText()==2)
    assert(DFUI_TrainerPrice2CopperButton:GetText()==3 and not DFUI_TrainerPrice2GoldButton.mouse)
end
log("PASS: native trainer atlas, profession progress, compact headers, fixed coins and used/free price suppression")

selectRow(b)
local reads=readSkills
-- The native tooltip sometimes already contains the requirements and description.
GameTooltipTextLeft1=CreateFrame("FontString")
GameTooltipTextLeft2=CreateFrame("FontString")
GameTooltipTextLeft1:SetText("|cffffffff"..b.dfTrainer.note.."|r")
GameTooltipTextLeft2:SetText(GetTrainerServiceDescription(2))
call(b,"OnEnter")
assert(tt.id==2 and tt:NumLines()==2 and selected==2)
call(b,"OnLeave")
local r,g,bColor=DFUI.Typography.Color("rowSub")
assert(ClassTrainerSkill2SubText.red==r and ClassTrainerSkill2SubText.green==g and ClassTrainerSkill2SubText.blue==bColor,
    "native OnLeave changed rank text colour")
GameTooltipTextLeft1:SetText(REQUIRES_LABEL.." "..format(TRAINER_REQ_SKILL_RANK,"锻造",10))
GameTooltipTextLeft2:SetText(GetTrainerServiceDescription(3))
call(c,"OnEnter")
assert(tt.id==3 and tt:NumLines()==4 and tt.lines[3]==long..c.dfTrainer.suffix and tt.lines[4]==ERR_NOT_ENOUGH_MONEY,
    "expected native conditions, full title and money warning: "..table.concat(tt.lines," / "))
call(c,"OnLeave")
GameTooltipTextLeft1,GameTooltipTextLeft2=nil,nil
call(c,"OnEnter")
assert(tt:IsOwned(c) and tt.id==3 and selected==2 and not train.disabled)
assert(string.find(table.concat(tt.lines," "),long,1,true))
call(c,"OnMouseWheel",-1)
assert(a:GetID()==2 and tt.id==4 and tt:IsOwned(c) and selected==2 and frame.selectedService==2)
assert(c.dfTrainer.state:GetText()==USED and not c.dfTrainer.money:IsShown())
assert(a.x==10 and a.y==0 and a.width==288 and ClassTrainerSkill7.y==-282)
assert(c.dfTrainer.state.red==DFUI.Typography.light[1] and a.dfTrainer.state.red==DFUI.Typography.hint[1])
assert(not a.dfTrainer.header[1]:IsShown() and a.dfTrainer.icon.path=="icon2")
assert(not a.dfTrainer.arrowGlow:IsShown() and not a.dfTrainer.arrow:IsShown() and a.dfTrainer.selected:IsShown())
assert(b.dfTrainer.icon.gray and not a.dfTrainer.icon.gray)
assert(b.dfTrainer.bg.tint[1]==.55 and a.dfTrainer.bg.tint[1]==1)
assert(readSkills==reads,"scroll must not rescan trainer skill lines")
call(c,"OnLeave")
assert(not tt:IsShown())
call(b,"OnEnter")
tt:SetOwner(train)
call(b,"OnLeave")
assert(tt:IsOwned(train),"left a row and hid another owner's tooltip")
tt:Hide()
call(a,"OnMouseWheel",1)
focus=a
call(a,"OnEnter")
assert(not tt:IsShown())
call(a,"OnMouseWheel",-1)
assert(tt:IsOwned(a) and tt.id==2 and selected==2)
call(a,"OnMouseWheel",1)
assert(not tt:IsShown())
call(a,"OnLeave")
focus=nil
tooltipLines=0
call(e,"OnEnter")
assert(tt.id==5 and tt.lines[1]==name[5] and tt.lines[3]=="Description 5" and selected==2)
call(e,"OnLeave")
tooltipLines=2
local priceRoom=b:GetFontString().width
cost[2]=0
ClassTrainerFrame_Update()
assert(not b.dfTrainer.money:IsShown() and b:GetFontString().width>priceRoom)
cost[2]=10203
ClassTrainerFrame_Update()
assert(b.dfTrainer.money:IsShown() and b:GetFontString().width==priceRoom)
local headerName=name[1]
name[1]=long
ClassTrainerFrame_Update()
call(a,"OnEnter")
assert(a.dfTrainer.cut and tt:IsOwned(a) and tt.lines[1]==long and selected==2)
call(a,"OnLeave")
name[1]=headerName
ClassTrainerFrame_Update()
selectRow(d)
assert(train.disabled and not d.dfTrainer.money:IsShown() and not ClassTrainerDetailMoneyFrame:IsVisible())
selectRow(c)
assert(train.disabled)
selectRow(b)
cash=500
fire("PLAYER_MONEY")
assert(train.disabled and DFUI_TrainerPrice2GoldButton.green<.5 and b.dfTrainer.money.staticMoney==10203)
call(b,"OnEnter")
assert(string.find(table.concat(tt.lines," "),ERR_NOT_ENOUGH_MONEY,1,true))
call(b,"OnLeave")
cash=162157
fire("PLAYER_MONEY")
assert(not train.disabled and DFUI_TrainerPrice2GoldButton.green==1 and b.dfTrainer.money.staticMoney==10203)
cost[2]=cash
ClassTrainerFrame_Update()
assert(b.dfTrainer.money:IsShown() and b.dfTrainer.money.staticMoney==cash and train.disabled)
selectRow(b)
assert(not train.disabled)
kind[2]="used"
fire("TRAINER_UPDATE")
assert(not b.dfTrainer.money:IsShown() and b.dfTrainer.money.staticMoney==0 and train.disabled)
kind[2],cost[2]=nil,10203
fire("TRAINER_UPDATE")
assert(not train.disabled and b.dfTrainer.money.staticMoney==10203)
local option=CreateFrame("Button")
option.value="used"
option:SetScript("OnClick",ClassTrainerFrameFilterDropDown_OnClick)
click(option)
assert(filter and train.disabled and not frame.selectedService and not b.dfTrainer.selected:IsShown())
selected=4
fire("TRAINER_UPDATE")
assert(d.dfTrainer.selected:IsShown() and not d.dfTrainer.money:IsShown() and train.disabled)
click(option)
assert(not filter and not frame.selectedService)
booleanFilter=true
call(frame,"OnShow")
assert(not filter,"show: numeric zero enabled the used filter")
click(option)
assert(filter and TRAINER_FILTER_USED==1)
click(option)
assert(not filter and TRAINER_FILTER_USED==0,"click: numeric zero enabled the used filter")
booleanFilter=false
log("PASS: equal balance/price, paid to learned and back, filter reroutes selection without a stale purchase")
selectRow(e)
assert(not train.disabled and not e.dfTrainer.money:IsShown())
cost[5]=999999
ClassTrainerFrame_Update()
assert(train.disabled and e.dfTrainer.money:IsShown() and DFUI_TrainerPrice5GoldButton.green<.5)
cost[5]=0
ClassTrainerFrame_Update()
assert(not e.dfTrainer.money:IsShown())
log("PASS: hovered service follows recycled row without selecting it, ability/step requirements, live affordability")

cp2=1
selectRow(b)
slotCount=0
fire("CHARACTER_POINTS_CHANGED")
assert(train.disabled and b.dfTrainer.state.green<.5 and b.dfTrainer.icon.gray)
call(b,"OnEnter")
assert(string.find(table.concat(tt.lines," "),format(LEVEL_UP_SKILL_POINTS_P1,0),1,true))
call(b,"OnLeave")
click(train)
assert(not bought and not popup)
slotCount=1
fire("CHARACTER_POINTS_CHANGED")
selectRow(b)
assert(not train.disabled and not b.dfTrainer.icon.gray)
train:Disable()
click(train)
assert(not bought and not popup,"disabled native row accepted")
local function accept() StaticPopupDialogs.CONFIRM_PROFESSION.OnAccept() end
for _,what in ipairs({"name","price","points","cash","cancel"}) do
    selectRow(b)
    click(train)
    assert(popup=="CONFIRM_PROFESSION" and not bought)
    local oldName,oldPrice,oldCash=name[2],cost[2],cash
    if what=="name" then name[2]="Replacement service"
    elseif what=="price" then cost[2]=cost[2]+1
    elseif what=="points" then slotCount=0
    elseif what=="cash" then cash=1
    else StaticPopup_Hide("CONFIRM_PROFESSION") end
    accept()
    assert(not bought,"stale professional confirmation: "..what)
    assert(not popup)
    name[2],cost[2],cash,slotCount=oldName,oldPrice,oldCash,1
    ClassTrainerFrame_Update()
end
log("PASS: confirmation verifies actual service, live cost, money, slots and popup visibility")
selectRow(b)
click(train)
assert(popup=="CONFIRM_PROFESSION" and not bought)
click(a)
assert(not popup and train.disabled and not frame.selectedService and not ClassTrainerSkillHighlightFrame:IsShown())
assert(total==1 and a:IsShown() and not b:IsShown() and string.find(a.dfTrainer.arrow.path,"expand.tga",1,true))
verifyToggle(false)
assert(a.dfTrainer.arrowGlow:IsShown() and a.dfTrainer.arrowGlow.path==a.dfTrainer.arrow.path)
fire("TRAINER_UPDATE")
assert(total==1 and folded and train.disabled)
total=2
kind[2]="header"
fire("TRAINER_UPDATE")
assert(total==2 and folded and train.disabled)
total=1
kind[2]=nil
click(a)
assert(total==14 and train.disabled and b:IsShown())
selectRow(b)
click(train)
assert(popup=="CONFIRM_PROFESSION")
accept()
assert(bought==2 and train.disabled and not frame.selectedService)
accept()
click(train)
assert(bought==2 and train.disabled)
bought,popup=nil,nil
cp2=0
selectRow(b)
call(train,"OnMouseDown","LeftButton")
selectRow(e)
click(train)
assert(not bought)
call(b,"OnMouseDown","LeftButton")
call(b,"OnMouseWheel",-1)
click(b)
assert(selected==5 and not bought)
call(b,"OnMouseWheel",1)
selectRow(b)
name[2]="replacement"
click(train)
assert(train.disabled and not bought and not frame.selectedService)
name[2]="次级法力药水"
selectRow(e)
call(c,"OnEnter")
click(ClassTrainerCollapseAllButton)
ClassTrainerFrame_Update()
assert(total==1 and not tt:IsShown() and train.disabled and not frame.selectedService)
verifyToggle(false)
call(ClassTrainerCollapseAllButton,"OnEnter")
assert(tt:IsOwned(ClassTrainerCollapseAllButton) and tt.lines[1]==DFUI.L("展开全部"))
click(ClassTrainerCollapseAllButton)
ClassTrainerFrame_Update()
verifyToggle(true)
assert(tt:IsOwned(ClassTrainerCollapseAllButton) and tt.lines[1]==DFUI.L("折叠全部"))
call(ClassTrainerCollapseAllButton,"OnLeave")
assert(not tt:IsShown())
selectRow(b)
click(train)
assert(bought==2 and train.disabled and not frame.selectedService)
click(train)
assert(bought==2 and train.disabled)
bought=nil
log("PASS: native skill purchase and profession confirmation targets, collapse and stale press cancellation")

local function verifyPage()
    assert(CLASS_TRAINER_SKILL_HEIGHT==47 and CLASS_TRAINER_SKILLS_DISPLAYED>=7)
    assert(scroll.height==330 and not ClassTrainerDetailScrollFrame:IsShown())
    local height,grouped=0,false
    local offset=FauxScrollFrame_GetOffset(scroll)
    for id=1,offset do if kind[id]=="header" then grouped=true end end
    for i=1,11 do
        local row=getglobal("ClassTrainerSkill"..i)
        local id=offset+i
        if i<=CLASS_TRAINER_SKILLS_DISPLAYED and id<=total then
            assert(row:IsShown() and row:GetID()==id)
            local gap=-row.y-height
            assert(row.anchorTarget==scroll and row.anchorPoint=="TOPLEFT" and row.relativePoint=="TOPLEFT")
            assert(gap>=0 and gap<=3 and (i>1 or gap==0),"overlap or unbounded row gap")
            if kind[id]=="header" then grouped=true end
            local left=grouped and kind[id]~="header" and 10 or 0
            -- FauxScrollFrame retains its previous max value after hiding.
            assert(row.x==left and row.x+row.width==(scroll:IsShown() and 298 or 318),"wrong group inset or price edge")
            height=-row.y+row.height
            assert(height<=330)
            if kind[id]~="header" then
                assert(row.height==47 and row.dfTrainer.icon.width==36 and row.dfTrainer.icon.height==36)
                local money=row.dfTrainer.money
                local bound=row.width-(money:IsShown() and money:GetWidth() or 8)
                local label=row:GetFontString()
                assert(label.x==48 and label.y==10 and label.x+label.width<=bound)
                assert(DFUI.MeasureWidth(row:GetText(),label)<=label.width)
                local state=row.dfTrainer.state
                assert(state.x+DFUI.MeasureWidth(state:GetText(),state)<=row.width-8)
                local extra=getglobal(row:GetName().."SubText")
                if extra:IsShown() then assert(extra.x+DFUI.MeasureWidth(extra:GetText(),extra)<=bound) end
                assert(row.dfTrainer.state.y==-9)
            end
        else assert(not row:IsShown()) end
    end
end
for _,mode in ipairs({true,false}) do
    trade=mode
    total=14
    ClassTrainerFrame_Update()
    assert((DFUI_TrainerRank:IsShown() and true or false)==mode)
    assert(bar.max==7*47 and bar.step==47)
    for off=0,7 do
        sync(off*47)
        verifyPage()
        selectRow(ClassTrainerSkill7)
        assert(selected==off+7 and ClassTrainerSkill7.dfTrainer.icon.path=="icon"..selected)
    end
    call(ClassTrainerSkill6,"OnEnter")
    assert(tt.id==13 and frame.selectedService==14)
    click(train)
    assert(bought==14 and train.disabled,"hover changed the last-row training target")
    bought=nil
    call(ClassTrainerSkill6,"OnLeave")
    selectRow(ClassTrainerSkill7)
    total=10
    ClassTrainerFrame_Update()
    assert(a:GetID()==4 and ClassTrainerSkill7:GetID()==10 and train.disabled)
    total=3
    ClassTrainerFrame_Update()
    verifyPage()
    assert(a:GetID()==1 and not d:IsShown() and not ClassTrainerSkillHighlightFrame:IsShown())
    selectRow(b)
    assert(selected==2)
end
trade=true
kind[3],kind[5],kind[10],kind[11],kind[13]="header","header","header","header","header"
total=14
ClassTrainerFrame_Update()
assert(CLASS_TRAINER_SKILLS_DISPLAYED==8 and bar.max==6*47)
do
    local sb,up,down
    for _,f in ipairs(frames) do
        if f.parent==frame and rawget(f,"UpdateThumb") then sb=f end
    end
    assert(sb and sb:IsShown())
    local function checkContrast(part,mode)
        local regions={part:GetRegions()}
        assert(table.getn(regions)==6,"expected three original slices and three contrast layers")
        for i=1,3 do
            local original,extra=regions[i],regions[i+3]
            assert(extra.path==original.path and extra.cover==original and extra.blend==mode)
            assert(extra.opacity>=.4 and extra.opacity<=.7 and extra.layer=="OVERLAY")
        end
    end
    checkContrast(sb.thumb,"ADD")
    checkContrast(sb.track,"BLEND")
    call(sb.thumb,"OnEnter")
    assert(string.find(sb.thumb.regions[1].path,"-over",1,true))
    call(sb.thumb,"OnLeave")
    checkContrast(sb.thumb,"ADD")
    for _,f in ipairs(frames) do
        if f.parent==sb and f.kind=="Button" then
            if f.anchorPoint=="TOP" then up=f else down=f end
        end
    end
    function sb.track:GetTop() return 400 end
    function sb.track:GetBottom() return 100 end
    local oldCursor,y=GetCursorPosition,380
    function GetCursorPosition() return 50,y end
    ClassTrainerFrame_Update()
    local size=sb.thumb:GetHeight()
    click(down)
    assert(a:GetID()==2 and sb.lastOffset==1)
    assert(sb.thumb:GetHeight()==size,"thumb resized between mixed-height rows")
    click(up)
    assert(a:GetID()==1 and sb.lastOffset==0)
    for _,scale in ipairs({.8,1,1.5}) do
        sb.track:SetScale(scale)
        call(sb.thumb,"OnMouseDown","LeftButton")
        assert(string.find(sb.thumb.regions[1].path,"-down",1,true))
        y=y-(300-size)*scale
        call(sb.thumb,"OnUpdate")
        assert(sb.lastOffset==6 and ClassTrainerSkill8:GetID()==14)
        y=y+(300-size)*scale
        call(sb.thumb,"OnUpdate")
        call(sb.thumb,"OnMouseUp","LeftButton")
        assert(sb.lastOffset==0 and a:GetID()==1 and not sb.thumb.dragging)
    end
    GetCursorPosition=oldCursor
    checkContrast(sb.thumb,"ADD")
    checkContrast(sb.track,"BLEND")
    log("PASS: trainer-only three-slice contrast retains hover and drag art")
    log("PASS: stable mixed-height thumb and arrow travel at three scales")
end
for off=0,6 do
    sync(off*47)
    verifyPage()
end
assert(ClassTrainerSkill8:GetID()==14)
assert(b.dfTrainer.icon.path=="icon8" and not b.dfTrainer.arrow:IsShown())
kind[3],kind[5],kind[10],kind[11],kind[13]="unavailable",nil,nil,nil,nil
kind[1]="available"
total=7
ClassTrainerFrame_Update()
verifyPage()
assert(not ClassTrainerExpandButtonFrame:IsShown() and not scroll:IsShown())
assert(not a.dfTrainer.header[1]:IsShown() and a.dfTrainer.money:IsShown())
assert(a.x==0 and b.x==0 and b.width==318 and ClassTrainerSkill7.y==-282)
kind[1]="header"
goblin=true
ClassTrainerFrame_Update()
assert(b.dfTrainer.icon.path=="Interface\\Icons\\Spell_Fire_FlameBolt")
assert(c.dfTrainer.icon.path=="Interface\\Icons\\INV_Helmet_49")
assert(d.dfTrainer.icon.path=="Interface\\Icons\\INV_Misc_QuestionMark")
assert(e.dfTrainer.icon.path=="Interface\\Icons\\Trade_Engineering")
goblin=false
progress=0
fire("SKILL_LINES_CHANGED")
assert(not DFUI_TrainerRank:IsShown())
progress=150
log("PASS: native scroll travel, recycled mixed-height rows, last page, short and no-category lists")
-- 武神实机画面。分类在本页或已滚出页首时，子项右边界都不能移动。
do
    local names,ranks,kinds,prices,originalTotal=name,rank,kind,cost,total
    local oldCash,oldTrade=cash,trade
    trade,cash,total=false,2466556,17
    name={"武器","冲锋","撕裂","雷霆一击","断筋","英勇打击","撕裂"}
    rank,kind,cost={}, {"header"}, {}
    for id=2,7 do
        rank[id],kind[id],cost[id]=id<6 and "等级 1" or "等级 2","used",cash
    end
    ClassTrainerFrame_Show()
    verifyPage()
    verifyToggle(true)
    assert(a.height==25 and a.y==0 and b.y==-28 and -ClassTrainerSkill7.y+47==325)
    for id=2,7 do
        local row=getglobal("ClassTrainerSkill"..id)
        assert(row.x==10 and row.width==288 and row:GetText()==name[id])
        assert(not row.dfTrainer.cut and row.dfTrainer.state:GetText()==USED and not row.dfTrainer.money:IsShown())
        assert(row.dfTrainer.state.red==.8 and row.dfTrainer.state.green==.8 and row.dfTrainer.state.blue==.8)
        selectRow(row)
        assert(train.disabled)
    end
    sync(47)
    verifyPage()
    assert(a.x==10 and a.width==288 and ClassTrainerSkill7.y==-282)
    sync(0)
    kind[1],kind[4]="available","header"
    fire("TRAINER_UPDATE")
    verifyPage()
    assert(a.x==0 and c.x==0 and d.x==0 and e.x==10)
    sync(4*47)
    verifyPage()
    assert(a.x==10)
    kind[4]="used"
    fire("TRAINER_UPDATE")
    verifyPage()
    assert(a.x==0 and not ClassTrainerExpandButtonFrame:IsShown())
    sync(0)
    name,rank,kind,cost,total=names,ranks,kinds,prices,originalTotal
    trade,cash=oldTrade,oldCash
    ClassTrainerFrame_Show()
    log("PASS: warrior screenshot, six learned rows, 10-unit group inset, 5-unit remainder and same-count regrouping")
end
-- Recreate the five learnt recipes in the reported screenshot, including the wallet value.
do
    local names,ranks,kinds,prices,originalTotal=name,rank,kind,cost,total
    name={profession,"次级法力药水","强力巨魔之血药水","火焰之油","防御药剂","火力药剂"}
    rank,kind,cost,total={},{"header"},{},6
    for id=2,6 do kind[id],cost[id]="used",162157 end
    ClassTrainerFrame_Show()
    if arg[4] then
        call(ClassTrainerMoneyFrame,"OnShow")
        assert(ClassTrainerMoneyFrame.moneyType=="PLAYER" and ClassTrainerMoneyFrame.staticMoney==162157)
        assert(ClassTrainerMoneyFrameGoldButton:GetText()==16 and ClassTrainerMoneyFrameSilverButton:GetText()==21
            and ClassTrainerMoneyFrameCopperButton:GetText()==57)
    end
    for id=2,6 do
        local skill=getglobal("ClassTrainerSkill"..id)
        selectRow(skill)
        assert(skill:GetText()==name[id] and skill.dfTrainer.state:GetText()==USED)
        assert(train.disabled and not skill.dfTrainer.money:IsShown() and not ClassTrainerDetailMoneyFrame:IsVisible())
    end
    call(b,"OnEnter")
    kind[2],kind[3],cost[2],cost[3]="available","unavailable",20000,50000
    fire("TRAINER_UPDATE")
    assert(tt.id==2 and selected==6 and train.disabled)
    assert(b.dfTrainer.money.staticMoney==20000 and c.dfTrainer.money.staticMoney==50000)
    assert(not d.dfTrainer.money:IsShown())
    call(b,"OnLeave")
    selectRow(b)
    assert(not train.disabled)
    if arg[4] then
        cash=100
        event="PLAYER_MONEY"
        call(ClassTrainerMoneyFrame,"OnEvent")
        fire("PLAYER_MONEY")
        assert(ClassTrainerMoneyFrame.staticMoney==100 and b.dfTrainer.money.staticMoney==20000 and train.disabled)
        cash=162157
        event="PLAYER_MONEY"
        call(ClassTrainerMoneyFrame,"OnEvent")
        fire("PLAYER_MONEY")
        assert(ClassTrainerMoneyFrame.staticMoney==162157 and not train.disabled)
    end
    name[2],rank[2]=long,long
    for _,price in ipairs({1,100,10000,10001,10100,10101,2147483647,0}) do
        cost[2]=price
        ClassTrainerFrame_Update()
        verifyPage()
        assert(b.dfTrainer.money.staticMoney==price and b.dfTrainer.money:IsShown()==(price>0))
        if arg[4] and price>0 then
            local displayed=0
            for coin,units in pairs({Gold=10000,Silver=100,Copper=1}) do
                local region=getglobal("DFUI_TrainerPrice2"..coin.."Button")
                if region:IsShown() then displayed=displayed+region:GetText()*units end
            end
            assert(displayed==price and ClassTrainerMoneyFrame.staticMoney==cash)
        end
    end
    name,rank,kind,cost,total=names,ranks,kinds,prices,originalTotal
    ClassTrainerFrame_Update()
    log("PASS: five learned alchemy recipes, independent wallet 16/21/57 and eight denomination transitions")
end
dofile("tests/panel_matrix.lua")(log,"trainer",function(w,h)
    for _,mode in ipairs({true,false}) do
        trade=mode
        ClassTrainerFrame_Update()
        verifyPage()
        assert(a.y==0 and b.y==-28 and ClassTrainerSkill7.y==-278 and d.dfTrainer.state.red==DFUI.Typography.light[1])
        assert(not ClassTrainerDetailScrollFrame:IsVisible() and not DFUI_TrainerDetailInset)
        assert(not ClassTrainerCancelButton:IsShown() and ClassTrainerMoneyFrame:IsShown())
        selectRow(b)
        assert(b.width==308 and ClassTrainerSkillHighlightFrame.width==308)
        verifyToggle(true)
        assert(b.dfTrainer.money.staticMoney==10203 and not train.disabled)
        call(d,"OnEnter")
        assert(tt.id==4 and tt:IsShown() and selected==2 and not d.dfTrainer.money:IsShown())
        call(d,"OnLeave")
        selectRow(d)
        assert(train.disabled and not d.dfTrainer.money:IsShown())
        assert(DFUI_TrainerBg.width<=w and DFUI_TrainerBg.height<=h)
    end
end)
total,selected,scroll.offset,bar.value=0,0,nil,0
ClassTrainerFrame_Show()
assert(not a:IsShown() and not ClassTrainerSkillHighlightFrame:IsShown() and train.disabled)
assert(not DFUI_TrainerRank:IsShown() and not ClassTrainerExpandButtonFrame:IsShown())
assert(not bought and not popup)
total,selected,folded=1,0,true
ClassTrainerFrame_Show()
assert(total==1 and folded and not frame.selectedService and train.disabled)
total,kind[2]=2,"header"
ClassTrainerFrame_Show()
fire("TRAINER_UPDATE")
assert(total==2 and folded and not frame.selectedService and train.disabled)
verifyToggle(false)
total,closed[1],folded=3,true,false
fire("TRAINER_UPDATE")
verifyPage()
local allIcon=ClassTrainerCollapseAllButton:GetRegions()
assert(allIcon.path==b.dfTrainer.arrow.path and allIcon.path~=a.dfTrainer.arrow.path and not ClassTrainerCollapseAllButton.collapsed)
assert(c.x==10 and c.y==-50 and c.width==308 and a.x==0 and b.x==0)
closed[1]=nil
log("PASS: partial collapse, hover action and unchanged short-list spacing")
total,kind[1],kind[2],folded=1,"available",nil,false
ClassTrainerFrame_Show()
fire("TRAINER_UPDATE")
assert(selected==1 and frame.selectedService==1 and not train.disabled and a.dfTrainer.selected:IsShown())
assert(not ClassTrainerExpandButtonFrame:IsShown() and not bought)
total,kind[1]=14,"header"
log("PASS: initial selection preserves closed headers and handles a single ungrouped service")
ClassTrainerFrame_Show()
selectRow(b)
frame:Hide()
assert(not frame.selectedService and train.disabled)
local count=table.getn(frames)
run("Trainer")
assert(table.getn(frames)==count,"second module setup must not duplicate the skin")
log("PASS: trainer empty state, native availability and hover-only detail")
