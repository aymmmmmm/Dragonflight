-- Use real TOC, template helpers and the same editor harness as settings v2.
local log=print
if arg[4]=="fix" then DFUI_TEST_TOC="Dragonflight-Fix.toc" end
if arg[5]=="settings" then
    DFUI_TEST_V2_FIXTURE=true
    local base,W,S,sample,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
    function UnitAffectingCombat() return false end
    function GetNumSpellTabs() return 0 end
    local alerts=DFUI.SkillAlerts
    alerts:Init()
    local function launcherRow(page)
        local i,top=1,10
        if page=="动作条" then
            -- Binding shortcuts precede the manager only on the action bar page.
            local shortcuts=W.bindingActions
            assert(shortcuts and W.visible[1]==shortcuts and shortcuts.yTop==top and shortcuts:IsShown(),page)
            i,top=2,top+shortcuts:GetHeight()
        end
        local row=W.visible[i]
        assert(row and row.text and type(row.text)=="table" and
            string.find(row.text:GetText() or "","/dfalerts",1,true),page.." missing cooldown launcher")
        assert(row.yTop==top and row.other:IsShown() and row.button:IsShown(),page)
        return row
    end
    for _,simple in ipairs({true,false}) do
        DFUI_CUR_PROFILE.__simple=simple
        for _,page in ipairs({"模块开关","动作条与战斗","动作条","战斗提示"}) do
            if W.objectButtons[page] then fire(W.objectButtons[page],"OnClick") else W:Open(page) end
            local entry=launcherRow(page)
            local launcher=entry.button
            fire(launcher,"OnClick")
            assert(alerts.panel and alerts.panel:IsShown() and alerts.panel.inset:IsShown() and alerts.panel:GetWidth()==399)
            alerts.panel:Hide()
            fire(entry.other,"OnClick")
            local p=alerts.options
            assert(p:IsShown())
            if not alerts.db.enabled then fire(p.switch,"OnClick") end
            assert(alerts.db.enabled and not p.open.dfDisabled)
            fire(p.open,"OnClick")
            assert(alerts.panel:IsShown() and not p:IsShown())
            alerts.panel:Hide()
        end
    end
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        for _,scale in ipairs({.8,1}) do
            viewport(size[1],size[2],scale)
            for _,page in ipairs({"模块开关","动作条"}) do
                fire(W.objectButtons[page],"OnClick")
                local row=launcherRow(page)
                assert(string.find(row.text:GetText(),alerts.L.title,1,true),page)
            end
        end
    end
    for _,q in ipairs({"技能提醒","冷却管理器","/dfalerts",alerts.L.title,alerts.L.manager,alerts.L.advanced}) do
        W:Search(q)
        assert(S.results[1] and S.results[1].action=="skillAlerts",q)
        local row=assert(W.resultRows[1])
        fire(row.button,"OnClick")
        assert(alerts.options:IsShown(),q)
        alerts.options:Hide()
        W:ExitSearch()
    end
    S.pendingOnly=true
    assert(not S:Find("/dfalerts")[1])
    S.pendingOnly=nil
    log("PASS settings launch",GetLocale())
    return
end
local file=assert(io.open("tests/ui_settings.lua"))
local src=file:read("*a") file:close()
local cut=assert(string.find(src,"-- Enumerate the actual",1,true))
local frames,fire=assert(loadstring(string.sub(src,1,cut-1).." return frames,fire"))()
local A=assert(DFUI.SkillAlerts)
local now,start,duration=100,0,0
local buff,target,dead,combat
local function eventAt(ev,arg)
    event,arg1=ev,arg
    fire(A.driver,"OnEvent")
end
local sounds={}
function PlaySound(name) table.insert(sounds,name) end
function GetTime() return now end
function UnitHealth() return dead and 0 or 100 end
function UnitIsDeadOrGhost(u) return u=="player" and dead end
function UnitAffectingCombat() return combat end
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "Frost","icon",0,2 end
function GetSpellName(i) return "Frost Nova","Rank "..i end
local bagReads=0
function GetInventoryItemLink(u,i)
    if i==1 then return "item:91[Helmet]" end
    if i==13 or i==14 then return "item:"..i.."[Worn"..i.."]" end
end
function GetContainerItemLink(b,i)
    if i==1 then return "item:5512[Healthstone]" end
    if i==2 or i==3 then return "item:13446[Potion]" end
    return "item:"..(910000+i).."[Pet or food]"
end
function GetContainerNumSlots(b) return b==0 and 32 or 0 end
function GetInventoryItemTexture() return "art" end
function GetContainerItemInfo() bagReads=bagReads+1 return "art" end
function MouseIsOver() return false end
function GetSpellTexture() return "nova" end
function GetSpellCooldown(i) assert(i==2) return start,duration,1 end
function CooldownFrame_SetTimer(f,t,d) f.cdStart=t f.cdTotal=d end
function GetPlayerBuff(i,kind) if i==0 and buff and kind=="HELPFUL" then return 7 end return -1 end
function GetPlayerBuffApplications() return 3 end
function GetPlayerBuffTimeLeft() return buff-now end
function GetPlayerBuffTexture() return "art" end
function UnitExists(u) return u~="target" or target~=nil end
function DFUI_Libs.libdebuff:Snapshot() return {} end
function DFUI_Libs.libunitscan:Guid() return target==3 and 2 or target end
function DFUI_Libs.libdebuff:UnitDebuff(u,i)
    if target and i==1 then
        if target==1 then return "Dot",1,"dot",1,nil,12,9 end
        if target==2 then return "Dot",1,"dot",1 end
    end
end
local w,h,scale=1366,768,1
function UIParent:GetWidth() return w/scale end
function UIParent:GetHeight() return h/scale end
function UIParent:GetEffectiveScale() return scale end
function UIParent:GetFrameLevel() return 0 end
local make=CreateFrame
function CreateFrame(k,name,parent,template)
    local frame=make(k,name,parent,template)
    if k=="StatusBar" then
        function frame:SetStatusBarColor(...) self.statusRGB=arg end
        function frame:SetStatusBarTexture(path) self.material=path end
    end
    function frame:IsVisible() return self:IsShown() and (self.parent==UIParent or not self.parent or self.parent:IsVisible()) end
    function frame:GetCenter() return w/scale/2+17,225 end
    function frame:EnableMouse(v) self.mouse=v end
    return frame
end
BOOKTYPE_SPELL="spell"
DFUI_CharacterDB={keep="old"}
DFUI.Tweaks.Actions.buttons={}
A:Init()
-- Deliberately mixed-language fixture to exercise exact-name tracking on every locale.
A.spells[999999]={name="Frost Nova",icon="nova"}
table.insert(A.extra,999999)
function A.scan:SetPlayerBuff(i) assert(i==7) end
function A.scan:GetLine() return "Aura" end
assert(not A.running and not DFUI_CharacterDB.skillAlerts)
do
    local good=A:Defaults()
    assert(A:ReadLayout(good)==good and not A:ReadLayout("invalid").enabled)
    good.groups[4].barHeight,good.groups[4].barColor=7,16777216
    local repaired=A:ReadLayout(good)
    assert(not repaired.groups[4].barHeight and not repaired.groups[4].barColor)
    assert(good.groups[4].barHeight==7 and good.groups[4].barColor==16777216)
    local bad={enabled=true,shortcutPos={x="bad"},groups={{x=33,limit=0},false},order="bad",
        items={false,[3]={kind="spell",name="Test",group=1,rules={false,{trigger="ready",effect="flash"}}},
        [4]={kind="item",name="Missing ID"}}}
    local fixed=A:ReadLayout(bad)
    assert(fixed.enabled and fixed.groups[1].x==33 and fixed.groups[1].limit==12 and fixed.groups[4].size==30)
    assert(not fixed.order and not fixed.shortcutPos and table.getn(fixed.items)==1)
    assert(fixed.items[1].name=="Test" and fixed.items[1].rules[1].color==1)
    assert(bad.groups[1].limit==0 and not bad.items[3].rules[2].color and bad.order=="bad")
end
assert(SlashCmdList.DFUISKILLALERTS)
SlashCmdList.DFUISKILLALERTS()
local f=assert(A.panel)
-- The settings tab, watch and hover rims share one indexed texture.
do
    local function cell(t,x,y,w,h)
        assert(string.find(t.path,"spells.tga",1,true))
        assert(t.uv[1]==x/256 and t.uv[2]==(x+w)/256 and t.uv[3]==y/256 and t.uv[4]==(y+h)/256)
    end
    cell(A.shortcut.icon,0,0,117,128)
    cell(A.shortcut.tick,0,0,117,128)
    assert(A.shortcut.icon:GetWidth()*128==A.shortcut.icon:GetHeight()*117)
    cell(f.tabs[1].icon,0,128,64,64)
    cell(f.tabs[2].hover,128,0,110,120)
    cell(f.layout.hover,69,128,44,40)
    assert(f.layout.arrow.x==f.layout.hover.x and f.layout.arrow.y==f.layout.hover.y)
    assert(f.layout.x+f.layout:GetWidth()<f.manager.x and f.manager.x+f.manager:GetWidth()<f.undo.x)
    for i=1,10 do assert(A.L.sectionHelp[i] and A.L.sectionHelp[i]~="") end
    local help=f.headers[2].help
    assert(help.heading==A.L.utility and help.body==A.L.sectionHelp[2] and help.x+help:GetWidth()<=316)
    local original=ToggleGameMenu
    fire(help,"OnClick")
    assert(ToggleGameMenu~=original and not f.fold[2])
    fire(help,"OnClick")
    assert(ToggleGameMenu==original and not f.fold[2])
end
-- Inspect before even a single redraw. Both placeholder types start visible on 1.12.
for _,c in ipairs({1,2,5,6}) do
    local empty=c~=5 and not A:Categories()[c][1]
    local slot=f.headers[c].slot
    assert((not not slot:IsShown())==empty and (not empty or slot.y<0),"placeholder covers first title")
end
assert(not f.headers[5].empty[1]:IsShown() and not f.headers[5].empty[2]:IsShown(),"double trinket placeholder")
assert(bagReads==2,"inventory should only fetch icons for eligible supplies once")
assert(table.getn(A:Categories()[5])==4 and table.getn(A.gear)==2)
assert(A.known["item:5512"] and A.known["item:13446"] and not A.known["item:91"])
for _,v in ipairs(A:Categories()[6]) do assert(v.item.kind=="spell","inventory leaked into hidden spells") end
function GetInventoryItemLink() end
function GetContainerNumSlots() return 0 end
local function click(b,right)
    assert(b)
    arg1=right and "RightButton" or "LeftButton"
    fire(b,"OnClick")
end
local function findCell(name)
    for _,b in ipairs(f.cells) do if b.item and b.item.name==name then return b end end
    error("cell missing "..name)
end
local function pick(i)
    assert(f.menu.cover:IsShown() and f.menu.rows[i]:IsShown(),"missing menu row "..i)
    click(f.menu.rows[i])
