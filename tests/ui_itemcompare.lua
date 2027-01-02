-- Lua 5.0.3, client-free tests. Real TOC, scanner, login hooks, callbacks and renderer.
local log=print
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
local frames=assert(loadstring(string.sub(src,1,string.find(src,"local N=DFUI.Tweaks",1,true)-1).."\nreturn frames"))()
DFUI:InitTempDB()
local C=DFUI.ItemCompare
local db=DFUI.tempDB
db.Items.vendorPrice=false
local en=GetLocale()=="enUS"
INVTYPE_FINGER=en and "Finger" or "手指"
INVTYPE_TRINKET=en and "Trinket" or "饰品"
local function stat(n,name)
    return "+"..n.." "..name
end
local int,sta,str=en and "Intellect" or "智力",en and "Stamina" or "耐力",en and "Strength" or "力量"
local items={}
local function item(k,kind,name,...)
    local key="item:"..k
    local rows={name,_G["INVTYPE_"..kind] or kind}
    for _,line in ipairs(arg) do table.insert(rows,line) end
    items[key]={rows=rows,kind="INVTYPE_"..kind}
    return key
end
local ring=item(1,"FINGER","紫晶戒指",stat(12,int),stat(8,sta))
local r1=item(2,"FINGER","星辉指环",stat(8,int),stat(6,sta))
local r2=item(3,"FINGER","月影指环",stat(14,int),stat(5,sta))
local staff=item(4,"2HWEAPON","双手剑",stat(20,str))
local main=item(5,"WEAPON","单手剑",stat(12,str))
local shield=item(6,"SHIELD","盾牌",stat(6,str))
local off=item(7,"WEAPONOFFHAND","副手剑",stat(9,str))
local enchanted=item("2:244:0:0","FINGER","星辉指环",stat(8,int),stat(6,sta),stat(4,int))
local fallback=item("2:244:0:1","FINGER","星辉指环",stat(8,int),stat(6,sta))
local unique=item("2:0:0:1","FINGER","惟一",en and "Unique" or "唯一",stat(2,int))
local worn={[11]=r1,[12]=r2,[16]=main,[17]=shield}
local pending,uncached,shift,scans=nil,nil,true,0
local bag={ring,main,shield,off}
function GetContainerNumSlots(b) return b==0 and table.getn(bag) or 0 end
function GetContainerItemLink(b,i) return bag[i] end
function GetContainerItemInfo() return "icon",1,false,4 end
function GetItemInfo(key)
    local v=items[key]
    if v and key~=uncached then return v.rows[1],key,4,55,"Gear","Type",1,v.kind end
end
function GetInventorySlotInfo(name)
    for i,s in ipairs(DFUI.Equipment.slots) do if name==s.."Slot" then return i end end
    error(name)
