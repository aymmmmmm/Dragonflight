-- Offline only. Use the real addon manifest, DFUI widgets and a 1.12-style fake inventory.
local log=print
local f=assert(io.open("tests/native.lua","r"))
local src=f:read("*a")
f:close()
assert(loadstring(string.sub(src,1,string.find(src,"local N=DFUI.Tweaks",1,true)-1)))()
DFUI:InitTempDB()
local I=DFUI.Inventory
local create=CreateFrame
local clicks,native,toggles=0,0,0
function CreateFrame(kind,name,parent,template)
    local w=create(kind,name)
    function w:GetParent() return parent end
    function w:GetFrameLevel() return self.level or 3 end
    function w:SetDrawLayer(layer) self.layer=layer end
    function w:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
    function w:SetBlendMode(mode) self.blend=mode end
    function w:SetAllPoints(anchor) self.allPoints=anchor end
    function w:SetTexture(r,g,b,a) self.r,self.g,self.b,self.opacity=r,g,b,a end
    function w:SetVertexColor(r,g,b,a) self.tint={r,g,b,a} end
    function w:SetPushedTexture(texture) self.testPressed=texture end
    function w:RegisterForClicks(key) self.testClick=key end
    function w:SetFrameLevel(v) self.level=v end
    function w:SetWidth(v) self.width=v end
    function w:SetHeight(v) self.height=v end
    function w:GetWidth() return self.width end
    function w:GetHeight() return self.height end
    function w:SetID(n) self.id=n end
    function w:GetID() return self.id end
    function w:SetChecked(value) self.checked=value end
    function w:SetScale(n) self.scale=n end
    function w:GetScale() return self.scale or 1 end
    function w:SetAlpha(n) self.alpha=n end
    function w:GetAlpha() return self.alpha or 1 end
    function w:SetText(t)
        if t==self.text then return end
        self.text=t
        local fn=self:GetScript("OnTextChanged")
        if fn then fn() end
    end
    function w:GetText() return self.text or "" end
    function w:SetPoint(_,_,_,x,y) self.x,self.y=x,y end
    function w:Hide()
        if self.hidden then return end
        self.hidden=true
        local hide=self:GetScript("OnHide")
        if hide then hide() end
    end
    function w:Show()
        if not self.hidden then return end
        self.hidden=false
        local fn=self:GetScript("OnShow")
        if fn then fn() end
    end
    function w:IsShown() return not self.hidden end
    w.IsVisible=w.IsShown
    if template=="ContainerFrameItemButtonTemplate" or template=="BankItemButtonGenericTemplate" then
        CreateFrame("Texture",name.."IconTexture",w):SetDrawLayer("BORDER")
        local count=CreateFrame("FontString",name.."Count",w)
        count:SetDrawLayer("BORDER")
        count:Hide()
        w:SetScript("OnClick",function() clicks=clicks+1 end)
        function w:SplitStack(n) SplitContainerItem(self:GetParent():GetID(),self:GetID(),n) end
        w:SetScript("OnDragStart",noop)
        w:SetScript("OnReceiveDrag",noop)
        w.template=template
    end
    return w
end
function UIParent:GetHeight() return 768 end
function UIParent:GetEffectiveScale() return 1 end
function UIParent:IsVisible() return true end
function UIParent:GetWidth() return 1366 end
local realScreenSize=DFUI.GetScreenSizeFor
-- Existing fixtures specify logical layout extents directly.
function DFUI:GetScreenSizeFor() return UIParent:GetWidth(),UIParent:GetHeight() end
function GetMoney() return 159245 end
function date() return "2026-12-12" end
function IsBagOpen() return false end
function ToggleBag() native=native+1 end
function ToggleBackpack() toggles=toggles+1 end
OpenBag=ToggleBag CloseBag=ToggleBag OpenAllBags=ToggleBackpack
CloseAllBags=noop OpenBackpack=ToggleBackpack CloseBackpack=noop
function SetItemButtonCount(button,n)
    local count=_G[button:GetName().."Count"]
    button.count=n
    if n>1 then count:SetText(n>999 and "*" or n) count:Show() else count:Hide() end
end
SetItemButtonTexture=noop SetItemButtonDesaturated=noop
ContainerFrame_UpdateCooldown=noop IsInventoryItemLocked=noop
CursorHasSpell=noop SpellIsTargeting=noop IsControlKeyDown=noop IsShiftKeyDown=noop IsAltKeyDown=noop
function GetItemQualityColor(q)
    if q==2 then return .12,1,0 end
    if q==3 then return 0,.44,.87 end
    if q==4 then return .64,.2,.93 end
    return 1,1,1
end
function ContainerIDToInventoryID(id) return 20+id end
function GetInventoryItemTexture() return "bag" end
function GetBagName(i) return "Bag"..i end
function GetNumBankSlots() return 5 end
local bagids={[1]=11,[2]=12,[3]=11,[4]=13}
local function link(id) return "|cff9d9d9d|Hitem:"..id..":0:0:0|h[Item"..id.."]|h|r" end
function GetInventoryItemLink(_,id) if bagids[id-20] then return link(bagids[id-20]) end end
function GetAuctionItemSubClasses(n) assert(n==3) return "Bag","Soul Bag" end
local kinds={"Quest","Consumable","Weapon","Trade Goods","Miscellaneous"}
function GetItemInfo(item)
    local id=tonumber(I:ItemId(item))
    if id==13 then return end
    if id>=11 then return "Bag",item,1,1,"Container",id==11 and "Bag" or "Soul Bag",1 end
    return "Item"..id,item,id==5 and 0 or 2,1,kinds[id],"Food",id==3 and 1 or 20
end
local sizes={[0]=16,[1]=4,[2]=2,[3]=3,[4]=2,[-1]=24,[5]=5}
local data,cursor,origin,stall,locked,moves={},nil,nil,false,nil,0
local function fill()
    for _,id in ipairs({-1,0,1,2,3,4,5,6,7,8,9,10}) do data[id]={} end
    data[0]={{5,1},{2,12},{3,1}}
    data[1]={{1,2},{2,15}}
    data[2]={{2,1}}
    data[3]={{4,2}}
    data[4]={{2,1}}
    data[-1]={{2,9}}
    data[5]={{1,1}}
end
fill()
function GetContainerNumSlots(id) return sizes[id] or 0 end
function GetContainerItemInfo(b,s)
    local v=data[b][s]
    if v then return "icon"..v[1],v[2],locked,2 end
end
function GetContainerItemLink(b,s) if data[b][s] then return link(data[b][s][1]) end end
function CursorHasItem() return cursor~=nil end
function ClearCursor() assert(origin) data[origin[1]][origin[2]]=cursor cursor=nil end
function SplitContainerItem(b,s,n)
    assert(not cursor)
    local v=data[b][s]
    assert(n>0 and n<v[2])
    cursor={v[1],n}
    v[2]=v[2]-n
    origin={b,s}
end
function PickupContainerItem(b,s)
    local bank=I.job and I.job.bank
    if bank then
        assert(I:BankActive() and (b==-1 or (b>=5 and b<=10)) and not locked)
    else assert(b>=0 and b<=4 and not locked and not I.owner.excluded[b]) end
    local v=data[b][s]
    if not cursor then origin={b,s} cursor=v data[b][s]=nil return end
    moves=moves+1
    if bank then
        local ordinary={[-1]=true,[5]=true,[9]=true}
        assert(b==origin[1] or (ordinary[b] and ordinary[origin[1]]),"special bank bag crossed zones")
    else
        assert(b==origin[1] or ((b==0 or b==1 or b==3) and (origin[1]==0 or origin[1]==1 or origin[1]==3)))
    end
    if stall then data[origin[1]][origin[2]]=cursor
    elseif v and cursor[1]==v[1] and v[1]~=3 then
        v[2]=v[2]+cursor[2]
        assert(v[2]<=20)
    else
        if v then data[origin[1]][origin[2]]=v end
        data[b][s]=cursor
    end
    cursor=nil
end
local function run()
    for i=1,200 do
        if not I.job then return end
        I:Step(.2)
    end
    error("nonconvergent sort")
end
local function click(btn)
    this,arg1=btn,"RightButton"
    btn:GetScript("OnClick")()
end
local nativeFrames={}
for i=1,12 do
    local name="ContainerFrame"..i
    local frame=CreateFrame("Frame",name,UIParent)
    frame:Hide()
    CreateFrame("Button",name.."PortraitButton",frame)
    nativeFrames[i]=frame
end
I:Init()
assert(I:Combined())
ToggleBackpack() I:Refresh()
assert(I:Shown() and not next(I.fresh))
do
    local list,snap=I.packList,assert(I.owner.bags)
    local info,n=GetItemInfo,0
    function GetItemInfo(item) n=n+1 return info(item) end
    local again=I:Scan(I.bags,list)
    assert(again==list and n==0,"unchanged physical slots rebuilt item metadata")
    I:Record(again,"bags")
    assert(I.owner.bags==snap,"unchanged inventory rebuilt saved stock")
    GetItemInfo=info
end
local w=I.pack
do
    local scale=DFUI.tempDB.Bags.inventoryScale
    function w:GetLeft() return self.x end
    function w:GetTop() return self.y end
    local oldCVar,oldSize,oldScale,oldWidth=GetCVar,DFUI.GetScreenSizeFor,UIParent.GetEffectiveScale,UIParent.GetWidth
    DFUI.GetScreenSizeFor=realScreenSize
    function GetCVar(key)
        if key=="gxResolution" then return "2560x1440" end
        if key=="uiScale" then return "0.87" end
        if key=="useUiScale" then return "1" end
        return oldCVar(key)
    end
    function UIParent:GetEffectiveScale() return .87 end
    function UIParent:GetWidth() return 768*16/9 end
    local extent=UIParent:GetWidth()/.87
    assert(math.abs((UIParent:GetWidth()-extent)*.87+177.5)<.01)
    for _,gap in ipairs({0,40}) do
        w:GetScript("OnDragStart")()
        w.x=(extent-gap)/w.scale-w.width
        w:GetScript("OnDragStop")()
        I:Refresh()
        assert(math.abs((w.x+w.width)*w.scale+gap-extent)<.01)
    end
    GetCVar,DFUI.GetScreenSizeFor,UIParent.GetEffectiveScale,UIParent.GetWidth=oldCVar,oldSize,oldScale,oldWidth
    w:GetScript("OnDragStart")()
    local oldStop=w.StopMovingOrSizing
    function w:StopMovingOrSizing() self.x=100 end
    w.x=(UIParent:GetWidth()-.5)/w.scale-w.width
    w:GetScript("OnDragStop")()
    w.StopMovingOrSizing=oldStop
    I:Refresh()
    assert(w.atRight and math.abs((w.x+w.width)*w.scale-UIParent:GetWidth())<.01)
    w:GetScript("OnDragStart")()
    I:Close()
    assert(not w.moving,"hidden inventory still dragging")
    DFUI:SetTempDB("Bags","inventoryScale",.6)
    I:Open() I:Refresh()
    assert(math.abs((w.x+w.width)*w.scale-UIParent:GetWidth())<.01)
    w.moved,w.atRight,w.GetLeft,w.GetTop=nil,nil,nil,nil
    DFUI:SetTempDB("Bags","inventoryScale",scale)
    I:Refresh()
    log("PASS: right-edge inventory survives close, scale change and reopen")
end
local function obstacle(x,y,width,height,scale)
    local f=CreateFrame("Frame")
    f:SetWidth(width/scale) f:SetHeight(height/scale)
    function f:GetLeft() return x/scale end
    function f:GetBottom() return y/scale end
    function f:GetEffectiveScale() return UIParent:GetEffectiveScale()*scale end
    return f
end
do
    local target,side=TargetFrame,MultiBarRight
    local original=DFUI.tempDB.Bags.inventoryScale
    dofile("tests/panel_matrix.lua")(log,"pack avoidance",function(sw,sh)
        TargetFrame=obstacle(sw-470,190,230,98,.85)
        MultiBarRight=obstacle(sw-74,100,64,410,1.2)
        for _,scale in ipairs({.6,1,1.3}) do
            DFUI:SetTempDB("Bags","inventoryScale",scale)
            I:Refresh()
            local x,y=w.x*w.scale,(w.y-w.height)*w.scale
            local right=x+w.width*w.scale
            assert(right<=sw-82+.01 and (right<=sw-478+.01 or y>=296-.01))
            assert(x>=19.99 and y>=87.99 and w.y*w.scale<=sh-31.99)
            TargetFrame:Hide()
            I:Refresh()
            assert(math.abs(w.x*w.scale-x)<.01 and math.abs((w.y-w.height)*w.scale-y)<.01)
            TargetFrame:Show()
        end
    end)
    TargetFrame,MultiBarRight=target,side
    DFUI:SetTempDB("Bags","inventoryScale",original)
    I:Refresh()
end
local first=w.buttons.Bag1Item1
local function expectCount(btn,n)
    local count=_G[btn:GetName().."Count"]
    assert(count.layer=="OVERLAY" and btn.iconDF.layer=="ARTWORK","icon would hide stack count")
    assert(count.x==-2 and count.y==2)
    if n then assert(count:IsShown() and count.text==n) else assert(not count:IsShown()) end
end
expectCount(first)
expectCount(w.buttons.Bag1Item2,12)
expectCount(w.buttons.Bag2Item2,15)
expectCount(w.buttons.Bag1Item16)
do
    -- An item hook may deliver a second stock change during a full paint.
    local render=I.Render
    local repaints=0
    function I:Render(window,list)
        render(self,window,list)
        if window~=w then return end
        repaints=repaints+1
        if repaints==1 then
            data[0][2][2]=11
            for i=1,20 do self:Event("BAG_UPDATE") end
        end
    end
    I:Event("BAG_UPDATE") I:Update(.016)
    I:Update(.016) I:Update(.016)
    I.Render=render
    assert(repaints==2 and w.buttons.Bag1Item2.record.count==11,
        "a stock change during paint reused a stale bag scan")
    expectCount(w.buttons.Bag1Item2,11)
    data[0][2][2]=12 I:Event("BAG_UPDATE") I:Update(.016)
    log("PASS inventory: a burst inside a paint schedules one fresh physical scan")