end
assert(f:IsShown() and f:GetWidth()==399 and f:GetHeight()==609)
assert(f.scroll:GetWidth()==352 and f.scroll.x==17 and f.scroll.y==-72)
local nova=findCell("Frost Nova")
assert(nova:GetWidth()==38 and nova:IsVisible())
f.search:SetText("no match") fire(f.search,"OnTextChanged")
assert(nova.dim:IsShown())
click(f.tabs[2])
assert(f.tabs[2].selected:IsShown() and not f.tabs[2].hover:IsShown())
assert(f.tabs[1].hover:IsShown() and not f.tabs[1].selected:IsShown())
click(f.tabs[1])
assert(f.tabs[1].selected:IsShown() and not f.tabs[1].hover:IsShown())
assert(f.tabs[2].hover:IsShown() and not f.tabs[2].selected:IsShown())
assert(f.search:GetText()=="no match" and findCell("Frost Nova").dim:IsShown())
f.search:SetText("") fire(f.search,"OnTextChanged")
click(f.headers[1]) assert(f.fold[1] and f.headers[1].plusGlow:IsShown() and not f.headers[1].minusGlow:IsShown()) click(f.headers[1])
assert(not f.headers[1].plusGlow:IsShown() and f.headers[1].minusGlow:IsShown())
click(findCell("Frost Nova"))
assert(f.headers[1].help.mouse==false)
click(f.headers[1])
assert(f.headers[1].help.mouse)
local spell=findCell("Frost Nova").item
assert(spell.group==1 and not A.running)
click(f.gear) pick(5)
assert(A.running and A.bound[spell] and A.bound[spell].mouse)
assert(DFUI_CharacterDB.keep=="old")
click(findCell("Frost Nova"),true) pick(1)
local e=f.editor
assert(e:GetWidth()==310 and e:GetHeight()==385 and e.x==461 and e.draft.mode=="sound")
assert(not next(A.centers) and not A.centerPool[1],"no center alert by default")
click(e.fields[1]) pick(2)
click(e.fields[3]) pick(11)
assert(e.draft.effect=="center" and A.centers.preview and not A.centers[spell])
assert(e.draft.mode=="visual" and A.widgets.effectLabel(e.draft)==A.L.center)
click(e.submit)
assert(spell.rules[1].effect=="center" and findCell("Frost Nova").eye:IsShown())
click(findCell("Frost Nova"),true) click(f.menu.rows[1].gear)
assert(e.draft.effect=="center" and e.draft.mode=="visual")
click(e.fields[3]) pick(6)
assert(e.sample.dfEffects.alertflash)
click(e.submit)
assert(spell.rules[1].trigger=="ready" and spell.rules[1].effect=="flash")
click(findCell("Frost Nova"),true)
click(f.menu.rows[1].gear)
click(e.fields[3]) pick(2)
click(e.submit)
assert(spell.rules[1].color==2 and spell.rules[1].effect=="ants")
click(findCell("Frost Nova"),true) pick(1)
assert(findCell("Frost Nova").fx.dfEffects.alertants2)
click(f.menu.rows[1].remove)
assert(not spell.rules[1])
do
    local before,st,len,seconds,view=now,start,duration,spell.seconds,spell.view
    assert(A:Rule(spell,1,"soon","center",1,3))
    start,duration=now,10 eventAt("SPELL_UPDATE_COOLDOWN")
    assert(not A.centers[spell])
    now=now+7 fire(A.driver,"OnUpdate")
    assert(A.centers[spell] and A.centers[spell].time:GetText()=="3")
    spell.view=3 A:SaveDisplay()
    assert(not A.centers[spell])
    spell.view,spell.seconds=view,seconds
    assert(A:Rule(spell,1,"ready","center"))
    now=start+duration duration=0 fire(A.driver,"OnUpdate")
    assert(A.centers[spell] and A.centers[spell].event=="ready")
    dead=true eventAt("PLAYER_DEAD")
    assert(not next(A.centers))
    now,start,duration,dead=before,st,len,nil
    eventAt("PLAYER_ALIVE")
    assert(A:Rule(spell,1))
end
assert(A:Rule(spell,1,"ready","flash"))
assert(A:Rule(spell,2,"ready","bell"))
assert(A:Rule(spell,3,"start","warning"))
assert(not A:Rule(spell,4,"start","ants"))
assert(not A:Rule(spell,3,"ready","bell"))
assert(not A:Rule(spell,1,"loss","note"))
start,duration=now,1.5
eventAt("SPELL_UPDATE_COOLDOWN")
assert(not A.nextDue and not sounds[1])
start,duration=now,10
eventAt("SPELL_UPDATE_COOLDOWN")
eventAt("ACTIONBAR_UPDATE_COOLDOWN")
assert(table.getn(sounds)==1 and A.bound[spell].duration==10 and A.bound[spell].swipe:IsShown() and table.getn(A.bound[spell].swipe.parts)==8)
now=103 duration=0
eventAt("SPELL_UPDATE_COOLDOWN")
assert(table.getn(sounds)==1 and not A.nextDue)
start,duration=now,10
eventAt("SPELL_UPDATE_COOLDOWN")
now=113 duration=0
fire(A.driver,"OnUpdate")
eventAt("SPELL_UPDATE_COOLDOWN")
assert(table.getn(sounds)==3 and sounds[3]=="RaidWarning" and A.bound[spell].fx.dfEffects.alertflash)
buff=now+12
A:ReadCatalog()
click(f.tabs[2])
local ab=findCell("Aura")
assert(ab.cat==8)
click(ab) click(f.headers[3])
local aura=findCell("Aura").item
assert(aura.name=="Aura" and aura.group==3 and A.states[aura].count==3)
do
    local before=now
    assert(A:Rule(aura,1,"soon","center",1,5))
    assert(not A:Rule(aura,2,"soon","center",2,5))
    local copy=assert(A:ImportLayout(A:ExportLayout()))
    assert(copy.items[2].rules[1].effect=="center" and copy.items[2].seconds==5)
    assert(not next(A.centers))
    now=buff-5 fire(A.driver,"OnUpdate")
    local popup=assert(A.centers[aura])
    local fx=popup.dfEffects.center
    assert(not popup.mouse and popup.iconPath=="art" and popup.time:GetText()=="5")
    assert(A.bound[aura] and popup.parent==UIParent and popup:GetAlpha()==0)
    now=now+.15 fx.draw(fx,.15)
    assert(popup:GetAlpha()==1 and popup.image:GetScale()==1)
    local origin=fx.start
    now=now+1 eventAt("UNIT_AURA","player")
    fx.draw(fx,now-origin)
    assert(fx.start==origin and popup.time:GetText()=="4")
    buff=now+12 eventAt("PLAYER_AURAS_CHANGED")
    assert(not popup:IsShown() and not A.centers[aura],"refreshed aura left a stale alert")
    now=buff-5 fire(A.driver,"OnUpdate")
    assert(A.centers[aura]==popup)
    buff=nil eventAt("UNIT_AURA","player")
    assert(not A.centers[aura],"dispel")
    buff=now+4 eventAt("UNIT_AURA","player")
    assert(A.centers[aura])
    now=buff+.1 buff=nil eventAt("UNIT_AURA","player")
    fx.draw(fx,now-fx.start)
    assert(popup.time:GetText()=="" and math.abs(popup:GetAlpha()-.5)<.01,"natural fade")
    DFUI.Motion.clear()
    assert(not next(A.centers) and not popup:IsShown())
    now,buff=before,before+12
    assert(A:Rule(aura,1))
end
A:Rule(aura,1,"gain","bell")
A:Rule(aura,2,"soon","warning")
A:Rule(aura,3,"loss","note")
assert(table.getn(sounds)==3)
now=120 fire(A.driver,"OnUpdate")
assert(table.getn(sounds)==4)
buff=nil eventAt("PLAYER_AURAS_CHANGED") eventAt("UNIT_AURA","player")
assert(table.getn(sounds)==5)
buff=now+180 eventAt("UNIT_AURA","player")
assert(table.getn(sounds)==6)
-- Both aura events are authoritative. Ignore untracked details, not name changes.
do
    local read,stack,tip,line=GetPlayerBuff,GetPlayerBuffApplications,A.scan.SetPlayerBuff,A.scan.GetLine
    local slot,second,reads,count=nil,"Other",0,3
    GetPlayerBuff=function(i,kind)
        if i==1 and kind=="HELPFUL" then return 8 end
        return read(i,kind)
    end
    function A.scan:SetPlayerBuff(i) slot=i end
    function A.scan:GetLine() return slot==7 and "Aura" or second end
    GetPlayerBuffApplications=function(i)
        if i==8 then reads=reads+1 end
        return count
    end
    eventAt("PLAYER_AURAS_CHANGED")
    count=4
    eventAt("UNIT_AURA","player")
    assert(A.states[aura].count==4 and reads==0,"untracked stack reads: "..reads)
    assert(table.getn(A:Sources("buff"))==2,"catalog omitted untracked buff")
    second="Aura"
    eventAt("UNIT_AURA","player")
    assert(A.states[aura].present and not A.states[aura].ends and not A.states[aura].count)
    GetPlayerBuff,GetPlayerBuffApplications,A.scan.SetPlayerBuff,A.scan.GetLine=read,stack,tip,line
    eventAt("PLAYER_AURAS_CHANGED")
    assert(A.states[aura].count==3 and A.states[aura].ends==buff and table.getn(sounds)==6)
end
local dot=A:Add({name="Dot",kind="target"},4)
do
    assert(A:Rule(dot,1,"soon","center",1,5))
    local before=now
    target=1 eventAt("PLAYER_TARGET_CHANGED")
    assert(not A.centers[dot])
    now=now+4 fire(A.driver,"OnUpdate")
    assert(A.centers[dot] and A.centers[dot].time:GetText()=="5")
    target=2 eventAt("PLAYER_TARGET_CHANGED")
    assert(not A.centers[dot])
    target=nil now=before eventAt("PLAYER_TARGET_CHANGED")
    assert(A:Rule(dot,1))
