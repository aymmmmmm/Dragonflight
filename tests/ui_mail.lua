-- Run from Dragonflight with Lua 5.0.3. No real mail, inventory or currency.
local log = print
local file = assert(io.open("tests/native.lua", "r"))
local src = file:read("*a")
file:close()
assert(loadstring(string.sub(src, 1, string.find(src, "local N=DFUI.Tweaks", 1, true)-1)))()

local create, workers, buttons, slots = CreateFrame, {}, {}, {}
function CreateFrame(kind, name, parent)
    local f = create(kind, name)
    function f:GetFrameLevel() return self.level or 1 end
    function f:SetFrameLevel(v) self.level=v end
    function f:SetText(v) self.text=v end
    function f:GetText() return self.text or "" end
    function f:SetHeight(v) self.height=v end
    function f:SetWidth(v) self.width=v end
    function f:SetPoint(p,t,r,x,y) self.x,self.y=x,y end
    function f:Show() self.hidden=nil end
    function f:Hide() self.hidden=true end
    function f:IsVisible() return not self.hidden end
    function f:Disable() self.disabled=true end
    function f:Enable() self.disabled=nil end
    function f:GetChecked() return self.checked end
    function f:SetID(v) self.id=v; slots[v]=self end
    function f:GetID() return self.id end
    if kind=="Frame" and (parent==SendMailFrame or parent==InboxFrame) and parent then
        if not workers[parent] then workers[parent]=f end
    end
    return f
end
for name in string.gfind([[MailFrame InboxFrame InboxCloseButton MailFrameTab1 MailFrameTab2 OpenMailFrame
 SendMailFrame SendMailScrollFrame SendMailScrollChildFrame StationeryBackgroundLeft StationeryBackgroundRight
 SendMailMoneyFrame SendMailMoneyText SendMailMoney SendMailMoneyGold SendMailMoneySilver SendMailMoneyCopper
 SendMailMoneyGoldRight SendMailMoneySilverRight SendMailMoneyCopperRight SendMailSendMoneyButton SendMailCODButton
 SendMailHorizontalBarLeft SendMailPackageButton SendMailMailButton SendMailNameEditBox SendMailSubjectEditBox
 SendMailBodyEditBox GameTooltip]], "%w+") do CreateFrame("Frame",name) end
local env=DFUI:GetEnv()
env.CenterFrame=noop
DFUI.NewCallbacks=noop
local mailIcon,corner=CreateFrame(),CreateFrame()
function MailFrame:GetRegions() return mailIcon end
function mailIcon:GetObjectType() return "Texture" end
function mailIcon:GetTexture() return "Mail-Icon" end
function mailIcon:SetWidth(w) self.width=w end
function mailIcon:SetPoint(p,t,r,x,y) self.point,self.target,self.relative,self.x,self.y=p,t,r,x,y end
DFUI.CreatePaperDollFrame=function(name,parent,w,h)
    local f=CreateFrame("Frame",name,parent)
    f.width,f.height=w,h
    f.Bg=CreateFrame()
    f.edges={corner}
    f.AddTab=CreateFrame
    return f
end
DFUI.CreateRedButton=CreateFrame
DFUI.CreateRetailInset=CreateFrame
DFUI.StylePanelTitle=noop
DFUI.AttachMinimalScrolls=noop
DFUI.HidePanelTextures=noop
DFUI.SkinActionButtons=noop
DFUI.CreateActionButton=function(_,_,label,click)
    local f=CreateFrame()
    buttons[label]=function() click(f) end
    f.label=CreateFrame()
    function f:SetLabel(text) self.label:SetText(text) end
    return f
end

local now, money, cost, value, sent, native, cursor, actual, inventory = 0, 10000, 30, 0, 0, 0, nil, nil, {}
function GetTime() return now end
function GetMoney() return money end
function GetSendMailPrice() return cost end
function MoneyInputFrame_GetCopper() return value end
MoneyInputFrame_ClearFocus=noop
SendMailFrame_CanSend=noop
local attachment=CreateFrame()
function attachment:SetTexCoord(...) self.crop=arg end
function SendMailPackageButton:GetNormalTexture() return attachment end
function SendMailFrame_Update() attachment.crop=nil end
function GetContainerItemInfo(_,i)
    local it=inventory[i]
    if it then return it.texture,it.count,it.locked end
end
function GetContainerItemLink(_,i) return inventory[i] and inventory[i].link end
function PickupContainerItem(_,i) cursor=inventory[i] end
function CursorHasItem() return cursor~=nil end
function ClearCursor() cursor=nil end
function ClickSendMailItemButton()
    actual,cursor=cursor,actual
    SendMailFrame_Update()