end
assert(first:GetParent():GetID()==0 and first:GetID()==1)
assert(first.x==8 and w.buttons.Bag1Item10.x==first.x+378 and w.buttons.Bag1Item10.y==first.y)
assert(w.buttons.Bag1Item11.x==first.x and w.buttons.Bag1Item11.y==first.y-42)
w.filter:SetText("ITEM3") I:Refresh()
assert(first.alpha==.2 and w.buttons.Bag1Item3.alpha==1)
w.filter:SetText("") I:Command("grouped") I:Refresh()
assert(DFUI_SettingsHistory and DFUI_SettingsHistory.Default[1]=="Bags.inventoryMode")
assert(w.buttons.Bag1Item1==first and first.alpha==1 and first.y<w.buttons.Bag2Item1.y)
click(first) assert(clicks==1)
do
    local saved=data[0][1]
    local record=first.record
    first.record=nil
    click(first)
    first.record=record
    first.generation=first.generation-1
    click(first)
    first.generation=w.generation
    assert(clicks==1,"unpainted bag slot accepted a click")
    this,arg1=first,"RightButton"
    if first:GetScript("OnMouseDown") then first:GetScript("OnMouseDown")() end
    data[0][1]={3,1}
    I:Event("BAG_UPDATE") I:Refresh()
    first:GetScript("OnDragStart")()
    assert(not I.dragging)
    click(first)
    assert(clicks==1,"release used the replacement after repaint")
    data[0][1]=saved
    I:Event("BAG_UPDATE") I:Refresh()
    data[0][1]={3,1}
    click(first)
    assert(clicks==1)
    data[0][1]=saved
    StackSplitFrame=CreateFrame()
    StackSplitFrame.owner=w.buttons.Bag1Item2
    StackSplitFrame:Show()
    I:Refresh()
    assert(StackSplitFrame:IsShown())
    data[0][2][2]=11
    I:Event("BAG_UPDATE")
    I:Refresh()
    assert(not StackSplitFrame:IsShown())
    data[0][2][2]=12
    I:Event("BAG_UPDATE")
    I:Refresh()
end
IsAltKeyDown=function() return true end
click(first) IsAltKeyDown=noop
MerchantFrame=CreateFrame()
click(first) assert(clicks==1 and I:Protected(link(5)))
do
    local button=w.buttons.Bag1Item2
    local oldOpen=OpenStackSplitFrame
    data[0][2][2]=18
    click(button)
    assert(clicks==1,"stale merchant sale used the new stack size")
    data[0][2][2]=12
    function OpenStackSplitFrame(n,owner)
        assert(n==12 and owner==button)
        StackSplitFrame.owner=owner
        StackSplitFrame:Show()
    end
    IsShiftKeyDown=function() return true end
    MerchantFrame:Hide()
    local trade,auction,mail,send=TradeFrame,AuctionFrame,MailFrame,SendMailFrame
    -- 没有交易类窗口时，Shift 右键打开拆分框，不使用物品。
    TradeFrame,AuctionFrame,MailFrame,SendMailFrame=nil,nil,nil,nil
    click(button)
    assert(clicks==1 and StackSplitFrame:IsShown(),"normal bag split unexpectedly used the item")
    StackSplitFrame:Hide()
    -- 交易、拍卖、邮箱打开时，Shift 右键交给原生点击使用物品，不打开拆分框。
    local windows={"TradeFrame","AuctionFrame","MailFrame"}
    for _,name in ipairs(windows) do
        TradeFrame,AuctionFrame,MailFrame,SendMailFrame=nil,nil,nil,nil
        local before=clicks
        this,arg1=button,"RightButton"
        button:GetScript("OnMouseDown")()
        _G[name]=CreateFrame("Frame") _G[name]:Show()
        click(button)
        assert(clicks==before and not StackSplitFrame:IsShown(),name.." opened during press")
        this,arg1=button,"RightButton"
        button:GetScript("OnMouseDown")()
        _G[name]:Hide()
        click(button)
        assert(clicks==before and not StackSplitFrame:IsShown(),name.." closed during press")
        _G[name]:Show()
        if name=="MailFrame" then SendMailFrame=MailFrame end
        click(button)
        assert(clicks==before+1 and not StackSplitFrame:IsShown(),name..": Shift right-click must reach the native click once")
        -- 重画前的旧格子仍不能操作。
        data[0][2][2]=18
        click(button)
        assert(clicks==before+1,name..": stale slot reached the native click")
        data[0][2][2]=12
        clicks=before
    end
    TradeFrame,AuctionFrame,MailFrame,SendMailFrame=trade,auction,mail,send
    MerchantFrame:Show()
    MerchantFrame.selectedTab=2
    click(button)
    assert(clicks==1 and not StackSplitFrame:IsShown(),"buyback tab accepted Shift right-click sale")
    MerchantFrame.selectedTab=1
    click(button)
    assert(clicks==1 and StackSplitFrame:IsShown())
    locked=true
    button:SplitStack(3)
    locked=nil
    data[0][2][2]=9
    button:SplitStack(3)
    data[0][2][2]=12
    assert(not cursor,"split ignored lock or count change before redraw")
    button:SplitStack(3)
    assert(cursor and cursor[2]==3 and data[0][2][2]==9)
    cursor,origin=nil,nil
    data[0][2][2]=12
    StackSplitFrame:Hide()
    IsShiftKeyDown,OpenStackSplitFrame=noop,oldOpen
    MerchantFrame.selectedTab=nil
end
MerchantFrame:Hide()
data[0][1][2]=2 I:Event("BAG_UPDATE") I:Refresh()
assert(I.fresh["5"])
I:Event("BANKFRAME_CLOSED")
I:Close() assert(not I:Shown() and not next(I.fresh))
ToggleBag(-2) assert(native==1)
I:Command("separate") ToggleBag(0) assert(native==2 and toggles==1)
I:Command("combined") I:Refresh()
OpenAllBags(true) assert(I:Shown())
OpenBackpack() CloseBackpack() assert(I:Shown())
OpenAllBags() assert(not I:Shown())
OpenBackpack() CloseBackpack() assert(not I:Shown())
I:Open()
local auto=DFUI.Assist.modules.autoBag.events
auto.MAIL_SHOW() auto.MAIL_CLOSED() assert(I:Shown())
I:Close() auto.TRADE_SHOW() assert(I:Shown()) auto.TRADE_CLOSED() assert(not I:Shown())
auto.MAIL_SHOW() I:Close() I:Open() auto.MAIL_CLOSED() assert(I:Shown()) I:Close()
Bagshui=true auto.MAIL_SHOW() auto.MAIL_CLOSED() assert(native==2 and not I:Shown())
Bagshui=nil
do
    local a=DFUI.tempDB.Assist
    local oldEvent,enabled,master,setting=event,a.enabled,a.masterOn,a.autoBag
    a.enabled,a.masterOn,a.autoBag=true,true,true
    do
        local target,right,left,shop=TargetFrame,MultiBarRight,MultiBarLeft,MerchantFrame
        TargetFrame=obstacle(896,190,230,98,.85)
        MultiBarRight=obstacle(1326,100,30,410,1.2)
        MultiBarLeft=obstacle(1292,100,30,410,1.2)
        MerchantFrame=obstacle(20,80,430,580,1)
        auto.MERCHANT_SHOW()
        I:Refresh()
        assert(I:Shown() and I.autoOpened.merchant)
        local x,y=w.x*w.scale,(w.y-w.height)*w.scale
        assert(x>=458 and (w.x+w.width)*w.scale<=1284.01 and y>=295.99,
            "merchant auto-open covered the shop, target or side actions")
        TargetFrame,MultiBarRight,MultiBarLeft,MerchantFrame=target,right,left,shop
        log("PASS: merchant pack avoidance with both side bars")
    end
    auto.MAIL_SHOW()
    auto.MERCHANT_CLOSED()
    auto.MERCHANT_CLOSED()
    assert(I:Shown(),"late merchant close collapsed the mailbox backpack")
    auto.MAIL_CLOSED()
    assert(not I:Shown())
    auto.TRADE_SHOW()
    I:Event("BANKFRAME_OPENED")
    auto.TRADE_CLOSED()
    assert(I:Shown(),"trade close collapsed the bank backpack")
    I:Event("BANKFRAME_CLOSED")
    assert(not I:Shown())
    I:Event("BANKFRAME_OPENED")
    auto.MAIL_SHOW()
    I:Event("BANKFRAME_CLOSED")
    assert(I:Shown(),"bank close collapsed the mailbox backpack")
    auto.MAIL_CLOSED()
    assert(not I:Shown())
    local prior=this
    this,event=MerchantFrame,"MERCHANT_SHOW"
    local refresh,checks=I.UpdateChecks,0
    function I:UpdateChecks(value) checks=checks+1 return refresh(self,value) end
    OpenBackpack()
    auto.MERCHANT_SHOW()
    assert(checks==1 and I.autoOpened.merchant,"duplicate merchant open repainted the bag buttons")
    I.UpdateChecks=refresh
    I:Close() I:Open()
    event="MERCHANT_CLOSED"
    CloseBackpack()
    auto.MERCHANT_CLOSED()
    assert(I:Shown(),"stock merchant close collapsed a manually reopened bag")
    I:Close()
    this=prior
    for _,first in ipairs({true,false}) do
        event="MAIL_SHOW"
        if first then OpenBackpack() auto.MAIL_SHOW() else auto.MAIL_SHOW() OpenBackpack() end
        event="MAIL_CLOSED" auto.MAIL_CLOSED()
        assert(not I:Shown(),"mail left an automatically opened bag visible")
    end
    I:Open() event="MAIL_SHOW" OpenBackpack() auto.MAIL_SHOW()
    event="MAIL_CLOSED" auto.MAIL_CLOSED() assert(I:Shown()) I:Close()
    a.autoBag=false event="MAIL_SHOW" OpenBackpack()
    assert(not I.autoOpened) I:Close()
    event,a.enabled,a.masterOn,a.autoBag=oldEvent,enabled,master,setting
end
log("PASS inventory: templates, identity, ten columns, filters, grouping, protection, modes, auto-open and Bagshui")

I:Open()
data[0][6]={3,-7}
local charged=I:Read(0,6)
assert(charged.charges==7 and charged.count==1 and charged.limit==1)
do
    local before=clicks
    I:Refresh()
    click(w.buttons.Bag1Item6)
    assert(clicks==before+1,"a charged item was blocked by the stack check")
    data[0][6][2]=-6
    click(w.buttons.Bag1Item6)
    assert(clicks==before+1)
end
data[0][6]=nil
I.owner.excluded[3]=true
do
    local pickup,oldMail,before=PickupContainerItem,MailFrame,moves
    MailFrame=CreateFrame()
    MailFrame:Hide()
    function PickupContainerItem(b,s)
        pickup(b,s)
        MailFrame:Show()
    end
    local stack=data[1][2]
    data[1][2]={2,3}
    I:StartSort(true)
    assert(I.job)
    I:Step(.2)
    assert(not cursor and not I.job and moves==before and data[1][2][2]==3)
    data[1][2]=stack
    PickupContainerItem,MailFrame=pickup,oldMail
end
do
    local before=moves
    StackSplitFrame=CreateFrame()
    StackSplitFrame:Show()
    I:StartSort(true)
    assert(not I.job and moves==before)
    StackSplitFrame:Hide()
    I:StartSort(false)
    assert(I.job)
    StackSplitFrame:Show()
    I:Step(.2)
    assert(not I.job and moves==before)
    StackSplitFrame:Hide()
end
I:StartSort(true) run()
assert(data[0][2][2]==20 and data[1][2][2]==7 and data[0][1][1]==5)
I:StartSort(false) run()
assert(data[0][1][1]==1 and data[0][2][1]==3 and data[0][3][2]==20 and data[0][4][2]==7)
assert(data[2][1][2]==1 and data[3][1][1]==4 and data[4][1][2]==1)
local n=moves I:StartSort(false) run() assert(n==moves)
fill()
I:StartSort(false) data[0][1]={1,1} run() assert(moves==n)
I:StartSort(false) bagids[1]=12 run() assert(moves==n) bagids[1]=11
I:StartSort(false) locked=true run() locked=nil assert(moves==n)
I:StartSort(false) cursor={4,2} run() assert(cursor and moves==n) cursor=nil
I:StartSort(false) I:Close() assert(not I.job and moves==n)
I:Open() fill() data[1][2]={2,3} stall=true I:StartSort(true) run() stall=false
assert(moves==n+1 and not cursor)
fill() I:StartSort(false) I:Step(.2)
local issued=moves
assert(I.job and issued==n+2)
locked=true
for i=1,14 do I:Step(.2) end
locked=nil
assert(I.job and moves==issued)
I:Step(.4)
assert(not I.job and moves==issued,"late unlock issued another move beyond the deadline")
log("PASS inventory: split, restack, ordering, exclusions, specialty, unknown, swaps, locks, cursor, close and timeout")