end
A:Rule(dot,1,"gain","bell") A:Rule(dot,2,"loss","note")
target=1 eventAt("PLAYER_TARGET_CHANGED")
assert(A.states[dot].ends==now+9)
target=2 eventAt("PLAYER_TARGET_CHANGED")
assert(not A.states[dot].ends and table.getn(sounds)==6)
target=3 eventAt("UNIT_AURA","target")
assert(table.getn(sounds)==7)
dead=true eventAt("PLAYER_DEAD")
assert(not A.running and not next(A.bound))
dead=nil eventAt("PLAYER_UNGHOST")
assert(A.running and table.getn(sounds)==7)
-- Unit aura can arrive before the target-change event. Suppress both stale edges.
target=1 eventAt("UNIT_AURA","target")
assert(A.states[dot].ends==now+9 and table.getn(sounds)==7)
target=nil eventAt("PLAYER_TARGET_CHANGED")
assert(not A.states[dot].present and A.bound[dot] and table.getn(sounds)==7)
-- Follow an equipped item by ID through a bag move without transferring cooldowns.
local worn,bagSlot,itemStart,itemLength=true,nil,0,0
local link="|cff00ff00|Hitem:42:0:0:0|h[Trinket]|h|r"
function GetInventoryItemLink(u,i) if worn and i==13 then return link end end
function GetInventoryItemTexture() return "art" end
function GetInventoryItemCooldown(u,i) assert(i==13) return itemStart,itemLength,1 end
function GetContainerNumSlots(bag) return bag==0 and 4 or 0 end
function GetContainerItemLink(bag,i) if bagSlot==i then return link end end
function GetContainerItemInfo() return "art" end
function GetContainerItemCooldown(bag,i) assert(bag==0 and i==bagSlot) return itemStart,itemLength,1 end
A:ReadCatalog()
click(f.tabs[1])
local ib=findCell("Trinket")
assert(ib.cat==5 and f.headers[5].empty[1]:IsShown() and not f.headers[5].empty[2]:IsShown())
assert(not A:CanPlace(ib.item,6) and not A:CanPlace(spell,5))
click(ib) click(f.headers[2])
local trinket=findCell("Trinket").item
assert(trinket.id=="42" and trinket.name=="Trinket" and trinket.group==2)
assert(A:Rule(trinket,1,"ready","bell"))
click(findCell("Trinket")) assert(f.headers[5].pad:IsVisible()) click(f.headers[5].pad)
assert(findCell("Trinket").cat==5 and not A.states[trinket] and trinket.rules[1])
click(findCell("Trinket")) click(f.headers[2])
assert(A.states[trinket] and trinket.rules[1])
itemStart,itemLength=now,15 eventAt("BAG_UPDATE_COOLDOWN")
assert(A.states[trinket].ends==now+15)
assert(trinket.equipSlot==13)
local originalLink=link
link="item:43[Second trinket]"
itemLength=0 eventAt("UNIT_INVENTORY_CHANGED","player")
assert(A.states[trinket].display=="Second trinket" and table.getn(sounds)==7)
assert(A:ImportLayout(A:ExportLayout()).items[table.getn(A.db.items)].equipSlot==13)
link=originalLink
itemLength=15 eventAt("UNIT_INVENTORY_CHANGED","player")
worn,bagSlot=nil,2 eventAt("BAG_UPDATE")
assert(not A.states[trinket].present and table.getn(sounds)==7)
-- Legacy ID assignments still follow the same copy to the bag.
trinket.equipSlot=nil A:Save()
assert(A.states[trinket].location=="0/2" and table.getn(sounds)==7)
now=now+15 itemLength=0 eventAt("BAG_UPDATE_COOLDOWN")
assert(table.getn(sounds)==8)
A:ReadCatalog()
assert(A.known["item:42"] and table.getn(A.gear)==0)
bagSlot=nil eventAt("BAG_UPDATE")
assert(not A.states[trinket].present)
-- An unambiguous direct button uses independent range, resource and proc data.
local ability=({zhCN="压制",zhTW="壓制",enUS="Overpower",deDE="Überwältigen",frFR="Fulgurance",
    esES="Abrumar",ruRU="Превосходство",koKR="제압"})[GetLocale()]
local oldIndex=DFUI_Libs.libspell.GetSpellIndex
function DFUI_Libs.libspell:GetSpellIndex(name,rank)
    if name==ability then return 3,"spell" end
    return oldIndex(self,name,rank)
end
local oldSpell=GetSpellName
function GetSpellName(i) if i==3 then return ability,"Rank 1" end return oldSpell(i) end
function GetSpellCooldown(i) if i==3 then return 0,0,1 end return start,duration,1 end
local usable,far,macro
function HasAction() return true end
function IsConsumableAction() end
function GetActionText() return macro end
function ActionButton_GetPagedID() return 8 end
function GetActionTexture() return "nova" end
function IsUsableAction() return usable,not usable end
function IsActionInRange() return far and 0 or 1 end
function A.scan:SetAction() self.action=true end
function A.scan:SetPlayerBuff() self.action=nil end
function A.scan:GetLine() if self.action then return ability,"Rank 1" end return "Aura" end
DFUI.Tweaks.Actions.buttons[CreateFrame("Button",nil,UIParent)]={}
local op=A:Add({kind="spell",name=ability},1)
assert(A:Rule(op,1,"proc","bell"))
assert(A.states[op].power and not A.states[op].proc)
assert(table.getn(A.rangeItems)==1 and A.rangeItems[1]==op)
usable=true eventAt("ACTIONBAR_UPDATE_USABLE") eventAt("ACTIONBAR_UPDATE_USABLE")
assert(A.states[op].proc and table.getn(sounds)==9)
far=true now=now+.2 fire(A.driver,"OnUpdate")
assert(A.states[op].far)
macro="macro" eventAt("ACTIONBAR_SLOT_CHANGED")
assert(not A.states[op].proc and not A.states[op].slot)
assert(not A.ranged and not A.rangeItems[1])
macro=nil eventAt("ACTIONBAR_PAGE_CHANGED")
assert(A.states[op].proc and table.getn(sounds)==9)
assert(A.ranged and A.rangeItems[1]==op and not A.rangeItems[2])
fire(f.tabs[1],"OnClick")
assert(findCell(spell.name).item==spell and findCell(ability).item==op)
function MouseIsOver(frame) return frame==findCell(spell.name) end
fire(findCell(ability),"OnDragStart")
assert(f.drag==op)
fire(findCell(ability),"OnDragStop")
assert(findCell(ability).slotIndex+1==findCell(spell.name).slotIndex)
-- The right half of a cell inserts after, not before. Reject a mouse-up on a recycled row.
local cursor=GetCursorPosition
function GetCursorPosition() return 4000,20 end
click(findCell(ability))
click(findCell(spell.name))
assert(findCell(spell.name).slotIndex+1==findCell(ability).slotIndex)
GetCursorPosition=cursor
click(findCell(ability)) click(findCell(spell.name))
assert(findCell(ability).slotIndex+1==findCell(spell.name).slotIndex)
arg1="LeftButton"
local pressed=findCell(ability)
fire(pressed,"OnMouseDown")
click(f.headers[1])
fire(pressed,"OnClick")
assert(not f.drag)
click(f.headers[1])
click(findCell(ability)) click(f.headers[6])
assert(op.hidden and not A.bound[op])
click(findCell(ability)) click(f.headers[1])
assert(not op.hidden and A.bound[op])
click(f.tabs[2])
click(f.gear) pick(6)
f.prompt.fields[1]:SetText("   Exact aura  ")
click(f.prompt.ok)
local exact=findCell("Exact aura").item
assert(exact.group==3 and A.bound[exact] and not A.states[exact].present)
click(findCell(exact.name)) click(f.headers[4])
assert(exact.group==4)
A.db.groups[4].inactive=false A:Save()
assert(A.bound[exact] and A.bound[exact].bar)
do
    -- Octo uses a 768-unit projection. Check both edges in physical pixels,
    -- including a scaled options panel and reuse of the same HUD slot.
    local g,slot,cell=A.db.groups[4],A.bound[exact],findCell(exact.name)
    local size,content,original=g.size,g.content,GetCVar
    local barScale,cellScale=slot.bar.GetEffectiveScale,cell.bar.GetEffectiveScale
    local row=A.groups[4]
    local rowScale=row.GetEffectiveScale
    local resolution,ui
    function GetCVar(key)
        if key=="gxResolution" then return resolution end
        return original(key)
    end
    function slot.bar:GetEffectiveScale() return ui end
    function row:GetEffectiveScale() return ui end
    function cell.bar:GetEffectiveScale() return ui*.9 end
    local function edges(bar,width,screenHeight)
        local ratio=screenHeight*bar:GetEffectiveScale()/768
        assert(bar.topRim.relative==bar and bar.topRim.point=="TOP" and bar.topRim.anchor=="BOTTOM")
        assert(bar.bottomRim.relative==bar and bar.bottomRim.point=="BOTTOM" and bar.bottomRim.anchor=="TOP")
        for _,t in ipairs({bar.topRim,bar.bottomRim}) do
            assert(math.abs(t:GetHeight()*ratio-1)<.0001 and t:GetWidth()==bar:GetWidth())
        end
        for _,t in ipairs({bar.leftRim,bar.rightRim}) do
            assert(math.abs(t:GetWidth()*ratio-1)<.0001 and t:GetHeight()==bar:GetHeight())
        end
        assert(math.abs((width-bar:GetWidth())*ratio-2)<.0001)
    end
    assert(cell.bar.material==slot.bar.material and string.find(slot.bar.material,"fill-white.tga",1,true))
    assert(not cell.bar.mouse and not slot.bar.mouse and not cell.bar.line)
    local ready,loadTex=DFUI.HUDTextureReady,DFUI.TrySetTexture
    DFUI.HUDTextureReady,DFUI.TrySetTexture=noop,noop
    local fallback=A:CreateTimerBar(slot,true)
    assert(fallback.material=="Interface\\TargetingFrame\\UI-StatusBar")
    fallback:Hide()
    DFUI.HUDTextureReady,DFUI.TrySetTexture=ready,loadTex
    for _,r in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        resolution=r[1].."x"..r[2]
        for _,v in ipairs({.8,1}) do
            ui=v
            eventAt("DISPLAY_SIZE_CHANGED") fire(f,"OnEvent")
            edges(cell.bar,276,r[2])
            for i,n in ipairs({22,30,72}) do
                g.size,g.content=n,i
                A:Render(now)
                local height=math.floor(n*.64+.5)*20/32
                assert(A.bound[exact]==slot and slot.bar:GetHeight()==height)
                local width=slot:GetWidth()-(i==3 and 0 or n+5)
                edges(slot.bar,width,r[2])
                local custom=({8,19,40})[i]
                g.barHeight,g.barColor=custom,3368703
                A:Render(now)
                assert(slot.box:GetHeight()==n and slot.bar:GetHeight()==custom)
                assert(slot.bar.y==0 and slot:GetHeight()>=custom+2*768/r[2]/ui)
                assert(slot.name.y+slot.bar.y==0 and slot.time.y+slot.bar.y==0)
                local rgb=slot.bar.statusRGB
                assert(rgb[1]==.2 and rgb[2]==.4 and rgb[3]==1)
                edges(slot.bar,width,r[2])
                local bar,state=slot.bar,A.states[exact]
                state.ends,state.total=now+100,100
                A:Tick(now)
                assert(not bar.line:IsShown() and not bar.glow:IsShown())
                A:Tick(now+50)
                assert(bar.line:IsShown() and bar.line:GetWidth()==bar.barPixel)
                assert(bar.line.x==bar:GetWidth()/2 and bar.line:GetHeight()==custom)
                assert(bar.glow:IsShown() and bar.glow:GetWidth()==5*bar.barPixel)
                A:Tick(now+100-250*bar.barPixel/bar:GetWidth())
                assert(bar.line:IsShown() and bar.glow:IsShown())
                assert(math.abs(bar.glow:GetWidth()/bar.barPixel-1.5)<.001)
                A:Tick(now+99.99)
                assert(not bar.line:IsShown() and not bar.glow:IsShown())
                A:Tick(now+25)
                assert(bar.line:IsShown() and bar.glow:IsShown())
                A:Tick(now+100)
                assert(not bar.line:IsShown() and not bar.glow:IsShown())
                state.ends,state.total=nil,nil
                g.barHeight,g.barColor=nil,nil
                A:Render(now)
                rgb=slot.bar.statusRGB
                assert(rgb[1]==1 and rgb[2]==.5 and rgb[3]==.25 and slot.bar.y==0)
            end
        end
    end
    slot.bar.GetEffectiveScale,cell.bar.GetEffectiveScale=barScale,cellScale
    row.GetEffectiveScale=rowScale
    g.size,g.content,GetCVar=size,content,original
    A:Render(now)
    local plain=A:ExportLayout()
    local old=A:ImportLayout(plain)
    assert(old and not old.groups[4].barHeight and not old.groups[4].barColor)
    for _,style in ipairs({{barColor=0},{barHeight=8},{barHeight=40,barColor=16777215}}) do
        g.barHeight,g.barColor=style.barHeight,style.barColor
        local imported=assert(A:ImportLayout(A:ExportLayout())).groups[4]
        assert(imported.barHeight==g.barHeight and imported.barColor==g.barColor)
    end
    local styled=A:ExportLayout()
    assert(not A:ImportLayout(string.gsub(styled,";40;16777215~",";41;16777215~")))
    assert(not A:ImportLayout(string.gsub(styled,";40;16777215~",";40;16777216~")))
    f:Refresh()
    cell=findCell(exact.name)
    assert(cell.bar.statusRGB[1]==1 and cell.bar.statusRGB[2]==1 and cell.bar.statusRGB[3]==1)
    assert(cell.bar:GetHeight()==34)
    g.barHeight,g.barColor=nil,nil
    f:Refresh()
    assert(A:ExportLayout()==plain)
