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
local cachedInboxUpdate
function CheckInbox() if cachedInboxUpdate then cachedInboxUpdate() end end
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
assert(string.find(SendMailMoneyText.text,string.format(DFUI.L("%d 封 · 逐封计费"),12).." · "..string.format(DFUI.L("约%d铜"),360),1,true))
assert(SendMailFrame.batchHelp.body==DFUI.L("拖入背包物品或右键添加，点击队列物品移除。最多 12 封，每封一组物品。不能寄钱或付款取信，已寄出无法撤销。"))
assert(not SendMailFrame.batchHelp.restriction.hidden and SendMailFrame.batchHelp.restriction.text==DFUI.L("不寄钱 · 不支持付款取信"))
local price=GetSendMailPrice
GetSendMailPrice=function() return nil end
SendMailFrame_Update()
assert(not string.find(SendMailMoneyText.text,string.format(DFUI.L("约%d铜"),360),1,true))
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
assert(sent==0 and string.find(prompt,string.format(DFUI.L("寄给 %s，共 %d 封。"),SendMailNameEditBox:GetText(),12),1,true) and string.find(prompt,string.format(DFUI.L("%d金%d银%d铜"),0,3,60),1,true) and string.find(prompt,DFUI.L("已寄出的邮件无法撤销。"),1,true))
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
buttons[DFUI.L("停止寄送")]()
tick(sender)
assert(sent==16 and sender:GetScript("OnUpdate"))
fire(sender,"MAIL_SEND_SUCCESS")
actual=nil -- Native cleanup can run after the receipt, before the next update.
tick(sender)
assert(sent==16 and not sender:GetScript("OnUpdate"))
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

