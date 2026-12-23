-- Lua 5.0.3. Optional local MerchantFrame.lua and StackSplitFrame.lua paths.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local source=file:read("*a")
file:close()
local prefix=string.sub(source,1,assert(string.find(source,"DFUI.gui.Base=",1,true))-1)
local run,call=assert(loadstring(prefix.."\nreturn run,call"))()
local count,repair,damaged=23,true,true
for name in string.gfind([[MerchantFrame MerchantFrameTab1 MerchantFrameTab2 MerchantFrameCloseButton
    MerchantNameText MerchantFramePortrait MerchantPrevPageButton MerchantNextPageButton MerchantPageText MerchantMoneyFrame
    MerchantRepairText MerchantRepairAllButton MerchantRepairAllIcon MerchantRepairItemButton MerchantBuyBackItem MerchantBuyBackItemName
    MerchantBuyBackItemItemButton MerchantBuyBackItemMoneyFrame MerchantFrameBottomLeftBorder MerchantFrameBottomRightBorder
    BuybackFrameTopLeft BuybackFrameTopRight BuybackFrameBotLeft BuybackFrameBotRight StackSplitFrame GameTooltip]],"%w+") do
    CreateFrame("Frame",name)
end
for i=1,12 do
    for _,suffix in ipairs({"","Name","NameFrame","ItemButton","MoneyFrame"}) do CreateFrame("Button","MerchantItem"..i..suffix) end
    -- Stock MerchantItemTemplate, ItemButtonTemplate and SmallMoneyFrameTemplate.
    local key="MerchantItem"..i
    _G[key]:SetWidth(153)
    _G[key]:SetHeight(44)
    _G[key.."ItemButton"]:SetWidth(37)
    _G[key.."MoneyFrame"]:SetHeight(13)
    _G[key.."MoneyFrame"]:SetPoint("BOTTOMLEFT",_G[key.."NameFrame"],"BOTTOMLEFT",2,31)
    local plate=_G[key.."NameFrame"]
    function plate:SetTexture() error("stock merchant label texture replaced") end
    function plate:SetVertexColor(r,g,b) self.r,self.g,self.b=r,g,b end
    function plate:GetVertexColor() return self.r,self.g,self.b end
end
ITEM_QUALITY_COLORS={[2]={hex="|cff1eff00"}}
local function captureColor(self,r,g,b) self.r,self.g,self.b=r,g,b end
MerchantItem1Name.SetTextColor=captureColor
MerchantBuyBackItemName.SetTextColor=captureColor
local normal=CreateFrame()
normal.alpha=.9
function normal:GetAlpha() return self.alpha end
function normal:SetAlpha(a) self.alpha=a end
function MerchantItem1ItemButton:GetNormalTexture() return normal end
local border=MerchantFrameBottomLeftBorder
function MerchantFrame:GetRegions() return border,MerchantFramePortrait end
function border:GetObjectType() return "Texture" end
function border:GetTexture() return "Interface\\MerchantFrame\\UI-Merchant-BottomBorder" end
function border:SetTexture(value) self.cleared=value==nil end
function PanelTemplates_SetTab(frame,tab) frame.selectedTab=tab end
function GetMerchantNumItems() return count end
local price,stock,item,size=10,-1,1,1
local usable=true
function GetMerchantItemInfo(i) return "Test"..i,"Icon",price,size,stock,usable end
function GetMerchantItemLink(i) return (i==1 and "|cff1eff00" or "").."item:"..item end
function GetBuybackItemLink(i) return "item:"..(100+i) end
function GetItemInfo(key) if key=="item:101" then return "Rare",key,3 end end
function OpenStackSplitFrame(maximum,owner)
    StackSplitFrame.owner=owner
    StackSplitFrame:Show()
end
function CanMerchantRepair() return repair end
function GetRepairAllCost() return damaged and 10 or 0,damaged end
function SetDesaturation(icon,flag) icon.gray=flag end
local recent,returned=1,0
function GetNumBuybackItems() return recent end
-- Stock 1.12 exposes SetBuybackItem but no GetBuybackItemLink.
local scan=DFUI_Libs.libtipscan:GetScanner("MerchantBuyback")
local title=CreateFrame("FontString",scan:GetName().."TextLeft1")
local scanned,lines,tipQuality=0,0,0
function scan:SetBuybackItem(id)
    assert(id>=1 and id<=recent,"attempt to scan an empty buyback slot")
    scanned=id
    lines=tipQuality and 2 or 0
    title:SetText("Test"..id)
end
function scan:NumLines() return lines end
function title:GetTextColor()
    if tipQuality==0 then return 157/255,157/255,157/255 end
    return DFUI.ItemInfo:Color(tipQuality)