end
function GetInventoryItemLink(u,i) return u=="target" and ring or worn[i] end
function GetInventoryItemTexture(u,i) return (i==pending or worn[i]) and "texture" end
function GetInventoryItemCount() return 1 end
function GetScreenWidth() return 1024 end
function GetScreenHeight() return 768 end
function IsShiftKeyDown() return shift end
function GetBindingKey() return "F8" end
function GetMerchantItemLink() return ring end
function GetLootSlotLink() return ring end
function GetQuestItemLink() return ring end
GetMerchantItemInfo=noop GetLootSlotInfo=noop GetQuestItemInfo=noop
local old=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=old(kind,name)
    f.lines={}
    function f:IsVisible() return self.shown end
    f.IsShown=f.IsVisible
    function f:Show() self.shown=true end
    function f:Hide()
        if self.shown then self.hides=(self.hides or 0)+1 end
        local before=this
        if self.shown and self:GetScript("OnHide") then this=self self:GetScript("OnHide")() end
        this=before
        self.shown=false
    end
    function f:SetText(v) self.text=v end
    function f:GetText() return self.text end
    function f:SetTexture(v) self.texture=v end
    function f:SetPoint(...) self.point=arg end
    function f:SetOwner(owner) self.owner=owner end
    function f:GetEffectiveScale() return self.scale or 1 end
    function f:GetLeft() return self.left or 100 end
    function f:GetTop() return self.top or 700 end
    function f:GetRight() return self:GetLeft()+self:GetWidth() end
    function f:GetWidth() return self.width or 165 end
    function f:GetHeight() return 16*self:NumLines()+12 end
    function f:SetWidth(w) self.width=w end
    function f:GetStringWidth() return 83 end
    function f:NumLines() return table.getn(self.lines) end
    function f:ClearLines() self.clears=(self.clears or 0)+1 self.lines={} end
    function f:AddLine(text,r,g,b)
        table.insert(self.lines,{text,r,g,b})
        local key=name.."TextLeft"..self:NumLines()
        local line=_G[key] or CreateFrame(nil,key)
        line:SetText(text)
        line:Show()
    end
    function f:AddDoubleLine(k,v) self:AddLine(k) end
    function f:SetHyperlink(k)
        if name=="DFUI_ScanItemCompare" then scans=scans+1 end
        self:ClearLines()
        for _,line in ipairs(items[k].rows) do self:AddLine(line) end
        self:Show()
    end
    function f:SetInventoryItem(u,i)
        local k=GetInventoryItemLink(u,i)
        if k then self:SetHyperlink(k) return 1,nil,3 end
    end
    function f:SetBagItem(b,i) self:SetHyperlink(bag[i]) return 7,nil,9 end
    function f:SetMerchantItem() self:SetHyperlink(ring) end
    f.SetLootItem=f.SetMerchantItem
    f.SetQuestItem=f.SetMerchantItem
    return f
end
local function tip(name) return CreateFrame("GameTooltip",name) end
local g,ref,atlas=tip("GameTooltip"),tip("ItemRefTooltip"),tip("AtlasLootTooltip")
tip("ShoppingTooltip1") tip("ShoppingTooltip2")
-- 1.12 GameTooltip.xml hides both stock shopping frames on every Hide.
g:SetScript("OnHide",function() ShoppingTooltip1:Hide() ShoppingTooltip2:Hide() end)
for _,f in ipairs(frames) do
    if f.source=="modules/bags/prices.lua" and f.PLAYER_LOGIN then f:GetScript("OnEvent")() end
end
local fn=DFUI.modules.ItemCompare.func
setfenv(fn,DFUI:GetEnv())
fn()
local a,b=DFUICompareTooltip1,DFUICompareTooltip2
local checker=frames[table.getn(frames)]
local function tick(ev,unit)
    this=checker
    if ev then event,arg1=ev,unit checker:GetScript("OnEvent")() end
    arg1=.11
    checker:GetScript("OnUpdate")()
end
local function find(t,text)
    local _,_,n,k=string.find(text,"^([+-]%d+%.?%d*%%?) (.*)$")
    text=n and n.." "..DFUI.L(k) or DFUI.L(text)
    for _,l in ipairs(t.lines) do if l[1]==text then return l end end
end
local function has(t,text)
    local l=find(t,text)
    if not l then for _,r in ipairs(t.lines) do log(t:GetName(),r[1]) end error("missing "..text) end
    return l
end
local function show(k)
    g:SetHyperlink(k)
    tick()
end
function GetItemLevel(id) return 60+id end
local x,y,z=g:SetBagItem(0,1)
assert(x==7 and y==nil and z==9)
tick()
assert(a.compareLabel.text:GetText()==DFUI.L("已装备").." · "..DFUI.L("戒指").." 1" and b.compareLabel.text:GetText()==DFUI.L("已装备").." · "..DFUI.L("戒指").." 2")
assert(a.compareLabel.bg.texture==C.texture and a.lines[1][1]=="星辉指环")
for i,t in ipairs({g,a,b}) do
    assert(_G[t:GetName().."TextLeft2"]:GetText()=="|cffffd100"..string.format(DFUI.L("物品等级 %d"),60+i).."|r\n"..INVTYPE_FINGER)