-- Vary duplicate stacks, empty slots, full bags and item order, with a fixed seed.
math.randomseed(137)
for case=1,50 do
    for _,bag in ipairs({0,1}) do
        for slot=1,sizes[bag] do
            local id=math.random(1,case<=10 and 5 or 7)
            data[bag][slot]=nil
            if id<=5 then data[bag][slot]={id,id==3 and 1 or math.random(1,20)} end
        end
    end
    local before=I:Scan({0,1})
    I:StartSort(false) run()
    local after=I:Scan({0,1})
    for id=1,5 do assert(before.counts[tostring(id)]==after.counts[tostring(id)]) end
    for j=2,table.getn(after) do
        local a,b=after[j-1],after[j]
        assert(not I.Less(b,a),"unexpected order in case "..case)
        if a.item and a.item==b.item then assert(a.count==a.limit) end
    end
    local count=moves
    I:StartSort(false) run()
    assert(count==moves and not cursor)
end
fill()
log("PASS inventory: 50 seeded inventories preserve item counts, full stacks and stable order")

BankFrame=CreateFrame("Frame","BankFrame")
BankFrame:SetScale(.85) BankFrame:SetAlpha(.9)
do
    -- A cold bank opens before its staged buttons finish painting.
    local stage,paint,step=DFUI.StagePanel,I.Paint
    function DFUI:StagePanel(owner,fn)
        if owner~=I.vault then return false end
        step=fn
        return true
    end
    I:Event("BANKFRAME_OPENED") I:Refresh()
    assert(step and I:BankActive() and not step())
    I.Paint=function() error("simulated deferred bank slot fault") end
    local ok,done=pcall(step)
    I.Paint,DFUI.StagePanel=paint,stage
    assert(ok and done and I.managing and not I.bankState and not I.vault:IsShown()
        and BankFrame.scale==.85 and BankFrame.alpha==.9,"deferred bank error left native bank hidden")
    I:Event("BANKFRAME_CLOSED") I:Refresh()
    log("PASS inventory: deferred slot failure restores native bank and ends the batch")
end
I:Event("BANKFRAME_OPENED") I:Refresh()
assert(I.bankState and I.vault:IsShown() and I.vault.buttons.Bag0Item1.template=="BankItemButtonGenericTemplate")
expectCount(I.vault.buttons.Bag0Item1,9)
expectCount(I.vault.buttons.Bag6Item1)
assert(I.vault.buttons.Bag6Item1:GetParent():GetID()==5)
do
    local old=SetItemButtonDesaturated
    function SetItemButtonDesaturated(btn,gray) btn.iconDF.gray=gray end
    for _,win in ipairs({I.vault,I.pack}) do
        local btn
        for _,s in pairs(win.buttons) do if s.record and s.record.icon then btn=s break end end
        assert(btn)
        local record=btn.record
        local status=record.locked
        for _,lock in ipairs({false,true}) do
            record.locked=not lock
            I:Paint(win,btn,record,"missing-item-xyz")
            assert(btn.searchAlpha==.2)
            record.locked=lock
            I:Paint(win,btn,record,"")
            assert(btn.iconDF.gray==lock and btn.searchAlpha==1)
        end
        record.locked=status
        I:Paint(win,btn,record,"")
    end
    SetItemButtonDesaturated=old
    log("PASS: combined inventory and bank keep current lock when clearing a search")
end
do
    NUM_BANKGENERIC_SLOTS=24
    local saved=I.owner.bank
    assert(table.getn(saved.slots)==2)
    sizes[-1]=0
    I:Event("PLAYERBANKSLOTS_CHANGED") I:Refresh()
    assert(I.pendingData and I.owner.bank==saved,"partial bank erased a prior snapshot")
    for i=1,12 do I:Update(.25) end
    assert(not I.pendingData and I.owner.bank==saved,"retry was unbounded")
    sizes[-1]=24
    local read=GetContainerItemInfo
    GetContainerItemInfo=function(b,s)
        if b==-1 and s==1 then return nil end
        return read(b,s)
    end
    I:Event("PLAYERBANKSLOTS_CHANGED") I:Refresh()
    assert(I.pendingData and I.owner.bank==saved,"synthetic count replaced a real stack")
    GetContainerItemInfo=read
    I:Update(.25)
    assert(not I.pendingData and I.owner.bank~=saved and I.owner.bank.slots[1].count==9)
    cursor={2,1}
    data[0][1][2]=7
    I:Event("BAG_UPDATE") I:Refresh()
    assert(I.cursorPending and I.owner.bags.slots[1].count==1)
    I:Update(3)
    cursor=nil
    I:Update(.25)
    assert(not I.cursorPending and I.owner.bags.slots[1].count==7,"no retry after cursor cleared")
    log("PASS inventory: incomplete bank, bounded retry, delayed count and cursor release without a bag event")
end
I:NativeBank()
assert(BankFrame.scale==.85 and BankFrame.alpha==.9)
I:Event("BANKFRAME_CLOSED") sizes[-1]=0 I:Refresh()
I:OpenHistory("bank") I:Refresh()
local record=I.archive.buttons.Record1
assert(record.record.count==9 and not record:GetScript("OnClick") and not record.template)
local other="another / character"
I.repo[other]={bags={slots={},stamp="yesterday"}}
for i=1,68 do table.insert(I.repo[other].bags.slots,{name="Item"..i,id=tostring(i),count=i}) end
local r,page,pages=I:HistoryPage(other,"bags","",2)
assert(table.getn(r)==8 and page==2 and pages==2)
assert(table.getn(I:HistoryPage(other,"bags","item68",1))==1)
assert(table.getn(I:HistoryKeys())==2)
do
    local sound=PlaySound
    PlaySound=noop
    local a=I.archive
    assert(a.selectedTab==a.bankTab and a.rockBackdrop and not a.avatar)
    a.switch:GetScript("OnClick")() I:Refresh()
    assert(a.key==other and a.stamp.text==DFUI.L("尚无快照"))
    a.packTab:GetScript("OnClick")() I:Refresh()
    assert(a.area=="bags" and a.pages.text=="1 / 2" and a.buttons.Record60:IsShown())
    a.next:GetScript("OnClick")() I:Refresh()
    assert(a.buttons.Record8.record.name=="Item68" and not a.buttons.Record9:IsShown() and not a.buttons.Record9.record)
    a.filter:SetText("Item68") I:Refresh()
    assert(a.page==1 and not a.buttons.Record2:IsShown() and a.buttons.Record1.record.name=="Item68")
    I.repo[other].bank={slots={}}
    a.bankTab:GetScript("OnClick")() I:Refresh()
    PlaySound=sound
    assert(a.stamp.text==DFUI.L("记录时间未知") and not a.buttons.Record1:IsShown())
end
DFUI:SetTempDB("Bags","rememberStock",false)
assert(not I.owner.bags and not I.owner.bank and not I.archive:IsShown() and I.repo[other].bags)
log("PASS inventory: bank overlay, native restore, immutable offline controls, character search, pagination and opt-out")

-- Screenshot fixtures. Keep real bag boundaries on either side of the page break.
DFUI:SetTempDB("Bags","rememberStock",true)
I:Command("combined")
sizes={[0]=16,[1]=18,[2]=18,[3]=16,[4]=16,[-1]=24,[5]=16,[6]=16,[7]=16,[8]=16,[9]=16,[10]=14}
local function populate(ids,occupied)
    local index=0
    for _,bag in ipairs(ids) do
        data[bag]={}
        for slot=1,sizes[bag] do
            index=index+1
            if index<=occupied then data[bag][slot]={2,1} end
        end
    end
end
populate(I.bags,71)
populate(I.bank,118)
data[9][1]={3,1}
function GetNumBankSlots() return 6 end
local scans,scan=0,I.Scan
function I:Scan(ids,previous) scans=scans+1 return scan(self,ids,previous) end
local function visible(window)
    local n=0
    for _,btn in pairs(window.buttons) do
        if btn:IsShown() then
            n=n+1
            assert(btn.width==37 and btn.height==37)
            assert(btn.x>=0 and btn.x+37<=window.width and -btn.y+37<=window.height)
        end
    end
    return n
end
I:Event("BAG_UPDATE") I:Refresh()
assert(visible(w)==84 and I.packList.free==13 and w.width==430 and w.height==478)
for i,s in ipairs(I.packList) do
    local btn=w.buttons["Bag"..(s.bag+1).."Item"..s.slot]
    assert(btn:IsShown() and btn:GetParent():GetID()==s.bag and btn:GetID()==s.slot)
    assert(btn.x==8+42*math.mod(i-1,10) and btn.y==-75-42*math.floor((i-1)/10),i)
end
assert(w.buttons.Bag5Item16.x==134 and w.buttons.Bag5Item16.y==-411)
assert(w.money.gold.text==15 and w.money.silver.text==92 and w.money.copper.text==45)
local e=w.filter
assert(e:IsVisible() and e.width==330 and e.height==18 and e.level>w:GetFrameLevel())
assert(e:GetParent()==w and e:GetAlpha()==1 and e.x==62 and e.y==-37)
I:Command("status")
local baseline=scans
for _,key in ipairs({"OnEscapePressed","OnTabPressed","clear"}) do
    e:SetText("ITEM3") I:Update(0)
    assert(e.clear:IsShown() and not e.hint:IsShown() and first.alpha==.2)
    e:GetScript("OnEnterPressed")() assert(e:GetText()=="ITEM3")
    if key=="clear" then click(e.clear) else e:GetScript(key)() end
    I:Update(0)
    assert(e:GetText()=="" and e.hint:IsShown() and not e.clear:IsShown() and first.alpha==1)
end
for _,key in ipairs({"enabled","bagSearch"}) do
    e:SetText("missing")
    DFUI.tempDB.Items[key]=false I:Update(0)
    assert(not e:IsShown() and e:GetText()=="" and first.alpha==1)
    DFUI.tempDB.Items[key]=true I:Update(0)
    assert(e:IsShown())
end
assert(scans==baseline)
local escape=noop
GameTooltip=CreateFrame()
ToggleGameMenu=escape
do
    local key,owner=GetBindingKey,GameTooltip.SetOwner
    local side
    function GetBindingKey(id) assert(id=="TOGGLEBACKPACK") return "B" end
    function GameTooltip:SetOwner(btn,at) assert(btn==w.avatar) side=at end
    local a=w.avatar
    local size=36/math.sqrt(2)
    local saved=SetPortraitToTexture
    for _,mode in ipairs({"error","zero","ok"}) do
        local sample=CreateFrame("Frame")
        sample.edges={sample:CreateTexture()}
        SetPortraitToTexture=function(t,path)
            if mode=="error" then error("invalid mask") end
            if mode=="zero" then return 0 end
            t:SetTexture(path)
        end
        I:Portrait(sample,"Interface\\Icons\\INV_Box_01")
        local p=sample.portrait
        assert(p.width==(mode=="ok" and 36 or size) and p.height==p.width)
        assert(p.x+p.width/2==14 and p.y-p.width/2==-17.5 and p.r=="Interface\\Icons\\INV_Box_01")
    end
    SetPortraitToTexture=saved
    log("PASS bag and bank portraits: missing mask, throw, zero and success at same center")
    assert(w.portrait.width==size and w.portrait.height==size)
    assert(w.portrait.x+size/2==14 and w.portrait.y-size/2==-17.5)
    assert(a.width==50 and a.height==40 and a.x==3 and a.y==-3)
    assert(not a.ring and a.glow.width==36 and a.glow.height==36 and a.glow.x==-3 and a.glow.y==3)
    assert(a.glow.r==I.art.."bags-atlas.tga" and a.glow.blend=="ADD" and not a.glow:IsShown())
    local function region(t,l,r,top,bot,h)
        assert(t.uv[1]*512==l and t.uv[2]*512==r and t.uv[3]*h==top and t.uv[4]*h==bot)
    end
    region(w.edges[1],1,151,305,455,512)
    region(a.glow,209,245,212,248,256)
    a:GetScript("OnEnter")()
    assert(side=="ANCHOR_LEFT" and string.find(GameTooltip.text,"(B)",1,true) and a.glow:IsShown())
    a:GetScript("OnLeave")() assert(not a.glow:IsShown())
    local title=w.titleButton
    title:GetScript("OnEnter")() assert(not a.glow:IsShown() and title.height==20)
    title:GetScript("OnDragStart")() assert(w.moving and not a.glow:IsShown())
    title:GetScript("OnDragStop")() click(title)
    assert(not w.moving and not I.menu.cover:IsShown())
    w.moved=nil
    title:GetScript("OnMouseDown")() click(title)
    title:GetScript("OnLeave")()
    assert(I.menu.owner==w and I.menu.cover:IsShown() and not a.glow:IsShown() and a.menuActive)
    assert(I.menu.proxy.allPoints==a and I.menu.x==-12 and I.menu.y==0)
    I.menu.proxy:GetScript("OnEnter")() assert(a.glow:IsShown())
    I.menu.proxy:GetScript("OnLeave")() assert(not a.glow:IsShown() and a.menuActive)
    I.menu.proxy:GetScript("OnEnter")()
    ToggleGameMenu()
    assert(not a.menuActive and not a.glow:IsShown() and ToggleGameMenu==escape)
    local oldShift=IsShiftKeyDown
    IsShiftKeyDown=function() return true end
    click(a) assert(not I.menu.cover:IsShown())
    IsShiftKeyDown=oldShift
    click(a) click(I.menu.proxy) assert(not a.menuActive and not a.glow:IsShown())
    log("PASS inventory: held bag corner and atlas UVs, pointer-only additive light, menu, shift, escape and drag")
    GetBindingKey,GameTooltip.SetOwner=key,owner
