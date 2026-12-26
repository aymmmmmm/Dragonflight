-- Lua 5.0.3. Run in an isolated addon copy beside fixture.lua, xml/ and ah/.
local log=print
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local late=arg[3]=="late"
local fh=assert(io.open("tests/ui_interaction.lua","r"))
local code=fh:read("*a")
fh:close()
local call=assert(loadstring(string.sub(code,1,assert(string.find(code,"DFUI.gui.Base=",1,true))-1).."\nreturn call"))()
DFUI:InitTempDB()
local original=CreateFrame
local roots,widgets,created={},{},{}
local broken,loader
function CreateFrame(kind,name,parent)
    local f=original(kind,name,parent)
    f.parts={}
    function f:GetRegions() return unpack(self.parts) end
    function f:GetObjectType() return self.kind end
    function f:SetTexture(p)
        if broken and string.find(p,broken,1,true) then return false end
        self.path=p
        return true
    end
    function f:GetTexture() return self.path end
    function f:SetTexCoord(a,b,c,d)
        assert(0<=a and a<b and b<=1 and 0<=c and c<d and d<=1)
        self.uv={a,b,c,d}
    end
    function f:SetDrawLayer(v) self.layer=v end
    function f:CreateTexture(n,l)
        local t=CreateFrame("Texture",n,self)
        t.layer=l
        table.insert(self.parts,t)
        table.insert(created,t)
        return t
    end
    function f:RegisterEvent(ev) if ev=="ADDON_LOADED" then loader=self end end
    function f:UnregisterAllEvents() self.removed=true end
    return f
end
local function handler() error("unexpected callback") end
local function frame(n,w,h,root)
    local f=CreateFrame("Frame",n,UIParent)
    f:SetWidth(w) f:SetHeight(h)
    f:SetScript("OnShow",handler)
    widgets[n]=f
    if root then roots[n]={f,w,h} end
end
local function region(n,id,file,layer)
    local t=widgets[n]:CreateTexture(id~="" and id or nil,layer)
    t:SetTexture(file)
end
dofile("../fixture.lua")(frame,region)
for _,n in ipairs({"AuctionFrameAuctions","AuctionFrameBid","AuctionFrameBrowse"}) do
    widgets[n]:SetScript("OnShow",nil)
end
for _,group in ipairs({{"GuildBankFrameItem",98},{"ShopFrameEntryFrame",8},{"CustomMerchantItem",10},
    {"PetStableStabledPet",4},{"BarbershopFrameSelector",3},{"ArenaQueueFrameButton",3}}) do
    for i=1,group[2] do CreateFrame("Button",group[1]..i):SetID(i) end
end
CreateFrame("Button","PetStableCurrentPet")
CreateFrame("Button","ArenaQueueFrameSkirmishButton"):SetID(0)
local join=CreateFrame("Button","ArenaQueueFrameJoinButton")
function join:Enable() self.off=false end
function join:Disable() self.off=true end
join:SetScript("OnClick",handler)
local normal=join:CreateTexture()
normal:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
function join:GetNormalTexture() return normal end
local private=ShopFrame:CreateTexture(nil,"OVERLAY")
private:SetTexture("OtherAddon/Shop")
for i,role in ipairs({"tank","healer","damage"}) do
    region("LFTFrame","LFTFrameRole"..i.."Icon","Interface\\FrameXML\\LFT\\images\\"..role.."2","BORDER")
    region("ArenaQueueFrame","ArenaQueueFrameButton"..i.."Highlight","Interface\\Buttons\\UI-Listbox-Highlight2","HIGHLIGHT")
    for _,root in ipairs({"GuildBankFrame","AuctionFrame"}) do
        for _,side in ipairs({"Left","Middle","Right"}) do
            local key=root.."Tab"..i..side
            region(root,key,"Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab","BACKGROUND")
            region(root,key.."Disabled","Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab","BACKGROUND")
            _G[key.."Disabled"]:Hide()
        end
    end
end
local texture=LFTFrameRole2Icon
texture.desaturated=true
local login,save=nil,DFUI.Tweaks.Login
DFUI.Tweaks.Login=function(self,fn) login=fn end
dofile("modules/panels/largewindows.lua")
DFUI.Tweaks.Login=save
-- Sample native art before login, including the normally hidden tab textures.
local native,art={},{}
local function keep(t)
    art[t]={path=t.path,hidden=t.hidden,layer=t.layer}
end
for _,name in ipairs({"OptionsFrame","ShopFrame","ShopDressUpFrame","AuctionFrame","AuctionDressUpFrame",
    "AuctionFrameBrowse","AuctionFrameBid","AuctionFrameAuctions"}) do
    local panel=widgets[name]
    native[name]=table.getn(panel.parts)
    for _,part in ipairs(panel.parts) do keep(part) end
end
for _,name in ipairs({"OptionsFrameOkay","OptionsFrameCancel","ShopFrameClaimButton",
    "ShopDressUpFrameResetButton","ShopDressUpFrameUndressButton","AuctionDressUpFrameResetButton",
    "BrowseSearchButton","BidBidButton","AuctionsCreateAuctionButton"}) do
    local b=CreateFrame("Button",name)
    local t=b:CreateTexture()
    t:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
    function b:GetNormalTexture() return t end
    keep(t)
