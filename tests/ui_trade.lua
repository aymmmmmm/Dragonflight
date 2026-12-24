-- From addon root: lua50 tests/ui_trade.lua zhCN [path to extracted 1.12 TradeFrame.lua]
local log = print
local file = assert(io.open("tests/ui_interaction.lua", "r"))
local src = file:read("*a")
file:close()
local prefix = string.sub(src, 1, assert(string.find(src, "DFUI.gui.Base=", 1, true))-1)
local frames, run, call = assert(loadstring(prefix.."\nreturn frames,run,call"))()

local create = CreateFrame
function CreateFrame(kind, name, parent)
    local f = create(kind, name, parent)
    f.points = {}
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(a,b,c,x,y) self.points[a] = {b,c,x,y} end
    function f:SetParent(p) self.parent = p end
    function f:SetFrameLevel(level) self.level = level end
    function f:GetFrameLevel() return self.level or 3 end
    function f:SetAlpha(a) self.alpha = a end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetTextColor(r,g,b) self.color = {r,g,b} end
    f.SetVertexColor = f.SetTextColor
    function f:CreateTexture(_,layer)
        local t=CreateFrame("Texture",nil,self)
        t.layer=layer
        return t
    end
    function f:SetTexture(tex) self.texture = tex end
    function f:GetTexture() return self.texture end
    function f:GetObjectType() return self.kind end
    function f:SetDrawLayer(layer) self.layer=layer end
    function f:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
    function f:SetTextInsets(l,r,t,b) self.insets={l,r,t,b} end
    function f:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.size,self.flags=size,flags end
    function f:IsEnabled() if not self.disabled then return 1 end end
    function f:GetFontString() return self.label end
    return f
end
local function point(f,a,b,c,x,y)
    local p = assert(f.points[a],f:GetName() or a)
    assert(p[1]==b and p[2]==c and p[3]==x and p[4]==y, f:GetName() or a)
end
local function top(f,x,y) point(f,"TOPLEFT",TradeFrame,"TOPLEFT",x,y) end

TradeFrame = CreateFrame("Frame","TradeFrame",UIParent)
local opened=0
TradeFrame:SetScript("OnShow",function() opened=opened+1 end)
function TradeFrame:GetLeft() return self.points.TOPLEFT[3] end
function TradeFrame:SetHitRectInsets(l,r,t,b) self.full = l==0 and r==0 and t==0 and b==0 end
local old = TradeFrame:CreateTexture()
function old:GetObjectType() return "Texture" end
function old:GetTexture() return "Interface\\TradeFrame\\UI-TradeFrame-TopLeft" end
function TradeFrame:GetRegions() return old end
local function native(name) return CreateFrame("Frame",name,TradeFrame) end
local click, drag, drop = function() end, function() end, function() end
for _, side in ipairs({"Player","Recipient"}) do
    for _, field in ipairs({"NameText","Portrait","EnchantText"}) do native("TradeFrame"..side..field) end
    local label=_G["TradeFrame"..side.."NameText"]
    function label:GetFont() return "Fixture.ttf",self.size or 14,"" end
    local enchant=_G["TradeFrame"..side.."EnchantText"]
    function enchant:GetFont() return "Fixture.ttf",self.size or 12,"" end
    native("TradeHighlight"..side)
    native("TradeHighlight"..side.."Enchant")
    for i=1,7 do
        local id="Trade"..side.."Item"..i
        local row=native(id)
        row:SetWidth(153)
        row:SetHeight(37)
        native(id.."Name")
        native(id.."NameFrame")
        local btn=native(id.."ItemButton")
        native(id.."ItemButtonIconTexture")
        btn.normal=btn:CreateTexture()
        btn.normal:SetAlpha(.8)
        function btn:GetNormalTexture() return self.normal end
        btn:SetScript("OnClick", click)
        btn:SetScript("OnDragStart", drag)
        btn:SetScript("OnReceiveDrag", drop)
    end
end
local measureWidth=DFUI.MeasureWidth
function DFUI.MeasureWidth(text, label, size, flags)
    if label==DFUI.Typography.face then
        local _,latin=string.gsub(text,"[%z\1-\127]","")
        return (latin*.55+(string.len(text)-latin)/3)*size
    end
    if label==TradeFramePlayerNameText or label==TradeFrameRecipientNameText then
        return string.len(text)*label.size*.65
    end
    return measureWidth(text,label,size,flags)