-- A successful first letter does not mean the next physical slot is unlocked.
-- Count real calls, not just UI progress. Keep assertions outside guardedSend.
do
    local pickup,submit,chat=PickupContainerItem,SendMail,DEFAULT_CHAT_FRAME.AddMessage
    local calls,takes,last
    function DEFAULT_CHAT_FRAME:AddMessage(text) last=text end
    function SendMail(to,subject,body)
        table.insert(calls,{item=actual,to=to,subject=subject,body=body})
    end
    function PickupContainerItem(bag,slot)
        if table.getn(calls)>0 then table.insert(takes,bag..":"..slot) end
        pickup(bag,slot)
    end
    local function check(text)
        assert(last and string.find(last,text,1,true),text.." / "..tostring(last))
        assert(not string.find(last,"Receiver") and not string.find(last,"Message"))
    end
    local function startPair()
        actual,cursor,calls,takes,last=nil,nil,{},{},nil
        draft()
        add(1) add(2)
        click()
    end
    -- MAIL_FAILED can arrive after success, before the next SendMail call.
    -- Reproduce the reported second slot (0/10) and a full five-letter run.
    for _,order in ipairs({{1,10},{1,10,4,8,6}}) do
        actual,cursor,calls,takes,last=nil,nil,{},{},nil
        draft()
        for _,slot in ipairs(order) do add(slot) end
        click()
        popup.OnAccept()
        tick(sender,.01)
        for i,slot in ipairs(order) do
            assert(table.getn(calls)==i and calls[i].item==inventory[slot] and calls[i].to=="Receiver")
            actual=nil
            SendMailNameEditBox:SetText("")
            fire(sender,"MAIL_SEND_SUCCESS")
            if i<table.getn(order) then
                fire(sender,"MAIL_FAILED")
                assert(sender:GetScript("OnUpdate"),tostring(last))
                tick(sender,.61)
                assert(table.getn(takes)==i and takes[i]=="0:"..order[i+1])
                fire(sender,"MAIL_FAILED")
                tick(sender,.21)
            end
        end
        tick(sender,13)
        assert(not sender:GetScript("OnUpdate") and table.getn(calls)==table.getn(order))
        check(table.getn(order).."/"..table.getn(order))
    end
    log("PASS: MAIL_FAILED between submissions preserves 2/2 and 5/5 in order")
    local function begin()
        startPair()
        popup.OnAccept()
        popup.OnAccept()
        tick(sender,.01)
        assert(table.getn(calls)==1 and calls[1].item==inventory[1])
        actual=nil
        SendMailNameEditBox:SetText("")
        fire(sender,"MAIL_SEND_SUCCESS")
        fire(sender,"MAIL_SEND_SUCCESS")
        inventory[2].locked=1
        tick(sender,.61)
        assert(sender:GetScript("OnUpdate"),"temporary lock discarded the rest of the batch")
        assert(not actual and not cursor and table.getn(takes)==0 and table.getn(calls)==1)
        return inventory[2]
    end
    local function unlock(item)
        item.locked=nil
        fire(sender,"ITEM_LOCK_CHANGED")
        fire(sender,"BAG_UPDATE")
        assert(table.getn(takes)==0 and table.getn(calls)==1)
        tick(sender,.02)
    end
    local function stopped(reason)
        assert(not sender:GetScript("OnUpdate"))
        check(reason)
        check("1/2")
        check(DFUI.L("已提交").." 1")
        fire(sender,"MAIL_SEND_SUCCESS")
        tick(sender,15)
        assert(not sender:GetScript("OnUpdate") and table.getn(calls)==1)
    end
    local item=begin()
    tick(sender,2)
    unlock(item)
    assert(actual==item and table.concat(takes,",")=="0:2")
    tick(sender,.1)
    assert(table.getn(calls)==1)
    tick(sender,.11)
    click()
    tick(sender,2)
    assert(table.getn(calls)==2 and calls[2].item==item and calls[2].to=="Receiver")
    assert(calls[2].subject=="Test" and calls[2].body=="Message")
    actual=nil
    fire(sender,"MAIL_SEND_SUCCESS")
    fire(sender,"MAIL_SEND_SUCCESS")
    tick(sender,15)
    check("2/2")
    assert(not sender:GetScript("OnUpdate") and table.getn(calls)==2 and table.getn(takes)==1)

    -- A synchronous callback while clearing money must not submit twice.
    item=begin()
    unlock(item)
    local reset=SetSendMailMoney
    SetSendMailMoney=function(n)
        SetSendMailMoney=reset
        reset(n)
        tick(sender,0)
    end
    tick(sender,.21)
    assert(SetSendMailMoney==reset and table.getn(calls)==2 and calls[2].item==item)
    actual=nil
    fire(sender,"MAIL_SEND_SUCCESS")
    check("2/2")

    -- Keep confirmation strict. A lock is only waitable after the batch was accepted.
    startPair()
    inventory[2].locked=1
    popup.OnAccept()
    tick(sender)
    check(DFUI.L("背包格锁定"))
    assert(table.getn(calls)==0 and not sender:GetScript("OnUpdate"))
    SendMailFrame:GetScript("OnHide")()

    for _,test in ipairs({
        {DFUI.L("物品链接改变"),function(it) it.link="|Hitem:2:99|h[Item2]|h" end},
        {DFUI.L("物品数量改变"),function(it) it.count=1 end},
        {DFUI.L("物品图标改变"),function(it) it.texture="other" end},
        {DFUI.L("原格无物品链接"),function() inventory[2]=nil end},
    }) do
        item=begin()
        test[2](item)
        unlock(item)
        stopped(test[1])
        assert(table.getn(takes)==0 and not actual and not cursor)
    end
    item=begin()
    tick(sender,9.3)
    assert(sender:GetScript("OnUpdate") and table.getn(takes)==0)
    tick(sender,.1)
    stopped(DFUI.L("等待背包格解锁超时，已停止"))
    item.locked=nil
    fire(sender,"ITEM_LOCK_CHANGED")
    tick(sender)
    assert(table.getn(takes)==0)
    for _,stop in ipairs({"停止寄送","切页","关闭邮箱","鼠标物品"}) do
        item=begin()
        if stop=="停止寄送" then buttons[DFUI.L(stop)]()
        elseif stop=="切页" then SendMailFrame:GetScript("OnHide")()
        elseif stop=="关闭邮箱" then fire(sender,"MAIL_CLOSED")
        else cursor={}; tick(sender,.1) end
        unlock(item)
        stopped(stop=="鼠标物品" and DFUI.L("鼠标正持有物品，已停止") or DFUI.L("已确认寄出"))
        assert(table.getn(takes)==0 and (stop~="鼠标物品" or cursor))
    end
    item=begin()
    unlock(item)
    actual={name="Wrong",texture=item.texture,count=item.count}
    tick(sender,.21)
    stopped(DFUI.L("实际附件不符，已停止"))
    local link=GetSendMailItemLink
    function GetSendMailItemLink() return actual and actual.link end
    item=begin()
    unlock(item)
    actual={name=item.name,texture=item.texture,count=item.count,link="|Hitem:2:99|h[Item2]|h"}
    tick(sender,.21)
    stopped(DFUI.L("实际附件不符，已停止"))
    GetSendMailItemLink=link

    -- A synchronous close from a pickup hook must not attach or submit anything.
    local observed=PickupContainerItem
    item=begin()
    PickupContainerItem=function(b,s)
        observed(b,s)
        fire(sender,"MAIL_CLOSED")
    end
    unlock(item)
    PickupContainerItem=observed
    stopped(DFUI.L("邮箱已关闭"))
    assert(not cursor and not actual and table.getn(takes)==1)

    -- A receipt alone cannot advance an occupied native slot, even on duplicate delivery.
    startPair()
    popup.OnAccept()
    tick(sender,.01)
    fire(sender,"MAIL_SEND_SUCCESS")
    fire(sender,"MAIL_FAILED")
    tick(sender,.7)
    fire(sender,"MAIL_SEND_SUCCESS")
    assert(table.getn(calls)==1 and table.getn(takes)==0 and sender:GetScript("OnUpdate"))
    actual=nil
    tick(sender,.02)
    tick(sender,.02)
    tick(sender,.21)
    assert(table.getn(calls)==2 and calls[2].item==inventory[2] and table.getn(takes)==1)
    fire(sender,"MAIL_FAILED")
    check("MAIL_FAILED")
    check(DFUI.L("已提交").." 2")
    check("1/2")
    assert(not sender:GetScript("OnUpdate"))

    item=begin()
    unlock(item)
    tick(sender,.21)
    assert(table.getn(calls)==2)
    tick(sender,13)
    check(DFUI.L("回执超时，请核对已寄邮件，未自动重试"))
    check(DFUI.L("已提交").." 2")
    check("1/2")
    actual=nil
    fire(sender,"MAIL_SEND_SUCCESS")
    tick(sender)
    assert(not sender:GetScript("OnUpdate") and table.getn(calls)==2 and table.getn(takes)==1)
    -- The stock error handler must also work without the optional core reporter.
    local reporter,getHandler,send,reported=rawget(DFUI,"ReportError"),DFUI.errors.GetHandler,SendMail
    DFUI.ReportError=false -- nil resolves to a dummy method on simulated frames.
    DFUI.errors.GetHandler=function() return function(text) reported=text end end
    SendMail=function(...)
        send(unpack(arg))
        error("mail submission fault")
    end
    startPair()
    popup.OnAccept()
    tick(sender,.01)
    tick(sender,1)
    assert(reported and string.find(reported,"mail submission fault",1,true))
    assert(not sender:GetScript("OnUpdate") and table.getn(calls)==1)
    check(DFUI.L("已提交").." 1")
    check("0/2")
    actual=nil
    fire(sender,"MAIL_SEND_SUCCESS")
    DFUI.ReportError,DFUI.errors.GetHandler=reporter,getHandler
    PickupContainerItem,SendMail,DEFAULT_CHAT_FRAME.AddMessage=pickup,submit,chat
    log("PASS: mail waits for unlock, rejects replacements, diagnoses timeouts and never resubmits")