end
click(w.avatar)
local m=I.menu
assert(m.cover:IsShown() and ToggleGameMenu~=escape)
do
    assert(m.title.text==DFUI.L("背包管理") and m.Bg and m.edges and m.close.currentType=="close")
    assert(m.handle.height==DFUI.PANEL_TITLE_HEIGHT and m.handle.width+3<m.width-m.close.width-3)
    assert(m.rows[1]._dfSelState and not m.rows[2]._dfSelState and not m.rows[3]._dfSelState)
    assert(m.rows[1].y==m.rows[3].y and m.rows[1].x+m.rows[1].width<m.rows[2].x)
    assert(m.rows[5].icon and m.rows[5].textLabel.text==DFUI.L("整理排除") and m.rows[8].check.checked)
    assert(m.rows[11].kind=="action" and m.rows[11].y==m.rows[12].y)
    local function bounds()
        for i,b in ipairs(m.rows) do
            assert(b.x>=0 and b.x+b.width<=m.width and -b.y>=m.handle.height and -b.y+b.height<=m.height)
            for j=1,i-1 do
                local a=m.rows[j]
                assert(a.x+a.width<=b.x or a.y-a.height>=b.y)
            end
        end
    end
    bounds()
    local starts,stops=0,0
    local beforeX,beforeY=w.x,w.y
    local originalScale=w:GetScale()
    function m:StartMoving() starts=starts+1 end
    function m:StopMovingOrSizing() stops=stops+1 end
    function m:GetLeft() return starts>stops and 210 or 0 end
    function m:GetTop() return starts>stops and 640 or 0 end
    m.handle:GetScript("OnDragStart")()
    assert(m.moving and not w.moving and starts==1)
    m.handle:GetScript("OnDragStop")()
    assert(not m.moving and stops==1 and w.x==beforeX and w.y==beforeY)
    assert(m.x==210 and m.y==640 and w.menuPosition.x==210*originalScale)
    click(m.rows[6]) bounds()
    assert(m.title.text==DFUI.L("按类型收纳") and m.rows[1].kind=="back" and m.x==210 and m.y==640)
    click(m.rows[4]) bounds()
    assert(m.title.text==DFUI.L(I.groups[3]).." · "..DFUI.L("收纳") and m.x==210 and m.y==640)
    click(m.rows[1]) click(m.rows[1]) bounds()
    click(m.close) assert(not m.cover:IsShown() and ToggleGameMenu==escape)
    w:SetScale(.8) click(w.avatar)
    assert(m.x*.8==210*originalScale and m.y*.8==640*originalScale)
    m.handle:GetScript("OnDragStart")()
    ToggleGameMenu()
    assert(stops==2 and not m.moving and not m.cover:IsShown())
    w:SetScale(originalScale) click(w.avatar)
    click(m.handle)
    assert(not w.menuPosition and m.x==-12 and m.y==0 and m.cover:IsShown())
    m.GetLeft,m.GetTop,m.StartMoving,m.StopMovingOrSizing=nil,nil,nil,nil
    log("PASS inventory: metal management panel, tabs, controls, independent drag, scale, subpages, close and reset")
end
ToggleGameMenu()
assert(not m.cover:IsShown() and I:Shown() and ToggleGameMenu==escape)
do
    click(w.avatar)
    local old,calls=ToggleGameMenu,0
    local function other() calls=calls+1 old() end
    ToggleGameMenu=other
    m.cover:Hide()
    click(w.avatar) ToggleGameMenu()
    assert(ToggleGameMenu==other)
    ToggleGameMenu()
    assert(calls==1)
    ToggleGameMenu=escape
end
click(w.avatar) click(m.rows[8]) I:Refresh() assert(not e:IsShown() and m.cover:IsShown() and not m.rows[8].check.checked)
click(m.rows[8]) I:Refresh() assert(e:IsShown() and m.rows[8].check.checked)
click(m.rows[5])
assert(m.exclude and m.rows[2].bag==0 and m.rows[6].bag==4)
m.rows[2]:GetScript("OnEnter")()
assert(first.zone:IsShown() and not w.buttons.Bag2Item1.zone:IsShown())
click(m.rows[2]) assert(I.owner.excluded[0])
click(m.rows[2]) assert(not I.owner.excluded[0])
click(m.rows[1]) click(m.rows[2]) I:Refresh()
assert(not first.zone:IsShown() and I:Option("inventoryMode")=="分类")
click(w.avatar) click(m.rows[1]) I:Refresh()
click(w.avatar) click(m.rows[4]) assert(I.job and I.job.stackOnly)
click(w.avatar) click(m.rows[3]) click(m.rows[5])
assert(I:Combined() and not m.exclude and m.cover:IsShown())
ToggleGameMenu() click(w.sort) assert(not I.job)
click(w.sort) assert(I.job and not I.job.stackOnly)
e:SetText("missing") I:Close()
assert(not I.job and e:GetText()=="")
I:Open() I:Refresh()
click(w.avatar) click(m.rows[11]) I:Refresh()
assert(I.archive:IsShown() and I.archive.area=="bags")
I.archive:Hide()
local oldGui,opened=DFUI.gui,nil
DFUI.gui={Base={OpenConfig=function(_,index) opened=index end}}
click(w.avatar) click(m.rows[12]) assert(opened==8)
DFUI.gui=oldGui
click(w.avatar) click(m.rows[3]) assert(not I:Combined() and not I:Shown())
I:Command("combined") I:Refresh()
log("PASS inventory: 84 slots, 13 free, top-left grid and physical IDs, search gates and focus, menu actions, exclusions, stop and Escape")

I:ToggleBagBar() I:Update(0)
assert(not I:BarExpanded())
I:Event("BANKFRAME_OPENED") I:Refresh()
local v=I.vault
assert(v.stripPanel:IsShown() and v.ownedText.text==DFUI.L("已购 ").."6/6" and v.equippedText.text==DFUI.L("已装备 ").."6")
for id=5,10 do assert(v.bagSlots[id].icon:IsShown() and v.bagSlots[id].owned) end
assert(not v.purchase:IsShown() and not I:BarExpanded())
I:ToggleBagBar() I:Update(0)
assert(I:BarExpanded() and v.stripPanel:IsShown())
assert(not v.Bg:IsShown() and v.rockBackdrop and v.rockBackdrop:IsShown())
assert(w.Bg:IsShown() and not w.rockBackdrop and string.find(w.Bg.r,"UI-Background-Rock.blp",1,true))
assert(v.width==561 and v.height==629 and visible(v)==118)
assert(not v.up and not v.down and not v:GetScript("OnMouseWheel") and not next(v.headers))
for i,s in ipairs(I.bankList) do
    local b=v.buttons["Bag"..(s.bag+1).."Item"..s.slot]
    assert(b:IsShown() and b.record==s and b:GetParent():GetID()==s.bag and b:GetID()==s.slot)
    assert(b.x==31+42*math.mod(i-1,12) and b.y==-92-42*math.floor((i-1)/12),i)
end
log("PASS inventory: 118 physical bank slots, continuous 12-column grid without scrolling or bag headers")
assert(v.filter.width==110 and v.filter.x==-46 and v.filter.y==-34)
assert(v.buttons.Bag0Item1.x==31 and v.buttons.Bag0Item1.y==-92)
assert(not v.fold and not w.fold and not v.bagSlots[-1] and v.stripPanel.y==34)
assert(v.bagSlots[10]:GetParent()==v.stripPanel and v.bagSlots[10].space.text=="")
assert(v.bagSlots[10].owned and v.sort.x==-12 and not v.purchase:IsShown())
I:UpdateMoneyBar(w,999999999)
assert(w.money.gold.text=="99,999" and w.money.silver.text==99 and w.money.copper.text==99)
assert(I:FormatGold(99999)=="99,999" and I:FormatGold(1234567)=="1,234,567")
local last=v.buttons.Bag9Item16
local full=I.owner.bank
assert(table.getn(full.slots)==118 and full.slots[89].bag==9 and full.slots[89].slot==1)
baseline=scans
v.filter:SetText("Weapon") I:Update(0)
assert(v.hits==1 and string.find(v.notice.text,"1") and v.bagSlots[9].space.text==1)
do
    local money,cool=GetMoney,ContainerFrame_UpdateCooldown
    local pack,bank,reads,seen=w.generation,v.generation,0,{}
    GetMoney=function() reads=reads+1 return 123456 end
    ContainerFrame_UpdateCooldown=function(id,btn)
        assert(id~=-1 and btn.record.bag==id and btn.record.icon and not seen[btn])
        seen[btn]=true
    end
    for i=1,20 do I:Event("PLAYER_MONEY") I:Event("BAG_UPDATE_COOLDOWN") end
    I:Update(.016)
    assert(reads==1 and tonumber(w.money.gold.text)==12 and tonumber(w.money.copper.text)==56)
    assert(v.money.gold.text==12 and v.money.copper.text==56)
    assert(w.generation==pack and v.generation==bank and scans==baseline)
    for _,window in ipairs({w,v}) do
        for _,btn in pairs(window.buttons) do
            local s=btn.record
            if s and s.icon and s.bag~=-1 then assert(seen[btn]) end
        end
    end
    I:Update(.016)
    assert(reads==1)
    GetMoney,ContainerFrame_UpdateCooldown=money,cool
    log("PASS inventory: money and cooldown bursts preserve pack and bank layout, search and staged buttons")
end
cursor={2,1} I:ToggleBagBar() assert(I:BarExpanded()) cursor=nil
StackSplitFrame=CreateFrame() StackSplitFrame:Hide()
assert(v.buttons.Bag10Item1:IsShown() and v.buttons.Bag10Item1.alpha==1)
assert(visible(v)==118 and v.buttons.Bag0Item1.alpha==.2)
assert(last:IsShown())
last:GetScript("OnDragStart")() I:ToggleBagBar() assert(I:BarExpanded()) last:GetScript("OnDragStop")()
local nextSlot=v.buttons.Bag10Item1
assert(nextSlot.x==199 and nextSlot.y==-386 and nextSlot.alpha==1 and last:IsShown())
assert(nextSlot:GetParent():GetID()==9 and nextSlot.id==1 and v.buttons.Bag11Item14.x==409 and v.buttons.Bag11Item14.y==-470)
local count=clicks
click(last) click(nextSlot) assert(clicks==count+2)
v.filter:SetText("missing") I:Update(0) assert(v.hits==0)
v.filter:SetText("") I:Update(0)
click(v.bagSlots[9]) I:Update(0)
assert(v.selectedBag==9 and nextSlot:IsShown() and nextSlot.alpha==1 and nextSlot.zone:IsShown())
assert(last.y==nextSlot.y and last.x+42==nextSlot.x and not last.zone:IsShown())
assert(last.alpha==.32)
assert(v.bagSlots[9].check:IsShown())
click(v.avatar) assert(m.rows[4].title=="显示银行包位" and m.rows[1].y==-28)
assert(m.title.text==DFUI.L("银行管理") and m.x==12 and not v.menuPosition)
assert(m.proxy.allPoints==v.avatar and v.avatar.menuActive and not w.avatar.menuActive)
cursor={2,1} click(m.rows[4]) I:Update(0) cursor=nil
assert(v.stripPanel:IsShown())
click(m.rows[4]) I:Update(0) click(m.close)
assert(I:BarExpanded() and not v.stripPanel:IsShown() and not w.stripPanel:IsShown())
assert(v.height==551 and v.buttons.Bag0Item1.y==-92 and not v.selectedBag and last.alpha==1)
assert(not v.bagSlots[9].check:IsShown())
click(v.bagSlots[9]) assert(not v.selectedBag and visible(v)==118)
do
    v.filter:SetText("Weapon") I:Update(0)
    assert(v.hits==1 and nextSlot.alpha==1 and v.height==551 and visible(v)==118)
    v.filter:SetText("") I:Update(0)
    local oldScans=scans
    w.bagSlots[1].title=nil
    w.summaryList=nil
    I:Refresh()
    assert(w.bagSlots[1].title and not w.stripPanel:IsShown() and oldScans==scans)
end
click(w.avatar) assert(w.stripPanel:IsShown() and m.rows[1].y==-100 and m.rows[10].title=="显示包栏")
click(m.rows[10]) I:Update(0) click(m.close)
assert(not I:BarExpanded() and not v.stripPanel:IsShown())
click(v.avatar) click(m.rows[4]) I:Update(0) click(m.close)
assert(not I:BarExpanded() and v.stripPanel:IsShown() and v.height==629)
I:ToggleBagBar() I:Update(0)
assert(I:BarExpanded() and v.stripPanel:IsShown() and not w.stripPanel:IsShown() and v.height==629)
local function buttonCount()
    local n=0
    for _,b in pairs(v.buttons) do n=n+1 end
    return n
end
local total=buttonCount()
for i=1,20 do
    I:ToggleBagBar() I:Update(0)
    I:ToggleBagBar() I:Update(0)
    I:Event("BAG_UPDATE_COOLDOWN") I:Update(0)
end
assert(total==118 and total==buttonCount() and scans==baseline and I.owner.bank==full)
local function screen(width,height)
    function UIParent:GetWidth() return width end
    function UIParent:GetHeight() return height end
    for _,s in ipairs({.6,1,1.3}) do
        DFUI:SetTempDB("Bags","inventoryScale",s)
        I:Refresh()
        assert(I.archive.scale<=s and (I.archive.height+60)*I.archive.scale<=height+.01)
        assert(I.archive.selectedTab==I.archive.bankTab and visible(I.archive)==60)
        assert(w.scale<=s and v.scale<=s and v.scale*v.height<=height-51.99)
        assert(visible(v)==118 and (v.y-v.height)*v.scale>=19.99)
        assert((v.x+v.width+18)*v.scale<=w.x*w.scale+.01 and (w.x+430)*w.scale<=width)
        assert((w.y-w.height)*w.scale>=19.99 and v.y*v.scale<=height)
    end
