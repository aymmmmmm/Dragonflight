-- Run from the addon root with Lua 5.0.3. No access to real WTF files.
local log=print
function noop() end
local frames={}
local loading
function CreateFrame(_,name)
    local f={_scripts={},_name=name,source=loading}
    table.insert(frames,f)
    function f:RegisterEvent(k) self[k]=true end
    function f:UnregisterEvent(k) self[k]=nil end
    function f:SetScript(k,v) self._scripts[k]=v end
    function f:GetScript(k) return self._scripts[k] end
    function f:GetName() return self._name end
    function f:CreateTexture() return CreateFrame() end
    function f:CreateFontString(name,_,template)
        local fs=CreateFrame("FontString",name)
        fs._needsFont=template==nil or template==""
        function fs:SetFont(p,s,fl) if p~=nil and s~=nil then self._needsFont=false end; self._font,self._size,self._flags=p,s,fl end
        function fs:SetFontObject(o) if o~=nil then self._needsFont=false end end
        function fs:GetFont() return self._font,self._size,self._flags end
        function fs:SetText(s)
            if self._needsFont then error("<unnamed>:SetText(): Font not set",2) end
            self.text=s
        end
        return fs
    end
    if name then _G[name]=f end
    return setmetatable(f,{__index=function(t,k)
        if string.find(k,"^[A-Z]") and k~="Arrow" and k~="PWBtoggleButton" and k~="PWB_Panel" then return noop end
    end})
end
UIParent=CreateFrame()
GameFontNormal={GetFont=function() return "Fonts/FRIZQT__.TTF",12,"" end}
WorldFrame=CreateFrame()
DEFAULT_CHAT_FRAME=CreateFrame()
local locale=(arg and arg[1]) or "zhCN"
GetLocale=function() return locale end
UnitName=function(unit) return unit end
UnitClass=function() return "法师","MAGE" end
UnitFactionGroup=function() return "Alliance" end
UnitRace=function() return "人类","Human" end
GetTime=function() return 10 end
IsAddOnLoaded=noop
GetAddOnMetadata=function() return "test" end
getglobal=function(s) return _G[s] end
setglobal=function(s,v) _G[s]=v end
tinsert=table.insert
tremove=table.remove
getn=table.getn
format=string.format
strfind=string.find
strlower=string.lower
floor=math.floor
mod=math.mod
SlashCmdList={}
RAID_CLASS_COLORS={MAGE={r=1,g=1,b=1}}
StaticPopupDialogs={}
seterrorhandler=noop
geterrorhandler=function() return noop end
GetBuildInfo=function() return "1.12.1","5875" end
GetRealmName=function() return "test" end
GetCVar=function() return "1" end
UnitLevel=function() return 60 end
UnitExists=noop
UISpecialFrames={}
for line in io.lines(DFUI_TEST_TOC or "Dragonflight.toc") do
    if string.find(line,"%.lua$") and not string.find(line,"^#") then loading=string.gsub(line,"\\","/") dofile(loading) end
end
local N=DFUI.Tweaks
assert(table.getn(N.sources)==61)
for id,src in ipairs(N.sources) do
    assert(DFUI.defaults[src[3]] and DFUI.defaults[src[3]][src[4]],"missing "..id)
end
do
    local n,total=0,0
    for line in io.lines("docs/native-acceptance.md") do
        local _,_,id,keys=string.find(line,"^| (%d%d) | %u | `([^`]+)`")
        if id then
            n=n+1
            local src=N.sources[n]
            assert(tonumber(id)==n and strfind(keys,src[3].."."..src[4],1,true)==1,id)
            for m,k in string.gfind(keys,"(%w+)%.(%w+)") do
                local def=DFUI.defaults[m] and DFUI.defaults[m][k]
                assert(def and def[1]~=nil,m.."."..k)
                if m=="Assist" then assert(DFUI.Assist.modules[k],k)
                elseif k~="enabled" and m~="SuperWoW" then
                    assert(table.getn(def)>1 and def[2] and def[7],m.."."..k)
                end
                total=total+1
            end
        end
    end
    assert(n==61)
    log("PASS: "..n.." checklist rows and "..total.." primary/secondary setting references")
end
DFUI:InitTempDB()
do
    local old={enabled=true,masterOn=false,autoQuestAccept=false}
    for k,m in pairs(DFUI.Assist.modules) do
        assert(m.default==DFUI.defaults.Assist[k][1],"assist default mismatch "..k)
        old[k]=true
    end
    old.autoAttack=false
    local copy=N:Candidate({data={Assist=old},rows={}}).Assist
    assert(copy.assistMigrated and not old.assistMigrated)
    for k,v in pairs(old) do assert(copy[k]==v,"legacy assist reset "..k) end
    DFUI.Assist.FirstRun(old)
    assert(old.autoStand and old.uiAttackBar and not old.autoAttack and not old.masterOn)
end
local defaultOn={[1]=false,[6]=true,[7]=true,[8]=false,[9]=true,[10]=true,[11]=true,[13]=true,[14]=true,[16]=true,[18]=true,[19]=true,[20]=true,[23]=false,[24]=false,[25]=true,[27]=true,[29]=true,[33]=true,[34]=true,[36]=true,[37]=false,[40]=true,[42]=true,[43]=false,[44]=true,[45]=true,[46]=false,[47]=false,[48]=false,[50]=true,[51]=false,[52]=true,[53]=true,[54]=true,[55]=true,[56]=true,[57]=true,[58]=false,[59]=true,[60]=true}
for id,want in pairs(defaultOn) do
    local src=N.sources[id]
    assert(DFUI.tempDB[src[3]][src[4]]==want,src[1])
end
-- Keep DFUI defaults for composite features and advanced parameters.
do
    local d=DFUI.tempDB
    for _,id in ipairs({5,15,21,30,35,38,39,41,61}) do
        assert(N.Translate(id,0)==nil and N.Translate(id,1)==nil,N.sources[id][1])
    end
    assert(d.Map.showZoom and not d.Map.showSunMoon and d.Frames.enabled)
    assert(d.Player.enabled and d.Target.enabled and d.Player.textShow and d.Target.textShow and d.Mini.miniTextShow)
    assert(d.Bars.enabled and d.Bars.mainBarBG and d.Bars.showGryphoon and not d.Bars.altGryphoon and d.Micro.enabled)
    local tint,stamp=d.Ui.darkTint,d.Chat.chatTimestampColor
    assert(tint[1]==.3 and tint[2]==.3 and tint[3]==.3 and not tint[4])
    assert(stamp[1]==.41 and stamp[2]==.8 and stamp[3]==.94)
    assert(d.Chat.timestampFormat=="时分" and d.Chat.timestampBrackets=="[]")
    assert(d.WorldMap.markers and d.Bags.bagScale==1.5 and d.Micro.microScale==.85)
    assert(d.Raid.dragon and d.Raid.width==72 and d.Raid.height==36 and d.Raid.rows==5 and d.Raid.scale==1)
    assert(d.Cooldowns.minDuration==1.5)
    log("PASS: DFUI switch defaults, composite mappings and advanced parameters")
end
DFUI:SaveTempDB()
local fresh,err=DFUI:DeserializeProfile(DFUI:SerializeProfile("Default"))
assert(fresh,err)
assert(fresh.Raid.enabled and fresh.Raid.buffs and not fresh.Chat.history and not fresh.Assist.autoSell)
DFUI_PROFILES={} DFUI_TweaksMigration={} DFUI.tempDB={} DFUI_FRAMEPOS={}
log("PASS: fresh defaults, passive switches and automation opt-in")
local old={["Gui-shag"]={shaguSnapshot={["Vendor Values"]=0}}, Items={qualityBorders=false}}
DFUI_PROFILES.Default=old
DFUI:InitTempDB()
assert(old.Raid.dragon==false and old.Raid.powerSize==4 and old.Raid.enabled and old.Raid.hideParty and old.Raid.headers and not old.Raid.partyMode)
assert(not old.Raid.buffs and not old.Raid.dispel,"legacy enhancements must remain dormant")
ShaguTweaks_config={["Vendor Values"]=1,["售卖价格"]=0,["Show Buff Indicators"]=0,["Item Rarity Borders"]=1,
    ["Auto Stance"]=1,["Sell Junk"]=1,overwrites={["raid.rows"]=11,["raid.width"]=80}}
ShaguTweaks={mods={["售卖价格"]={enable=noop}},T={["Vendor Values"]="售卖价格"}}
local plan=N:Preview()
local r={}
for _,row in ipairs(plan.rows) do r[row.label]=row end
assert(r["09 售卖价格"].conflict and not r["09 售卖价格"].chosen and r["09 售卖价格"].value==false)
assert(not r["24 自动切换姿态"].chosen)
local data=N:Candidate(plan)
assert(data.Items.qualityBorders==false and data.Raid.buffs==false)
assert(data.Raid.rows==10 and data.Raid.width==80 and data.Items.sellJunkButton and not data.Assist.autoSell)
assert(not N:Candidate(N:Preview({["Gui-shag"]={shaguSnapshot={["Vendor Values"]=0}}})).Items.vendorPrice)
assert(DFUI_PROFILES.Default==old and ShaguTweaks_config["Vendor Values"]==1)
assert(N:Commit(plan))
local export=DFUI:SerializeProfile("Default")
assert(not strfind(export,"shaguSnapshot"))
local decoded,err=DFUI:DeserializeProfile(export)
assert(decoded,err)
assert(not DFUI:DeserializeProfile(export.."x"))
N.state=DFUI_TweaksMigration.Default
assert(N:Restore())
assert(DFUI_PROFILES.Default["Gui-shag"].shaguSnapshot["Vendor Values"]==0)
log("PASS: 61 settings, migration, isolation, roundtrip, restore")

local mock={}
function mock:call(x,y) return x,nil,y end
local seen
N:After(mock,"call",function(self,x,y) seen=x+y end)
local a,b,c=mock:call(2,3)
assert(a==2 and b==nil and c==3 and seen==5)
local U,C=DFUI_Libs.libunitscan,DFUI_Libs.libcast
local fire=({zhCN="火球术",deDE="Feuerball",esES="Bola de Fuego",frFR="Boule de feu",
    koKR="화염구",ruRU="Огненный шар"})[locale] or "Fireball"
C:Compile("%2$s (%1$s).",1,2,"start")
C:Compile("打断%s的%s。",1,2,"stop")
C:Log(fire.." (甲).")
assert(C:Get(nil,"甲").estimated)
C:Log("打断甲的"..fire.."。")
assert(not C:Get(nil,"甲"))
U.names["甲"]=2
C:Log(fire.." (甲).")
assert(not C:Get(nil,"甲"))
SpellInfo=function(id) return "test",nil,"icon" end
C:Event("guid","CHANNEL",1,2000)
C:Event("guid","CAST",2,0)
assert(C:Get("guid","甲").channel)
C:Event("guid","FAIL",1)
assert(not C:Get("guid","甲"))
C:Event("guid","START",1,1000)
GetTime=function() return 12 end
assert(not C:Get("guid","甲"))
log("PASS: wrapper return values, combat log, GUID, overlap, timeout")