end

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
buttons[DFUI.L("全部打开")]()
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
buttons[DFUI.L("全部打开")]()
tick(inbox)
fire(inbox,"MAIL_FAILED")
tick(inbox)
assert(table.getn(claims)==4 and not inbox:GetScript("OnUpdate"))
buttons[DFUI.L("全部打开")]()
tick(inbox)
tick(inbox,10)
assert(table.getn(claims)==5 and not inbox:GetScript("OnUpdate"))
claims={}
buttons[DFUI.L("全部打开")]()
tick(inbox)
buttons[DFUI.L("全部打开")]()
buttons[DFUI.L("全部打开")]()
tick(inbox)
assert(table.concat(claims,",")=="money1","restart duplicated an unconfirmed claim")
fire(inbox,"MAIL_CLOSED")
buttons[DFUI.L("全部打开")]()
tick(inbox)
assert(table.concat(claims,",")=="money1","reopening mailbox duplicated an unconfirmed claim")
mail[1].money=0
tick(inbox)
assert(not inbox:GetScript("OnUpdate"))
mail={{sender="B",subject="Other"},{money=10,sender="A",subject="One"}}
claims={}
buttons[DFUI.L("全部打开")]()
tick(inbox)
table.remove(mail,1)
tick(inbox)
assert(table.concat(claims,",")=="money2","deletion shifted a pending claim to a new slot")
fire(inbox,"MAIL_FAILED")
for _,change in ipairs({"sender","subject","count"}) do
    mail={{money=10,sender="A",subject="One"}}
    claims={}
    buttons[DFUI.L("全部打开")]()
    tick(inbox)
    mail[1].money,mail[1].item=0,true
    if change=="count" then table.insert(mail,{money=5}) else mail[1][change]="B" end
    tick(inbox)
    assert(table.concat(claims,",")=="money1" and not inbox:GetScript("OnUpdate"))