end
for _,name in ipairs({"TradeFrameCloseButton","TradePlayerInputMoneyFrame",
                        "TradeRecipientMoneyFrame","TradeFrameTradeButton","TradeFrameCancelButton"}) do native(name) end
for _,kind in ipairs({"Gold","Silver","Copper"}) do
    local id="TradePlayerInputMoneyFrame"..kind
    local box=CreateFrame("EditBox",id,TradePlayerInputMoneyFrame)
    local edge=CreateFrame("Texture",id.."Right",box)
    edge:SetTexture("Interface\\Common\\Common-Input-Border")
    local text=CreateFrame("FontString",nil,box)
    box.coin=box:CreateTexture(nil,"BACKGROUND")
    box.coin:SetTexture("Interface\\MoneyFrame\\UI-MoneyIcons")
    box.coin:SetWidth(13)
    function box:GetRegions() return edge,text,self.coin end
end
TradeFrameTradeButton:SetWidth(85)
TradeFrameCancelButton:SetWidth(77)
for _,btn in ipairs({TradeFrameTradeButton,TradeFrameCancelButton}) do
    btn.label=CreateFrame()
    btn:SetHeight(22)
    btn:SetScript("OnClick", click)
end
TradeFrameTradeButton:SetText(GetLocale()=="zhCN" and "交易" or "Trade")
TradeFrameCancelButton:SetText(GetLocale()=="zhCN" and "取消" or "Cancel")
TradePlayerInputMoneyFrameGold:SetScript("OnTextChanged", click)
ITEM_QUALITY_COLORS = {
    [0]={r=.6,g=.6,b=.6,hex="|cff9d9d9d"}, [1]={r=1,g=1,b=1,hex="|cffffffff"},
    [2]={r=.1,g=1,b=0,hex="|cff1eff00"}, [3]={r=0,g=.4,b=1,hex="|cff0070dd"}
}

local link, target, enchant
function GetTradePlayerItemLink(i) if i==1 or i==7 then return link end end
function GetTradePlayerItemInfo(i)
    if GetTradePlayerItemLink(i) then return "Mine","icon",2,true,enchant end
end
function GetTradeTargetItemInfo(i)
    if target and i==1 then return "Theirs","icon",3,target,true end
end
function GetItemInfo(item) if item=="item:42" then return "Mine",item,2 end end
if arg[2] then
    dofile(arg[2])
    GREEN_FONT_COLOR_CODE,HIGHLIGHT_FONT_COLOR_CODE,FONT_COLOR_CODE_CLOSE="","",""
    TRADEFRAME_NOT_MODIFIED_TEXT="Not modified"
    function SetPortraitTexture(face) face:SetTexCoord(0,1,0,1) end
    SetItemButtonTexture,SetItemButtonCount=noop,noop
    SetItemButtonTextureVertexColor,SetItemButtonNameFrameVertexColor,SetItemButtonSlotVertexColor=noop,noop,noop
else
    TradeFrame_Update,TradeFrame_UpdatePlayerItem,TradeFrame_UpdateTargetItem=noop,noop,noop
end
run("Trade")
assert(old.hidden and TradeFrame.full and TradeFrame.width==344 and TradeFrame.height==446)
UIParent.left=TradeFrame
TradeFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,-104)
call(TradeFrame,"OnShow")
point(TradeFrame,"TOPLEFT",UIParent,"TOPLEFT",12,-104)
TradeFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",244,-75)
call(TradeFrame,"OnShow")
point(TradeFrame,"TOPLEFT",UIParent,"TOPLEFT",244,-75)
assert(opened==2)
local header=TradeFramePlayerPortrait.parent
local function checkPortraits()
    for _,face in ipairs({TradeFramePlayerPortrait,TradeFrameRecipientPortrait}) do
        local x=face==TradeFramePlayerPortrait and -13 or 158
        local inset=75*130.5/256-27
        point(face,"TOPLEFT",header,"TOPLEFT",x+inset,16-inset)
        assert(face.width==54 and face.height==54)
        assert(face.uv[1]==.05 and face.uv[2]==.95 and face.uv[3]==.05 and face.uv[4]==.95)
    end