end
I:OpenHistory("bank") I:Refresh()
dofile("tests/panel_matrix.lua")(log,"inventory",screen)
-- Simulate StartMoving returning coordinates in the scaled child's space.
do
    local previous=w.moved
    local function gap(width) return width-(w.x+w.width)*w.scale end
    for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        local width,height=res[1],res[2]
        function UIParent:GetWidth() return width end
        function UIParent:GetHeight() return height end
        for _,s in ipairs({.6,1,1.3}) do
            w.moved,w.atRight=nil,nil
            DFUI:SetTempDB("Bags","inventoryScale",s)
            I:Refresh()
            assert(math.abs(gap(width)-20)<.01)
            function w:GetLeft() return self.x end
            function w:GetTop() return self.y end
            w:GetScript("OnDragStart")()
            w.x=width/w.scale-w.width
            w:GetScript("OnDragStop")()
            I:Refresh()
            assert(w.atRight and math.abs(gap(width))<.01)
            assert((v.x+v.width+18)*v.scale<=w.x*w.scale+.01)
            local delta=math.min(7,w.x-(v.x+v.width+18)*v.scale/w.scale)
            w:GetScript("OnDragStart")()
            w.x=w.x-delta
            w:GetScript("OnDragStop")()
            I:Refresh()
            assert(not w.atRight and math.abs(gap(width)-delta*w.scale)<.01)
        end
    end
    w.GetLeft,w.GetTop,w.moved,w.atRight=nil,nil,previous,nil
    log("PASS: right-edge pack drag and release, manual gap, default margin and bank separation, 12 layouts")
end
screen(1024,768) screen(1366,768) screen(1920,1080)
I.archive:Hide()
assert(v.scale==1.3 and w.scale==1.3)
do
    local old=MainMenuBarBackpackButton
    MainMenuBarBackpackButton=CreateFrame()
    function MainMenuBarBackpackButton:GetTop() return 72 end
    function MainMenuBarBackpackButton:GetRight() return 1275 end
    function MainMenuBarBackpackButton:GetEffectiveScale() return 1.5 end
    I:Refresh()
    assert((w.y-w.height)*w.scale>=115.99)
    MainMenuBarBackpackButton:Hide() I:Refresh()
    assert(math.abs((w.y-w.height)*w.scale-88)<.01)
    MainMenuBarBackpackButton=old
end
do
    local stop=v.StopMovingOrSizing
    function v:GetLeft() return self.x end
    function v:GetTop() return self.y end
    function v:StopMovingOrSizing() self.x,self.y=0,0 end
    v:GetScript("OnDragStart")()
    v.x,v.y=75,610
    v:GetScript("OnDragStop")()
    assert(v.x==75 and v.y==610,"bank lost drop")
    v.StopMovingOrSizing=stop
    function v:GetLeft() return 10000 end
    function v:GetTop() return -100 end
    function w:GetLeft() return -500 end
    function w:GetTop() return 2000 end
    v.moved,w.moved=true,true
    I:Refresh()
    assert(v.x>0 and v.y>=v.height and w.x>=0 and w.y*w.scale<=1080)
    assert((v.x+v.width+18)*v.scale<=w.x*w.scale+.01)
    w.moved,v.moved=nil,nil
    w.GetTop,w.GetLeft,v.GetTop,v.GetLeft=nil,nil,nil,nil
end
do
    -- Stress the frame and backdrop beyond 3 x 256 UI units, then shrink it.
    local holder=v.rockBackdrop
    local create,extra=holder.CreateTexture,{}
    function holder:CreateTexture()
        local tile=create(self)
        table.insert(extra,tile)
        return tile
    end
    for id=5,10 do sizes[id]=32 end
    I:Event("PLAYERBANKBAGSLOTS_CHANGED") I:Refresh()
    holder.CreateTexture=create
    assert(visible(v)==216 and v.height==965 and (v.y-v.height)*v.scale>=19.99)
    assert(extra[1]:IsShown() and extra[1].y==-768 and extra[1].height==173)
    for id=5,8 do sizes[id]=16 end
    sizes[9],sizes[10]=1,0
    I:Event("PLAYERBANKBAGSLOTS_CHANGED") I:Refresh()
    assert(not extra[1]:IsShown() and visible(v)==89 and v.height==545)
    total=buttonCount()
end
assert(table.getn(I.bankList)==89 and nextSlot:IsShown() and not v.buttons.Bag11Item14:IsShown())
sizes[9]=0
I:Event("PLAYERBANKBAGSLOTS_CHANGED") I:Refresh()
assert(table.getn(I.bankList)==88 and not nextSlot:IsShown())
count=clicks click(nextSlot) assert(count==clicks)
for id=5,8 do sizes[id]=0 end
function GetNumBankSlots() return 1 end
I:ToggleBagBar()
I:Event("PLAYERBANKBAGSLOTS_CHANGED") I:Refresh()
assert(not I:BarExpanded() and v.stripPanel:IsShown() and v.ownedText.text==DFUI.L("已购 ").."1/6" and v.equippedText.text==DFUI.L("已装备 ").."0")
assert(visible(v)==24 and v.height==353 and v.bagSlots[5].owned and not v.bagSlots[6].owned)
assert(v.bagSlots[5].emptyBag:IsShown() and v.bagSlots[6].red:IsShown())
assert(v.bagSlots[5].symbol.text=="" and v.bagSlots[6].symbol.text=="+" and v.bagSlots[7].lock:IsShown())
for id=6,10 do
    local b=v.bagSlots[id]
    assert(b.red.width==b.width-4 and b.red.height==b.height-4 and b.red.x==0 and b.red.y==0)
    assert(b.testPressed.allPoints==b.red)
end
assert(v.purchase:IsShown() and not v.down)
do
    local calls,put=0
    function GetBankSlotCost(n) assert(n==1) return 1000 end
    StaticPopupDialogs={CONFIRM_BUY_BANK_SLOT={}}
    function StaticPopup_Show(key) assert(key=="CONFIRM_BUY_BANK_SLOT") calls=calls+1 end
    click(v.bagSlots[7]) assert(calls==0)
    click(v.bagSlots[6]) assert(calls==1 and BankFrame.nextSlotCost==1000 and I:BankActive())
    cursor={11,1} function PutItemInBag(id) put=id end
    v.bagSlots[6]:GetScript("OnReceiveDrag")() assert(not put and calls==1)
    v.bagSlots[5]:GetScript("OnReceiveDrag")() assert(put==25)
    cursor=nil
    I:Refresh()
    assert(v.purchase.cost.text==string.format(DFUI.L("花费：%d 金 %d 银 %d 铜"),0,10,0))
    click(v.purchase.buy) assert(calls==2)
    I:ToggleBagBar() I:Update(0)
    log("PASS inventory: independent bank strip, equipped icons, purchased counts and empty slots with collapsed HUD")
    PutItemInBag=nil StaticPopupDialogs=nil StaticPopup_Show=nil GetBankSlotCost=nil
end
click(v.avatar) click(m.rows[5]) I:Refresh() assert(I.archive.area=="bank") I.archive:Hide()
click(v.bagSlots[6]) I:Refresh()
assert(not I.bankState and BankFrame.scale==.85 and BankFrame.alpha==.9)
I:Event("BANKFRAME_CLOSED") I:Refresh()
count=clicks click(v.buttons.Bag0Item1) assert(clicks==count)
for i=1,5 do
    I:Event("BANKFRAME_OPENED") I:Refresh() assert(I.bankState and visible(v)==24)
    I:Event("BANKFRAME_CLOSED") I:Refresh()
    assert(BankFrame.scale==.85 and BankFrame.alpha==.9 and buttonCount()==total)
end
log("PASS inventory: adaptive bank 24/88/89/118/216, folded strips, empty slot, purchase confirmation, restore and scaling")
do
    I:Event("BANKFRAME_OPENED") I:Refresh()
    assert(I:BankActive())
    local scan,prior,attempts=I.Scan,I.owner.bank,0
    function I:Scan(ids,previous)
        if ids==self.bank then
            attempts=attempts+1
            error("simulated bank scan failure")
        end
        return scan(self,ids,previous)
    end
    I:Event("PLAYERBANKSLOTS_CHANGED")
    local ok=pcall(I.Refresh,I)
    assert(ok and I.managing and not I.bankState and not v:IsShown() and BankFrame.scale==.85
        and BankFrame.alpha==.9,"bank scan failure stranded the player")
    for i=1,10 do I:Update(.016) end
    assert(attempts==1 and I.owner.bank==prior and not I.dirty)
    I.Scan=scan
    I:Event("BANKFRAME_CLOSED") I:Refresh()
    log("PASS inventory: bank scan failure restores native bank and preserves the last complete inventory")
end
local updateVault=I.UpdateVault
I.UpdateVault=function() error("simulated bank drawing failure") end
I:Event("BANKFRAME_OPENED") I:Refresh()
assert(I.managing and not I.bankState and not v:IsShown() and BankFrame.scale==.85 and BankFrame.alpha==.9)
I.UpdateVault=updateVault
I:Refresh() assert(not I.bankState)
do
    local cool=ContainerFrame_UpdateCooldown
    sizes[9]=1
    I:Event("BANKFRAME_CLOSED") I:Event("BANKFRAME_OPENED") I:Refresh()
    assert(I:BankActive())
    ContainerFrame_UpdateCooldown=function(id,btn)
        if id==9 then error("simulated bank cooldown failure") end
        return cool(id,btn)
    end
    I:Event("BAG_UPDATE_COOLDOWN") I:Update(.016)
    ContainerFrame_UpdateCooldown=cool
    sizes[9]=0
    assert(I.managing and not I.bankState and not v:IsShown() and BankFrame.scale==.85 and BankFrame.alpha==.9)
end
I:Event("BANKFRAME_CLOSED") I:Event("BANKFRAME_OPENED") I:Refresh()
assert(I.bankState and v:IsShown())
BankFrame:Hide() I:Update(0)
assert(not I.bankState and not v:IsShown() and BankFrame.scale==.85 and BankFrame.alpha==.9)
I:Event("BANKFRAME_CLOSED")
log("PASS inventory: render and cooldown faults restore native bank, next visit retries, hidden bank releases overlay")
do
    local items,N=DFUI.tempDB.Items,DFUI.Tweaks
    local saved,profiles,migration=N.state,DFUI_PROFILES,DFUI_TweaksMigration
    DFUI_PROFILES,DFUI_TweaksMigration={Default={Items={}}},{}
    N:BeforeSync()
    assert(DFUI_PROFILES.Default.Items.qualityBorders==false and DFUI_PROFILES.Default.Items.bagSearch==false)
    items.qualityBorders,items.bagSearch=false,false
    I:Refresh()
    local function checkTrim(key)
        local trim=first.trim
        assert(not first.qualityDF and string.find(trim.r,"slot_"..key..".tga",1,true),key)
        assert(not first.rim and trim.allPoints==first,"solid backing would square off the corners")
        assert(trim.alpha==(key=="neutral" and .65 or key=="green" and .90 or 1))
        assert(trim.tint[1]==1 and trim.tint[2]==(key=="green" and .80 or 1) and trim.tint[3]==1)
        assert(trim.uv[1]==12/64 and trim.uv[2]==52/64 and trim.uv[3]==12/64 and trim.uv[4]==52/64)
        local uv=first.iconDF.uv
        assert(uv[1]==4/64 and uv[2]==60/64 and uv[3]==4/64 and uv[4]==60/64)
    end
    assert(e:IsShown())
    checkTrim("green")
    assert(not items.qualityBorders and not items.bagSearch)
    N.state.before.Items.qualityBorders=false
    I:Refresh() checkTrim("neutral")
    N.state.before.Items.qualityBorders=nil
    click(w.avatar) click(m.rows[9]) I:Refresh()
    assert(not I:Enhance("qualityBorders")) checkTrim("neutral")
    click(m.rows[9]) I:Refresh()
    assert(I:Enhance("qualityBorders")) checkTrim("green")
    assert(DFUI_SettingsHistory.Default[1]=="Items.qualityBorders")
    click(m.rows[8]) I:Refresh() click(m.close)
    assert(not e:IsShown())
    N.state,DFUI_PROFILES,DFUI_TweaksMigration=saved,profiles,migration
    items.qualityBorders,items.bagSearch=true,true
    local s=I.packList[1]
    for _,q in ipairs({2,3,4,5}) do
        s.quality=q
        I:Paint(w,first,s,"")
        checkTrim(({[2]="green",[3]="blue",[4]="epic",[5]="legendary"})[q])
    end
    s.quality=1
    I:Paint(w,first,s,"")
    assert(first.iconDF:IsShown()) checkTrim("neutral")
    assert(I:Matches(s,"消耗品") and I:Matches(s,"Food"))
    local detail
    ITEM_QUALITY1_DESC="普通"
    function GameTooltip:IsOwned(b) return b==first end
    function GameTooltip:AddLine(text) if string.find(text,"Food") then detail=text end end
    first:GetScript("OnEnter")()
    assert(detail=="普通  ·  Consumable / Food")
    data[0][1]={2,37} I:Event("BAG_UPDATE") I:Refresh() expectCount(first,37)
    data[0][1]={3,-7} I:Event("BAG_UPDATE") I:Refresh() expectCount(first,7) assert(first.count==1)
    data[0][1]=nil I:Event("BAG_UPDATE") I:Refresh() expectCount(first)
    assert(not first.iconDF:IsShown()) checkTrim("neutral")
end
log("PASS inventory: native count layering, charges, empty reset, quality rims, type tips, legacy defaults and explicit opt-outs")