end
log("PASS: DFUI mail layout, 12 sends, postage, payment guards, failures, cancellation and inbox collection")
do
    local original,reported=DFUI.ReportError,0
    DFUI.ReportError=function(_,where,err)
        assert(string.find(where,"Mail",1,true) and string.find(err,"fixture fault",1,true))
        reported=reported+1
    end
    local function fresh()
        actual,cursor=nil,nil
        draft()
        add(sent+1) add(sent+2)
        click() popup.OnAccept()
    end
    local prior=sent
    fresh()
    SendMailNameEditBox:SetText("Other")
    tick(sender)
    assert(sent==prior and not sender:GetScript("OnUpdate"),"recipient changed after confirmation")
    fresh()
    local reset=SetSendMailMoney
    SetSendMailMoney=function(n)
        reset(n)
        actual={name="Wrong",texture="bad",count=1}
    end
    tick(sender)
    SetSendMailMoney=reset
    assert(sent==prior and not sender:GetScript("OnUpdate"),"attachment replaced by money reset")
    fresh()
    local submit=SendMail
    SendMail=function(...) submit(unpack(arg)) error("fixture fault after submission") end
    tick(sender)
    tick(sender)
    SendMail=submit
    assert(sent==prior+1 and not sender:GetScript("OnUpdate") and reported==1)
    actual=nil
    fire(sender,"MAIL_SEND_SUCCESS")
    tick(sender)
    assert(sent==prior+1,"late receipt restarted a cancelled queue")
    fresh()
    tick(sender)
    tick(sender,13)
    assert(not sender:GetScript("OnUpdate"))
    fresh()
    tick(sender)
    fire(sender,"MAIL_SEND_SUCCESS")
    tick(sender)
    assert(not sender:GetScript("OnUpdate"),"late receipt advanced while the new attachment remained")
    actual=nil
    fire(sender,"MAIL_SEND_SUCCESS")
    tick(sender)
    assert(sent==prior+3 and not cursor)
    local function collect()
        mail={{sender="Same",subject="Same",money=10,item=true}}
        claims={}
        buttons[DFUI.L("全部打开")]()
        tick(inbox)
        assert(table.concat(claims,",")=="money1")
    end
    local link="item:1"
    GetInboxItemLink=function() return link end
    collect()
    link="item:2"
    mail[1].money=0
    tick(inbox)
    assert(table.concat(claims,",")=="money1" and not inbox:GetScript("OnUpdate"),"new letter at same index")
    collect()
    local take=TakeInboxItem
    TakeInboxItem=function(i) take(i) error("fixture fault after claim") end
    mail[1].money=0
    tick(inbox)
    tick(inbox,10)
    TakeInboxItem=take
    assert(reported==2 and table.concat(claims,",")=="money1,item1" and not inbox:GetScript("OnUpdate"))
    local shift=IsShiftKeyDown
    IsShiftKeyDown=function() return true end
    local function one()
        this,arg1=MailItem1Button,"LeftButton"
        this.index=1
        this:GetScript("OnClick")()
    end
    local locked=true
    for _,interrupt in ipairs({"MAIL_CLOSED","stop","afterSubmit"}) do
        fire(inbox,"MAIL_FAILED")
        tick(inbox)
        mail,claims={{sender="Same",subject="Same",item=true}},{}
        if interrupt=="afterSubmit" then
            TakeInboxItem=function(i) take(i) error("fixture fault after single claim") end
        end
        one()
        TakeInboxItem=take
        if interrupt=="MAIL_CLOSED" then fire(inbox,"MAIL_CLOSED")
        elseif interrupt=="stop" then buttons[DFUI.L("全部打开")]() end
        one()
        if table.concat(claims,",")~="item1" then locked=false end
        fire(inbox,"MAIL_FAILED")
        one()
        if table.concat(claims,",")~="item1,item1" then locked=false end
    end
    fire(inbox,"MAIL_FAILED")
    tick(inbox)
    IsShiftKeyDown=shift
    assert(locked and reported==3,"restarted an unconfirmed single claim or blocked retry after failure")
    DFUI.ReportError=original
    log("PASS: confirmed mail identity, reentrant attachment changes, delayed receipts and fault isolation")
