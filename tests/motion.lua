-- Lua 5.0.3 isolated visual/event replay, no saved variables or game actions.
local now,frames,events=10,{},{}
local rank="Rank 1"
local class,spell,usable,macro,aim,slot="ROGUE","Frostbolt",nil,nil,false,1
local function noop() end
local methods={SetShadowColor=noop,SetShadowOffset=noop,SetDrawLayer=noop,SetFrameStrata=noop,EnableMouse=noop,SetBlendMode=noop,SetDrawLayer=noop,
    SetTextColor=noop,SetAllPoints=noop,SetScale=noop,SetVertexColor=noop,ClearAllPoints=noop}
function methods:Show() self.hidden=nil end
function methods:Hide() self.hidden=true end
function methods:IsShown() return not self.hidden end
function methods:IsVisible() return not self.hidden and (not self.parent or self.parent:IsVisible()) end
function methods:GetWidth() return self.w or 40 end
function methods:GetHeight() return self.h or 20 end
function methods:GetCenter() return 910,80 end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:SetAlpha(a) assert(a>=0 and a<=1) self.alpha=a end
function methods:SetPoint(p,owner,rel,x,y) assert(owner) self.x,self.y=x,y end
function methods:SetText(t) self.text=t end
function methods:SetFont(path,size,flags) self.face,self.size,self.flags=path,size,flags end
methods.SetJustifyH,methods.SetJustifyV=noop,noop
function methods:SetTextColor(r,g,b) self.r,self.g,self.b=r,g,b end
function methods:SetTexture(path)
    if string.find(path,"motion",1,true) or string.find(path,"\\edges\\",1,true) then
        local file=assert(io.open(string.gsub(path,"\\","/"),"rb"))
        file:close()
    end
    self.path=path
end
function methods:SetTexCoord(...)
    for i=1,arg.n do assert(arg[i]>=0 and arg[i]<=1,arg[i]) end
    self.uv=arg
end
function methods:RegisterEvent(name)
    events[name]=events[name] or {}
    table.insert(events[name],self)
end
function methods:SetScript(name,fn) self[name]=fn end
function methods:GetScript(name) return self[name] end
function methods:GetParent() return self.parent end
function methods:SetBlendMode(mode) self.blend=mode end
function methods:SetVertexColor(r,g,b) self.r,self.g,self.b=r,g,b end
function CreateFrame(kind,name,parent)
    local frame=setmetatable({parent=parent},{__index=methods})
    if name then _G[name]=frame end
    table.insert(frames,frame)
    return frame
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
methods.CreateFontString=methods.CreateTexture
function GetTime() return now end
function UnitClass() return class,class end
function GetLocale() return arg[1] or "zhCN" end
function UnitBuff() end
function ActionButton_GetPagedID() return slot end
function IsUsableAction() return usable end
function SpellIsTargeting() return aim end
function GetActionText() return macro end
function HasAction() return true end
function IsConsumableAction() end
function GetActionTexture() return "art" end
GetSpellTexture=GetActionTexture
function GetItemInfo() return "Sword",nil,4,nil,nil,nil,nil,nil,"item" end
function GetComboPoints() return points end
local function fire(name,a,b)
    event,arg1,arg2=name,a,b
    for _,f in ipairs(events[name] or {}) do this=f f.OnEvent() end
end
local function advance(seconds)
    now=now+seconds
    for _,f in ipairs(frames) do if f.OnUpdate and f:IsVisible() then this=f f.OnUpdate() end end
end

SlashCmdList={}
DEFAULT_CHAT_FRAME={AddMessage=noop}
UIParent=CreateFrame()
UIParent.w,UIParent.h=1366,768
ITEM_QUALITY_COLORS={[4]={r=.6,g=.3,b=1}}
local btn=CreateFrame()
local checked=btn:CreateTexture()
function btn:GetName() return "ActionButton1" end
function btn:GetCheckedTexture() return checked end
local model=CreateFrame("Model","ActionButton1Cooldown",btn)
model:SetScript("OnUpdateModel",function()
    this.stopping=GetTime()>=this.start+this.duration and 1 or 0
end)
local N={Actions={buttons={[btn]={}}}}
function N:Login(fn) fn() end
function N:Before(obj,key,fn) self.before=fn end
function N:After(obj,key,fn) self.after=fn end
DFUI={Tweaks=N,NewDefaults=noop,NewCallbacks=noop,GetInfoOrCons=function() return "media\\tex\\" end,
    tempDB={Bars={enabled=true},Loot={enabled=true},Bags={enabled=true},ComboPoints={enabled=true,scale=1,yOffset=0,color={1,1,1}}}}