end
checkPortraits()
top(TradeFramePlayerNameText,65,-4)
top(TradeFrameRecipientNameText,230,-4)
top(TradePlayerInputMoneyFrame,11,-61)
-- Dragonflight 10.1 TradeRecipientBG is the only wash. It must draw above the rock.
local lights=0
for _,f in ipairs(frames) do
    if f.parent==DFUI_TradeBg and f.texture=="Interface\\Buttons\\WHITE8X8" then
        assert(f.layer=="BORDER" and DFUI_TradeBg.Bg.layer=="BACKGROUND")
        point(f,"TOPLEFT",DFUI_TradeBg,"TOPRIGHT",-172,-20)
        point(f,"BOTTOMRIGHT",DFUI_TradeBg,"BOTTOMRIGHT",0,0)
        assert(f.alpha==.15 and not f.color)
        lights=lights+1
    end
end
assert(lights==1)
local rock=DFUI_TradeBg.Bg
-- Use the client-tested paper doll background without the retail 1024x1024 crop.
local rockPath="media\\tex\\interface\\UI-Background-Rock.blp"
assert(rock.texture=="Interface\\AddOns\\Dragonflight\\"..rockPath and not rock.uv)
local blp=assert(io.open((string.gsub(rockPath,"\\","/")),"rb"))
local headerBytes=blp:read(20)
assert(string.sub(headerBytes,1,4)=="BLP2" and string.sub(headerBytes,9,12)==string.char(2,8,7,1))
assert(string.sub(headerBytes,13)==string.char(0,2,0,0,0,2,0,0) and blp:seek("end")>=1172+512*512)
blp:close()
assert(TradePlayerInputMoneyFrameGold:GetScript("OnTextChanged")==click)
-- Check the final borders, editable text and actual icon anchors, independent of MPQ compact gaps.
local moneyEnd=TradeFrame.width+DFUI_TradePlayerInputMoneyInset.points.BOTTOMRIGHT[3]
local last=DFUI_TradePlayerInputMoneyInset.points.TOPLEFT[3]
for _,kind in ipairs({"Gold","Silver","Copper"}) do
    local box=_G["TradePlayerInputMoneyFrame"..kind]
    local x=box.points.TOPLEFT[3]
    point(box,"TOPLEFT",TradePlayerInputMoneyFrame,"TOPLEFT",x,0)
    point(_G[box:GetName().."Right"],"RIGHT",box,"RIGHT",0,0)
    point(box.coin,"RIGHT",box,"RIGHT",-3,0)
    assert(box.coin.width==14 and box.coin.height==14)
    assert(box.coin.layer=="ARTWORK" and box.insets[2]>box.coin.width+3)
    assert(box.width==(kind=="Gold" and 62 or 37))
    local start=TradePlayerInputMoneyFrame.points.TOPLEFT[3]+x
    assert(start-5-last==(kind=="Gold" and 2 or 4),"overlapping borders")
    last=start+box.width
end
assert(last==moneyEnd-1 and last==11+TradePlayerInputMoneyFrame.width)
point(TradeRecipientMoneyFrame,"TOPRIGHT",TradeFrame,"TOPRIGHT",-5,-64)
point(TradeFramePlayerEnchantText,"BOTTOMLEFT",TradePlayerItem7,"TOPLEFT",0,4)
point(TradeFrameRecipientEnchantText,"BOTTOMLEFT",TradeRecipientItem7,"TOPLEFT",0,4)
point(DFUI_TradeFooterInset,"TOPLEFT",DFUI_TradeBg,"TOPLEFT",4,-420)
point(DFUI_TradeFooterInset,"BOTTOMRIGHT",DFUI_TradeBg,"BOTTOMRIGHT",-6,6)
assert(not DFUI_TradeFooterInset.hidden and DFUI_TradeFooterInset.bg.alpha==1)
point(TradeFrameTradeButton,"BOTTOMRIGHT",TradeFrame,"BOTTOMRIGHT",-85,5)
point(TradeFrameCancelButton,"TOPLEFT",TradeFrameTradeButton,"TOPRIGHT",3,0)
for _,btn in ipairs({TradeFrameTradeButton,TradeFrameCancelButton}) do
    assert(btn._dfActionSkin and btn:GetScript("OnClick")==click and not btn.hidden)
    local hover
    for _,t in ipairs(frames) do
        if t.parent==btn and t.layer=="HIGHLIGHT" then hover=t end
    end
    assert(hover and hover.texture)
    btn:Disable()
    call(btn,"OnUpdate",.01)
    assert(btn.disabled and hover.alpha==0)
    btn:Enable()
    call(btn,"OnUpdate",.01)
    assert(hover.alpha==1)
    assert(btn.label.size==13 and btn.label.flags=="OUTLINE")
    local original=btn:GetText()
    btn:SetText("较长交易文字")
    call(btn,"OnUpdate",.01)
    assert(btn.label.size<13 and btn.label.flags=="OUTLINE")
    btn:SetText(original)
    call(btn,"OnUpdate",.01)
    assert(btn.label.size==13 and btn.label.flags=="OUTLINE")