end
has(a,string.format(DFUI.L("替换%s 后"),DFUI.L("戒指").." 1"))
assert(has(a,"+4 智力")[3]>.9 and has(b,"-2 智力")[2]==1)
has(a,"+2 耐力") has(b,"+3 耐力")
assert(not find(g,"商人收购价"))
local reads,n=scans,a:NumLines()
for i=1,15 do tick() end
assert(scans==reads and a:NumLines()==n and a.point[1]=="TOPLEFT")
local function refreshBag(rounds)
    local ha,hb,ca,cb=a.hides,b.hides,a.clears,b.clears
    local reads=scans
    for i=1,rounds do
        g:Hide()
        g:SetOwner(UIParent,"ANCHOR_RIGHT")
        g:SetBagItem(0,1)
        assert(a.shown and b.shown,"comparison disappeared between refresh and next poll")
        g.left=100+math.mod(i,2)
        tick("UNIT_INVENTORY_CHANGED","player")
        assert(a.hides==ha and b.hides==hb and a.clears==ca and b.clears==cb,"comparison was rebuilt")
    end
    assert(scans==reads,"unchanged item was rescanned")
end
refreshBag(40)
g.left,g.top=845,765 tick()
assert(a.point[1]=="TOPRIGHT" and a.point[5]<0 and scans==reads)
g.left,g.top,g.width=212,144,600 tick()
assert(not b:IsShown() and a.compareLabel.text:GetText()==DFUI.L("装备对比"))
has(a,"+4 智力") has(a,"-2 智力")
assert(a.dfCompareRule1.shown and a.dfCompareRule2.shown and not b.compareLabel.shown)
g.left,g.width,g.top=72,880,570 tick()
assert(a.point[1]=="TOPLEFT" and a.point[3]=="BOTTOMLEFT")
g.left,g.top,g.width=100,700,165 tick()
assert(b:IsShown())
g.scale,a.scale,b.scale=1.25,1.2,1.2 tick()
assert(a.point[5]<0 and b.point[4]>a.point[4] and scans==reads)
g.scale,a.scale,b.scale=1,1,1 tick()
worn[11]=enchanted tick()
assert(a.lines[a:NumLines()-1][1]==string.format(DFUI.L("替换%s 后"),DFUI.L("戒指").." 1")) -- +4 is still printed on the item's own enchant line.
has(a,"+2 耐力")
assert(C:Read(enchanted).values.int==12 and C:Read(fallback).values.int==12)
worn[11]=nil pending=11 tick("UNIT_INVENTORY_CHANGED","player")
assert(not a:IsShown() and not find(b,"+3 耐力"))
pending=nil tick()
has(a,"填入空槽") has(a,"+12 智力") has(b,"+3 耐力")
worn[11],worn[12]=r1,nil tick("UNIT_INVENTORY_CHANGED","player")
assert(a.compareLabel.text:GetText()==DFUI.L("空槽").." · "..DFUI.L("戒指").." 2")
show(unique) has(a,"唯一装备冲突")
worn[12]=r2
show(r1) has(a,"已比较属性无变化")
log("PASS: two ring deltas, headers, colors, cached anchors, summary, enchants, empty/uncached and unique")
show(staff)
has(a,"替换主副手后") has(a,"+2 力量")
assert(b.lines[1][1]=="盾牌" and not find(b,"+2 力量"))
worn[16],worn[17]=staff,nil
show(main)
has(a,"仅换主手，副手留空") has(a,"-8 力量")
C:Cycle() has(a,"-2 力量") assert(b.compareLabel.text:GetText()==DFUI.L("若同时装备").." · "..DFUI.L("副手"))
C:Cycle() has(a,"-8 力量") assert(not b:IsShown())
show(shield) has(a,"需搭配主手")
C:Cycle() has(a,"-2 力量") assert(b.compareLabel.text:GetText()==DFUI.L("若同时装备").." · "..DFUI.L("主手"))
worn[16],worn[17]=main,off
show(main) has(b,"+3 力量")
worn[17]=shield tick("UNIT_INVENTORY_CHANGED","player") assert(not b:IsShown())
local wand=item(8,"RANGEDRIGHT","Wand","(9.4 damage per second)")
worn[18]=item(9,"RANGEDRIGHT","Wand","（每秒伤害8.7）")
show(wand) has(a,"+0.7 每秒伤害")
local magic=item(10,"HEAD","Spell","|cffffffff+3 敏捷|r","+5 Spirit","+8 Fire Resistance","5点护甲",
    "装备： 使你的物理攻击和法术击中敌人的几率提高1%。","装备： 提高所有法术和魔法效果所造成的伤害和治疗效果，最多33点。",
    "Equip: Increases attack power by 12.","Equip: Improves your chance to get a critical strike by 1%.",
    "装备： 每5秒恢复4点法力值。","使用：法术伤害提高100点。","Brilliant Wizard Oil (12 min)",
    "套装甲（2/5）","装备： 使你击中目标的几率提高10%。","+25 敏捷")