end
click(findCell(exact.name)) click(f.headers[3])
assert(exact.group==3)
click(findCell(exact.name),true) pick(f.menu.count)
assert(table.getn(A.db.items)==5)
click(f.tabs[1])
A.db.groups[1].vertical=true A:Save()
assert(A.groups[1]:GetHeight()==102)
A.db.groups[1].vertical=false A:Save()
assert(A.groups[1]:GetWidth()==102)
local code=assert(A:ExportLayout())
local decoded=assert(A:ImportLayout(code),code)
assert(table.getn(decoded.items)==5 and decoded.items[1].rules[1])
assert(not A:ImportLayout(code.."junk"))
assert(not A:ImportLayout("return evil()"))
local initialLayout=assert(A.db.layout)
assert(initialLayout~="" and A.db.layouts[""])
assert(A:LayoutName("Demo","copy"))
assert(not A:LayoutName("Demo","copy"))
assert(A:LayoutName("Demo2","rename"))
assert(A:Switch(initialLayout))
assert(A:ExportLayout()==code)
spell=findCell(spell.name).item
local _,savedSpell=A:Find(spell)
spell=savedSpell
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,v in ipairs({.8,1}) do
        w,h,scale=size[1],size[2],v
        f:Hide() A:Open()
        for j=1,6 do
            local key={name="Test"..j,icon="Icons"}
            A:ShowCenter(key,"soon",{ends=now+j+2})
            local popup=assert(A.centers[key])
            assert(popup.parent==UIParent and popup.y==106 and popup:GetAlpha()==0)
            assert(math.abs(popup.x)+30<w/scale/2 and popup.y+30<h/scale/2)
        end
        assert(table.getn(A.centerPool)==5)
        local positions={}
        for _,popup in pairs(A.centers) do
            assert(not positions[popup.x] and popup:IsShown() and not popup.mouse)
            positions[popup.x]=true
        end
        for _,popup in ipairs(A.centerPool) do DFUI.Motion.stop(popup,"center") end
        assert(not next(A.centers))
        assert(f.x+771*f:GetScale()<=UIParent:GetWidth() and -f.y+609*f:GetScale()<=UIParent:GetHeight())
        local centers={{31.7,32.4},{32.9,31.8},{32.5,33.7}}
        local function same(a,b) assert(math.abs(a-b)*f:GetScale()*scale<.01,"side tab geometry") end
        for i,b in ipairs(f.tabs) do
            assert(b.x==399 and b.y==-28-(i-1)*45 and b:GetWidth()==42 and b:GetHeight()==42)
            assert(b.icon:GetWidth()==26 and b.icon:GetHeight()==26)
            local r,h=b.selected,b.hover
            local function edgeX(t,x) return t.x+t:GetWidth()*x/110 end
            local function edgeY(t,y) return -t.y+t:GetHeight()*y/120 end
            same(edgeX(r,1),edgeX(h,0)) same(edgeX(r,94),edgeX(h,95))
            same(edgeY(r,15),edgeY(h,13)) same(edgeY(r,105),edgeY(h,107))
            same(edgeY(b.plate,60),21) same(edgeY(r,60),21)
            same(b.icon.x+centers[i][1]*26/64,edgeX(r,47.5))
            same(-b.icon.y+centers[i][2]*26/64,21)
            if i>1 then same(f.tabs[i-1].y-42-b.y,3) end
        end
        assert(f:GetWidth()*f:GetScale()<UIParent:GetWidth() and f:GetHeight()*f:GetScale()<UIParent:GetHeight())
        for _,g in ipairs(A.db.groups) do assert(math.abs(g.x)+110<UIParent:GetWidth()/2 and g.y+g.size<UIParent:GetHeight()) end
    end
end
-- Gesture coverage lives in skill_hud_edit.lua. These isolated checks
-- exercise the advanced display panel, without starting another HUD.
A:EditDisplay(true)
assert(A.moving and not A.groups[1].mouse and not f:IsShown())
A.preview[1].x=17
assert(A.db.groups[1].x==0)
click(A.done.save)
assert(f:IsShown() and not A.moving and not A.groups[1].mouse)
A.db.groups[1].view=2
A:Save()
assert(A.bound[spell] and f:IsShown())
combat=true eventAt("PLAYER_REGEN_DISABLED") fire(f,"OnEvent")
assert(A.bound[spell] and not f:IsShown())
combat=nil eventAt("PLAYER_REGEN_ENABLED")
assert(not A.bound[spell])
A:Open()
A:EditDisplay(true)
local beforeSize=A.db.groups[1].size
click(A.done.controls.size.plus)
assert(A.preview[1].size==beforeSize+2 and A.db.groups[1].size==beforeSize)
combat=true fire(A.done,"OnEvent")
assert(A.db.groups[1].size==beforeSize)
assert(not A.moving and not A.done:IsShown() and not A.groups[1].mouse)
combat=nil
A.db.enabled=false A:Save()
assert(not A.running and not A.driver:GetScript("OnUpdate") and not next(A.bound))
assert(not DFUI_Libs.libdebuff.started)
local before=DFUI_CharacterDB.skillAlerts
A.db=nil
A:Init()
assert(A.db==before and A.db.groups[1].x==17 and table.getn(A.db.items)==5)
-- Use a fresh isolated character to exercise all nine shipped class catalogs.
local source=A.Sources
local className=UnitClass
function A:Sources(kind)
    if kind~="spell" then return source(self,kind) end
    local list={}
    for _,id in ipairs(self.catalog[4]) do
        local v=self.spells[id]
        table.insert(list,{kind="spell",name=v.name or ("buff"..id),icon=v.icon})
    end
    return list
end
for _,cls in ipairs({"WARRIOR","MAGE","DRUID","PALADIN","PRIEST","SHAMAN","WARLOCK","HUNTER","ROGUE"}) do
    UnitClass=function() return cls,cls end
    A.catalog=nil
    dofile("data/skill_spells.lua")
    dofile("data/skill_mapping.lua")
    assert(A.catalog and A.catalog[1][1] and A.catalog[2][1])
    for _,ids in ipairs(A.catalog) do
        for _,id in ipairs(ids) do assert(A.spells[id].icon) end
    end
    for _,id in ipairs(A.extra) do assert(A.spells[id].icon and A.spells[id].icon~="") end
    A.db=A:Defaults()
    A:ReadCatalog()
    assert(A.teams==table.getn(A.catalog[4]),cls)
    if cls=="WARRIOR" and GetLocale()=="zhCN" then
        f.tab=1
        A:Open()
        assert(table.getn(A.catalog[1])==11 and table.getn(A.catalog[2])==13 and A.catalog[1][10]==1464)
        assert(f.headers[2].y==-139 and f.headers[5].y==-278 and f.headers[6].y==-371)
        assert(f.cells[7].x==289 and f.cells[8].x==13 and f.cells[8].y==-83)
        assert(f.headers[5].empty[1]:IsShown() and f.headers[5].empty[2]:IsShown())
        click(f.tabs[3]) assert(f.tab==1 and not f.tabs[3].hover:IsShown() and not f.tabs[3].selected:IsShown())
        f:Hide()
    end
    if cls=="PRIEST" then
        A:Open()
        click(f.tabs[3])
        assert(f.tab==3 and f.cells[1].cat==9)
        click(f.cells[1],true) pick(1)
        assert(e:GetHeight()==230 and not e.fields[1]:IsShown() and e.fields[3]:IsShown())
        click(e.submit)
        if not A.db.enabled then
            assert(f.prompt:IsShown())
            click(f.prompt.cancel)
        end
        local team=f.cells[1].item
        assert(team.team and team.rules[1].effect=="ants")
        assert(not A:Rule(team,1,"gain","center"))
        assert(not A:Rule(team,2,"gain","flash") and not A:Rule(team,1,"loss","flash") and not A:Rule(team,1,"gain","bell"))
        click(f.cells[1]) click(f.headers[10])
        assert(team.hidden and team.rules[1])
        click(f.undo) click(f.prompt.cancel)
        assert(team.hidden and team.rules[1])
        click(f.tabs[2]) click(f.undo) click(f.prompt.ok)
        assert(not A.db.items[1] and f.tab==2)
        f:Hide()
    end
