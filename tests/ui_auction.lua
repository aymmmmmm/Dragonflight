-- Lua 5.0.3, isolated copy with ../ah/Blizzard_AuctionUI.{lua,xml}.
local log=print
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local function read(path)
    local f=assert(io.open(path,"r"))
    local s=f:read("*a") f:close()
    return s
end
local base=read("tests/ui_interaction.lua")
local call=assert(loadstring(string.sub(base,1,assert(string.find(base,"DFUI.gui.Base=",1,true))-1).."\nreturn call"))()
DFUI:InitTempDB()
local create,loader,broken,login=CreateFrame
local allocations=0
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    f.parts={}
    function f:GetRegions() return unpack(self.parts) end
    function f:GetObjectType() return self.kind end
    function f:SetTexture(path)
        if broken and type(path)=="string" and strfind(path,broken,1,true) then return false end
        self.path=path return true
    end
    function f:GetTexture() return self.path end
    function f:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
    function f:SetDrawLayer(layer) self.layer=layer end
    function f:GetFontString() return self.label end
    function f:RegisterEvent(e) if e=="ADDON_LOADED" then loader=self end end
    function f:UnregisterAllEvents() self.done=true end
    function f:CreateTexture(n,layer)
        local t=CreateFrame("Texture",n,self)
        allocations=allocations+1
        t.layer=layer tinsert(self.parts,t)
        return t
    end
    function f:Show()
        local changed=self.hidden
        self.hidden=false
        if changed and self:GetScript("OnShow") then
            local old=this
            call(self,"OnShow")
            this=old
        end
    end
    if kind=="Button" then
        f.label=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
        f:SetWidth(80) f:SetHeight(22)
    end
    return f
end
local orig=DFUI.Tweaks.Login
DFUI.Tweaks.Login=function(self,fn) login=fn end
dofile("modules/panels/largewindows.lua")
DFUI.Tweaks.Login=orig
DFUI.tempDB.Ui.enabled=true
if arg[3]=="late" then
    login()
    call(assert(loader),"OnEvent","Other")
    assert(not loader.done)
end
local xml=read("../ah/Blizzard_AuctionUI.xml")
local f=CreateFrame("Frame","AuctionFrame",UIParent)
f:SetWidth(832) f:SetHeight(447) f:Hide()
for kind,n in string.gfind(xml,'<(%w+) name="([^"]+)"') do
    if not strfind(n,"$parent",1,true) and not _G[n] then CreateFrame(kind,n,f) end
end
for n,path in string.gfind(xml,'<Texture name="%$parent(%w+)" file="([^"]+)"') do
    if strfind(path,"UI-AuctionFrame-Browse-",1,true) then f:CreateTexture("AuctionFrame"..n,"ARTWORK"):SetTexture(path) end
end
assert(getn(f.parts)==6)
for _,suffix in ipairs({"Name","Count"}) do
    AuctionsItemButton:CreateFontString("AuctionsItemButton"..suffix,"OVERLAY","GameFontNormal")
end
for i=1,15 do CreateFrame("Texture","AuctionFilterButton"..i.."NormalTexture") end
local code=read("../ah/Blizzard_AuctionUI.lua")
local function loadpart(start,stop)
    local first=assert(strfind(code,"function "..start.."(",1,true))
    local last=assert(strfind(code,"function "..stop.."(",first+1,true))
    local body=string.sub(code,first,last-1)
    assert(loadstring((string.gsub(body,"%-%-%[%[%s*$",""))))()
end
loadpart("AuctionFrameTab_OnClick","AuctionFrameBrowse_OnLoad")
loadpart("AuctionFrame_OnShow","AuctionFrame_OnEvent")
PanelTemplates_SetTab=function(panel,index) panel.selectedTab=index end
PlaySound,SetPortraitTexture=noop,noop
BROWSE_SEARCH_TEXT="Search"
loadpart("AuctionFrameBrowse_Search","BrowseSearchButton_OnUpdate")
loadpart("AuctionSellItemButton_OnEvent","AuctionsFrameAuctions_ValidateAuction")
loadpart("AuctionsFrameAuctions_ValidateAuction","AuctionFrame_UpdateTimeLeft")
-- Inherited regions come from AuctionUITemplates, MoneyInputFrame and
-- UIPanelTemplates. Use the real client update routines for the three lists.
local bars,controls,labels={},{},{}
local minimal=DFUI.CreateMinimalScrollbar
DFUI.CreateMinimalScrollbar=function(page,scroll,opts)
    local bar=minimal(page,scroll,opts)
    bars[scroll],controls[scroll]=bar,opts
    return bar