local info=C:Read(magic)
local v=info.values
assert(info.partial and v.agi==3 and v.spi==5 and v.fireRes==8 and v.armor==5)
assert(v.hit==1 and v.spellHit==1 and v.power==33 and v.heal==33 and v.ap==12 and v.crit==1 and v.mp5==4)
local caster=item(801,"HEAD","Caster","Equip: Improves your chance to get a critical strike with spells by 2%.",
    "装备： 使你的法术造成致命一击的几率提高1%。","Equip: Restores 6 mana per 5 sec.",
    "装备： 每5秒回复4点法力值。","Equip: Chance on hit: Restores 30 mana per 5 sec.")
local bonuses=C:Read(caster).values
assert(bonuses.spellCrit==3 and bonuses.mp5==10 and not bonuses.crit)
do
    local mixed=C:Read(item("802:2715:0:0","HEAD","治疗","治疗+31点，每5秒回复5点法力值")).values
    assert(mixed.heal==31 and mixed.mp5==5,"composite enchant")
    local oil=C:Read(item("803:2628:0:0","WEAPON","Oil","Brilliant Wizard Oil (5 min)"))
    assert(oil.partial and not oil.values.power and not oil.values.spellCrit,"temporary oil in link")
    local same=C:Read(item("804:2565:0:0","HEAD","MP5","装备： 每5秒恢复4点法力值。")).values
    assert(same.mp5==8,"independent item and enchant")
    local printed=C:Read(item("805:2715:0:0","HEAD","治疗","治疗+31点，每5秒回复5点法力值","装备： 每5秒恢复5点法力值。")).values
    assert(printed.heal==31 and printed.mp5==10,"only printed enchant is duplicate")
    local raw=C:Read(item("806:0:0:0","HEAD","治疗","治疗+31点，每5秒回复5点法力值")).values
    assert(raw.heal==31 and raw.mp5==5,"printed without fallback")
    local scope=C:Read(item("807:2523:0:0","RANGED","Scope","Scope (+3% Ranged Hit)")).values
    assert(not scope.hit and scope.rangedHit==3)
    local nature=C:Read(item("808:2286:0:0","HEAD","Nature")).values
    assert(nature.nature==26 and not nature.heal and not nature.power)
    local enArc=C:Read(item("809:2080:0:0","HEAD","Arcane","+3 Arcane Spell Damage","+8 Mana every 5 sec.")).values
    local cnArc=C:Read(item("810:2080:0:0","HEAD","奥术","+2 奥术法术伤害")).values
    assert(enArc.arcane==3 and cnArc.arcane==3 and enArc.mp5==8)
    for _,case in ipairs({
        {440,0,"提高治疗效果 +12","Healing +12",{heal=18}},
        {444,0,"提高自然效果 +13","Nature Damage +13",{nature=9}},
        {2095,1815,"+24 奥术法术伤害","+24 Arcane Spell Damage",{arcane=17}},
        {2116,1836,"+54 奥术法术伤害","+54 Arcane Spell Damage",{arcane=58}},
        {2267,1987,"+53 冰霜法术伤害","+53 Frost Spell Damage",{frost=56}},
        {2277,1997,"+13 自然法术伤害","+13 Nature Spell Damage",{nature=9}},
        {2290,2010,"+31 自然法术伤害","+31 Nature Spell Damage",{nature=26}},
        {2434,2138,"每5秒恢复9点生命值","+9 Health every 5 sec.",{}},
        {2544,0,"治疗和法术伤害 +12","Healing and Spell Damage +12",{power=12,heal=13}},
        {2611,0,"随机使用 - 全部15种法术","REUSE Random - 15 Spells All",{power=18,heal=18}}
    }) do
        local fields={case[1]..":0"}
        if case[2]>0 then table.insert(fields,"0:"..case[2]) end
        for _,f in ipairs(fields) do
            for i=3,5 do
                local actual=C:Read(item("820:"..f..":0","HEAD","Check",i==5 and "Durability" or case[i])).values
                for k,n in pairs(case[5]) do assert(actual[k]==n,f.." "..k.." "..tostring(actual[k])) end
                for k,n in pairs(actual) do assert(case[5][k]==n,f.." unexpected "..k) end
            end
        end
    end
    local both=C:Read(item("821:440:1815:0","HEAD","Both","Healing +12","+24 Arcane Spell Damage","Healing +12")).values
    assert(both.arcane==17 and both.heal==30)
    local plain=C:Read(item("822:0:0:1815","HEAD","Plain","+24 Arcane Spell Damage")).values
    assert(plain.arcane==24)
    local placeholder=C:Read(item("823:0:2611:0","HEAD","Plain","REUSE Random - 15 Spells All")).values
    assert(not placeholder.power and not placeholder.heal)