end
for _,side in ipairs({"Player","Recipient"}) do
    local player=side=="Player"
    local first="Trade"..side.."Item"
    assert(_G["TradeFrame"..side.."EnchantText"].size==DFUI.Typography.style.note.size)
    top(_G[first..1],player and 14 or 182,-89)
    top(_G["TradeHighlight"..side],player and 6 or 176,-85)
    local highlight=_G["TradeHighlight"..side.."Enchant"]
    point(highlight,"TOPLEFT",_G["TradeHighlight"..side],"BOTTOMLEFT",0,-4)
    for i=1,7 do
        local row,btn=_G[first..i],_G[first..i.."ItemButton"]
        if i>1 then point(row,"TOPLEFT",_G[first..(i-1)],"BOTTOMLEFT",0,i==7 and -28 or -7) end
        assert(btn:GetScript("OnClick")==click and btn:GetScript("OnDragStart")==drag and btn:GetScript("OnReceiveDrag")==drop)
        assert(btn.dfuiBorder.hidden)
        assert((_G[first..i.."NameFrame"].alpha or 1)==1)
    end
    local left,right=player and 4 or 175,player and -178 or -6
    local function box(suffix,y,bottom,alpha)
        local frame=_G["DFUI_Trade"..side..suffix.."Inset"]
        point(frame,"TOPLEFT",DFUI_TradeBg,"TOPLEFT",left,y)
        point(frame,"BOTTOMRIGHT",DFUI_TradeBg,"BOTTOMRIGHT",right,bottom)
        assert(not frame.hidden and frame.bg.alpha==alpha)
    end
    box(player and "InputMoney" or "Money",-58,player and 364 or 365,player and 1 or 0)
    box("Items",-83,94,player and 1 or .1)
    box("Enchant",-354,28,player and 1 or .1)
end
local assets={}
local rings={}
for _,f in ipairs(frames) do
    if f.texture and string.find(f.texture,"\\df\\trade\\",1,true) then
        local path=string.gsub(string.gsub(f.texture,"^Interface\\AddOns\\Dragonflight\\",""),"\\","/")
        local image=assert(io.open(path,"rb"))
        local header=image:read(18)
        local w,h=string.byte(header,13)+256*string.byte(header,14),string.byte(header,15)+256*string.byte(header,16)
        assert(string.byte(header,3)==2 and string.byte(header,17)==32 and image:seek("end")==18+w*h*4)
        image:close()
        assets[path]=(assets[path] or 0)+1
        if string.find(path,"portrait.tga",1,true) then
            assert(f.width==75 and f.height==75)
            rings[f.points.TOPLEFT[3]]=true
        elseif string.find(path,"streaks.tga",1,true) then
            assert(f.layer=="ARTWORK" and (f.alpha or 1)==1)
        elseif string.find(path,"money.tga",1,true) then
            top(f,176,-60)
            assert(f.width==161 and f.height==20 and f.alpha==.6)
            TradeRecipientMoneyFrame:Hide()
            assert(f.parent==DFUI_TradeRecipientMoneyInset and not f.parent.hidden)
        end
    end
end
assert(rings[-13] and rings[158])
assert(not assets["media/tex/panels/df/trade/quality.tga"])
for i=1,7 do
    assert(_G["TradePlayerItem"..i.."ItemButton"].dfuiBorder)
    assert(_G["TradeRecipientItem"..i.."ItemButton"].dfuiBorder)
end
for name,count in pairs({money=1,corner=1,divider=1,streaks=1,portrait=2}) do
    assert(assets["media/tex/panels/df/trade/"..name..".tga"]==count,name)
end
log("PASS: Trade 344x446, six column insets and footer, 14 slots, native buttons, input, drag and texture assets")

local function refresh()
    TradeFrame_UpdatePlayerItem(1)
    TradeFrame_UpdateTargetItem(1)
    TradeFrame_UpdatePlayerItem(7)