end
local quick=MerchantBuyBackItemItemButton
quick:SetScript("OnClick",function() returned=GetNumBuybackItems() end)
GetBuybackItemInfo=GetMerchantItemInfo
PlaySound,OpenBackpack,SetPortraitTexture,MoneyFrame_Update=noop,noop,noop,noop
SetItemButtonCount,SetItemButtonStock,SetItemButtonTexture=noop,noop,noop
SetItemButtonNameFrameVertexColor,SetItemButtonSlotVertexColor=noop,noop
SetItemButtonTextureVertexColor,SetItemButtonNormalTextureVertexColor=noop,noop
function SetItemButtonNameFrameVertexColor(btn,r,g,b)
    local plate=getglobal(btn:GetName().."NameFrame")
    plate.r,plate.g,plate.b=r,g,b
end
function SetItemButtonTextureVertexColor(btn,r,g,b) btn.r,btn.g,btn.b=r,g,b end
format,ceil,MERCHANT_PAGE_NUMBER=string.format,math.ceil,"%d / %d"
if arg[2] then
    dofile(arg[2])
else
    MERCHANT_ITEMS_PER_PAGE=10
    function MerchantFrame_Update()
        local page=MerchantFrame.page
        local selling=MerchantFrame.selectedTab==1
        MerchantItem1ItemButton:SetID(selling and ((page-1)*10+1) or 1)
        if selling and repair then MerchantRepairAllButton:Show() else MerchantRepairAllButton:Hide() end
        for _,b in ipairs({MerchantPrevPageButton,MerchantNextPageButton}) do
            if selling and count>10 then b:Show() else b:Hide() end
        end
        MerchantPrevPageButton.disabled=page==1
        MerchantNextPageButton.disabled=page==ceil(count/10)
    end
    function MerchantFrame_OnShow() PanelTemplates_SetTab(MerchantFrame,1) MerchantFrame_Update() end
    function MerchantPrevPageButton_OnClick() MerchantFrame.page=MerchantFrame.page-1 MerchantFrame_Update() end
    function MerchantNextPageButton_OnClick() MerchantFrame.page=MerchantFrame.page+1 MerchantFrame_Update() end
end
for _,b in ipairs({MerchantPrevPageButton,MerchantNextPageButton}) do
    function b:IsEnabled() return not self.disabled end
end
MerchantPrevPageButton.Click=MerchantPrevPageButton_OnClick
MerchantNextPageButton.Click=MerchantNextPageButton_OnClick
MerchantFrame.page=1
MerchantFrame:SetScript("OnShow",MerchantFrame_OnShow)
StackSplitFrame:Hide()
local bought
function MerchantItem1ItemButton:SplitStack(amount) bought=amount end
local cash=1000
function GetMoney() return cash end
if arg[3] then
    dofile(arg[3])
    for _,name in ipairs({"StackSplitLeftButton","StackSplitRightButton","StackItemCountText","StackSplitText"}) do
        CreateFrame("Button",name)
    end
    StackSplitFrame:SetScript("OnHide",StackSplitFrame_OnHide)
    floor,min,mod=math.floor,math.min,math.mod
    function IsShiftKeyDown() return true end
    IsControlKeyDown=noop
    function GetMerchantItemMaxStack() return 20 end
    function BuyMerchantItem(id,n) assert(id==1 and not bought) bought=n end
    function SetItemButtonCount(btn,n) btn.count=n end
    this=MerchantItem1ItemButton
    MerchantItemButton_OnLoad()
end
local activated=0
MerchantItem1ItemButton:SetScript("OnClick",function() activated=activated+1 end)
run("Merchant")
local bg=DFUI_MerchantBg
local function checkPrices()
    for i=1,12 do
        local key="MerchantItem"..i
        local row,label,money=_G[key],_G[key.."Name"],_G[key.."MoneyFrame"]
        -- The label and price stay inside the native recessed plate.
        assert(money.anchorTarget==row and money.anchorPoint=="BOTTOMLEFT" and money.relativePoint=="TOPLEFT")
        assert(label.anchorTarget==row and label.anchorPoint=="TOPLEFT" and label.relativePoint=="TOPLEFT")
        assert(label.x==money.x and money.x>=_G[key.."ItemButton"]:GetWidth()+8)
        assert(label.x+label.width<=row:GetWidth()-2 and label.height>=28)
        assert(-label.y+label.height < -money.y-money:GetHeight() and -money.y<=row:GetHeight()-2)
    end