function DFUI:NewMod(key,priority,fn) fn() end
function DFUI.TrySetTexture(t,path) t:SetTexture(path) return t.path==path end
DFUI.ItemArt={
    Icon=function(t) t.cropped=true end,
    TryPortrait=function(t,path) t:SetTexture(path) t.round=true return true end,
    FitBorder=noop,Border=noop,
}
DFUI.LootRoll={art={Font=noop,Rim=function(t,q) t.quality=q end}}
function DFUI.TruncateToWidth(value,width) return value end
DFUI.env={HookScript=function(f,script,fn)
    local prev=f:GetScript(script)
    f:SetScript(script,function() prev() fn() end)
end}
function DFUI:ReportError(key,err) error(key..": "..err) end
DFUI_Libs={libtipscan={GetScanner=function() return {SetAction=noop,GetLine=function() return spell,rank end} end},
    libspell={GetSpellIndex=function() return 1,"spell" end}}
LOOT_ITEM_SELF="You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE="你得到了物品：%sx%d。"
LOOT_ITEM_PUSHED_SELF="You receive item: %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE="You receive item: %sx%d."
LOOT_ROLL_ROLLED_NEED_SELF="You roll a %d (Need) on: %s|Hitem:%d:%d:%d:%d|h[%s]|h%s"
LOOT_ROLL_ROLLED_GREED_SELF="你掷出了%d点（贪婪）：%s|Hitem:%d:%d:%d:%d|h[%s]|h%s"
LOOT_ROLL_YOU_WON_NO_SPAM_GREED="You won: %2$s|Hitem:%3$d:%4$d:%5$d:%6$d|h[%7$s]|h%8$s |cff818181(Greed - %1$d)|r"
ComboFrame=CreateFrame()
MainMenuBarBackpackButton=CreateFrame()
function DFUI:GetEnv() return _G end
DFUI_FONT_PATHS={BigNoodleTitling="test-face"}
DFUI.tools={TrackFont=function(fs) return fs end}
dofile("core/typography.lua")
dofile("data/motion.lua")
local driverIndex=table.getn(frames)+1
dofile("core/motion.lua")
dofile("core/motion_extra.lua")
dofile("modules/ui/combopoints.lua")
dofile("modules/loot/motion.lua")
dofile("modules/bars/motion.lua")
local M,driver=DFUI.Motion,frames[driverIndex]
do
    local host=CreateFrame()
    M.tip(host,0,100,16)
    assert(not host.dfValueTip)
    for _,amount in ipairs({.8,.15,.65,.01,.995}) do
        M.tip(host,amount,100,16)
        local t=assert(host.dfValueTip)
        assert(t:IsShown() and t.path==M.edges.."tip.tga")
        assert(t.x==amount*100 and t.w==math.min(t.x,8) and t.h==16)
        assert(t.x-t.w>=0 and t.alpha==math.min(1,t.x/3,(100-t.x)/2))
    end
    M.tip(host,1,100,16)
    assert(not host.dfValueTip:IsShown())
end
local function active(f,key) return f.dfEffects and f.dfEffects[key] and f.dfEffects[key].draw end
local function layer(f,key,n) return f.dfEffects[key].layers[n or 1] end