end
function GetSendMailItem()
    if actual then return actual.name,actual.texture,actual.count end
    return nil,nil,0
end
local codState, cashState = 1, 1
function SetSendMailCOD(v) codState=v end
function SetSendMailMoney(v) cashState=v end
function SendMail(to,subject,body)
    assert(codState==0 and cashState==0)
    assert(to=="Receiver" and subject=="Test" and body=="Message")
    assert(actual and value==0 and not SendMailCODButton:GetChecked())
    sent=sent+1
    assert(actual.name=="Item"..sent)
end
SendMailMailButton:SetScript("OnClick",function() native=native+1 end)
local popup, prompt
function StaticPopup_Show(key,text) popup=StaticPopupDialogs[key]; prompt=text; return popup end
function StaticPopup_Hide() popup=nil end
function StaticPopup_Visible() return nil end
OpenMailFrame:Hide()
InboxPrevPageButton,InboxNextPageButton=CreateFrame(),CreateFrame()
INBOXITEMS_TO_DISPLAY=7
function InboxFrame_Update() InboxFrame.drawn=InboxFrame.pageNum end
local nativeRead,received=0,0
MailItem1Button=CreateFrame("CheckButton","MailItem1Button")
MailItem1Button:SetScript("OnClick",function() nativeRead=nativeRead+1 end)
OpenMailPackageButton=CreateFrame("Button","OpenMailPackageButton")
OpenMailPackageButton:SetScript("OnClick",function() received=received+1 end)
DFUI.modules.Mail.func()
do
    local count=15
    function GetInboxNumItems() return count end
    function InboxPrevPageButton:IsEnabled() return InboxFrame.pageNum>1 end
    function InboxNextPageButton:IsEnabled() return InboxFrame.pageNum*7<count end
    function InboxPrevPageButton:Click() InboxFrame.pageNum=InboxFrame.pageNum-1 end
    function InboxNextPageButton:Click() InboxFrame.pageNum=InboxFrame.pageNum+1 end
    InboxFrame.pageNum=1
    local wheel=assert(InboxFrame:GetScript("OnMouseWheel"))
    arg1=1 wheel() assert(InboxFrame.pageNum==1)
    arg1=-1 wheel() wheel() wheel() assert(InboxFrame.pageNum==3)
    count=14 InboxFrame_Update() assert(InboxFrame.drawn==2)
    count=0 InboxFrame_Update() assert(InboxFrame.drawn==1)
    assert(not SendMailFrame:GetScript("OnMouseWheel"))
end
SendMailFrame_Update()
assert(attachment.crop[1]==4/64 and attachment.crop[4]==60/64)
slots[1].icon.SetTexCoord=function(self,...) self.crop=arg end
assert(mailIcon.point=="CENTER" and mailIcon.target==corner and mailIcon.relative=="CENTER")
assert(mailIcon.x==.75 and mailIcon.y==-.75 and mailIcon.width==54 and mailIcon.height==54)
local sender, inbox = workers[SendMailFrame], workers[InboxFrame]
local function tick(f,delta)
    now=now+(delta or 1)
    if f:GetScript("OnUpdate") then f:GetScript("OnUpdate")() end
end
local function fire(f,e)
    event=e
    f:GetScript("OnEvent")()
end
local function add(i)
    inventory[i]={name="Item"..i,texture="t"..i,count=i,link="|Hitem:"..i.."|h[Item"..i.."]|h"}
    PickupContainerItem(0,i)
    ClickSendMailItemButton()
end
local function draft()
    SendMailNameEditBox:SetText("Receiver")
    SendMailSubjectEditBox:SetText("Test")
    SendMailBodyEditBox:SetText("Message")
