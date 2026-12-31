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
    MerchantBuyBackItemSlotTexture MerchantBuyBackItemNameFrame
    BuybackFrameTopLeft BuybackFrameTopRight BuybackFrameBotLeft BuybackFrameBotRight StackSplitFrame GameTooltip]],"%w+") do
    CreateFrame("Frame",name)
end
for i=1,12 do
    for _,suffix in ipairs({"","Name","NameFrame","SlotTexture","ItemButton","MoneyFrame"}) do CreateFrame("Button","MerchantItem"..i..suffix) end
    -- Stock MerchantItemTemplate, ItemButtonTemplate and SmallMoneyFrameTemplate.
    local key="MerchantItem"..i
    _G[key]:SetWidth(153)
    _G[key]:SetHeight(44)
    if math.mod(i,2)==0 then _G[key]:SetPoint("TOPLEFT",_G["MerchantItem"..(i-1)],"TOPRIGHT",12,0) end
    _G[key.."Name"]:SetPoint("LEFT",_G[key.."SlotTexture"],"RIGHT",-5,7)
    _G[key.."Name"]:SetWidth(100)
    _G[key.."Name"]:SetHeight(30)
    _G[key.."ItemButton"]:SetWidth(37)
    _G[key.."MoneyFrame"]:SetHeight(13)
    _G[key.."MoneyFrame"]:SetPoint("BOTTOMLEFT",_G[key.."NameFrame"],"BOTTOMLEFT",2,31)
    local plate=_G[key.."NameFrame"]
    function plate:SetTexture() error("stock merchant label texture replaced") end
    function plate:SetVertexColor(r,g,b) self.r,self.g,self.b=r,g,b end
    function plate:GetVertexColor() return self.r,self.g,self.b end
end
MerchantBuyBackItem:SetPoint("TOPLEFT",MerchantItem10,"BOTTOMLEFT",0,-53)
MerchantBuyBackItemName:SetPoint("LEFT",MerchantBuyBackItemSlotTexture,"RIGHT",-5,10)
MerchantBuyBackItemName:SetWidth(90)
MerchantBuyBackItemName:SetHeight(30)
MerchantBuyBackItemMoneyFrame:SetPoint("BOTTOMLEFT",MerchantBuyBackItemNameFrame,"BOTTOMLEFT",0,25)
MerchantRepairItemButton:SetPoint("RIGHT",MerchantRepairAllButton,"LEFT",-2,0)
function SetMoneyFrameColor(key,r,g,b)
    assert(r==g and r==b)
    _G[key].priceColor=r
end
function UIDropDownMenu_SetWidth(width,frame)
    frame:SetWidth(width+50)
    local arrow=CreateFrame("Button",frame:GetName().."Button",frame)
    function arrow:EnableMouse(on) self.mouse=on end
    arrow:SetScript("OnClick",function() error("unexpected filter click") end)
end
function UIDropDownMenu_SetText(text,frame) frame:SetText(text) end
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
function MerchantFrame:GetRegions() return border,MerchantFrameBottomRightBorder,MerchantFramePortrait,BuybackFrameTopLeft end
for _,part in ipairs({border,MerchantFrameBottomRightBorder,BuybackFrameTopLeft}) do
    function part:GetObjectType() return "Texture" end
    function part:GetTexture() return "Interface\\MerchantFrame\\"..self:GetName() end
    function part:SetTexture(value) self.cleared=value==nil end
end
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
function GetBuybackItemInfo(i)
    if i>0 and i<=recent then return GetMerchantItemInfo(i) end
end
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
MERCHANT_BUYBACK="From vendor"
if arg[2] then
    dofile(arg[2])
