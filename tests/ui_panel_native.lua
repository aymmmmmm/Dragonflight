-- Optional offline integration: lua50.exe tests/ui_panel_native.lua zhCN <extracted FrameXML directory>
-- Read the host's panel manager, quest and bank handlers without a game session or saved variables.
local log,base=print,assert(arg[2]).."/"
local function read(path)
    local f=assert(io.open(path,"r"))
    local s=f:read("*a")
    f:close()
    return s
end
local src=read("tests/ui_interaction.lua")
local init=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local run=assert(loadstring(init.."\nreturn run"))()
src=read(base.."UIParent.lua")
local a=assert(string.find(src,"function GetMaxUIPanelsWidth()",1,true))
local b=assert(string.find(src,"function SetDoublewideFrame(",a,true))
assert(loadstring(string.sub(src,a,b-1)))()
UIParent.DEFAULT_FRAME_WIDTH,UIParent.TOP_OFFSET,UIParent.LEFT_OFFSET=384,-104,0
UIParent.CENTER_OFFSET,UIParent.RIGHT_OFFSET,UIParent.RIGHT_OFFSET_BUFFER=384,768,80
function UIParent:GetRight() return self:GetWidth() end
function UIParent:GetLeft() return 0 end
function UIParent:GetTop() return self:GetHeight() end
CanOpenPanels=function() return true end
CloseChildWindows,UnitIsDead,PlaySound=noop,noop,noop
UIPanelWindows={}
local function native(name,pushable,w)
    local f=CreateFrame("Frame",name,UIParent)
    f:Hide()
    f:SetWidth(w)
    UIPanelWindows[name]={area="left",pushable=pushable}
    local set=f.SetPoint
    function f:SetPoint(p,r,q,x,y) self.anchor={p,r,q,x,y} set(self,p,r,q,x,y) end
    function f:GetPoint() error("unexpected panel anchor read") end
    function f:GetLeft() return self.x end
    function f:GetTop() return self.y and UIParent:GetTop()+self.y end
    function f:Show()
        if not self.hidden then return end
        self.hidden=false
        if self:GetScript("OnShow") then self:GetScript("OnShow")() end
    end
    return f
end
local merchant=native("MerchantFrame",0,384)
local mail=native("MailFrame",0,384)
local book=native("SpellBookFrame",1,384)
local skill=native("TradeSkillFrame",3,384)
local visible,prof=CreateFrame(),CreateFrame()
visible:SetScale(.9)
prof:SetScale(.85)
DFUI.FollowUIPanel(visible,book,575,0)
DFUI.FollowUIPanel(prof,skill,964,35)
dofile("tests/panel_matrix.lua")(log,"windows",function()
        ShowUIPanel(book)
        assert(visible.x==0 and book.x==-10000)
        ShowUIPanel(merchant)
        assert(UIParent.center==book and math.abs(visible.x*.9-384)<.01)
        ShowUIPanel(mail)
        assert(not merchant:IsShown() and UIParent.left==mail)
        HideUIPanel(mail)
        assert(UIParent.left==book and visible.x==0)
        ShowUIPanel(skill)
        if UIParent:GetWidth()>518+855+80 then
            assert(UIParent.center==skill and math.abs(prof.x*.85-553)<.01)
        else
            assert(not book:IsShown() and UIParent.left==skill and math.abs(prof.x*.85-35)<.01)
        end
        HideUIPanel(skill)
        HideUIPanel(book)
        assert(not UIParent.left and not UIParent.center)
end)
log("PASS: native UIPanel replacement, fit and reflow")
dofile(base.."QuestFrame.lua")
QuestFrame=CreateFrame("Frame","QuestFrame")
QuestFrameRewardPanel=CreateFrame("Frame","QuestFrameRewardPanel")
local selected=CreateFrame("Frame","QuestRewardItemHighlight",QuestFrameRewardPanel)
function selected:CreateTexture() return CreateFrame("Texture",nil,self) end
selected:Hide()
local function choice(index,kind)
    local name="QuestRewardItem"..index
    local button=CreateFrame("Button",name,QuestFrameRewardPanel)
    button:SetID(index)
    button.type,button.rewardType=kind,"item"
    CreateFrame("Texture",name.."IconTexture",button)
    CreateFrame("FontString",name.."Name",button)
    button:SetScript("OnClick",QuestRewardItem_OnClick)
    return button
end
local first,second,fixed=choice(1,"choice"),choice(2,"choice"),choice(3,"reward")
QuestFrameCompleteQuestButton=CreateFrame("Button","QuestFrameCompleteQuestButton")
function QuestFrameCompleteQuestButton:Click() QuestRewardCompleteButton_OnClick() end
local choices,cost,popup,reward,errors=1,100,nil,nil,0
function GetNumQuestChoices() return choices end
function GetQuestMoneyToGet() return cost end
function StaticPopup_Show(key) popup=key end
function GetQuestReward(id) assert(not reward) reward=id end
function QuestChooseRewardError() errors=errors+1 end
IsAltKeyDown=noop
run("QuestDialog")
for _,auto in ipairs({false,true}) do
    QuestFrameRewardPanel.itemChoice=0
    popup,reward=nil,nil
    if auto then DFUI.Assist.modules.autoQuestTurnin.events.QUEST_COMPLETE()
    else QuestFrameCompleteQuestButton:Click() end
    assert(popup=="CONFIRM_QUEST_REQUIRES_MONEY" and not reward)
    QuestRewardCompleteButton_OnClick(true)
    assert(reward==1)