end

-- 本机 1.12 领取成功、自动删空信后都会再发 MAIL_FAILED。
do
    local chat,shift,icon=DEFAULT_CHAT_FRAME.AddMessage,IsShiftKeyDown,MiniMapMailFrame
    local failures=0
    function DEFAULT_CHAT_FRAME:AddMessage(text)
        assert(string.find(text,DFUI.L("领取失败，已停止。"),1,true),text)
        failures=failures+1
    end
    local function receipt()
        fire(inbox,"MAIL_INBOX_UPDATE")
        fire(inbox,"MAIL_FAILED")
    end
    local function start()
        claims={}
        buttons[DFUI.L("全部打开")]()
        tick(inbox)
    end
    MiniMapMailFrame=CreateFrame()
    mail={{item=true,subject="A"},{item=true,subject="B"},{item=true,subject="C"}}
    start()
    for i=3,1,-1 do
        assert(claims[4-i]=="item"..i)
        mail[i].item=nil
        receipt()
        assert(MiniMapMailFrame:IsVisible(),"hid mail while letters remained")
        table.remove(mail,i)
        receipt()
        tick(inbox,.31)
    end
    assert(table.concat(claims,",")=="item3,item2,item1" and failures==0 and not inbox:GetScript("OnUpdate"))
    assert(not MiniMapMailFrame:IsVisible(),"last letter left the new-mail icon visible")
    MiniMapMailFrame:Show() -- subsequent native UPDATE_PENDING_MAIL
    MailFrame:Hide()
    fire(inbox,"MAIL_INBOX_UPDATE")
    MailFrame:Show()
    InboxFrame_Update()
    assert(MiniMapMailFrame:IsVisible(),"empty cache before loading hid a new notification")
    fire(inbox,"MAIL_INBOX_UPDATE")
    assert(not MiniMapMailFrame:IsVisible(),"confirmed empty inbox did not clear stale notification")
    MiniMapMailFrame:Show()
    mail={{item=true,money=12}}
    claims={}
    IsShiftKeyDown=function() return true end
    this,arg1=MailItem1Button,"LeftButton"
    this.index=1
    this:GetScript("OnClick")()
    IsShiftKeyDown=shift
    mail[1].money=0
    receipt()
    tick(inbox,.31)
    mail[1].item=nil
    receipt()
    tick(inbox,.31)
    assert(table.concat(claims,",")=="money1,item1" and failures==0 and not inbox:GetScript("OnUpdate"))
    assert(MiniMapMailFrame:IsVisible(),"a retained letter is not an empty inbox")

    -- A higher, already collected letter can be removed after we submit the next claim.
    for _,tail in ipairs({true,false}) do
        local prior=failures
        mail={{item=true,subject="A"},{item=true,subject="B"},{item=true,subject="C"}}
        start()
        mail[3].item=nil
        receipt()
        tick(inbox,.31)
        assert(table.concat(claims,",")=="item3,item2")
        table.remove(mail,3)
        fire(inbox,"MAIL_INBOX_UPDATE")
        if tail then fire(inbox,"MAIL_FAILED") end
        tick(inbox,.31)
        assert(table.concat(claims,",")=="item3,item2" and inbox:GetScript("OnUpdate"),"late removal advanced a pending claim")
        table.remove(mail,2)
        receipt()
        tick(inbox,.31)
        assert(table.concat(claims,",")=="item3,item2,item1" and failures==prior)
        receipt() -- unchanged despite a refresh, e.g. full bags
        tick(inbox,.31)
        assert(failures==prior+1 and not inbox:GetScript("OnUpdate") and MiniMapMailFrame:IsVisible())
        assert(table.getn(claims)==3,"repeated an unsuccessful request")
    end
    mail={{money=12}}
    claims={}
    buttons[DFUI.L("全部打开")]()
    fire(inbox,"MAIL_FAILED") -- no request yet
    tick(inbox)
    fire(inbox,"MAIL_FAILED")
    mail[1].money=0
    fire(inbox,"MAIL_INBOX_UPDATE")
    tick(inbox,.31)
    assert(failures==2 and table.concat(claims,",")=="money1" and not inbox:GetScript("OnUpdate"))
    DEFAULT_CHAT_FRAME.AddMessage,MiniMapMailFrame=chat,icon
    log("PASS: inbox success tails, delayed deletion, real failure, Shift claim and empty mailbox icon")