end
local function wheel(delta) call(MerchantFrame,"OnMouseWheel",delta) end
call(MerchantFrame,"OnShow")
checkPrices()
assert(MerchantItem1Name.r==.12 and normal.alpha==0)
assert(MerchantBuyBackItemName.b==.87)
assert(scanned==0)
GetBuybackItemLink=nil
MerchantFrame_Update()
assert(scanned==1 and MerchantBuyBackItemName.r==.62)
recent,tipQuality=3,2
MerchantFrame_Update()
assert(scanned==3 and MerchantBuyBackItemName.r==.12)
recent,tipQuality=1,0
MerchantFrame_Update()
call(quick,"OnMouseDown","RightButton")
recent=2
call(quick,"OnClick","RightButton")
assert(returned==0)
call(quick,"OnMouseDown","RightButton")
price=12
call(quick,"OnClick","RightButton")
assert(returned==0)
call(quick,"OnMouseDown","RightButton")
call(quick,"OnClick","RightButton")
assert(returned==2)
recent,price,returned=0,10,0
call(quick,"OnClick","RightButton")
assert(returned==0)
recent=1
local function press()
    if MerchantItem1ItemButton:GetScript("OnMouseDown") then call(MerchantItem1ItemButton,"OnMouseDown","RightButton") end
end
press()
wheel(-1)
assert(MerchantItem1Name.r==1 and normal.alpha==.9)
call(MerchantItem1ItemButton,"OnClick","RightButton")
assert(activated==0,"page change transferred the click to another item")
wheel(1)
press()
price=11
call(MerchantItem1ItemButton,"OnClick","RightButton")
assert(activated==0,"price changed during press")
price=10
press()
MerchantFrame_Update()
call(MerchantItem1ItemButton,"OnClick","RightButton")
assert(activated==1)
assert(border.cleared and bg.selectedTab==bg.Tabs[1] and MerchantRepairAllButton:IsShown())
assert(DFUI_MerchantInset:IsShown() and DFUI_MerchantInset.y==77 and not bg.recentLabel:IsShown())
assert(MerchantItem1.x==11 and MerchantItem1.y==-69 and MerchantItem2.x==12 and MerchantItem12.x==12)
assert(MerchantBuyBackItem.y==-374 and MerchantMoneyFrame.x==-4 and MerchantMoneyFrame.y==8 and MerchantRepairAllButton.y==32)
assert(MerchantBuyBackItemName.height < -MerchantBuyBackItemMoneyFrame.y-13)
DFUI.tempDB.Items.sellJunkButton=true
MerchantFrame_Update()
assert(MerchantNextPageButton.x==-26 and MerchantPageText.y==86 and not bg.buybackCount:IsShown())
DFUI.tempDB.Items.sellJunkButton=false
MerchantFrame_Update()
assert(MerchantNextPageButton.x==-26 and MerchantPageText.y==86 and bg.buybackCount:IsShown())
assert(string.find(bg.buybackCount:GetText(),"^23"))
if arg[2] then
    usable=nil
    MerchantFrame_Update()
    assert(MerchantItem1ItemButton.g==.42 and MerchantItem1NameFrame.g==.16)
    stock=0
    MerchantFrame_Update()
    assert(MerchantItem1ItemButton.g==.21)
    usable,stock=true,-1
    MerchantFrame_Update()
    assert(MerchantItem1ItemButton.g==1)
end
repair=false
MerchantFrame_Update()
assert(bg.recentLabel:IsShown())
repair=true
assert(bg.Tabs[1].x==50 and bg.Tabs[1].y==-15 and bg.Tabs[2].x==3)
assert(bg.Tabs[1].Text.y==-3 and bg.Tabs[2].Text.y==2)
damaged=false
MerchantFrame_Update()
assert(MerchantRepairAllButton.disabled and MerchantRepairAllIcon.gray)
damaged=true
MerchantFrame_Update()
assert(not MerchantRepairAllButton.disabled and not MerchantRepairAllIcon.gray)
wheel(1) wheel(0)
assert(MerchantFrame.page==1)
if arg[3] then
    this,arg1=MerchantItem1ItemButton,"RightButton"
    MerchantItemButton_OnClick("RightButton")
    assert(StackSplitFrame:IsShown() and StackSplitFrame.maxStack==20)
    StackSplitFrame.split=4
    price=25
    StackSplitFrameOkay_Click()
    assert(not bought and MerchantItem1ItemButton.hasStackSplit==0)
    cash=200
    MerchantItemButton_OnClick("RightButton")
    assert(StackSplitFrame.maxStack==8)
    StackSplitFrame.split=4
    StackSplitFrameOkay_Click()
    assert(bought==4 and MerchantItem1ItemButton.hasStackSplit==0)
    bought,price,cash=nil,10,1000
    size=5
    OpenStackSplitFrame(20,MerchantItem1ItemButton,"BOTTOMLEFT","TOPLEFT",5)
    MerchantItem1ItemButton:SplitStack(10)
    assert(not bought,"native count was still one while offer became a five-pack")
    StackSplitFrame:Hide()
    MerchantFrame_Update()
    OpenStackSplitFrame(20,MerchantItem1ItemButton,"BOTTOMLEFT","TOPLEFT",5)
    MerchantItem1ItemButton:SplitStack(9)
    assert(not bought)
    MerchantItem1ItemButton:SplitStack(10)
    assert(bought==2)
    StackSplitFrame:Hide()
    size,bought=1,nil
    MerchantFrame_Update()