end
choices,cost,reward=2,0,nil
QuestFrameRewardPanel.itemChoice=0
QuestFrameCompleteQuestButton:Click()
assert(errors==1 and not reward)
do
    local oldShift,oldCtrl,oldThis,oldDecline=IsShiftKeyDown,IsControlKeyDown,this,DeclineQuest
    local shift,ctrl,declined=nil,nil,0
    function IsShiftKeyDown() return shift end
    function IsControlKeyDown() return ctrl end
    function DeclineQuest() declined=declined+1 end
    local oldChat,oldLink,oldDress=ChatFrameEditBox,GetQuestItemLink,DressUpItemLink
    ChatFrameEditBox=CreateFrame("EditBox")
    local dressed
    function GetQuestItemLink(kind,id) return kind..id end
    function DressUpItemLink(link) dressed=link end
    local function click(b)
        this=b
        b:GetScript("OnMouseDown")()
        b:GetScript("OnClick")()
    end
    click(fixed)
    assert(not selected:IsShown() and QuestFrameRewardPanel.itemChoice==0)
    click(first)
    assert(selected.dfCheck:IsVisible() and selected.anchorTarget==first)
    shift=true
    click(second)
    assert(ChatFrameEditBox:GetText()=="choice2" and selected.anchorTarget==first)
    shift,ctrl=nil,true
    click(second)
    assert(dressed=="choice2" and QuestFrameRewardPanel.itemChoice==1)
    ctrl=nil
    click(second)
    assert(selected.anchorTarget==second and QuestFrameRewardPanel.itemChoice==2)
    QuestRewardCancelButton_OnClick()
    assert(declined==1 and not reward)
    selected:Hide()
    assert(not selected.dfCheck:IsVisible())
    QuestFrameRewardPanel.itemChoice=0
    click(second)
    IsShiftKeyDown,IsControlKeyDown,this,DeclineQuest=oldShift,oldCtrl,oldThis,oldDecline
    ChatFrameEditBox,GetQuestItemLink,DressUpItemLink=oldChat,oldLink,oldDress
end
QuestFrameCompleteQuestButton:Click()
assert(reward==2)
reward=nil
QuestFrameRewardPanel.itemChoice=3
QuestFrameCompleteQuestButton:Click()
assert(not reward and errors==2,"out-of-range reward submitted")
log("PASS: native reward choice and payment confirmation for both manual and assisted completion")

-- Bind the stock BankItemButtonGenericTemplate scripts to the real DFUI slot wrapper.
dofile(base.."BankFrame.lua")
local I,create=DFUI.Inventory,CreateFrame
local bank=CreateFrame("Frame","BankFrame")
local vault=CreateFrame("Frame","DFUITestVault")
vault.buttons,vault.parents,vault.generation={},{},3
I.vault,I.atBank,I.bankState=vault,true,{}
function I:Combined() return true end
function I:Option(key) return key=="mergeBank" end
function CreateFrame(kind,name,parent,template)
    local btn=create(kind,name,parent)
    if template=="BankItemButtonGenericTemplate" then
        CreateFrame("Texture",name.."IconTexture",btn)
        CreateFrame("FontString",name.."Count",btn)
        this=btn
        BankFrameItemButton_OnLoad()
        btn:SetScript("OnClick",function() BankFrameItemButtonGeneric_OnClick(arg1) end)
        btn:SetScript("OnDragStart",function() BankFrameItemButtonGeneric_OnClick("LeftButton") end)
    end
    return btn
end
local slot=I:Slot(vault,{bag=-1,slot=17},1)
slot.generation,slot.count=3,9
local shift,used,split,drag
local link="item:1"
slot.record={link=link,count=9}
StackSplitFrame=CreateFrame()
CursorHasItem=noop
function IsShiftKeyDown() return shift end
IsControlKeyDown=noop
function GetContainerItemLink(b,s) assert(b==-1 and s==17) return link end
function GetContainerItemInfo(b,s) return "Icon",9,nil end
function UseContainerItem(b,s) assert(b==-1 and s==17) used=true end
function PickupContainerItem(b,s) assert(b==-1 and s==17) drag=true end
function SplitContainerItem(b,s,n) assert(b==-1 and s==17 and n==4) split=true end
function OpenStackSplitFrame(n,owner)
    assert(n==9 and owner==slot)
    StackSplitFrame.owner=owner
    StackSplitFrame:Show()
end
this,arg1=slot,"RightButton"
slot.generation=2
slot:GetScript("OnClick")()
assert(not used,"stale bank generation transferred an item")
slot.generation=3
slot.record.count=4
slot:GetScript("OnClick")()
assert(not used,"bank transferred a stack before repaint")
slot.record.count=9
slot:GetScript("OnClick")()
assert(used)
shift=true
slot:GetScript("OnClick")()
slot.SplitStack(slot,4)
assert(split)
split=nil
slot.SplitStack(slot,4)
assert(not split,"duplicate split before lock")
link="item:2"
slot.SplitStack(slot,4)
assert(not split)
link="item:1"
slot:Hide()
assert(not StackSplitFrame:IsShown())
slot:Show()
StackSplitFrame.owner=CreateFrame()
StackSplitFrame:Show()
slot:Hide()
assert(StackSplitFrame:IsShown())
StackSplitFrame:Hide()
slot:Show()
shift=nil
slot:GetScript("OnDragStart")()
assert(drag)
used,drag=nil,nil
vault.generation=4
slot:GetScript("OnClick")()
slot.generation=4
bank:Hide()
slot:GetScript("OnDragStart")()
slot.SplitStack(slot,4)
assert(not used and not drag and not split)
log("PASS: native bank transfer, split and pickup IDs, stale rows and closed bank")