end
UnitClass=className
A.Sources=source
A.db=A:Defaults()
worn,bagSlot,buff=true,nil,nil
A:ReadCatalog()
A:Open()
click(f.tabs[2])
local slot=findCell("Trinket")
assert(slot.cat==7)
click(slot,true)
f.prompt.fields[1]:SetText("Aura")
click(f.prompt.ok)
local linked=findCell("Aura").item
assert(linked.gear=="42" and linked.group==3)
assert(A:Rule(linked,1,"gain","bell") and A:Rule(linked,2,"loss","note"))
local oldSounds=table.getn(sounds)
A:SetEnabled(true)
buff=now+15 eventAt("PLAYER_AURAS_CHANGED")
assert(table.getn(sounds)==oldSounds+1 and A.bound[linked])
worn=false eventAt("UNIT_INVENTORY_CHANGED","player")
assert(A.bound[linked] and not A.states[linked].present and table.getn(sounds)==oldSounds+1)
worn=true eventAt("UNIT_INVENTORY_CHANGED","player")
assert(A.bound[linked] and table.getn(sounds)==oldSounds+1)
local decodedGear=assert(A:ImportLayout(A:ExportLayout()))
assert(decodedGear.items[1].gear=="42")
click(f.gear) pick(1)
assert(A.db.showUnknown==false)
click(f.gear) pick(1)
assert(A.db.showUnknown)
A:EditDisplay(true)
click(A.done.selector) click(A.done.menu.rows[4])
assert(not A.done.controls.width:IsShown())
click(A.done.more)
assert(A.done.controls.width:IsShown() and A.done:GetHeight()==585)
click(A.done.controls.width.plus)
assert(A.preview[4].width==230 and not A.db.groups[4].width)
do
    local p,g=A.done,A.preview[4]
    local old,open,hide=ColorPickerFrame,ShowUIPanel,HideUIPanel
    local picker=CreateFrame("Frame")
    picker:Hide()
    ColorPickerFrame=picker
    ShowUIPanel=function(b) b:Show() end
    HideUIPanel=function(b) b:Hide() end
    function picker:GetFrameStrata() return self.strata or "DIALOG" end
    function picker:SetFrameStrata(v) self.strata=v end
    function picker:GetColorRGB() return self.r,self.g,self.b end
    function picker:SetColorRGB(r,g,b) self.r,self.g,self.b=r,g,b self.func() end
    assert(p.barColor:IsShown() and p.controls.barHeight:IsShown())
    assert(p.autoHeight:IsShown() and p.defaultColor:IsShown())
    click(p.controls.barHeight.plus)
    assert(g.barHeight==13 and not A.db.groups[4].barHeight)
    click(p.controls.size.plus)
    assert(g.size==32 and g.barHeight==13)
    click(p.autoHeight)
    assert(not g.barHeight and A:BarHeight(g)==12.5)
    click(p.controls.barHeight.minus)
    assert(g.barHeight==12)
    click(p.barColor)
    assert(picker:IsShown() and not g.barColor and picker.r==1 and picker.g==.5 and picker.b==.25)
    picker:SetColorRGB(.2,.4,1)
    assert(g.barColor==3368703 and not A.db.groups[4].barColor)
    picker:Hide() picker.cancelFunc()
    assert(not g.barColor and not picker.func and picker.strata=="DIALOG")
    click(p.barColor) picker:SetColorRGB(0,0,0)
    picker:Hide() picker.func()
    assert(g.barColor==0 and not p.closeColor)
    click(p.defaultColor)
    assert(not g.barColor)
    click(p.barColor)
    picker:SetColorRGB(.2,.4,1)
    local stale=picker.func
    click(p.cancel)
    assert(not picker:IsShown() and not picker.func and not A.db.groups[4].barColor)
    stale()
    assert(not A.db.groups[4].barHeight and not A.db.groups[4].barColor)
    A:EditDisplay(true,nil,nil,4)
    click(p.more)
    click(p.controls.barHeight.plus)
    click(p.barColor) picker:SetColorRGB(.2,.4,1)
    picker:Hide() picker.func()
    click(p.save)
    local saved=A:ReadLayout(DFUI_CharacterDB.skillAlerts)
    assert(saved.groups[4].barHeight==13 and saved.groups[4].barColor==3368703)
    A:EditDisplay(true,nil,nil,4)
    click(p.more)
    assert(A.preview[4].barHeight==13 and A.preview[4].barColor==3368703)
    click(p.autoHeight) click(p.defaultColor)
    click(p.save)
    assert(not A.db.groups[4].barHeight and not A.db.groups[4].barColor)
    ColorPickerFrame,ShowUIPanel,HideUIPanel=old,open,hide
end
assert(not A.moving and not A.db.groups[4].width)
f:Hide()
-- Partially learned paladin, newly trained cooldowns, General tab and existing preferences.
UnitClass=function() return "Paladin","PALADIN" end
dofile("data/skill_spells.lua")
dofile("data/skill_mapping.lua")
local learned={20271,853,19740}
-- The third entry is a blessing without a standalone cooldown.
assert(table.getn(A.extra)==8 and A.extra[2]==19752)
function GetNumSpellTabs() return 2 end
function GetSpellTabInfo(i)
    if i==1 then return "General","misc",0,1 end
    return "Holy","holy",1,table.getn(learned)
end
function GetSpellName(i)
    if i==1 then return "Fishing" end
    local id=learned[i-1]
    if id then return A.spells[id].name or ("spell"..id) end
end
function GetSpellTexture(i) return i==1 and "fishing" or A.spells[learned[i-1]].icon end
function DFUI_Libs.libspell:GetSpellIndex(name)
    for i=1,table.getn(learned)+1 do if GetSpellName(i)==name then return i,"spell" end end
end
function GetSpellCooldown() return 0,0,1 end
DFUI.Tweaks.Actions.buttons={}
worn,buff=nil,nil
A.db=A:Defaults()
A:SetEnabled(true)
local first=A:Categories()
assert(not first[6][1],"profession in cooldowns")
table.insert(learned,20549)
A:ReadCatalog()
assert(A.availableConditional[200173] and A:Categories()[6][1].item.name==GetSpellName(5))
table.remove(learned)
A:ReadCatalog()
assert(not A.availableConditional[200173])
local judgment=assert(first[1][10].item)
assert(judgment.name==GetSpellName(2))
assert(A:Rule(judgment,1,"ready","bell"))
A:Place(judgment,6)
table.insert(learned,879)
table.insert(learned,633)
eventAt("SPELLS_CHANGED")
A:ReadCatalog()
local after=A:Categories()
assert(table.getn(after[6])==1 and after[6][1].item==judgment and judgment.rules[1],"new spells sent to hidden")
assert(A.bound[after[1][12].item] and A.bound[after[2][8].item],"missing learned cooldowns on HUD")
if GetLocale()=="zhCN" then
    assert(table.getn(after[1])==13 and table.getn(after[2])==8)
    assert(after[1][12].item.name=="驱邪术" and after[2][8].item.name=="圣疗术")
end
table.insert(learned,19752)
A:ReadCatalog()
assert(table.getn(A:Categories()[6])==2 and A:Categories()[6][2].item.name==GetSpellName(7))
A.db.showUnknown=false
assert(table.getn(A:Categories()[1])==1 and table.getn(A:Categories()[2])==2)
do
    assert(A:Rule(judgment,1,"ready","ImpactsLowThud"))
    assert(A:Rule(judgment,2,"ready","ants",2))
    assert(A:Rule(judgment,3,"ready","ants",4))
    local function checkNative(code)
        local s=assert(A:ImportLayout(code),"independent layout")
        local v=s.items[1]
        assert(v.name==judgment.name and v.hidden and v.rules[1].color==3 and v.rules[1].effect=="flash")
    end
    -- Independent CBOR fixtures compressed by Python zlib (fixed, dynamic and wrapped streams).
    checkNative("1|a2FdsFC0cTFjoxQDM58n00IFCIN5IZhqbGZi5GhMcUnNzQcA")
    checkNative("1|eJxrYV2wULRxMWOjFAMznyfTQgUIg3khmGpsZmLkaExxSc3NBwDc8ApD")
    checkNative("1|HdNpYA4EAMdh72YZ2isxMWTlPnKLHDkaGZIzpBQ2FGuS5IzZ6HBFOUa0NfeRO4pQjtx3uXNUKoWchciefXn+n/4ffylhaemRSRmB1EAgKltoMDaTiAZoiEZ4BjFojCZ4Fk2R9WiG5miB59ASz6MVWqMN2qId2uMFdEBHdMKL6IyX8DK64BW8iq7ohu6IQzx6oCd64TW8jt7ogwS8gUT0xZvoh7fQH29jAN7BQAzCYAzBUAzDuxiOEUjCSCQjBaMwGu/hfXyADzEGYzEO4zEBH2EiJuFjfILJmIKpmIZUTMcMfIqZmIXPkIZ0fI4MzMYczMU8zMcCLMQiLMYSfIGlWIblWIGVWIXV+BJrsBZf4Wusw3p8gw3YiE34Ft9hM7ZgK7bhe2zHDuzELuzGHuzFPuzHARzEIRzGD/gRR3AUx3AcJ3ASp/ATTuMMzuIcfsYv+BXn8Rt+xx+4gD/xFy7iEi7jb1zBVVzDddzATfyDf3ELt3EH/+Eu7uH/TILZkJVzCEKRHWF4ADkQjpzIhdx4EBEIIg8eQl48jHzIj0gUwCMoiEKIQmEUQVE8imKIxmN4HMVRAiVRCqVRBmVRDuVRAU+gIiqhMqqgKqqhOmrgSdRELTyF2qiDuqiHp1E/JD1aucHY0PSsSUoOCYQnxcXEJyTeBw==")
    local code,left=A:ExportForever()
    assert(code and left==0 and string.sub(code,1,2)=="1|")
    local imported=assert(A:ImportLayout(code),"forever round trip")
    local found
    for _,v in ipairs(imported.items) do
        if v.name==judgment.name and v.kind=="spell" then
            assert(v.hidden and v.rules[1].effect=="ImpactsLowThud" and v.rules[3].color==4)
            found=true
        end
    end
    assert(found and not A:ImportLayout(code.."!!!!") and not A:ImportLayout("1|BAD="))
    assert(A:ImportLayout("1|"..string.sub(code,2)))
end
for i=1,5 do assert(A:LayoutName("Test"..i,"copy")) end
assert(not A:LayoutName("Test6","copy") and A:LayoutName("Last","rename"))
assert(A:Switch("") and A:Switch("Last"))
-- Exact opt-in is the only path for unsupported inventory items. No blanket import.
A:SetEnabled(false)
function GetContainerItemLink(bag,i) if i==1 then return "item:90200[Special Item]" end end
A:Open()
click(f.tabs[1])
assert(not A.known["item:90200"])
click(f.gear) pick(7)
f.prompt.fields[1]:SetText("90200") click(f.prompt.ok)
assert(findCell("Special Item").cat==2 and A.known["item:90200"])
click(findCell("Special Item")) click(f.headers[5])
assert(findCell("Special Item").cat==5)
click(f.gear) pick(6)
f.prompt.fields[1]:SetText("Fishing") click(f.prompt.ok)
assert(findCell("Fishing").cat==2)
click(findCell("Fishing"),true) pick(f.menu.count)
assert(not A:Find({kind="spell",name="Fishing"}))
click(findCell("Special Item"),true) pick(f.menu.count)
assert(not A:Find({kind="item",id="90200"}) and not A.known["item:90200"])
click(f.tabs[2])
assert(not f.headers[7].slot:IsShown())
click(f.headers[7])
assert(not f.headers[7].empty[1]:IsShown() and not f.headers[7].empty[2]:IsShown() and not f.headers[7].pad:IsShown())
f:Hide()
-- Exercise raid integration with two names sharing one texture and a recycled unit.
do
    A.db=A:Defaults()
    local ref=A.spells[19740]
    local item={kind="buff",team=true,name=ref.name,icon=ref.icon,group=3,seconds=5,rules={{trigger="gain",effect="flash",color=1}}}
    table.insert(A.db.items,item)
    A.db.enabled=true
    A:Reset()
    local R=DFUI.Raid
    local b={unit="raid1",member="Alpha",guid=100,buffs={},dispels={}}
    for i=1,6 do b.buffs[i]=UIParent:CreateTexture() b.buffs[i]:Hide() end
    function R:Valid(frame) return frame==b end
    function R:ArrangeIndicators(frame,shown,count)
        for i,t in ipairs(frame.buffs) do if i<=count then t:Show() else t:Hide() end end
    end
    local active,tipName=false,ref.name
    function DFUI.Tweaks:LiveOption(k) return k==55 end
    function UnitIsConnected() return true end
    function UnitBuff(unit,i) if active and i==1 then return ref.icon end end
    local tip=DFUI_Libs.libtipscan:GetScanner("SkillGroupBuff")
    function tip:SetUnitBuff(unit,i) assert(unit=="raid1" and i==1) end
    function tip:GetLine() return tipName end
    local basePlay,played=A.Play,0
    function A:Play(host,rule,v)
        assert(v==item and host.allPointsTarget==b.buffs[1])
        played=played+1
    end
    R:Auras(b)
    active=true
    R:Auras(b)
    assert(played==1 and b.buffs[1]:IsShown(),"raid gain")
    R:Auras(b) assert(played==1)
    b.guid=101 R:Auras(b) assert(played==1)
    tipName="different" R:Auras(b) assert(played==1 and not b.skillPresent[ref.name])
    tipName=ref.name R:Auras(b) assert(played==2)
    item.hidden=true A:UpdateTeam() R:Auras(b)
    assert(not b.buffs[1]:IsShown() and played==2)
    A.Play=basePlay