local b=CreateFrame()
b.cast={}
M.important(b,b.cast,true)
local start=b.dfEffects.important.start
advance(.3)
M.important(b,b.cast,true)
assert(active(b,"important") and start==b.dfEffects.important.start)
b.cast={}
advance(.01)
assert(not active(b,"important"))
points=0 fire("PLAYER_ENTERING_WORLD")
points=2 fire("PLAYER_COMBO_POINTS")
assert(layer(DFUI_ComboPoint2,"combo").motionID==19975)
fire("PLAYER_TARGET_CHANGED")
assert(not active(DFUI_ComboPoint2,"combo"))
class="DRUID" points=3 fire("PLAYER_COMBO_POINTS")
assert(layer(DFUI_ComboPoint3,"combo").motionID==19523)
points=0 fire("PLAYER_COMBO_POINTS")
assert(not active(DFUI_ComboPoint3,"combo"))
DFUI_ComboPoints:Hide()
local d={serial=12,target=true}
local v={markers=b,points={DFUI_ComboPoint1,DFUI_ComboPoint2},comboCount=1}
M.plateCombo(d,v,0)
assert(not active(b,"slash"))
v.comboCount=2 M.plateCombo(d,v,1)
assert(active(b,"slash"))
fire("PLAYER_TARGET_CHANGED") advance(.01)
assert(not active(b,"slash"))
M.interrupt(b)
assert(active(b,"interrupt"))
advance(1.01)
assert(not active(b,"interrupt"))
b.check=b:CreateTexture()
b.text=b:CreateFontString()
M.quest(b,{id=1},true)
assert(not active(b,"quest"))
M.quest(b,{id=2},false)
M.quest(b,{id=2},true)
advance(.15)
assert(b.check.w>16 and active(b,"quest"))
M.quest(b,{id=3},true)
assert(b.check.w==16 and not active(b,"quest"))
for _,id in ipairs({20880,20883,20881}) do
    M.sweep(b,id)
    for i=1,30 do advance(1/30) end
    for i=1,3 do assert(layer(b,"sweep",i).motionPage==1) end
    advance(.52)
end
M.reputation(b,true,4,10,0,500)
assert(not active(b,"gain"))
M.reputation(b,false,4,300,0,500)
assert(active(b,"gain"))
M.reputation(b,false,5,550,500,2500)
assert(active(b,"sweep") and not active(b,"gain"))
M.reputation(b,true,5,1000,500,2500)
assert(not active(b,"sweep"))
M.talent(b)
assert(layer(b,"talent").motionID==17718)
advance(1.3)
local link="|cffa335ee|Hitem:999:0:0:0|h[Sword]|h|r"
assert(not M.receipt("Other rolls 87 "..link))
assert(not M.receipt("You roll a 101 (Need) on: "..link))
assert(not M.receipt("You have selected Need for: "..link))
local kind,key,name,num=M.receipt("你掷出了87点（贪婪）："..link)
assert(kind=="roll" and key=="item:999:0:0:0" and name=="Sword" and num==87)
kind,key,name,num=M.receipt("You won: "..link.." |cff818181(Greed - 44)|r")
assert(kind=="roll" and num==44)
kind,key,name,num=M.receipt("你得到了物品："..link.."x3。")
assert(kind=="item" and num==3)
local function notice(roll)
    for _,f in ipairs(frames) do
        if active(f,"notice") and (not not f.number)==roll then return f end
    end
end
fire("CHAT_MSG_LOOT","你得到了物品："..link.."x3。")
assert(active(MainMenuBarBackpackButton,"fly") and notice(false))
local toast=notice(false)
assert(toast.count.text=="3" and toast.title.text and toast.item.r==.6)
assert(layer(toast,"notice").motionID==609618 and layer(toast,"notice",2).cropped)
assert(layer(toast,"notice",3).quality==4 and toast.h==96)
fire("CHAT_MSG_LOOT","You roll a 53 (Need) on: "..link)
assert(notice(true).number.text=="53" and notice(true).item.r==.6)
for i=1,110 do advance(.033) end
assert(not notice(true) and not notice(false))
do
    local info=GetItemInfo
    GetItemInfo=noop
    fire("CHAT_MSG_LOOT","You receive item: "..link.."x12.")
    fire("CHAT_MSG_LOOT","You receive item: "..link.."x3.")
    advance(.2)
    assert(not notice(false))
    GetItemInfo=info
    advance(.2)
    assert(notice(false)==toast and toast.count.text=="15")
    advance(3.1)
    assert(not notice(false))
end
DFUI.tempDB.Loot.no_animation=true
fire("CHAT_MSG_LOOT","You roll a 87 (Need) on: "..link)
assert(not notice(true))
assert(checked.path=="media\\tex\\motion\\15812-0-0.tga" and checked.blend=="BLEND")
for _,outcome in ipairs({"SPELLCAST_INTERRUPTED","SPELLCAST_STOP","SPELLCAST_FAILED"}) do
    fire("SPELLCAST_START","Frostbolt",1500)
    assert(active(btn,"cast") and layer(btn,"cast",2).y>0)
    advance(.1875)
    local turn=layer(btn,"cast",2)
    assert(math.abs(turn.x-turn.y)<.001 and math.abs(turn.x-btn:GetWidth()*.39*32/35)<.001)
    advance(.1875)
    assert(layer(btn,"cast",2).x>0 and layer(btn,"cast",2).y==0)
    advance(.375)
    assert(layer(btn,"cast",2).y<0 and layer(btn,"cast",2).x==0)
    if outcome=="SPELLCAST_STOP" then advance(.75) end
    fire(outcome)
    if outcome=="SPELLCAST_STOP" then
        advance(.12)
        assert(math.abs(layer(btn,"cast").alpha-.5)<.001)
        advance(.13)
    end
    assert(not active(btn,"cast") and not layer(btn,"cast",2):IsShown())
