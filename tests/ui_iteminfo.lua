-- Exercise actual login hooks with Bagshui and no other addon APIs or saved files.
local log=print
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
local frames=assert(loadstring(string.sub(src,1,string.find(src,"local N=DFUI.Tweaks",1,true)-1).."\nreturn frames"))()
DFUI:InitTempDB()
local T,I=DFUI.ItemInfo,DFUI.Inventory
local prefs=DFUI.tempDB.Items
prefs.enabled=true
prefs.vendorPrice=false
-- Simulate the client before the shared vendor catalog is first requested.
local turtle=arg[2]~="vanilla"
if turtle then TargetHPText,TargetHPPercText={},{} end
DFUI.tempDB.Ui.turtleAdjustments=arg[3]=="on"
DFUI.tempDB.Bags.rememberStock=true
Bagshui={}
function date() return "now" end
local bank,busy,uncached
local bags=8
NUM_BANKGENERIC_SLOTS=1
function GetContainerNumSlots(i)
    if i==0 or (i==-1 and bank) then return 1 end
    return 0
end
function GetContainerItemLink() return "|cffabcdef|Hitem:765:0:0:0|h[Herb]|h|r" end
function GetContainerItemInfo(i) return "herb",i==0 and bags or bank,busy end
function GetItemInfo(k)
    if uncached then return end
    if string.find(k,"item:765:",1,true) then return "Herb",k,1,5,"Trade Goods","Herb",20,"" end
    return "Gear",k,4,55,"Armor","Plate",1,"INVTYPE_HEAD"
end
function GetInventoryItemLink() return "|cffabcdef|Hitem:16963:1900:-11:4|h[Gear]|h|r" end
function GetInventoryItemCount() return 1 end
CursorHasItem=noop
local lines={}
GameTooltip=CreateFrame(nil,"GameTooltip")
function GameTooltip:NumLines() return self.n end
function GameTooltip:AddDoubleLine(k,v,r,g,b,vr,vg,vb)
    self.n=self.n+1
    local name="GameTooltipTextLeft"..self.n
    local row=_G[name] or CreateFrame(nil,name)
    row.value=k
    function row:GetText() return self.value end
    function row:SetText(text) self.value=text end
    lines[k]=v
    if r then assert(r==.72 and g==r and b==r and vr==1 and vg==1 and vb==1,k) end
end
function GameTooltip:SetInventoryItem() self.n=1 return 1,nil,3 end
function GameTooltip:SetBagItem() self.n=1 end
function GameTooltip:AddLine(text)
    self.n=self.n+1
    local key="GameTooltipTextLeft"..self.n
    local row=_G[key] or CreateFrame(nil,key)
    function row:GetText() return text end
end
function GameTooltip:SetQuestLogItem() self.n=1 end
function GameTooltip:SetQuestItem() self.n=1 end
function GameTooltip:SetAuctionSellItem() self.n=1 end
function GameTooltip:SetSendMailItem() self.n=1 end
function GameTooltip:SetInboxItem() self.n=1 end
function GameTooltip:ClearLines() self.n=0 end
function GetQuestLogRewardInfo(i) assert(i==1) return "Gear","icon",1,4,true end
function GetQuestLogItemLink(kind,i)
    assert(kind=="reward" and i==1)
    return "|cffabcdef|Hitem:16963:0:0:0|h[Gear]|h|r"
end
local function dispatch(f,ev)
    event=ev
    f:GetScript("OnEvent")()
end
for _,f in ipairs(frames) do
    if f.PLAYER_LOGIN and (f.source=="modules/bags/itemtips.lua" or f.source=="modules/bags/prices.lua"
        or f.source=="modules/panels/iteminfo.lua") then dispatch(f,"PLAYER_LOGIN") end
end
local watcher=assert(T.stockWatcher)
local function tick(e)
    if e then dispatch(watcher,e) end
    arg1=.31
    watcher:GetScript("OnUpdate")()