end
local function verifyNative()
    for name,count in pairs(native) do
        local panel=widgets[name]
        assert(not panel.dfLargeArt and not panel.dfLargeHook and table.getn(panel.parts)==count,name)
    end
    for t,orig in pairs(art) do
        assert(t.path==orig.path and t.hidden==orig.hidden and t.layer==orig.layer and not t.uv,orig.path)
    end
end
local first=table.getn(created)
if arg[4]=="hidden" or arg[4]=="failed" then
    local calls={}
    for name,row in pairs(roots) do
        row[1]:Hide()
        row[1]:SetScript("OnShow",function() calls[this]=(calls[this] or 0)+1 end)
    end
    DFUI.tempDB.Ui.enabled=true
    login() login()
    assert(table.getn(created)==first,"hidden login allocated art")
    event="PLAYER_ENTERING_WORLD"
    call(DFUI,"OnEvent")
    event=nil
    local function tick()
        if DFUI:GetScript("OnUpdate") then call(DFUI,"OnUpdate",.016) end
    end
    local f=GuildBankFrame
    local function open(panel)
        panel:Show()
        call(panel,"OnShow")
    end
    open(f)
    assert(calls[f]==1 and f.dfLargeArt and f.dfLargeSlots)
    local n=table.getn(created)
    tick()
    assert(table.getn(created)>n and table.getn(created)<=n+8)
    assert(not GuildBankFrameSlotsBagCol1.hidden)
    f:Hide() tick()
    for i=1,5 do tick() end
    assert(not GuildBankFrameSlotsBagCol1.hidden)
    open(f)
    if arg[4]=="failed" then broken=".tga" end
    for i=1,50 do tick() end
    assert(calls[f]==2 and not f.dfLargeSlots)
    local success=not broken
    for i=1,7 do assert((not _G["GuildBankFrameSlotsBagCol"..i].hidden)~=success) end
    for i=n+1,table.getn(created) do assert((not created[i].hidden)==success) end
    if success then assert(table.getn(created)==n+98) end
    n=table.getn(created)
    f:Hide() open(f) tick()
    assert(calls[f]==3 and table.getn(created)==n)
    broken=nil
    for name,row in pairs(roots) do
        if row[1]~=f then
            open(row[1])
            assert(calls[row[1]]==1,name)
            if not native[name] then assert(row[1].dfLargeArt,name) end
        end
    end
    verifyNative()
    log("PASS: hidden windows, native callbacks and atomic bank slots",arg[4],table.getn(created)-first)
    return
end
DFUI.tempDB.Ui.enabled=false login()
assert(table.getn(created)==first and not loader)
DFUI.tempDB.Ui.enabled=true
if late then AuctionFrame=nil AuctionDressUpFrame=nil end
local top=PetStableFrameBottomLeft.path
PetStableFrameBottomLeft.path="custom"
CustomMerchantFrame:SetWidth(390)
-- Simulate missing atlases for all panels, including the borderless barber.
broken=".tga"
login()
verifyNative()
assert(not CustomMerchantFrame.dfLargeArt)
assert(not PetStableFrame.dfLargeArt and not PetStableFrameBottomLeft.hidden)
assert(not join.dfLargeArt and not normal.uv)
for i=first+1,table.getn(created) do assert(created[i].hidden) end
PetStableFrameBottomLeft.path=top
CustomMerchantFrame:SetWidth(384)
broken=nil
login()
if late then
    assert(loader and not loader.removed)
    call(loader,"OnEvent","Other")
    assert(not loader.removed)
    AuctionFrame=widgets.AuctionFrame AuctionDressUpFrame=widgets.AuctionDressUpFrame
    call(loader,"OnEvent","Blizzard_AuctionUI")
    assert(loader.removed)
else assert(not loader) end
local total=table.getn(created)
login()
assert(total==table.getn(created))
local count=0
for name,r in pairs(roots) do
    if not native[name] then
        assert(r[1].dfLargeArt,name)
        count=count+1
    end
end
assert(count==8)
verifyNative()
assert(normal.uv and not private.hidden and private.path=="OtherAddon/Shop")
assert(not TransmogFrameRaceBackground.hidden and not TransmogFrameSplash.hidden)
assert(not AuctionDressUpBackgroundTop.hidden and not AuctionDressUpBackgroundBot.hidden)
local bags=0
for _,t in ipairs(GuildBankFrameSlots.parts) do
    if t:IsShown() then bags=bags+1 assert(t.uv) end
end
assert(GuildBankFrameSlotsBagCol7.hidden and bags==98)
assert(PetStableFramePortrait.layer=="BORDER" and not PetStableFramePortrait.hidden)
assert(not ShopDressUpBorder.hidden and not AuctionFrameTopLeft.hidden)
assert(not AuctionFrameTab2Left.uv and not AuctionFrameTab2LeftDisabled.uv and AuctionFrameTab2LeftDisabled.hidden)
assert(GuildBankFrameTab3Middle.uv and GuildBankFrameTab3RightDisabled.hidden)
assert(texture==LFTFrameRole2Icon and texture.uv and texture.desaturated and ArenaQueueFrameButton3Highlight.uv)
local function stock(path,start,stop,prefix)
    local f=assert(io.open(path,"r"))
    local s=f:read("*a") f:close()
    local i=assert(string.find(s,start,1,true))
    assert(loadstring((prefix or "")..string.sub(s,i,assert(string.find(s,stop,i+1,true))-1)))()
