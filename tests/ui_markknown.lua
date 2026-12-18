-- Lua 5.0.3. Exercise late auction loading and native merchant recoloring.
local log=print
local file=assert(io.open("tests/native.lua","r"))
local src=file:read("*a")
file:close()
assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
DFUI:InitTempDB()
local scans,updates,usable=0,0,true
local merchant,browse
local scanner=DFUI_Libs.libtipscan:GetScanner("DFUIAssistMarkKnown")
function scanner:SetHyperlink() scans=scans+1 end
function scanner:FindText(key) if key=="known" then return 1 end end
gsub=string.gsub
ITEM_SPELL_KNOWN,ITEM_BIND_QUEST="known","quest"
MerchantFrame={selectedTab=1,page=1}
function MerchantFrame:IsVisible() return true end
MerchantItem1,MerchantItem1ItemButton={},CreateFrame()
function MerchantItem1ItemButton:IsShown() return true end
MERCHANT_ITEMS_PER_PAGE=1
function GetMerchantNumItems() return 1 end
function GetMerchantItemInfo() return "recipe","icon",1,1,3,usable end
function GetMerchantItemLink() return "item:101:0:0:0" end
SetItemButtonSlotVertexColor,SetItemButtonNameFrameVertexColor,SetItemButtonNormalTextureVertexColor=noop,noop,noop
function SetItemButtonTextureVertexColor(_,r,g,b) merchant=r.."/"..g.."/"..b end
function MerchantFrame_Update() merchant=usable and "white" or "red" end

NUM_BROWSE_TO_DISPLAY=8
BrowseScrollFrame={IsVisible=function() return true end}
for i=1,NUM_BROWSE_TO_DISPLAY do
    local icon=CreateFrame(nil,"BrowseButton"..i.."ItemIconTexture")
    function icon:IsShown() return true end
    function icon:SetVertexColor(r,g,b) browse=r.."/"..g.."/"..b end
end
function GetNumAuctionItems() return NUM_BROWSE_TO_DISPLAY end
function FauxScrollFrame_GetOffset() return 0 end
function GetAuctionItemInfo() return "recipe","icon",1,3,usable end
GetAuctionItemLink=GetMerchantItemLink
function AuctionFrame_LoadUI()
    if AuctionFrameBrowse_Update then return end
    function AuctionFrameBrowse_Update()
        updates=updates+1
        browse=usable and "white" or "red"
    end
end
DFUI:SetTempDB("Assist","enabled",true)
DFUI:SetTempDB("Assist","masterOn",true)
DFUI:SetTempDB("Assist","uiMarkKnown",true)
DFUI.Assist.modules.uiMarkKnown:load()
for i=1,4 do
    AuctionFrame_LoadUI()
    scans,updates=0,0
    AuctionFrameBrowse_Update()
    assert(scans==NUM_BROWSE_TO_DISPLAY and updates==1)
end
MerchantFrame_Update()
assert(merchant=="0.1/1/0.1" and browse==merchant)
for _,key in ipairs({"uiMarkKnown","masterOn","enabled"}) do
    DFUI:SetTempDB("Assist",key,false)
    assert(merchant=="white" and browse=="white")
    DFUI:SetTempDB("Assist",key,true)
    assert(merchant=="0.1/1/0.1" and browse==merchant)
end
usable=false
DFUI.Assist:OnProfileChanged()
assert(merchant=="red" and browse=="red")
MerchantFrame.selectedTab=2
BrowseScrollFrame.IsVisible=function() return false end
merchant,browse="buyback","closed"
DFUI:SetTempDB("Assist","uiMarkKnown",false)
assert(merchant=="buyback" and browse=="closed")
log("PASS: single auction hook, live known colors, unusable items, hidden browse and buyback")