else
    MERCHANT_ITEMS_PER_PAGE=10
    function MerchantFrame_Update()
        local page=MerchantFrame.page
        local selling=MerchantFrame.selectedTab==1
        MerchantItem1ItemButton:SetID(selling and ((page-1)*10+1) or 1)
        if selling and repair then MerchantRepairAllButton:Show() else MerchantRepairAllButton:Hide() end
        for _,b in ipairs({MerchantFrameBottomLeftBorder,MerchantFrameBottomRightBorder,MerchantBuyBackItem}) do
            if selling then b:Show() else b:Hide() end
        end
        MerchantPageText:SetText(format(MERCHANT_PAGE_NUMBER,page,ceil(count/10)))
        for _,b in ipairs({MerchantPrevPageButton,MerchantNextPageButton,MerchantPageText}) do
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
    strfind=string.find
    function SetItemButtonCount(btn,n) btn.count=n end
    this=MerchantItem1ItemButton
    MerchantItemButton_OnLoad()
end
local shiftAtLoad=IsShiftKeyDown
IsShiftKeyDown=noop
local activated,shifted=0,0
-- 原生脚本调用全局 MerchantItemButton_OnClick，批量购买插件靠替换它接管 Shift 点击。
MerchantItem1ItemButton:SetScript("OnClick",function()
    if IsShiftKeyDown() then
        shifted=shifted+1
        if arg[3] then return MerchantItemButton_OnClick(arg1) end
        OpenStackSplitFrame(20,MerchantItem1ItemButton,"BOTTOMLEFT","TOPLEFT",size)
        return
    end
    activated=activated+1
end)
run("Merchant")
local bg=DFUI_MerchantBg
local function checkFooter(selling)
    assert(border:IsShown()==selling and MerchantFrameBottomRightBorder:IsShown()==selling)
    assert(MerchantBuyBackItem:IsShown()==selling)
    assert(not bg.recentLabel and not bg.section and not bg.buybackCount)
    assert(DFUI_MerchantLootFilter:IsShown() and DFUI_MerchantLootFilter:GetText()==UnitClass("player"))
    assert(DFUI_MerchantLootFilter.width==182 and DFUI_MerchantLootFilter.x==0 and DFUI_MerchantLootFilter.y==-28)
    assert(DFUI_MerchantLootFilterButton.mouse==false and not DFUI_MerchantLootFilterButton:GetScript("OnClick"))
