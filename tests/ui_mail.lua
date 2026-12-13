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
DFUI.CreatePaperDollFrame=function()
    local f=CreateFrame()
    f.Bg=CreateFrame()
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
SendMailFrame_Update=noop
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
DFUI.modules.Mail.func()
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
this=SendMailMoneyGold
this:SetText("10")
this:GetScript("OnTextChanged")()
assert(this:GetText()=="")
money=359
click()
assert(not popup)
money=10000
assert(SendMailScrollFrame.height==154 and not slots[11].hidden and SendMailCODButton.disabled)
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
popup.OnAccept()
tick(sender)
assert(sent==0)
inventory[2].count=2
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

local mail={{money=10},{cod=50,item=true},{gm=true,item=true},{},{item=true,money=20}}
local claims={}
InboxFrame.pageNum=1
function GetInboxNumItems() return table.getn(mail) end
function GetInboxHeaderInfo(i)
    local t=assert(mail[i])
    return nil,nil,nil,nil,t.money or 0,t.cod or 0,nil,t.item,nil,nil,nil,nil,t.gm
end
function TakeInboxMoney(i) table.insert(claims,"money"..i) end
function TakeInboxItem(i) table.insert(claims,"item"..i) end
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
log("PASS: DFUI mail layout, 12 sends, postage, payment guards, failures, cancellation and inbox collection")