end
stock("../ah/Blizzard_AuctionUI.lua","function AuctionFrameTab_OnClick","function AuctionFrameBrowse_OnLoad")
stock("../xml/Turtle_ArenaUI.lua","function ArenaQueueButton_OnClick","function ArenaQueueFrame_OnLoad","local arenas={1,2,3}\n")
PlaySound=function() end
PanelTemplates_SetTab=function(f,id) f.tab=id end
stock("../xml/Turtle_ShopUI.lua","function ShopFrame_Claim()","function ShopFrame_ChangePage")
stock("../xml/CustomMerchantFrame.lua","function CustomMerchantPrevPageButton_OnClick","function CustomMerchantItemButton_OnClick")
stock("../xml/Turtle_GuildBankUI.lua","function GuildBankFrameBottomTab_OnClick","function GuildBankFrameTab_OnClick")
stock("../xml/LFT.lua","function LFT_ToggleRoleButton","function LFT_RoleCheckShow")
local popup,refresh
StaticPopup_Show=function(id,name,price) popup={id,name,price} end
ShopFrameSearchBox=CreateFrame("EditBox")
local claim=CreateFrame("Button")
claim.name,claim.price="fixture",71
CustomMerchantFrame_Update=function() refresh=CustomMerchantFrame.page end
GuildBankFrameLog=CreateFrame("Frame")
GuildBankFrameMoneyLog=CreateFrame("Frame")
GuildBank={tabs={numTabs=0},ResetAction=function() end,UpdateTabs=function() end,UpdateTabTitle=function() end,
    ShowLog=function() GuildBankFrameLog:Show() end,ShowMoneyLog=function() GuildBankFrameMoneyLog:Show() end}
LFTFrameRole2=CreateFrame("Button","LFTFrameRole2")
LFTFrameRole2CheckButton=CreateFrame("CheckButton")
function texture:SetDesaturated(off) self.desaturated=off end
local function verify()
    assert(not ShopDressUpBorder.hidden and not ShopFrame.dfLargeArt)
    popup=nil this=claim ShopFrame_Claim()
    assert(popup[1]=="SHOP_CONFIRMATION" and popup[2]==claim.name and popup[3]==claim.price)
    CustomMerchantFrame.page=1 CustomMerchantNextPageButton_OnClick() assert(refresh==2)
    CustomMerchantPrevPageButton_OnClick() assert(refresh==1)
    for i,page in ipairs({GuildBankFrameSlots,GuildBankFrameLog,GuildBankFrameMoneyLog}) do
        GuildBankFrameBottomTab_OnClick(i)
        assert(page:IsShown() and GuildBankFrameSlots:IsShown()==(i==1))
    end
    LFT_ToggleRoleButton(LFTFrame,2,false,true)
    assert(texture.desaturated and LFTFrameRole2CheckButton.hidden)
    LFT_ToggleRoleButton(LFTFrame,2,true)
    assert(not texture.desaturated and LFTFrameRole2CheckButton:IsShown())
    for n,r in pairs(roots) do
        local f=r[1]
        assert(f:GetWidth()==r[2] and f:GetHeight()==r[3] and f:GetScript("OnShow")==handler,n)
    end
    for i,tab in ipairs({AuctionFrameBrowse,AuctionFrameBid,AuctionFrameAuctions}) do
        AuctionFrameTab_OnClick(i)
        assert(AuctionFrame.tab==i and tab:IsShown())
        local prefix="Interface\\AuctionFrame\\UI-AuctionFrame-"..({"Browse","Bid","Auction"})[i].."-"
        for _,suffix in ipairs({"TopLeft","Top","TopRight","BotLeft","Bot","BotRight"}) do
            local t=_G["AuctionFrame"..suffix]
            assert(t:IsShown() and t.path==prefix..suffix and not t.uv,suffix)
        end
    end
    for _,b in ipairs({ArenaQueueFrameButton1,ArenaQueueFrameSkirmishButton,ArenaQueueFrameButton3}) do
        this=b ArenaQueueButton_OnClick()
        assert(ArenaQueueFrame.selection==b:GetID() and join.off==(b:GetID()~=0))
    end
    assert(join:GetScript("OnClick")==handler and total==table.getn(created))
    for i=first+1,total do
        local t=created[i]
        if not t.hidden then
            assert(t.uv and t.anchorTarget and string.find(t.path,"large\\",1,true))
            if t.width then assert(t.width>0 and t.height>0) end
        end
    end
end
dofile("tests/panel_matrix.lua")(log,"large-windows",verify)
log("PASS: 8 skins, incomplete auction fallback, native shop, previews and options",GetLocale(),DFUI_TEST_TOC,arg[3])