end
local function recordLabels(frame)
    local createText=frame.CreateFontString
    frame.CreateFontString=function(self,...)
        local label=createText(self,unpack(arg))
        labels[self]=label
        return label
    end
end
recordLabels(AuctionsItemButton)
recordLabels(AuctionFrameBid)
recordLabels(AuctionFrameAuctions)
local counts={list=0,bidder=0,owner=0}
GetNumAuctionItems=function(kind) return counts[kind],counts[kind] end
GetAuctionItemInfo=function(kind,i)
    return kind..i,"icon"..i,2,1+math.mod(i,3),i~=1,5,120,10,250,0,nil,"Seller"
end
GetAuctionSellItemInfo=function() return nil,nil,0,nil,nil,0 end
ITEM_QUALITY_COLORS={[1]={r=1,g=1,b=1},[2]={r=0,g=1,b=0},[3]={r=0,g=0,b=1}}
NO_BIDS,NO_RESULTS,AUCTION_ITEM_TEXT,ALL,LEVEL="No bids","No results","Drop item","All","Level"
FONT_COLOR_CODE_CLOSE,RED_FONT_COLOR_CODE,OUTBID="","","Outbid"
NUM_AUCTION_ITEMS_PER_PAGE,NUM_BROWSE_TO_DISPLAY,NUM_BIDS_TO_DISPLAY,NUM_AUCTIONS_TO_DISPLAY,AUCTIONS_BUTTON_HEIGHT=50,8,9,9,37
GetAuctionItemTimeLeft,UnitLevel,GetMoney=function() return 2 end,function() return 60 end,function() return 2000 end
GetSelectedAuctionItem=function() return 1 end
AuctionFrame_GetTimeLeftText,AuctionFrame_GetTimeLeftTooltipText=tostring,tostring
MoneyFrame_Update,IsAuctionSortReversed=noop,noop
FauxScrollFrame_GetOffset=function(scroll) return scroll.offset or 0 end
FauxScrollFrame_Update=function(scroll,n,count,step)
    local slider=_G[scroll:GetName().."ScrollBar"]
    slider.high=math.max(0,n-count)*step
    if n>count then scroll:Show() else scroll:Hide() end
end
for _,prefix in ipairs({"Browse","Bid","Auctions","BrowseFilter"}) do
    local scroll=_G[prefix.."ScrollFrame"]
    local name=prefix.."ScrollFrameScrollBar"
    local slider=CreateFrame("Slider",name,scroll)
    slider.high=0
    slider.value=0
    function slider:GetMinMaxValues() return 0,self.high end
    CreateFrame("Button",name.."ScrollUpButton",slider)
    CreateFrame("Button",name.."ScrollDownButton",slider)
    scroll:CreateTexture(nil,"ARTWORK"):SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-ScrollBar")
    if prefix~="BrowseFilter" then
        for i=1,prefix=="Browse" and 8 or 9 do
            local n=prefix.."Button"..i
            local row=_G[n]
            row:CreateTexture(nil,"BACKGROUND"):SetTexture("Interface\\AuctionFrame\\UI-AuctionItemNameFrame")
            local item=CreateFrame("Button",n.."Item",row)
            item:CreateTexture(n.."ItemIconTexture","BORDER")
            for _,suffix in ipairs({"Name","Level","HighBidder","ClosingTime","ClosingTimeText","ItemCount","Highlight",
                "BidStatus","MoneyFrame","YourBidText","BuyoutMoneyFrame","BuyoutText"}) do CreateFrame("Frame",n..suffix,row) end
        end
    end
end
for n in string.gfind(xml,'name="(%w+Sort)"') do CreateFrame("Texture",n.."Arrow",_G[n]) end
CreateFrame("Button","BrowseDropDownButton",BrowseDropDown)
CreateFrame("FontString","BrowseDropDownText",BrowseDropDown)
for _,n in ipairs({"BrowseMinLevel","BrowseMaxLevel","StartPriceGold","BuyoutPriceSilver","BrowseBidPriceCopper"}) do
    CreateFrame("Texture",n.."Left"):SetTexture("Interface\\Common\\Common-Input-Border")
