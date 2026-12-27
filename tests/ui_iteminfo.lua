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
function GameTooltip:AddDoubleLine(k,v)
    self.n=self.n+1
    local name="GameTooltipTextLeft"..self.n
    local row=_G[name] or CreateFrame(nil,name)
    function row:GetText() return k end
    lines[k]=v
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
assert(lines["库存合计"]=="26" and lines["物品 ID"]=="765" and not lines["商人收购价"])
local saved=DFUI_InventoryDB
DFUI_InventoryDB="unreadable"
tick("BAG_UPDATE")
GameTooltip:SetBagItem(0,1)
assert(DFUI_InventoryDB=="unreadable")
DFUI_InventoryDB=saved
local a,b,c=GameTooltip:SetInventoryItem("target",1)
assert(a==1 and b==nil and c==3)
assert(lines["装备等级"]=="76" and lines["附魔"]=="十字军")
GameTooltip:SetQuestLogItem("reward",1)
assert(GameTooltipTextLeft2:GetText()==DFUI.L("装等").."  76")
assert(GameTooltipTextLeft3:GetText()==DFUI.L("物品 ID").."  16963")
T:Append(GameTooltip,GetQuestLogItemLink("reward",1),"SetQuestLogItem")
assert(GameTooltip:NumLines()==3)
uncached=true
GameTooltip:SetQuestLogItem("reward",1)
assert(GameTooltip:NumLines()==2 and GameTooltipTextLeft2:GetText()==DFUI.L("物品 ID").."  16963")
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
assert(not lines["物品 ID"] and not lines["附魔"] and not lines["装备等级"])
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