end
local function checkPrices()
    for i=1,12 do
        local key="MerchantItem"..i
        local label,money=_G[key.."Name"],_G[key.."MoneyFrame"]
        assert(money.anchorTarget==_G[key.."NameFrame"] and money.x==2 and money.y==31)
        assert(label.anchorTarget==_G[key.."SlotTexture"] and label.x==-5 and label.y==7)
        assert(label.width==100 and label.height==30)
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
do
    local btn=MerchantItem1ItemButton
    local oldShow,oldHide,oldBuy,oldBack,oldDress,oldCtrl,oldInv,oldMax=StaticPopup_Show,StaticPopup_Hide,
        BuyMerchantItem,BuybackItem,DressUpItemLink,IsControlKeyDown,DFUI.Inventory,GetMerchantItemMaxStack
    local prompt,accepted,spent,preview,warning
    DFUI.Inventory={Message=function(_,s) warning=s end}
    function StaticPopup_Show(key,text)
        prompt,accepted=text,StaticPopupDialogs[key].OnAccept
        return true
    end
    function StaticPopup_Hide() prompt=nil end
    function BuyMerchantItem(id,n) assert(id==1); spent=n end
    function BuybackItem(id) returned=id end
    function DressUpItemLink(link) preview=link end
    cash,price=1000000,499999
    call(btn,"OnClick","RightButton")
    assert(activated==2 and not prompt)
    price=500000
    call(btn,"OnClick","RightButton")
    assert(activated==2 and not spent and string.find(prompt,"50 金",1,true))
    accepted(); accepted()
    assert(spent==1)
    spent=nil
    call(btn,"OnClick","RightButton")
    price=500001
    accepted()
    assert(not spent and warning)
    warning=nil
    price=250000
    OpenStackSplitFrame(20,btn,"BOTTOMLEFT","TOPLEFT",1)
    btn:SplitStack(2)
    StackSplitFrame:Hide()
    assert(not bought and not spent and string.find(prompt,"×2",1,true))
    accepted()
    assert(spent==2)
    local oldInfo,oldCount=GetItemInfo,btn.count
    function GetItemInfo() return "Test1","item:1",1,1,"Test","Group",20 end
    spent,prompt,price,stock,btn.numInStock=nil,nil,500000,1,0
    IsShiftKeyDown=function() return true end
    call(btn,"OnClick","RightButton")
    assert(shifted==0 and not spent and not prompt and not StackSplitFrame:IsShown(),"stale stock reached native purchase")
    price,stock,btn.numInStock=250000,-1,-1
    spent,size,btn.count=nil,5,5
    IsShiftKeyDown=function() return true end
    call(btn,"OnClick","RightButton")
    assert(shifted==1,"Shift click must reach the original click script")
    assert(StackSplitFrame:IsShown())
    IsShiftKeyDown=noop
    if arg[3] then
        arg1=1
        StackSplitFrame_OnMouseWheel()
        assert(StackSplitFrame.split==10)
        StackSplitFrameOkay_Click()
    else
        btn:SplitStack(10)
        StackSplitFrame:Hide()
    end
    assert(not spent and string.find(prompt,"×10",1,true) and string.find(prompt,"50 金",1,true))
    cash=499999
    accepted()
    assert(not spent)
    cash=1000000
    OpenStackSplitFrame(20,btn,"BOTTOMLEFT","TOPLEFT",5)
    btn:SplitStack(10)
    StackSplitFrame:Hide()
    accepted()
    assert(spent==2)
    GetItemInfo,btn.count,size=oldInfo,oldCount,1
    spent=nil
    price=500000
    IsShiftKeyDown=function() return true end
    function GetMerchantItemMaxStack() return 1 end
    call(btn,"OnClick","RightButton")
    assert(activated==2 and shifted==1 and not spent and not StackSplitFrame:IsShown())
    IsShiftKeyDown=noop
    IsControlKeyDown=function() return true end
    call(quick,"OnClick","LeftButton")
    assert(warning and not preview and returned==0)
    local oldSlots,oldLink,oldInfo=GetContainerNumSlots,GetContainerItemLink,GetContainerItemInfo
    function GetContainerNumSlots(bag) return bag==0 and 1 or 0 end
    function GetContainerItemLink(_,slot) return "|Hitem:"..slot.."|h[Test1]|h" end
    function GetContainerItemInfo() return "Icon",1 end
    call(MerchantFrame,"OnShow")
    call(quick,"OnClick","LeftButton")
    assert(preview==GetContainerItemLink(0,1) and returned==0)
    preview,warning=nil,nil
    function GetContainerNumSlots(bag) return bag==0 and 2 or 0 end
    call(MerchantFrame,"OnShow")
    call(quick,"OnClick","LeftButton")
    assert(not preview and warning and returned==0)
    GetContainerNumSlots,GetContainerItemLink,GetContainerItemInfo=oldSlots,oldLink,oldInfo
    function GetBuybackItemLink() return "item:101" end
    call(quick,"OnClick","LeftButton")
    assert(preview=="item:101" and returned==0)
    IsControlKeyDown=noop
    call(quick,"OnClick","RightButton")
    assert(returned==0)
    accepted()
    assert(returned==1)
    GetBuybackItemLink,returned,cash,price=nil,0,1000,10
    StaticPopup_Show,StaticPopup_Hide,BuyMerchantItem,BuybackItem,DressUpItemLink,IsControlKeyDown,
        DFUI.Inventory,GetMerchantItemMaxStack=oldShow,oldHide,oldBuy,oldBack,oldDress,oldCtrl,oldInv,oldMax
    log("PASS merchant: threshold, stale offer, quantity, single/preview/buyback and modifier safety")