end
do
    local files={}
    function PlaySoundFile(path) files[path]=true end
    local count=0
    for key,path in pairs(A.soundFiles) do
        A:Play(nil,{effect=key})
        assert(files[path] and A:ValidEffect(key))
        count=count+1
    end
    assert(count==93 and table.getn(A.soundGroups)==7)
    local v=A.spells[20271]
    if v.name then
        A.voiceMissing=true
        local before=table.getn(sounds)
        A:Play(nil,{effect="voice"},v)
        assert(table.getn(sounds)==before+1 and sounds[before+1]=="RaidWarning")
        A.voiceMissing=nil
        A:Play(nil,{effect="voice"},v)
        assert(files[DFUI:GetInfoOrCons("media").."sound\\skill\\"..GetLocale().."\\20271.mp3"])
    end
    A.db=A:Defaults()
    A:Reset()
    f.tab=1
    A:Open()
    assert(f.undo.dfDisabled and not f.manager.tick:IsShown() and not A.running)
    local cell=findCell(v.name)
    click(cell,true) pick(1)
    assert(e.draft.effect=="ImpactsLowThud")
    click(e.fields[3]) pick(3)
    local preview=f.menu.rows[2].preview
    assert(preview:IsShown())
    click(preview)
    assert(e.draft.effect=="ImpactsLowThud" and f.menu.cover:IsShown())
    pick(1) pick(1) pick(2)
    assert(e.draft.effect=="AnimalsCat")
    click(e.submit)
    assert(A.db.layout~="" and not f.undo.dfDisabled)
    assert(f.prompt:IsShown() and not A.running and not A.db.enabled)
    click(f.prompt.cancel)
    assert(not A.running and findCell(v.name).item.rules[1].effect=="AnimalsCat")
    click(f.undo) click(f.prompt.ok)
    assert(A.db.layout=="" and f.undo.dfDisabled)
    click(findCell(v.name)) assert(f.catch:IsShown())
    click(f.catch,true) assert(not f.drag and not f.catch:IsShown())
    f:Hide()
end
-- Previously saved character layout: a ready sound survives while the manager is off.
do
    local v=assert(A.spells[20271])
    local item={name=v.name,icon=v.icon,kind="spell",group=2,seconds=5,
        rules={{trigger="ready",effect="ImpactsLowThud",color=1}}}
    A.db=A:Defaults()
    A.db.layout="Paladin 1"
    A.db.items={item}
    A:Reset()
    local duration,played=0,0
    function GetSpellCooldown(i)
        assert(GetSpellName(i)==v.name)
        return 500,duration,1
    end
    function PlaySoundFile(path)
        assert(path==A.soundFiles.ImpactsLowThud)
        played=played+1
    end
    now=500
    A:Open()
    assert(not A.running and not f.manager.tick:IsShown())
    click(f.manager)
    assert(A.running and A.bound[item] and f.manager.tick:IsShown() and f.undo.dfDisabled)
    local inventoryLink,inventoryCD=GetInventoryItemLink,GetInventoryItemCooldown
    function GetInventoryItemLink(unit,i) if i==6 then return "item:10329[Belt]" end end
    function GetInventoryItemCooldown(unit,i) assert(i==6) return 0,0,1 end
    local belt={name="Belt",id="10329",kind="item",group=2,seconds=5,rules={{trigger="ready",effect="flash"}}}
    table.insert(A.db.items,belt)
    A.db.order={["item:10329"]=1}
    A:ReadCatalog() A:Save() f:Refresh()
    assert(A.bound[belt] and A.bound[item])
    click(findCell("Belt"),true)
    assert(f.menu.rows[f.menu.count].label:GetText()==A.L.remove)
    pick(f.menu.count)
    assert(not A:Find(belt) and not A.known["item:10329"] and not A.bound[belt] and not A.db.order["item:10329"])
    assert(A.bound[item] and item.rules[1].effect=="ImpactsLowThud")
    GetInventoryItemLink,GetInventoryItemCooldown=inventoryLink,inventoryCD
    -- The default attack timer spans 258..274. Keep space for it even
    -- between swings, and compact the next row without changing the saved y.
    local assist=DFUI.Assist
    local bar=CreateFrame("Frame",nil,UIParent)
    bar:SetHeight(16) bar:SetWidth(200)
    function bar:GetEffectiveScale() return scale end
    bar:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",w/scale/2-100,258)
    bar:Hide()
    DFUI.Assist={AttackBarFrame=bar,IsEnabled=function(_,key) return key=="uiAttackBar" end}
    local second={name=GetSpellName(3),icon="hammer",kind="spell",group=1,seconds=5,rules={}}
    table.insert(A.db.items,second)
    local cd=GetSpellCooldown
    function GetSpellCooldown(i) if i==3 then return 0,0,1 end return cd(i) end
    A:Reset()
    assert(A.groups[2].y==284 and A.groups[1].y==324,"attack timer overlap or row gap")
    assert(A.db.groups[2].y==240 and A.db.groups[1].y==310)
    local cast=DFUI.castbar
    local upper=CreateFrame("Frame",nil,UIParent)
    upper:SetHeight(12) upper:SetWidth(200)
    upper:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",w/scale/2-100,290)
    DFUI.castbar=upper
    A:Render(now)
    assert(A.groups[2].y==312 and A.groups[1].y==352,"secondary collision")
    DFUI.castbar=cast
    A:EditDisplay(true)
    assert(A.groups[2]:GetWidth()==30 and A.groups[2]:GetHeight()==30)
    assert(A.groups[1]:GetWidth()==50 and A.groups[1]:GetHeight()==50)
    click(A.done.cancel)
    A:Open()
    A.db.groups[2].moved=true
    A:Render(now)
    assert(A.groups[2].y==240,"manual placement must win")
    A.db.groups[2].moved=nil
    bar:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,258)
    A:Render(now)
    assert(A.groups[2].y==240 and A.groups[1].y==280,"unrelated bar moved the stack")
    DFUI.Assist=assist
    table.remove(A.db.items)
    A:Reset()
    f:Hide()
    item.rules[2]={trigger="ready",effect="ants",color=1}
    item.rules[1].effect="ImpactsMetalClanks"
    function PlaySoundFile(path)
        assert(path==A.soundFiles.ImpactsMetalClanks)
        played=played+1
    end
    duration=10
    eventAt("SPELL_UPDATE_COOLDOWN")
    assert(A.states[item].ends==510 and played==0)
    now=506
    fire(A.driver,"OnUpdate")
    assert(A.bound[item].time:GetText()=="4" and played==0)
    now,duration=510,0
    fire(A.driver,"OnUpdate")
    eventAt("ACTIONBAR_UPDATE_COOLDOWN")
    assert(played==1 and A.bound[item].fx.dfEffects.alertants and A.bound[item].time:GetText()=="")
    now,duration=520,10
    GetSpellCooldown=function() return 520,duration,1 end
    eventAt("SPELL_UPDATE_COOLDOWN")
    now,duration=530.75,0
    eventAt("ACTIONBAR_PAGE_CHANGED")
    eventAt("SPELL_UPDATE_COOLDOWN")
    assert(played==2 and A.states[item].hold==532.75,"lost or duplicate ready after delayed bar refresh")
    A:Open()
    click(f.manager)
    assert(not A.running and not f.manager.tick:IsShown())
    click(findCell(v.name),true)
    click(f.menu.rows[1].gear)
    click(e.submit)
    assert(f.prompt:IsShown() and not A.running)
    click(f.prompt.ok)
    assert(A.running and f.manager.tick:IsShown() and A.bound[item] and item.rules[1])
    f:Hide()
end
-- Quick access never rewrites the layout. A drag must not count as a click.
do
    local b=assert(A.shortcut)
    assert(BINDING_NAME_DFUI_SKILL_SETTINGS==A.L.settings and BINDING_NAME_DFUI_SKILL_TOGGLE)
    local item=A.db.items[1]
    assert(b:IsShown() and b.tick:IsShown() and A.db.enabled)
    fire(b,"OnMouseDown") click(b)
    assert(not A.db.enabled and not A.running and not b.tick:IsShown())
    fire(b,"OnMouseDown") click(b,true)
    assert(f:IsShown() and not A.db.enabled)
    fire(b,"OnMouseDown") click(b)
    assert(A.db.enabled and A.bound[item] and f.manager.tick:IsShown())
    fire(b,"OnMouseDown")
    local legacy=A.db.shortcutPos
    fire(b,"OnDragStart")
    fire(b,"OnDragStop") fire(b,"OnMouseUp") click(b)
    assert(A.db.shortcutPos==legacy and A.db.enabled and b.moved and not b:GetScript("OnUpdate"))
    assert(DFUI_CharacterDB.skillAlerts==A.db)
    local previous=A.states[item]
    click(f.gear) pick(f.menu.count-1)
    assert(not b:IsShown() and A.db.hideShortcut)
    click(f.gear) pick(f.menu.count)
    assert(b:IsShown() and not A.db.shortcutPos and not A.db.hideShortcut)
    assert(A.states[item]==previous and A.db.items[1]==item)
    f:Hide()
end
-- All eight sweep pieces rotate around the same origin. Inspect both
-- visible rim edges, not the padded TGA dimensions.
do
    local item=A.db.items[1]
    local host=A.bound[item]
    local state=A.states[item]
    local function near(a,b) return math.abs(a-b)<.0001 end
    for _,size in ipairs({22,30,38,40,50,64,72}) do
        A.db.groups[item.group].size=size
        state.ends,state.total=now+8,8
        A:Render(now)
        assert(host.border.x==0 and host.border.y==0 and near(host.border.w*120/128,size))
        assert(table.getn(host.slices)==3 and near(host.slices[1].w,size*116/120))
        for _,t in ipairs(host.slices) do
            assert(t.path==host.icon.path and near(t.x,0))
            assert(math.abs(t.y)+t.h/2<=size*58/120+.001)
        end
        for n=0,31 do
            A:Tick(now+n/4)
            local q=math.floor(n/8)
            local p=host.swipe.parts[q*2+1]
            local uv=p.t.uv
            assert(host.swipe.quarter==q and p.t:IsShown())
            local center=({3,1,5,7})[q+1]
            assert(near(uv[center],.5),"off-axis sweep")
            for i=1,8 do assert(uv[i]>=0 and uv[i]<=1) end
        end
        A:Tick(now+8) assert(not host.swipe:IsShown())
        for _,key in ipairs({"ants","flash"}) do
            A:Play(host.fx,{effect=key,color=1},item)
            local fx=assert(host.fx.dfEffects["alert"..key])
            for i=0,29 do
                fx.draw(fx,(i+.1)/30)
                local t=fx.layers[1]
                local span=key=="ants" and 41/54 or 44/60
                assert(near(t.w*span,size) and near(t.h*span,size) and t.x==0 and t.y==0,"rim coverage")
                if key=="ants" then
                    assert(near((t.uv[1]+t.uv[2])*256,33+math.mod(i,5)*333/5))
                    assert(near((t.uv[3]+t.uv[4])*256,33.4+math.floor(i/5)*400/6))
                end
            end
        end
    end