end
loadpart("AuctionFrameBrowse_Update","AuctionFrameBid_OnLoad")
loadpart("AuctionFrameBid_Update","BidButton_OnClick")
loadpart("AuctionFrameAuctions_Update","AuctionsButton_OnClick")
loadpart("SortButton_UpdateArrow","CloseAuctionStaticPopups")
AuctionFrameFilters_Update=function() FauxScrollFrame_Update(BrowseFilterScrollFrame,20,15,20) end
AuctionFrameBrowse.page,AuctionFrameBid.page,AuctionFrameAuctions.page=0,0,0
local query
QueryAuctionItems=function(...) query=arg end
UIDropDownMenu_GetSelectedValue=function() return 3 end
function IsUsableCheckButton:GetChecked() return 1 end
local function nativeClick() AuctionFrameBrowse_Search() end
BrowseSearchButton:SetScript("OnClick",nativeClick)
f:SetScript("OnShow",AuctionFrame_OnShow)
local errors={}
geterrorhandler=function() return function(s) tinsert(errors,s) end end
if arg[3]=="late" then
    call(loader,"OnEvent","Blizzard_AuctionUI")
    assert(loader.done)
else login() end
assert(not f.dfAuctionArt and f.dfAuctionHook)
if arg[3]=="broken" then broken="\\8.tga" end
f:Show()
if broken then
    assert(not f.dfAuctionArt and getn(errors)==1)
    for i,t in ipairs(f.parts) do assert(t:IsShown()==(i<=6)) end
    assert(not BrowseSearchButton._dfActionSkin)
    log("PASS: native auction fallback on missing right half")
    return
end
assert(f.dfAuctionArt and getn(errors)==0,errors[1])
-- Exercise the real search and item change paths without a server or purchase.
BrowseName:SetText("Cloth") BrowseMinLevel:SetText("20") BrowseMaxLevel:SetText("40")
AuctionFrameBrowse.selectedClassIndex=4
call(BrowseSearchButton,"OnClick")
assert(query[1]=="Cloth" and query[2]=="20" and query[3]=="40" and query[5]==4)
assert(query[7]==0 and query[8]==1 and query[9]==3)
assert(BrowseSearchButton.x==733 and BrowseSearchButton.x+BrowseSearchButton.width==823)
local stack=5
max=math.max
MAXIMUM_BID_PRICE=2000000000
GetAuctionSellItemInfo=function() return "Cloth","itemicon",stack,1,true,250 end
MoneyInputFrame_SetCopper=function(box,v) box.amount=v end
MoneyInputFrame_GetCopper=function(box) return box.amount end
UpdateDeposit=noop
function AuctionsItemButton:SetNormalTexture(tex) self.tex=tex end
assert(labels[AuctionsItemButton]:IsShown() and BrowseDropDownText:GetText()==ALL)
assert(AuctionsDepositText.y==-355 and AuctionsDepositText.height==25 and AuctionsDepositMoneyFrame.y==-367.5)
assert(StartPrice.x==BuyoutPrice.x and StartPrice.y==-171 and BuyoutPrice.y==-300)
assert(AuctionsBuyoutErrorText.y-AuctionsBuyoutErrorText.height>AuctionsDepositText.y)
assert(BidBidPrice.y==BrowseBidPrice.y and BidBidPrice.y==-416)
for _,p in ipairs({BrowseMinLevelLeft,StartPriceGoldLeft,BuyoutPriceSilverLeft,BrowseBidPriceCopperLeft}) do
    assert(strfind(p.path,"search-left.tga",1,true))