end
local resist=item(101,"CHEST","Armor",en and "+4 to All Resistances" or "+4 所有抗性",
    en and "+8 Fire Resistance" or "+8 火焰抗性")
local rv=C:Read(resist).values
assert(rv.fireRes==12 and rv.natureRes==4 and rv.shadowRes==4 and rv.arcaneRes==4 and rv.frostRes==4)
show(magic) has(a,"仅比较固定属性") has(a,"+1% 法术命中")
local unknown=item(11,"NECK","未知","+999 神秘效果")
show(unknown) assert(not find(a,"已比较属性无变化"))
local ambiguous=item(12,"FINGER","条件","Equip: +12 Intellect during combat",stat(10,sta))
show(ambiguous) has(a,"+4 耐力") assert(not find(a,"-8 智力"))
local trinket=item(13,"TRINKET","饰品","装备： +32 攻击强度。")
worn[13]=item(14,"TRINKET","旧饰品","装备： 攻击强度提高20点。")
worn[14]=item(15,"TRINKET","旧饰品2","Equip: Increases attack power by 40.")
show(trinket) has(a,"+12 攻击强度") has(b,"-8 攻击强度")
-- The reported bag hover, including two different replacement results.
bag[1]=item(60559,"TRINKET","仇恨齿轮","120点护甲","+12 耐力","+5 火焰抗性")
worn[13]=item(201,"TRINKET","黑手饰物","装备： 使你造成致命一击的几率提高2%。")
worn[14]=item(202,"TRINKET","道德吊坠","+44 耐力","-1 精神")
g:SetBagItem(0,1) tick()
refreshBag(100)
has(a,"-2% 暴击") has(b,"-32 耐力") has(a,"+120 护甲") has(b,"+120 护甲")
assert(a.compareLabel.shown and b.compareLabel.shown)
-- The Adventure Guide uses a raw 1.12 item string, not a bag slot.
g:Hide()
local journalLink=item("60559:0:0:0","TRINKET","仇恨齿轮","120点护甲","+12 耐力","+5 火焰抗性")
g:SetOwner(UIParent,"ANCHOR_RIGHT")
g:SetHyperlink(journalLink)
g:AddLine("Shift")
g:Show()
tick()
has(a,"-2% 暴击") has(b,"-32 耐力") has(a,"+120 护甲") has(b,"+120 护甲")
shift=false tick() assert(g.shown and not a.shown and not b.shown)
shift=true tick() assert(a.shown and b.shown)
g:Hide() this=checker arg1=.01 checker:GetScript("OnUpdate")()
assert(not a.shown and not b.shown,"real leave must close both by the next frame")
bag[1]=ring
log("PASS: 40 ring and 100 trinket bag refreshes without hide, refill or rescan, Shift release and real leave")
local long=item(16,"FINGER","长套装",stat(8,int),"Set (2/8)")
for i=1,55 do table.insert(items[long].rows,"Set: +7 Spirit") end
worn[11]=long show(ring)
assert(a.compareLabel.text:GetText()==DFUI.L("装备对比") and not b.shown)
has(a,"+4 智力") assert(not find(a,"-7 精神"))
worn[11]=r1
local failed=item(17,"HEAD","加载中")
items[failed].rows={"加载中"}
reads=scans show(failed)
for i=1,20 do tick() end
assert(scans-reads==5)
log("PASS: combined hands, pairing/cycling, dual wield, same type DPS, bilingual effects, exclusions")
shift=false tick() assert(not a.shown and g.shown)
DFUI:SetTempDB("ItemCompare","alwaysCompare",true)
g:SetInventoryItem("player",11) tick() assert(not a.shown)
shift=true tick() assert(a.shown,"manual comparison still allowed")
shift=false tick() assert(not a.shown and not b.shown)
g:SetInventoryItem("target",11) tick() has(a,"+4 智力")
g:ClearLines()
g:AddLine("Unrelated tooltip")
this=checker arg1=.01 checker:GetScript("OnUpdate")()
assert(not a.shown and not b.shown and not a.compareLabel.shown,"reused tooltip kept stale comparison")
for _,method in ipairs({"SetMerchantItem","SetLootItem","SetQuestItem"}) do
    g[method](g,1,1) tick() has(a,"+4 智力")