end
local click=SendMailMailButton:GetScript("OnClick")
draft()
add(1)
click()
assert(native==1 and SendMailScrollFrame.height==198 and slots[7].hidden)
value=10
add(2)
assert(not SendMailCODButton.disabled)
value=0
SendMailCODButton.checked=1
add(2)
assert(not SendMailCODButton.disabled)
SendMailCODButton.checked=nil
add(2)
add(2)
this=slots[1]
this:GetScript("OnClick")()
assert(not SendMailCODButton.disabled)
for i=2,13 do add(i) end
assert(string.find(SendMailMoneyText.text,"12 封 · 逐封计费 · 约360铜",1,true))
assert(string.find(SendMailFrame.batchHelp.body,"不能寄钱"))
assert(not SendMailFrame.batchHelp.restriction.hidden and string.find(SendMailFrame.batchHelp.restriction.text,"不支持付款取信"))
local price=GetSendMailPrice
GetSendMailPrice=function() return nil end
SendMailFrame_Update()
assert(not string.find(SendMailMoneyText.text,"约"))
click()
assert(not popup and sent==0)
GetSendMailPrice=price
SendMailFrame_Update()
assert(slots[1].icon.crop[1]==4/64 and slots[1].icon.crop[4]==60/64)
log("PASS: first and batch attachments use the same crop")
this=SendMailMoneyGold
this:SetText("10")
this:GetScript("OnTextChanged")()
assert(this:GetText()=="")
money=359
click()
assert(not popup)
money=10000
assert(SendMailScrollFrame.height==154 and not slots[11].hidden and SendMailCODButton.disabled)
dofile("tests/panel_matrix.lua")(log,"mail",function(w,h)
    SendMailFrame_Update()
    assert(DFUI_MailBg.width<=w and DFUI_MailBg.height+30<=h)
    for i=1,11 do
        local s=slots[i]
        assert(not s.hidden and s.x>=0 and s.x+s.width<=DFUI_MailBg.width-44)
        assert(-s.y+s.height<=DFUI_MailBg.height-87)
        if i>=7 then assert(slots[i-6].y-s.y>=s.height) end
    end
    assert(SendMailScrollFrame.height==154 and SendMailCODButton.disabled)
end)
click()
assert(sent==0 and string.find(prompt,"12 封") and string.find(prompt,"3银60铜"))
popup.OnCancel()
tick(sender)
assert(sent==0)
click()
SendMailNameEditBox:SetText("Other")
popup.OnAccept()
tick(sender)
assert(sent==0)
draft()
click()
inventory[2].count=3
arg1=0
fire(sender,"BAG_UPDATE")
assert(slots[1].invalid and string.find(slots[1].count:GetText(),"!",1,true))
local oldItem=inventory[2]
inventory[2]=inventory[3]
SendMailFrame_Update()
assert(slots[1].invalid)
inventory[2]=oldItem
popup.OnAccept()
tick(sender)
assert(sent==0)
inventory[2].count=2
fire(sender,"ITEM_LOCK_CHANGED")
assert(not slots[1].invalid and tostring(slots[1].count:GetText())=="2")
log("PASS: mail detects changed stack or replacement and restores original attachment")
click()
popup.OnAccept()
for i=1,12 do
    tick(sender)
    tick(sender)
    tick(sender)
    assert(sent==i)
    actual=nil
    SendMailNameEditBox:SetText("")
    fire(sender,"MAIL_SEND_SUCCESS")
end
assert(not sender:GetScript("OnUpdate") and SendMailScrollFrame.height==198)
local function batch()
    draft()
    add(sent+1)
    add(sent+2)
    click()
    popup.OnAccept()
    tick(sender)
    assert(sender:GetScript("OnUpdate"))
end
batch()
fire(sender,"MAIL_FAILED")
tick(sender)
assert(sent==13 and not sender:GetScript("OnUpdate"))
actual=nil
batch()
actual=nil
fire(sender,"MAIL_SEND_SUCCESS")
cost=50
tick(sender)
tick(sender)
assert(sent==14 and not sender:GetScript("OnUpdate"))
actual=nil
cost=30
batch()
tick(sender,15)
assert(sent==15 and not sender:GetScript("OnUpdate"))
actual=nil
batch()
buttons["停止寄送"]()
tick(sender)
assert(sent==16 and sender:GetScript("OnUpdate"))
fire(sender,"MAIL_SEND_SUCCESS")
tick(sender)
assert(sent==16 and not sender:GetScript("OnUpdate"))
actual=nil
batch()
SendMailFrame:GetScript("OnHide")()
tick(sender)
assert(sent==17 and not sender:GetScript("OnUpdate"))
click()
assert(native==1,"reopening the send tab allowed a second send before the receipt")
fire(sender,"MAIL_SEND_SUCCESS")
click()
assert(native==2)
actual=nil
batch()
SendMailFrame:GetScript("OnHide")()
tick(sender,13)
click()
assert(native==3,"missing send response permanently blocked the send tab")
actual=nil
draft()
add(30) add(31) add(32) add(33)
this=slots[2]
this:GetScript("OnMouseDown")()
this=slots[1]
this:GetScript("OnClick")()
this=slots[2]
this:GetScript("OnClick")()
assert(tostring(slots[2].count:GetText())=="33","removed the replacement attachment")
SendMailFrame:GetScript("OnHide")()

local mail={{money=10},{cod=50,item=true},{gm=true,item=true},{},{item=true,money=20}}
local claims={}
InboxFrame.pageNum=1
function GetInboxNumItems() return table.getn(mail) end
function GetInboxHeaderInfo(i)
    local t=assert(mail[i])
    return nil,nil,t.sender,t.subject,t.money or 0,t.cod or 0,nil,t.item,nil,nil,nil,nil,t.gm