end
-- Visibility and edit simulation must never write synthetic cooldowns.
do
    local item=A.db.items[1]
    local g=A.db.groups[item.group]
    item.rules={{trigger="soon",effect="bell",color=1}}
    item.seconds=3
    local cd=0
    function GetSpellCooldown() return 600,cd,1 end
    now=600
    g.view,g.delay,g.idle,g.mount,g.pop=2,5,60,true,true
    local mounted,enemy
    function DFUI.Assist.IsMounted() return mounted end
    function UnitCanAttack() return enemy end
    A:Reset()
    assert(not A.bound[item])
    local b=A.shortcut
    A.db.watchCombat=true
    combat=true eventAt("PLAYER_REGEN_DISABLED") fire(b,"OnEvent")
    assert(A.bound[item] and not b:IsShown())
    fire(b,"OnMouseDown") assert(not b.grabX)
    combat=nil eventAt("PLAYER_REGEN_ENABLED") fire(b,"OnEvent")
    assert(b:IsShown() and A.bound[item] and A.nextDue==605)
    now=604 fire(A.driver,"OnUpdate") assert(A.bound[item])
    now=605 fire(A.driver,"OnUpdate") assert(not A.bound[item])
    item.view=7
    target=1 enemy=true
    A:Reset()
    assert(A.bound[item] and A.groups[item.group]:GetAlpha()==.6)
    enemy=false eventAt("UNIT_FACTION","target") assert(not A.bound[item])
    enemy=true eventAt("PLAYER_TARGET_CHANGED") assert(A.bound[item])
    local originalDeath=UnitIsDeadOrGhost
    local deadEnemy
    function UnitIsDeadOrGhost(u) if u=="target" then return deadEnemy end return originalDeath(u) end
    deadEnemy=true eventAt("UNIT_HEALTH","target") assert(not A.bound[item])
    deadEnemy=nil target=2 eventAt("PLAYER_TARGET_CHANGED") assert(A.bound[item])
    deadEnemy=true eventAt("UNIT_HEALTH","target") assert(not A.bound[item])
    deadEnemy=nil eventAt("UNIT_HEALTH","target") assert(A.bound[item])
    UnitIsDeadOrGhost=originalDeath
    mounted=true eventAt("PLAYER_AURAS_CHANGED") assert(not A.bound[item])
    mounted=false eventAt("PLAYER_AURAS_CHANGED") assert(A.bound[item])
    item.view=4
    local decoded=assert(A:ImportLayout(A:ExportLayout()))
    local row=decoded.groups[item.group]
    assert(row.mount and row.pop and row.delay==5 and row.idle==60 and decoded.items[1].view==4)
    A:Reset() assert(not A.bound[item])
    cd=10
    local count=table.getn(sounds)
    eventAt("SPELL_UPDATE_COOLDOWN")
    assert(A.bound[item] and A.nextDue==607)
    now=607 fire(A.driver,"OnUpdate") eventAt("SPELL_UPDATE_COOLDOWN")
    assert(table.getn(sounds)==count+1 and A.nextDue==610)
    now=610 cd=0 fire(A.driver,"OnUpdate")
    local slot=assert(A.bound[item])
    local pulse=assert(slot.fx.dfEffects.alertpop)
    pulse.draw(pulse,.25)
    assert(slot.box:GetScale()>1)
    now=611 fire(A.driver,"OnUpdate")
    assert(not A.bound[item] and slot.box:GetScale()==1)
    item.view=5 A:Reset() assert(A.bound[item])
    cd=20 eventAt("SPELL_UPDATE_COOLDOWN") assert(not A.bound[item])
    cd=0 eventAt("SPELL_UPDATE_COOLDOWN") assert(A.bound[item])
    function MouseIsOver() return false end
    item.view=nil g.view=6
    A:Reset()
    local group=A.groups[item.group]
    assert(A.bound[item]:GetAlpha()==0 and not A.bound[item].mouse)
    function MouseIsOver(widget) return widget==group end
    fire(group,"OnUpdate")
    assert(A.bound[item]:GetAlpha()==1 and A.bound[item].mouse)
    function MouseIsOver() return false end
    g.view=2 A:Reset()
    A:Open()
    assert(A.bound[item]:GetAlpha()<1)
    click(findCell(item.name),true)
    local function choose(text)
        for i=1,f.menu.count do
            if string.find(f.menu.rows[i].label:GetText(),text,1,true) then pick(i) return end
        end
        error("missing "..text)
    end
    choose(A.L.displayRule) choose(A.L.cooling)
    assert(item.view==4)
    click(findCell(item.name),true) choose(A.L.displayRule) choose(A.L.followGroup)
    assert(not item.view)
    A:EditDisplay(true)
    local p=A.done
    assert(A.groups[4]:IsShown() and A.groups[4]:GetWidth()>=155)
    assert(A.bound[item]:GetAlpha()<1)
    assert(p:GetHeight()==334 and not p.controls.delay:IsShown() and not p.preset:IsShown())
    click(p.preview) click(p.menu.rows[1])
    assert(A.simCombat and A.bound[item]:GetAlpha()==1 and not A.groups[4]:IsShown())
    click(p.preview)
    assert(not A.simCombat and A.groups[4]:IsShown())
    local real=A.states[item]
    local saved=A:ExportLayout()
    click(p.preview) click(p.menu.rows[2])
    assert(A.simEnd and A.bound[item].swipe:IsShown() and not real.ends)
    now=613 fire(p.clock,"OnUpdate")
    assert(A.bound[item].time:GetText()=="3")
    now=616 fire(p.clock,"OnUpdate")
    assert(A.simReady and A.bound[item].fx.dfEffects.alertpop.draw)
    now=618 fire(p.clock,"OnUpdate")
    assert(not A.simEnd and not p.clock:GetScript("OnUpdate") and A.states[item]==real)
    assert(A:ExportLayout()==saved and table.getn(sounds)==count+1)
    click(p.selector) click(p.menu.rows[1])
    click(p.controls.view)
    assert(p.menu.count==5)
    click(p.menu.rows[1])
    assert(A.preview[1].view==1)
    click(p.more)
    assert(p.preset:IsShown() and p.controls.delay:IsShown() and p:GetHeight()==477)
    click(p.controls.view)
    assert(p.menu.count==6)
    click(p.menu.rows[5]) assert(A.preview[1].view==7)
    click(p.preset) click(p.menu.rows[1])
    assert(A.preview[1].view==1 and A.preview[2].view==1)
    click(p.preset) click(p.menu.rows[2])
    assert(A.preview[1].delay==5 and A.preview[2].view==4 and g.view==2)
    click(p.preset) click(p.menu.rows[3])
    assert(A.preview[item.group].view==2 and A.preview[item.group].idle==60)
    click(p.selector) click(p.menu.rows[item.group])
    click(p.controls.view) click(p.menu.rows[3])
    assert(A.preview[p.id].view==4)
    click(p.controls.delay.plus)
    click(p.preview) click(p.menu.rows[2])
    combat=true event="PLAYER_REGEN_DISABLED" fire(p,"OnEvent")
    assert(not A.moving and not A.simEnd and not p.clock:GetScript("OnUpdate"))
    assert(A:ExportLayout()==saved and A.bound[item] and not A.bound[item].swipe:IsShown())
    eventAt("PLAYER_REGEN_DISABLED")
    combat=nil
    A.db.enabled=false
    A:Reset()
    A:EditDisplay(true)
    assert(A.bound[item] and not A.running and not A.driver:GetScript("OnUpdate"))
    click(p.cancel)
    assert(not next(A.bound) and not A.running)
end
-- A ready-only icon may be hidden. Real cooldown sounds must still land
-- exactly once, including across an edit, a delayed frame and combat entry.
do
    local item=A.db.items[1]
    local g=A.db.groups[item.group]
    g.view,g.mount,g.delay,g.pop=5,nil,nil,nil
    item.view,item.seconds=nil,2
    item.rules={{trigger="ready",effect="bell"},{trigger="soon",effect="warning"}}
    local slot=DFUI_Libs.libspell:GetSpellIndex(item.name)
    local button=CreateFrame("Button",nil,UIParent)
    DFUI.Tweaks.Actions.buttons={[button]={}}
    function A.scan:SetAction() end
    function A.scan:GetLine() return item.name end
    function GetActionTexture() return GetSpellTexture(slot) end
    local epoch,cd,reads=700,10,0
    function GetSpellCooldown() return epoch,cd,1 end
    function IsActionInRange(i) assert(i==8) reads=reads+1 return far and 0 or 1 end
    now,combat,far,usable,macro=700,true,false,false,nil
    local count=table.getn(sounds)
    A.db.enabled=true
    A:Reset()
    assert(A.nextDue==708 and A.states[item].slot==8 and not A.bound[item])
    local original=A.states[item]
    g.size=g.size-2
    A:SaveDisplay()
    assert(A.states[item]==original and A.nextDue==708)
    local priorReads=reads
    now=708 fire(A.driver,"OnUpdate")
    assert(reads==priorReads+1,"duplicate range lookup at deadline")
    eventAt("SPELL_UPDATE_COOLDOWN")
    assert(table.getn(sounds)==count+1 and sounds[count+1]=="igQuestFailed" and not A.bound[item])
    now=710 cd=0 fire(A.driver,"OnUpdate") eventAt("ACTIONBAR_UPDATE_COOLDOWN")
    assert(table.getn(sounds)==count+2 and sounds[count+2]=="RaidWarning")
    assert(A.states[item].power and not A.bound[item])
    usable=true far=true eventAt("ACTIONBAR_UPDATE_USABLE")
    assert(not A.bound[item] and A.states[item].far)
    local at=reads
    local tick=A.Tick
    function A:Tick(t) error("idle range pass should not redraw timers") end
    far=false now=710.05 fire(A.driver,"OnUpdate")
    assert(reads==at and not A.bound[item])
    now=710.1 fire(A.driver,"OnUpdate")
    A.Tick=tick
    assert(reads==at+1 and A.bound[item] and table.getn(sounds)==count+2)
    far=true epoch=711 cd=6 now=711 eventAt("SPELL_UPDATE_COOLDOWN")
    now=717.75 cd=0 fire(A.driver,"OnUpdate") eventAt("SPELL_UPDATE_COOLDOWN")
    assert(not A.bound[item] and table.getn(sounds)==count+3 and sounds[count+3]=="RaidWarning")
    -- Hidden, out-of-combat and no-hostile-target policies remain silent.
    combat=nil eventAt("PLAYER_REGEN_ENABLED")
    for _,mode in ipairs({2,3,7}) do
        g.view=mode target=nil A:SaveDisplay()
        epoch=now cd=5 eventAt("SPELL_UPDATE_COOLDOWN")
        now=epoch+5 cd=0 eventAt("SPELL_UPDATE_COOLDOWN")
        assert(not A.bound[item] and table.getn(sounds)==count+3)
    end
    -- Neither event order should throw away a genuine edge due at entry.
    g.view=2 far=false A:SaveDisplay()
    for _,first in ipairs({true,false}) do
        epoch=now cd=6 eventAt("SPELL_UPDATE_COOLDOWN")
        A:EditDisplay(true)
        click(A.done.preview) click(A.done.menu.rows[2])
        local before=table.getn(sounds)
        now=epoch+6 cd=0 combat=true event="PLAYER_REGEN_DISABLED"
        if first then fire(A.done,"OnEvent") end
        eventAt("PLAYER_REGEN_DISABLED")
        if not first then fire(A.done,"OnEvent") end
        eventAt("SPELL_UPDATE_COOLDOWN")
        assert(not A.moving and not A.simEnd and A.bound[item] and not A.bound[item].swipe:IsShown())
        assert(table.getn(sounds)==before+1 and sounds[before+1]=="RaidWarning")
        combat=nil eventAt("PLAYER_REGEN_ENABLED")
    end