end
tick("PLAYER_ENTERING_WORLD")
bank=21
tick("BANKFRAME_OPENED")
local owner=DFUI_InventoryDB[I:CharacterKey()]
assert(owner.bank.slots[1].count==21 and owner.bags.slots[1].count==8 and not I.ready and not I.job)
bank=nil
tick("BANKFRAME_CLOSED")
bags,busy=5,true
tick("BAG_UPDATE")
busy,uncached=nil,true
tick()
assert(owner.bags.slots[1].count==8)
uncached=false
tick()
assert(owner.bank.slots[1].count==21 and owner.bags.slots[1].count==5)
-- An unreadable alt or partial historical slot must not break live tooltips.
DFUI_InventoryDB.Invalid=1
DFUI_InventoryDB.Partial={bank={slots={false,{id="765",count="?"}}},bags="bad"}
GameTooltip:SetBagItem(0,1)
assert(lines[DFUI.L("库存合计")]=="26" and lines[DFUI.L("物品 ID")]=="765" and not lines[DFUI.L("商人收购价")])
local saved=DFUI_InventoryDB
DFUI_InventoryDB="unreadable"
tick("BAG_UPDATE")
GameTooltip:SetBagItem(0,1)
assert(DFUI_InventoryDB=="unreadable")
DFUI_InventoryDB=saved
local a,b,c=GameTooltip:SetInventoryItem("target",1)
assert(a==1 and b==nil and c==3)
local level=string.format(DFUI.L("物品等级 %d"),76)
assert(GameTooltipTextLeft2:GetText()==level and lines[DFUI.L("附魔")]=="十字军")
do
    -- A native two-column line follows the name. Neither it nor the later stats may be lost.
    GameTooltip.n=1
    GameTooltip:AddDoubleLine("Head","Plate")
    local right=CreateFrame(nil,"GameTooltipTextRight2")
    right.value="Plate"
    function right:IsShown() return true end
    function right:GetText() return self.value end
    function right:SetText(s) self.value=s end
    GameTooltip:AddLine("+5 Strength")
    for i=1,2 do T:Append(GameTooltip,GetInventoryItemLink(),"SetInventoryItem") end
    assert(GameTooltipTextLeft2:GetText()=="|cffffd100"..level.."|r\nHead" and right.value=="\nPlate")
    assert(GameTooltipTextLeft3:GetText()=="+5 Strength" and GameTooltip:NumLines()==5)
    GameTooltipTextRight2=nil
end
local questID=DFUI.L("物品 ID").."  |cffffffff16963|r"
GameTooltip:SetQuestLogItem("reward",1)
assert(GameTooltipTextLeft2:GetText()==level)
assert(GameTooltipTextLeft3:GetText()==questID)
T:Append(GameTooltip,GetQuestLogItemLink("reward",1),"SetQuestLogItem")
assert(GameTooltip:NumLines()==3)
uncached=true
GameTooltip:SetQuestLogItem("reward",1)
assert(GameTooltip:NumLines()==2 and GameTooltipTextLeft2:GetText()==questID)
uncached=false
T.externalTips=true
GameTooltip:SetQuestLogItem("reward",1)
assert(GameTooltip:NumLines()==1)
T.externalTips=nil
prefs.itemDetails=false
GameTooltip:SetQuestLogItem("reward",1)
assert(GameTooltip:NumLines()==1)
lines={}
GameTooltip:SetInventoryItem("target",1)
assert(not lines[DFUI.L("物品 ID")] and not lines[DFUI.L("附魔")] and GameTooltip:NumLines()==1)
local who
function UnitIsPlayer() return true end
function UnitExists() return true end
function InspectUnit(u) who=u end
SlashCmdList["DFUIITEMINSPECT"]("target")
assert(who=="target")
log("PASS item info: real tooltip hooks with prices off, inspect alias, external bags, bank close, locks and metadata retry")