end
g:Hide() tick() assert(not a.shown)
ref:SetHyperlink(ring) tick() assert(a.point[2]==ref and a.owner==UIParent) has(a,"+4 智力")
atlas:SetHyperlink(ring) tick() assert(a.point[2]==atlas) has(a,"+4 智力")
atlas:Hide() ref:Hide()
local atlas2=tip("AtlasLootTooltip2")
tick("ADDON_LOADED","AtlasLoot")
atlas2:SetHyperlink(ring) tick() has(a,"+4 智力") assert(a.point[2]==atlas2)
atlas2:Hide()
uncached=ring show(ring) assert(not find(a,"+4 智力"))
uncached=nil tick() has(a,"+4 智力")
DFUI:SetTempDB("ItemCompare","showDelta",false)
tick() assert(a.shown and b.shown and not find(a,"+4 智力") and not a.dfCompareRule1.shown)
DFUI:SetTempDB("ItemCompare","enableItemCompare",false)
assert(not checker.shown and not a.shown and not b.shown and g.shown)
do
    local key,calls=C.Key,0
    C.Key=function(link) calls=calls+1 return key(link) end
    C:Capture(g,ring)
    assert(calls==0 and not C.collecting)
    DFUI:SetTempDB("ItemCompare","enableItemCompare",true)
    C:Capture(g,ring)
    assert(calls==1 and C.collecting)
    C.Key=key
end
log("PASS: self suppression, inspect, merchant, loot, quest, chat, AtlasLoot, cache recovery, settings",GetLocale())

-- Check the actual settings sample against the same two replacements.
local P=DFUI.gui.Samples
P.canvas,P.labels=CreateFrame(),CreateFrame()
P.nt,P.nf=0,0
function DFUI.TruncateToWidth(s) return s end
db.ItemCompare.enableItemCompare=true
db.ItemCompare.showDelta=true
assert(P:Tooltip(3)=="始终对比")
local texts,labels={},0
for i=1,P.nf do texts[P.texts[i]:GetText()]=true end
for i=1,P.nt do if P.textures[i].texture==C.texture then labels=labels+1 end end
local intelligence,stamina=DFUI.L("智力"),DFUI.L("耐力")
assert(labels==2 and texts[DFUI.L("已装备").." · "..DFUI.L("戒指").." 2"] and texts[DFUI.L("月影指环")])
assert(texts["+4 "..intelligence] and texts["-2 "..intelligence] and texts["+3 "..stamina] and texts["+2 "..stamina])
P.nt,P.nf=0,0
db.ItemCompare.showDelta=false
db.ItemCompare.alwaysCompare=false
assert(P:Tooltip(3)=="Shift · 装备对比")
for i=1,P.nf do assert(P.texts[i]:GetText()~="-2 "..intelligence) end
log("PASS: live double-ring sample, two original label textures, both modes and hidden deltas")