end
-- A partially populated book must only be scanned once per catalog, then retried.
do
    local reads,missing=0,true
    dofile("libs/libspell.lua") -- isolated from the synthetic action slots above
    GetNumSpellTabs=function() return 2 end
    GetSpellTabInfo=function(i) return "tab",nil,(i-1)*40,40 end
    GetSpellName=function(i)
        reads=reads+1
        if i==80 and missing then return end
        if i==1 or i==80 then return "Blink",i==1 and "Rank 1" or "Rank 10" end
        return "Ability"..i,""
    end
    GetSpellTexture=function(i) return "icon"..i end
    IsSpellPassive=function(i) return i==2 and 1 or 0 end
    local list=A:Sources("spell")
    assert(reads==80,"partial catalog slot reads: "..reads)
    assert(table.getn(list)==78 and list[1].icon=="icon1" and list[1].general)
    assert(list[2].name=="Ability3" and not list[40].general)
    missing=false
    assert(DFUI_Libs.libspell:GetSpellIndex("Blink")==80 and reads==160)
    reads=0
    list=A:Sources("spell")
    assert(reads==80 and list[1].icon=="icon80" and table.getn(list)==78)
    assert(DFUI_Libs.libspell:GetSpellIndex("Blink","Rank 1")==1 and reads==80)
end
-- The action's target is not necessarily the recipient of the aura.
do
    local rank,bookName,auraName,kind=0
    DFUI.Tweaks.Actions.buttons={}
    function GetNumSpellTabs() return 1 end
    function GetSpellTabInfo() return "Class","icon",0,rank end
    function GetSpellName(i) if i<=rank then return bookName,"Rank "..i end end
    function GetSpellTexture() return "icon" end
    function IsSpellPassive() return 0 end
    function GetSpellCooldown(i) assert(i==rank) return 0,0,1 end
    function GetInventoryItemLink() end
    function GetContainerNumSlots() return 0 end
    function GetPlayerBuff(i,filter)
        if i==0 and buff and ((kind=="buff" and filter=="HELPFUL") or
            (kind=="debuff" and filter=="HARMFUL")) then return 7 end
        return -1
    end
    function A.scan:GetLine() return auraName end
    function DFUI_Libs.libdebuff:UnitDebuff(u,i)
        if target and kind=="target" and buff and i==1 then return auraName,1,"icon",1,nil,9,buff-now end
    end
    local function class(cls)
        UnitClass=function() return cls,cls end
        dofile("data/skill_spells.lua")
        dofile("data/skill_mapping.lua")
    end
    local function check(id,oldKind,newKind,effect)
        local name=A.spells[id].name
        local src=A:AuraSource(id)
        kind,auraName=newKind,A.spells[effect or id].name or name
        assert(src.kind==kind and src.name==auraName and A.voiceIDs[auraName],id)
        local old=A:Defaults()
        old.enabled=true
        old.order={[oldKind..":"..name]=7}
        old.items={{kind=oldKind,name=name,group=4,seconds=3,view=2,rules={{trigger="gain",effect="bell",color=1}}}}
        A.db=A:ReadLayout(old)
        local item=A.db.items[1]
        assert(old.items[1].kind==oldKind and old.items[1].name==name and old.order[oldKind..":"..name]==7)
        assert(item.kind==kind and item.name==auraName and item.group==4 and item.view==2,id)
        assert(A.db.order[kind..":"..auraName]==7 and not A.db.order[oldKind..":"..name],id)
        assert(item.seconds==3 and item.rules[1].effect=="bell" and A:ReadLayout(A.db)==A.db)
        target,buff=1,now+9
        A:Reset()
        assert(A.states[item].ends==buff,id)
        target=nil eventAt("PLAYER_TARGET_CHANGED")
        assert((A.states[item].ends==buff)==(kind~="target"),id)
        buff=nil eventAt("UNIT_AURA","player")
        assert(not A.states[item].present,id)
    end
    class("WARRIOR")
    for _,id in ipairs({1161,12323,6343,1160,20549}) do check(id,"buff","target") end
    check(12834,"buff","target",12721)
    check(12311,"buff","target",18498)
    check(100,"target","target",7922)
    check(20252,"target","target",20253)
    check(23881,"target","buff",51670)
    class("HUNTER")
    check(1499,"buff","target",3355)
    check(19407,"buff","target")
    check(19577,"buff","target")
    class("PRIEST")
    check(14531,"buff","buff",14743)
    check(8122,"buff","target")
    check(6788,"buff","debuff")
    check(9035,"buff","target")
    local other=A:Defaults()
    other.items={{kind="buff",team=true,name=A.spells[6788].name,group=3,seconds=5,rules={}},
        {kind="buff",gear="42",name=A.spells[8122].name,group=3,seconds=5,rules={}}}
    assert(A:ReadLayout(other)==other,"do not migrate team or item names")
    class("SHAMAN")
    check(17364,"target","buff",52412)
    class("MAGE")
    check(11255,"buff","target",18469)
    check(11185,"buff","target",12484)
    for _,id in ipairs({120,122,11113}) do check(id,"buff","target") end
    class("WARLOCK")
    check(5484,"buff","target")
    -- Linked effects share the selected slot, even on a client with no ID API.
    local function linked(id,variants)
        kind="buff"
        A.db=A:Defaults()
        local item=A:Add(A:AuraSource(id),4)
        A:SetEnabled(true)
        for _,effect in ipairs(variants) do
            auraName=assert(A.spells[effect].name)
            buff=now+20 eventAt("PLAYER_AURAS_CHANGED")
            assert(A.states[item].ends==buff and A.bound[item],effect)
            buff=nil eventAt("PLAYER_AURAS_CHANGED")
            assert(not A.states[item].present)
        end
    end
    linked(18788,{18789,18790,18791,18792})
    class("DRUID")
    check(99,"buff","target")
    check(5209,"buff","target")
    class("ROGUE")
    check(14278,"target","buff")
    check(5171,"target","buff")

    -- Keep the independent cooldown. Learn either rank after an empty login,
    -- backfill a seeded layout and never override an explicit hide or bar.
    bookName=A.spells[5171].name
    local function slice()
        local _,item=A:Find({kind="buff",name=bookName})
        assert(item and not A:Find({kind="target",name=bookName}))
        return item
    end
    A.db=A:Defaults()
    A:SetEnabled(true)
    assert(not A.db.items[1])
    rank=1 eventAt("SPELLS_CHANGED")
    local item=slice()
    assert(item.group==3 and not item.hidden and A.wanted.buff[bookName] and not A.need.target)
    rank=2 eventAt("SPELLS_CHANGED")
    assert(slice()==item and table.getn(A.db.items)==2 and DFUI_Libs.libspell:GetSpellIndex(bookName)==2)
    A.db=A:Defaults()
    A:SetEnabled(true)
    item=slice()
    local _,cooldown=A:Find({kind="spell",name=bookName})
    assert(item.group==3 and cooldown.group==1 and not A:CanRemove(item))
    assert(not A.defaultHiddenIDs[200248] and A:AuraSource(1943).kind=="target")
    local sections=A:Categories()
    for _,v in ipairs(sections[8]) do assert(v.item.name~=bookName,"duplicate hidden Slice and Dice") end
    assert(table.getn(sections[3])==4 and sections[3][4].item==item)
    assert(A:Rule(item,1,"gain","bell") and A:Rule(item,2,"loss","note"))
    local count=table.getn(sounds)
    buff=now+9 eventAt("PLAYER_AURAS_CHANGED")
    assert(A.bound[item] and A.states[item].ends==buff)
    target=1 eventAt("PLAYER_TARGET_CHANGED")
    now=now+1 buff=now+21 eventAt("UNIT_AURA","player")
    target=nil eventAt("PLAYER_TARGET_CHANGED")
    assert(A.states[item].ends==buff and table.getn(sounds)==count+1)
    now=buff buff=nil eventAt("PLAYER_AURAS_CHANGED")
    assert(not A.states[item].present and table.getn(sounds)==count+2)
    local effectID
    function GetPlayerBuffID(index) assert(index==7) return effectID end
    auraName="unknown translation"
    A:Reset()
    for _,id in ipairs({5171,6774}) do
        effectID,buff=id,now+15 eventAt("PLAYER_AURAS_CHANGED")
        assert(A.states[item].ends==buff and A.bound[item])
        buff=nil eventAt("PLAYER_AURAS_CHANGED")
    end
    effectID,buff,auraName=6434,now+12,bookName eventAt("UNIT_AURA","player")
    assert(not A.states[item].present)
    function GetPlayerBuffID() error("unavailable") end
    auraName=bookName eventAt("UNIT_AURA","player")
    assert(A.states[item].ends==buff)
    GetPlayerBuffID,buff=nil,nil
    A:Place(item,8)
    A:SetEnabled(false) A:SetEnabled(true)
    assert(slice().hidden and not A.states[item] and table.getn(A.db.items)==2)
    local old=A:Defaults()
    old.seeded,old.enabled=true,true
    old.items={cooldown}
    DFUI_CharacterDB.skillAlerts=old
    A:Init()
    assert(slice().group==3 and table.getn(A.db.items)==2)
    local legacy=A:Defaults()
    legacy.seeded=true
    legacy.items={{kind="target",name=bookName,group=4,hidden=true,seconds=7,rules={{trigger="loss",effect="ants",color=1}}}}
    assert(A:Switch("legacy",legacy) and slice().hidden and slice().group==4 and slice().seconds==7)
    assert(A:Switch("") and not slice().hidden)
    table.insert(legacy.items,{kind="buff",name=bookName,group=3,seconds=4,rules={{trigger="gain",effect="flash",color=1}}})
    A.db=legacy
    local imported=assert(A:ImportLayout(A:ExportLayout()))
    assert(table.getn(imported.items)==1)
    A:Apply(imported)
    assert(slice().group==3 and not slice().hidden and slice().seconds==4 and table.getn(slice().rules)==2)
    local code,skipped=A:ExportForever()
    assert(code and skipped==0)
    A:Apply(assert(A:ImportLayout(code)))
    assert(not slice().hidden and table.getn(slice().rules)==2)
end
log("PASS skill alerts",GetLocale(),arg[2],arg[4],"4 sizes, 2 UI scales")