end
OpenStackSplitFrame(20,MerchantItem1ItemButton)
price=12
MerchantItem1ItemButton:SplitStack(2)
assert(not bought,"stale price was accepted before MERCHANT_UPDATE")
MerchantFrame_Update()
assert(not StackSplitFrame:IsShown())
OpenStackSplitFrame(20,MerchantItem1ItemButton)
cash=10
MerchantItem1ItemButton:SplitStack(2)
assert(not bought,"wallet changed before purchase")
cash=1000
OpenStackSplitFrame(20,MerchantItem1ItemButton)
MerchantItem1ItemButton:SplitStack(2)
assert(bought==2)
StackSplitFrame:Hide()
OpenStackSplitFrame(20,MerchantItem1ItemButton)
stock=0
MerchantFrame_Update()
assert(not StackSplitFrame:IsShown())
stock=-1
OpenStackSplitFrame(20,MerchantItem1ItemButton)
item=2
MerchantFrame_Update()
assert(not StackSplitFrame:IsShown())
OpenStackSplitFrame(20,MerchantItem1ItemButton)
MerchantFrame_Update()
assert(StackSplitFrame:IsShown())
wheel(-1)
assert(not StackSplitFrame:IsShown() and MerchantItem1ItemButton:GetID()==11)
StackSplitFrame:Show()
call(bg.Tabs[2],"OnClick")
assert(DFUI_MerchantInset.y==26 and not bg.recentLabel:IsShown() and not bg.section:IsShown())
assert(bg.buybackCount:IsShown() and string.find(bg.buybackCount:GetText(),"1 / 12$"))
assert(MerchantItem1Name.r==.62 and normal.alpha==.9)
tipQuality=2
MerchantFrame_Update()
assert(MerchantItem1Name.r==.12 and normal.alpha==0)
tipQuality=nil
MerchantFrame_Update()
assert(MerchantItem1Name.r==1 and normal.alpha==.9)
tipQuality=1
recent=12
MerchantFrame_Update()
if arg[2] then assert(scanned==12 and MerchantItem1Name.r==1) end
assert(string.find(bg.buybackCount:GetText(),"12 / 12$"))
recent=0
MerchantFrame_Update()
assert(string.find(bg.buybackCount:GetText(),"0 / 12$"))
if arg[2] then
    assert(not MerchantItem1ItemButton:IsShown() and not MerchantItem12MoneyFrame:IsShown())
end
recent=1
MerchantFrame_Update()
checkPrices()
assert(not StackSplitFrame:IsShown() and not MerchantRepairAllButton:IsShown())
wheel(-1)
assert(MerchantFrame.page==2 and MerchantFrame.selectedTab==2)
call(MerchantFrame,"OnShow")
assert(bg.selectedTab==bg.Tabs[1] and MerchantRepairAllButton:IsShown())
StackSplitFrame.owner=CreateFrame()
StackSplitFrame:Show()
wheel(-1) wheel(-1)
assert(MerchantFrame.page==3 and StackSplitFrame:IsShown())
dofile("tests/panel_matrix.lua")(log,"merchant",function(w,h)
    checkPrices()
    wheel(1) wheel(1) wheel(1)
    assert(MerchantFrame.page==1 and MerchantItem1ItemButton:GetID()==1)
    wheel(-1) wheel(-1) wheel(-1)
    assert(MerchantFrame.page==3 and MerchantItem1ItemButton:GetID()==21)
    assert(bg.width>0 and bg.height>0 and bg.width<=w and bg.height+30<=h)
    assert(StackSplitFrame:IsShown())
end)
count=10
MerchantFrame_Update()
assert(MerchantFrame.page==1 and MerchantItem1ItemButton:GetID()==1)
StackSplitFrame.owner=MerchantItem1ItemButton
MerchantFrame:Hide()
assert(not StackSplitFrame:IsShown())
log("PASS: merchant page limits, quantity ownership, buyback, repair and reopen",arg[2] or "fixture")
