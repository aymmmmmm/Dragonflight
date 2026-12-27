-- 1.12 ClassTrainerFrame and ClassTrainerSkillButtonTemplate objects used by both suites.
local frame=CreateFrame("Frame","ClassTrainerFrame",UIParent)
frame:Hide()
for name in string.gfind([[FramePortrait NameText GreetingText FrameFilterDropDown ExpandButtonFrame
    ListScrollFrame DetailScrollFrame SkillHighlightFrame SkillHighlight
    HorizontalBarLeft TrainButton CancelButton FrameCloseButton]],"%w+") do
    CreateFrame("Frame","ClassTrainer"..name,frame)
end
local all=CreateFrame("Button","ClassTrainerCollapseAllButton",ClassTrainerExpandButtonFrame)
CreateFrame("FontString","ClassTrainerCollapseAllButtonText",all)
function all:GetFontString() return ClassTrainerCollapseAllButtonText end
CreateFrame("Frame","ClassTrainerMoneyFrame",frame,"SmallMoneyFrameTemplate")
for name in string.gfind([[DetailScrollChildFrame SkillName SubSkillName SkillRequirements CostLabel
    SkillDescription SkillIcon]],"%w+") do
    CreateFrame("Frame","ClassTrainer"..name,ClassTrainerDetailScrollFrame)
end
CreateFrame("Frame","ClassTrainerDetailMoneyFrame",ClassTrainerDetailScrollFrame,"SmallMoneyFrameTemplate")
local scroll=ClassTrainerListScrollFrame
local bar=CreateFrame("Slider","ClassTrainerListScrollFrameScrollBar",scroll)
CreateFrame("Frame","ClassTrainerListScrollFrameScrollChildFrame",scroll)
CreateFrame("Button","ClassTrainerListScrollFrameScrollBarScrollUpButton",bar)
CreateFrame("Button","ClassTrainerListScrollFrameScrollBarScrollDownButton",bar)
function bar:SetMinMaxValues(lo,hi) self.max=hi end
function bar:SetValueStep(v) self.step=v end
bar:SetValue(0)
ClassTrainerTrainButton:SetHeight(22)
ClassTrainerTrainButton:SetScript("OnClick",function() ClassTrainerTrainButton_OnClick() end)
ClassTrainerCollapseAllButton:SetScript("OnClick",function() ClassTrainerCollapseAllButton_OnClick() end)
frame:SetScript("OnEvent",function() ClassTrainerFrame_OnEvent() end)
for i=1,11 do
    local key="ClassTrainerSkill"..i
    local b=CreateFrame("Button",key,frame)
    for _,suffix in ipairs({"Text","HighlightText","DisabledText","SubText"}) do
        CreateFrame("FontString",key..suffix,b)
    end
    CreateFrame("Texture",key.."Highlight",b)
    function b:GetFontString() return getglobal(self:GetName().."Text") end
    b:SetScript("OnClick",function() ClassTrainerSkillButton_OnClick(arg1) end)
    b:SetScript("OnEnter",function()
        getglobal(this:GetName().."SubText"):SetTextColor(HIGHLIGHT_FONT_COLOR.r,HIGHLIGHT_FONT_COLOR.g,HIGHLIGHT_FONT_COLOR.b)
    end)
    b:SetScript("OnLeave",function()
        getglobal(this:GetName().."SubText"):SetTextColor(this.r,this.g,this.b)
    end)
    b:Hide()
end
return frame