end

do
    local chat,icon,getItem=DEFAULT_CHAT_FRAME.AddMessage,MiniMapMailFrame,GetInboxItem
    local alerts={}
    function DEFAULT_CHAT_FRAME:AddMessage(s) table.insert(alerts,s) end
    function GetInboxItem(i) if mail[i].item then return mail[i].name,"icon",1 end end
    MiniMapMailFrame=CreateFrame()
    local function refresh()
        fire(inbox,"MAIL_INBOX_UPDATE")
        fire(inbox,"MAIL_FAILED")
    end
    local function start()
        buttons[DFUI.L("全部打开")]()
        tick(inbox,.31)
    end
    local function two(money)
        mail={{item=1,subject="Gear",name="Boots",money=money},{item=1,subject="Gear",name="Belt"}}
        claims,alerts={},{}
        start()
        mail[2].item=nil
        refresh()
        tick(inbox,.31)
    end
    two(20)
    mail[1].money=0
    refresh()
    table.remove(mail,2)
    refresh()
    tick(inbox,.31)
    assert(table.concat(claims,",")=="item2,money1,item1" and not alerts[1],"lost item after overlapping money and deletion")
    table.remove(mail,1)
    refresh()
    tick(inbox,.31)

    for _,action in ipairs({"stop","close"}) do
        two()
        if action=="stop" then buttons[DFUI.L("全部打开")]() else fire(inbox,"MAIL_CLOSED") end
        table.remove(mail,2)
        refresh()
        start()
        assert(table.concat(claims,",")=="item2,item1" and inbox:GetScript("OnUpdate"),"late deletion unlocked "..action)
        table.remove(mail,1)
        refresh()
        tick(inbox,.31)
        assert(not alerts[1] and not inbox:GetScript("OnUpdate"))
    end

    mail,claims={{item=1,name="Belt"}},{}
    start()
    fire(inbox,"MAIL_FAILED")
    buttons[DFUI.L("全部打开")]() -- stop before the next poll
    start()
    assert(table.concat(claims,",")=="item1,item1" and not alerts[1],"old failure cancelled explicit retry")
    fire(inbox,"MAIL_FAILED")
    tick(inbox,.31)
    assert(alerts[1] and not inbox:GetScript("OnUpdate"))

    mail,claims,alerts={{item=1,name="Boots",subject="Gear"},{item=1,name="Belt",subject="Gear"}},{},{}
    start()
    table.remove(mail,1)
    refresh()
    tick(inbox,.31)
    assert(table.concat(claims,",")=="item2" and not inbox:GetScript("OnUpdate") and alerts[1],"claimed shifted item twice")
    fire(inbox,"MAIL_FAILED")

    -- 同名同物品时，少一封本身无法确认领取对象。只在见过原位清空后继续。
    for _,confirmed in ipairs({false,true}) do
        mail,claims,alerts={{item=1,name="Belt"},{item=1,name="Belt"}},{},{}
        start()
        if confirmed then mail[2].item=nil refresh() end
        table.remove(mail,confirmed and 2 or 1)
        refresh()
        tick(inbox,.31)
        if confirmed then
            assert(table.concat(claims,",")=="item2,item1" and not alerts[1])
            table.remove(mail,1)
            refresh()
            tick(inbox,.31)
        else
            assert(table.concat(claims,",")=="item2" and alerts[1] and not inbox:GetScript("OnUpdate"))
            fire(inbox,"MAIL_FAILED")
        end
    end

    -- 旧信删除时连到两个通用事件。下一轮有到账证据就继续，否则保持停队且不重发。
    for _,accepted in ipairs({false,true}) do
        two()
        table.remove(mail,2)
        refresh()
        fire(inbox,"MAIL_FAILED")
        tick(inbox,.31)
        assert(inbox:GetScript("OnUpdate") and not alerts[1] and table.getn(claims)==2)
        if accepted then table.remove(mail,1) refresh() end
        tick(inbox,.31)
        assert(not inbox:GetScript("OnUpdate") and table.getn(claims)==2 and (not alerts[1])==accepted)
    end

    for _,newer in ipairs({false,true}) do
        mail,claims={{item=1,name="Boots"}},{}
        MiniMapMailFrame:Show()
        start()
        mail[1].item=nil
        refresh()
        MailFrame:Hide()
        fire(inbox,"MAIL_CLOSED")
        if newer then fire(inbox,"UPDATE_PENDING_MAIL") end
        table.remove(mail,1)
        refresh()
        assert(MiniMapMailFrame:IsVisible()==newer,"wrong envelope state after closing mid-claim")
        MailFrame:Show()
    end
    cachedInboxUpdate=function() fire(inbox,"MAIL_INBOX_UPDATE") end
    CheckInbox()
    fire(inbox,"MAIL_SHOW")
    assert(MiniMapMailFrame:IsVisible(),"a cached empty list hid a newer notification")
    cachedInboxUpdate=nil
    fire(inbox,"MAIL_INBOX_UPDATE")
    assert(not MiniMapMailFrame:IsVisible(),"fresh empty list did not clear the icon")
    DEFAULT_CHAT_FRAME.AddMessage,MiniMapMailFrame,GetInboxItem=chat,icon,getItem
    log("PASS: inbox overlap, retry, pending lock, same subject and cache versus fresh notification")