end
fire("SPELLCAST_CHANNEL_START",1500,"Frostbolt")
advance(.375)
assert(active(btn,"cast") and layer(btn,"cast",2).x<0)
fire("SPELLCAST_STOP")
fire("SPELLCAST_CHANNEL_UPDATE",375)
assert(active(btn,"cast") and layer(btn,"cast",2).x>0)
fire("SPELLCAST_CHANNEL_STOP")
assert(not active(btn,"cast"))
spell="圣光闪现"
fire("ACTIONBAR_SLOT_CHANGED",1)
N.before(1) N.after(1)
fire("SPELLCAST_START",spell,1500)
advance(.75)
assert(layer(btn,"cast",2).y<0)
fire("SPELLCAST_DELAYED",500)
assert(layer(btn,"cast",2).x>0 and layer(btn,"cast",2).y>0)
DFUI_Libs.libpredict={IsRejectedRepeat=function() return true end}
fire("SPELLCAST_FAILED")
assert(active(btn,"cast"))
DFUI_Libs.libpredict=nil
fire("ACTIONBAR_PAGE_CHANGED")
assert(not active(btn,"cast"))
fire("SPELLCAST_START",spell,1500)
advance(1.5) fire("SPELLCAST_STOP")
advance(.1)
assert(active(btn,"cast") and layer(btn,"cast").alpha<1)
fire("SPELLCAST_START",spell,1500)
assert(layer(btn,"cast").alpha==1 and layer(btn,"cast",2).y>0)
advance(.4) fire("SPELLCAST_STOP")
assert(not active(btn,"cast"))
fire("SPELLCAST_START",spell,1500)
fire("PLAYER_DEAD")
assert(not active(btn,"cast"))
fire("PLAYER_ALIVE")
spell="Frostbolt"
macro="same icon"
fire("ACTIONBAR_SLOT_CHANGED",1)
fire("SPELLCAST_START","Frostbolt",1500)
assert(not active(btn,"cast"))
macro=nil
local localized={zhCN={"压制","暴风雪"},zhTW={"壓制","暴風雪"},enUS={"Overpower","Blizzard"},
 deDE={"Überwältigen","Blizzard"},frFR={"Fulgurance","Blizzard"},esES={"Ultrapoder","Ventisca"},
 ruRU={"Превосходство","Снежная буря"},koKR={"제압","눈보라"}}