-- Use the merchant, quest and loot fixtures without changing actual saved data.
do
    I.owner.excluded={}
    sizes={[0]=16,[1]=4,[2]=2,[3]=3,[4]=2,[-1]=24,[5]=5}
    fill()
    I.previous=nil
    I.fresh={}
    I:Event("BAG_UPDATE") I:Refresh()
    assert(not next(I.fresh) and not next(I.glowing))
    local a,b=w.buttons.Bag1Item2,w.buttons.Bag2Item2
    assert(w.buttons.Bag2Item1.questFrame:IsShown())
    function GetNumQuestLogEntries() return 2 end
    function GetQuestLogTitle(i) return "Quest",10,nil,i==1 end
    function GetNumQuestLeaderBoards(i) assert(i==2) return 2 end
    function GetQuestLogLeaderBoard(j,i)
        assert(i==2)
        if j==1 then return "Item2： 12 / 20","item" end
        return "Item3: 0/2","monster"
    end
    local base=scans
    I:Event("QUEST_LOG_UPDATE") I:Refresh()
    assert(a.questFrame:IsShown() and b.questFrame:IsShown() and not w.buttons.Bag1Item3.questFrame:IsShown())
    assert(a.record.group==3 and not a.quest:IsShown() and scans==base)
    function GetNumQuestLogEntries() return 0 end
    I:Event("QUEST_LOG_UPDATE") I:Refresh()
    assert(not a.questFrame:IsShown() and not a.quest:IsShown())
    data[0][2][2]=14
    I:Event("BAG_UPDATE") I:Refresh()
    assert(a.newGlow:IsShown() and string.find(a.newGlow.r,"spellbook_retail_bags.tga",1,true) and a.newGlow.uv[1]==399/512 and a.flash:IsShown() and not b.newGlow:IsShown())
    expectCount(a,14)
    base=scans
    I:Pulse(.5) assert(math.abs(a.newGlow.alpha-.2)<.001)
    I:Pulse(.5) assert(a.newGlow.alpha==1 and not a.flash:IsShown() and scans==base)
    I:Event("PLAYER_MONEY") I:Refresh() assert(not a.flash:IsShown())
    for q=0,7 do
        a.record.quality=q I:Paint(w,a,a.record,"")
        local x,y=({209,209,399,358,209,93,317,440})[q+1],({133,133,1,1,92,214,1,1})[q+1]
        local uv=a.newGlow.uv
        assert(a.newGlow.r==a.flash.r and a.flash.width==90 and a.flash.uv[4]==91/256)
        assert(uv[1]==x/512 and uv[2]==(x+39)/512 and uv[3]==y/256 and uv[4]==(y+39)/256)
    end
    DFUI:SetTempDB("Bags","markNew",false) I:Refresh() assert(not a.newGlow:IsShown() and not next(I.glowing))
    DFUI:SetTempDB("Bags","markNew",true) I:Refresh()
    -- Hover acknowledges only the displayed stack, even without tooltip ownership.
    data[1][2][2]=16
    I:Event("BAG_UPDATE") I:Refresh()
    assert(a.newGlow:IsShown() and b.flash:IsShown())
    data[1][2]={3,1}
    b:GetScript("OnEnter")()
    assert(b.newGlow:IsShown(),"stale button acknowledged a different item")
    data[1][2]={2,16}
    b:GetScript("OnEnter")()
    assert(not b.newGlow:IsShown() and not b.flash:IsShown() and not I.glowing[b],"hover left the new item flashing")
    I:Pulse(.1) I:Refresh()
    I:Event("BAG_UPDATE") I:Refresh()
    assert(a.newGlow:IsShown() and not b.newGlow:IsShown() and not b.flash:IsShown())
    a:GetScript("OnEnter")()
    assert(not next(I.fresh) and not next(I.glowing))
    data[1][2][2]=17
    I:Event("BAG_UPDATE") I:Refresh()
    assert(b.newGlow:IsShown() and b.flash:IsShown() and not a.newGlow:IsShown())
    log("PASS inventory: hover clears only the current stack until its next gain")
    I:Close() I:Open() I:Refresh() assert(not next(I.glowing))
    data[0][2][2]=13 data[0][4]={2,1}
    I:Event("BAG_UPDATE") I:Refresh() assert(not next(I.fresh))
    local price=I.VendorValue
    assert(price(I,"25")>0)
    I.VendorValue=function(_,id) return id=="5" and 7 end
    I.owner.protected["5"]=nil
    MerchantFrame:Show() I:Event("MERCHANT_SHOW") I:Refresh()
    assert(first.junk:IsShown() and not a.junk:IsShown())
    I:ToggleProtection(link(5)) I:Refresh()
    assert(not first.junk:IsShown() and first.guard.text==DFUI.L("保"))
    I:ToggleProtection(link(5)) I.VendorValue=function() return 0 end
    I:Refresh() assert(not first.junk:IsShown())
    I.VendorValue=price
    MerchantFrame:Hide() I:Event("MERCHANT_CLOSED") I:Refresh() assert(not first.junk:IsShown())
    log("PASS inventory: quest border and indexed goals, per-stack pulse, quality variants, merchant value and protection")
end

do
    local function refresh()
        I:Event("BAG_UPDATE")
        I:Refresh()
    end
    local function finish()
        for i=1,45 do I:Update(.2) end
        assert(not I.job and not I.incoming and not cursor)
    end
    local owner=I.owner
    assert(not owner.autoRoute and not next(owner.routes))
    fill() refresh()
    click(w.avatar) click(m.rows[6])
    assert(m.exclude=="routes" and m.rows[9].disabled)
    click(m.rows[4]) -- consumables
    assert(m.rows[5].disabled and m.rows[7].disabled and not m.rows[4].disabled)
    click(m.rows[4]) -- bag 1
    assert(owner.routes[3]==1)
    click(m.rows[9]) run() refresh()
    assert(not data[0][2] and data[1][2][2]==20 and data[1][3][2]==7)
    assert(data[2][1][2]==1 and data[4][1][2]==1)
    click(w.avatar) click(m.rows[6]) click(m.rows[8]) click(m.cover)
    assert(owner.autoRoute)
    data[0]={{2,5}} data[1]={{2,18}} data[2]={} data[3]={} data[4]={}
    I.previous=nil refresh() assert(not I.incoming)
    local prior=moves
    IsShiftKeyDown=function() return true end
    data[0][1][2]=8 refresh()
    data[0][1][2]=10 refresh()
    assert(I.incoming and moves==prior)
    LootFrame=CreateFrame() I:Update(.6) assert(not I.job and I.incoming)
    LootFrame:Hide() I:Update(.6) assert(not I.job and I.incoming)
    IsShiftKeyDown=noop finish()
    assert(moves==prior+2 and data[0][1][2]==5 and data[1][1][2]==20 and data[1][2][2]==3)
    assert(not I.incoming and not I.job)
    assert(not first.newGlow:IsShown() and w.buttons.Bag2Item1.newGlow:IsShown())
    I:Close() data[0][2]={2,4} refresh() finish()
    assert(not data[0][2] and data[1][2][2]==7 and not I:Shown())
    I:Open() I:Refresh()
    data[1]={{2,20},{3,1},{3,1},{3,1}}
    data[0][2]={2,4} refresh() prior=moves finish()
    assert(moves==prior and data[0][2][2]==4)
    data[1][4]=nil refresh() finish() assert(moves==prior)
    owner.excluded[1]=true
    data[0][3]={2,4} refresh() finish() assert(moves==prior)
    owner.excluded[1]=nil
    data[0][4]={2,4} refresh() assert(I.incoming)
    I:Close() finish() assert(moves==prior)
    I:Open() I:Refresh()
    data[0][5]={2,1} refresh() assert(I.incoming)
    UnitAffectingCombat=function() return true end
    finish() UnitAffectingCombat=noop assert(moves==prior)
    data[0][6]={2,2} refresh() assert(I.incoming)
    MerchantFrame:Show() I:Event("MERCHANT_SHOW") finish()
    MerchantFrame:Hide() I:Event("MERCHANT_CLOSED") assert(moves==prior)
    data[0][7]={2,1} refresh()
    cursor={3,1} I:Update(.6) cursor=nil finish() assert(moves==prior)
    data[0][8]={2,1} refresh()
    bagids[1]=12 finish() bagids[1]=11 assert(moves==prior)
    sizes[3]=4 data[3][4]={2,6} refresh() finish() assert(moves==prior and not next(I.fresh))
    sizes[3]=3 data[3][4]=nil refresh()
    data[0][9]={2,1} refresh()
    data[0][9]={3,1} refresh() finish() assert(moves==prior)
    I.atBank=true data[0][6]={2,1} refresh() I.atBank=nil finish() assert(moves==prior)
    Bagshui=true data[0][11]={2,1} refresh() Bagshui=nil finish() assert(moves==prior)
    I:Open() I:Refresh()
    owner.autoRoute=nil
    click(w.avatar) click(m.rows[6]) click(m.rows[4]) click(m.rows[2]) click(m.cover)
    assert(not next(owner.routes))
    log("PASS inventory: routing menu, partial gains, burst loot, hidden bags, full, excluded, combat, bank, merchant, cursor, swap and coexistence")
end

do
    local owner=I.owner
    local ids={0,1,3}
    math.randomseed(317)
    for case=1,100 do
        owner.routes={}
        for g=1,6 do owner.routes[g]=ids[math.random(1,4)] end
        for _,bag in ipairs(ids) do
            for slot=1,sizes[bag] do
                local id=math.random(1,case<=25 and 5 or 7)
                data[bag][slot]=nil
                if id<=5 then data[bag][slot]={id,id==3 and 1 or math.random(1,20)} end
            end
        end
        local before=I:Scan(ids)
        I:StartSort(false) run()
        local after=I:Scan(ids)
        local used,assigned={},{}
        for id=1,5 do assert(before.counts[tostring(id)]==after.counts[tostring(id)]) end
        for _,s in ipairs(after) do
            local target=owner.routes[s.group]
            if target then
                used[target]=(used[target] or 0)+1
                if s.bag==target then assigned[target]=(assigned[target] or 0)+1 end
            end
        end
        for id,n in pairs(used) do
            assert(assigned[id]==math.min(sizes[id],n),"underfilled target "..id.." in case "..case)
        end
        local prior=moves
        I:StartSort(false) run()
        assert(moves==prior and not cursor,"unstable routing in case "..case)
    end
    owner.routes={}
    log("PASS inventory: 100 seeded type assignments, shared targets, overflow, conservation and stable second sort")
end

-- The banker's OpenAllBags opens 0..10. Frame number does not equal bag ID.
do
    local oldMoves=moves
    function IsBagOpen(id)
        for i,frame in ipairs(nativeFrames) do
            if frame:IsShown() and frame:GetID()==id then return i end
        end
    end
    I.nativeClose=function(id) nativeFrames[IsBagOpen(id)]:Hide() end
    local function show(i,id)
        nativeFrames[i]:SetID(id)
        nativeFrames[i]:Show()
    end
    BankFrame:Show()
    I:Event("BANKFRAME_OPENED") I:Update(0)
    assert(I.bankState)
    I:NativeBank()
    click(w.avatar) click(m.rows[3])
    for i=1,11 do show(i,11-i) end
    show(12,-2)
    I:Update(0)
    local badge=I.returnButton
    assert(not I:Combined() and badge:IsShown() and badge:GetParent()==nativeFrames[11])
    nativeFrames[11]:Hide() I:Update(0)
    assert(not badge:IsShown() and I.returnButton:GetParent()==nativeFrames[10])
    show(11,0) I:Update(0)
    assert(I.returnButton==badge)
    click(badge) I:Update(0)
    assert(I:Shown() and I:Combined() and I.bankState and not I.managing and not badge:IsShown())
    for id=0,10 do assert(not IsBagOpen(id),"left stock bag "..id.." open") end
    assert(IsBagOpen(-2)==12)
    I:Command("separate") I:Update(0)
    assert(not badge:IsShown(),"keyring cannot host the return button")
    DFUI:SetTempDB("Bags","mergeBank",false)
    show(2,0) show(4,7) I:Update(0)
    I:Command("grouped") I:Update(0)
    assert(I:Shown() and not I.bankState and IsBagOpen(7) and not IsBagOpen(0))
    DFUI:SetTempDB("Bags","mergeBank",true) I:Update(0)
    assert(I.bankState and not IsBagOpen(7))
    I:Event("BANKFRAME_CLOSED") BankFrame:Hide()
    I:Command("separate") show(4,3) I:Update(0)
    assert(I.returnButton:IsShown())
    click(I.returnButton) I:Update(0)
    assert(I:Shown() and not IsBagOpen(3) and moves==oldMoves)
    log("PASS inventory: separate return button, reused frames, 0..10 closure, keyring, bank opt-out and no moves")
end