end

-- 模拟原生信封独立的未读状态。批量领取只对刚确认到账的末封触发关窗复查。
do
    local savedIcon,oldText,oldHas=MiniMapMailFrame,GetInboxText,HasNewMail
    local icon,reads,unread=CreateFrame(),0,true
    MiniMapMailFrame=icon
    function HasNewMail() return unread end
    function GetInboxText(i)
        assert(i==1 and mail[1].subject=="Final" and not mail[1].item and not mail[1].money)
        reads=reads+1
        fire(inbox,"MAIL_INBOX_UPDATE") -- 重入不得重复读信
        return ""
    end
    local function start(two)
        now=now+9 -- 独立场景，上一笔的防重期限已过。
        MailFrame:Show()
        fire(inbox,"MAIL_SHOW")
        mail,claims,reads,unread={{sender="A",subject="Final",item=1}},{},0,true
        if two then table.insert(mail,{sender="B",subject="Earlier",item=1}) end
        icon:Show()
        fire(inbox,"MAIL_INBOX_UPDATE")
        buttons[DFUI.L("全部打开")]()
        tick(inbox,.31)
    end
    local function close()
        MailFrame:Hide()
        fire(inbox,"MAIL_CLOSED")
    end
    local function update() fire(inbox,"MAIL_INBOX_UPDATE") end
    local function notice()
        icon:Show()
        fire(inbox,"UPDATE_PENDING_MAIL")
    end
    for _,newer in ipairs({false,true}) do
        start(true)
        mail[2].item=nil update() tick(inbox,.31)
        assert(reads==0 and table.concat(claims,",")=="item2,item1")
        table.remove(mail,2) update()
        assert(reads==0)
        mail[1].item=nil update() update()
        assert(reads==1)
        close()
        if newer then notice() end
        table.remove(mail,1) update()
        assert(icon:IsVisible()==newer,"late removal lost the pending notification")
    end
    start(false)
    mail[1].item=nil update()
    table.remove(mail,1) update() tick(inbox,.31)
    assert(reads==1 and not icon:IsVisible())
    notice() update()
    assert(icon:IsVisible(),"a stale empty list hid a newer pending event")
    table.insert(mail,{sender="New",subject="Unread",item=1}) update()
    assert(reads==1 and icon:IsVisible() and table.getn(claims)==1)
    close()
    for _,kind in ipairs({"different","sameNotice","unchanged","cod","gm"}) do
        start(false)
        if kind=="different" then mail[1]={sender="B",subject="New"}
        elseif kind=="sameNotice" then notice() mail[1].item=nil
        elseif kind=="cod" then mail[1].item=nil mail[1].cod=1
        elseif kind=="gm" then mail[1].item=nil mail[1].gm=true end
        update()
        assert(reads==0,kind)
        assert(icon:IsVisible())
        fire(inbox,"MAIL_FAILED")
        close()
    end
    MiniMapMailFrame,GetInboxText,HasNewMail=savedIcon,oldText,oldHas
    log("PASS: native unread recheck, overlap closure, true new mail, receipt identity and no duplicate reads")
end
