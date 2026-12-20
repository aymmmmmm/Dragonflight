-- Lua 5.0.3, tests/ui_trainer.lua <locale> <Blizzard_TrainerUI.lua> [UIPanelTemplates.lua].
local log=print
local f=assert(io.open("tests/ui_interaction.lua","r"))
local source=f:read("*a")
f:close()
local prefix=string.sub(source,1,assert(string.find(source,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local makeFont=UIParent.CreateFontString
function UIParent:CreateFontString()
    local fs=makeFont(self)
    function fs:GetStringWidth()
        local _, length=string.gsub(self:GetText(),"[^\128-\191]","")
        return length*8
    end
    return fs
end
UIPanelWindows,StaticPopupDialogs={},{}
PROFESSION_CONFIRMATION1,PARENS_TEMPLATE="%s","(%s)"
TRAINER_REQ_SKILL_RANK_RED,REQUIRES_LABEL="%s %d","Requires"
TRAINER_REQ_SKILL_RANK="%s (%d)"
format=string.format
dofile(assert(arg[2]))
NORMAL_FONT_COLOR,GRAY_FONT_COLOR,HIGHLIGHT_FONT_COLOR={r=1,g=.82,b=0},{r=.6,g=.6,b=.6},{r=1,g=1,b=1}
AVAILABLE,UNAVAILABLE,USED="Available","Unavailable","Learned"
SetPortraitTexture,StaticPopup_Visible,FauxScrollFrame_Update=noop,noop,noop
GetTrainerServiceStepReq,IsTrainerServiceLearnSpell,GetTrainerServiceDescription=noop,noop,noop
SetMoneyFrameColor,MoneyFrame_Update=noop,noop
local profession,offset,total,selected,cash=true,0,12,2,50
local serviceCost,description=50,""
function GetTrainerServiceDescription() return description end
local long=string.rep("铜质链甲短裤",9)
local goblin=false
function GetTrainerGreetingText() return long end
function IsTradeskillTrainer() return profession end
function GetTrainerSelectionIndex() return selected end
function SelectTrainerService(i) selected=i end
function GetNumTrainerServices() return total end
function GetTrainerServiceInfo(i)
    if i==1 then return "Recipes","","header",1 end
    if goblin and (i==2 or i==3) then return i==2 and "地精龙枪" or "地精火箭头盔","","available" end
    if i==3 then return long,"Rank 3","unavailable" end
    if i==4 then return "Learned","","used" end
    return "Skill"..i,"","available"
end
function GetTrainerServiceIcon(i)
    if goblin then return i==2 and "Interface\\Icons\\Temp" or "Interface\\ICONS\\TEMP.blp" end
    return "icon"..i
end
function GetTrainerServiceSkillReq(i)
    if goblin and (i==2 or i==5) then return "工程学",240,1 end
    if i==3 then return "锻造",10,nil end
end
function GetTrainerServiceLevelReq() return 1 end
function GetTrainerServiceNumAbilityReq() return 0 end
function GetTrainerServiceCost() return serviceCost,0,0 end
function GetMoney() return cash end
function UnitCharacterPoints() return 0,0 end
function FauxScrollFrame_GetOffset() return offset end
function BuyTrainerService() error("unexpected purchase") end
for name in string.gfind([[Frame FramePortrait NameText GreetingText FrameFilterDropDown ExpandButtonFrame
    CollapseAllButton ListScrollFrame DetailScrollFrame DetailScrollChildFrame SkillHighlightFrame SkillHighlight
    MoneyFrame HorizontalBarLeft SkillName SubSkillName SkillRequirements CostLabel SkillDescription
    SkillIcon DetailMoneyFrame TrainButton CancelButton]],"%w+") do
    CreateFrame("Frame","ClassTrainer"..name,ClassTrainerFrame)
end
ClassTrainerSkillIcon:SetWidth(37)
ClassTrainerSkillIcon:SetHeight(37)
ClassTrainerCostLabel:SetHeight(13)
local child,scroll=ClassTrainerDetailScrollChildFrame,ClassTrainerDetailScrollFrame
local title,reqText=ClassTrainerSkillName,ClassTrainerSkillRequirements
local cost,desc=ClassTrainerCostLabel,ClassTrainerSkillDescription
local rule
function child:CreateTexture()
    rule=CreateFrame("Texture",nil,self)
    return rule
end
function scroll:SetVerticalScroll(value) self.offsetY=value end
function title:GetStringHeight() return string.len(self:GetText())>100 and 60 or 15 end
function reqText:GetStringHeight() return goblin and 13 or 26 end
function desc:GetStringHeight() return 90 end
function ClassTrainerSkillIcon:SetNormalTexture(icon) self.path=icon end
function ClassTrainerGreetingText:GetFont() return "test",16 end
function ClassTrainerSkillHighlight:SetAlpha(a) self.opacity=a end
local gold
function ClassTrainerSkillHighlightFrame:CreateTexture()
    gold=CreateFrame()
    function gold:SetTexture(v) self.art=v end
    return gold
end
for i=1,11 do
    local key="ClassTrainerSkill"..i
    local b=CreateFrame("Button",key,ClassTrainerFrame)
    CreateFrame("FontString",key.."Text",b)
    CreateFrame("FontString",key.."HighlightText",b)
    CreateFrame("FontString",key.."DisabledText",b)
    CreateFrame("FontString",key.."SubText",b)
    CreateFrame("Texture",key.."Highlight",b)
    function b:GetFontString() return getglobal(self:GetName().."Text") end
    function b:CreateTexture()
        local t=CreateFrame("Texture",nil,self)
        function t:SetTexture(path) self.path=path end
        return t
    end
    b:SetScript("OnClick",function() ClassTrainerSkillButton_OnClick(arg1) end)
    b:Hide()
end
GameTooltip=CreateFrame()
function GameTooltip:SetOwner(o) self.owner=o end
function GameTooltip:IsOwned(o) return self.owner==o end
run("Trainer")
assert(ClassTrainerGreetingText.x==60 and ClassTrainerGreetingText.y==-23)
assert(ClassTrainerGreetingText.width==268 and ClassTrainerGreetingText.height==31)
assert(ClassTrainerSkillHighlight.opacity==0 and string.find(gold.art,"row-active.tga",1,true))
assert(ClassTrainerSkill1.anchorTarget==ClassTrainerListScrollFrame)
assert(ClassTrainerSkillIcon.anchorTarget==child and ClassTrainerSkillIcon.x==10 and ClassTrainerSkillIcon.y==-13)
assert(rule.parent==child and not rule:IsShown() and rule.width==280 and rule.height==1)
assert(title.width==230 and reqText.width==230 and desc.width==280)
assert(reqText.anchorTarget==title and reqText.relativePoint=="BOTTOMLEFT" and reqText.y==-5)
local function click(b)
    call(b,"OnClick","LeftButton")
    assert(selected==b:GetID() and ClassTrainerSkillHighlight.opacity==0)
    assert(ClassTrainerSkillHighlightFrame:IsShown() and not b.dfTrainer.hover:IsShown())
end
ClassTrainerFrame_Update()
local a,b,c=ClassTrainerSkill1,ClassTrainerSkill2,ClassTrainerSkill3
assert(a.dfTrainer.header[1]:IsShown() and not a.dfTrainer.icon:IsShown())
assert(string.find(a.dfTrainer.header[2].path,"hdr_mid.tga",1,true))
assert(not b.dfTrainer.header[1]:IsShown() and b.dfTrainer.icon.path=="icon2")
local req=GetLocale()=="zhCN" and "需要锻造 10" or "锻造 10"
assert(b.dfTrainer.state:GetText()==(GetLocale()=="zhCN" and "可学习" or AVAILABLE) and ClassTrainerSkill4.dfTrainer.state:GetText()==USED)
assert(c.dfTrainer.state:GetText()==req and c.dfTrainer.tip and c:GetText()~=long)
local function checkRows()
    assert(CLASS_TRAINER_SKILL_HEIGHT==34 and CLASS_TRAINER_SKILLS_DISPLAYED==5)
    assert(ClassTrainerListScrollFrame.height==174 and ClassTrainerDetailScrollFrame.height==126)
    assert(ClassTrainerSkillHighlightFrame.height==34)
    for i=1,11 do
        local row=_G["ClassTrainerSkill"..i]
        if i<=5 then
            assert(row.height==34 and row.dfTrainer.icon.width==22 and row.dfTrainer.icon.height==22)
            for _,suffix in ipairs({"Text","HighlightText","DisabledText"}) do
                local label=_G["ClassTrainerSkill"..i..suffix]
                assert(label.anchorTarget==row and label.x==(row:GetID()==1 and 22 or 39))
            end
        else
            assert(not row:IsShown())
        end
    end
end
checkRows()
goblin=true
click(b)
assert(b.dfTrainer.icon.path=="Interface\\Icons\\Spell_Fire_FlameBolt" and ClassTrainerSkillIcon.path==b.dfTrainer.icon.path)
assert(title:GetText()=="地精龙枪" and reqText:GetText()=="Requires 工程学 (240)")
assert(title.x==60 and title.y==-15 and rule.y==-62 and cost.y==-72 and child.height==126)
click(c)
assert(c.dfTrainer.icon.path=="Interface\\Icons\\INV_Helmet_49" and ClassTrainerSkillIcon.path==c.dfTrainer.icon.path)
assert(ClassTrainerSkill4.dfTrainer.icon.path=="Interface\\Icons\\INV_Misc_QuestionMark")
assert(ClassTrainerSkill5.dfTrainer.icon.path=="Interface\\Icons\\Trade_Engineering")
goblin=false
click(b)
assert(ClassTrainerSkillIcon.path=="icon2" and b.dfTrainer.icon.path=="icon2")
assert(not ClassTrainerTrainButton.disabled)
cash=0
click(b)
assert(ClassTrainerTrainButton.disabled)
cash=50
click(c)
assert(ClassTrainerTrainButton.disabled and title:GetText()==long.." (Rank 3)")
assert(not ClassTrainerSubSkillName:IsShown())
assert(title.x==60 and title.y==-13 and cost.x==10 and rule.x==10)
assert(rule:IsShown() and -rule.y==13+60+5+26+12 and cost.y==rule.y-10)
assert(child.height>=-cost.y+13+12)
scroll:SetVerticalScroll(19)
click(b)
assert(title.y==-24 and rule.y==-62 and cost.y==-72 and scroll.offsetY==0)
assert(child.height==126 and ClassTrainerDetailMoneyFrame:IsShown())
serviceCost,description=0,long
click(b)
assert(not cost:IsShown() and not ClassTrainerDetailMoneyFrame:IsShown())
assert(rule:IsShown() and desc.relativePoint=="TOPLEFT" and child.height==72+90+12)
description=""
click(b)
assert(not rule:IsShown() and child.height==126)
serviceCost,description=50,long
click(b)
assert(cost:IsShown() and rule:IsShown() and desc.relativePoint=="BOTTOMLEFT")
assert(child.height==72+13+10+90+12)
description=""
click(c)
offset=1
ClassTrainerFrame_Update()
assert(a:GetID()==2 and not a.dfTrainer.header[1]:IsShown() and a.dfTrainer.icon.path=="icon2")
assert(b.dfTrainer.state:GetText()==req and b.dfTrainer.tip)
assert(not c.dfTrainer.tip and c.dfTrainer.state:GetText()==USED)
click(a)
assert(selected==2 and not ClassTrainerTrainButton.disabled)
offset=0
profession=false
ClassTrainerFrame_Update()
checkRows()
assert(a.dfTrainer.header[3]:IsShown() and not a.dfTrainer.icon:IsShown() and a.dfTrainer.state:GetText()=="")
if arg[3] then
    -- Use the client's scroll calculation and vertical scroll callback, not just row mocks.
    local source=assert(io.open(arg[3],"r"))
    local code=source:read("*a")
    source:close()
    local start=assert(string.find(code,"function FauxScrollFrame_Update(",1,true))
    local finish=assert(string.find(code,"function ScrollFrame_OnLoad(",start,true))
    assert(loadstring(string.sub(code,start,finish-1)))()
    floor=math.floor
    local scroll=ClassTrainerListScrollFrame
    local bar=CreateFrame("Slider","ClassTrainerListScrollFrameScrollBar")
    CreateFrame("Frame","ClassTrainerListScrollFrameScrollChildFrame")
    CreateFrame("Button","ClassTrainerListScrollFrameScrollBarScrollUpButton")
    CreateFrame("Button","ClassTrainerListScrollFrameScrollBarScrollDownButton")
    function bar:SetMinMaxValues(lo,hi) self.max=hi end
    function bar:SetValueStep(step) self.step=step end
    bar:SetValue(0)
    for _,mode in ipairs({true,false}) do
        profession=mode
        total=12
        FauxScrollFrame_SetOffset(scroll,0)
        ClassTrainerFrame_Update()
        assert(bar.max==7*34 and bar.step==34)
        for off=0,7 do
            this,arg1=scroll,off*bar.step
            FauxScrollFrame_OnVerticalScroll(CLASS_TRAINER_SKILL_HEIGHT,ClassTrainerFrame_Update)
            for j=1,5 do
                local button=_G["ClassTrainerSkill"..j]
                assert(button:IsShown() and button:GetID()==off+j)
            end
            click(ClassTrainerSkill5)
            assert(selected==off+5 and ClassTrainerSkillIcon.path=="icon"..selected)
        end
        total=6
        ClassTrainerFrame_Update()
        assert(a:GetID()==2 and ClassTrainerSkill5:GetID()==6 and ClassTrainerSkill5:IsShown(),
            "last visible page must follow a shrinking service list")
        total=3
        ClassTrainerFrame_Update()
        assert(a:GetID()==1 and a:IsShown() and not ClassTrainerSkill4:IsShown())
        assert(not ClassTrainerSkillHighlightFrame:IsShown())
        click(b)
        assert(selected==2 and ClassTrainerSkillIcon.path=="icon2")
    end
    log("PASS: native scroll travel, last item selection and shrinking lists for both trainers")
end
total=3
ClassTrainerListScrollFrame:Hide()
dofile("tests/panel_matrix.lua")(log,"trainer",function(w,h)
    ClassTrainerFrame_Update()
    checkRows()
    goblin=true
    click(b)
    assert(title.y==-15 and rule.y==-62 and cost.y==-72 and rule:IsShown() and child.height==126)
    goblin=false
    click(c)
    assert(rule.y==-116 and cost.y==-126 and child.height>=151)
    click(b)
    assert(child.height==126 and scroll.offsetY==0)
    assert(b.width==312 and ClassTrainerSkillHighlightFrame.width==312)
    assert(not ClassTrainerSkill4:IsShown() and ClassTrainerGreetingText:GetText()==long)
    assert(DFUI_TrainerBg.width<=w and DFUI_TrainerBg.height<=h)
end)
total=0
ClassTrainerFrame_Update()
assert(not a:IsShown() and not ClassTrainerSkillHighlightFrame:IsShown())
assert(not rule:IsShown() and child.height==126)
log("PASS: trainer detail padding, wrapped title and requirements, paid/free descriptions and scroll reset")
log("PASS: native trainer rows, gold selection, restrictions, recycling, header, profession and class")