end
function TakeInboxMoney(i) table.insert(claims,"money"..i) end
function TakeInboxItem(i) table.insert(claims,"item"..i) end
do
    local shift,ctrl,alt,preview=true,false,false
    function IsShiftKeyDown() return shift end
    function IsControlKeyDown() return ctrl end
    function IsAltKeyDown() return alt end
    function GetInboxItem() return "Gloves","icon",1 end
    function GetInboxItemLink() return "item:123" end
    ChatFrameEditBox={IsVisible=function() return true end,Insert=function(s,v) s.link=v end}
    function DressUpItemLink(v) preview=v end
    local function click(b)
        this,arg1=b,"LeftButton"
        b:GetScript("OnClick")()
    end
    InboxFrame.openMailID=5
    click(OpenMailPackageButton)
    assert(received==0 and ChatFrameEditBox.link=="item:123")
    shift,ctrl=false,true
    click(OpenMailPackageButton)
    assert(received==0 and preview=="item:123")
    local link=GetInboxItemLink
    GetInboxItemLink=nil
    preview=nil
    click(OpenMailPackageButton)
    assert(received==0 and not preview)
    shift,ctrl=true,false
    click(OpenMailPackageButton)
    assert(received==0 and ChatFrameEditBox.link=="Gloves")
    GetInboxItemLink,shift=link,false
    ctrl,alt=false,true
    click(OpenMailPackageButton)
    assert(received==0)
    alt=false
    click(OpenMailPackageButton)
    assert(received==1)
    shift=true
    InboxFrame.openMailID=0
    for _,i in ipairs({2,3,5}) do
        MailItem1Button.index=i
        click(MailItem1Button)
    end
    assert(nativeRead==2 and table.concat(claims,",")=="money5")
    mail[5].money=0
    tick(inbox)
    mail[5].item=nil
    tick(inbox)
    assert(table.concat(claims,",")=="money5,item5" and not inbox:GetScript("OnUpdate"))
    mail[5].item,mail[5].money,claims=true,20,{}
    click(MailItem1Button)
    mail[5].money=0
    function GetInboxItem() return "Boots","other",1 end
    tick(inbox)
    assert(table.concat(claims,",")=="money5" and not inbox:GetScript("OnUpdate"))
    mail[5].money,claims=20,{}
    shift=false
end
buttons["全部打开"]()
tick(inbox)
tick(inbox)
assert(table.getn(claims)==1)
mail[5].money=0
tick(inbox)
table.remove(mail,5)
tick(inbox)
mail[1].money=0
tick(inbox)
assert(table.concat(claims,",")=="money5,item5,money1" and not inbox:GetScript("OnUpdate"))
mail[1].money=25
buttons["全部打开"]()
tick(inbox)
fire(inbox,"MAIL_FAILED")
tick(inbox)
assert(table.getn(claims)==4 and not inbox:GetScript("OnUpdate"))
buttons["全部打开"]()
tick(inbox)
tick(inbox,10)
assert(table.getn(claims)==5 and not inbox:GetScript("OnUpdate"))
claims={}
buttons["全部打开"]()
tick(inbox)
buttons["全部打开"]()
buttons["全部打开"]()
tick(inbox)
assert(table.concat(claims,",")=="money1","restart duplicated an unconfirmed claim")
fire(inbox,"MAIL_CLOSED")
buttons["全部打开"]()
tick(inbox)
assert(table.concat(claims,",")=="money1","reopening mailbox duplicated an unconfirmed claim")
mail[1].money=0
tick(inbox)
assert(not inbox:GetScript("OnUpdate"))
mail={{sender="B",subject="Other"},{money=10,sender="A",subject="One"}}
claims={}
buttons["全部打开"]()
tick(inbox)
table.remove(mail,1)
tick(inbox)
assert(table.concat(claims,",")=="money2","deletion shifted a pending claim to a new slot")
fire(inbox,"MAIL_FAILED")
for _,change in ipairs({"sender","subject","count"}) do
    mail={{money=10,sender="A",subject="One"}}
    claims={}
    buttons["全部打开"]()
    tick(inbox)
    mail[1].money,mail[1].item=0,true
    if change=="count" then table.insert(mail,{money=5}) else mail[1][change]="B" end
    tick(inbox)
    assert(table.concat(claims,",")=="money1" and not inbox:GetScript("OnUpdate"))
end
log("PASS: DFUI mail layout, 12 sends, postage, payment guards, failures, cancellation and inbox collection")