end
link,target,enchant="|cff0070dd|Hitem:100|h[Mine]|h|r",2,"Enchant"
refresh()
assert(TradePlayerItem1Name.color[3]==1 and TradeRecipientItem1Name.color[1]==.1)
assert(not TradePlayerItem1ItemButton.dfuiBorder.hidden and not TradeRecipientItem1ItemButton.dfuiBorder.hidden)
assert(TradePlayerItem7Name.color[1]==DFUI.Typography.style.rowMain.color[1] and TradePlayerItem7Name.color[3]==DFUI.Typography.style.rowMain.color[3] and not TradePlayerItem7ItemButton.dfuiBorder.hidden)
local function checkSlot(id,key)
    local t=_G[id.."ItemButton"].dfuiBorder
    assert(_G[id.."ItemButton"].normal:GetAlpha()==0)
    assert(not t.hidden and string.find(t.texture,"slot_"..key..".tga",1,true))
    assert(t.uv[1]==12/64 and t.uv[2]==52/64 and t.uv[3]==12/64 and t.uv[4]==52/64)
    local uv=_G[id.."ItemButtonIconTexture"].uv
    assert(uv[1]==4/64 and uv[2]==60/64 and uv[3]==4/64 and uv[4]==60/64)
end
checkSlot("TradePlayerItem1","blue")
checkSlot("TradeRecipientItem1","green")
checkSlot("TradePlayerItem7","blue")
link,target="item:42",0
refresh()
assert(TradePlayerItem1Name.color[1]==.1)
checkSlot("TradePlayerItem1","green")
checkSlot("TradeRecipientItem1","neutral")
link,target="item:999",nil
refresh()
assert(TradePlayerItem1ItemButton.dfuiBorder.hidden and TradePlayerItem1Name.color[1]==1)
link=nil
refresh()
assert(TradePlayerItem7ItemButton.dfuiBorder.hidden and TradeRecipientItem1ItemButton.dfuiBorder.hidden)
assert(TradePlayerItem1ItemButton.normal:GetAlpha()==.8 and TradeRecipientItem1ItemButton.normal:GetAlpha()==.8)
assert(TradePlayerItem7ItemButton.normal:GetAlpha()==.8)
assert(TradePlayerItem1ItemButtonIconTexture.uv[1]==0 and TradeRecipientItem1ItemButtonIconTexture.uv[2]==1)
log("PASS: player and recipient quality, replacement, uncached and cleared items, enchant text")

do
    local original=UnitName
    local peer=TradeFrameRecipientNameText
    local function showName(name, width, size)
        UnitName=function(unit) return unit=="player" and "Aym" or name end
        if not arg[2] then peer:SetText(name) end
        TradeFrame_Update()
        assert(peer:GetText()==name and peer.width==width and peer.size==size)
        assert(DFUI.MeasureWidth(name,peer)<=width-2 and peer.points.TOPLEFT[3]+width<=322)
    end
    showName("Balderhus",92,14)
    showName("Balderhusen",92,12)
    showName("Tuu",80,14)
    UnitName=original
    log("PASS: trade title expands, fits long names and restores short-name font and center")
end

if arg[2] then
    local revoked,hidden,money,entered,slot=0,0,0,0
    function CancelTradeAccept() revoked=revoked+1 end
    function HideUIPanel() hidden=hidden+1 end
    function GetMoney() return 1000 end
    function GetCursorMoney() return 0 end
    function GetPlayerTradeMoney() return money end
    function MoneyInputFrame_GetCopper() return entered end
    function MoneyInputFrame_SetCopper(_,v) entered=v end
    function SetTradeMoney(v) money=v end
    function CursorHasItem() return true end
    function ClickTradeButton(i) slot=i end
    link="item:42"
    TradeFrame_Update()
    checkPortraits()
    assert(TradePlayerItem7Name.content=="Enchant")
    TradeFrame_OnMouseUp()
    assert(slot==2)
    for i=1,6 do _G["TradePlayerItem"..i.."ItemButton"].hasItem=1 end
    TradePlayerItem7ItemButton.hasItem=nil
    slot=nil
    TradeFrame_OnMouseUp()
    assert(not slot and not TradeFrame_GetAvailableSlot(),"automatic drop used enchant slot")
    TradeFrame_Update()
    entered=789
    TradeFrame_UpdateMoney()
    assert(money==789 and TradeFrameTradeButton:IsEnabled())
    entered=1001
    TradeFrame_UpdateMoney()
    assert(money==789 and entered==789 and TradeFrameTradeButton.disabled)
    TradeFrame_SetAcceptState(1,0)
    assert(TradeFrameTradeButton.disabled and not TradeHighlightPlayer.hidden and not TradeHighlightPlayerEnchant.hidden)
    assert(TradeHighlightRecipient.hidden and TradeHighlightRecipientEnchant.hidden)
    TradeFrameCancelButton_OnClick()
    assert(revoked==1 and hidden==0)
    TradeFrame_SetAcceptState(0,1)
    assert(TradeFrameTradeButton:IsEnabled() and TradeHighlightPlayer.hidden and not TradeHighlightRecipientEnchant.hidden)
    TradeFrameCancelButton_OnClick()
    assert(revoked==1 and hidden==1)
    TradeFrame_SetAcceptState(1,1)
    assert(TradeFrameTradeButton.disabled and not TradeHighlightPlayerEnchant.hidden and not TradeHighlightRecipientEnchant.hidden)
    TradeFrame_SetAcceptState(0,0)
    assert(TradeFrameTradeButton:IsEnabled() and TradeHighlightPlayer.hidden and TradeHighlightRecipient.hidden)
    local closed=0
    function CloseTrade() closed=closed+1 end
    TradeFrame_OnHide()
    assert(entered==0 and closed==1)
    link=nil
    TradeFrame_OnShow()
    TradeFrame_Update()
    assert(TradeFrame.acceptState==0 and money==0 and TradeFrame_GetAvailableSlot()==1)
    assert(TradePlayerItem1ItemButton.dfuiBorder.hidden and TradePlayerItem7Name.content=="")
    log("PASS: native TradeFrame.lua refresh, drop, money limits, both highlights, revoke and cancel")