end
call(BrowseName,"OnTextChanged")
assert(BrowseName.clearButton:IsShown())
call(BrowseName.clearButton,"OnClick")
call(BrowseName,"OnTextChanged")
assert(BrowseName:GetText()=="" and not BrowseName.clearButton:IsShown() and query[1]=="Cloth")
AuctionFrameFilters_Update()
controls[BrowseFilterScrollFrame].onScrollDelta(1)
assert(BrowseFilterScrollFrameScrollBar.value==20)
for i,prefix in ipairs({"Browse","Bid","Auctions"}) do
    AuctionFrameTab_OnClick(i)
    local page,scroll=_G["AuctionFrame"..prefix],_G[prefix.."ScrollFrame"]
    local update,slider=_G["AuctionFrame"..prefix.."_Update"],_G[prefix.."ScrollFrameScrollBar"]
    local row,item=_G[prefix.."Button1"],_G[prefix.."Button1Item"]
    local kind=({"list","bidder","owner"})[i]
    counts[kind]=14
    update()
    assert(bars[scroll]:IsShown() and scroll.parts[1].hidden and row.parts[1].hidden)
    if i>1 then assert(not labels[page]:IsShown()) end
    assert(item.parts[2].quality==2 and item.parts[1].path=="icon1")
    if i<3 then
        assert(not _G[prefix.."BidButton"].disabled and not _G[prefix.."BuyoutButton"].disabled)
        assert(_G[prefix.."BidPrice"].amount==(i==1 and 120 or 130))
    end
    controls[scroll].onScrollDelta(1)
    assert(slider.value==37)
    scroll.offset=1
    update()
    assert(item.parts[2].quality==3 and item.parts[1].path=="icon2")
    controls[scroll].onScrollAbs(1)
    assert(slider.value==slider.high)
    counts[kind],scroll.offset=0,0
    update()
    assert(not row:IsShown() and not bars[scroll]:IsShown())
    if i>1 then assert(labels[page]:IsShown()) end
end
AuctionFrameTab_OnClick(1)
event="NEW_AUCTION_UPDATE"
AuctionSellItemButton_OnEvent()
call(AuctionsItemButton,"OnEvent")
assert(not labels[AuctionsItemButton]:IsShown())
assert(AuctionsItemButton.tex=="itemicon" and AuctionsItemButtonCount:IsShown())
assert(StartPrice.amount==375 and BuyoutPrice.amount==0)
BuyoutPrice.amount=374
AuctionsFrameAuctions_ValidateAuction()
assert(AuctionsBuyoutErrorText:IsShown() and AuctionsCreateAuctionButton.disabled)
stack=1
AuctionSellItemButton_OnEvent()
AuctionsFrameAuctions_ValidateAuction()
assert(not AuctionsItemButtonCount:IsShown() and not AuctionsBuyoutErrorText:IsShown())
assert(not AuctionsCreateAuctionButton.disabled)
local total=allocations
local function piece(page,key,x,y)
    local a=DFUI.LargeWindowArt[key]
    for _,t in ipairs(page.parts) do
        local uv=t.uv
        if t.x==x and t.y==-y and uv and strfind(t.path,"\\"..a[1]..".tga",1,true)
            and uv[1]==a[2] and uv[2]==a[3] and uv[3]==a[4] and uv[4]==a[5] then return t end
    end
    error("missing "..key.." on "..page:GetName())
end
local pages={AuctionFrameBrowse,AuctionFrameBid,AuctionFrameAuctions}
local function verify()
    for i,page in ipairs(pages) do
        AuctionFrameTab_OnClick(i)
        assert(page:IsShown() and f.selectedTab==i)
        for j=1,3 do
            local tab=_G["AuctionFrameTab"..j]
            assert(tab._dfSelState==(i==j) and tab.y==-440)
        end
        local x,y,w=186,102,639
        if i==2 then x,y,w=17,72,808 elseif i==3 then x,y,w=212,72,613 end
        local l=piece(page,"auction1",x,y)
        local r=piece(page,"auction2",x+l.width,y)
        local edge=piece(page,"ib",x+6,410)
        assert(l.layer=="BORDER" and r.layer=="BORDER" and edge.layer=="ARTWORK")
        assert(edge.width==w-12 and r.x+r.width==825 and l.height==413-y)
        for j=1,6 do assert(f.parts[j].hidden) end
    end
    assert(BrowseTitle.anchorTarget==f and BidTitle.y==-19 and AuctionsTitle.y==-19)
    assert(BrowseLevelText.y==-34 and BrowseMinLevel.y==-53)
    assert(BrowseSearchButton:GetScript("OnClick")==nativeClick and BrowseSearchButton._dfActionSkin)
    assert(not ShopFrame and allocations==total)
end
dofile("tests/panel_matrix.lua")(log,"auction",verify)
f:Hide() f:Show()
assert(allocations==total and f.selectedTab==1)
log("PASS: auction pages",GetLocale(),DFUI_TEST_TOC,arg[3])