do
    local oldMoves=moves
    sizes={[0]=16,[1]=18,[2]=18,[3]=16,[4]=16,[-1]=24,[5]=5}
    populate(I.bags,71)
    data[1][1]={4,8} data[1][3]={4,9} data[2][1]={4,7}
    I:Event("BAG_UPDATE") I:Refresh()
    local strip=w.bagSlots
    assert(not w.stripPanel:IsShown() and w.stripPanel:GetParent()==m and strip[4]:GetParent()==w.stripPanel)
    click(w.avatar)
    assert(w.numBags==5 and string.find(w.bagCount.text,"5/5") and strip[4].space.text=="13/16")
    assert(w.height==478 and first.x==8 and first.y==-75 and w.stripPanel:IsShown())
    assert(strip[4].x+strip[4].width<=w.stripPanel.width and strip[4].height-strip[4].y<=w.stripPanel.height)
    click(m.rows[5]) assert(not w.stripPanel:IsShown() and m.rows[1].y==-28)
    click(m.rows[1]) assert(w.stripPanel:IsShown() and m.rows[1].y==-100)
    assert(strip[1].summary.materials[1].count==17 and strip[2].summary.materials[1].count==7)
    local value
    function GameTooltip:AddDoubleLine(name,count)
        if name=="Item4" then value=count end
    end
    local base=scans
    do
        local oldSound,sounds=PlaySound,0
        function PlaySound(key) assert(key=="BAGMENUBUTTONPRESS") sounds=sounds+1 end
        local function left(btn)
            this,arg1=btn,"LeftButton"
            btn:GetScript("OnClick")()
        end
        local press=strip[0].testPressed
        assert(strip[0].testClick=="LeftButtonUp" and press.opacity==.45 and press.allPoints.width==32)
        assert(not w.unpin:IsShown() and not strip[0].check:IsShown())
        strip[0]:GetScript("OnEnter")() assert(sounds==0)
        left(strip[0])
        assert(w.selectedBag==0 and strip[0].check:IsShown() and w.unpin:IsShown())
        assert(w.unpin.caption.text==DFUI.L("已固定主背包"))
        strip[0]:GetScript("OnLeave")()
        strip[1]:GetScript("OnEnter")() left(strip[1])
        assert(not strip[0].check:IsShown() and strip[1].check:IsShown() and w.unpin.caption.text==string.format(DFUI.L("已固定 %d 号包"),1))
        -- Don't leave the button to clear its preview. The second click must do that.
        left(strip[1])
        assert(not w.selectedBag and not w.highlightBag and not strip[1].check:IsShown() and not w.unpin:IsShown())
        assert(first.alpha==1 and not w.buttons.Bag2Item1.zone:IsShown() and sounds==3)
        strip[1]:GetScript("OnLeave")()
        click(m.cover) e:SetText("missing") I:Update(0) click(w.avatar)
        assert(strip[1].alpha==.48)
        left(strip[1]) assert(strip[1].alpha==1 and strip[1].check:IsShown())
        click(m.cover) assert(w.unpin:IsShown() and w.selectedBag==1)
        left(w.unpin)
        assert(not w.unpin:IsShown() and not w.selectedBag and e:GetText()=="missing")
        assert(first.alpha==.2 and strip[1].alpha==.48 and sounds==5)
        PlaySound=oldSound
        e:SetText("") I:Update(0) click(w.avatar)
        assert(scans==base and moves==oldMoves)
        log("PASS inventory: pressed overlay, pin feedback, immediate unpin and search-preserving footer")
    end
    strip[1]:GetScript("OnEnter")()
    assert(value==17 and w.buttons.Bag2Item1.zone:IsShown() and first.alpha==.32)
    click(strip[1]) strip[1]:GetScript("OnLeave")()
    assert(w.selectedBag==1 and strip[1].active:IsShown() and first.alpha==.32)
    strip[2]:GetScript("OnEnter")()
    assert(strip[2].hover.alpha==.4 and not strip[2].active:IsShown() and strip[1].active:IsShown())
    assert(w.highlightBag==2 and w.selectedBag==1)
    strip[2]:GetScript("OnLeave")()
    assert(not w.highlightBag and w.selectedBag==1 and strip[1].active:IsShown())
    e:SetText("材料") I:Update(0)
    assert(w.bagLegend.text==DFUI.L("匹配 / 容量") and strip[1].space.text=="2/18" and strip[2].space.text=="1/18")
    assert(w.buttons.Bag2Item1.alpha==1 and w.buttons.Bag2Item2.alpha==.2)
    click(m.cover)
    local bar=CreateFrame()
    I:HookBagBar(bar,2)
    value=nil
    bar:GetScript("OnEnter")()
    assert(value==7 and w.buttons.Bag3Item1.alpha==1 and w.buttons.Bag2Item1.alpha==.32)
    bar:GetScript("OnLeave")()
    assert(w.buttons.Bag2Item1.alpha==1 and w.buttons.Bag3Item1.alpha==.32)
    click(w.avatar) click(strip[1]) click(m.cover) e:GetScript("OnEscapePressed")() I:Update(0)
    assert(not w.selectedBag and first.alpha==1 and scans==base)
    for _,view in ipairs({w,v,I.archive}) do
        local box=view.filter
        assert(box.capLeft.width==8 and box.capLeft.x==-5 and box.capRight.width==8)
        assert(box.center.width+11==box.width and box.center.height==20 and box.glass.width==10)
        assert(box.clear.width==17 and box.clear.x==-3)
    end
    I:Command("grouped") I:Refresh()
    assert(w.headers[1].y==-75 and w.bagSlots[1].summary.materials[1].count==17)
    I:Command("combined") sizes[4]=12 I:Event("BAG_UPDATE") I:Refresh()
    assert(first.y==-75 and first.x==8 and visible(w)==80)
    click(w.avatar) click(strip[4]) sizes[4]=0 I:Event("BAG_UPDATE") I:Refresh()
    assert(not w.selectedBag and strip[4]:IsShown() and strip[4].space.text==DFUI.L("空位") and w.numBags==4)
    assert(not w.unpin:IsShown() and not strip[4].check:IsShown())
    local put,taken
    local oldPickup,oldPut,oldShift=PickupBagFromSlot,PutItemInBag,IsShiftKeyDown
    function PutItemInBag(id) put=id cursor=nil end
    function PickupBagFromSlot(id) taken=id cursor={11,1} end
    cursor={11,1} strip[4]:GetScript("OnReceiveDrag")()
    assert(put==24 and not m.cover:IsShown() and not cursor)
    I.dragging=first cursor={11,1} w.avatar:GetScript("OnEnter")()
    assert(m.cover:IsShown() and w.stripPanel:IsShown())
    strip[1]:GetScript("OnReceiveDrag")()
    assert(put==21 and not I.dragging and not m.cover:IsShown())
    click(w.avatar)
    IsShiftKeyDown=function() return true end
    this,arg1=strip[1],"LeftButton"
    strip[1]:GetScript("OnClick")()
    assert(not taken and not cursor and not m.cover:IsShown() and not I:Shown())
    I:Open() I:Refresh()
    IsShiftKeyDown=oldShift cursor=nil
    click(w.avatar)
    strip[2]:GetScript("OnDragStart")()
    assert(taken==22 and cursor and not m.cover:IsShown())
    cursor=nil PutItemInBag,PickupBagFromSlot=oldPut,oldPickup
    click(w.avatar)
    click(strip[0]) assert(w.selectedBag==0)
    click(m.cover)
    bar:GetScript("OnEnter")() assert(w.hudBag==bar)
    I:Close() assert(not w.selectedBag and not w.hudBag and not w.highlightBag and moves==oldMoves)
    assert(not w.unpin:IsShown() and not strip[0].check:IsShown())
    log("PASS inventory: search art, bag count, free slots, per-bag materials, hover, pin, query, grouping and resize")
end
do
    local previous,oldMoves=I.hud,moves
    local hud,original,drag={},0,0
    I.hud=nil
    for id=0,4 do
        local btn=CreateFrame("CheckButton")
        hud[id]=btn
        btn:SetHeight(id==0 and 37 or 30)
        btn:SetScale(id==0 and 1.5 or 1)
        btn:SetScript("OnClick",function() original=original+1 end)
        btn:SetScript("OnReceiveDrag",function() drag=drag+1 end)
        btn:SetScript("OnDragStart",function() drag=drag+1 end)
        I:HookBagBar(btn,id)
    end
    local main=hud[0]
    main.FreeSlotsText=CreateFrame()
    main.FreeSlotsText:SetAlpha(1)
    local overlay=main.dfBagInfo
    local function info(id) return hud[id].dfBagInfo end
    local function left(btn)
        this,arg1=btn,"LeftButton"
        btn:GetScript("OnClick")()
    end
    -- Re-applying hover preferences must not stack click handlers.
    local handler=main:GetScript("OnClick")
    main:SetScript("OnEnter",nil) main:SetScript("OnLeave",nil)
    I:HookBagBar(main,0) assert(main:GetScript("OnClick")==handler)
    click(main) assert(original==1 and not overlay:IsShown())
    I:Open() I:Refresh()
    local base=scans
    assert(I:HudExpanded() and w.hudExpanded and main.FreeSlotsText.alpha==1)
    assert(overlay:IsShown() and overlay.scale==1/1.5 and overlay.height==55.5)
    assert(info(1).height==overlay.height and info(1):GetScale()==1 and info(4).space.text=="+")
    assert(overlay.space.text=="0/16" and info(1).space.text=="0/18")
    click(w.avatar)
    assert(not w.stripPanel:IsShown() and m.rows[1].y==-28 and m.rows[10].title=="显示包栏")
    click(m.cover)
    I.dragging=first cursor={11,1} w.avatar:GetScript("OnEnter")()
    assert(not m.cover:IsShown())
    hud[1]:GetScript("OnReceiveDrag")() click(hud[1])
    cursor=nil I.dragging=nil hud[1]:GetScript("OnDragStart")()
    left(main) left(hud[1])
    IsShiftKeyDown=function() return true end
    click(hud[2]) IsShiftKeyDown=noop
    assert(original==5 and drag==2 and not w.selectedBag)
    click(hud[4]) assert(not w.selectedBag and not info(4).check:IsShown())
    click(main) assert(w.selectedBag==0 and overlay.check:IsShown())
    hud[1]:GetScript("OnEnter")() click(hud[1])
    assert(w.selectedBag==1 and not overlay.check:IsShown() and info(1).check:IsShown() and first.alpha==.32)
    click(hud[1])
    assert(not w.selectedBag and not info(1).check:IsShown() and first.alpha==1)
    hud[1]:GetScript("OnLeave")()
    e:SetText("材料") I:Update(0)
    assert(info(1).space.text=="2/18" and info(2).space.text=="1/18")
    click(hud[2]) assert(w.selectedBag==2)
    I:ToggleBagBar() I:Update(0)
    assert(not w.hudExpanded and not overlay:IsShown() and main.FreeSlotsText.alpha==1)
    click(w.avatar)
    assert(w.stripPanel:IsShown() and m.rows[1].y==-100 and w.bagSlots[2].check:IsShown())
    click(m.rows[10]) I:Update(0) click(m.close)
    assert(w.hudExpanded and info(2).check:IsShown() and not w.stripPanel:IsShown())
    click(w.unpin) assert(not info(2).check:IsShown() and e:GetText()=="材料")
    e:SetText("") I:Update(0)
    assert(info(1).space.text=="0/18" and scans==base and moves==oldMoves)
    DFUI:SetTempDB("Bags","showBags",false) I:Refresh() click(w.avatar)
    assert(w.stripPanel:IsShown() and not overlay:IsShown())
    DFUI:SetTempDB("Bags","showBags",true)
    main:SetScale(.5) I:Refresh()
    assert(not w.stripPanel:IsShown() and m.rows[1].y==-28)
    click(m.cover)
    assert(overlay.height==30 and overlay.scale==2 and overlay:IsShown())
    I:Close()
    assert(not overlay:IsShown() and not info(2):IsShown() and main.FreeSlotsText.alpha==1)
    click(hud[2]) assert(original==6)
    I.hud=previous
    log("PASS inventory: one active bag bar, HUD counts, search, pin, collapse, scale and stock click/drag")
end
do
    local function stock() I:Event("BAG_UPDATE") I:Refresh() end
    local function finish()
        for i=1,45 do I:Update(.2) end
        assert(not I.incoming and not cursor and not I.job)
    end
    local function reset()
        for id=0,4 do data[id]={} end
        data[3][1]={4,8}
        I.previous=nil I.previousSlots=nil I.fresh={}
        I.owner.autoRoute=true I.owner.routes={[4]=1,[5]=3}
        stock() finish()
    end
    sizes={[0]=16,[1]=4,[2]=2,[3]=3,[4]=2,[-1]=24,[5]=5}
    fill()
    I.owner.excluded={} I.owner.protected={}
    I:Open() reset()
    data[0][1]=data[3][1] data[3][1]=nil data[3][2]={4,2}
    stock()
    assert(I.incoming["3:2"] and not I.incoming["0:1"] and not first.newGlow:IsShown())
    finish()
    assert(data[0][1][2]==8 and not data[3][2] and data[1][1][2]==2)
    reset()
    data[0][1]=data[3][1] data[3][1]=nil data[3][2]={4,8}
    stock() finish()
    assert(not data[1][1] and data[0][1][2]==8 and data[3][2][2]==8,"ambiguous identical stacks moved")
    reset()
    local info=GetItemInfo
    function GetItemInfo(item) if I:ItemId(item)~="4" then return info(item) end end
    local prior=I.owner.bags
    data[0][7]={4,3}
    stock()
    assert(I.pendingData and I.owner.bags==prior and I.packList[7].unresolved)
    local pending=I.packList
    I:Update(.6) assert(not I.job and data[0][7][2]==3)
    assert(I.packList==pending and I.owner.bags==prior,"unresolved metadata forced a full inventory redraw")
    GetItemInfo=info
    I:Update(.3)
    assert(I:Matches(I.packList[7],"材料") and w.summaries[0].byID["4"].count==3)
    finish()
    assert(not data[0][7] and data[1][1][2]==3 and data[3][1][2]==8 and not I.pendingData)
    assert(w.summaries[1].byID["4"].count==3 and I:Scan(I.bags).counts["4"]==11)
    local n=moves stock() finish() assert(moves==n)
    reset()
    for _,before in ipairs({true,false}) do
        BankFrame:Show() I:Event("BANKFRAME_OPENED") I:Refresh()
        data[0][1]={4,3} I:Event("BAG_UPDATE")
        if before then I:Refresh() end
        I:Event("BANKFRAME_CLOSED") BankFrame:Hide() finish()
        assert(data[0][1][2]==3 and not data[1][1])
        data[0][2]={4,2} stock() finish()
        assert(not data[0][2] and data[1][1][2]==2)
        reset()
    end
    I.owner.autoRoute=nil I.owner.routes={}
    log("PASS inventory: move plus loot, ambiguous stacks, delayed metadata, bank timing and next ordinary gain")