end
assert(BuybackFrameTopLeft.cleared and not border.cleared and not MerchantFrameBottomRightBorder.cleared)
assert(border.anchorTarget==bg and border.x==1 and border.y==26)
assert(bg.selectedTab==bg.Tabs[1] and MerchantRepairAllButton:IsShown())
assert(DFUI_MerchantInset:IsShown() and DFUI_MerchantInset.x==-6 and DFUI_MerchantInset.y==26)
checkFooter(true)
assert(MerchantItem1.x==11 and MerchantItem1.y==-69 and MerchantItem2.x==12 and MerchantItem12.x==12)
assert(MerchantBuyBackItem.anchorTarget==MerchantItem10 and MerchantBuyBackItem.y==-53)
assert(MerchantMoneyFrame.x==-6 and MerchantMoneyFrame.y==10)
assert(MerchantBuyBackItemName.width==90 and MerchantBuyBackItemName.height==30 and MerchantBuyBackItemName.y==10)
assert(MerchantBuyBackItemMoneyFrame.x==0 and MerchantBuyBackItemMoneyFrame.y==25)
assert(MerchantRepairAllButton.x==160 and MerchantRepairAllButton.y==32 and MerchantRepairItemButton.x==-2)
assert(MerchantRepairText.anchorPoint=="BOTTOMLEFT" and MerchantRepairText.x==14 and MerchantRepairText.y==45)
assert(MerchantNextPageButton.x==310 and MerchantPrevPageButton.x==25 and MerchantPageText.y==86)
assert(MerchantPageText:GetText()==(GetLocale()=="zhCN" and "页数 1/3" or "1 / 3"))
cash=price-1
assert(rawget(bg,"PLAYER_MONEY"))
call(bg,"OnEvent")
assert(MerchantItem1MoneyFrame.priceColor==.6)
cash=1000
call(bg,"OnEvent")
assert(MerchantItem1MoneyFrame.priceColor==1)
if arg[2] then
    assert(MerchantItem3.y==-8 and MerchantRepairText:IsShown() and MerchantRepairItemButton:IsShown())
    assert(MerchantBuyBackItemName:GetText()=="Test1" and MerchantBuyBackItemMoneyFrame:IsShown())
    usable=nil
    MerchantFrame_Update()
    assert(MerchantItem1ItemButton.r==.9 and MerchantItem1ItemButton.g==0 and MerchantItem1NameFrame.g==0)
    stock=0
    MerchantFrame_Update()
    assert(MerchantItem1ItemButton.r==.5 and MerchantItem1ItemButton.g==0)
    usable,stock=true,-1
    MerchantFrame_Update()
    assert(MerchantItem1ItemButton.g==1)
end
repair=false
MerchantFrame_Update()
checkFooter(true)
assert(not MerchantRepairAllButton:IsShown())
if arg[2] then
    assert(not MerchantRepairText:IsShown() and MerchantBuyBackItemName:GetText()=="Test1")
end
recent=0
MerchantFrame_Update()
checkFooter(true)
if arg[2] then assert(MerchantBuyBackItemName:GetText()=="" and not MerchantBuyBackItemMoneyFrame:IsShown()) end
repair,recent=true,1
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
    IsShiftKeyDown=shiftAtLoad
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
assert(DFUI_MerchantInset.y==26 and not MerchantPageText:IsShown())
checkFooter(false)
if arg[2] then
    assert(MerchantItem3.y==-15 and MerchantItem11:IsShown() and MerchantItem12:IsShown())
    assert(MerchantNameText:GetText()==MERCHANT_BUYBACK and not MerchantRepairText:IsShown())
    assert(not MerchantRepairItemButton:IsShown() and MerchantItem1MoneyFrame.priceColor==1)