spell=localized[GetLocale()][1]
fire("ACTIONBAR_SLOT_CHANGED",1)
usable=true fire("ACTIONBAR_UPDATE_USABLE")
advance(.71)
assert(active(btn,"proc") and layer(btn,"proc",3).motionID==457294)
usable=nil fire("ACTIONBAR_UPDATE_USABLE")
assert(not active(btn,"proc"))
spell=localized[GetLocale()][2]
fire("ACTIONBAR_SLOT_CHANGED",1)
N.before(1) aim=true N.after(1)
assert(active(btn,"reticle"))
advance(1.2)
aim=false advance(.01)
assert(not active(btn,"reticle"))
N.before(1) aim=true N.after(1)
slot=2 fire("ACTIONBAR_PAGE_CHANGED")
assert(not active(btn,"reticle"))
M.interrupt(b)
SlashCmdList.DFUIMOTION("off")
assert(not driver.OnUpdate and not M.enabled)
M.combo(b)
assert(not driver.OnUpdate)
SlashCmdList.DFUIMOTION("on")
assert(M.enabled)
-- Second batch: test renderers on the real driver, never on character data.
do
    local banner=assert(M.level(40))
    local started=banner.dfEffects.level.start
    assert(banner.w==418 and banner.h==72 and banner.y==-190)
    assert(banner.number.face==DFUI.Typography.face and banner.number.g==.82 and banner.reached.g==1)
    assert(banner.number.size==(({zhCN=38,zhTW=41,koKR=36})[GetLocale()] or 32))
    advance(1.49)
    assert(banner.number.alpha==0 and banner.reached.alpha==0 and layer(banner,"level",2).alpha==0)
    advance(.26)
    M.level(40)
    assert(banner.dfEffects.level.start==started and banner.number.alpha>0)
    assert(math.abs(layer(banner,"level",2).w-209)<.01)
    advance(.5)
    local shadow=layer(banner,"level")
    assert(shadow.motionID==397908 and shadow.w==326 and shadow.h==103 and shadow.alpha==.6)
    assert(shadow.uv[3]==19/512 and shadow.uv[4]==122/512)
    assert(layer(banner,"level",2).w==418 and layer(banner,"level",3).y==-32.5)
    assert(banner.reached.alpha==1 and banner.number.alpha==1 and string.find(banner.number.text,"40"))
    advance(4.6)
    assert(banner.number.alpha==0 and layer(banner,"level",2).alpha>0)
    advance(.9)
    assert(not banner:IsShown())
    rank="Rank 2"
    fire("ACTIONBAR_SLOT_CHANGED",slot)
    assert(active(btn,"rank"))
    M.rank(slot)
    assert(active(btn,"rank"))
    advance(.4)
    assert(layer(btn,"rank").alpha>0)
    slot=3 advance(.01)
    assert(not active(btn,"rank"))
    fire("ACTIONBAR_PAGE_CHANGED")
    rank="Rank 1"
    fire("ACTIONBAR_SLOT_CHANGED",slot)
    assert(not active(btn,"rank"))
    btn.dfuiSpellBookGlow=btn:CreateTexture()
    M.mark(btn,true,{1,1,1})
    assert(active(btn,"book") and btn.dfuiSpellBookGlow.alpha==0)
    advance(.35)
    assert(layer(btn,"book").alpha>.98)
    M.mark(btn,false)
    assert(not active(btn,"book") and btn.dfuiSpellBookGlow.alpha==1)
    local map,label=CreateFrame(),CreateFrame()
    function label:GetParent() return map end
    function label:GetAlpha() return self.alpha or 1 end
    function label:GetText() return self.text end
    function label:GetFont() return "font",20,"OUTLINE" end
    function label:GetTextColor() return 1,1,1 end
    function label:GetStringWidth() return 100 end
    local function zone(name)
        map.areaName=name
        label:SetText(name)
        M.zone(map,label)
    end
    zone("Elwynn")
    local e=map.dfZoneFade
    assert(e and e.alpha==0 and label.alpha==0)
    advance(.4) zone("Elwynn")
    assert(e.alpha==1)
    zone("阿拉希高地")
    assert(e.alpha==0 and e.host.title.text=="阿拉希高地")
    local bg=e.layers[1]
    map.poiHighlight=1
    label:SetText("落锤镇")
    M.zone(map,label)
    assert(e.host:IsShown() and e.host.title.text=="落锤镇" and label.alpha==0)
    assert(map.areaName=="阿拉希高地" and label:GetText()=="落锤镇")
    map.areaName=nil
    advance(.4) M.zone(map,label)
    assert(bg.motionID==5103 and bg.alpha==1 and e.host.title.alpha==1)
    label:SetText("避难谷地")
    M.zone(map,label)
    assert(e.host.title.text=="避难谷地" and e.layers[1]==bg and label.alpha==0)
    label:SetText("") M.zone(map,label)
    assert(not e.host:IsShown() and label.alpha==1)
    label:SetText("落锤镇") M.zone(map,label)
    map.poiHighlight=nil
    zone("阿拉希高地")
    assert(e.host.title.text=="阿拉希高地" and e.layers[1]==bg and label.alpha==0)
    label:SetText("Other map addon") M.zone(map,label)
    assert(not e.host:IsShown() and label.alpha==1)
    zone("Duskwood") advance(.4) zone("Duskwood")
    zone(nil) advance(.4) zone(nil)
    assert(not e.host:IsShown() and label.alpha==1)
    local mail,icon,unread=CreateFrame(),CreateFrame(),false
    function HasNewMail() return unread end
    function icon:GetAlpha() return self.alpha or 1 end
    M.watchMail(mail,icon)
    local watcher=mail.dfMailWatcher
    fire("PLAYER_ENTERING_WORLD")
    unread=true fire("UPDATE_PENDING_MAIL")
    assert(active(watcher,"mail") and icon.alpha==0)
    advance(.42)
    assert(layer(watcher,"mail").motionPage==1)
    fire("UPDATE_PENDING_MAIL") advance(.1)
    assert(not active(watcher,"mail") and icon.alpha==1)
    advance(30)
    assert(active(watcher,"mail") and layer(watcher,"mail").motionID==22446)
    unread=false fire("UPDATE_PENDING_MAIL")
    assert(not active(watcher,"mail") and icon.alpha==1)
    unread=true fire("PLAYER_ENTERING_WORLD")
    assert(not active(watcher,"mail"))
    local aura=CreateFrame()
    aura.timerStart,aura.timerDuration,aura.dfTimedEnd=now,5,now+5
    M.expiry(aura,5,now+5) assert(not active(aura,"expiry"))
    advance(2)
    M.expiry(aura,3,now+3) assert(active(aura,"expiry"))
    advance(.6)
    M.expiry(aura,2.4,now+2.4)
    assert(layer(aura,"expiry",2):IsShown() and layer(aura,"expiry",2).edgeKey=="aura")
    assert(not layer(aura,"expiry",3))
    aura.timerStart=now
    advance(.02) assert(not active(aura,"expiry"))
    M.expiry(aura,1)
    SlashCmdList.DFUIMOTION("aura off") advance(.01)
    assert(not active(aura,"expiry"))
    SlashCmdList.DFUIMOTION("aura on")
    do
        local player=CreateFrame()
        player.icon=player:CreateTexture()
        M.expiry(player,5.1,nil,true)
        assert(not active(player,"expiry"))
        M.expiry(player,5,nil,true)
        advance(.75)
        assert(math.abs(player.icon.alpha-.55)<.01 and not layer(player,"expiry",1))
        advance(1.25)
        assert(layer(player,"expiry",2):IsShown() and not player.alpha)
        M.expiry(player,12,nil,true)
        assert(player.icon.alpha==1 and not active(player,"expiry") and not layer(player,"expiry",2):IsShown())
        M.expiry(player,1,nil,true)
        advance(.9)
        assert(player.icon.alpha<.51)
        advance(.2)
        assert(player.icon.alpha==1 and not active(player,"expiry"))
        M.expiry(player,4,nil,true)
        SlashCmdList.DFUIMOTION("aura off") advance(.02)
        assert(player.icon.alpha==1 and not active(player,"expiry"))
        SlashCmdList.DFUIMOTION("aura on")
    end
    local start,length
    function GetActionCooldown() return start,length,1 end
    local function cd(n)
        start,length=now,n
        fire("ACTIONBAR_UPDATE_COOLDOWN")
    end
    cd(1.5)
    model.start,model.duration=now,1.5
    advance(1) this=model model.OnUpdateModel()
    assert(model:IsShown() and model.stopping==0)
    advance(.5) this=model model.OnUpdateModel()
    assert(not model:IsShown() and model.stopping==1)
    cd(0)
    assert(not active(btn,"cooldown"))
    cd(4) advance(1) cd(0) advance(3)
    assert(not active(btn,"cooldown"))
    cd(4) advance(4.01)
    assert(active(btn,"cooldown"))
    local star=layer(btn,"cooldown")
    assert(star.path=="Interface\\Cooldown\\star4" and star.blend=="ADD")
    assert(star.r==.3 and star.g==.6 and star.b==1 and star.alpha==.8 and star.w<btn:GetWidth())
    advance(.15) assert(math.abs(star.alpha-.4)<.001)
    advance(.16) assert(not active(btn,"cooldown") and not star:IsShown())
    cd(5) advance(4) slot=4 advance(1)
    assert(not active(btn,"cooldown"))
    slot=3 cd(4)
    SlashCmdList.DFUIMOTION("cooldown off") advance(4)
    assert(not active(btn,"cooldown"))
    SlashCmdList.DFUIMOTION("cooldown on")
    macro="macro"
    fire("ACTIONBAR_SLOT_CHANGED",slot)
    cd(4) advance(4)
    assert(not active(btn,"cooldown"))
    model:Show()
    model.start,model.duration=now-4,4
    this=model model.OnUpdateModel()
    assert(not model:IsShown() and active(btn,"cooldown") and layer(btn,"cooldown")==star)
    macro=nil
    fire("ACTIONBAR_SLOT_CHANGED",slot)
    assert(not active(btn,"cooldown"))
    assert(not driver.OnUpdate)