local function length(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
local zones=DFUI_Libs.mapTurtle
assert(length(zones)==53)
local rows=0
for _,assets in pairs(zones) do rows=rows+table.getn(assets) end
assert(rows==707)
assert(length(DFUI_Libs.loadVendorTurtle())==18638 and length(DFUI_Libs.loadVendorVanilla())==13803)
local moon=locale=="zhCN" and "月火术" or "Moonfire"
TargetHPText,TargetHPPercText=true,true
DFUI.tempDB.Ui.turtleAdjustments=true
assert(DFUI_Libs.libdebuff:GetDuration(moon,"等级 1")==9)
assert(DFUI_Libs.libdebuff:GetDuration(moon,"等级 2")==18)
TargetHPText=nil
assert(DFUI_Libs.libdebuff:GetDuration(moon,"等级 2")==12)
log("PASS: overlays, prices, client gates, spell ranks")
DFUI.tempDB.Items.sellJunkButton=true
DFUI.tempDB.Assist.autoSell=false
assert(N:On(7),"manual seller must be opted in before login")
DFUI.Inventory.WatchSeller()
local driver
for _,f in ipairs(frames) do
    if rawget(f,'MERCHANT_SHOW') and rawget(f,'MERCHANT_CLOSED') and f:GetScript("OnUpdate") then driver=f end
end
assert(driver and not rawget(driver,"BAG_UPDATE") and not rawget(driver,"MERCHANT_UPDATE"))
local merchantButton
local realButton=DFUI.CreateActionButton
DFUI.CreateActionButton=function(parent,width,text,click,height)
    assert(parent==MerchantFrame and width==105 and text=="出售灰色物品" and height==22)
    merchantButton=CreateFrame()
    function merchantButton:SetPoint(point,target) self.anchor=target end
    merchantButton:SetScript("OnClick",click)
    function merchantButton:SetEnabledDF(on) self.dimmed=not on end
    function merchantButton:Show() self.visible=true end
    function merchantButton:Hide()
        self.visible=false
        if self:GetScript("OnHide") then self:GetScript("OnHide")() end
    end
    function merchantButton:Enable() self.enabled=true end
    function merchantButton:Disable() self.enabled=false end
    return merchantButton
end
MerchantFrame={selectedTab=1,IsVisible=function() return true end,GetFrameLevel=function() return 1 end}
MerchantFrame_Update=noop
CursorHasItem=noop
local item="|cff9d9d9d|Hitem:25:0:0:0|h[test]|h|r"
local slot,locked,sold=item,false,0
function GetContainerItemInfo() return "icon",2,locked,0 end
function GetContainerItemLink() return slot end
function GetContainerNumSlots(id) if id==0 then return 1 else return 0 end end
function UseContainerItem() sold=sold+1 end
local summary,oldMessage={},DFUI.Inventory.Message
function DFUI.Inventory:Message(msg) table.insert(summary,msg) end
event="MERCHANT_SHOW"
driver:GetScript("OnEvent")()
assert(rawget(driver,"BAG_UPDATE") and rawget(driver,"MERCHANT_UPDATE"))
local click=merchantButton:GetScript("OnClick")
assert(merchantButton.help.heading=="出售灰色物品")
do
    assert(merchantButton.anchor==MerchantFrame)
    local oldBg,oldPack=DFUI_MerchantBg,DFUI.Inventory.pack
    local oldHud,oldOne,oldTwo=MainMenuBarBackpackButton,ContainerFrame1,ContainerFrame2
    local function bag(id,top)
        local f=CreateFrame()
        function f:GetID() return id end
        function f:GetTop() return top end
        function f:IsShown() return self.shown end
        function f:Show()
            self.shown=true
            local fn=self:GetScript("OnShow")
            if fn then fn() end
        end
        function f:Hide()
            self.shown=false
            local fn=self:GetScript("OnHide")
            if fn then fn() end
        end
        return f
    end
    local pack=bag()
    DFUI_MerchantBg,DFUI.Inventory.pack={},pack
    MainMenuBarBackpackButton,ContainerFrame1,ContainerFrame2=CreateFrame(),bag(0,250),bag(3,490)
    pack:Show()
    event="MERCHANT_UPDATE"
    driver:GetScript("OnEvent")()
    assert(merchantButton.anchor==pack and sold==0)
    -- Opening and closing windows alone does not deliver BAG_UPDATE.
    pack:Hide()
    assert(merchantButton.anchor==MainMenuBarBackpackButton,"seller left on closed pack")
    event="BAG_UPDATE"
    driver:GetScript("OnEvent")()
    local slots=GetContainerNumSlots
    GetContainerNumSlots=function() error("anchor change scanned inventory") end
    pack:Show()
    assert(merchantButton.anchor==pack,"seller did not follow reopened pack")
    pack:Hide()
    ContainerFrame1:Show()
    assert(merchantButton.anchor==ContainerFrame1)
    ContainerFrame2:Show()
    assert(merchantButton.anchor==ContainerFrame2)
    ContainerFrame2:Hide()
    assert(merchantButton.anchor==ContainerFrame1)
    ContainerFrame1:Hide()
    assert(merchantButton.anchor==MainMenuBarBackpackButton and sold==0)
    GetContainerNumSlots=slots
    MerchantFrame.selectedTab=2
    event="MERCHANT_UPDATE"
    driver:GetScript("OnEvent")()
    pack:Show()
    assert(not merchantButton.visible and sold==0)
    MerchantFrame.selectedTab=1
    driver:GetScript("OnEvent")()
    assert(merchantButton.visible and merchantButton.anchor==pack)
    event="MERCHANT_CLOSED"
    driver:GetScript("OnEvent")()
    pack:Hide()
    assert(not merchantButton.visible and sold==0)
    MainMenuBarBackpackButton,ContainerFrame1,ContainerFrame2=oldHud,oldOne,oldTwo
    DFUI_MerchantBg,DFUI.Inventory.pack=oldBg,oldPack
    event="MERCHANT_SHOW"
    driver:GetScript("OnEvent")()
    assert(merchantButton.anchor==MerchantFrame and sold==0)
    log("PASS: seller follows bag visibility without scans or sales")
end
function merchantButton.help:Hide() self.hidden=true end
function merchantButton.help:Show() self.hidden=false end
local tick=driver:GetScript("OnUpdate")
arg1=.2
tick()
assert(sold==0)
click() slot="other" tick()
slot=item click() locked=true tick()
locked=false click() event="MERCHANT_CLOSED" driver:GetScript("OnEvent")() tick()
assert(sold==0)
event="MERCHANT_SHOW" driver:GetScript("OnEvent")()
assert(table.getn(summary)==0)
click() click() arg1=.1 tick() assert(sold==0)
tick() tick() assert(sold==1)
assert(table.getn(summary)==1 and string.find(summary[1],"1 组",1,true),"missing vendor summary")
assert(string.find(summary[1],DFUI.Inventory:VendorMoney(2*DFUI.Inventory:VendorValue(25)),1,true))
DFUI.Inventory.Message=oldMessage
arg1=.2
click()
MerchantFrame.selectedTab=2
tick()
assert(sold==1,"merchant sale continued on buyback tab")
assert(rawget(driver,"MERCHANT_UPDATE"))
event="MERCHANT_UPDATE" driver:GetScript("OnEvent")()
assert(not merchantButton.visible and merchantButton.help.hidden)
MerchantFrame.selectedTab=1
slot=nil driver:GetScript("OnEvent")()
assert(merchantButton.visible and not merchantButton.enabled and merchantButton.dimmed)
assert(not merchantButton.help.hidden and merchantButton.help.heading=="暂无可售灰色物品")
slot=item driver:GetScript("OnEvent")()
assert(merchantButton.enabled and not merchantButton.dimmed)
do
    local oldSplit,oldCursor=StackSplitFrame,CursorHasItem
    local busy=true
    StackSplitFrame={IsShown=function() return busy end}
    click() tick()
    busy=false
    tick()
    assert(sold==1,"queued sale consumed an item while splitting")
    click()
    DFUI.Inventory.equipping=true
    tick()
    DFUI.Inventory.equipping=nil
    assert(sold==1,"queued sale overlapped an equipment change")
    click()
    CursorHasItem=function() return true end
    tick()
    StackSplitFrame,CursorHasItem=oldSplit,oldCursor
    tick()
    assert(sold==1 and merchantButton.enabled)
end
do
    -- Tooltip and price lookups can synchronously call a third-party hook.
    -- A sale must still refer to this visit and to the original item.
    local inv,attempts=DFUI.Inventory,0
    local use,slots,visible=UseContainerItem,GetContainerNumSlots,MerchantFrame.IsVisible
    local price,report=inv.VendorValue,DFUI.ReportError
    local failures={}
    local function check(ok,msg) if not ok then table.insert(failures,msg) end end
    UseContainerItem=function() attempts=attempts+1 end
    local function changed(what,change)
        click()
        inv.VendorValue=function(self,id)
            inv.VendorValue=price
            change()
            return price(self,id)
        end
        tick()
        check(inv.VendorValue==price and attempts==0,what)
        inv.VendorValue,slot,MerchantFrame.IsVisible,attempts=price,item,visible,0
        event="MERCHANT_SHOW"
        driver:GetScript("OnEvent")()
    end
    changed("used a replaced item",function() slot="other" end)
    changed("used item outside merchant",function() MerchantFrame.IsVisible=noop end)
    changed("used item after merchant closed",function()
        event="MERCHANT_CLOSED"
        driver:GetScript("OnEvent")()
        event="MERCHANT_SHOW"
        driver:GetScript("OnEvent")()
    end)
    local errors=0
    DFUI.ReportError=function(self,context,err)
        if string.find(tostring(err),"injected sale",1,true) then errors=errors+1
        else report(self,context,err) end
    end
    GetContainerNumSlots=function(id) if id==0 then return 2 end return 0 end
    UseContainerItem=function()
        attempts=attempts+1
        if attempts==1 then error("injected sale") end
    end
    click()
    local ok=pcall(tick)
    tick()
    check(ok and errors==1 and attempts==1,"sale queue survived a failed submit")
    GetContainerNumSlots,UseContainerItem,DFUI.ReportError=slots,use,report
    event="MERCHANT_SHOW" driver:GetScript("OnEvent")()
    assert(not failures[1],table.concat(failures,", "))
    log("PASS: vendor re-entry, final item check and submit failure")
end
click() assert(not merchantButton.enabled and merchantButton.dimmed and merchantButton.help.heading=="正在提交出售")
MerchantFrame.selectedTab=2 driver:GetScript("OnEvent")()
MerchantFrame.selectedTab=1 driver:GetScript("OnEvent")()
tick() assert(sold==1 and merchantButton.enabled)
do
    local prior=DFUI.tempDB.Assist.masterOn
    DFUI:SetTempDB("Assist","masterOn",true)
    click()
    DFUI:SetTempDBNoCallback("Items","sellJunkButton",false)
    tick()
    assert(sold==1 and not merchantButton.visible and not rawget(driver,"MERCHANT_SHOW")
        and not rawget(driver,"BAG_UPDATE") and not rawget(driver,"PLAYER_LEAVING_WORLD"))
    DFUI:SetTempDB("Assist","autoSell",true)
    tick()
    assert(rawget(driver,"MERCHANT_SHOW") and sold==1,"opt-in while merchant open must not sell")
    DFUI:SetTempDB("Items","sellJunkButton",true)
    DFUI:SetTempDB("Assist","autoSell",false)
    assert(rawget(driver,"MERCHANT_SHOW") and merchantButton.visible and merchantButton.enabled)
    DFUI:SetTempDB("Assist","masterOn",prior)
    log("PASS: seller opt-in, shared listener and mid-visit cancellation")
end
do
    local inv=DFUI.Inventory
    local ready,owner=inv.ready,inv.owner
    inv.ready,inv.owner=true,{protected={}}
    local price=inv.VendorValue
    inv.VendorValue=function() return nil end
    click() tick()
    inv.VendorValue=function() return 0 end
    click() tick()
    inv.VendorValue=price
    click()
    inv.owner.saleExcluded={[0]=true}
    tick() click() tick()
    assert(sold==1,"unknown price, no value, or protected bag entered sale")
    assert(inv:Protected(item,0) and not inv:Protected(item,1))
    inv.owner.saleExcluded[0]=nil
    log("PASS: no sale for unknown value or excluded bag, including after queueing")
    click()
    inv.owner.protected["25"]=true
    tick()
    click() tick()
    assert(sold==1,"protection must apply both before and after queueing a sale")
    -- A fresh login with a different window owner still has the saved protection list.
    local db,external,bags=DFUI_InventoryDB,Bagshui,DFUI.tempDB.Bags.enabled
    local assist=DFUI.tempDB.Assist
    local enabled,master,auto=assist.enabled,assist.masterOn,assist.autoSell
    assist.enabled,assist.masterOn=true,true
    DFUI_InventoryDB={[inv:CharacterKey()]=inv.owner}
    inv.ready,inv.owner=nil,nil
    for _,thirdParty in ipairs({false,true}) do
        Bagshui=thirdParty
        DFUI.tempDB.Bags.enabled=thirdParty
        for _,automatic in ipairs({false,true}) do
            event="MERCHANT_CLOSED" driver:GetScript("OnEvent")()
            assist.autoSell=automatic
            event="MERCHANT_SHOW" driver:GetScript("OnEvent")()
            if not automatic then click() end
            tick()
            assert(sold==1,"seller ignored a saved protection flag without the DFUI window")
        end
    end
    assert(not inv:Protected("item:26:0:0:0"))
    DFUI_InventoryDB[inv:CharacterKey()]={saleExcluded={[0]=true}}
    for _,automatic in ipairs({false,true}) do
        event="MERCHANT_CLOSED" driver:GetScript("OnEvent")()
        assist.autoSell=automatic
        event="MERCHANT_SHOW" driver:GetScript("OnEvent")()
        if not automatic then click() end
        tick()
        assert(sold==1 and inv:Protected(item,0),"inactive DFUI ignored saved bag sale exclusion")
    end
    event="MERCHANT_CLOSED" driver:GetScript("OnEvent")()
    DFUI_InventoryDB,Bagshui,DFUI.tempDB.Bags.enabled=db,external,bags
    assist.enabled,assist.masterOn,assist.autoSell=enabled,master,auto
    inv.ready,inv.owner=ready,owner
    -- The later buyback scenario continues the original open merchant session.
    event="MERCHANT_SHOW" driver:GetScript("OnEvent")()
    event="MERCHANT_UPDATE"
    log("PASS: saved protection for manual and automated sales with Bags disabled or Bagshui active")
    log("PASS: inventory protection before sale and after queueing")
end
log("PASS: merchant queue, replacement, lock, close, duplicate click, throttling, buyback cancellation and empty bags")

N.external={}
DFUI.tempDB.Chat.richLinks=true
local raw="{CLINK:ff123456:123:0:0:0:物品}"
local rich=N.Chat:Transform(raw,{})
assert(rich=="|cff123456|Hitem:123:0:0:0|h[物品]|h|r",rich)
assert(N.Chat:Transform(rich,{})==rich)
assert(N.Chat:Transform("{CLINK:bad}",{})=="{CLINK:bad}")
local times=0
function time() return 100 end
DFUI.tempDB.Chat.history=true
DFUI_ChatHistory={}
N.Chat.ready=true
local function output() times=times+1 end
for i=1,31 do N.Chat:Display(output,1,{},{},"line"..i) end
N.Chat:Display(output,1,{},{},"replay",nil,nil,nil,nil,nil,50)
assert(times==32 and table.getn(DFUI_ChatHistory[1])==30 and DFUI_ChatHistory[1][1].text=="line2")
DFUI_ChatHistory[2]="broken"
N.Chat:Display(output,2,{},{},"new")
assert(times==33 and DFUI_ChatHistory[2][1].text=="new" and table.getn(DFUI_ChatHistory[1])==30)
DFUI_ChatHistory[3]={n=-5}
N.Chat:Display(output,3,{},{},"bounded")
assert(times==34 and DFUI_ChatHistory[3][1].text=="bounded")
assert(N.ParseUse("药剂 42")=="name" and N.ParseUse("2 14")=="bag" and N.ParseUse("13")=="inventory")
local spell,rank=N.Actions:Parse("/cast 错误\n#showtooltip 火球术(等级 1)")
assert(spell=="火球术" and rank=="等级 1")
assert(N.Actions:Parse("/run --showtooltip 闪现术")=="闪现术")
log("PASS: link parsing, history cap, replay, macro hints and item arguments")

DFUI.CreateActionButton=realButton
local lib=DFUI_Libs.libpredict
local wakes=0
lib.OnHealAdded=function() wakes=wakes+1 end
function UnitIsDeadOrGhost() return true end
lib:Ress("healer","raid1")
assert(lib:HasAny() and lib:UnitHasIncomingResurrection("raid1") and wakes==1)
lib:RessStop("healer")
lib:Sweep()
assert(not lib:HasAny() and wakes==2)
lib:Ress("healer","raid1")
GetTime=function() return 26 end
lib:Sweep()
assert(not lib:HasAny())
log("PASS: resurrection-only wakeup, cancel, expiry")

-- Minimal FrameXML surface, exercising the actual grid, callbacks and native
-- login handlers. Not a substitute for in-client frame geometry or events.
ShaguTweaks,ShaguTweaks_config=nil,nil
local previousCreate=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=previousCreate(kind,name)
    f.shown=true
    function f:Hide() self.shown=false end
    function f:Show() self.shown=true end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:SetWidth(w) self.w=w end
    function f:SetHeight(h) self.h=h end
    function f:GetHeight() return self.h or 20 end
    function f:GetWidth() return self.w or 60 end
    function f:GetFrameLevel() return 1 end
    function f:GetEffectiveScale() return 1 end
    function f:GetScale() return 1 end
    function f:GetAlpha() return 1 end
    function f:GetNumPoints() return 0 end
    function f:SetText(s) self.text=s end
    function f:GetText() return self.text end
    function f:SetPoint(...) self.point=arg end
    function f:GetName() return name end
    if template=="UIPanelButtonTemplate" then
        f.GetNormalTexture=function() return CreateFrame() end
        f.GetPushedTexture=f.GetNormalTexture
        f.GetHighlightTexture=f.GetNormalTexture
    end
    if template=="UICheckButtonTemplate" and name then _G[name.."Text"]=CreateFrame() end
    return f
end
UIParent=CreateFrame()
local names={}
local size=40
local party=4
function GetNumRaidMembers() return size end
function GetNumPartyMembers() return party end
function GetRaidRosterInfo(i) return names["raid"..i],nil,math.ceil(i/5) end
function UnitName(u) return names[u] end
function UnitExists(u) return names[u]~=nil,names[u] end
UnitIsPlayer=UnitExists
UnitIsDeadOrGhost=noop
UnitIsConnected=UnitExists
UnitIsUnit=function(a,b) return names[a]==names[b] end
UnitHealthMax=function() return 1000 end
UnitHealth=function() return 500 end
UnitManaMax=UnitHealthMax
UnitMana=UnitHealth
UnitPowerType=function() return 0 end
UnitBuff=noop
UnitDebuff=noop
UnitCanAttack=noop
CheckInteractDistance=noop
function UnitLevel() return 60 end
function PartyMemberFrame_UpdateMember()
    local id=this:GetID()
    assert(id and id>=1 and id<=4 and this==_G["PartyMemberFrame"..id],"Usage: GetPartyMember(1-4)")
    this:Show()
end
for i=1,40 do names["raid"..i]="A"..i end
names.player="player"
for i=1,4 do
    names["party"..i]="P"..i
    local f=CreateFrame("Frame","PartyMemberFrame"..i)
    f.slot=i
    function f:GetID() return self.slot end
end
GameTooltip=CreateFrame()
PlayerFrame=CreateFrame()
TargetFrame=CreateFrame()
ChatFrameEditBox=CreateFrame()
ChatTypeInfo={WHISPER={sticky=0}}
ActionButton1=CreateFrame()
ActionButton1Icon=CreateFrame()
function ActionButton1Icon:SetTexture(v) self.icon=v end
function ActionButton1Icon:GetTexture() return self.icon end
DFUI.tempDB.Bars.enabled=true
NUM_CHAT_WINDOWS=1
ChatFrame1=CreateFrame()
function ChatFrame1:AddMessage(text) self.output=text return 123 end
function SetItemRef(link) return link end
GetNumSpellTabs=function() return 0 end
GetMacroInfo=noop
GetUnitPosition=noop
WorldMapFrame=CreateFrame()
WorldMapButton=CreateFrame()
WorldMapDetailFrame=CreateFrame()
UIPanelWindows={}
GetMapInfo=function() return "Durotar" end
GetNumMapOverlays=function() return 0 end
GetMapOverlayInfo=noop
ChatFrame1Tab=CreateFrame()
ChatFrameMenuButton=CreateFrame()
ChatFrameChannelButton=CreateFrame()
ChatFrameEditBoxLeft=CreateFrame()
ChatFrameEditBoxRight=CreateFrame()
ChatFrameEditBoxMid=CreateFrame()
local normalClicks,searches,sent=0,0,0
function ContainerFrameItemButton_OnClick() normalClicks=normalClicks+1 end
function RunMacro() SendChatMessage("#showtooltip Fireball") end
function SendChatMessage() sent=sent+1 end
GameTooltip._name="GameTooltip"
function GameTooltip:GetName() return self._name end
GameTooltipTextLeft1=CreateFrame()
GameTooltipTextLeft1:SetText("test")
GameTooltip.lines=1
function GameTooltip:NumLines() return self.lines end
function GameTooltip:SetBagItem() return 7,nil,9 end
function GameTooltip:AddDoubleLine(label,text)
    self.lines=self.lines+1
    local line=CreateFrame(nil,"GameTooltipTextLeft"..self.lines)
    line:SetText(label)
    self.last=text
end
function GameTooltip:AddLine(text) self:AddDoubleLine(text) end
DFUI.tempDB.Items.vendorPrice=true
DFUI.tempDB.Items.bagRightClick=true
-- The native bar reuse fixture below exercises the opt-in basic renderer.
DFUI.tempDB.Nameplates.renderMode="basic"
DFUI.tempDB.Nameplates.matchScale=true
DFUI.tempDB.Nameplates.castbar=true
local function runModule(key)
    loading=key
    local fn=DFUI.modules[key].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
assert(DFUI.tempDB.Raid.enabled and DFUI.tempDB.Raid.hideParty and not DFUI.tempDB.Raid.partyMode)
DFUI.tempDB.Raid.prediction=true
DFUI.tempDB.TargetCast.enabled=true
DFUI.tempDB.WorldMap.windowed=true
DFUI.tempDB.WorldMap.reveal=true
DFUI.tempDB.MacroTools.commands=true
DFUI.tempDB.Chat.history=false
DFUI.tempDB.Chat.shortcuts=true
DFUI.tempDB.Chat.outline=false
runModule("Raid")
runModule("TargetCast")
runModule("HealPredict")
runModule("Nameplates")
runModule("Items")
runModule("MacroTools")
runModule("Chat")
event="PLAYER_LOGIN"
local loginCount=0
for _,f in ipairs(frames) do
    local key=f.source
    if rawget(f,'PLAYER_LOGIN') and key and (DFUI.modules[key] or key=="modules/ui/nativecolors.lua"
        or key=="modules/bars/actioninfo.lua" or key=="libs/libcast.lua" or key=="modules/bags/prices.lua"
        or key=="modules/chat/native.lua" or key=="modules/assist/sell.lua" or key=="core/compat.lua") then
        loading=key
        f:GetScript("OnEvent")()
        loginCount=loginCount+1
    end
end
assert(loginCount>=10,loginCount)
do
    local before=sold
    click()
    MerchantFrame.selectedTab=2
    MerchantFrame_Update()
    assert(not merchantButton.visible)
    MerchantFrame.selectedTab=1
    MerchantFrame_Update()
    arg1=.2 tick()
    assert(merchantButton.visible and sold==before,"quick return from buyback resumed sale")
    event="MERCHANT_CLOSED" driver:GetScript("OnEvent")()
    assert(not rawget(driver,"BAG_UPDATE") and not rawget(driver,"MERCHANT_UPDATE"))
    log("PASS: merchant tab hook cancels pending queue before the next tick")
end
local R=DFUI.Raid
R:Layout()
assert(length(R.units)==40 and R:Valid(R.cells[1]) and DFUI.raidHidesParty)
assert(not PartyMemberFrame1:IsShown())
do
    local function verifyPress()
        -- Exercise a roster slot whose member changes at a fixed index.
        local groupOrder=DFUI.tempDB.Raid.groupSortBy
        DFUI.tempDB.Raid.groupSortBy="团队名单"
        local cell=R.cells[1]
        local oldThis,oldKey,oldClique,oldDB=this,arg1,Clique,DFUI.tempDB.Raid.clique
        local old={}
        local hit,spell,item,who
        local function capture(kind)
            return function(u) assert(not hit,"duplicate dispatch") hit,who=kind,u end
        end
        local overrides={
            TargetUnit=capture("target"),SpellTargetUnit=capture("spell"),SpellStopTargeting=capture("stop"),
            DropItemOnUnit=capture("item"),SpellIsTargeting=function() return spell end,
            CursorHasItem=function() return item end,HideDropDownMenu=noop,
            ToggleDropDownMenu=function() capture("menu")(R.menu.unit) end
        }
        for k,v in pairs(overrides) do old[k]=_G[k] _G[k]=v end
        local function send(script,key)
            this,arg1=cell,key
            local fn=cell:GetScript(script)
            if fn then fn() end
        end
        local function swap()
            names.raid1,names.raid2=names.raid2,names.raid1
            R:Layout()
        end
        for _,kind in ipairs({"target","spell","item","menu","clique","stop"}) do
            local key=kind=="clique" and "Button4" or (kind=="menu" or kind=="stop") and "RightButton" or "LeftButton"
            spell,item=kind=="spell" or kind=="stop",kind=="item"
            DFUI.tempDB.Raid.clique=kind=="clique"
            Clique={OnClick=function(_,button,u) assert(button==key) capture("clique")(u) return true end}
            R:Layout()
            send("OnMouseDown",key)
            swap()
            send("OnClick",key)
            assert(hit==(kind=="stop" and "stop" or nil),"recycled cell dispatched "..kind)
            hit=nil
            send("OnMouseDown",key) send("OnClick",key)
            assert(hit==kind and (kind=="stop" or who==cell.unit),"fresh press failed "..kind)
            hit=nil
            swap()
        end
        spell,item=false,false
        local key="LeftButton"
        send("OnMouseDown",key)
        R:SetEditorMuted(true)
        send("OnEnter",key) send("OnClick",key)
        assert(not R.hover and not hit,"hidden grid accepted input")
        R:SetEditorMuted(false)
        send("OnMouseDown",key)
        R:SetEditorMuted(true) R:SetEditorMuted(false)
        send("OnClick",key)
        assert(not hit,"old press survived preview")
        R:SetEditorMuted(true)
        names.raid1,names.raid2=names.raid2,names.raid1
        R.RequestLayout()
        R:SetEditorMuted(false)
        assert(R:Valid(cell) and cell.member==names.raid1,"old roster exposed before next tick")
        swap()
        send("OnMouseDown",key)
        send("OnMouseDown","RightButton")
        swap()
        send("OnClick","RightButton") send("OnClick",key)
        assert(not hit,"second mouse button overwrote previous press")
        swap()
        local exists=UnitExists
        UnitExists=function(u) return names[u]~=nil end
        R:Layout()
        send("OnMouseDown",key) swap() send("OnClick",key)
        assert(not hit,"missing GUID allowed a different member")
        send("OnMouseDown",key) send("OnClick",key)
        assert(hit=="target")
        hit=nil
        UnitExists=exists
        swap()
        send("OnMouseDown",key)
        UnitExists=function(u) return true,"another-guid" end
        R:Layout()
        send("OnClick",key)
        assert(not hit,"same name but different GUID")
        UnitExists=exists
        for k in pairs(overrides) do _G[k]=old[k] end
        this,arg1,Clique,DFUI.tempDB.Raid.clique=oldThis,oldKey,oldClique,oldDB
        DFUI.tempDB.Raid.groupSortBy=groupOrder
        R:Layout()
        log("PASS: roster change between press and release, targeting, spell, item, menu, Clique, cancel, preview and GUID")
    end
    verifyPress()
end
do
    local function checkSort()
        local original,roster,roles,oldSize,oldParty=DFUI.tempDB.Raid,GetRaidRosterInfo,UnitGroupRolesAssigned,size,party
        local d=N.Clone(original)
        DFUI.tempDB.Raid=d
        assert(d.combineGroups==false and d.sortBy=="职责" and d.groupSortBy=="姓名")
        d.headers,d.compact,d.rows,d.gap,d.smartCenter=true,false,5,2,false
        d.flow,d.prediction,d.healDisplay,d.dispel=N.raidFlows[1],true,"仅数字",true
        local oldNames=names
        names=N.Clone(oldNames)
        size=8
        local sub={2,1,2,1,3,2,1,1}
        local assignment={"HEALER","NONE","MAINTANK","MAINASSIST","DAMAGER","HEALER"}
        for i,v in ipairs({"Zed","Zoey","Bob","Dave","Carl","Amy","Mike","Anna"}) do names["raid"..i]=v end
        GetRaidRosterInfo=function(i)
            return names["raid"..i],nil,sub[i],nil,nil,nil,nil,nil,nil,assignment[i],nil,i==7 and "TANK" or nil
        end
        local function check(expect)
            R:Layout()
            assert(length(R.units)==size)
            for i,id in ipairs(expect) do
                local b=R.cells[i]
                assert(R:Valid(b) and b.unit=="raid"..id and b.member==names[b.unit] and R.units[b.unit]==b,
                    "raid sort "..i.." expected raid"..id.." got "..tostring(b.unit))
            end
        end
        local groups={2,4,7,8,1,3,6,5}
        check({8,4,7,2,6,3,1,5})
        d.groupSortBy="职责"
        check({4,7,8,2,3,6,1,5})
        d.groupSortBy="团队名单"
        check(groups)
        d.groupSortBy="姓名"
        assert(R.headers[3]:IsShown())
        d.combineGroups,d.sortBy=true,"小队"
        check(groups)
        assert(not R.headers[1]:IsShown() and not R.headers[3]:IsShown() and d.headers)
        assert(R.cells[5].point[5]==-4*(d.height+d.gap) and R.cells[6].point[5]==0)
        d.sortBy="职责"
        UnitGroupRolesAssigned=nil
        check({3,4,7,6,1,5,8,2})
        UnitGroupRolesAssigned=function(u) if u=="raid2" then return "TANK" end end
        check({3,4,7,2,6,1,5,8})
        do
            local driver
            for _,f in ipairs(frames) do
                if f.source=="Raid" and rawget(f,"UNIT_COMBAT") then driver=f break end
            end
            local before,ev,unit=this,event,arg1
            local function update(e)
                this,event,arg1=driver,e,nil
                driver:GetScript("OnEvent")()
                this,arg1=driver,.016
                driver:GetScript("OnUpdate")()
            end
            update("RAID_ROSTER_UPDATE")
            assignment[3],assignment[1]=nil,"MAINTANK"
            update("PLAYER_ROLES_ASSIGNED")
            assert(R.cells[1].unit=="raid1")
            assignment[3],assignment[1]="MAINTANK","HEALER"
            update("RAID_ROSTER_UPDATE")
            assert(R.cells[1].unit=="raid3")
            DFUI:SetTempDB("Raid","combineGroups",false)
            DFUI:SetTempDB("Raid","groupSortBy","职责")
            update("RAID_ROSTER_UPDATE")
            assert(R.cells[1].unit=="raid4")
            assignment[8]="MAINTANK"
            update("PLAYER_ROLES_ASSIGNED")
            assert(R.cells[1].unit=="raid8" and R.cells[5].unit=="raid3")
            assignment[8]=nil
            DFUI:SetTempDB("Raid","groupSortBy","姓名")
            this,arg1=driver,.016
            driver:GetScript("OnUpdate")()
            assert(R.cells[1].unit=="raid8" and R.cells[5].unit=="raid6")
            DFUI:SetTempDB("Raid","combineGroups",true)
            DFUI:SetTempDB("Raid","sortBy","姓名")
            this,arg1=driver,.016
            driver:GetScript("OnUpdate")()
            assert(R.cells[1].unit=="raid6")
            this,event,arg1=before,ev,unit
        end
        d.sortBy="姓名"
        local alpha={6,8,3,5,4,7,1,2}
        check(alpha)
        local prev,button,target,spell,cursor,cast=this,arg1,TargetUnit,SpellIsTargeting,CursorHasItem,SpellTargetUnit
        local selected
        TargetUnit=function(u) selected=u end
        SpellIsTargeting,CursorHasItem=noop,noop
        this,arg1=R.cells[1],"LeftButton"
        this:GetScript("OnClick")()
        assert(selected=="raid6")
        names.raid1,names.raid6=names.raid6,names.raid1
        selected=nil
        this:GetScript("OnClick")()
        assert(not selected and not R:Valid(this))
        check({1,8,3,5,4,7,6,2})
        SpellIsTargeting=function() return true end
        SpellTargetUnit=TargetUnit
        this=R.cells[1] this:GetScript("OnClick")()
        assert(selected=="raid1" and this.member=="Amy")
        d.combineGroups=false
        check({8,4,7,2,1,3,6,5})
        selected=nil
        this,arg1=R.cells[5],"LeftButton"
        this:GetScript("OnMouseDown")()
        sub[1]=3
        check({8,4,7,2,3,6,1,5})
        this,arg1=R.cells[5],"LeftButton"
        this:GetScript("OnClick")()
        assert(not selected,"stale press targeted another member after regrouping")
        this=R.cells[7] this:GetScript("OnMouseDown")() this:GetScript("OnClick")()
        assert(selected=="raid1" and this.member=="Amy")
        sub[1]=2
        check({8,4,7,2,1,3,6,5})
        this,arg1,TargetUnit,SpellIsTargeting,CursorHasItem,SpellTargetUnit=prev,button,target,spell,cursor,cast
        local debuff=UnitDebuff
        UnitDebuff=function(u,i) if u=="raid1" and i==1 then return "icon",1,"Curse" end end
        local function verifyTargets()
            R:Predict({UnitGetIncomingHeals=function(_,u) return u=="raid1" and 321 or 0 end},noop)
            for u,b in pairs(R.units) do
                R:Auras(b)
                assert(b.incoming:GetText()==(u=="raid1" and "+321" or ""))
                assert((b.dispel:IsShown() and true or false)==(u=="raid1"))
            end
        end
        verifyTargets()
        d.combineGroups=true check({1,8,3,5,4,7,6,2})
        verifyTargets()
        d.sortBy="小队" check(groups)
        verifyTargets()
        UnitDebuff=debuff
        d.sortBy="姓名"
        for _,flow in ipairs(N.raidFlows) do
            d.flow=flow
            for _,compact in ipairs({false,true}) do
                d.compact=compact
                for _,cap in ipairs({5,10,15,20,25,30,35,40}) do
                    d.rows=cap
                    for _,n in ipairs({2,8,40}) do
                        d.smartCenter=n==8
                        local plan=R:Plan(d,R:SampleGroups(n),compact,true)
                        assert(not next(plan.titles) and table.getn(plan.cells)==n)
                        local seen={}
                        for i,c in ipairs(plan.cells) do
                            assert(c.x>=0 and c.y>=0 and c.x+plan.w<=plan.width and c.y+plan.h<=plan.height)
                            local key=c.x..","..c.y
                            assert(not seen[key] and (i==1 or plan.cells[i-1].member.name<c.member.name))
                            seen[key]=true
                        end
                    end
                end
            end
        end
        d.flow,d.compact,d.rows,d.partyMode,d.pets=N.raidFlows[1],false,10,true,true
        size,party,names.pet=0,4,"Tiger"
        R:Layout()
        assert(R.cells[1].unit=="player" and R.units.pet and R.headers[1]:IsShown() and R.headers[9]:IsShown())
        size,party,names=2,1,N.Clone(oldNames)
        sub[1],sub[2]=1,1
        for _,reversed in ipairs({true,false}) do
            names.raid1,names.raid2=reversed and "Yma" or "Hanli",reversed and "Hanli" or "Yma"
            local info=GetRaidRosterInfo
            GetRaidRosterInfo=function(i) return names["raid"..i],nil,1 end
            UnitGroupRolesAssigned=nil
            d.sortBy="职责"
            check(reversed and {2,1} or {1,2})
            GetRaidRosterInfo=info
            d.sortBy="姓名"
            check(reversed and {2,1} or {1,2})
            assert(R.cells[1].member=="Hanli" and R.cells[2].member=="Yma")
            d.combineGroups=false check(reversed and {2,1} or {1,2})
            assert(R.cells[1].member=="Hanli" and R.cells[2].member=="Yma")
            assert(R.headers[1]:IsShown() and d.sortBy=="姓名")
            d.groupSortBy="团队名单" check({1,2})
            d.groupSortBy="姓名"
            d.combineGroups=true
        end
        do
            -- Same members, different local indices. Preserve sparse subgroup
            -- numbers, full names (including prefixes), slot IDs and geometry.
            d.combineGroups=false
            local list={{8,"Hanli"},{2,"雪山"},{5,"Zoey"},{2,"雪"},{8,"Anna"},{2,"山"},{5,"Amy"},{8,"Yma"}}
            local expected={"山","雪","雪山","Amy","Zoey","Anna","Hanli","Yma"}
            size=table.getn(list)
            local reference={}
            for round=1,2 do
                for i=1,size do
                    local row=list[round==1 and i or size-i+1]
                    sub[i],names["raid"..i]=row[1],row[2]
                end
                R:Layout()
                assert(R.headers[2]:IsShown() and R.headers[5]:IsShown() and R.headers[8]:IsShown() and not R.headers[1]:IsShown())
                local members=R:Roster()
                for _,flow in ipairs(N.raidFlows) do
                    d.flow=flow
                    for _,compact in ipairs({false,true}) do
                        local key=flow..tostring(compact)
                        local plan=R:Plan(d,members,compact,true)
                        for i,c in ipairs(plan.cells) do
                            local b=R.cells[i]
                            assert(b.member==expected[i] and c.member.name==expected[i] and R:Valid(b))
                            assert(b.unit==c.member.unit and c.group==sub[tonumber(string.sub(b.unit,5))])
                            local pos=key.."/"..i
                            local coords=c.x.."/"..c.y.."/"..c.group.."/"..c.slot
                            if round==1 then reference[pos]=coords else assert(reference[pos]==coords) end
                        end
                        d.groupSortBy="团队名单"
                        local originalOrder=R:Plan(d,members,compact,true)
                        assert(originalOrder.cells[1].member.name==(round==1 and "雪山" or "山"))
                        d.groupSortBy="姓名"
                    end
                end
            end
            log("PASS: grouped raid opposite indices, sparse groups, UTF-8, eight flows, compact and roster fallback")
        end
        DFUI.tempDB.Raid,GetRaidRosterInfo,UnitGroupRolesAssigned,size,party,names=original,roster,roles,oldSize,oldParty,oldNames
        R:Layout()
        log("PASS: raid sort, opposite roster indices, role fallback, click, spell, prediction, dispel, pets and 384 flow layouts")
    end
    checkSort()
end
do
    local editor=DFUI.Interaction.editor
    local cell=R.cells[1]
    local previous=DFUI_FRAMEPOS.DFUIPartyGrid
    editor.items={{virtual=true,f=R.raidRoot},{virtual=true,f=R.partyRoot}}
    editor.raid=10
    editor:MuteRoster()
    assert(not R.grid:IsShown() and not R.toggle:IsShown(),"live grid remains shown under editor")
    size=2
    R:Layout()
    R:RangeThreat()
    assert(R.active and R.root:IsShown() and R:Valid(cell) and DFUI.raidHidesParty)
    assert(not R.grid:IsShown() and not R.toggle:IsShown())
    local hp=UnitHealth
    UnitHealth=function() return 123 end
    R:Update(cell)
    assert(cell.hp.val==123)
    UnitHealth=hp
    size=0
    DFUI.tempDB.Raid.partyMode=true
    DFUI_FRAMEPOS.DFUIPartyGrid={point="TOPLEFT",ox=21,oy=-208}
    R:Layout()
    assert(R.root==R.partyRoot and R:Valid(cell) and cell.unit=="player" and not R.grid:IsShown())
    editor:MuteRoster(true)
    assert(R.grid:IsShown() and R.toggle:IsShown())
    editor.raid,editor.party=0,true
    editor:MuteRoster()
    DFUI.tempDB.Raid.collapsed=true
    R:Layout()
    editor:MuteRoster(true)
    assert(not R.grid:IsShown() and R.toggle:IsShown())
    DFUI.tempDB.Raid.collapsed,DFUI.tempDB.Raid.partyMode=false,false
    DFUI_FRAMEPOS.DFUIPartyGrid=previous
    editor.items,editor.party=nil,nil
    size=40 R:Layout()
    log("PASS: live grid hidden through roster, range and root changes, health updates and collapse preserved")
end
do
    local old=DFUI.tempDB.Raid
    local d=N.Clone(old)
    DFUI.tempDB.Raid=d
    d.headers,d.width,d.height,d.rows=true,52,52,5
    local first=R.cells[1]
    for _,flow in ipairs(N.raidFlows) do
        d.flow=flow
        for _,compact in ipairs({true,false}) do
            d.compact=compact
            R:Layout()
            local p=R:Plan(d,R:SampleGroups(40),compact,true)
            assert(R.cells[1]==first and R.root.w==p.width and R.root.h==p.height)
            local rects={}
            local function check(x,y,w,h)
                assert(x>=0 and y>=0 and x+w<=p.width and y+h<=p.height,flow)
                for _,r in ipairs(rects) do
                    assert(x>=r.right or x+w<=r.x or y>=r.bottom or y+h<=r.y,flow)
                end
                table.insert(rects,{x=x,y=y,right=x+w,bottom=y+h})
            end
            for i,c in ipairs(p.cells) do
                local b=R.cells[i]
                assert(c.x==b.point[4] and -c.y==b.point[5] and b.w==p.w and b.h==p.h)
                check(c.x,c.y,p.w,p.h)
            end
            for _,t in pairs(p.titles) do check(t.x,t.y,t.w,t.h) end
        end
    end
    local savedCombat,savedGhost=UnitAffectingCombat,UnitIsGhost
    for _,flow in ipairs(N.raidFlows) do
        d.flow,d.smartCenter,d.rows=flow,true,10
        local small=R:Plan(d,R:SampleGroups(5),false,true)
        local full=R:Plan(d,R:SampleGroups(40),false,true)
        if small.across then
            assert(small.height==full.height and small.dy>0 and small.dx==0)
        else assert(small.width==full.width and small.dx>0 and small.dy==0) end
        assert(full.dx==0 and full.dy==0)
    end
    d.smartCenter,d.rows,d.hidePower=false,5,false
    d.tracking,d.trackSize,d.width=true,10,48
    for _,edge in ipairs(N.raidPowerSides) do
        for _,height in ipairs({12,31,32,33,52,64}) do
            for thickness=2,8 do
                d.powerSide,d.powerSize,d.height=edge,thickness,height
                local p=R:Plan(d,R:SampleGroups(40),false,true)
                assert(p.hw*p.hp+p.mw*p.mh==(p.w-2)*(height-2))
                assert(p.hx+p.hw<=p.mx or p.mx+p.mw<=p.hx or p.hy+p.hp<=p.my or p.my+p.mh<=p.hy)
                assert(p.hx+p.hw<p.w and p.mx+p.mw<p.w and p.hy+p.hp<height and p.my+p.mh<height)
                if height<32 then
                    assert(not p.aura)
                else
                    local previous={}
                    for i=1,8 do
                        local x,y,s=R:WatchPoint(p.aura,i)
                        assert(x>=p.hx and x+s<=p.hx+p.hw and y>=p.hy and y+s<=p.hy+p.hp,
                            "aura overlaps power bar: "..edge.." "..thickness.." slot "..i)
                        for _,other in ipairs(previous) do
                            assert(math.abs(x-other.x)>=s or math.abs(y-other.y)>=s,"overlapping aura slots")
                        end
                        table.insert(previous,{x=x,y=y})
                    end
                end
                R:Layout()
                assert(first.mp:IsShown() and first.mp.point[4]==p.mx and first.mp.point[5]==-p.my)
                assert(first.hp.w==p.hw and first.hp.h==p.hp and first.mp.w==p.mw and first.mp.h==p.mh)
            end
        end
    end
    d.tracking,d.trackSize,d.width=false,old.trackSize,52
    d.height=52
    local sw,pos,dist=SUPERWOW_VERSION,UnitPosition,CheckInteractDistance
    SUPERWOW_VERSION,CheckInteractDistance="test",noop
    d.rangeAlpha=28
    local yards=40
    UnitPosition=function(u) return u=="player" and 0 or yards,0,0 end
    assert(R:RangeAlpha("raid1")==1)
    yards=41
    local a,state=R:RangeAlpha("raid1")
    assert(a==.28 and state=="far")
    R:RangeThreat()
    assert(first.rangeState=="far")
    local connected=UnitIsConnected
    UnitIsConnected=noop
    R:RangeThreat()
    assert(not first.rangeState)
    UnitIsConnected=connected
    local visible=UnitIsVisible
    UnitIsVisible=noop
    a,state=R:RangeAlpha("raid1")
    assert(a==.88 and state=="unknown")
    UnitIsVisible=visible
    UnitPosition=noop
    a,state=R:RangeAlpha("raid1")
    assert(a==.88 and state=="unknown")
    CheckInteractDistance=UnitExists
    assert(R:RangeAlpha("raid1")==1)
    SUPERWOW_VERSION=nil
    R:RangeThreat()
    assert(first.rangeState=="near")
    CheckInteractDistance=noop
    R:RangeThreat()
    assert(first.rangeState=="unknown")
    SUPERWOW_VERSION,UnitPosition,CheckInteractDistance=sw,pos,dist
    log("PASS: centered incomplete raid layouts, 120 power layouts with aura bounds, range transitions and offline recovery")
    UnitAffectingCombat=UnitExists
    d.vertical,d.hidePower,d.combat,d.lowMana,d.deficit=true,true,true,55,55
    R:Layout()
    local hp=first.hp
    assert(first.label:GetText()=="-500" and first.combat:IsShown() and first.low:IsShown() and not first.mp:IsShown())
    hp:EnablePrediction()
    local predictions={UnitGetIncomingHeals=function() return 210 end,UnitHasIncomingResurrection=function(_,u) return UnitExists(u) end}
    d.prediction=true
    for _,mode in ipairs({"条和数字","仅数字","仅条"}) do
        d.healDisplay=mode
        R:Predict(predictions,function(bar) bar:EnablePrediction() end)
        assert(hp.predict:IsShown()==(mode~="仅数字"))
        assert(first.incoming:GetText()==(mode=="仅条" and "" or "+210"))
    end
    hp:SetPrediction(900)
    assert(hp.fill.h==25 and hp.predict.h==25 and hp.predict.point[5]==25)
    R:Combat(first,"WOUND",50)
    UnitIsGhost,UnitIsDeadOrGhost=UnitExists,UnitExists
    R:Update(first)
    local ghostText=GetLocale()=="zhCN" and "灵魂" or DFUI.L("鬼魂")
    assert(first.status=="灵魂" and string.find(first.label:GetText(),ghostText,1,true)
        and not first.combat:IsShown() and not first.low:IsShown())
    assert(not hp.predict:IsShown() and not R.feedback[first] and first.flash:GetText()=="")
    R:Predict(predictions,noop)
    assert(first.incoming:GetText()==DFUI.L("复活中"))
    log("PASS: raid healing bar/text modes, resurrection and reused cells")
    UnitIsDeadOrGhost,UnitAffectingCombat,UnitIsGhost=noop,savedCombat,savedGhost
    d.combat=false
    local oldTip,visible=DFUI_Libs.libtipscan,UnitIsVisible
    local tip={SetUnitBuff=noop,SetUnitDebuff=noop}
    local reads=0
    function tip:GetLine() reads=reads+1 return "恢复" end
    DFUI_Libs.libtipscan={GetScanner=function() return tip end}
    d.tracking,d.trackSpell1,d.trackSpell4,d.trackSpell8=true," 愈合 / 恢复 ","诅咒","回春术"
    d.trackMissing8=true
    d.buffs,d.dispel=true,true
    UnitBuff=function(u,i) if i==1 then return DFUI_Libs.raidBuffs.MAGE[1] end end
    UnitDebuff=function(u,i) if i==1 then return "icon",1,"Curse" end end
    R:Layout()
    R:Auras(first)
    R:Auras(first)
    assert(reads==2 and first.dots[1]:IsShown() and first.dots[4]:IsShown() and first.dots[8]:IsShown())
    assert(first.buffs[1]:IsShown() and first.dispel:IsShown())
    UnitIsVisible=noop
    R:Auras(first)
    assert(not first.dots[8]:IsShown() and not first.dots[1]:IsShown())
    UnitIsVisible=UnitExists
    tip.GetLine=noop
    R:Auras(first)
    assert(not first.dots[8]:IsShown() and first.dots[4]:IsShown())
    UnitBuff,UnitDebuff=noop,noop
    R:Auras(first)
    assert(first.dots[8]:IsShown() and not first.dots[4]:IsShown())
    DFUI_Libs.libtipscan,UnitIsVisible=oldTip,visible
    local prevThis,button,clique,target,spell,cursor=this,arg1,Clique,TargetUnit,SpellIsTargeting,CursorHasItem
    local called,selected=0
    SpellIsTargeting,CursorHasItem=noop,noop
    TargetUnit=function(u) selected=u end
    Clique={OnClick=function(self,key,u)
        assert(self==Clique and key=="LeftButton" and u==first.unit)
        called=called+1
        return called==1
    end}
    size,d.pets,d.partyMode,d.clique=0,true,true,true
    names.pet,names.partypet3="白虎","灰狼"
    R:Layout()
    assert(length(R.units)==7 and R:Valid(R.units.pet) and R:Valid(R.units.partypet3) and not first.dots[8]:IsShown())
    local register=first.RegisterForClicks
    function first:RegisterForClicks(...) self.testClicks=arg end
    d.clickOnDown=true
    R:Layout()
    assert(first.testClicks[1]=="LeftButtonDown" and first.testClicks[5]=="Button5Down")
    d.clickOnDown=false
    R:Layout()
    assert(first.testClicks[1]=="LeftButtonUp" and first.testClicks[5]=="Button5Up")
    first.RegisterForClicks=register
    local pet=R.units.pet
    names.pet="雪豹"
    assert(not R:Valid(pet))
    this,arg1=first,"LeftButton"
    local action=first:GetScript("OnClick")
    do
        local db,sw,over,cast,combat=DFUI_CharacterDB,SUPERWOW_VERSION,SetMouseoverUnit,CastSpellByName,UnitAffectingCombat
        local ctrl,shift,alt,spellName,setting=IsControlKeyDown,IsShiftKeyDown,IsAltKeyDown,GetSpellName,DFUI.GetTempDB
        DFUI_CharacterDB,SUPERWOW_VERSION,SetMouseoverUnit,UnitAffectingCombat={},"test",noop,noop
        IsControlKeyDown,IsShiftKeyDown,IsAltKeyDown=function() return true end,noop,noop
        local casts={}
        CastSpellByName=function(s,u) assert(s=="Heal(Rank 1)") table.insert(casts,u) end
        GetSpellName=function(i) assert(i==2) return "Heal","Rank 1" end
        SlashCmdList.DFUICAST("bind")
        R:BindClick({spellIndex=2,rawName="Heal",spellRank="Rank 1"})
        assert(DFUI_CharacterDB.raidClicks.ctrl)
        action() assert(not casts[1] and called==1)
        action() assert(casts[1]=="player" and not selected)
        GetSpellName=function() return "Other" end
        action() assert(not casts[2] and not selected)
        GetSpellName=function() return "Heal","Rank 1" end
        SUPERWOW_VERSION=nil
        action() assert(not casts[2] and not selected)
        SUPERWOW_VERSION="test"
        DFUI.GetTempDB=function() return true end
        SlashCmdList.DFUICAST("ctrl") assert(not casts[2])
        names.mouseover="Hover"
        SlashCmdList.DFUICAST("ctrl") assert(casts[2]=="mouseover")
        names.mouseover=nil
        do
            local slots,report,plugin=DFUI_CharacterDB.raidClicks,DFUI.ReportError,Clique
            local errors=0
            DFUI.ReportError=function(self,source,err)
                assert(string.find(source,"Raid") and string.find(err,"injected"))
                errors=errors+1
            end
            -- Bad saved clicks must not turn a heal into an ordinary target click.
            for _,broken in ipairs({true,"broken",{ctrl=1},{ctrl=false},{ctrl={index=0,name="Heal",rank="Rank 1"}},
                    {ctrl={index=2,name="Heal",rank={}}}}) do
                DFUI_CharacterDB.raidClicks=broken
                action()
                SlashCmdList.DFUICAST("")
                assert(not casts[3] and not selected)
            end
            DFUI_CharacterDB.raidClicks=slots
            SetMouseoverUnit=true
            action()
            assert(not casts[3] and not selected)
            SetMouseoverUnit=noop
            local original=CastSpellByName
            CastSpellByName=function() error("injected cast") end
            action()
            CastSpellByName=original
            Clique={OnClick=function() error("injected Clique") end}
            action()
            assert(errors==2 and not casts[3] and not selected)
            local member=first.member
            Clique.OnClick=function() first.member="recycled" end
            action()
            assert(not casts[3] and not selected)
            first.member=member
            Clique,DFUI.ReportError=plugin,report
            action()
            assert(casts[3]=="player" and not selected)
        end
        SlashCmdList.DFUICAST("clear ctrl") assert(not DFUI_CharacterDB.raidClicks.ctrl)
        DFUI_CharacterDB,SUPERWOW_VERSION,SetMouseoverUnit,CastSpellByName,UnitAffectingCombat=db,sw,over,cast,combat
        IsControlKeyDown,IsShiftKeyDown,IsAltKeyDown,GetSpellName,DFUI.GetTempDB=ctrl,shift,alt,spellName,setting
        called=0
    end
    action() assert(called==1 and not selected)
    action() assert(called==2 and selected=="player")
    Clique,selected=nil,nil
    action() assert(selected=="player")
    this,arg1,Clique,TargetUnit,SpellIsTargeting,CursorHasItem=prevThis,button,clique,target,spell,cursor
    names.pet,names.partypet3=nil,nil
    size,DFUI.tempDB.Raid=40,old
    R:Layout()
    assert(not R.watch and not R.units.pet and first.hp.fillDirection=="LEFT_TO_RIGHT")
    log("PASS: eight raid flows, preview geometry, healing, ghost, aura cache, pets and Clique fallback")
end
R:Combat(R.cells[1],"WOUND",50)
names.raid1="other"
assert(not R:Valid(R.cells[1]))
R:Layout()
assert(not next(R.feedback) and R:Valid(R.cells[1]))
do
    local old,update=this,PartyMemberFrame_UpdateMember
    this=R.root
    DFUI.tempDB.Raid.collapsed=true R:Layout()
    assert(not R.active and not DFUI.raidHidesParty and this==R.root)
    for i=1,4 do assert(_G["PartyMemberFrame"..i]:IsShown()) end
    DFUI.tempDB.Raid.collapsed=false R:Layout()
    PartyMemberFrame_UpdateMember=function() error("party hook failure") end
    R.active=false
    local ok,err=pcall(R.Party,R)
    assert(not ok and string.find(err,"party hook failure",1,true) and this==R.root)
    PartyMemberFrame_UpdateMember=update
    R:Layout()
    DFUI.tempDB.Raid.collapsed=true R:Layout()
    assert(PartyMemberFrame1:IsShown() and this==R.root)
    this=old
end
do
    local db=DFUI.tempDB.Raid
    local oldParty,oldRaid,oldHide,oldMode=party,size,db.hideParty,db.partyMode
    assert(oldHide and not oldMode and db.headers)
    party,size,db.collapsed=1,0,false
    R:Layout()
    assert(not R.active and PartyMemberFrame1:IsShown())
    size=2 R:Layout()
    assert(length(R.units)==2 and R:Valid(R.units.raid1) and R:Valid(R.units.raid2))
    assert(DFUI.raidHidesParty and not PartyMemberFrame1:IsShown())
    PartyMemberFrame1:Show()
    PartyMemberFrame1:GetScript("OnShow")()
    assert(not PartyMemberFrame1:IsShown() and R.headers[1]:IsShown())
    db.hideParty=false R:Layout()
    assert(R.active and not DFUI.raidHidesParty and PartyMemberFrame1:IsShown())
    db.hideParty=true R:Layout()
    size=0 R:Layout()
    assert(not R.active and not DFUI.raidHidesParty and PartyMemberFrame1:IsShown())
    party,size,db.hideParty,db.partyMode=oldParty,oldRaid,oldHide,oldMode
    log("PASS: two-member party to raid, independent portrait setting and return")
end
size=0 DFUI.tempDB.Raid.collapsed=false DFUI.tempDB.Raid.partyMode=true R:Layout()
assert(length(R.units)==5 and R.units.player)
DFUI.ShowRaidPreview()
assert(not R:Valid(R.cells[1]) and not DFUI.raidHidesParty)
party=0 DFUI.HideRaidPreview()
assert(not R.active and not R.root:IsVisible())
log("PASS: native login, grid 40, stale click, rebind, collapse, party, preview, solo")

local function encode(body,separator)
    local total=0
    for i=1,string.len(body) do total=total+string.byte(body,i) end
    return "DFUI1#"..math.mod(total,65536)..(separator or "~")..body
end
local legacy=DFUI:DeserializeProfile(encode("Items:vendorPrice=F|Raid:width=90","|"))
assert(legacy and not legacy.Items.vendorPrice and legacy.Raid.width==90)
do
    -- The 1.12 EditBox turns one pasted pipe into two even inside quotes.
    local function paste(s) return (string.gsub(s,"|","||")) end
    local old='DFUI1#3317~Auras:watchNames="Fortitude|Renew"'
    local function read(s,expected)
        local p,e,i=DFUI:DeserializeProfile(s)
        assert(p,e)
        assert(i.verified and p.Auras.watchNames==expected)
        return i
    end
    assert(read(old,"Fortitude|Renew").repaired==0)
    assert(read(paste(old),"Fortitude|Renew").repaired==1)
    assert(read('DFUI1#5684~Auras:watchNames="真言术：韧||恢复"',"真言术：韧|恢复").repaired==1)
    local sep=assert(DFUI:DeserializeProfile(paste(encode("Items:vendorPrice=F|Raid:width=90","|"))))
    assert(not sep.Items.vendorPrice and sep.Raid.width==90)
    local plain=DFUI:SerializeProfile(nil,{Auras={watchNames="Renew"}})
    assert(plain=='DFUI1#2243~Auras:watchNames="Renew"')
    for _,v in ipairs({"Fortitude|Renew","真言术：韧|恢复|王者祝福","A||B","%7C","A%7C|B\\p,\n\r\t~;{}=\"","|cffffcc00text|r"}) do
        local s=DFUI:SerializeProfile(nil,{Auras={watchNames=v}})
        assert(not string.find(s,"[|%c]"))
        read(s,v)
        assert(not DFUI:DeserializeProfile(s.."x"))
    end
    read(encode('Auras:watchNames="A||B"'),"A||B")
    assert(not DFUI:DeserializeProfile(paste(old).."x"))
    assert(not DFUI:DeserializeProfile(string.sub(paste(old),1,-2)))
    assert(not DFUI:DeserializeProfile(encode('!1~Auras:watchNames="%7X"')))
    local _,err=DFUI:DeserializeProfile(plain..plain)
    assert(err=="分享码重复，请清空后只粘贴一次")
    log("PASS: DFUI1 clipboard escaping, verified legacy recovery and corrupt input rejection")
end
assert(not DFUI:DeserializeProfile(encode("Raid:rows=11")))
assert(not DFUI:DeserializeProfile(encode("Raid:scale=1.013")))
assert(not DFUI:DeserializeProfile(encode('Chat:timestampFormat="invalid"')))
local snap=DFUI:DeserializeProfile(encode("Gui-shag:shaguSnapshot={Vendor Values=0;Enable Raid Frames=1}"))
assert(snap and snap["Gui-shag"].shaguSnapshot["Vendor Values"]==0)
local migrated=N:Candidate(N:Preview(snap))
assert(migrated.Raid.enabled and not migrated.Items.vendorPrice and migrated.Raid.buffs)
assert(not migrated["Gui-shag"])
local snapshot=DFUI:ProfileSnapshot()
local invalid=N:Preview()
invalid.isCurrent=function() return false end
assert(not N:Commit(invalid))
assert(DFUI.tempDB.Raid.width==snapshot.Raid.width)
local backup=N:Preview()
assert(N:Commit(backup,true))
assert(DFUI_CUR_PROFILE.player=="DFUI-1" and DFUI_PROFILES.Default and DFUI_PROFILES["DFUI-1"])
assert(N:Restore())
local seen={}
local function legacyOwner()
    local mods,translations={},{}
    for i,src in ipairs(N.sources) do
        assert(not seen[src[1]] and not seen[src[2]])
        seen[src[1]],seen[src[2]]=true,true
        local title=locale=="zhCN" and src[2] or src[1]
        translations[src[1]]=title
        mods[title]={enable=noop}
    end
    return {mods=mods,T=translations}
end
local saved=N.state
local function coexist(before)
    N.external={}
    N.state=nil
    seen={}
    ShaguTweaks=legacyOwner()
    if before then N:CheckOwners() end
    N.state={pending=true}
    N:CheckOwners()
    assert(N:Own(20) and not N:Own(50))
    N.state={native=true}
    N:CheckOwners()
    for i,s in ipairs(N.sources) do
        assert(ShaguTweaks.mods[N:Title(s)].enable==noop,s[1])
    end
end
coexist(true) coexist(false)
seen={}
ShaguTweaks=legacyOwner()
N.state={native=true,legacy={raid=true,world=true}}
N:CheckOwners()
for i=50,59 do assert(not N:Own(i)) end
assert(not N:Own(45) and not N:Own(9) and not N:Own(14))
do
    local oldConfig,oldRaid,oldGrid=ShaguTweaks_config,DFUI.tempDB.Raid,NotGrid
    local names,db={},{}
    ShaguTweaks_config={}
    for id=50,59 do
        names[id]=N:Title(N.sources[id])
        db[N.sources[id][4]]=true
    end
    DFUI.tempDB.Raid=db
    -- All 512 child combinations with the external master both off and on.
    for mask=0,1023 do
        for id=50,59 do
            ShaguTweaks_config[names[id]]=math.mod(math.floor(mask/2^(id-50)),2)
        end
        N:CheckOwners()
        local native=math.mod(mask,2)==0
        for id=50,59 do
            assert(N:Own(id)==native and N:On(id)==native,"raid mask "..mask.." id "..id)
            assert(ShaguTweaks_config[names[id]]==math.mod(math.floor(mask/2^(id-50)),2))
        end
        assert(not N:Own(45) and N:Own(49))
    end
    ShaguTweaks_config[names[50]]=0
    db.prediction=false
    N:CheckOwners()
    assert(N:Own(57) and not N:On(57))
    db.enabled=false
    assert(not N:On(53))
    NotGrid={Container={},UnitFrames={}}
    N:CheckOwners()
    assert(N:Own(50))
    NotGrid.UnitFrames.raid1={}
    function NotGrid:IsActive() return false end
    N:CheckOwners()
    assert(N:Own(50))
    NotGrid.IsActive=nil
    N:CheckOwners()
    assert(not N:Own(50) and N:RaidOwner()=="NotGrid")
    ShaguTweaks_config[names[50]]=1
    N:CheckOwners()
    local name,both=N:RaidOwner()
    assert(both and string.find(name,"NotGrid") and string.find(name,"ShaguTweaks"))
    ShaguTweaks=nil
    N:CheckOwners()
    for id=50,59 do assert(not N:Own(id)) end
    assert(N:RaidOwner()=="NotGrid" and N:Own(45))
    ShaguTweaks_config,DFUI.tempDB.Raid,NotGrid=oldConfig,oldRaid,oldGrid
    log("PASS: 1024 raid switch combinations, local preferences, NotGrid and dual external ownership")
end
ShaguTweaks=nil
N:CheckOwners()
for i=1,61 do assert(N:Own(i)) end
assert(SlashCmdList.DFUINATIVE)
SlashCmdList.DFUINATIVE()
N.state=saved
ShaguTweaks=nil
N:ShowMigration(N:Preview())
assert(N.dialog.pages>=7)
N.dialog.page=N.dialog.pages N.dialog:Refresh()
N.dialog:Hide()
do
    local saved,profile,owner=NotGridOptions,DFUI:ProfileSnapshot(),DFUI_CUR_PROFILE.player
    NotGridOptions=nil
    assert(not N:GridPreview())
    local o={unitwidth=36,unitheight=50,unitpadding=-3,unithealthorientation=2,showpowerbar=true,
        powerposition=3,powersize=5,healththreshhold=91,trackmana=false,showblizzframes=false,
        showinparty=true,ooralpha=.32,showhealcommbar=false,showhealcommtext=true}
    NotGridOptions=o
    local function find(plan,key)
        for _,row in ipairs(plan.rows) do if row.k==key then return row end end
        error("missing NotGrid row "..key)
    end
    for i,index in ipairs({1,3,4,2,5,7,8,6}) do
        o.growthdirection=i
        assert(find(N:GridPreview(),"flow").value==N.raidFlows[index])
        local key="trackingicon"..i
        o[key]={"恢复"..i,"回春术"}
        o[key.."color"]={.2,.3,.4}
        o[key.."invert"]=i==4
    end
    o.growthdirection=9
    o.showwhilesolo,o.showpartyinraid,o.cliquehook=true,true,true
    o.powerposition,o.unithealthorientation=5,0
    local invalid=N:GridPreview()
    for _,k in ipairs({"showwhilesolo","showpartyinraid","clique","powerSide","vertical"}) do
        local r=find(invalid,k)
        assert(not r.selectable and r.group==4 and r.source~="方向换算" and r.detail,"missing skip reason: "..k)
    end
    o.powerposition,o.unithealthorientation=3,2
    local first=N:GridPreview()
    for _,key in ipairs({"flow","width","gap","deficit"}) do
        assert(not find(first,key).selectable and find(first,key).group==4)
    end
    assert(find(first,"vertical").value==false and find(first,"hidePower").value==false)
    assert(find(first,"powerSide").value=="左侧" and find(first,"rangeAlpha").value==32)
    assert(not N:Commit(first,false) and not N:SaveGridCopy(first))
    find(first,"height").chosen=true
    o.trackingicon1={string.rep("a",81)}
    assert(not N:SaveGridCopy(first))
    assert(not find(N:GridPreview(),"trackSpell1").selectable)
    o.trackingicon1={"恢复1","回春术"}
    local src=N.Clone(o)
    DFUI.tempDB.Raid.width=profile.Raid.width+1
    assert(not N:SaveGridCopy(first))
    DFUI.tempDB.Raid.width=profile.Raid.width
    local plan=N:GridPreview()
    for _,row in ipairs(plan.rows) do row.chosen=row.selectable end
    local all=DFUI_PROFILES
    DFUI_PROFILES={}
    for i=1,10 do DFUI_PROFILES[i]={} end
    assert(not N:SaveGridCopy(plan))
    DFUI_PROFILES=all
    local result=assert(N:SaveGridCopy(plan))
    assert(not N:SaveGridCopy(plan))
    local imported=DFUI_PROFILES[result].Raid
    assert(imported.width==profile.Raid.width and imported.height==50 and imported.healDisplay=="仅数字")
    assert(imported.enabled==profile.Raid.enabled and imported.tracking and imported.hideParty and imported.clique==profile.Raid.clique)
    for i,target in ipairs({1,2,3,5,8,7,6,4}) do
        assert(imported["trackSpell"..target]=="恢复"..i.."/回春术")
        assert(imported["trackMissing"..target]==(i==4))
        assert(imported["trackTint"..target][2]==.3 and imported["trackTint"..target]~=o["trackingicon"..i.."color"])
    end
    local copy=assert(DFUI:DeserializeProfile(DFUI:SerializeProfile(result)))
    assert(copy.Raid.trackSpell5=="恢复4/回春术")
    assert(DFUI_CUR_PROFILE.player==owner and DFUI.gui.Workspace.SameSnapshot(profile,DFUI:ProfileSnapshot()))
    assert(DFUI.gui.Workspace.SameSnapshot(o,src))
    assert(DFUI:DeleteProfile(result))
    NotGridOptions=saved
    log("PASS: NotGrid copy only, 8 directions, 8 positions, bounds, stale data, full profiles and round trip")
end
log("PASS: legacy string, validation, stale preview, copy, restore, aliases, ownership, dialog")
local area="Durotar"
assert(DFUI.defaults.WorldMap.reveal[1]==true,"new profiles should preview unexplored terrain")
local num=0
local prefix="Interface\\WorldMap\\Durotar\\"
function GetMapInfo() return area end
function GetNumMapOverlays() return num end
function GetMapOverlayInfo(i) return prefix..DFUI_Libs.mapVanilla.Durotar[i][1] end
DFUI.tempDB.WorldMap.reveal=true
local window=N:MapWindow()
assert(window)
local begin=table.getn(frames)
local mapHost=CreateFrame()
N:MapLayers(mapHost,window)
local explore=assert(mapHost.mapFooter.explore)
do
    local filter=DFUI.MapStyle.Button(mapHost,82,"筛选",nil,"drop")
    assert(filter.label.text=="筛选")
end
local built=table.getn(frames)
local function visible()
    local n=0
    for i=begin+1,built do if frames[i]:IsShown() then n=n+1 end end
    return n
end
local max=visible()
local function render() DFUI:TriggerCallback("WorldMap_reveal_changed",true) end
num=table.getn(DFUI_Libs.mapVanilla.Durotar)
render()
local bare=visible()
assert(explore.label.text==DFUI.L("未探索 ").."0")
log("PASS: map filter and exploration fonts before first SetText")
assert(max>bare and explore:IsShown() and explore.found==num and explore.total==num)
num=0
for i=1,20 do
    area="Durotar" render() assert(visible()==max)
    area="unknown" render() assert(explore:IsShown() and not explore.available and visible()==bare)
end
assert(table.getn(frames)==built)
do
    local watch
    for i=begin+1,built do
        if rawget(frames[i],"WORLD_MAP_UPDATE") then watch=frames[i] end
    end
    local clock,previous,position=50,GetTime,GetCursorPosition
    GetTime=function() clock=clock+.25 return clock end
    local tip=CreateFrame()
    WorldMapTooltip=tip
    tip:Hide()
    function tip:SetOwner(owner) self.owner=owner end
    function tip:IsOwned(owner) return self.owner==owner end
    function tip:AddLine(line) self.line=line end
    function WorldMapDetailFrame:GetLeft() return 10 end
    function WorldMapDetailFrame:GetTop() return 800 end
    function WorldMapDetailFrame:GetEffectiveScale() return .8 end
    local row=DFUI_Libs.mapVanilla.Durotar[1]
    GetCursorPosition=function() return (10+row[4]+row[2]/2)*.8,(800-row[5]-row[3]/2)*.8 end
    area="Durotar"
    DFUI.tempDB.WorldMap.markers=true
    render()
    local tinted,previousTint={},{}
    local function tint(self,r,g,b)
        if r==1 and g==1 and b==1 then tinted[self]=nil else tinted[self]=true end
    end
    for i=begin+1,built do
        previousTint[i]=rawget(frames[i],"SetVertexColor")
        frames[i].SetVertexColor=tint
    end
    watch:GetScript("OnUpdate")()
    assert(tip:IsShown() and strfind(tip.line,row[1],1,true),"missing exploration marker tooltip")
    assert(tip.owner==mapHost.exploreOwner and next(tinted))
    num=1 render()
    assert(not tip:IsShown() and not next(tinted))
    for i=begin+1,built do frames[i].SetVertexColor=previousTint[i] end
    local oldOverlay,writes=GetMapOverlayInfo,0
    for i=begin+1,built do
        frames[i].SetTexCoord=function() writes=writes+1 end
    end
    for i=1,10 do render() end
    assert(writes==0,"unchanged exploration redrawn")
    GetMapOverlayInfo=function() return oldOverlay(2) end
    render()
    assert(writes>0,"replaced overlay at identical count was missed")
    watch:GetScript("OnUpdate")()
    assert(tip:IsShown(),"restored marker not hittable")
    for i=begin+1,built do frames[i].SetTexCoord=nil end
    GetMapOverlayInfo=oldOverlay
    num=0 render()
    tip:SetOwner(UIParent) tip:Show()
    watch:GetScript("OnUpdate")()
    area="unknown" render()
    assert(tip:IsShown() and tip:IsOwned(UIParent),"map stole another tooltip")
    WorldMapTooltip=nil
    do
        local old,oldTracker=pfQuest,pfQuestMapTracker
        local tracker,changes=CreateFrame(),0
        tracker.real,tracker.strata="FULLSCREEN_DIALOG","FULLSCREEN_DIALOG"
        function tracker:GetFrameStrata() return self.real end
        function tracker:SetFrameStrata(s) self.real=s changes=changes+1 end
        function tracker:GetLeft() return 20 end
        function tracker:GetRight() return 160 end
        function tracker:GetBottom() return 0 end
        function tracker:GetTop() return 100 end
        function mapHost:GetEffectiveScale() return .5 end
        function mapHost:GetLeft() return self.edge end
        function mapHost:GetRight() return 800 end
        function mapHost:GetBottom() return 30 end
        function mapHost:GetTop() return 700 end
        pfQuest,pfQuestMapTracker={tracker=tracker},tracker
        local tick=watch:GetScript("OnUpdate")
        tick()
        mapHost.edge=320 tick()
        assert(changes==0,"tracker moved before layout or on adjacent edges")
        mapHost.edge=300 tick() tick()
        assert(changes==1 and tracker.real=="BACKGROUND" and tracker.strata=="FULLSCREEN_DIALOG" and tracker:IsShown())
        mapHost.edge=322 tick()
        assert(changes==2 and tracker.real=="FULLSCREEN_DIALOG")
        mapHost.edge=300 tick()
        WorldMapFrame:GetScript("OnHide")()
        assert(changes==4 and tracker.real=="FULLSCREEN_DIALOG")
        tick() tracker.real="HIGH" mapHost.edge=322 tick()
        assert(changes==5 and tracker.real=="HIGH","overrode another addon's strata")
        pfQuest,pfQuestMapTracker=old,oldTracker
        log("PASS: pfQuest tracker overlap, scale, release and external strata")
        local w,fit,side=UIParent.GetWidth,WorldMapFrame.dfFitJournal,WorldMapFrame.dfSidebarWidth
        local count=0
        WorldMapFrame.dfSidebarWidth=359
        WorldMapFrame.dfFitJournal=function() count=count+1 end
        tick()
        function UIParent:GetWidth() return 1366 end
        tick() tick()
        assert(count==1,"viewport fit missing or repeated at unchanged size")
        UIParent.GetWidth,WorldMapFrame.dfFitJournal,WorldMapFrame.dfSidebarWidth=w,fit,side
        log("PASS: resize fit without repeated layout")
    end
    GetTime,GetCursorPosition=previous,position
end
do
    local get,gui=GetMapOverlayInfo,DFUI.gui
    DFUI.gui={Settings={Shortcut=function(_,m,k,v)
        assert(m=="WorldMap" and k=="reveal")
        DFUI:SetTempDB(m,k,v)
    end}}
    area="Elwynn"
    num=3
    GetMapOverlayInfo=function(i)
        if i==3 then return "Interface/WorldMap/Elwynn/CUSTOM" end
        return "Interface/WorldMap/Elwynn/NorthshireValley.blp"
    end
    render()
    assert(explore:IsShown() and explore.found==1 and explore.total==12 and explore.revealing)
    assert(explore.label:GetText()==DFUI.L("未探索 ").."11")
    explore:GetScript("OnClick")()
    assert(not DFUI.tempDB.WorldMap.reveal and not explore.revealing and explore.found==1 and visible()==bare)
    explore:GetScript("OnClick")()
    assert(DFUI.tempDB.WorldMap.reveal and explore.revealing and explore.found==1 and visible()>bare)
    local owner,prior=N.external[45],shagutweaks_mapreveal_onmap
    N.external[45]=true
    shagutweaks_mapreveal_onmap=nil
    render()
    assert(explore:IsShown() and explore.available and explore.revealing and visible()>bare)
    explore:GetScript("OnClick")()
    assert(not explore.revealing and visible()==bare)
    explore:GetScript("OnClick")()
    assert(explore.revealing and visible()>bare)
    log("PASS: exploration fallback when the external module has no switch")
    local cb=CreateFrame("CheckButton")
    cb.text=CreateFrame()
    cb.text:SetText("Reveal Unexplored")
    function cb:GetPoint() error("map must not inspect third-party anchors") end
    function WorldMapButton:GetLeft() return 10 end
    function WorldMapButton:GetTop() return 700 end
    function explore:GetLeft() return 34 end
    function explore:GetTop() return 518 end
    function cb:GetLeft()
        if self.point[2]==UIParent then return 40 end
        return self.point[2]:GetLeft()+self.point[4]
    end
    function cb:GetTop()
        if self.point[2]==UIParent then return 33 end
        local ref=self.point[2]
        local shift=self.point[1]=="LEFT" and (self:GetHeight()-ref:GetHeight())/2 or 0
        return ref:GetTop()+self.point[5]+shift
    end
    function cb:GetNumPoints() return 1 end
    function cb:GetChecked() return self.checked end
    function cb:Click() self.checked=not self.checked self:GetScript("OnClick")() end
    cb:SetScript("OnClick",noop)
    cb:SetPoint("TOPLEFT",WorldMapButton,"TOPLEFT",1,19)
    shagutweaks_mapreveal_onmap=cb
    render()
    assert(cb.point[2]==explore and cb.text:GetText()=="" and explore.external==cb)
    explore:GetScript("OnClick")()
    assert(cb.checked and explore.revealing)
    explore:GetScript("OnClick")()
    assert(not cb.checked and DFUI.tempDB.WorldMap.reveal)
    explore:GetScript("OnHide")()
    assert(cb.point[2]==WorldMapButton and cb.point[5]==19 and cb.text:GetText()=="Reveal Unexplored")
    cb:SetPoint("LEFT",UIParent,"LEFT",40,30)
    render()
    assert(cb.point[2]==UIParent)
    N.external[45],shagutweaks_mapreveal_onmap=owner,prior
    log("PASS: Shagu exploration checkbox, reset and custom anchor")
    area="unknown" render()
    GetMapOverlayInfo,DFUI.gui,num=get,gui,0
end
log("PASS: map difference, 20 zone cycles, stable pool, scaled marker tooltip, external tooltip ownership")
log("PASS: Elwynn exploration button, preview toggle and unique discovered overlays")
do
    local oldHP,oldPct,oldAdjust=TargetHPText,TargetHPPercText,DFUI.tempDB.Ui.turtleAdjustments
    local oldMarkers,oldGet=DFUI.tempDB.WorldMap.markers,GetMapOverlayInfo
    local detail=WorldMapDetailFrame
    local oldCreate,patched=detail.CreateTexture,{}
    local tiles,count={},0
    local function record(t)
        patched[t]={t.SetTexture,t.SetTexCoord}
        function t:SetTexture(path)
            if not path or not strfind(path,"Interface\\WorldMap\\",1,true) then return end
            tiles[path]=self
            count=count+1
        end
        function t:SetTexCoord(_,u,_,v) self.u,self.v=u,v end
        return t
    end
    for i=begin+1,table.getn(frames) do record(frames[i]) end
    function detail:CreateTexture() return record(oldCreate(self)) end
    TargetHPText,TargetHPPercText={},{}
    DFUI.tempDB.Ui.turtleAdjustments=false
    assert(not N:Turtle() and N:TurtleClient())
    DFUI.tempDB.WorldMap.markers=false
    local function check(zone)
        tiles={}
        area=zone
        render()
        assert(explore.total==table.getn(zones[zone]) and explore.found==0,zone)
        return "Interface\\WorldMap\\"..zone.."\\"
    end
    for zone in pairs(zones) do check(zone) end
    assert(count==1019,count)
    area="unknown" render()
    local path=check("Northwind")
    local ruin=assert(tiles[path.."RUINSOFBIRKHAVEN1"])
    assert(ruin.w==180 and ruin.h==208 and ruin.point[4]==645 and ruin.point[5]==-116)
    assert(ruin.u==180/256 and ruin.v==208/256 and not tiles[path.."RUINSOFBIRKHAVEN2"])
    local edge=assert(tiles[path.."NORTHRIDGEPOINT4"])
    assert(edge.w==42 and edge.h==58 and edge.u==42/64 and edge.v==58/64)
    local before=count
    render()
    assert(count==before,"unchanged patch-9 terrain redrawn")
    num=1
    GetMapOverlayInfo=function() return path.."RuinsOfBirkhaven",180,208,645,116 end
    tiles={} render()
    assert(explore.found==1 and explore.total==17 and not tiles[path.."RUINSOFBIRKHAVEN1"])
    num=0
    path=check("Hinterlands")
    edge=assert(tiles[path.."SERADANE4"])
    assert(edge.u==4/8 and edge.v==7/8)
    path=check("StonetalonMountains")
    assert(tiles[path.."WEBWINDERPATH3"] and not tiles[path.."WEBWINDERPATH2"])
    path=check("Icepoint")
    assert(tiles[path.."KANEQNUUN5"] and not tiles[path.."KANEQNUUN3"])
    path=check("Wetlands")
    local function ridge(modern)
        local t=assert(tiles[path.."RAPTORRIDGE1"])
        if modern then
            assert(t.w==159 and t.h==115 and t.point[4]==640 and t.point[5]==-191)
            assert(t.u==159/256 and t.v==115/128 and explore.total==17)
            assert(tiles[path.."GRIMBATOL2"].u==61/64)
        else
            assert(t.w==190 and t.h==160 and t.point[4]==628 and t.point[5]==-176)
            assert(t.u==190/256 and t.v==160/256 and explore.total==15)
        end
    end
    ridge(true)
    TargetHPText,TargetHPPercText=nil,nil
    tiles={} render() ridge(false)
    -- Same paths and count. Native geometry overrides both missing and misleading client flags.
    local modern=true
    num=2
    GetMapOverlayInfo=function(i)
        if i==1 then return path.."custom",20,20,0,0 end
        local asset="Interface/WorldMap/Wetlands/DunModr.blp"
        if modern then return asset,173,147,419,42 end
        return asset,205,180,401,21
    end
    tiles={} render() ridge(true)
    assert(explore.found==1 and not tiles[path.."DUNMODR1"])
    before=count
    render() assert(count==before)
    TargetHPText,TargetHPPercText={},{}
    modern=false
    tiles={} render() ridge(false)
    num=0
    tiles={} render() ridge(true)
    log("PASS: Wetlands geometry, client fallback, same-path changes and independent Turtle options")
    area="unknown" render()
    for t,methods in pairs(patched) do t.SetTexture,t.SetTexCoord=unpack(methods) end
    detail.CreateTexture=oldCreate
    TargetHPText,TargetHPPercText,DFUI.tempDB.Ui.turtleAdjustments=oldHP,oldPct,oldAdjust
    DFUI.tempDB.WorldMap.markers,GetMapOverlayInfo=oldMarkers,oldGet
    log("PASS: patch-9 terrain, Northwind placement, discovered overlays, thin edges and padding")
end
local oldInfo=GetItemInfo
function GetItemInfo() return "test","item:25",0,55,"Weapon","Sword",1,"INVTYPE_WEAPON" end
local first,middle,last=GameTooltip:SetBagItem(0,1)
assert(first==7 and middle==nil and last==9)
assert(GameTooltip.lines==5 and GameTooltip.last=="0金 0银 14铜",GameTooltip.lines)
assert(GameTooltipTextLeft2:GetText()==string.format(DFUI.L("物品等级 %d"),DFUI.ItemInfo:Level(25)) and GameTooltipTextLeft3:GetText()==DFUI.L("物品 ID"))
assert(GameTooltipTextLeft4:GetText()==DFUI.L("商人收购价") and GameTooltipTextLeft5:GetText()==DFUI.L("整组").." × 2")
GameTooltip:SetBagItem(0,1)
assert(GameTooltip.lines==5)
GetItemInfo=oldInfo
do
    local T=DFUI.ItemInfo
    local tip=CreateFrame(nil,"DFUITestItemTip")
    local rows={}
    function tip:NumLines() return self.lines end
    function tip:AddDoubleLine(key,value)
        self.lines=self.lines+1
        local line=CreateFrame(nil,self:GetName().."TextLeft"..self.lines)
        line:SetText(key)
        rows[key]=value
    end
    local db=DFUI_InventoryDB
    local remember=DFUI.tempDB.Bags.rememberStock
    DFUI.tempDB.Bags.rememberStock=true
    DFUI_InventoryDB={
        ["test / Alice"]={bags={slots={{id="765",count=8},{id="765",count=12}}},bank={slots={{id=765,count=5}}}},
        ["test / Bob"]={bags={slots={{id="765",count=1}}}},
        ["other / Alice"]={bank={slots={{id="765",count=2},{id="769",count=50}}}},
    }
    function GetItemInfo() return "宁神花","item:765",1,1,"Trade Goods","Herb",20,"" end
    tip.lines=0
    T:Append(tip,"item:765:0:-1:7")
    local function owned(a,b) return DFUI.L("背包 ")..a..DFUI.L("  银行 ")..b end
    assert(rows[DFUI.L("库存合计")]=="28" and rows.Alice==owned(20,5) and rows.Bob==owned(1,"?"))
    assert(rows["other / Alice"]==owned("?",2) and rows[DFUI.L("物品 ID")]=="765" and rows[DFUI.L("堆叠上限")]=="20")
    assert(rows["用途"]=="炼金术" and rows["采集自"]=="草药学" and not rows["装备等级"])
    local n=tip.lines
    T:Append(tip,"item:765:0:-1:7")
    assert(tip.lines==n)
    DFUI_InventoryDB["test / Alice"].bags={slots={}}
    tip.lines=0
    T:Append(tip,"item:765")
    assert(rows[DFUI.L("库存合计")]=="8")
    DFUI.tempDB.Bags.rememberStock=false
    tip.lines,rows=0,{}
    T:Append(tip,"item:765")
    assert(not rows[DFUI.L("库存合计")])
    T.externalTips=true
    tip.lines=0
    T:Append(tip,"item:765")
    assert(tip.lines==0)
    T.externalTips=nil
    local old=GetMouseFocus
    local oldNum,oldLine,skin=GetNumSkillLines,GetSkillLineInfo,UNIT_SKINNABLE
    function GetMouseFocus() return WorldFrame end
    function GetNumSkillLines() return 1 end
    local requirement=assert(DFUI.UIStrings["采集需求"])
    if GetLocale()~="zhCN" then assert(requirement~="采集需求") end
    local skill="采矿"
    function GetSkillLineInfo() return skill,nil,nil,80 end
    tip:AddDoubleLine("富瑟银矿","")
    T:Gather(tip)
    assert(rows[requirement]=="采矿 80 / 275")
    T:Gather(tip)
    assert(tip.lines==2,"duplicate gathering requirement")
    tip.lines=0
    skill="草药学"
    tip:AddDoubleLine("宁神花","")
    T:Gather(tip)
    assert(rows[requirement]=="草药学 80 / 1")
    tip.lines=0
    skill=GetLocale()=="enUS" and "Skinning" or "剥皮"
    UNIT_SKINNABLE="可剥皮"
    tip:AddDoubleLine(UNIT_SKINNABLE,"")
    T:Gather(tip)
    assert(rows[requirement]==skill.." 80 / 300")
    GetMouseFocus,GetNumSkillLines,GetSkillLineInfo,UNIT_SKINNABLE=old,oldNum,oldLine,skin
    GetItemInfo=oldInfo
    DFUI_InventoryDB=db
    DFUI.tempDB.Bags.rememberStock=remember
    log("PASS item tips: stock snapshots, realm isolation, skill thresholds, item categories and legacy ownership")
end
AuctionFrame=CreateFrame()
AuctionFrameBrowse=CreateFrame()
BrowseName=CreateFrame()
function AuctionFrameBrowse_Search() searches=searches+1 end
local shifted=false
function IsShiftKeyDown() return shifted end
local container=CreateFrame(nil,"ContainerFrame1")
function container:GetID() return 0 end
this=CreateFrame()
function this:GetParent() return container end
function this:GetID() return 1 end
ContainerFrameItemButton_OnClick("RightButton")
assert(searches==1 and normalClicks==0 and BrowseName:GetText()=="test")
locked=true ContainerFrameItemButton_OnClick("RightButton") locked=false
assert(searches==1 and normalClicks==0)
shifted=true ContainerFrameItemButton_OnClick("RightButton") shifted=false
ContainerFrameItemButton_OnClick("LeftButton")
Bagshui=true ContainerFrameItemButton_OnClick("RightButton") Bagshui=nil
assert(searches==1 and normalClicks==3)
RunMacro()
SendChatMessage("#showtooltip Fireball")
assert(sent==1,sent)
log("PASS: price quantity, deduplication, auction guards, Shift, Bagshui, macro context")

local plate=CreateFrame("Button")
local border,label,level,hp=CreateFrame(),CreateFrame(),CreateFrame(),CreateFrame()
function border:GetObjectType() return "Texture" end
function border:GetTexture() return "Interface\\Tooltips\\Nameplate-Border" end
function label:GetObjectType() return "FontString" end
level.GetObjectType=label.GetObjectType
function hp:GetObjectType() return "StatusBar" end
function plate:GetObjectType() return "Button" end
function plate:GetRegions() return border,nil,label,level end
function plate:GetChildren() return hp end
function plate:SetScale(x) self.scale=x end
function WorldFrame:GetNumChildren() return 1 end
function WorldFrame:GetChildren() return plate end
function UIParent:GetScale() return .8 end
local plates=DFUI_Libs.libnameplate
local plateDriver
for _,f in ipairs(frames) do if f.source=="Nameplates" and f:GetScript("OnUpdate") then plateDriver=f end end
assert(plateDriver.PLAYER_COMBO_POINTS and plateDriver.UNIT_COMBO_POINTS)
local now=30
GetTime=function() return now end
local function tickPlate()
    now=now+.1
    plateDriver:GetScript("OnUpdate")()
end
DFUI.tempDB.Nameplates.classColor=true
hp.rgb={.75,.25,.25}
function hp:GetStatusBarColor() return unpack(self.rgb) end
function hp:SetStatusBarColor(...) self.rgb=arg end
U:Remember("one","MAGE")
label:SetText("one")
C:Set("n:one","heal",3000,"tex",nil,false,true)
tickPlate()
local d=plates.plates[plate]
assert(d and d.bar.cast.name=="heal" and plate.scale==.8 and hp.rgb[1]==1)
assert(d.bar.spark and d.bar.spark.point[4]>0 and d.bar.spark.point[4]<d.bar:GetWidth())
assert(d.bar.spark:GetWidth()==3)
label:SetText("two")
tickPlate()
assert(not d.bar.cast and plate.scale==.8 and hp.rgb[1]==.75)
C:Set("n:two","new",3000,"tex",nil,false,true)
C:Clear("n:one")
tickPlate()
assert(d.bar.cast.name=="new")
plate:GetScript("OnHide")()
assert(not d.bar.cast and plate.scale==1)
log("PASS: nameplate reuse, expired identity, class color, scale and hide restoration")
do
    local target,handler
    for _,f in ipairs(frames) do
        if f.source=="TargetCast" and rawget(f,"Bind") then target=f end
        if f.source=="TargetCast" and rawget(f,"PLAYER_TARGET_CHANGED") then handler=f end
    end
    assert(target and handler)
    DFUI.tempDB.TargetCast.showBar=true
    names.target="first"
    C:Set("first","cast",3000,"tex",1,false)
    assert(target.cast.name=="cast")
    assert(target.spark and target.spark.point[4]==0)
    assert(target.spark:GetWidth()==3)
    now=now+.75 target:GetScript("OnUpdate")()
    assert(target.spark.point[4]==31.5)
    names.target="second"
    event="PLAYER_TARGET_CHANGED" handler:GetScript("OnEvent")()
    assert(not target.cast)
    C:Set("second","channel",3000,"tex",2,true)
    C:Clear("first")
    assert(target.cast.channel and target.spark.point[4]==126)
    now=now+.75 target:GetScript("OnUpdate")()
    assert(target.spark.point[4]==94.5)
    do
        local exists,same=UnitExists,UnitIsUnit
        UnitExists=function(u) return names[u]~=nil end
        local function change(n)
            names.target=n
            event="PLAYER_TARGET_CHANGED" handler:GetScript("OnEvent")()
        end
        change("Twin")
        C:Set("n:Twin","cast A",3000,"tex",nil,false,true)
        local old=target.cast
        assert(old and old.estimated)
        change("Twin")
        assert(not target.cast,"same-name target inherited the previous estimated cast")
        C:Notify()
        assert(not target.cast and C:PlateCast({name="Twin",serial=1})==old)
        C:Set("n:Twin","cast B",3000,"tex",nil,false,true)
        assert(target.cast and target.cast.name=="cast B")
        change(nil) change("Twin")
        assert(not target.cast,"reselected name reused an earlier estimate")
        C:Set("n:Twin","cast C",3000,"tex",nil,false,true)
        UnitIsUnit=function() return false end
        names.mouseover="Twin"
        event="UPDATE_MOUSEOVER_UNIT" handler:GetScript("OnEvent")()
        assert(not target.cast,"two distinct visible units claimed a single estimated cast")
        names.mouseover=nil
        C:Clear("n:Twin")
        do
            -- 先有估算读条，后选中目标。读条单位的姓名板已消失或换绑时，不能确认选中的是同一个单位。
            local U=DFUI_Libs.libunitscan
            local d={name="Twin",serial=1}
            local function pick(n) U.targetGeneration=U.targetGeneration+1 change(n) end
            U.platesByName.Twin=d
            pick(nil)
            C:Set("n:Twin","cast D",3000,"tex",nil,false,true)
            pick("Twin")
            assert(target.cast and target.cast.name=="cast D","cast on the still-bound plate was lost on selection")
            d.serial=2
            C:Notify()
            assert(target.cast and target.cast.name=="cast D","hiding the plate cancelled the selected unit's cast")
            pick(nil)
            C:Set("n:Twin","cast E",3000,"tex",nil,false,true)
            d.serial=3
            pick("Twin")
            assert(not target.cast,"new target showed the cast of a unit whose plate was already gone")
            C:Notify()
            assert(not target.cast,"rejected estimate came back on a later update")
            C:Set("n:Twin","cast F",3000,"tex",nil,false,true)
            assert(target.cast and target.cast.name=="cast F","fresh cast blocked after a rejected estimate")
            U.platesByName.Twin=nil
            C:Clear("n:Twin")
        end
        local id="0xA"
        UnitExists=function(u) return names[u]~=nil,id end
        C:Set("0xA","precise A",3000,"tex",9,false)
        C:Set("0xB","precise B",3000,"tex",9,true)
        assert(target.cast.name=="precise A")
        id="0xB" change("Twin")
        assert(target.cast.name=="precise B" and target.cast.channel)
        C:Event("0xA","FAIL",9)
        assert(target.cast and target.cast.name=="precise B")
        C:Event("0xB","FAIL",9)
        assert(not target.cast)
        UnitExists,UnitIsUnit=exists,same
        change("second")
        assert(target.cast and target.cast.channel)
        log("PASS: same-name estimates, lost target, mouseover ambiguity, plate ownership and GUID interrupts")
    end
    DFUI:SetTempDB("TargetCast","showBar",false)
    assert(not target.cast)
    names.target=nil
    log("PASS: target castbar rebind, late cancellation, channel and disable")
end
-- Class-specific indicators and the same grid across repeated roster events.
local db=DFUI.tempDB.Raid
size=40
db.compact=true db.headers=true db.aggro=true db.dispel=true db.buffs=true db.feedback=true db.prediction=true
R:Layout()
local cell=R.cells[1]
assert(cell:GetHeight()==12 and not cell.mp:IsShown() and R.headers[8]:IsShown())
UnitBuff=function(u,i) if i==1 then return DFUI_Libs.raidBuffs.MAGE[1] end end
UnitDebuff=function(u,i) if i==1 then return "icon",1,"Curse" end end
R:Auras(cell)
assert(cell.buffs[1]:IsShown() and cell.dispel:IsShown())
-- The module checkbox stages next login. Keep the live roster fully functional.
do
    DFUI:SetTempDBNoCallback("Raid","enabled",false)
    R:Auras(cell)
    assert(R.root:IsShown() and cell.dispel:IsShown() and cell.buffs[1]:IsShown(),"pending raid shutdown lost indicators")
    db.dispel=false
    R:Auras(cell)
    assert(not cell.dispel:IsShown() and cell.buffs[1]:IsShown(),"live dispel switch ignored")
    db.dispel=true
    DFUI:SetTempDBNoCallback("Raid","enabled",true)
    R:Auras(cell)
    assert(cell.buffs[1]:IsShown() and cell.dispel:IsShown())
end
do
    local original,coords=GetRaidTargetIndex,SetRaidTargetIconTexture
    local m=cell.mark
    local function check(icon,id)
        assert(icon.path=="Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        local x,y=mod(id-1,4)/4,math.floor((id-1)/4)/4
        assert(icon.uv[1]==x and icon.uv[2]==x+.25 and icon.uv[3]==y and icon.uv[4]==y+.25)
    end
    function m:SetTexture(path) self.path=path end
    function m:SetTexCoord(...) self.uv=arg end
    SetRaidTargetIconTexture=nil
    for id=1,8 do
        GetRaidTargetIndex=function() return id end
        R:Update(cell)
        assert(cell.iconStart==18 and cell.dispel.point[4]==12,"mark must move existing signals immediately")
        R:Auras(cell)
        assert(m:IsShown() and cell.iconStart==18)
        check(m,id)
    end
    local called
    SetRaidTargetIconTexture=function(icon,id) called=icon==m and id end
    GetRaidTargetIndex=function() return 6 end
    R:Update(cell)
    assert(called==6)
    for _,id in ipairs({0,9}) do
        GetRaidTargetIndex=function() return id end
        R:Update(cell)
        assert(cell.iconStart==6 and cell.dispel.point[4]==0,"mark removal must reflow immediately")
        R:Auras(cell)
        assert(not m:IsShown() and cell.iconStart==6)
    end
    GetRaidTargetIndex,SetRaidTargetIconTexture=original,coords
    m.SetTexture,m.SetTexCoord=nil,nil
    log("PASS: all eight raid atlas cells, native coordinates, invalid and cleared marks")
end
do
    local width,policy,font,connected,dead=db.width,db.buffLayout,db.nameSize,UnitIsConnected,UnitIsDeadOrGhost
    local mark=GetRaidTargetIndex
    GetRaidTargetIndex=function() return 8 end
    db.width,db.buffLayout,db.nameSize=48,"姓名优先",11
    UnitBuff=function(u,i) if i<=6 then return DFUI_Libs.raidBuffs.MAGE[1] end end
    R:Layout()
    R:Auras(cell)
    assert(cell.indicatorPlan.count==0 and cell.dispel:IsShown() and not cell.buffs[1]:IsShown())
    assert(cell.label:GetWidth()==24 and cell.indicatorPlan.x==18)
    db.buffLayout="完整优先"
    R:Auras(cell)
    assert(cell.buffs[6]:IsShown() and cell.indicatorPlan.count==6)
    for _,state in ipairs({"死亡","离线"}) do
        UnitIsConnected=function() return state~="离线" end
        UnitIsDeadOrGhost=function() return state=="死亡" end
        R:Update(cell)
        assert(cell.status==state and not cell.dispel:IsShown() and not cell.buffs[1]:IsShown())
        assert(cell.label:GetWidth()==24 and cell.indicatorPlan.x==12 and cell.indicatorPlan.n==0)
        UnitIsConnected,UnitIsDeadOrGhost=connected,dead
        R:Update(cell) R:Auras(cell)
        assert(cell.dispel:IsShown() and cell.buffs[6]:IsShown() and cell.label:GetWidth()==24)
    end
    db.width,db.buffLayout,db.nameSize,GetRaidTargetIndex=width,policy,font,mark
    R:Layout()
    log("PASS: compact policy switch, same-icon buffs and recovery after death and disconnect")
end
UnitBuff=noop UnitDebuff=noop R:Auras(cell)
assert(not cell.buffs[1]:IsShown() and not cell.dispel:IsShown())
names.target="enemy" names.targettarget=cell.member
UnitCanAttack=function(_,u) return u=="target" end
R:RangeThreat()
assert(cell.threat:IsShown())
do
    local driver
    for _,f in ipairs(frames) do
        if f.source=="Raid" and rawget(f,"UNIT_COMBAT") then driver=f end
    end
    local oldEvent,oldThis,oldArg,match=event,this,arg1,UnitIsUnit
    local function changed(e,u)
        assert(rawget(driver,e),"missing "..e)
        event,this,arg1=e,driver,u
        driver:GetScript("OnEvent")()
    end
    local other=R.cells[2]
    names.targettarget=other.member
    changed("PLAYER_TARGET_CHANGED")
    assert(not cell.threat:IsShown() and other.threat:IsShown(),"previous target still marked")
    UnitIsUnit=function(a,b)
        if a=="targettarget" or b=="targettarget" then return false end
        return match(a,b)
    end
    changed("UNIT_TARGET","target")
    assert(not other.threat:IsShown(),"same-name non-member marked")
    UnitIsUnit=match
    names.mouseover,names.mouseovertarget="enemy2",cell.member
    UnitCanAttack=function(_,u) return u=="target" or u=="mouseover" end
    changed("UPDATE_MOUSEOVER_UNIT")
    assert(cell.threat:IsShown() and other.threat:IsShown(),"independent attackers lost")
    names.mouseover,names.mouseovertarget=nil,nil
    changed("UPDATE_MOUSEOVER_UNIT")
    assert(not cell.threat:IsShown() and other.threat:IsShown())
    UnitCanAttack=function(_,u) return u=="target" end
    event,this,arg1=oldEvent,oldThis,oldArg
    log("PASS: raid threat changes on target and mouseover events, confirmed victims only")
end
names.targettarget=nil
R:RangeThreat()
assert(not cell.threat:IsShown())
UnitIsDeadOrGhost=function(u) return u==cell.unit end
lib:Ress("healer",cell.member)
R:Predict(lib,noop)
assert(cell.incoming:GetText()==DFUI.L("复活中"))
lib:RessStop("healer") R:Predict(lib,noop)
assert(cell.incoming:GetText()=="")
UnitIsDeadOrGhost=noop
lib:Heal("healer",cell.member,270,1200)
R:Predict(lib,function(bar) bar:EnablePrediction() end)
assert(cell.incoming:GetText()=="+270")
lib:HealStop("healer")
assert(cell.incoming:GetText()=="" and cell.hp.predictAmount==0,"cancel left raid digits or bar")
local frameCount=table.getn(frames)
for i=1,20 do size=0 R:Layout() size=40 R:Layout() end
assert(frameCount==table.getn(frames))
log("PASS: compact grid, buff, dispel, aggro, resurrection, heal, 20 roster cycles")
local calls=0
UnitClass=function() return "战士","WARRIOR" end
SPELL_FAILED_ONLY_SHAPESHIFT="需要%s。"
GetNumShapeshiftForms=function() return 2 end
GetShapeshiftFormInfo=function(i) return "icon",i==1 and "战斗" or "防御",nil,i==2 end
CastShapeshiftForm=function(i) assert(i==2) calls=calls+1 end
DFUI.Assist.modules.autoStance=nil
dofile("modules/assist/stance.lua")
local react=DFUI.Assist.modules.autoStance.events.UI_ERROR_MESSAGE
arg1="需要战斗，防御。"
react() react()
arg1="其他错误" react()
assert(calls==1)
-- Record a user edit so this is distinct from BeforeSync's placeholder false.
DFUI:SetTempDB("Chat","playerColors",false)
assert(N:SocialColor("MAGE"))
DFUI:SetTempDB("Social","classColors",false)
assert(not N:SocialColor("MAGE"))
DFUI:SetTempDB("Social","classColors",true)
DFUI:SetTempDB("Chat","playerColors",true)
assert(N:SocialColor("MAGE")==DFUI:GetClassColor("MAGE"))
assert(not N:SocialColor("UNRECOGNIZED"))
do
    local saved,clock,zone,guild=DFUI_CharacterDB,date,GetRealZoneText,GetGuildInfo
    DFUI_CharacterDB={sets={}}
    date=function() return "26-12-13" end
    GetRealZoneText=function() return "Town" end
    GetGuildInfo=function() return "Group","Officer",0 end
    assert(N:SocialMatch("zone","Town") and N:SocialMatch("guild","Group") and N:SocialMatch("rank",0))
    assert(N:SocialMatch("race",UnitRace("player")) and not N:SocialMatch("zone",""))
    U:Friend("friend",60,"Mage",true)
    local class,lvl,last=U:Friend("friend",0,nil,false)
    assert(class=="Mage" and lvl==60 and last=="26-12-13" and DFUI_CharacterDB.sets)
    DFUI:SetTempDB("Chat","playerColors",false)
    assert(U:Friend("friend",0,nil,false)=="Mage")
    DFUI:SetTempDB("Social","classColors",false)
    assert(not U:Friend("friend",0,nil,false) and not N:SocialMatch("zone","Town"))
    DFUI:SetTempDB("Chat","playerColors",true)
    DFUI:SetTempDB("Social","classColors",true)
    DFUI_CharacterDB={}
    assert(not U:Friend("friend",0,nil,false))
    DFUI_CharacterDB,date,GetRealZoneText,GetGuildInfo=saved,clock,zone,guild
end
log("PASS: social class palette, matching fields, offline friend level/date, disabled and isolated records")
U:Remember("someone","MAGE")
local colored=N.Chat:Transform("|Hplayer:someone|h[someone]|h",{})
assert(strfind(colored,"|cffffffff",1,true))
assert(N.Chat:Transform(colored,{})==colored)
DFUI.tempDB.Chat.timestampFormat="时分秒"
DFUI.tempDB.Chat.timestampBrackets="<>"
date=function(fmt,stamp) assert(fmt=="%H:%M:%S" and stamp==50) return "01:02:03" end
assert(strfind(N.Chat:Stamp("x",50),"<01:02:03>",1,true))
DFUI:SetTempDB("Chat","history",false)
assert(not next(DFUI_ChatHistory))
local getSpell=DFUI_Libs.libspell.GetSpellIndex
DFUI_Libs.libspell.GetSpellIndex=function(self,name) if name=="known" then return 7,"spell" end end
GetSpellTexture=function(slot,book) assert(slot==7 and book=="spell") return "spellIcon" end
assert(C:PlayerTexture("known")=="spellIcon")
for name,record in pairs(DFUI_Libs.spells) do
    if record.icon=="Ability_Temp" then
        assert(C:PlayerTexture(name)=="Interface\\Icons\\INV_Misc_QuestionMark")
        C.action,C.icon,C.untilTime=name,"itemIcon",now+.65
        assert(C:PlayerTexture(name)=="itemIcon")
    end
end
C.action,C.icon,C.untilTime="bandage","itemIcon",now+.65
assert(C:PlayerTexture("bandage")=="itemIcon" and not C:PlayerTexture("unknown"))
now=now+1
assert(not C:PlayerTexture("bandage"))
DFUI_Libs.libspell.GetSpellIndex=getSpell
log("PASS: stance deduplication, class color, timestamp, history clear, spellbook, item TTL")
dofile("tests/regression.lua")(frames,runModule,log,locale)
log("PASS: "..locale.." on ".._VERSION)