end

-- Exercise both native slot types, including the bag placeholder and locked items.
do
    BankFrame=CreateFrame("Frame","BankFrame",UIParent)
    function BankFrame:GetRegions() end
    for _,key in ipairs({"BankPortraitTexture","BankCloseButton","BankFramePurchaseButton","BankFrameTitleText"}) do
        CreateFrame("Frame",key,BankFrame)
    end
    DFUI.CreatePaperDollFrame=function()
        local f=CreateFrame("Frame",nil,BankFrame)
        f.Bg=f:CreateTexture()
        return f
    end
    DFUI.SkinActionButtons,DFUI.AttachPortrait,DFUI.StylePanelTitle=noop,noop,noop
    DFUI.CreateRedButton=function() return CreateFrame("Button",nil,BankFrame) end
    function DFUI.Inventory:External() return false end
    local filled,locked=false,false
    if arg[3] then dofile(arg[3]) else
        function BankFrameItemButton_OnUpdate()
            this.hasItem=filled and 1 or nil
            this.locked=locked
        end
    end
    strsub=string.sub
    GameTooltip=CreateFrame()
    function GameTooltip:IsOwned() return false end
    function GetInventoryItemTexture() if filled then return "item" end end
    function GetInventorySlotInfo() return 5,"placeholder" end
    function GetInventoryItemCount() return 1 end
    function GetNumBankSlots() return 1 end
    function IsInventoryItemLocked() return locked end
    SetItemButtonCount=noop
    function SetItemButtonDesaturated(btn,state) btn.locked=state end
    for _,prefix in ipairs({"Item","Bag"}) do
        local key="BankFrame"..prefix.."1"
        local b=CreateFrame("Button",key,BankFrame)
        b.isBag=prefix=="Bag" and 1 or nil
        b:SetID(b.isBag and 5 or 1)
        function b:GetInventorySlot() return self.id end
        b.normal=b:CreateTexture()
        function b:GetNormalTexture() return self.normal end
        b.icon=CreateFrame("Texture",key.."IconTexture",b)
    end
    run("Bank")
    for _,btn in ipairs({BankFrameItem1,BankFrameBag1}) do
        this=btn
        filled,locked=true,true
        BankFrameItemButton_OnUpdate()
        btn.normal:Hide() btn.normal:Show()
        assert(btn.locked and btn.normal:GetAlpha()==0 and btn.dfuiBankTrim:IsShown() and btn.icon.uv[1]==4/64)
        BankFrameItemButton_OnUpdate()
        filled,locked=false,false
        BankFrameItemButton_OnUpdate()
        assert(not btn.locked and btn.normal:GetAlpha()==1 and btn.dfuiBankTrim.hidden and btn.icon.uv[2]==1)
        if arg[3] and btn.isBag then assert(btn.icon.texture=="placeholder" and btn.icon:IsShown()) end
    end
    log("PASS: bank normal rim, bag placeholder, repeated occupied refresh, lock and clear")
end