end
do
    for standing=1,8 do
        local bar=CreateFrame()
        local flare=standing<=3 and 20886 or standing==4 and 20888 or 20882
        local fill=standing<=3 and 20885 or standing==4 and 20887 or 20881
        M.reputation(bar,true,standing,1,0,50)
        assert(not active(bar,"gain"))
        M.reputation(bar,false,standing,10,0,50)
        assert(layer(bar,"gain").motionID==flare)
        M.reputation(bar,true,standing-1,10,0,50)
        M.reputation(bar,false,standing,20,0,50)
        for i=1,3 do
            assert(layer(bar,"sweep",i).motionID==fill)
            assert(layer(bar,"sweep",i).motionPart==i-1)
        end
        advance(.92)
        assert(layer(bar,"sweep").motionPage==1)
        M.reputation(bar,true,standing,30,0,50)
        assert(not active(bar,"sweep"))
    end
    local host=CreateFrame()
    M.pageCorner(host,true)
    for n=0,7 do
        if n>0 then advance(1/32) end
        assert(layer(host,"corner").motionIndex==n)
    end
    advance(.15)
    M.pageCorner(host,false) advance(.125)
    assert(layer(host,"corner").motionIndex==4)
    M.pageCorner(host,true) advance(.05)
    assert(layer(host,"corner").motionIndex==5)
    M.pageCorner(host,false) advance(.3)
    assert(not active(host,"corner"))
    M.mapPing(host,host,nil,.1)
    M.mapPing(host,host,.55,0)
    assert(not active(host,"ping"))
    host:SetWidth(220) host:SetHeight(220)
    M.mapPing(host,host,.25,-.25)
    for n=0,20 do
        advance(n==0 and 1/60 or 1/30)
        local t=layer(host,"ping")
        assert(t.motionID==23552 and t.motionIndex==n and t.x==55 and t.y==-55)
    end
    M.mapPing(host,host,-.1,0)
    assert(layer(host,"ping").motionIndex==0)
    advance(.75)
    assert(not active(host,"ping"))
    assert(not M.recipeName("hello"))
    ERR_LEARN_RECIPE_S="Learned (recipe): %s."
    assert(M.recipeName("Learned (recipe): Potion.")=="Potion")
    assert(not M.recipeName("Learned (recipe): Potion!"))
    ERR_LEARN_RECIPE_S="你学会了制造%1$s。"
    assert(M.recipeName("你学会了制造|cffff0000|Hitem:1|h[药水]|h|r。")=="药水")
    local r=M.learned("recipe","Potion","potion")
    local sk=M.learned("skill","Heal","heal")
    assert(r.icon.path=="potion" and r.icon.round and sk.icon.path=="heal" and sk.icon.cropped and sk.iconRim)
    assert(layer(r,"notice").motionID==5518 and layer(sk,"notice").motionID==397908)
    advance(.45)
    assert(M.learned("recipe","Potion","potion")==r and layer(r,"notice",3).x<0)
    local second=M.learned("skill","Blast","frost")
    local third=M.learned("skill","Blink","blink")
    assert(sk.y-second.y>=191 and second.y-third.y>=191 and -third.y+124<768)
    local level=M.level(51)
    assert(level and -r.y>=310)
    local recipe=M.learned("recipe","Other","other")
    assert(r.y-recipe.y>=89)
    DFUI.tempDB.Loot.no_animation=false
    fire("CHAT_MSG_LOOT","You receive loot: "..link..".")
    assert(toast.count.text=="" and recipe.y-toast.y>=89)
    for i=1,2 do fire("CHAT_MSG_LOOT","You receive loot: "..link..".") end
    for i=1,3 do fire("CHAT_MSG_LOOT","You roll a 53 (Need) on: "..link) end
    assert(M.notices.item[2].x-toast.x>=312 and M.notices.item[2].y-M.notices.item[3].y>=96)
    assert(toast.x-M.notices.roll[3].x>=294)
    advance(3.6) assert(not sk:IsShown() and r:IsShown())
    advance(1.6) assert(not r:IsShown())
    M.pageCorner(host,true)
    M.mapPing(host,host,0,0)
    M.learned("recipe","New")
    SlashCmdList.DFUIMOTION("off")
    assert(not active(host,"corner") and not active(host,"ping") and not r:IsShown())
    assert(not M.learned("skill","Fake") and not M.recipeName("你学会了制造药水。"))
    SlashCmdList.DFUIMOTION("on")
end
print("PASS motion data, state changes, isolated clock and cleanup",GetLocale())