-- Both rewards are Turtle-only. The same catalog serves the merchant and tooltips.
local choices={58017,58021}
function GetQuestLogChoiceInfo(i) return "Gear","icon",1,2,true end
function GetQuestLogItemLink(kind,i)
    assert(kind=="choice")
    return "item:"..choices[i]..":0:0:0"
end
GetQuestItemLink=GetQuestLogItemLink
function GetQuestItemInfo(kind,i) return GetQuestLogChoiceInfo(i) end
local price=DFUI.L("商人收购价")
assert(I:VendorValue(3045)==1573)
prefs.vendorPrice=true
DFUI:TriggerCallback("Items_vendorPrice_changed",true)
prefs.itemDetails=true
for i,copper in ipairs({10297,2782}) do
    local expected=turtle and I:VendorMoney(copper) or nil
    for _,method in ipairs({"SetQuestLogItem","SetQuestItem"}) do
        lines={}
        GameTooltip[method](GameTooltip,"choice",i)
        assert(lines[price]==expected,method.." "..choices[i])
    end
end
lines={}
function GetContainerItemLink() return "item:3045:0:0:0" end
GameTooltip:SetBagItem(0,1)
assert(lines[price]==I:VendorMoney(1573))
log("PASS vendor prices: quest choices, bag and merchant",turtle,DFUI.tempDB.Ui.turtleAdjustments)

-- 拍卖出售格只提供物品名。悬停不能反复遍历售价库，背包里能确定的物品直接用它的链接。
do
    local now,calls,names,bag,placed=1000,0,{[765]="Herb",[3045]="Gear",[2589]="Cloth"},{},nil
    function GetTime() return now end
    function GetItemInfo(k)
        calls=calls+1
        local _,_,id=string.find(tostring(k),"(%d+)")
        local name=names[tonumber(id)]
        if name then return name,k,1,5,"Trade Goods","Herb",20,"" end
    end
    function GetContainerNumSlots(i) return i==0 and 16 or 0 end
    function GetContainerItemLink(b,i) return b==0 and bag[i] or nil end
    function GetAuctionSellItemInfo() return placed,"icon",1 end
    function GetSendMailItem() return placed,"icon",1 end
    function GetInboxItem() return placed,"icon",1 end
    local function link(id,name,suffix) return "|cffffffff|Hitem:"..id..":0:"..(suffix or 0)..":0|h["..name.."]|h|r" end
    local function hover(method,name)
        placed,calls,lines=name,0,{}
        GameTooltip.n=1
        GameTooltip[method](GameTooltip,1)
        return lines[price],calls
    end
    local herb,gear,cloth=I:VendorMoney(I:VendorValue(765)),I:VendorMoney(I:VendorValue(3045)),I:VendorMoney(I:VendorValue(2589))
    bag[1],bag[2]=link(765,"Herb"),link(765,"Herb")
    for _,method in ipairs({"SetAuctionSellItem","SetSendMailItem"}) do
        local value,n=hover(method,"Herb")
        assert(value==herb and n<20,method.." scanned the catalog for a carried item: "..n)
    end
    -- 背包里没有时仍查名称索引，售价不变。冷却期间重复悬停不触发遍历。
    local value,n=hover("SetAuctionSellItem","Gear")
    assert(value==gear and n>1000)
    value,n=hover("SetInboxItem","Gear")
    assert(value==gear and n<20)
    names[2589]=nil
    now=now+61
    for i=1,5 do
        now=now+10
        value,n=hover("SetAuctionSellItem","Soulbound")
        assert(not value and (i==1 or n<20),"unsold item rescanned the catalog: "..n)
    end
    now=now+65
    value,n=hover("SetInboxItem","Cloth")
    assert(not value and n>1000)
    names[2589]="Cloth"
    now=now+65
    value,n=hover("SetInboxItem","Cloth")
    assert(value==cloth and n>1000,"same inbox name stayed negatively cached")
    names[2589]=nil
    -- 索引刚重建过时不再遍历，满 60 秒后新的名字可以触发一次，新缓存的物品随之可查。
    now=now+61
    hover("SetAuctionSellItem","Unknown")
    names[2589]="Cloth"
    now=now+30
    value,n=hover("SetAuctionSellItem","Cloth")
    assert(not value and n<20)
    now=now+31
    value,n=hover("SetAuctionSellItem","Cloth")
    assert(value==cloth and n>1000,"a newly cached item never reached the index")
    -- 重名物品不猜测，也不触发重建。同名但链接不同的背包物品退回名称索引。
    names[2592]="Cloth"
    now=now+61
    hover("SetAuctionSellItem","Another")
    now=now+61
    value,n=hover("SetAuctionSellItem","Cloth")
    assert(not value and n<20,"an ambiguous name must not show a price or rescan")
    bag[3],bag[4]=link(2589,"Cloth"),link(2592,"Cloth")
    value,n=hover("SetAuctionSellItem","Cloth")
    assert(not value and n<20)
    log("PASS name-only prices: carried items, shared scan cooldown, later cache and ambiguous names")