end
assert(MerchantItem1Name.r==.62 and normal.alpha==.9)
tipQuality=2
MerchantFrame_Update()
assert(MerchantItem1Name.r==.12 and normal.alpha==0)
tipQuality=nil
MerchantFrame_Update()
assert(MerchantItem1Name.g==DFUI.Typography.gold[2] and normal.alpha==.9)
tipQuality=1
recent=12
MerchantFrame_Update()
if arg[2] then assert(scanned==12 and MerchantItem1Name.r==1) end
checkFooter(false)
recent=0
MerchantFrame_Update()
checkFooter(false)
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
checkFooter(true)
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
    assert(bg.width==336 and bg.height==444 and bg.width<=w and bg.height+30<=h)
    assert(MerchantPageText:GetText()==(GetLocale()=="zhCN" and "页数 3/3" or "3 / 3"))
    checkFooter(true)
    assert(StackSplitFrame:IsShown())
end)
count=10
MerchantFrame_Update()
assert(MerchantFrame.page==1 and MerchantItem1ItemButton:GetID()==1)
assert(not MerchantPageText:IsShown() and not MerchantNextPageButton:IsShown() and not MerchantPrevPageButton:IsShown())
StackSplitFrame.owner=MerchantItem1ItemButton
MerchantFrame:Hide()
assert(not rawget(bg,"PLAYER_MONEY"))
assert(not StackSplitFrame:IsShown())
do
    MerchantFrame:Show()
    MerchantFrame.page,MerchantFrame.selectedTab=1,1
    local btn=MerchantItem1ItemButton
    item,size,stock,price=22,5,-1,10
    btn.count=5
    local clock,coins,owned,calls=0,1000,0,0
    function IsShiftKeyDown() return true end
    IsControlKeyDown=IsShiftKeyDown
    IsAltKeyDown,CursorHasItem,CursorHasSpell,CursorHasMoney,SpellIsTargeting,UnitAffectingCombat=noop,noop,noop,noop,noop,noop
    DEFAULT_CHAT_FRAME={AddMessage=noop}
    function GetTime() return clock end
    function GetMoney() return coins end
    function GetContainerNumSlots(bag) return bag==0 and 8 or 0 end
    function GetContainerItemInfo(bag,slot) if slot<=owned/20 then return "Icon",20 end end
    function GetContainerItemLink() return "item:22" end
    function GetItemInfo() return "Test1","item:22",1,1,"","",20 end
    function BuyMerchantItem(id,n) assert(id==1 and n==4); calls=calls+1 end
    DFUI:SetTempDB("Merchant","bulkBuy",true)
    local function offer()
        press()
        call(btn,"OnClick","RightButton")
    end
    offer()
    local f=DFUIBulkPurchase
    assert(f:IsShown() and calls==0)
    local function step(t) clock=clock+t call(f,"OnUpdate") end
    call(f.more,"OnClick")
    price=11
    call(f.buy,"OnClick")
    assert(not f:IsShown() and calls==0)
    price=10
    offer()
    call(f.more,"OnClick")
    call(f.buy,"OnClick")
    step(.2)
    assert(calls==1)
    owned=20 step(.2) step(.2)
    assert(calls==1)
    coins=960 step(.2) step(.2)
    assert(calls==2)
    step(4) step(.2)
    assert(not f:IsShown() and calls==2)
    offer()
    call(f.buy,"OnClick")
    owned,coins=40,920
    step(.2)
    assert(not f:IsShown() and calls==3)
    coins=39 offer()
    assert(not f:IsShown())
    coins,stock=920,3 offer()
    assert(not f:IsShown())
    stock,owned=-1,160 offer()
    assert(not f:IsShown())
    owned=40 offer()
    call(f.more,"OnClick")
    call(f.buy,"OnClick")
    call(f.cancel,"OnClick")
    owned,coins=60,880
    step(.2) step(.2)
    assert(not f:IsShown() and calls==4)
    offer()
    DFUI:SetTempDB("Merchant","bulkBuy",false)
    assert(not f:IsShown() and calls==4)
    log("PASS: vendor bundles, confirmation, price changes, delayed receipts, timeout and toggle")
end
log("PASS: merchant page limits, quantity ownership, buyback, repair and reopen",arg[2] or "fixture")
