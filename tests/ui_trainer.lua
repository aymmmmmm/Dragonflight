-- Lua 5.0.3, tests/ui_trainer.lua <locale> <Blizzard_TrainerUI.lua from local client>.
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
format=string.format
dofile(assert(arg[2]))
NORMAL_FONT_COLOR,GRAY_FONT_COLOR,HIGHLIGHT_FONT_COLOR={r=1,g=.82,b=0},{r=.6,g=.6,b=.6},{r=1,g=1,b=1}
AVAILABLE,UNAVAILABLE,USED="Available","Unavailable","Learned"
SetPortraitTexture,StaticPopup_Visible,FauxScrollFrame_Update=noop,noop,noop
GetTrainerServiceStepReq,IsTrainerServiceLearnSpell,GetTrainerServiceDescription=noop,noop,noop
SetMoneyFrameColor,MoneyFrame_Update=noop,noop
local profession,offset,total,selected,cash=true,0,12,2,50
local long=string.rep("铜质链甲短裤",9)
function GetTrainerGreetingText() return long end
function IsTradeskillTrainer() return profession end
function GetTrainerSelectionIndex() return selected end
function SelectTrainerService(i) selected=i end
function GetNumTrainerServices() return total end
function GetTrainerServiceInfo(i)
    if i==1 then return "Recipes","","header",1 end
    if i==3 then return long,"Rank 3","unavailable" end
    if i==4 then return "Learned","","used" end
    return "Skill"..i,"","available"
end
function GetTrainerServiceIcon(i) return "icon"..i end
function GetTrainerServiceSkillReq(i) if i==3 then return "锻造",10,nil end end
function GetTrainerServiceLevelReq() return 1 end
function GetTrainerServiceNumAbilityReq() return 0 end
function GetTrainerServiceCost() return 50,0,0 end
function GetMoney() return cash end
function UnitCharacterPoints() return 0,0 end
function FauxScrollFrame_GetOffset() return offset end
function BuyTrainerService() error("unexpected purchase") end
for name in string.gfind([[Frame FramePortrait NameText GreetingText FrameFilterDropDown ExpandButtonFrame
    CollapseAllButton ListScrollFrame DetailScrollFrame SkillHighlightFrame SkillHighlight
    MoneyFrame HorizontalBarLeft SkillName SubSkillName SkillRequirements CostLabel SkillDescription
    SkillIcon DetailMoneyFrame TrainButton CancelButton]],"%w+") do
    CreateFrame("Frame","ClassTrainer"..name,ClassTrainerFrame)
end
ClassTrainerSkillIcon:SetWidth(37)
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
assert(b.dfTrainer.state:GetText()==AVAILABLE and ClassTrainerSkill4.dfTrainer.state:GetText()==USED)
assert(c.dfTrainer.state:GetText()=="锻造 10" and c.dfTrainer.tip and c:GetText()~=long)
assert(not ClassTrainerSkill11:IsShown() and ClassTrainerListScrollFrame.height==168)
click(b)
assert(not ClassTrainerTrainButton.disabled)
cash=0
click(b)
assert(ClassTrainerTrainButton.disabled)
cash=50
click(c)
assert(ClassTrainerTrainButton.disabled and ClassTrainerSkillName:GetText()==long)
offset=1
ClassTrainerFrame_Update()
assert(a:GetID()==2 and not a.dfTrainer.header[1]:IsShown() and a.dfTrainer.icon.path=="icon2")
assert(b.dfTrainer.state:GetText()=="锻造 10" and b.dfTrainer.tip)
assert(not c.dfTrainer.tip and c.dfTrainer.state:GetText()==USED)
click(a)
assert(selected==2 and not ClassTrainerTrainButton.disabled)
offset=0
profession=false
ClassTrainerFrame_Update()
assert(ClassTrainerSkill11:IsShown() and ClassTrainerListScrollFrame.height==184)
assert(a.dfTrainer.header[3]:IsShown() and not a.dfTrainer.icon:IsShown() and a.dfTrainer.state:GetText()=="")
total=3
ClassTrainerListScrollFrame:Hide()
dofile("tests/panel_matrix.lua")(log,"trainer",function(w,h)
    ClassTrainerFrame_Update()
    assert(b.width==312 and ClassTrainerSkillHighlightFrame.width==312)
    assert(not ClassTrainerSkill4:IsShown() and ClassTrainerGreetingText:GetText()==long)
    assert(DFUI_TrainerBg.width<=w and DFUI_TrainerBg.height<=h)
end)
total=0
ClassTrainerFrame_Update()
assert(not a:IsShown() and not ClassTrainerSkillHighlightFrame:IsShown())
log("PASS: native trainer rows, gold selection, restrictions, recycling, header, profession and class")