end

-- Simulate preallocated 1.12 right columns and measure digit/space advances separately.
do
    local tip=GameTooltip
    prefs.itemDetails,prefs.stockDetails,prefs.professionDetails=false,false,false
    local id,count=3045,9
    function GetContainerItemLink() if id then return "item:"..id..":0:0:0" end end
    function GetContainerItemInfo() return "icon",count end
    local size=13
    local double=tip.AddDoubleLine
    function tip:AddDoubleLine(k,v,...)
        double(self,k,v,unpack(arg))
        local name="GameTooltipTextRight"..self:NumLines()
        local right=_G[name] or CreateFrame(nil,name)
        function right:GetFont() return "body",size,"" end
        function right:SetText(text) lines[k]=text end
    end
    function DFUI.MeasureWidth(text,font)
        local _,spaces=string.gsub(text," ","")
        return (spaces*.25+(string.len(text)-spaces)*.55)*size
    end
    local created=0
    function tip:CreateTexture()
        created=created+1
        local icon={}
        function icon:SetTexture(path) self.path=path end
        function icon:SetPoint(_,target,_,x) self.target,self.x=target,x end
        function icon:SetWidth(n) self.w=n end
        function icon:SetHeight(n) self.h=n end
        function icon:Show() self.shown=true end
        function icon:Hide() self.shown=false end
        icon.ClearAllPoints=noop
        return icon
    end
    local stack=DFUI.L("整组").." × 9"
    for _,height in ipairs({10,13,16,20}) do
        size=height
        tip:SetBagItem(0,1)
        assert(string.find(lines[price],"^15 +73 +$") and string.find(lines[stack],"^1 +41 +57 +$"))
        local icons=tip.dfPriceIcons
        assert(not icons[1] and created==5)
        for i=2,6 do
            local icon=icons[i]
            local coin=({"gold","silver","copper"})[math.mod(i-1,3)+1]
            assert(icon.shown and icon.path==I.art..coin..".tga" and icon.w==size and icon.h==size)
            assert(icon.target==(i<=3 and GameTooltipTextRight2 or GameTooltipTextRight3))
            if i~=4 and i~=2 then assert(icon.x>icons[i-1].x+size) end
        end
    end
    local icons=tip.dfPriceIcons
    id,count=25,1
    tip:SetBagItem(0,1)
    assert(string.find(lines[price],"^7 +$") and icons[3].shown)
    assert(not icons[2].shown and not icons[4].shown and not icons[5].shown and not icons[6].shown)
    tip:ClearLines()
    assert(not icons[3].shown)
    tip:SetBagItem(0,1)
    tip:GetScript("OnHide")()
    assert(not icons[3].shown)
    tip:SetBagItem(0,1)
    id=nil
    tip:SetBagItem(0,1)
    assert(not icons[3].shown)
    log("PASS native rows, gold/silver/copper, stack carry, font sizes, pooling, hide and reuse")
end