end
do
    fill()
    I:Event("BAG_UPDATE") I:Refresh()
    e:SetText("材料") I:Update(0)
    BankFrame:Show() I:Event("BANKFRAME_OPENED") I:Refresh()
    assert(v.filter:GetText()=="材料")
    local base=scans
    v.filter:SetText("Food") I:Update(0)
    assert(e:GetText()=="Food" and v.hits>0)
    I.archive.filter:SetText("private") I:Update(0)
    assert(e:GetText()=="Food" and scans==base)
    I:Close() assert(v.filter:GetText()=="Food")
    I:Open() I:Refresh() assert(e:GetText()=="Food")
    v.filter:GetScript("OnEscapePressed")() assert(e:GetText()=="")
    e:SetText("Item3") assert(v.filter:GetText()=="Item3")
    I:Event("BANKFRAME_CLOSED") BankFrame:Hide() I:Refresh()
    assert(e:GetText()=="Item3")
    I:Close() assert(e:GetText()=="" and v.filter:GetText()=="")
    I:Open() I:Refresh()
    log("PASS inventory: live search sync, independent archive, clear and last-window close")
end
do
    local tip=DFUI_Libs.libtipscan
    local old=tip.GetScanner
    local calls=0
    ITEM_STARTS_QUEST="This Item Begins a Quest"
    ITEM_UNSELLABLE="No sell price"
    local scanTip={}
    function scanTip:SetHyperlink(item) self.id=I:ItemId(item) calls=calls+1 end
    function scanTip:NumLines() return 3 end
    function scanTip:FindText(text,exact)
        assert(exact)
        if text==ITEM_STARTS_QUEST and self.id=="1" then return 2 end
        if text==ITEM_UNSELLABLE and self.id=="5" then return 3 end
    end
    function tip:GetScanner(name) assert(name=="InventoryHints") return scanTip end
    local price=I.VendorValue
    function I:VendorValue() return 10 end
    MerchantFrame:Show() I:Event("MERCHANT_SHOW") I:Refresh()
    local q=w.buttons.Bag2Item1
    assert(q.quest:IsShown() and not q.questFrame:IsShown())
    assert(not I:CanSellJunk(link(5),0) and not first.junk:IsShown())
    local before=calls I:Refresh() assert(calls==before)
    function GetNumQuestLogEntries() return 2 end
    function GetQuestLogLeaderBoard() return "Item1: 1/2","item" end
    I:Event("QUEST_LOG_UPDATE") I:Refresh()
    assert(q.questFrame:IsShown() and not q.quest:IsShown())
    tip.GetScanner=old ITEM_STARTS_QUEST=nil ITEM_UNSELLABLE=nil I.hints=nil
    function GetNumQuestLogEntries() return 0 end
    I:Event("QUEST_LOG_UPDATE") I:Refresh()
    assert(first.trim.tint[1]==.72 and first.trim.tint[2]==.72 and first.trim.tint[3]==.72)
    assert(first.trim.alpha==.65 and first.junk:IsShown())
    click(w.avatar) click(m.rows[7]) assert(m.exclude=="sale")
    click(m.rows[2]) click(m.cover) I:Refresh()
    assert(I:BagProtected(0) and not I:BagProtected(1) and not I.owner.excluded[0])
    assert(first.guard.text==DFUI.L("保") and not first.junk:IsShown())
    local prev=clicks click(first) assert(clicks==prev)
    click(w.avatar) click(m.rows[7]) click(m.rows[2]) click(m.cover)
    I.VendorValue=noop I:Refresh()
    assert(not first.junk:IsShown() and first.unknownPrice.text=="?" and not I:BagProtected(0))
    click(first) assert(clicks==prev+1)
    I.VendorValue=price MerchantFrame:Hide() I:Event("MERCHANT_CLOSED") I:Refresh()
    log("PASS inventory: starter icon, active border, gray rim, no-value hint, unknown price and bag protection")
end
do
    sizes[-1]=24
    for b=5,10 do sizes[b]=16 end
    bagids[5],bagids[6],bagids[7],bagids[8],bagids[9],bagids[10]=11,12,13,12,11,12
    function BankButtonIDToInvSlotID(id,bag)
        assert(bag==1 and id>=5 and id<=10)
        return 20+id
    end
    local function open()
        BankFrame:Show() I:Event("BANKFRAME_OPENED") I:Refresh()
        assert(I:BankActive() and table.getn(I.bankList)==120 and visible(v)==120)
    end
    local function close()
        I:Event("BANKFRAME_CLOSED") BankFrame:Hide() I:Refresh()
        assert(not I.job and not cursor)
    end
    local function start()
        click(v.sort) assert(I.job and I.job.bank)
    end
    I.owner.routes={[4]=1}
    local pack=data[0][1]
    data[-1]={{4,16},{5,1}}
    data[5]={{3,1}}
    data[6]={{4,8},{4,6}}
    data[7]={{4,3}}
    data[8]={}
    data[9]={{4,7},{1,1}}
    data[10]={{2,3},{2,2}}
    open()
    local n=moves
    locked=true click(v.sort) assert(not I.job) locked=nil
    cursor={1,1} click(v.sort) assert(not I.job) cursor=nil
    StackSplitFrame:Show() click(v.sort) assert(not I.job) StackSplitFrame:Hide()
    start() assert(table.getn(I.bankList)==120 and visible(v)==120)
    click(v.sort) assert(not I.job)
    start() bagids[5]=12 run() bagids[5]=11
    start() UnitAffectingCombat=function() return true end run() UnitAffectingCombat=noop
    start() I:NativeBank() assert(not I.job) close()
    open() start() close() click(v.sort) assert(not I.job)
    open() start() BankFrame:Hide() I:Update(.2) close()
    open() start() I:Step(3.1) assert(not I.job and n==moves)
    local before=I:Scan(I.bank)
    start() run() I:Refresh()
    assert(table.getn(I.bankList)==120 and visible(v)==120 and moves>n and data[0][1]==pack and not cursor)
    assert(data[-1][1][1]==1 and data[-1][2][1]==3)
    assert(data[-1][3][2]==20 and data[-1][4][2]==3 and not data[9][1])
    assert(data[6][1][2]==14 and data[7][1][2]==3 and data[10][1][2]==5)
    assert(I.owner.bank.slots[1].id=="1")
    local after=I:Scan(I.bank)
    for id,count in pairs(before.counts) do assert(after.counts[id]==count) end
    n=moves start() run() assert(n==moves)
    close()
    log("PASS inventory: whole bank sort, separate special bags, stop, timeout, combat, lock, swap and close")
    math.randomseed(311)
    open()
    for trial=1,15 do
        for _,b in ipairs(I.bank) do
            for s=1,sizes[b] do
                local id=math.random(1,7)
                data[b][s]=nil
                if id<=5 then data[b][s]={id,id==3 and 1 or math.random(1,20)} end
            end
        end
        local before=I:Scan(I.bank)
        start() run()
        local after=I:Scan(I.bank)
        assert(data[0][1]==pack and not cursor)
        for id=1,5 do assert(before.counts[tostring(id)]==after.counts[tostring(id)]) end
        local last={}
        for _,s in ipairs(after) do
            local pool=I:BagFamily(s.bag)
            if last[pool] then assert(not I.Less(s,last[pool])) end
            last[pool]=s
        end
        n=moves start() run() assert(n==moves)
    end
    close()
    log("PASS inventory: 15 seeded 120-slot bank inventories, ordering, quantity conservation and stable second pass")

    -- Same inventory, planner and 60 Hz simulated clock. The baseline only
    -- changes the scheduler, injecting the former 180ms wait before each step.
    sizes[10]=14
    local function timed(mode,carried,latency)
        latency=latency or .075
        local ids=carried and I.bags or I.bank
        local function begin()
            if carried then click(w.sort) assert(I.job and not I.job.bank) else start() end
        end
        math.randomseed(20261213)
        for _,b in ipairs(ids) do
            data[b]={}
            for s=1,sizes[b] do
                local id=math.random(1,5)
                data[b][s]={id,id==3 and 1 or math.random(1,20)}
            end
        end
        if carried then
            I:Open() I:Event("BAG_UPDATE") I:Refresh() assert(visible(w)==84)
        else
            BankFrame:Show() I:Event("BANKFRAME_OPENED") I:Refresh()
            assert(table.getn(I.bankList)==118 and visible(v)==118)
        end
        local before=I:Scan(ids)
        local base=moves
        begin()
        local elapsed,delay,release=0,0,0
        local dt=1/60
        local read=GetContainerItemInfo
        local locks,peak={},0
        if mode=="slot" then
            function GetContainerItemInfo(b,s)
                local icon,qty,lock,q=read(b,s)
                return icon,qty,locks[b..":"..s] or lock,q
            end
        end
        while I.job do
            elapsed=elapsed+dt
            delay=delay+dt
            local prior=moves
            for key,untilTime in pairs(locks) do
                if elapsed>=untilTime then
                    locks[key]=nil
                    I:Event("ITEM_LOCK_CHANGED")
                end
            end
            if locked and elapsed>=release then
                locked=nil
                if mode~="poll" then I:Event("ITEM_LOCK_CHANGED") end
            end
            if mode=="fixed" then
                if delay>=.18 then I:Step(delay) delay=0 end
            else I:Update(dt) end
            if moves>prior then
                assert(moves==prior+1 and not locked and elapsed>=release)
                if mode=="slot" then
                    local pending=I.job.pending
                    local op=pending[table.getn(pending)]
                    peak=math.max(peak,table.getn(pending))
                    for _,idx in ipairs({op.from,op.to}) do
                        local s=I.job.list[idx]
                        local key=s.bag..":"..s.slot
                        assert(not locks[key],"reused a locked cell")
                        locks[key]=elapsed+latency
                    end
                else locked=true release=elapsed+latency end
                if mode~="poll" then I:Event(carried and "BAG_UPDATE" or "PLAYERBANKSLOTS_CHANGED") end
            end
            assert(elapsed<60 and not cursor)
        end
        GetContainerItemInfo=read
        if mode=="slot" then assert(peak==(latency==.075 and 5 or 6) and not next(locks)) end
        local after=I:Scan(ids)
        for id,count in pairs(before.counts) do assert(after.counts[id]==count) end
        assert(moves>base and not locked)
        local done=moves begin() run() assert(moves==done)
        if carried then I:Close() else close() end
        return elapsed,moves-base
    end
    local fixed,n1=timed("fixed")
    local wake,n2=timed("wake")
    local poll,n3=timed("poll")
    local slot,n4=timed("slot")
    local slowBank,n5=timed("slot",false,.15)
    assert(n5==n4 and n4<146 and slot<3.93 and slowBank<7.50)
    assert(n1==n2 and n2==n3 and wake<fixed and poll<fixed)
    assert(n4==n2 and slot<wake*.6)
    log(string.format("PASS inventory: 118 slots, disjoint 75ms locks, 60fps, %.2fs vs serial %.2fs",slot,wake))
    log(string.format("PASS inventory: 118 slots, %d moves, simulated 75ms lock at 60fps, fixed %.2fs, event %.2fs, polling %.2fs",n1,fixed,wake,poll))
    sizes[0],sizes[1],sizes[2],sizes[3],sizes[4]=16,16,16,16,20
    I.owner.excluded={} I.owner.routes={}
    local serial,ns=timed("wake",true)
    local parallel,np=timed("slot",true)
    local slowPack,n6=timed("slot",true,.15)
    assert(n6==np and np<100 and parallel<2.73 and slowPack<5.13)
    log(string.format("PASS inventory: disjoint 150ms locks, 60fps, pack %.2fs, bank %.2fs",slowPack,slowBank))
    assert(ns==np and parallel<serial*.6)
    log(string.format("PASS inventory: 84 slots, %d moves, disjoint 75ms locks, 60fps, %.2fs vs serial %.2fs",np,parallel,serial))
    local read=GetContainerItemInfo
    for _,case in ipairs({"external","swap","timeout","stop","close"}) do
        for _,id in ipairs(I.bags) do data[id]={} end
        for s=1,16 do data[0][s]={2,10} end
        I:Open() I:Event("BAG_UPDATE") I:Refresh()
        local prior=moves
        click(w.sort)
        function GetContainerItemInfo(b,s)
            local icon,qty,lock,q=read(b,s)
            if b==0 and I.job and I.job.reserved[s] then lock=true end
            return icon,qty,lock,q
        end
        I:Step(.02) I:Step(.02)
        assert(I.job and table.getn(I.job.pending)==2 and moves==prior+2)
        if case=="external" then data[1][1]={3,1}
        elseif case=="swap" then bagids[1]=12
        elseif case=="timeout" then I:Step(3.1)
        elseif case=="stop" then click(w.sort)
        else I:Close() end
        I:Step(.02)
        assert(not I.job and moves==prior+2 and not cursor,case)
        GetContainerItemInfo=read bagids[1]=11
    end
    log("PASS inventory: two in-flight pairs, external change, bag swap, timeout, stop and close")
    -- A full and partial stack in the wrong slots need one split, not a
    -- pickup of the entire full stack. A hole can avoid a split altogether.
    for _,id in ipairs(I.bags) do data[id]={} end
    I:Open()
    data[0]={{2,4},{2,20}}
    local prior=moves
    click(w.sort) run()
    assert(moves==prior+1 and data[0][1][2]==20 and data[0][2][2]==4)
    data[0]={[2]={2,4},[3]={2,20}}
    click(w.sort) run()
    assert(moves==prior+2 and data[0][1][2]==20 and data[0][2][2]==4 and not data[0][3])
    I:Close()
    log("PASS inventory: partial/full reversal and direct placement into hole, one move each")
end
