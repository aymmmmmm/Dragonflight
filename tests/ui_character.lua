-- Lua 5.0.3, real TOC and panel factories with simulated 1.12 inventory events.
local log=print
local missingAtlas=arg and arg[2]=="missing-atlas"
local failPages=false
local f=assert(io.open("tests/ui_interaction.lua","r"))
local src=f:read("*a")
f:close()
local frames,call=assert(loadstring(string.sub(src,1,string.find(src,"DFUI.gui.Base=",1,true)-1).."\nreturn frames,call"))()
local E,I=DFUI.Equipment,DFUI.Inventory
if arg and arg[2]=="acceptance" then
    DFUICharacterQA=dofile("tests/character_acceptance.lua")
end
local worn,bags,cursor,origin,slot,locked,combat,stall,moves,message={},{},nil,nil,nil,nil,nil,nil,0
local function key(i) return "item:"..i..":0:0:0" end
local function link(k) if k then return "|cffffffff|H"..k.."|h[Item]|h|r" end end
function I:Message(t) message=t end
function UnitAffectingCombat() return combat end
UnitIsDeadOrGhost=noop
function CursorHasItem() return cursor end
CursorHasSpell=noop SpellIsTargeting=noop IsShiftKeyDown=noop IsControlKeyDown=noop IsAltKeyDown=noop
local function shiftTooltip(panel,held)
    IsShiftKeyDown=held and function() return 1 end or noop
    call(panel,"OnUpdate",.016)
end
function GetInventoryItemLink(_,id) return link(worn[id]) end
function GetInventoryItemTexture(_,id) if worn[id] then return "tex" end end
function IsInventoryItemLocked(id) return locked==id end
function GetContainerNumSlots(b) return b==0 and 4 or 0 end
function GetContainerItemLink(b,s) return link(bags[s]) end
function GetContainerItemInfo(b,s) if bags[s] then return "tex",1,locked=="bag" end end
function GetItemInfo(item)
    return item,item,3,55,"Armor","Armor",1,item==key(33) and "INVTYPE_2HWEAPON" or "INVTYPE_HEAD"
end
local function pick(t,id)
    assert(not cursor and t[id] and not locked)
    moves=moves+1
    origin,slot,cursor=t,id,t[id]
end
function PickupInventoryItem(id) pick(worn,id) end
function PickupContainerItem(b,s)
    assert(b==0)
    if cursor then
        assert(not bags[s])
        origin[slot],bags[s],cursor=nil,cursor,nil
    else pick(bags,s) end
end
function EquipCursorItem(id)
    assert(cursor)
    if not stall then origin[slot],worn[id],cursor=worn[id],cursor,nil end
end
function ClearCursor() cursor=nil end
local function finish()
    for n=1,50 do if E.job then E:Step(.2) end end
    assert(not E.job and not I.equipping and not cursor)
end
E:Init()
worn={[1]=key(1),[11]=key(2),[12]=key(3),[16]=key(33)}
local full={}
for i=1,19 do full[i]=true end
local set=assert(E:Save(" tank ",full))
assert(set.name=="tank" and set.items[17]==false and set.items[19]==false)
assert(not E:Save("tank",full) and not E:Save(" |c",full) and not E:Save("test",{}))
local rings=assert(E:Save("rings",{[11]=true,[12]=true}))
assert(rings.items[13]==nil)
worn[11],worn[12],worn[1]=key(3),key(2),key(4)
E:Wear(rings)
finish()
assert(worn[1]==key(4) and worn[11]==key(2) and worn[12]==key(3) and moves==1)
worn[16],worn[17]=key(10),key(11)
bags={key(1),key(33),key(6),key(7)}
E:Wear(set)
assert(not E.job and moves==1 and string.find(message,"空格"))
bags[4]=nil
bags[2]=nil
E:Wear(set)
assert(not E.job and moves==1 and string.find(message,"未找到"))
bags[2]=key(33)
E:Wear(set)
assert(E.job)
local savedItems=set.items
assert(not E:Save(set.name,full,set) and set.items==savedItems)
finish()
assert(worn[1]==key(1) and worn[16]==key(33) and not worn[17] and bags[4]==key(11))
assert(E:Status(set)==19)
local before=moves
E:Wear(set)
assert(not E.job and moves==before)
worn[1],bags[1]=bags[1],worn[1]
locked="bag" E:Wear(set) locked=nil
combat=true E:Wear(set) combat=nil
I.job={} E:Wear(set) I.job=nil
cursor="mine" E:Wear(set) assert(cursor=="mine") cursor=nil
assert(moves==before and not E.job)
do
    local pickup,oldMail=PickupContainerItem,MailFrame
    local equip=EquipCursorItem
    function EquipCursorItem() error("equipped despite mailbox opening during pickup") end
    function PickupContainerItem(b,s)
        pickup(b,s)
        MailFrame={IsVisible=function() return true end}
    end
    E:Wear(set)
    assert(not E.job and not cursor and not I.equipping)
    PickupContainerItem,EquipCursorItem,MailFrame=pickup,equip,oldMail
end
stall=true
E:Wear(set)
assert(E.job)
event="PLAYER_LEAVING_WORLD"
if E.worker:GetScript("OnEvent") then call(E.worker,"OnEvent") end
event=nil
assert(not E.job and not I.equipping and not E.worker:GetScript("OnUpdate"),"equipment job survived zoning")
before=moves
E:Wear(set) assert(E.job and not cursor)
finish()
stall=nil
assert(moves==before+1 and string.find(message,"未完成"))
worn[11],worn[12]=key(3),key(2)
E:Wear(set)
combat=true E:Step(.2) combat=nil
assert(not E.job and not I.equipping and worn[11]==key(3))
local pair=assert(E:Save("twins",{[11]=true,[12]=true}))
pair.items[12]=pair.items[11]
E:Wear(pair)
assert(not E.job and string.find(message,"未找到"))
E:Delete(pair)
assert(table.getn(E.db.sets)==2)
log("PASS character: snapshots, empty/ignored slots, rings, two-hand transition, missing copies, combat, cursor, locks, timeout")

local currentHealth,currentPower=2300,40
function UnitHealth() return currentHealth end
function UnitMana() return currentPower end
function UnitHealthMax() return 3456 end
function UnitManaMax() return 100 end
function UnitPowerType() return 1 end
function UnitStat(_,id) return 20,20+id,id,0 end
function GetPlayerBuff() return -1 end
function GetNumTalentTabs() return 0 end
function UnitAttackSpeed() return 2,1 end
function UnitDamage() return 10,22,3,7 end
function UnitAttackBothHands() return 290,5,268,7 end
function UnitAttackPower() return 250,30,-10 end
function UnitArmor() return 4000,4123,4123,150,-27 end
function UnitDefense() return 300,9 end
function GetDodgeChance() return 12.23 end
GetBlockChance=GetDodgeChance GetParryChance=GetDodgeChance
function UnitResistance(_,id) return 10,10+id,id,0 end
BOOKTYPE_SPELL="spell"
function GetSpellName() return "Attack" end
local tip={}
function DFUI_Libs.libtipscan:GetScanner() return tip end
function tip:SetSpell() self.lines={"Attack","14.75%"} end
function tip:SetInventoryItem(_,id)
    self.scans=(self.scans or 0)+1
    if id==1 and self.pending then self.lines={"Loading"} return end
    self.lines=id==1 and {"Gear","装备： 使你击中目标的几率提高2%。",
        "Equip: Increases damage and healing done by magical spells and effects by up to 33.",
        "装备： 提高法术所造成的治疗效果，最多15点。","Set (2/4)","Equip: Improves your chance to hit by 5%."} or {"Gear","Armor"}
end
function tip:GetLine(i) return self.lines[i] end
function tip:NumLines() return table.getn(self.lines) end
local stats={}
for _,d in ipairs(E:Stats()) do stats[d.label]=d.value end
assert(stats["近战命中"]=="2%" and stats["治疗加成"]==48 and stats["通用法伤"]==33)
assert(stats["近战暴击"]=="14.75%" and stats["攻击强度"]==270 and stats["防御技能"]==309 and stats["武器技能"]==295 and stats["副手技能"]==275)
local function field(entry,label)
    for _,line in ipairs(entry.analysis) do if line.label==label then return line.value end end
    error(entry.label.." missing "..label)
end
do
    local defense,attack,level=UnitDefense,UnitAttackBothHands,UnitLevel
    function UnitDefense() return 320,70 end
    function UnitAttackBothHands() return 300,15,268,7 end
    local snapshot={}
    for _,d in ipairs(E:Stats()) do snapshot[d.label]=d end
    local def=snapshot["防御技能"]
    assert(def.value==390 and field(def,"角色防御")==320 and field(def,"额外加成")=="+70")
    assert(field(def,"被暴击几率")=="2.00%" and field(def,"被碾压几率")=="15.00%")
    assert(field(def,"同级基础被暴击率")=="1.40%" and field(def,"防御免暴目标")=="440 点 · 差 50 点")
    assert(snapshot["武器技能"].value==315 and snapshot["武器技能"].analysis[4].value=="需 5.0% 命中")
    local hit=snapshot["近战命中"].analysis
    assert(hit[3].value=="已达标" and hit[5].value=="3.0%")
    for _,case in ipairs({{300,5,8},{305,4,7},{310,3,6},{315,2,5},{320,1,4},{325,0,3},{340,0,0}}) do
        local same,higher=E:MeleeHitNeeded(case[1])
        assert(same==case[2] and higher==case[3])
    end
    assert(not E:MeleeHitNeeded(0) and not E:MeleeHitNeeded(nil))
    function UnitLevel() return 40 end
    function UnitDefense() return 200,-5 end
    function UnitAttackBothHands() return 200,0 end
    for _,d in ipairs(E:Stats()) do snapshot[d.label]=d end
    assert(snapshot["防御技能"].value==195 and field(snapshot["防御技能"],"额外加成")=="-5")
    assert(field(snapshot["防御技能"],"被碾压几率")=="25.00%")
    assert(field(snapshot["防御技能"],"防御免暴目标")=="340 点 · 差 145 点")
    assert(snapshot["近战命中"].analysis[4].label=="高三级怪物" and snapshot["近战命中"].analysis[4].value=="需 8.0% 命中")
    UnitDefense,UnitAttackBothHands,UnitLevel=defense,attack,level
    log("PASS Octo: defense 320 + 70, penalties, melee hit totals and remaining hit, below cap and over cap")
end
do
    local texture,relic,attack,ranged,ap=GetInventoryItemTexture,UnitHasRelicSlot,UnitRangedAttack,UnitRangedDamage,UnitRangedAttackPower
    local originalStat,originalResistance=UnitStat,UnitResistance
    function GetInventoryItemTexture(unit,id) if id==18 then return "Bow" end return texture(unit,id) end
    function UnitHasRelicSlot() return false end
    function UnitRangedAttack() return 280,5 end
    function UnitRangedDamage() return 2.5,100,150 end
    function UnitRangedAttackPower() return 300,40,-10 end
    function UnitStat() return 105,105,15,-10 end
    function UnitResistance() return 10,6,2,-6 end
    local data={}
    for _,d in ipairs(E:Stats()) do
        if d.value then
            assert(d.analysis and d.analysis.note and d.analysis[1],d.label)
            assert(d.summary and d.summary[1] and not d.summary.note and table.getn(d.summary)<=4,d.label)
        end
        data[d.label]=d
    end
    assert(data["远程技能"].value==285 and not string.find(data["远程技能"].detail,"命中"))
    assert(data["远程攻击强度"].value==330 and data["远程攻击强度"].analysis[2].value=="+40")
    assert(data["远程伤害"].analysis[3].value=="50.0" and data["副手伤害"].analysis[3].value=="5.0")
    assert(data["远程伤害"].summary[1].value=="50" and data["远程伤害"].summary[2].value=="2.5 秒")
    assert(data["远程伤害"].summary.value=="100 – 150" and data["副手技能"].summary.tag=="副手")
    assert(data["主手伤害"].analysis[1].value=="2.00 秒" and data["主手伤害"].analysis[2].value=="16.0")
    assert(data["攻击强度"].analysis[3].value==-10 and field(data["护甲"],"加成")=="+150")
    assert(field(data["攻击强度"],"武器每秒增伤")=="19.29")
    assert(data["近战暴击"].analysis[1].value=="法术书·攻击")
    for _,key in ipairs({"躲闪","招架"}) do
        assert(data[key].value=="12.23%" and field(data[key],"团本首领")=="11.63%")
    end
    assert(data["格挡"].value=="0.00%" and field(data["格挡"],"盾牌")=="未装备")
    for _,key in ipairs({"力量","敏捷","耐力","智力","精神"}) do
        local lines=data[key].analysis
        assert(lines[1].value==100 and lines[2].value=="+15" and lines[3].tone=="down")
    end
    assert(data["暗影抗性"].analysis[3].value==-6 and data["火焰抗性"].analysis[1].value==10)
    function UnitHasRelicSlot() return true end
    for _,d in ipairs(E:Stats()) do assert(d.label~="远程技能") end
    GetInventoryItemTexture,UnitHasRelicSlot,UnitRangedAttack,UnitRangedDamage,UnitRangedAttackPower=texture,relic,attack,ranged,ap
    UnitStat,UnitResistance=originalStat,originalResistance
    log("PASS stats: melee and ranged breakdowns, relic, client chances, primary modifiers, resistance penalties")
end
log("PASS character: damage, defense, attack tooltip, localized bonus parsing, set exclusion")

local function recordAlpha(self,a) self.alpha=a end
local function recordNormal(self,t) self.normal=t end
local function recordPushed(self,t) self.pushed=t end
local createWidget=CreateFrame
function CreateFrame(kind,name,parent)
    local w=createWidget(kind,name,parent)
    function w:GetScale() return 1 end
    function w:CreateFontString(key,layer,template)
        local fs=CreateFrame("FontString",key,self)
        if template=="GameFontNormalSmall" then
            fs:SetFont(template,12,"")
            function fs:GetFont() return self.fontPath,self.fontSize,self.fontFlags end
        end
        return fs
    end
    function w:CreateTexture(key,layer)
        local t=CreateFrame("Texture",key,self)
        t.layer=layer
        return t
    end
    function w:SetPoint(point,target,relative,x,y)
        self.anchor,self.relativeTo,self.relativePoint,self.x,self.y=point,target,relative,x,y
    end
    function w:GetParent() return self.parent end
    function w:SetChecked(v) self.checked=v end
    function w:GetStringHeight() return self.measured or 14 end
    function w:SetVerticalScroll(v) self.scroll=v end
    function w:SetScrollChild(c) self.child=c end
    function w:SetFrameLevel(v) self.level=v end
    -- 1.12 assigns the initial level once. Raising the parent later does
    -- not raise pre-existing XML children with it.
    w.level=parent and parent:GetFrameLevel()+1 or 1
    function w:GetFrameLevel() return self.level end
    function w:EnableMouse(on) self.mouse=on end
    function w:SetHitRectInsets(l,r,t,b) self.hit={l,r,t,b} end
    function w:SetTexture(t,g,b,a)
        self.bindCount=(self.bindCount or 0)+1
        if (missingAtlas or failPages) and type(t)=="string" then
            -- The client may retain the prior texture after a failed bind.
            if string.find(t,"doll-landscapes.tga",1,true) then self.texture="PriorIcon" return 0 end
            if string.find(t,"doll%-rep%d+%.tga") or string.find(t,"doll%-skl%d+%.tga") then
                self.texture="PriorIcon" return 0
            end
            if failPages and string.find(t,"doll%-[rs]%d+%.blp") then return nil end
            if string.find(t,"doll-factions.tga",1,true) then return nil end
            if string.find(t,"doll-fx.tga",1,true) then self.texture="PriorIcon" return 0 end
            if string.find(t,"doll-sym.tga",1,true) then self.texture="PriorIcon" return 0 end
        end
        self.texture,self.fillAlpha=t,a
    end
    function w:SetAllPoints(target) self.allPoints=target end
    function w:SetDrawLayer(layer) self.layer=layer end
    function w:SetBlendMode(mode) self.blend=mode end
    function w:SetGradientAlpha(axis,r,g,b,a,r2,g2,b2,a2) self.gradient={axis,a,a2} end
    function w:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
    function w:GetTexture() return self.texture end
    function w:SetAlpha(a) self.alpha=a end
    function w:SetStatusBarColor(r,g,b,a) self.sr,self.sg,self.sb,self.sa=r,g,b,a end
    function w:SetSpacing(n) self.spacing=n end
    function w:SetHighlightTexture(t) self.highlight=t end
    function w:SetStatusBarTexture(t) self.barTexture=t end
    function w:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.fontPath,self.fontSize,self.fontFlags=path,size,flags end
    function w:SetShadowOffset(x,y) self.shadowX,self.shadowY=x,y end
    function w:SetShadowColor(r,g,b,a) self.shadow={r,g,b,a} end
    function w:EnableMouseWheel(on) self.wheel=on end
    w.SetNormalTexture=recordNormal
    w.SetPushedTexture=recordPushed
    function w:SetTextColor(r,g,b) self.red,self.green,self.blue=r,g,b end
    function w:SetVertexColor(r,g,b,a) self.red,self.green,self.blue,self.tintAlpha=r,g,b,a end
    function w:SetDesaturated(mute) self.desaturated=mute end
    if DFUICharacterQA and parent and parent==DFUICharacterQA.tip and kind=="FontString" then
        w.GetStringWidth=DFUICharacterQA.measure
    end
    return w
end
for _,n in ipairs({"CharacterFrame","PaperDollFrame","CharacterModelFrame","CharacterModelFrameRotateLeftButton",
    "CharacterModelFrameRotateRightButton","CharacterAttributesFrame","CharacterResistanceFrame","GameTooltip","OutfitterFrame","CharacterLevelText"}) do
    CreateFrame("Frame",n)
end
OutfitterFrame:Hide()
PaperDollFrame.parent=CharacterFrame
CharacterFrame:Hide()
for _,name in ipairs(E.slots) do CreateFrame("Button","Character"..name.."Slot") end
CharacterFeetSlot:SetScript("OnClick",function() this.nativeClick=arg1 end)
CharacterFeetSlot:SetScript("OnDragStart",function() this.dragged=true end)
CharacterFeetSlot:SetScript("OnReceiveDrag",function() this.received=true end)
UIPanelWindows={CharacterFrame={}}
CharacterFrame:SetWidth(384)
function CharacterModelFrame:SetPosition(x,y,z) self.zoom,self.vertical=x,z end
function CharacterModelFrame:GetFacing() return self.facing or 0 end
function CharacterModelFrame:SetFacing(v) self.facing=v end
local function nativeRotate() end
CharacterModelFrameRotateLeftButton:SetScript("OnClick",nativeRotate)
CharacterModelFrameRotateRightButton:SetScript("OnClick",nativeRotate)
local function nativeAmmo() end
CreateFrame("Button","CharacterAmmoSlot",PaperDollFrame)
CharacterAmmoSlot:SetID(0)
CharacterAmmoSlot:SetPoint("LEFT",CharacterRangedSlot,"RIGHT",15,0)
CharacterAmmoSlot:SetScript("OnClick",nativeAmmo)
CreateFrame("Texture","CharacterAmmoSlotIconTexture",CharacterAmmoSlot)
CreateFrame("Model","CharacterAmmoSlotCooldown",CharacterAmmoSlot)
CreateFrame("Model","CharacterRangedSlotCooldown",CharacterRangedSlot)
local dropdown=CreateFrame("Button","PaperDollFrameTitlesDropdown",PaperDollFrame)
function dropdown:SetParent(p) self.parent=p end
local pet,visited=false,nil
function HasPetUI() return pet,pet end
PlaySound=noop
PanelTemplates_SetTab=noop
for _,name in ipairs({"CharacterFrameCloseButton","PetPaperDollCloseButton","SkillFrameCancelButton",
    "CharacterNameText","CharacterFramePortrait","SkillFrame","HonorFrame","ReputationFrame","PetPaperDollFrame"}) do
    local widget=CreateFrame("Frame",name,CharacterFrame)
    if name~="CharacterNameText" and name~="CharacterFramePortrait" then widget:Hide() end
end
for i=1,5 do CreateFrame("Button","CharacterFrameTab"..i,CharacterFrame) end
for _,name in ipairs(E.slots) do CreateFrame("Texture","Character"..name.."SlotIconTexture") end
function GetInventoryItemQuality(_,id) if id==0 or worn[id] then return 3 end end
function CharacterFrame_ShowSubFrame(name)
    visited=name
    local page=_G[name]
    for _,frame in ipairs({PaperDollFrame,SkillFrame,HonorFrame,ReputationFrame,PetPaperDollFrame}) do
        if frame~=page then frame:Hide() end
    end
    if not page:IsShown() then
        page:Show()
        if page:GetScript("OnShow") then call(page,"OnShow") end
        if page==PaperDollFrame and DFUI_CharacterSidebar:IsVisible() then call(DFUI_CharacterSidebar,"OnShow") end
    end
end
local scrollFactory,drag,nativeDragDetail=DFUI.CreateMinimalScrollbar
function DFUI.CreateMinimalScrollbar(parent,list,opts)
    if list==ReputationListScrollFrame or list==SkillListScrollFrame then list.controls=opts
    elseif list==SkillDetailScrollFrame then nativeDragDetail=opts.onScrollAbs
    elseif list~=SkillListScrollFrame and list~=ReputationListScrollFrame then drag=opts.onScrollAbs end
    return scrollFactory(parent,list,opts)
end
local portraitReady,portraitUpdates=false,0
function SetPortraitTexture(texture,unit)
    if unit=="pet" then
        assert(texture.parent==PetPaperDollFrame)
        texture:SetTexture("pet portrait")
        return
    end
    assert(unit=="player")
    portraitUpdates=portraitUpdates+1
    if portraitReady then
        texture:SetTexture("player portrait")
        texture:SetTexCoord(0,1,0,1)
    end
end
function GetNumMacroIcons() return 33 end
function GetMacroIconInfo(i) assert(i>0 and i<=33) return "icon"..i end
DFUI.classColors={MAGE={r=.41,g=.8,b=.94}}
DFUI.tempDB.Character={showItemRarity=true}
local native={selection=2,lines=20,factions=25,clicks=0}
do
    local function bar(name,parent,w)
        local b=CreateFrame("StatusBar",name,parent)
        b:SetWidth(w)
        b:SetValue(1)
        function b:GetMinMaxValues() return 0,3000 end
        function b:GetStatusBarColor() return self.sr,self.sg,self.sb end
        return b
    end
    SKILLS_TO_DISPLAY,SKILLFRAME_SKILL_HEIGHT=12,15
    NUM_FACTIONS_DISPLAYED,REPUTATIONFRAME_FACTIONHEIGHT=15,26
    function GetNumSkillLines() return native.lines end
    function GetNumFactions() return native.factions end
    function GetSelectedSkill() return native.selection end
    function GetSkillLineInfo(i)
        if i==1 then return GetLocale()=="zhCN" and "语言" or "Languages",true end
        if i==3 then return "Professions",true end
        return "skill"..i
    end
    function FauxScrollFrame_GetOffset(w) return w.offset or 0 end
    function FauxScrollFrame_SetOffset(w,off) w.offset=off end
    function SkillFrame_UpdateSkills() native.skillOffset=FauxScrollFrame_GetOffset(SkillListScrollFrame) end
    function ReputationFrame_Update()
        native.repUpdates=(native.repUpdates or 0)+1
        native.repOffset=FauxScrollFrame_GetOffset(ReputationListScrollFrame)
        ReputationBar1.id=native.repOffset+1
        if native.repOffset==0 then ReputationBar1:SetStatusBarColor(0,.6,.1)
        else ReputationBar1:SetStatusBarColor(.9,.7,0) end
    end
    SkillFrame:SetScript("OnShow",function() SkillFrame_UpdateSkills() end)
    ReputationFrame:SetScript("OnShow",function() ReputationFrame_Update() end)
    for _,page in ipairs({"Skill","Reputation"}) do
        local list=CreateFrame("ScrollFrame",page.."ListScrollFrame",_G[page.."Frame"])
        local slider=CreateFrame("Slider",page.."ListScrollFrameScrollBar",list)
        local step=page=="Skill" and 15 or 26
        list:SetWidth(296)
        list:SetHeight(page=="Skill" and 220 or 354)
        local child=CreateFrame("Frame",page.."ListScrollFrameScrollChildFrame",list)
        function list:GetScrollChild() return child end
        -- SetValue alone does not write a FauxScrollFrame's logical offset.
        -- Also exercise the case when the client fires OnVerticalScroll immediately.
        function slider:SetValue(v)
            if v==self.value then return end
            self.value=v
            if native.dispatch then
                FauxScrollFrame_SetOffset(list,math.floor(v/step+.5))
                _G[page=="Skill" and "SkillFrame_UpdateSkills" or "ReputationFrame_Update"]()
            end
        end
    end
    local rep=bar("ReputationBar1",ReputationFrame,137)
    function ReputationBar_OnClick() native.chosen=this.id end
    rep:SetScript("OnMouseUp",ReputationBar_OnClick)
    for _,suffix in ipairs({"ReputationBarLeft","ReputationBarRight","Highlight1","Highlight2","Check","FactionName","FactionStanding"}) do
        CreateFrame("Texture","ReputationBar1"..suffix,rep)
    end
    ReputationFrame:EnableMouse(true)
    CreateFrame("FontString","ReputationFrameFactionLabel",ReputationFrame)
    CreateFrame("FontString","ReputationFrameStandingLabel",ReputationFrame)
    CreateFrame("Button","ReputationHeader1",ReputationFrame):SetScript("OnClick",function() native.folded=true end)
    CreateFrame("FontString","ReputationHeader1NormalText",ReputationHeader1)
    CreateFrame("Frame","ReputationBar1AtWarCheck",ReputationBar1)
    CreateFrame("Frame","ReputationDetailFrame",ReputationFrame)
    CreateFrame("Texture","ReputationDetailDivider",ReputationDetailFrame)
    function ReputationDetailDivider:GetObjectType() return "Texture" end
    function ReputationDetailFrame:GetRegions() return ReputationDetailDivider end
    for _,suffix in ipairs({"AtWar","Inactive","MainScreen"}) do
        CreateFrame("CheckButton","ReputationDetail"..suffix.."CheckBox",ReputationDetailFrame)
        CreateFrame("FontString","ReputationDetail"..suffix.."CheckBoxText",ReputationDetailFrame)
    end
    CreateFrame("FontString","ReputationDetailFactionDescription",ReputationDetailFrame)
    CreateFrame("FontString","ReputationDetailFactionName",ReputationDetailFrame)
    CreateFrame("Frame","SkillFrameExpandButtonFrame",SkillFrame):SetWidth(54)
    function SkillFrameExpandButtonFrame:DisableDrawLayer(layer) self.disabledLayer=layer end
    CreateFrame("Button","SkillFrameCollapseAllButton",SkillFrameExpandButtonFrame)
    bar("SkillRankFrame2",SkillFrame,271)
    CreateFrame("FontString","SkillRankFrame2SkillName",SkillRankFrame2)
    local rank=CreateFrame("FontString","SkillRankFrame2SkillRank",SkillRankFrame2)
    rank:SetText("300/300")
    rank:SetWidth(128)
    function rank:GetStringWidth() return 46.5 end
    CreateFrame("Button","SkillTypeLabel1",SkillFrame)
    local label=CreateFrame("FontString",nil,SkillTypeLabel1)
    function SkillTypeLabel1:GetFontString() return label end
    local normal=CreateFrame("Texture",nil,SkillTypeLabel1)
    function SkillTypeLabel1:GetNormalTexture() return normal end
    local glow=CreateFrame("Texture",nil,SkillTypeLabel1)
    function SkillTypeLabel1:GetHighlightTexture() return glow end
    SkillTypeLabel1.isExpanded=1
    local border=CreateFrame("Button","SkillRankFrame2Border",SkillRankFrame2)
    border:SetWidth(281)
    border:SetScript("OnClick",function() native.clicks=native.clicks+1 SkillFrame_UpdateSkills() end)
    local detail=CreateFrame("ScrollFrame","SkillDetailScrollFrame",SkillFrame)
    -- XML dimensions after resolving the two anchors, which the stub does not compute.
    detail:SetHeight(104)
    detail:SetWidth(307)
    function detail:GetVerticalScroll() return self.scroll or 0 end
    function detail:SetVerticalScroll(n) self.scroll=n end
    CreateFrame("Slider","SkillDetailScrollFrameScrollBar",detail)
    local child=CreateFrame("Frame","SkillDetailScrollChildFrame",detail)
    local desc=CreateFrame("FontString","SkillDetailDescriptionText",child)
    function desc:SetParent(p) self.parent=p end
    desc:SetText("|cffff0000warning|r")
    desc:SetHeight(400)
    CreateFrame("FontString","SkillDetailCostText",child):SetHeight(16)
    local b=bar("SkillDetailStatusBar",child,211)
    CreateFrame("Texture","SkillDetailStatusBarBorder",b)
    CreateFrame("FontString","SkillDetailStatusBarSkillName",b)
    CreateFrame("FontString","SkillDetailStatusBarSkillRank",b)
    native.confirm=function() error("unlearn must stay native and not be triggered") end
    CreateFrame("Button","SkillDetailStatusBarUnlearnButton",b):SetScript("OnClick",native.confirm)
    for _,name in ipairs({"PetModelFrame","PetAttributesFrame","PetTrainingPointText","PetPaperDollFrameExpBar"}) do
        CreateFrame("Frame",name,PetPaperDollFrame)
    end
    CreateFrame("FontString","PetLevelText",PetPaperDollFrame)
    CreateFrame("Frame","PetStatFrame1",PetAttributesFrame)
    CreateFrame("Frame","PetArmorFrame",PetAttributesFrame)
    for _,name in ipairs({"ProgressBar","CurrentPVPTitle","CurrentPVPRank","CurrentSessionTitle","LifeTimeRank"}) do
        CreateFrame("Frame","HonorFrame"..name,HonorFrame)
    end
    HonorFrameProgressBar:SetWidth(315)
    function HonorFrame_Update() HonorFrameCurrentPVPTitle:SetPoint("TOP",HonorFrame,"TOP",0,-83) end
    function ToggleCharacter(page)
        PlaySound("igCharacterInfoTab")
        CharacterFrame_ShowSubFrame(page)
    end
end
local overStage=false
function MouseIsOver(frame) return overStage and frame==CharacterModelFrame end
local init=DFUI.modules.Character.func
setfenv(init,DFUI:GetEnv())
init()
local bg=DFUI_CharacterBg
local pane=DFUI_CharacterSidebar
if DFUICharacterQA then DFUICharacterQA.bind(pane,bg) end
local function find(test)
    for _,w in ipairs(frames) do if test(w) then return w end end
    error("missing widget")
end
local function button(name)
    return find(function(w) return w.tabName==name or w.label and w.label.content==name or w._label and w._label.content==name end)
end
assert(pane:IsShown() and not pane:IsVisible() and CharacterAttributesFrame.hidden)
do
    local close=find(function(w) return w.parent==bg and w.currentType=="close" end)
    assert(close.width==20 and close.height==20 and close.x==0 and close.y==-1)
    for i=1,4 do assert(close.hit[i]==-2) end
    local first=bg.Tabs[1]
    assert(first.Text.blue==1 and bg.Tabs[3].Text.green==.82)
    assert(CharacterLevelText.fontSize==DFUI.Typography.style.body.size)
    local hl=find(function(w) return w.parent==first and w.layer=="HIGHLIGHT" end)
    first:Disable()
    first:SetSelected(true)
    assert(hl.alpha==0 and first.Text.red==.5 and first.mouse==0)
    first:Enable()
    assert(hl.alpha==0 and first.Text.blue==1 and first.mouse==1)
    first:SetSelected(false)
    assert(hl.alpha==.4 and first.Text.green==.82)
    first:SetSelected(true)
    local detail=find(function(w) return w.relativeTo==SkillDetailScrollFrame and rawget(w,"UpdateThumb") end)
    assert(detail.thumb.width==8 and detail.thumb.hit[2]==-4)
    local hitStart=detail.x-detail.width/2-detail.thumb.width/2+detail.thumb.hit[1]
    assert(hitStart>=-12 and detail.thumb.hit[1]==0 and detail.width<=12)
    log("PASS character: close hit area, selected tab re-enable, narrow thumb boundary")
end
-- Before the first OnShow the pooled rows have no anchors or page data yet.
do
    local row=find(function(w) return w.stripe and w.fold and w.parent.parent.parent==pane end)
    assert(not row.parent:IsShown(), "uninitialized sidebar list exposed on first show")
    local show=row.parent.Show
    function row.parent:Show()
        local y=0
        for _,w in ipairs(frames) do
            if w.parent==self and w.stripe and w:IsShown() then
                assert(w.data and w.y==-y and w.stripe.height==w.height)
                if w.data.gear then
                    assert(w.averageCell.nameText.anchor and w.scoreCell.nameText.anchor)
                else assert(w.nameText.anchor) end
                y=y+w.height
            end
        end
        assert(y>0 and y<=self.height)
        self.Show=show
        show(self)
    end
end
local function openCharacter()
    CharacterFrame:Show()
    call(PaperDollFrame,"OnShow")
    if pane:IsVisible() then call(pane,"OnShow") end
end
local function scrollToGroup(key)
    for step=0,100 do
        drag(step/100)
        for _,w in ipairs(frames) do
            if w.data and w.data.group==key and (w.y==0 or step==100) and w:IsVisible() then return end
        end
    end
    error("group not reachable: "..key)
end
local function scrollToEquipment() scrollToGroup("itemLevel") end
openCharacter()
assert(pane:IsVisible() and UIPanelWindows.CharacterFrame.width==586)
do
    local first=find(function(w) return w.data and w.data.group=="itemLevel" and w:IsVisible() end)
    assert(first.y==0 and first.nameText.content=="物品等级" and not bg.dfPageTitle:IsShown())
    assert(CharacterNameText.anchor=="CENTER" and CharacterNameText.relativeTo==bg and CharacterNameText.x==0)
    local hit=find(function(w) return w.data and w.data.label=="近战命中" and w:IsVisible() end)
    assert(hit.data.analysis and string.find(hit.data.detail,"还差 7.0%",1,true))
    assert(not pane.dfHeading:IsVisible() and CharacterLevelText.alpha~=0 and first.parent.y==-5)
    local compare=pane.dfComparison
    call(hit,"OnEnter")
    assert(compare:IsVisible() and compare.width==251)
    assert(not compare.note:IsShown() and compare.height<=115 and compare.tag.content=="单持 / 技能")
    assert(compare.lines[1].left.content=="首领需 9%" and compare.lines[1].right.content=="差 7%")
    assert(compare.lines[3].right.content==295)
    local scans=tip.scans
    shiftTooltip(compare,true)
    assert(compare.note:IsVisible() and not compare.tag:IsShown())
    assert(compare.lines[1].left.content=="装备加成" and compare.lines[1].right.content=="+2.0%")
    assert(compare.lines[2].rule:IsShown() and compare.lines[4].rule:IsShown())
    assert(compare.lines[5].right.content=="7.0%" and compare.lines[5].right.green==.4)
    scrollToGroup("melee")
    local weapon=find(function(w) return w.data and w.data.label=="武器技能" and w:IsVisible() end)
    call(weapon,"OnEnter")
    assert(compare.lines[3].right.content=="需 6.0% 命中" and compare.lines[4].right.content=="需 9.0% 命中")
    assert(not compare.lines[5].left:IsShown() and compare.note.spacing==4)
    scrollToEquipment()
    assert(hit.data.label=="近战命中")
    call(hit,"OnEnter")
    shiftTooltip(compare,true)
    assert(compare.lines[5].left:IsShown() and compare.lines[5].right.content=="7.0%")
    shiftTooltip(compare,false)
    assert(tip.scans==scans and not compare.note:IsShown() and not compare.lines[4].rule:IsShown())
    call(hit,"OnLeave")
    assert(not compare:IsShown())
    for _,button in ipairs({"LeftButton","RightButton"}) do
        call(hit,"OnEnter")
        call(hit,"OnClick",button)
        assert(compare:IsVisible() and not hit.selection:IsShown())
        call(hit,"OnLeave")
        assert(not compare:IsShown() and not compare.hover)
    end
    local spell=find(function(w) return w.data and w.data.label=="法术命中" and w:IsVisible() end)
    assert(field(spell.data,"团本首领")=="需 16% 命中" and field(spell.data,"还差")=="3.00%")
    call(spell,"OnEnter")
    assert(compare.tag.content=="通用法术" and compare.lines[1].right.content=="差 16%")
    shiftTooltip(compare,true)
    assert(compare.lines[2].rule:IsShown() and compare.lines[7].right.content=="17.00%")
    shiftTooltip(compare,false)
    call(spell,"OnClick","LeftButton")
    drag(1)
    assert(not compare:IsShown() and not compare.hover)
    drag(0)
    log("PASS character: combat overview, hover only, no click selection and recycled rows")
    local data=first.data
    call(pane,"OnUpdate",.2)
    assert(first.data==data, "equipment scan caused duplicate first layout")
end
do
    local old={UnitArmor,UnitDefense,GetDodgeChance,GetParryChance,GetBlockChance,UnitClass,GetSpellName,
        GetItemInfo,GetPlayerBuff,tip.SetPlayerBuff,worn[17],UnitAttackBothHands}
    local def,block,active,loading,spell=390,20,false,false,"神圣之盾"
    function UnitClass() return "圣骑士","PALADIN" end
    function UnitArmor() return 7300,7461,7461,161,0 end
    function UnitDefense() return 320,def-320 end
    function UnitAttackBothHands() return 300,2 end
    function GetDodgeChance() return 12.90 end
    function GetParryChance() return 15.90 end
    function GetBlockChance() return block end
    function GetSpellName(i) if i==1 then return "Attack" elseif i==2 then return spell end end
    function GetPlayerBuff(i) if active and i==0 then return 0 end return -1 end
    function tip:SetPlayerBuff() self.lines={"Holy Shield","Block chance increased by 45%."} end
    function GetItemInfo(item)
        if item~=key(77) then return old[8](item) end
        if not loading then return "Shield",item,3,55,"Armor","Shield",1,"INVTYPE_SHIELD" end
    end
    worn[17]=key(77)
    local function update(ev)
        event=ev
        call(pane,"OnEvent","player")
        call(pane,"OnUpdate",.2)
        event=nil
    end
    call(pane,"OnShow")
    local function snapshot()
        local data={}
        for _,d in ipairs(E:Stats()) do data[d.label]=d end
        return data
    end
    local data=snapshot()
    local armor=data["护甲"]
    assert(field(armor,"同级物理减伤")=="57.57%" and field(armor,"团本首领减伤")=="56.45%")
    assert(field(armor,"普通命中")==4355 and field(armor,"碾压 · 1.5 倍")==6532 and field(armor,"暴击 · 2 倍")==8709)
    assert(field(armor,"所需有效护甲")==17265 and field(armor,"距上限")==9804)
    assert(armor.summary[1].value=="56.45%" and armor.summary[2].value=="57.57%")
    assert(armor.summary[3].value=="约掉 4355 血" and table.getn(armor.summary)==3)
    assert(field(data["武器技能"],"团本首领")=="需 7.6% 命中")
    assert(field(data["近战暴击"],"团本首领")=="11.75%")
    assert(field(data["敏捷"],"提供基础护甲")==44 and field(data["耐力"],"基础生命加成")==50)
    assert(field(data["智力"],"基础法力加成")==80 and field(data["精神"],"每 2 秒约")=="20.0")
    assert(field(data["智力"],"智力提供法暴约")=="+0.45%" and data["智力"].summary[2].value=="+15 法力")
    assert(data["武器技能"].summary.tag=="主手" and data["攻击强度"].summary.tag=="近战")
    assert(data["躲闪"].summary[1].value=="12.30%" and data["近战暴击"].summary[1].label=="对首领暴击率")
    assert(data["智力"].summary.tag=="圣骑士" and data["敏捷"].summary.tag=="圣骑士" and not data["耐力"].summary.tag)
    assert(field(data["治疗加成"],"50% 系数")=="+24.0" and field(data["火焰抗性"],"团本首领抵抗率")=="2.86%")
    local d=data["防御技能"]
    assert(field(d,"敌人未命中")=="8.00%" and field(d,"躲闪")=="12.30%")
    assert(field(d,"四项合计覆盖")=="55.00%" and field(d,"开启后覆盖")=="100.00%")
    assert(field(d,"被碾压几率")=="15.00%" and field(d,"开启后被碾压")=="0%" and field(d,"开启后被暴击")=="0%")
    scrollToGroup("defense")
    local defense=find(function(w) return w.data and w.data.label=="防御技能" and w:IsVisible() end)
    local panel=pane.dfComparison
    local oldMouse=MouseIsOver
    function MouseIsOver(frame) return frame==defense end
    call(defense,"OnEnter")
    assert(panel.height<=140 and not panel.note:IsShown() and panel.tag.content=="首领正面普攻")
    assert(panel.lines[1].left.content=="神圣之盾" and panel.lines[1].middle.content=="被暴击")
    assert(panel.lines[2].middle.content=="2%" and panel.lines[2].right.content=="15%")
    assert(panel.lines[3].middle.content=="免暴" and panel.lines[3].right.content=="免碾压")
    assert(panel.lines[4].right.content=="还差 50 点" and panel.lines[4].rule:IsShown())
    local compactHeight=panel.height
    shiftTooltip(panel,true)
    assert(panel.height>compactHeight*3 and not panel.lines[2].middle:IsShown())
    assert(panel.width>=246 and panel.lines[1].rule.width==panel.width-26 and panel.height<570)
    local scans=tip.scans
    active,block=true,65
    update("PLAYER_AURAS_CHANGED")
    assert(tip.scans==scans and panel:IsVisible() and panel.hover=="防御技能" and panel.lines[2].right.content=="0% · 免暴")
    assert(panel.lines[3].right.content=="0% · 免碾压" and field(defense.data,"结束后被碾压")=="15.00%")
    assert(field(defense.data,"结束后被暴击")=="2.00%")
    assert(field(defense.data,"四项合计覆盖")=="100.00%" and field(defense.data,"结束后覆盖")=="55.00%")
    shiftTooltip(panel,false)
    assert(panel.lines[2].left.content=="当前已开启" and panel.lines[2].middle.content=="免暴")
    assert(panel.lines[3].left.content=="效果结束后" and panel.lines[3].right.content=="15%")
    assert(panel.height==compactHeight and not panel.lines[5].left:IsShown())
    shiftTooltip(panel,true)
    active,block=false,55
    update("PLAYER_AURAS_CHANGED")
    assert(panel.lines[3].right.content=="8.00%" and panel.lines[2].right.content=="2.00%")
    block=63
    update("UNIT_STATS")
    assert(panel.lines[3].right.content=="0% · 免碾压" and panel.lines[2].right.content=="2.00%")
    def,block=439,20
    update("SKILL_LINES_CHANGED")
    assert(panel.lines[2].right.content=="0.04%")
    def=440
    update("SKILL_LINES_CHANGED")
    assert(panel.lines[2].right.content=="0% · 免暴" and panel.lines[3].right.content=="15.00%")
    loading=true
    update("UNIT_INVENTORY_CHANGED")
    assert(panel.lines[3].right.content=="待确认" and E.bonuses.pending)
    shiftTooltip(panel,false)
    assert(panel.lines[2].right.content=="待确认" and not panel.lines[1].middle:IsShown())
    shiftTooltip(panel,true)
    loading=false
    call(pane,"OnUpdate",.5)
    assert(panel.lines[3].right.content=="15.00%" and not E.bonuses.pending)
    function UnitClass() return "战士","WARRIOR" end
    spell="Shield Block"
    update("SPELLS_CHANGED")
    assert(field(defense.data,"盾牌格挡")=="未开启" and field(defense.data,"开启后被碾压")=="0%")
    shiftTooltip(panel,false)
    assert(panel.lines[1].left.content=="盾牌格挡" and panel.lines[3].right.content=="免碾压")
    if DFUICharacterQA then
        local parry,buff,scan,maxhp,hp=GetParryChance,tip.SetPlayerBuff,tip.SetInventoryItem,UnitHealthMax,currentHealth
        function GetParryChance() return 13.6 end
        function UnitHealthMax() return 5569 end
        currentHealth,def,block=4200,390,13.6
        function tip:SetInventoryItem(u,id)
            scan(self,u,id)
            if id==1 then self.lines={"Helm","Equip: Improves your chance to hit by 4%."} end
        end
        update("UNIT_INVENTORY_CHANGED")
        DFUICharacterQA.design(panel,snapshot(),false)
        function tip:SetPlayerBuff() self.lines={"Shield Block","Block chance increased by 75%."} end
        active,block=true,88.6
        update("PLAYER_AURAS_CHANGED")
        DFUICharacterQA.design(panel,snapshot(),true)
        active,block=false,13.6
        update("PLAYER_AURAS_CHANGED")
        DFUICharacterQA.design(panel,snapshot(),false)
        GetParryChance,tip.SetPlayerBuff,tip.SetInventoryItem,UnitHealthMax,currentHealth=parry,buff,scan,maxhp,hp
        def,block=440,20
        update("UNIT_INVENTORY_CHANGED")
    end
    worn[17]=nil
    update("UNIT_INVENTORY_CHANGED")
    assert(field(defense.data,"格挡")=="0.00%" and not string.find(defense.data.detail,"开启后"))
    assert(not panel.lines[1].middle:IsShown() and panel.lines[1].right.content=="免暴")
    assert(panel.lines[2].right.content=="15%" and panel.lines[3].right.content=="已达标")
    function UnitArmor() return 18000,18000,18000,0,0 end
    data=snapshot()
    assert(field(data["护甲"],"普通命中")==2500 and field(data["护甲"],"距上限")=="已达标")
    assert(not string.find(data["智力"].detail,"基础法力加成"))
    assert(not string.find(data["智力"].detail,"智力提供法暴") and not string.find(data["精神"].detail,"基础回蓝"))
    call(defense,"OnLeave")
    MouseIsOver=oldMouse
    assert(not panel:IsShown())
    UnitArmor,UnitDefense,GetDodgeChance,GetParryChance,GetBlockChance,UnitClass,GetSpellName,
        GetItemInfo,GetPlayerBuff=unpack(old)
    tip.SetPlayerBuff,worn[17],UnitAttackBothHands=old[10],old[11],old[12]
    drag(0)
    call(pane,"OnShow")
    log("PASS Octo: 7461 armor, 390 defense, coverage clipping, shield gain/expiry, warrior, gear retry and live hover")
end
assert(bg.width==540 and bg.height==424 and pane.width==202 and CharacterLevelText.y==-37)
assert(bg.portrait:IsShown() and CharacterFramePortrait.alpha==0)
assert(bg.portrait.anchor=="CENTER" and bg.portrait.relativeTo==bg.edges[1] and bg.portrait.relativePoint=="CENTER")
assert(bg.portrait.x==.75 and bg.portrait.y==-.75 and bg.portrait.width==56 and bg.portrait.height==56)
assert(CharacterFramePortrait.anchor=="CENTER" and CharacterFramePortrait.relativeTo==bg.edges[1])
assert(CharacterFramePortrait.relativePoint=="CENTER" and CharacterFramePortrait.x==.75 and CharacterFramePortrait.y==-.75)
assert(CharacterModelFrame.width==231 and CharacterModelFrame.height==320 and CharacterModelFrame.y==-66)
assert(CharacterHeadSlot.x==8 and CharacterHeadSlot.y==-66 and CharacterWristSlot.y==-353)
assert(CharacterHandsSlot.x==-8 and CharacterTrinket1Slot.y==-353)
assert(CharacterMainHandSlot.x==-42 and CharacterSecondaryHandSlot.x==0 and CharacterRangedSlot.x==42)
assert(CharacterRangedSlot.y==16 and CharacterRangedSlot.width==37)
local function checkRim(model,slot,control)
    local rim=find(function(w) return w.parent==model and w.trim end)
    assert(model.anchor=="TOP" and model.x==0 and model.relativePoint=="TOP")
    local top,bottom,left,right=unpack(rim.trim)
    for _,part in ipairs(rim.trim) do
        assert(part.blend=="ADD" and part.layer=="OVERLAY")
        assert(string.find(part.texture,"classbg-mage.tga",1,true))
    end
    assert(top.width==229 and top.height==18 and top.gradient[3]==1 and bottom.gradient[2]==1)
    assert(left.width==19 and left.height==318 and left.gradient[2]==1 and right.gradient[3]==1)
    assert(top.uv[3]==0 and bottom.uv[4]==355/512 and left.uv[1]==0 and right.uv[2]==197/256)
    assert(rim:GetFrameLevel()>model:GetFrameLevel() and slot:GetFrameLevel()>rim:GetFrameLevel())
    assert(control:GetFrameLevel()>rim:GetFrameLevel())
    return rim
end
checkRim(CharacterModelFrame,CharacterRangedSlot,CharacterModelFrameRotateLeftButton)
local function checkScene(model,paper,shell)
    local scene=find(function(w) return w.allPoints==model and type(w.texture)=="string" and string.find(w.texture,"doll-scene-",1,true) end)
    local stage=scene.parent
    assert(stage:GetFrameLevel()>shell:GetFrameLevel(), "race scene shares the rock backdrop level")
    assert(stage:GetFrameLevel()<model:GetFrameLevel() and stage.parent==paper)
    assert(scene:IsVisible() and scene.uv[2]==231/256 and scene.uv[4]==320/512)
    return scene
end
local playerScene=checkScene(CharacterModelFrame,PaperDollFrame,bg)
assert(playerScene.desaturated)
local wash=find(function(w) return w.allPoints==playerScene and w.parent==playerScene.parent end)
assert(wash.layer=="BORDER" and wash.fillAlpha==.7)
do
    local ammo=CharacterAmmoSlot
    assert(ammo:GetFrameLevel()==CharacterRangedSlot:GetFrameLevel() and ammo.relativeTo==CharacterRangedSlot)
    assert(ammo.x==15 and ammo:GetScript("OnClick")==nativeAmmo)
    assert(CharacterAmmoSlotCooldown:GetFrameLevel()>ammo:GetFrameLevel())
    assert(CharacterRangedSlotCooldown:GetFrameLevel()>CharacterRangedSlot:GetFrameLevel())
    assert(ammo.qualityBorder:IsShown() and ammo.qualityBorder:GetFrameLevel()>ammo:GetFrameLevel())
end
assert(CharacterHeadSlot.qualityBorder:IsShown() and CharacterHeadSlotIconTexture.x==-2)
local function checkItemUV(tex,empty)
    local uv=tex.uv
    local edge=empty and 0 or 4/64
    assert(uv and uv[1]==edge and uv[2]==1-edge and uv[3]==edge and uv[4]==1-edge)
end
checkItemUV(CharacterHeadSlotIconTexture)
checkItemUV(CharacterAmmoSlotIconTexture)
do
    local old=GetInventoryItemQuality
    function GetInventoryItemQuality(u,i) if i~=0 then return old(u,i) end end
    PaperDollFrame.dfEquipment:Update()
    checkItemUV(CharacterAmmoSlotIconTexture,true)
    GetInventoryItemQuality=old
    PaperDollFrame.dfEquipment:Update()
    checkItemUV(CharacterAmmoSlotIconTexture)
end
do
    local head=CharacterHeadSlot
    assert(head.dfLevel:IsShown() and head.dfLevel.content=="37" and head.dfLevel.red==.52)
    assert(math.abs(head.dfLevel.blue-.9376)<.0001 and head.qualityBorderTex.blue==.87)
    assert(head.dfLevelBG:IsShown() and head.dfLevelBG.fillAlpha==.82)
    assert(not CharacterNeckSlot.dfLevel:IsShown() and not CharacterShirtSlot.dfLevel:IsShown())
    scrollToEquipment()
    assert(find(function(w) return w.data and w.data.label=="平均装等" and w.data.gear.count==4 end))
    DFUI:TriggerCallback("Character_showItemRarity_changed",false)
    assert(not CharacterAmmoSlot.qualityBorder:IsShown())
    assert(not head.qualityBorder:IsShown() and head.dfLevel:IsShown() and head.dfLevel.red==.52)
    DFUI:TriggerCallback("Character_showItemRarity_changed",true)
    assert(CharacterAmmoSlot.qualityBorder:IsShown())
    DFUI:TriggerCallback("Character_showItemLevel_changed",false)
    assert(head.qualityBorder:IsShown() and not head.dfLevel:IsShown() and not head.dfLevelBG:IsShown())
    DFUI:TriggerCallback("Character_showItemLevel_changed",true)
    local old=worn[1]
    local original=GetInventoryItemQuality
    function GetInventoryItemQuality(_,id) if id==1 and worn[id] then return 4 end return original(_,id) end
    worn[1]="item:16963:1900:-14:83"
    event="UNIT_INVENTORY_CHANGED"
    call(PaperDollFrame.dfEquipment,"OnEvent","player")
    assert(head.dfLevel.content=="76" and math.abs(head.dfLevel.red-.8272)<.0001 and head.qualityBorderTex.red==.64)
    assert(math.abs(head.dfLevel.green-.6208)<.0001 and head.qualityBorderTex.green==.21)
    assert(head.dfEffect:IsShown() and DFUI.ItemInfo.player[1].effect=="十字军")
    checkItemUV(head.dfEffect)
    assert(head.dfEffectEdge:IsShown() and head.dfEffectEdge.texture==1 and head.dfEffect.width==12)
    local left,right=GameTooltip.AddLine,GameTooltip.AddDoubleLine
    local lines={}
    function GameTooltip:AddLine(text) table.insert(lines,text) end
    function GameTooltip:AddDoubleLine(name,level) table.insert(lines,name.." "..level) end
    DFUI.ItemInfo:List({{name="A",level=76,effect="十字军"},{name="B",effect="+6 智力",stone=true}})
    assert(lines[1]=="A 76" and lines[2]=="    "..DFUI.L("附魔  ").."十字军")
    assert(lines[3]=="B "..DFUI.L("未知") and lines[4]=="    "..DFUI.L("宝石  ").."+6 智力")
    GameTooltip.AddLine,GameTooltip.AddDoubleLine=left,right
    DFUI:TriggerCallback("Character_showItemLevel_changed",false)
    assert(not head.dfEffectEdge:IsShown() and not head.dfEffect:IsShown() and head.qualityBorder:IsShown())
    DFUI:TriggerCallback("Character_showItemLevel_changed",true)
    worn[1]=nil
    call(PaperDollFrame.dfEquipment,"OnEvent","player")
    assert(not head.qualityBorder:IsShown() and not head.dfLevel:IsShown() and not head.dfLevelBG:IsShown() and not head.dfEffect:IsShown())
    checkItemUV(CharacterHeadSlotIconTexture,true)
    worn[1]=old
    GetInventoryItemQuality=original
    call(PaperDollFrame.dfEquipment,"OnEvent","player")
    event=nil
    log("PASS character: quality numbers, independent settings, enchant and empty slot replacement")
end
assert(bg.Tabs[1]:IsVisible() and not bg.Tabs[2]:IsVisible() and bg.Tabs[3]:IsVisible())
assert(bg.Tabs[1].x==11 and bg.Tabs[1].width==72 and bg.Tabs[3].x==3)
assert(bg.Tabs[1].Text.y==-3 and bg.Tabs[3].Text.y==2)
local function checkNavigation(page)
    for _,tab in ipairs(bg.Tabs) do
        assert(tab:GetFrameLevel()>page:GetFrameLevel() and tab:GetScript("OnClick"))
    end
end
local function checkTabFont(fs)
    assert(fs.fontPath==DFUI.Typography.face and fs.fontSize==DFUI.Typography.dense)
end
local function checkCharacterFont(fs,role,size)
    local spec=DFUI.Typography.style[role]
    assert(fs.fontPath==DFUI.Typography.face and fs.fontSize==(size or spec.size)
        and fs.fontFlags==(spec.effect=="outline" and "OUTLINE" or ""),role)
    if spec.effect~="shadow" then return end
    assert(fs.shadowX==1 and fs.shadowY==-1 and fs.shadow[4]==1)
    assert(fs.shadow[1]==0 and fs.shadow[2]==0 and fs.shadow[3]==0)
end
local function checkUV(tex,left,right,top,bottom)
    local uv=tex.uv
    assert(uv[1]==left and uv[2]==right and uv[3]==top and uv[4]==bottom)
end
for _,tab in ipairs(bg.Tabs) do checkTabFont(tab.Text) end
-- 各面板底部页签折算面板缩放后同为一档字号，顶签用正文字号。
for _,style in ipairs({"plain","book","system","character","top"}) do
    local panel=DFUI.CreatePaperDollFrame(nil,UIParent,384,512,2)
    panel.tabStyle=style~="plain" and style or nil
    function panel:GetScale() return .86 end
    local text=panel:AddTab("页签").Text
    local role=DFUI.Typography.style[style=="top" and "subTab" or "tab"].size/.86
    assert(text.fontPath==DFUI.Typography.face and math.abs(text.fontSize-role)<.001,style)
    panel:Hide()
end
local function checkSceneUV(tex,id,prefix)
    local page=id<12 and math.floor(id/4)+1 or math.floor((id-12)/8)+4
    local file=missingAtlas and string.sub(prefix,1,1)..page..".blp" or prefix..page..".tga"
    assert(string.find(tex.texture,"doll-"..file,1,true) and not tex.allPoints:IsShown(),file)
    local col=id<12 and 0 or math.mod(id,2)*256
    local row=id<12 and math.mod(id,4)*120 or math.floor(math.mod(id-12,8)/2)*90
    checkUV(tex,(col+2.5)/512,(col+(id<12 and 337.5 or 253.5))/512,
        (row+2.5)/512,(row+(id<12 and 117.5 or 87.5))/512)
end
checkUV(bg.Tabs[3].Left,1/64,36/64,209/256,245/256)
checkUV(bg.Tabs[3].Right,1/64,38/64,171/256,207/256)
checkUV(bg.Tabs[3].Middle,0,1/64,45/256,81/256)
for _,page in ipairs({PaperDollFrame,PetPaperDollFrame,ReputationFrame,SkillFrame,HonorFrame}) do
    checkNavigation(page)
end
pet=true
event="PET_UI_UPDATE"
call(bg,"OnEvent")
assert(bg.Tabs[2]:IsVisible())
assert(bg.Tabs[2].width==62 and bg.Tabs[3].relativeTo==bg.Tabs[2])
assert(11+5*bg.Tabs[1].width+4*bg.Tabs[3].x<=338)
call(bg.Tabs[4],"OnClick")
assert(visited=="SkillFrame" and not pane:IsVisible() and bg.Tabs[1]:IsVisible())
assert(bg.dfCompact:IsVisible() and not bg.portrait:IsVisible() and CharacterNameText.x==40)
if GetLocale()=="zhCN" then
    checkCharacterFont(CharacterNameText,"body")
    for _,tab in ipairs(bg.Tabs) do checkTabFont(tab.Text) end
    assert(bg.dfPageTitle.fontSize==DFUI.Typography.style.windowTitle.size and bg.Tabs[4].Text.blue==1)
end
checkUV(bg.edges[1],1/512,151/512,1/512,151/512)
assert(not playerScene:IsVisible())
do
    assert(not SkillFrameExpandButtonFrame.disabledLayer and SkillFrameCollapseAllButton.height==19)
    assert(bg.width==540 and SkillListScrollFrame.width==278 and SkillRankFrame2.width==111)
    assert(SkillRankFrame2Border:IsShown() and SkillRankFrame2Border.width==278)
    assert(SkillListScrollFrame.mouse==false and SkillTypeLabel1:GetFrameLevel()>SkillListScrollFrame:GetFrameLevel())
    assert(SkillListScrollFrame:GetFrameLevel()>SkillFrame:GetFrameLevel())
    assert(SkillRankFrame2Border:GetFrameLevel()>SkillRankFrame2:GetFrameLevel())
    assert(SkillRankFrame2:GetFrameLevel()>SkillListScrollFrame:GetFrameLevel())
    call(SkillRankFrame2Border,"OnClick")
    local bar=SkillRankFrame2
    assert(native.clicks==1 and string.find(bar.barTexture,"character\\barfill-mid.tga",1,true))
    assert(bar.y==-46 and bar.height==14 and SkillRankFrame2Border.height==30)
    assert(SkillRankFrame2Border.hit[3]==0 and SkillRankFrame2Border.hit[4]==0)
    assert(SkillDetailStatusBarBorder.allPoints==SkillDetailStatusBar and SkillDetailStatusBarBorder.alpha==0)
    assert(SkillDetailScrollFrame.relativeTo==DFUI_SkillDetailInset and SkillDetailScrollFrame.width==216)
    checkCharacterFont(SkillTypeLabel1:GetFontString(),"groupTitle")
    checkCharacterFont(SkillDetailStatusBarSkillName,"groupTitle")
    checkCharacterFont(SkillDetailStatusBarSkillRank,"barValue")
    checkCharacterFont(SkillRankFrame2SkillName,"rowMain")
    checkCharacterFont(SkillRankFrame2SkillRank,"barValue",11)
    checkCharacterFont(SkillDetailDescriptionText,"body")
    checkCharacterFont(SkillDetailCostText,"body")
    assert(SkillDetailDescriptionText.spacing==(GetLocale()=="zhCN" and 8 or 5))
    local header=SkillTypeLabel1.dfHeader
    for i,part in ipairs({"left","mid","right"}) do
        assert(string.find(header[i].texture,"professions\\hdr_"..part..".tga",1,true))
    end
    assert(SkillTypeLabel1:GetNormalTexture().alpha==0 and SkillTypeLabel1:GetHighlightTexture().alpha==0)
    assert(string.find(SkillTypeLabel1.dfGlyph.texture,"recipe\\collapse.tga",1,true))
    SkillTypeLabel1.isExpanded=nil
    SkillFrameCollapseAllButton.isExpanded=nil
    SkillFrame_UpdateSkills()
    assert(string.find(SkillTypeLabel1.dfGlyph.texture,"recipe\\expand.tga",1,true))
    assert(SkillFrameCollapseAllButton.dfGlyph.texture==SkillTypeLabel1.dfGlyph.texture)
    SkillFrameCollapseAllButton.isExpanded=1
    SkillTypeLabel1.isExpanded=1
    SkillFrame_UpdateSkills()
    assert(string.find(SkillFrameCollapseAllButton.dfGlyph.texture,"recipe\\collapse.tga",1,true))
    assert(SkillRankFrame2Border.alpha==0 and bar.dfSelected:IsShown())
    assert(bar.sr==.46 and bar.sg==.47 and bar.sb==.48 and SkillRankFrame2SkillRank.anchor=="CENTER")
    assert(SkillFrameExpandButtonFrame.x==-27 and SkillFrameExpandButtonFrame.y==-11)
    assert(SkillTypeLabel1.x==0 and SkillTypeLabel1.y==-15 and SkillTypeLabel1.dfHeader)
    for _,v in ipairs({0,1,270,2999,3000,1}) do
        bar:SetValue(v)
        SkillFrame_UpdateSkills()
        assert(bar:GetValue()==v and bar.width==111)
    end
    call(SkillRankFrame2Border,"OnMouseWheel",-2)
    assert(native.skillOffset==2 and bar.sr==52/255 and bar.sg==117/255 and bar.sb==169/255)
    call(SkillTypeLabel1,"OnMouseWheel",2)
    assert(native.skillOffset==0 and SkillListScrollFrameScrollChildFrame.height==372+8*15)
    assert(SkillDetailStatusBarUnlearnButton:GetScript("OnClick")==native.confirm)
    local unlearn=SkillDetailStatusBarUnlearnButton
    assert(unlearn.width-unlearn.hit[1]-unlearn.hit[2]==20 and unlearn.height-unlearn.hit[3]-unlearn.hit[4]==20)
    local detail,child=SkillDetailScrollFrame,SkillDetailScrollChildFrame
    assert(child:IsShown() and SkillDetailDescriptionText.parent==child and child.height==567)
    assert(SkillDetailDescriptionText.content=="|cffff0000warning|r")
    assert(SkillDetailStatusBar.sr==nil and SkillDetailStatusBar.barTexture==bar.barTexture)
    call(detail,"OnMouseWheel",-1)
    assert(detail.scroll==24)
    nativeDragDetail(1)
    assert(detail.scroll==189 and SkillDetailScrollFrameScrollBar.value==189)
    SkillDetailCostText:Hide()
    SkillFrame_UpdateSkills()
    assert(detail.scroll==163 and SkillDetailStatusBar.sr==.46)
    native.selection=4
    SkillFrame_UpdateSkills()
    assert(SkillDetailStatusBar.sr==52/255 and SkillDetailStatusBar.sg==117/255 and SkillDetailStatusBar.sb==169/255)
    assert(detail.scroll==0)
    SkillDetailDescriptionText:SetHeight(25)
    SkillFrame_UpdateSkills()
    assert(child.height==378 and detail.height==378)
    do
        local original=GetSkillLineInfo
        local cap=300
        function GetSkillLineInfo(index)
            if index==4 then return "Mining",nil,nil,cap,0,0,300 end
            return original(index)
        end
        native.selection=4
        local text=SkillDetailStatusBarSkillRank
        local tabs,tabInfo,spell,icon=GetNumSpellTabs,GetSpellTabInfo,GetSpellName,GetSpellTexture
        function GetNumSpellTabs() return 1 end
        function GetSpellTabInfo() return "General",nil,0,1 end
        function GetSpellName() return "Mining" end
        function GetSpellTexture() return "MiningIcon" end
        event="SPELLS_CHANGED"
        call(bg,"OnEvent")
        event=nil
        call(SkillRankFrame2Border,"OnMouseWheel",-2)
        assert(SkillDetailStatusBar.dfIcon.texture=="MiningIcon" and SkillDetailStatusBar.dfIconBorder:IsShown())
        checkUV(SkillDetailStatusBar.dfIcon,4/64,60/64,4/64,60/64)
        assert(string.find(SkillDetailStatusBar.dfIconBorder.texture,"doll-trim.tga",1,true))

        local analysis=child.dfAnalysis
        assert(string.find(bar.dfMax.texture,"recipe\\checkbox-check.tga",1,true))
        assert(string.find(bar.dfSelected.texture,"recipe\\row-active.tga",1,true))
        assert(string.find(bar.dfGlow.texture,"recipe\\row-hover.tga",1,true))
        assert(bar.dfMax:IsShown() and SkillRankFrame2SkillRank.red==1 and bar.dfIcon.texture=="MiningIcon")
        assert(SkillRankFrame2SkillRank.width==109 and SkillRankFrame2SkillName.width==119)
        assert(text.content=="300 / 300" and analysis.fields.limit.content==DFUI.L("已练满"))
        do
            local rowBinds,detailBinds=bar.dfIcon.bindCount,SkillDetailStatusBar.dfIcon.bindCount
            local bannerBinds=child.dfScene.bindCount
            local reads=0
            function GetSpellTabInfo() return "General",nil,0,60 end
            function GetSpellName(i) return i==52 and "Mining" or "Ability"..i end
            function GetSpellTexture(i)
                reads=reads+1
                return i==52 and "MiningIcon" or "Icon"..i
            end
            event="SPELLS_CHANGED" call(bg,"OnEvent") event=nil
            SkillFrame_UpdateSkills()
            assert(reads==4 and bar.dfIcon.bindCount==rowBinds and SkillDetailStatusBar.dfIcon.bindCount==detailBinds)
            assert(child.dfScene.bindCount==bannerBinds and child.dfScene:IsShown())
            function GetSpellTabInfo() return "General",nil,0,1 end
            function GetSpellName() return "Mining" end
            function GetSpellTexture() return "MiningIcon" end
            event="SPELLS_CHANGED" call(bg,"OnEvent") event=nil
        end
        cap=279
        SkillFrame_UpdateSkills()
        assert(not bar.dfMax:IsShown() and string.find(analysis.fields.limit.content,"21"))
        assert(not analysis.grid:IsVisible() and SkillRankFrame2SkillName.width==119)
        assert(analysis.fields.progress:IsVisible() and analysis.fields.progress.content=="93%")
        assert(analysis.fields.progress.y==-80 and not analysis.fields.effective:IsShown() and SkillDetailStatusBar.y==-106)
        local skillName="单手锤"
        function GetSkillLineInfo(index)
            if index==4 then return skillName,nil,nil,300,0,5,300 end
            return original(index)
        end
        SkillFrame_UpdateSkills()
        assert(analysis.grid:IsVisible() and analysis.fields.effective.content==305)
        assert(not analysis.fields.progress:IsShown() and string.find(text.content,"+5",1,true))
        assert(analysis.same.content=="4.0%" and analysis.higher.content=="7.0%")
        assert(analysis.note:IsVisible() and analysis.note.spacing==(GetLocale()=="zhCN" and 8 or 5))
        assert(analysis.same.width==82 and analysis.higher.width==82)
        assert(analysis.help:IsVisible() and analysis.help.body==DFUI.L("这是使用该武器所需的总命中加成。双持普通攻击另算。"))
        assert(analysis.note.content==DFUI.L("双持普攻另算"))
        analysis.note.measured=38
        SkillFrame_UpdateSkills()
        assert(SkillDetailDescriptionText.y==analysis.note.y-38-12)
        analysis.note.measured=nil
        skillName="Bows"
        SkillFrame_UpdateSkills()
        assert(not analysis.grid:IsVisible() and not analysis.note:IsVisible() and not analysis.help:IsVisible())
        skillName="防御"
        function GetSkillLineInfo(index)
            if index==4 then return skillName,nil,nil,320,0,70,300 end
            return original(index)
        end
        SkillFrame_UpdateSkills()
        assert(analysis.grid:IsVisible() and analysis.higher:IsVisible() and bar.sr==.46)
        assert(analysis.same.content=="1.40%" and analysis.higher.content=="2.00%" and string.find(analysis.note.content,"50"))
        assert(analysis.help.body==DFUI.L("按当前总防御估算同级与高三级敌人的基础被暴击几率。正面普攻的实际暴击和碾压几率见角色属性。"))
        assert(analysis.fields.effective.content==390 and not string.find(text.content,"/"))
        assert(string.find(text.content,"+70",1,true) and not analysis.fields.progress:IsVisible())
        assert(analysis.fields.effectiveLabel.content==DFUI.L("总防御"))
        local value,maxRank=137,225
        skillName="烹饪"
        function GetSkillLineInfo(index)
            if index==4 then return skillName,nil,nil,value,0,0,maxRank end
            return original(index)
        end
        SkillFrame_UpdateSkills()
        local fill=SkillDetailStatusBar.dfFill
        assert(fill.parent==SkillDetailStatusBar and fill.layer=="ARTWORK" and text.layer=="OVERLAY")
        assert(fill:IsVisible() and fill.height==17 and math.abs(fill.width-192*137/225)<.01)
        assert(fill.blue==169/255 and text.content=="137 / 225" and text:IsVisible())
        assert(string.find(bar.dfIcon.texture,"INV_Misc_Food_15",1,true))
        assert(SkillRankFrame2SkillRank.content==text.content and analysis.fields.progress.content=="61%")
        assert(string.find(analysis.fields.limit.content,"88"))
        assert(child.dfCooking:IsVisible() and not child.dfLearned:IsVisible())
        assert(child.dfScene.allPoints.height==75 and child.dfScene.allPoints.width==216)
        assert(analysis.heading.dfArt.width==208 and analysis.heading.dfArt.height==29)
        assert(SkillDetailStatusBarSkillName.green==.82 and SkillDetailDescriptionText.blue==DFUI.Typography.style.body.color[3])
        assert(bar.dfTrough.layer=="OVERLAY" and bar.dfTrough.parent==bar.dfSelected.parent)
        assert(math.abs(bar.dfShine.width-111*137/225)<.01 and bar.dfShine:IsShown())
        assert(SkillDetailStatusBar.dfShine.width==fill.width)
        if missingAtlas then
            assert(child.dfScene:IsShown() and string.find(child.dfScene.texture,"doll-orig.blp",1,true))
        else
            assert(child.dfScene:IsShown() and string.find(child.dfScene.texture,"doll-landscapes.tga",1,true))
            assert(not child.dfScene.allPoints:IsShown())
            checkUV(child.dfScene,.001,.999,171.5/512,338.5/512)
        end
        local function checkSkillScene(id)
            local scene=child.dfScene
            assert(scene:IsShown() and not child.dfCooking:IsShown(),skillName)
            checkSceneUV(scene,id,"skl")
            local icon=SkillDetailStatusBar.dfIcon
            assert(bar.dfIcon.texture==icon.texture and icon.texture~="PriorIcon",skillName)
            checkUV(bar.dfIcon,unpack(icon.uv))
            if id~=23 then assert(not string.find(icon.texture,"INV_Misc_Book_09",1,true),skillName) end
        end
        local landscape=child.dfScene
        local seenIcons={}
        for i,name in ipairs({"单手锤","双手锤","单手剑","双手剑","单手斧","双手斧","匕首","法杖","长柄武器",
            "防御","徒手","拳套","弓","枪械","弩","投掷武器","魔杖","急救","生存技能","骑术","钓鱼","开锁",
            "毒药","未知技能","炼金术","锻造","附魔","工程学","草药学","铭文","珠宝加工","制皮","采矿","剥皮","裁缝","野兽训练",
            "布甲","皮甲","锁甲","板甲","盾牌","长矛","双武器","熔炼","小伙伴","坐骑","雕文","玩具",
            "语言：通用语","语言：兽人语","语言：矮人语","语言：达纳苏斯语","语言：牛头人语","语言：萨拉斯语",
            "语言：龙语","语言：恶魔语","语言：泰坦语","语言：古代语","语言：侏儒语","语言：巨魔语","语言：亡灵语","语言：地精语",
            "种族特长 - 人类","兽人种族特长","矮人种族特长","暗夜精灵种族特长","牛头人种族特长",
            "种族-精灵","种族特长 - 侏儒","种族特长 - 巨魔","亡灵种族特长","种族-地精",
            "骑术：马","骑术：狼","骑术：豹","骑术：羊","骑术：迅猛龙","骑术：机械陆行鸟","骑术：骸骨战马","骑术：科多兽","游泳","视觉特效"}) do
            skillName=name
            SkillFrame_UpdateSkills()
            checkSkillScene(i-1)
            local signature=bar.dfIcon.texture..table.concat(bar.dfIcon.uv,",")
            assert(not seenIcons[signature],name)
            seenIcons[signature]=true
        end
        skillName="徒手战斗"
        SkillFrame_UpdateSkills()
        checkSkillScene(10)
        assert(not landscape:IsShown())
        skillName="双手剑"
        failPages=true
        SkillFrame_UpdateSkills()
        assert(not child.dfScene:IsShown() and child.dfScene.allPoints:IsShown())
        failPages=false
        SkillFrame_UpdateSkills()
        checkSkillScene(3)
        do
            local class,nt,tab=UnitClass,GetNumTalentTabs,GetTalentTabInfo
            function GetSpellTabInfo() return "Survival","HunterTab",0,0 end
            function UnitClass() return "猎人","HUNTER" end
            function GetNumTalentTabs() return 1 end
            function GetTalentTabInfo() return "Maîtrise des bêtes","icon",0,"HunterBeastMastery" end
            skillName,value,maxRank="Maîtrise des bêtes",1,1
            event="SPELLS_CHANGED" call(bg,"OnEvent") event=nil
            local tree=child.dfScene
            assert(tree:IsShown() and string.find(tree.texture,"dfbg_hunterbeastmastery",1,true))
            skillName="Survival"
            SkillFrame_UpdateSkills()
            assert(child.dfScene==tree and string.find(tree.texture,"dfbg_huntersurvival",1,true))
            assert(bar.dfIcon.texture=="HunterTab")
            value,maxRank=1,75
            SkillFrame_UpdateSkills()
            checkSkillScene(18)
            assert(bar.dfIcon.texture~="HunterTab")
            assert(not tree:IsShown())
            local originalTexture=GetSpellTexture
            function GetSpellTabInfo() return "General",nil,0,1 end
            function GetSpellTexture() return "Interface\\Icons\\Spell_Fire_Fire" end
            local originalName=GetSpellName
            function GetSpellName() return "Survival" end
            event="SPELLS_CHANGED" call(bg,"OnEvent") event=nil
            assert(string.find(bar.dfIcon.texture,missingAtlas and "INV_Torch_Lit" or "doll-sym.tga",1,true))
            GetSpellTexture,GetSpellName=originalTexture,originalName
            function UnitClass() return "战士","WARRIOR" end
            function GetSpellTabInfo() return "Arms","Interface\\Icons\\Ability_Rogue_Eviscerate",0,0 end
            skillName,value,maxRank="Arms",1,1
            event="SPELLS_CHANGED" call(bg,"OnEvent") event=nil
            assert(string.find(bar.dfIcon.texture,"INV_Sword_27",1,true))
            assert(bar.dfIcon.texture==SkillDetailStatusBar.dfIcon.texture)
            function GetSpellTabInfo() return "General",nil,0,1 end
            UnitClass,GetNumTalentTabs,GetTalentTabInfo=class,nt,tab
            event="SPELLS_CHANGED" call(bg,"OnEvent") event=nil
        end
        skillName,value,maxRank="烹饪",279,300
        SkillFrame_UpdateSkills()
        assert(text.content=="279 / 300" and analysis.fields.progress.content=="93%")
        assert(child.dfCooking:IsVisible() and string.find(analysis.fields.limit.content,"21"))
        assert(child.dfScene==landscape and landscape:IsShown())
        skillName,value="双手斧",300
        SkillFrame_UpdateSkills()
        assert(analysis.grid:IsVisible() and analysis.same.content=="5.0%" and analysis.higher.content=="8.0%")
        assert(not child.dfCooking:IsShown() and text.content=="300 / 300" and bar.dfMax:IsShown())
        checkSkillScene(5)
        skillName,value,maxRank="双手锤",4,303
        SkillFrame_UpdateSkills()
        assert(not bar.dfMax:IsShown() and math.abs(fill.width-192*4/303)<.001)
        skillName="烹饪"
        value,maxRank=0,225
        SkillFrame_UpdateSkills()
        assert(not analysis.grid:IsVisible() and child.dfCooking:IsVisible())
        assert(not fill:IsShown() and text.content=="0 / 225")
        assert(not bar.dfShine:IsShown() and not SkillDetailStatusBar.dfShine:IsShown())
        skillName="草药学"
        SkillFrame_UpdateSkills()
        checkSkillScene(28)
        assert(string.find(bar.dfIcon.texture,"Spell_Nature_NatureTouchGrow",1,true))
        skillName="生存技能"
        SkillFrame_UpdateSkills()
        assert(string.find(bar.dfIcon.texture,missingAtlas and "INV_Torch_Lit" or "doll-sym.tga",1,true))
        function GetSpellTabInfo() return "惩戒","RetributionIcon",0,1 end
        function GetSpellName() return "生存" end
        function GetSpellTexture() return "SurvivalIcon" end
        skillName,value,maxRank="惩戒",1,1
        event="SPELLS_CHANGED"
        call(bg,"OnEvent")
        event=nil
        assert(bar.dfIcon.texture=="RetributionIcon" and SkillDetailStatusBar.dfIcon.texture=="RetributionIcon")
        assert(bar.sa==0 and SkillDetailStatusBar.sa==0 and not fill:IsShown() and not bar.dfMax:IsShown())
        assert(text.content==DFUI.L("已学会"))
        assert(child.dfLearned:IsVisible() and child.dfRelated:IsVisible() and not child.dfCooking:IsShown())
        local previous,top=SkillDetailDescriptionText:GetText(),child.dfRelated.y
        for _,empty in ipairs({"   ","|cffffffff|r ","|cffffffff |r"}) do
            SkillDetailDescriptionText:SetText(empty)
            SkillFrame_UpdateSkills()
            assert(not child.dfLearned:IsShown() and child.dfRelated:IsVisible() and child.dfRelated.y>top)
            assert(text.content==DFUI.L("已学会"))
        end
        SkillDetailDescriptionText:SetText(previous)
        SkillFrame_UpdateSkills()
        assert(child.dfLearned:IsVisible() and child.dfRelated.y==top)
        log("PASS: blank class description collapses without losing rank or related spells")
        assert(text.anchor=="LEFT" and text.x==33 and text.green==1)
        assert(not bar.dfShine:IsShown() and not bar.dfTrough:IsShown())
        -- A populated spellbook tab confirms a class proficiency at rank zero.
        value=0
        SkillFrame_UpdateSkills()
        assert(child.dfLearned:IsVisible() and text.content==SkillRankFrame2SkillRank.content and text.content~="")
        function GetSpellTabInfo() return "惩戒","RetributionIcon",0,0 end
        event="SPELLS_CHANGED"
        call(bg,"OnEvent")
        event=nil
        assert(text.content=="" and not child.dfLearned:IsVisible() and not child.dfRelated:IsVisible())
        function GetSpellTabInfo() return "惩戒","RetributionIcon",0,1 end
        event="SPELLS_CHANGED"
        call(bg,"OnEvent")
        event=nil
        skillName,value,maxRank="生存技能",150,150
        SkillFrame_UpdateSkills()
        assert(bar.dfIcon.texture=="SurvivalIcon" and bar.sa==1 and bar.dfMax:IsShown())
        assert(not child.dfRelated:IsShown() and not child.dfLearned:IsShown())
        assert(text.anchor=="CENTER")
        assert(fill:IsShown() and fill.width==192 and text.content=="150 / 150")
        SkillDetailCostText:Show()
        SkillFrame_UpdateSkills()
        assert(not fill:IsShown())
        SkillDetailCostText:Hide()
        GetNumSpellTabs,GetSpellTabInfo,GetSpellName,GetSpellTexture=tabs,tabInfo,spell,icon
        GetSkillLineInfo=original
        call(SkillTypeLabel1,"OnMouseWheel",2)
        assert(string.find(SkillDetailStatusBar.dfIcon.texture,"INV_Misc_Book_09") and not analysis.grid:IsVisible())
    end
    SkillDetailCostText:Show()
    native.selection=0
    SkillFrame_UpdateSkills()
    assert(not SkillDetailCostText:IsShown() and detail.scroll==0)
    local prompt=find(function(w) return w.content==DFUI.L("选择一项技能查看详情") end)
    assert(prompt:IsShown())
    native.selection=2
    SkillFrame_UpdateSkills()
    assert(not prompt:IsShown())
    do
        local oldInfo,count,oldSelection=GetSkillLineInfo,native.lines,native.selection
        local reads=0
        native.lines,native.selection=80,54
        function GetSkillLineInfo(i)
            reads=reads+1
            if math.mod(i,10)==1 then return "Group"..i,true,true end
            return "Skill"..i,nil,nil,5,0,0,300
        end
        SkillListScrollFrame.offset=32
        SkillFrame_UpdateSkills()
        assert(reads<40 and SkillFrame.dfGroup=="Group51")
        native.selection=29
        SkillFrame_UpdateSkills()
        assert(SkillFrame.dfGroup=="Group21")
        native.selection=34
        SkillFrame_UpdateSkills()
        assert(SkillFrame.dfGroup=="Group31")
        GetSkillLineInfo,native.lines,native.selection=oldInfo,count,oldSelection
        SkillListScrollFrame.offset=0
        SkillFrame_UpdateSkills()
    end
    call(SkillListScrollFrame,"OnMouseWheel",-100)
    assert(SkillListScrollFrame.offset==8)
    native.lines=13
    SkillFrame_UpdateSkills()
    assert(native.skillOffset==1)
    log("PASS skills: clicks, active tab art, localized colors, cost, native child, drag, clamp, reset, collapse")
end
do
    call(bg.Tabs[3],"OnClick")
    assert(visited=="ReputationFrame" and ReputationFrame:IsVisible())
    call(bg.Tabs[4],"OnClick")
    local sounds=0
    PlaySound=function() sounds=sounds+1 end
    ToggleCharacter("ReputationFrame")
    assert(sounds==1 and bg.selectedTab==bg.Tabs[3])
    PlaySound=noop
    assert(bg.width==540 and ReputationListScrollFrame.width==278 and ReputationBar1.y==-12)
    assert(bg.dfCompact:IsVisible() and not bg.portrait:IsVisible())
    if GetLocale()=="zhCN" then
        checkTabFont(bg.Tabs[3].Text)
        assert(bg.Tabs[3].Text.blue==1 and bg.Tabs[4].Text.green==.82)
    end
    local b=ReputationBar1
    -- A direct OnMouseUp call bypasses mouse routing. The mouse-enabled,
    -- full-page ReputationFrame must be strictly below both kinds of rows.
    local function above(w,under)
        assert(w:GetFrameLevel()>under:GetFrameLevel(),(w:GetName() or "tab").." "..w:GetFrameLevel().." <= "..under:GetName().." "..under:GetFrameLevel())
    end
    assert(b.mouse and ReputationFrame.mouse)
    above(ReputationListScrollFrame,ReputationFrame)
    above(b,ReputationFrame)
    above(ReputationHeader1,ReputationFrame)
    above(ReputationDetailFrame,ReputationFrame)
    for _,box in ipairs({ReputationDetailAtWarCheckBox,ReputationDetailInactiveCheckBox,ReputationDetailMainScreenCheckBox}) do
        above(box,ReputationDetailFrame)
    end
    call(ReputationHeader1,"OnClick")
    assert(native.folded)
    for _,v in ipairs({0,1,270,2999,3000,1}) do
        b:SetValue(v)
        ReputationFrame_Update()
        assert(b:GetValue()==v and b.width==111 and b.barTexture==SkillRankFrame2.barTexture)
        if v==0 then assert(not b.dfShine:IsShown())
        else assert(b.dfShine:IsShown() and math.abs(b.dfShine.width-111*v/3000)<.01) end
        assert(b.sr==0 and b.sg==.6 and b.sb==.1)
    end
    assert(ReputationListScrollFrame.mouse==false and b:GetFrameLevel()>ReputationListScrollFrame:GetFrameLevel())
    assert(ReputationBar1ReputationBarLeft.alpha==0 and ReputationBar1ReputationBarRight.alpha==0)
    assert(ReputationBar1FactionName.x==-125 and ReputationHeader1.width==278 and b.hit[1]==-159)
    assert(ReputationBar1Highlight1.alpha==0 and ReputationBar1Highlight2.alpha==0)
    assert(ReputationHeader1.dfHeader and not ReputationFrameFactionLabel:IsShown())
    checkCharacterFont(ReputationHeader1NormalText,"groupTitle")
    assert(ReputationDetailFrame.dfBody.spacing==(GetLocale()=="zhCN" and 8 or 5))
    assert(ReputationHeader1.dfHeader[2].texture==SkillTypeLabel1.dfHeader[2].texture)
    checkCharacterFont(ReputationDetailFactionName,"groupTitle")
    checkCharacterFont(ReputationBar1FactionStanding,"barValue",11)
    for _,fs in ipairs({ReputationBar1FactionName,ReputationDetailAtWarCheckBoxText,
        ReputationDetailInactiveCheckBoxText,ReputationDetailMainScreenCheckBoxText}) do checkCharacterFont(fs,"check") end
    checkCharacterFont(ReputationDetailFactionDescription,"body")
    checkCharacterFont(b.dfWatch,"rowSub")
    local dialog=ReputationDetailFrame
    assert(dialog.width==221 and dialog.height==386 and dialog.relativeTo==DFUI_ReputationDetailInset)
    local rock=DFUI_ReputationDetailInset.bg
    assert(string.find(rock.texture,"UI-Background-Rock.blp",1,true) and rock.blue==1 and not ReputationDetailDivider:IsShown())
    assert(string.find(DFUI_SkillDetailInset.bg.texture,"classbg-mage.tga",1,true))
    assert(ReputationDetailFactionName.green==.82 and dialog.dfBody.blue==DFUI.Typography.style.body.color[3])
    assert(not ReputationDetailMainScreenCheckBox:IsShown() and dialog.dfTrack:IsShown())
    local oldSelect,oldInfo=GetSelectedFaction,GetFactionInfo
    function GetSelectedFaction() return 1 end
    function GetFactionInfo() return "Test","",6,3000,6000,4800 end
    b:SetValue(1800)
    b.standingText="Test"
    ReputationFrame_Update()
    assert(dialog.dfProgress:IsShown() and dialog.dfProgress.content=="1,800 / 3,000")
    b.tooltip="1800 / 3000"
    call(b,"OnEnter")
    ReputationFrame_Update()
    assert(ReputationBar1FactionStanding.content==b.tooltip)
    call(b,"OnLeave")
    assert(b.dfSelected:IsShown() and ReputationBar1FactionStanding.content=="Test" and dialog.dfPercent.content=="60%")
    local oldText,oldSex=GetText,UnitSex
    function UnitSex() return 2 end
    function GetText(key) return key=="FACTION_STANDING_LABEL7" and "崇敬" or "尊敬" end
    function GetFactionInfo() return "暴风城","",6,9000,21000,19560 end
    ReputationFrame_Update()
    assert(dialog.dfPercent.content=="88%" and dialog.dfProgress.content=="10,560 / 12,000")
    assert(ReputationBar1FactionName.green==DFUI.Typography.style.rowMain.selected[2] and dialog.dfProgress.parent.width==191)
    assert(dialog.dfTrack.height==22 and dialog.dfTrack.y==16)
    if GetLocale()=="zhCN" then assert(dialog.dfTrack.label.fontSize==13) end
    local meter=dialog.dfProgress.parent
    assert(meter.dfFill.layer=="ARTWORK" and meter.dfShine.layer=="OVERLAY")
    assert(meter.dfFill.green==.506 and meter.dfFill.height==17)
    assert(meter.dfFill.width==meter.dfShine.width and meter.dfShine:IsShown())
    assert(dialog.dfScene.allPoints.width==217 and dialog.dfScene.allPoints.height==75)
    if missingAtlas then
        assert(dialog.dfScene:IsShown() and dialog.dfIconBorder:IsShown())
        assert(string.find(dialog.dfScene.texture,"doll-orig.blp",1,true))
        assert(string.find(b.dfIcon.texture,"INV_Shield_06",1,true))
    else
        assert(not dialog.dfIconBorder:IsShown() and not b.dfIconBorder:IsShown() and dialog.dfIcon.width==44)
        assert(not dialog.dfIconBorder.dfGlint:IsShown())
        assert(dialog.dfScene:IsShown() and string.find(dialog.dfScene.texture,"doll-landscapes.tga",1,true))
        checkUV(dialog.dfScene,.001,.999,1.5/512,168.5/512)
        checkUV(b.dfIcon,1/256,63/256,65/256,127/256)
        local binds,detailBinds,bannerBinds=b.dfIcon.bindCount,dialog.dfIcon.bindCount,dialog.dfScene.bindCount
        ReputationFrame_Update()
        assert(b.dfIcon.bindCount==binds and dialog.dfIcon.bindCount==detailBinds)
        assert(dialog.dfScene.bindCount==bannerBinds and dialog.dfScene:IsShown())
    end
    do
        local original=dialog.dfScene
        local names={"加基森","棘齿城","永望镇","藏宝海湾","Unknown faction","诺莫瑞根流亡者",
            "达纳苏斯","铁炉堡","银月幸存者","银翼要塞","阿拉索联军","雷矛卫队",
            "银色黎明","塞纳里奥议会","瑟银兄弟会","奥格瑞玛","暗矛巨魔","雷霆崖","幽暗城",
            "战歌氏族","污染者","霜狼氏族","赞达拉部族","木喉要塞","血帆海盗","暗月马戏团",
            "诺兹多姆的子嗣","海达希亚水元素","拉文霍德","辛迪加","辛德拉","蛮锤部族",
            "冬刃豹训练师","吉尔吉斯半人马","玛格拉姆半人马","达拉然",
            "库尔提拉斯","德莱尼流亡者","时光守护者","热砂血环","杜隆塔尔工会","恶齿巨魔",
            "塞拉摩","断矛巨魔","暴掠龙训练师","莫洛加","石槌部族","大地之环"}
        local selected
        function GetFactionInfo() return selected,"",5,3000,9000,5003 end
        local regions,seen=nil,{}
        for i,name in ipairs(names) do
            selected=name
            ReputationFrame_Update()
            regions=regions or dialog.dfScene
            assert(dialog.dfScene==regions and regions:IsShown())
            assert(not original:IsShown())
            checkSceneUV(regions,i-1,"rep")
            local icon=dialog.dfIcon
            assert(b.dfIcon.texture==icon.texture and not string.find(icon.texture,"INV_Misc_Map_01",1,true),name)
            checkUV(b.dfIcon,unpack(icon.uv))
            local signature=icon.texture..":"..table.concat(icon.uv,",")
            assert(not seen[signature],name)
            seen[signature]=true
            if missingAtlas then
                assert(string.find(icon.texture,"Interface\\Icons\\",1,true),name)
            elseif i==5 or i>=16 then
                assert(string.find(icon.texture,"doll-fx.tga",1,true),name)
                local slot=i==5 and 33 or i-16
                local x,y=math.mod(slot,8)*64,math.floor(slot/8)*64
                checkUV(icon,(x+3)/512,(x+61)/512,(y+3)/512,(y+61)/512)
            end
        end
        selected="Booty Bay"
        ReputationFrame_Update()
        checkSceneUV(regions,3,"rep")
        assert(dialog.dfProgress.content=="2,003 / 6,000" and dialog.dfPercent.content=="33%")
        selected="Stormwind"
        ReputationFrame_Update()
        assert(dialog.dfScene==original and original:IsShown())
        assert(not regions:IsShown())
        selected="铁炉堡"
        failPages=true
        ReputationFrame_Update()
        assert(not regions:IsShown() and regions.allPoints:IsShown())
        failPages=false
        ReputationFrame_Update()
        assert(regions:IsShown())
        checkSceneUV(regions,7,"rep")
    end
    function GetFactionInfo() return "铁炉堡","",6,9000,21000,17240 end
    function b:GetMinMaxValues() return 0,12000 end
    b:SetValue(8240)
    b.standingText="尊敬"
    ReputationFrame_Update()
    local suffix=(GetLocale()=="zhCN" or GetLocale()=="zhTW") and DFUI.L(" 点") or ""
    assert(dialog.dfRemaining.content=="3,760"..suffix)
    assert(dialog.dfScene:IsShown() and dialog.dfIcon.width==32 and dialog.dfIconBorder.dfGlint:IsShown())
    assert(dialog.dfIconBorder:IsShown() and b.dfIconBorder:IsShown() and dialog.dfRank.content=="尊敬")
    assert(dialog.dfProgress.content=="8,240 / 12,000" and ReputationBar1FactionStanding.content=="尊敬" and dialog.dfPercent.content=="69%")
    assert(dialog.dfNextLabel.content==string.format(DFUI.L("距%s还差"),"崇敬"))
    assert(dialog.dfTrack.label.content==DFUI.L("追踪声望"))
    function GetFactionInfo() return "达纳苏斯","联盟城市",5,3000,9000,8145 end
    function b:GetMinMaxValues() return 0,6000 end
    b:SetValue(5145)
    b.standingText="友善"
    ReputationFrame_Update()
    assert(dialog.dfProgress.content=="5,145 / 6,000" and ReputationBar1FactionStanding.content=="友善" and dialog.dfPercent.content=="86%")
    assert(dialog.dfRemaining.content=="855"..suffix)
    function GetFactionInfo() return "暴风城","",6,9000,21000,19625 end
    ReputationFrame_Update()
    assert(dialog.dfPercent.content=="89%" and dialog.dfProgress.content=="10,625 / 12,000")
    assert(math.abs(meter.dfFill.width-191*10625/12000)<.001 and meter.dfShine.width==meter.dfFill.width)
    assert(dialog.dfRemaining.content=="1,375"..suffix)
    function GetFactionInfo() return "暴风城","",6,9000,21000,9000 end
    ReputationFrame_Update()
    assert(not meter.dfShine:IsShown() and not meter.dfFill:IsShown() and meter.dfTrough:IsShown())
    function GetFactionInfo() return "Test","",8,42000,42000,42000 end
    ReputationFrame_Update()
    assert(not dialog.dfProgress:IsShown() and dialog.dfNextLabel.content=="" and dialog.dfPercent.content=="")
    GetText,UnitSex=oldText,oldSex
    GetSelectedFaction,GetFactionInfo=oldSelect,oldInfo
    ReputationBar1Check:Show()
    ReputationBar1AtWarCheck:Show()
    ReputationFrame_Update()
    call(ReputationBar1AtWarCheck,"OnMouseUp")
    assert(native.chosen==1)
    assert(b.dfWatch:IsShown() and not b.dfSelected:IsShown())
    assert(ReputationBar1FactionName.width==28 and ReputationBar1Check.alpha==0)
    ReputationBar1Check:Hide()
    ReputationBar1AtWarCheck:Hide()
    ReputationFrame_Update()
    assert(ReputationBar1FactionName.width==119 and not b.dfWatch:IsShown())
    local controls=ReputationListScrollFrame.controls
    for i,w in ipairs({ReputationFrame,ReputationHeader1,b,ReputationBar1AtWarCheck,ReputationListScrollFrame}) do
        assert(w.wheel and w:GetScript("OnMouseWheel"))
        call(w,"OnMouseWheel",-1)
        assert(native.repOffset==i and b.id==i+1 and ReputationListScrollFrameScrollBar.value==i*26)
        assert(b.sr==.9 and b.sg==.7 and b.sb==0)
    end
    assert(ReputationListScrollFrameScrollChildFrame.height==375+10*26)
    controls.onScrollAbs(1)
    ReputationBar1AtWarCheck:Show()
    call(ReputationBar1AtWarCheck,"OnMouseUp")
    assert(native.chosen==11)
    ReputationBar1AtWarCheck:Hide()
    native.chosen=nil
    call(b,"OnMouseUp")
    assert(native.repOffset==10 and native.chosen==11)
    controls.onScrollDelta(-1)
    assert(native.repOffset==9)
    native.dispatch=true
    local refreshes=native.repUpdates
    call(b,"OnMouseWheel",9)
    assert(native.repUpdates==refreshes+1 and native.repOffset==0 and b.id==1)
    native.dispatch=false
    local watched
    function GetFactionInfo(id) return "Test","Long description",6,3000,6000,4800,nil,true,nil,nil,id==watched end
    function GetSelectedFaction() return 1 end
    function SetWatchedFactionIndex(id) watched=id end
    dialog.dfBody.measured=241
    call(ReputationListScrollFrame,"OnMouseWheel",-100)
    assert(ReputationListScrollFrame.offset==10 and dialog.dfBody.content=="Long description")
    assert(b.sr==.263 and b.sg==.506 and b.sb==.373 and not b.dfSelected:IsShown())
    call(dialog.dfTrack,"OnClick")
    assert(watched==1 and dialog.dfTrack.label.content==DFUI.L("取消追踪"))
    call(dialog.dfTrack,"OnClick")
    assert(watched==0)
    local sc=dialog.dfBody.parent.parent
    call(sc,"OnMouseWheel",-20)
    assert(sc.scroll==160 and dialog.height==386)
    native.factions=7
    dialog.dfBody.measured=13
    ReputationFrame_Update()
    assert(native.repOffset==0 and sc.scroll==0 and dialog.height==386)
    GetSelectedFaction,GetFactionInfo,SetWatchedFactionIndex=oldSelect,oldInfo,nil
    log("PASS reputation: tab, hotkey, frame levels, header, native progress, recycled row and war marker clicks, detail sizing")
end
do
    call(bg.Tabs[5],"OnClick")
    local arena=button("竞技场")
    assert(not arena:IsVisible() and HonorFrame:IsVisible())
    assert(not bg.dfCompact:IsShown())
    assert(bg.dfPageTitle.fontSize==DFUI.Typography.title)
    for _,tab in ipairs(bg.Tabs) do checkTabFont(tab.Text) end
    checkUV(bg.edges[1],1/512,151/512,153/512,303/512)
    call(arena,"OnClick")
    assert(HonorFrame:IsVisible())
    HonorFrame_Update()
    assert(HonorFrameCurrentPVPTitle.y==-20 and HonorFrameProgressBar.width==311)
    assert(HonorFrameCurrentPVPRank.anchor=="RIGHT" and HonorFrameCurrentPVPRank.x==143)
    assert(string.find(HonorFrameProgressBar.barTexture,"doll-skills-bar.tga",1,true))
    local art=HonorFrame.dfHonor
    assert(art[1].width+art[2].width==319 and art[1].height+art[3].height==363)
    assert(art[1].uv[2]==253/256 and art[2].uv[2]==66/128 and art[3].uv[4]==107/128)
    assert(HonorFrameCurrentSessionTitle.y==-53 and HonorFrameLifeTimeRank.y>=-355)
    CreateFrame("Frame","ArenaFrame",CharacterFrame):Hide()
    CreateFrame("Frame","ArenaFramePoints",ArenaFrame)
    local roster=CreateFrame("Frame","ArenaFrameDetailsFrame",ArenaFrame)
    CreateFrame("FontString","ArenaFrameDetailsFrameTitle",roster)
    local member=CreateFrame("Frame","ArenaFrameDetailsFrameMember1",roster)
    local captain=CreateFrame("Texture","ArenaFrameDetailsFrameMember1CaptainIcon",member)
    local kick=CreateFrame("Button","ArenaFrameDetailsFrameMember1KickButton",member)
    kick:SetScript("OnClick",nativeRotate)
    for i=1,3 do
        local team=CreateFrame("Button","ArenaFrameTeam"..i,ArenaFrame)
        team.SetAlpha=recordAlpha
        local details=CreateFrame("Frame","ArenaFrameTeam"..i.."Details",team)
        details:Hide()
        CreateFrame("FontString","ArenaFrameTeam"..i.."Text",team)
        CreateFrame("FontString","ArenaFrameTeam"..i.."DetailsName",details):SetText("Eagles")
        for _,key in ipairs({"WeekRank","WeekLabel","WeekGames","WeekWins","WeekSeparator","SeasonSeparator","SeasonGames","SeasonWins","RankLabel","WinLossLabel","GamesLabel"}) do
            CreateFrame("FontString","ArenaFrameTeam"..i.."Details"..key,details)
        end
        team:SetScript("OnClick",nativeRotate)
        CreateFrame("Texture","ArenaFrameTeam"..i.."Top",team)
        CreateFrame("Texture","ArenaFrameTeam"..i.."Background",team)
    end
    ArenaFrame:SetScript("OnEvent",function()
        ArenaFrameTeam1Details:Show()
        ArenaFrameTeam1DetailsWeekRank:SetText(0)
        ArenaFrameTeam1DetailsWeekGames:SetText(16)
        ArenaFrameTeam1DetailsWeekWins:SetText(10)
        ArenaFrameTeam1DetailsSeasonGames:SetText(0)
        ArenaFrameTeam1DetailsSeasonWins:SetText(0)
        ArenaFrameTeam2Details:Show()
        ArenaFrameTeam2DetailsWeekRank:SetText("17")
    end)
    event="ADDON_LOADED"
    call(bg,"OnEvent","Arena")
    assert(arena:IsVisible())
    checkNavigation(ArenaFrame)
    assert(arena:GetFrameLevel()>ArenaFrame:GetFrameLevel())
    assert(ArenaFramePoints.y==13 and ArenaFrameTeam1.y==-12 and ArenaFrameTeam3.y==-256)
    assert(ArenaFrameTeam1.alpha==.4 and ArenaFrameTeam3.alpha==.4)
    event,arg2="CHAT_MSG_ADDON","S2C_INFO;example"
    call(ArenaFrame,"OnEvent","TW_ARENA")
    assert(ArenaFrameTeam1.alpha==1 and ArenaFrameTeam1DetailsWeekRank:GetText()=="—")
    assert(ArenaFrameTeam2DetailsWeekRank:GetText()=="17" and ArenaFrameTeam3.alpha==.4)
    local rates=ArenaFrame.dfArenaRows[1].rates
    assert(rates.Week.content=="63%" and rates.Season.content=="—")
    ArenaFrame.currentTeam=1
    arg2="S2C_ROSTER;example"
    kick:Hide()
    call(ArenaFrame,"OnEvent","TW_ARENA")
    local label=find(function(w) return w.relativeTo==kick and w.anchor=="RIGHT" end)
    assert(string.find(ArenaFrameDetailsFrameTitle.content,"Eagles") and label.content==DFUI.L("队长"))
    captain:Hide()
    kick:Show()
    call(ArenaFrame,"OnEvent","TW_ARENA")
    assert(label.content==DFUI.L("移除") and kick:GetScript("OnClick")==nativeRotate)
    kick:Hide()
    call(ArenaFrame,"OnEvent","TW_ARENA")
    assert(label.content=="")
    assert(string.find(ArenaFrameTeam3Text.content,"5v5") and string.find(ArenaFrameTeam3Text.content,DFUI.L("未加入战队"),1,true))
    event,arg2="ADDON_LOADED",nil
    assert(ArenaFrameTeam2:GetScript("OnClick")==nativeRotate and ArenaFrameTeam2Top.texture==ArenaFrameTeam2Background.texture)
    assert(string.find(ArenaFrameTeam2Top.texture,"doll-pvp-elements.tga",1,true))
    call(arena,"OnClick")
    assert(ArenaFrame:IsVisible() and not HonorFrame:IsVisible() and arena._dfSelState)
    call(find(function(w) return w._label and w._label.content=="荣誉" end),"OnClick")
    assert(HonorFrame:IsVisible() and not ArenaFrame:IsVisible())
    call(arena,"OnClick")
    call(bg.Tabs[2],"OnClick")
    assert(PetPaperDollFrame:IsVisible() and not arena:IsVisible() and not ArenaFrame:IsVisible())
    assert(PetModelFrame.height==224 and PetModelFrame.x==9 and PetModelFrame.y==-66)
    assert(PetAttributesFrame.y==-290 and PetTrainingPointText.x==-16 and PetPaperDollFrameExpBar.y==36)
    local xpEdge=find(function(w) return w.parent==PetPaperDollFrameExpBar and w.uv and type(w.texture)=="string" and string.find(w.texture,"atlas_main-petxp.tga",1,true) end)
    assert(string.find(xpEdge.texture,"panels\\df\\professions\\atlas_main-petxp.tga",1,true))
    assert(xpEdge.uv[1]==1/512 and xpEdge.uv[2]==443/512 and xpEdge.uv[3]==1/32 and xpEdge.uv[4]==20/32)
    assert(PetStatFrame1.x==6 and PetArmorFrame.x==164 and PetArmorFrame.y==-72)
    assert(-PetAttributesFrame.y-PetArmorFrame.y+PetArmorFrame.height<424-36-PetPaperDollFrameExpBar.height)
    local oldExists=UnitExists
    function UnitExists(unit) return unit=="pet" end
    call(PetPaperDollFrame,"OnEvent")
    local petPortrait=find(function(w) return w.texture=="pet portrait" end)
    assert(petPortrait:IsShown())
    UnitExists=oldExists
    local training=find(function(w) return w.texture and type(w.texture)=="string" and string.find(w.texture,"money.tga",1,true) end)
    assert(training:IsShown() and training.height==22 and training.y==7 and training.width==312)
    local oldXp=GetPetExperience
    function GetPetExperience() return 45,90 end
    local xpText=CreateFrame("FontString","PetPaperDollFrameExpBarText",PetPaperDollFrameExpBar)
    call(PetPaperDollFrameExpBar,"OnLeave")
    assert(xpText:IsShown() and string.find(xpText.content,"45 / 90"))
    pet=false
    call(PetPaperDollFrame,"OnEvent")
    assert(not training:IsShown() and not xpText:IsShown() and not petPortrait:IsShown())
    GetPetExperience=oldXp
    PetTab_Update()
    assert(not bg.Tabs[2]:IsVisible())
    pet=true
    event="PET_UI_UPDATE"
    call(bg,"OnEvent")
    assert(bg.Tabs[2]:IsVisible())
    log("PASS honor, arena, pet: missing and late frame, centered native rank, subtab return, pet dismissal and recall")
end
assert(not bg.portrait:IsShown() and CharacterFramePortrait.alpha==1)
assert(not UIPanelWindows.CharacterFrame.width and bg.x==-32 and bg.y==75)
call(bg.Tabs[1],"OnClick")
assert(visited=="PaperDollFrame" and pane:IsVisible() and bg.Tabs[1]:IsShown())
assert(find(function(w) return w.data and w.data.label=="力量" and w:IsVisible() end))
pet=false
call(bg,"OnEvent")
event=nil
local doll=DFUI:GetInfoOrCons("tex").."character\\doll-"
local function texture(name)
    return find(function(w) return w.texture==doll..name..".tga" end)
end
assert(texture("left").width==49 and texture("right").width==50 and texture("bottom").height==53)
-- The legacy reputation fallback also uses this file on a separate texture.
assert(playerScene.texture==doll.."scene-human.tga" and playerScene:IsVisible())
assert(ReputationDetailFrame.dfScene~=playerScene and not ReputationDetailFrame.dfScene:IsVisible())
for _,part in ipairs({"tl","tr","bl","br"}) do
    local corner=texture("inner-"..part)
    assert(corner.width==7 and corner.height==7)
end
assert(texture("inner-top").height==5 and texture("inner-bottom").height==5)
assert(texture("inner-left").width==5 and texture("inner-right").width==5)
for _,name in ipairs({"modelcontrol","itemlevel","skills-bar","skills-barborder","skills-barborderhighlight","pvp-elements",
    "reputationbar","reputationbar-highlight","reputation-detailbackground",
    "card","hover","selected","back","bottom","down","forward","gear","left","line","quality",
    "right","rotateleft","rotateright","shadow","title","trim","undo","up","zoomin","zoomout","titles",
    "inner-tl","inner-tr","inner-bl","inner-br","inner-left","inner-right","inner-top","inner-bottom",
    "rep-fill","rep-left","rep-right","rep-name","tab","tabactive","tabmask","tabhover","decorleft","decorright",
    "scene-human","scene-dwarf","scene-nightelf","scene-gnome","scene-orc","scene-tauren","scene-troll",
    "scene-scourge","scene-goblin","scene-bloodelf","rep1","rep2","rep3","rep4","rep5","rep6",
    "rep7","rep8","fx","sym","skl1","skl2","skl3","skl4","skl5","skl6",
    "skl7","skl8","skl9","skl10","skl11","skl12"}) do
    local file=assert(io.open("media/tex/character/doll-"..name..".tga","rb"))
    local bytes=file:read("*a")
    file:close()
    local function word(i) return string.byte(bytes,i)+256*string.byte(bytes,i+1) end
    local w,h=word(13),word(15)
    assert(string.byte(bytes,3)==2 and string.byte(bytes,17)==32 and string.len(bytes)==18+w*h*4,name)
    local function pot(n)
        while n>1 do n=n/2 end
        return n==1
    end
    assert(pot(w) and pot(h),name)
    if string.find(name,"^rep%d+$") or string.find(name,"^skl%d+$") or name=="landscapes" then
        assert(w==512 and h==512,name)
        local backup=name=="landscapes" and "orig" or string.sub(name,1,1)..string.sub(name,4)
        local stream=assert(io.open("media/tex/character/doll-"..backup..".blp","rb"))
        local header=stream:read(24)
        stream:close()
        assert(string.sub(header,1,4)=="BLP2" and string.sub(header,9,12)==string.char(2,8,7,1),backup)
        assert(string.sub(header,13,20)==string.char(0,2,0,0,0,2,0,0),backup)
    end
    local visible=false
    for i=22,string.len(bytes),4 do
        if string.byte(bytes,i)>0 then visible=true break end
    end
    assert(visible,name)
end
assert(not button("放大"):IsShown())
overStage=true
call(CharacterModelFrame,"OnEnter")
call(CharacterModelFrame,"OnLeave")
assert(button("复位"):IsShown())
local names={"放大","缩小","向左旋转","向右旋转","复位"}
for i,glyph in ipairs({"zoomin","zoomout","rotateleft","rotateright","undo"}) do
    local b=button(names[i])
    assert(b.x==(i-3)*24 and b.y==-22 and b.width==22 and b.icon.width==14 and b.icon.texture==doll..glyph..".tga")
    assert(b.normal.texture==doll.."up.tga" and b.pushed.texture==doll.."down.tga" and b.normal.width==32)
    assert(b.normal.layer=="BACKGROUND" and b.pushed.layer=="BACKGROUND" and b.icon.layer=="OVERLAY")
    assert(b.highlight.layer=="HIGHLIGHT" and b.icon.alpha==.78)
    for _,reset in ipairs({"OnMouseUp","OnLeave","OnHide"}) do
        call(b,"OnEnter")
        call(b,"OnMouseDown")
        assert(b.icon.x==1 and b.icon.y==-1)
        call(b,reset)
        assert(b.icon.x==0 and b.icon.y==0 and b.icon.alpha==.78)
    end
end
overStage=false
call(button("复位"),"OnLeave")
assert(not button("复位"):IsShown())
log("PASS character: class scrollwork, ammo and cooldown layers, five neutral controls after release, leave and hide")
assert(button("向左旋转"):GetScript("OnClick")==nativeRotate and button("向右旋转"):GetScript("OnClick")==nativeRotate)
assert(button("属性").bg.texture==doll.."tabactive.tga" and button("装备管理器").mask:IsShown())
do
    local tab=button("属性")
    assert(tab.classIcon:IsShown() and tab.classIcon.texture==DFUI:GetInfoOrCons("tex").."ui\\UI-Classes-Circles.tga")
    assert(tab.classIcon.uv[1]==.25 and tab.classIcon.uv[2]==.49609375)
    -- The portrait has no transparent padding below it, unlike the two atlas icons.
    assert(tab.width==33 and tab.height==35 and tab.classIcon.allPoints==tab.icon)
    assert(tab.icon.width==29 and tab.icon.height==31 and tab.icon.x==1 and tab.icon.y==0,
        "player portrait must fit above the sidebar seam")
    assert(tab.icon.anchor=="BOTTOM" and tab.icon.relativeTo==tab and tab.icon.relativePoint=="BOTTOM")
    for _,name in ipairs({"称号","装备管理器"}) do
        local icon=button(name).icon
        assert(icon.width==33 and icon.height==35 and icon.x==1 and icon.y==-2)
    end
    assert(tab.PLAYER_ENTERING_WORLD and tab.UNIT_PORTRAIT_UPDATE)
    event="PLAYER_ENTERING_WORLD"
    call(tab,"OnEvent")
    assert(not tab.icon.texture and tab.classIcon:IsVisible())
    local n=portraitUpdates
    portraitReady=true
    event="UNIT_PORTRAIT_UPDATE"
    call(tab,"OnEvent","target")
    assert(portraitUpdates==n)
    call(tab,"OnEvent","player")
    assert(portraitUpdates==n+1 and tab.icon.texture=="player portrait")
    assert(tab.icon.uv[1]==.109375 and tab.icon.uv[4]==.90625 and not tab.classIcon:IsShown())
    assert(tab.icon.uv[3]==.09375 and tab.icon.uv[2]==.890625)
    tab.icon:SetTexture(nil)
    call(tab,"OnShow")
    assert(tab.icon.texture=="player portrait" and portraitUpdates==n+2)
    portraitReady=false
    call(tab,"OnEvent","player")
    assert(tab.classIcon:IsVisible() and not tab.icon.texture)
    portraitReady=true
    call(tab,"OnEvent","player")
    assert(not tab.classIcon:IsShown() and tab.icon.texture=="player portrait")
    event=nil
    local score=find(function(w) return w.data and w.data.gear and w:IsVisible() end).scoreCell
    call(score,"OnEnter")
    assert(pane.dfComparison.note:IsVisible() and pane.dfComparison.entry==score.metric)
    shiftTooltip(pane.dfComparison,true)
    local description=pane.dfComparison.note.content
    assert(pane.dfComparison:IsVisible() and string.find(description,DFUI.L("每件装备按物品等级、品质和部位加权后合计。武器权重还取决于职业和武器类型。"),1,true) and not string.find(description,"S_ItemTip",1,true))
    shiftTooltip(pane.dfComparison,false)
    call(score,"OnLeave")
    log("PASS character: stats tab fallback, delayed portrait, reopen, player-only updates and score tooltip")
end
assert(button("称号").icon.texture==doll.."titles.tga" and not PaperDollFrameTitlesDropdown:IsVisible())
local group=find(function(w) return w.data and w.data.group=="primary" end)
assert(group.nameText.content=="属性")
assert(group.stripe.texture==doll.."title.tga" and group.height==30 and group.hover.alpha==0)
assert(group.stripe.height==30 and group.stripe.width==group.width)
assert(button("属性").width==33 and button("装备管理器").height==35)
local strength=find(function(w) return w.data and w.data.label=="力量" end)
assert(strength.stripe.texture==doll.."line.tga" and strength.hover.alpha>0 and strength.height==18 and strength.stripe.alpha==0)
local agility=find(function(w) return w.data and w.data.label=="敏捷" end)
assert(agility.stripe.width==157 and agility.stripe.alpha==.3)
assert(strength:IsVisible() and strength.valueText.content~=nil,
    "character opened with a hidden or empty stats list")
call(CharacterModelFrame,"OnShow")
assert(CharacterModelFrame.zoom==.11 and CharacterModelFrame.vertical==-.0175)
call(CharacterModelFrame,"OnMouseWheel",1)
call(CharacterModelFrame,"OnShow")
assert(CharacterModelFrame.zoom==1.5*.22)
call(CharacterModelFrame,"OnMouseWheel",-20)
assert(CharacterModelFrame.zoom==-3*.22)
call(CharacterModelFrame,"OnMouseWheel",20)
assert(CharacterModelFrame.zoom==6*.22)
call(button("复位"),"OnClick")
assert(CharacterModelFrame.zoom==.11)
local list=group.parent
assert(list.topShadow.height==4 and list.bottomShadow.height==4)
do
    local model=CharacterModelFrame
    local rim=find(function(w) return w.parent==model and w.trim end)
    local cursor,x=GetCursorPosition,100
    local native=model:GetScript("OnUpdate")
    function GetCursorPosition() return x,50 end
    model:SetFacing(.4)
    call(model,"OnMouseDown","RightButton")
    assert(not rim:GetScript("OnUpdate"))
    local oldScale=model:GetScale()
    for i,release in ipairs({"OnMouseUp","OnDragStop","OnHide"}) do
        model:SetScale(i*.5)
        x=100
        call(model,"OnMouseDown","LeftButton")
        x=100+model:GetWidth()*model:GetEffectiveScale()/4
        call(model,"OnDragStart","LeftButton")
        call(rim,"OnUpdate",.016)
        assert(math.abs(model:GetFacing()-.4-math.pi/2)<.001)
        call(model,"OnLeave")
        x=100-model:GetWidth()*model:GetEffectiveScale()/4
        call(rim,"OnUpdate",.016)
        assert(math.abs(model:GetFacing()-.4+math.pi/2)<.001)
        call(model,release,"LeftButton")
        assert(not rim:GetScript("OnUpdate") and model:GetScript("OnUpdate")==native)
        model:SetFacing(.4)
    end
    model:SetScale(oldScale)
    call(model,"OnMouseDown","LeftButton")
    call(model,"OnMouseWheel",1)
    assert(model.zoom>0)
    call(button("复位"),"OnClick")
    assert(model:GetFacing()==0 and model.zoom==.11 and not rim:GetScript("OnUpdate"))
    GetCursorPosition=cursor
    log("PASS model: left drag, direction, leave, release, hide, wheel and reset")
end
local function checkSidebarSpacing()
    local bar=find(function(w) return w.relativeTo==list and rawget(w,"UpdateThumb") end)
    assert(bar.relativePoint=="BOTTOMRIGHT" and bar.x-bar.width>=3, "scrollbar overlaps sidebar rows")
    assert(bar.thumb.width==6 and bar.track.width==6)
    assert(bar.thumb.hit[1]==-5 and bar.thumb.hit[2]==-5)
    assert(bar.thumb.width-bar.thumb.hit[1]-bar.thumb.hit[2]==16)
    assert(bar.x-bar.width/2-8>=0 and list.x+list.width+bar.x-bar.width/2+8<=pane.width-4)
    assert(list.x+list.width+bar.x<=pane.width-4-3, "scrollbar touches inset edge")
    local y=0
    for _,w in ipairs(frames) do
        if w.parent==list and w.data and w:IsVisible() then
            assert(w.y==-y and y+w.height<=list.height)
            y=y+w.height
            assert(w.x==0 and w.width==list.width)
            assert(w.stripe.anchor=="CENTER" and w.stripe.x==0 and w.stripe.width<=w.width)
            assert(w.stripe.y==0 and w.stripe.height==w.height, "stripe crosses adjacent rows")
        end
    end
end
checkSidebarSpacing()
do
    local function visible(label)
        for _,w in ipairs(frames) do
            if w.parent==list and w:IsVisible() and w.data and w.data.label==label then return w end
        end
    end
    local heading,level=visible("装等"),visible("平均装等")
    local average,score=level.averageCell,level.scoreCell
    assert(heading.y==0 and level.y==-30 and group.y==-48 and not visible("权重评分"))
    assert(average:IsVisible() and score:IsVisible() and not level.mouse)
    assert(average.width+score.width==level.width and average.anchor=="LEFT" and score.anchor=="RIGHT")
    assert(average.nameText.content==DFUI.L("平均") and score.nameText.content==DFUI.L("评分"))
    assert(average.metric==level.data and score.metric==level.data.score)
    assert(heading.stripe.texture==group.stripe.texture and heading.nameText.fontSize==group.nameText.fontSize)
    call(heading,"OnClick","LeftButton")
    assert(heading.fold.uv[3]==0 and heading.fold:IsShown() and not visible("平均装等"))
    assert(not average:IsVisible() and not score:IsVisible() and not level.divider:IsShown() and level.mouse)
    assert(visible("主属性").y==-30 and visible("力量"))
    call(heading,"OnClick","LeftButton")
    assert(heading.fold.uv[3]==1 and heading.fold:IsShown() and visible("平均装等")==level and score.metric==level.data.score)
    do
        local panel=pane.dfComparison
        local scans=tip.scans
        scrollToGroup("general")
        local health,power=visible("生命值"),visible("怒气")
        assert(health:IsVisible() and tonumber(health.valueText.content)==3456)
        call(health,"OnEnter")
        assert(rawget(panel,"UNIT_HEALTH") and rawget(panel,"UNIT_RAGE"),"visible resource listener")
        assert(panel.title.content=="生命值   2300 / 3456" and panel.lines[1].right.content==1156)
        shiftTooltip(panel,true)
        assert(panel:IsVisible() and panel.lines[1].right.content==2300)
        assert(panel.height==-panel.note.y+13+math.max(16,panel.note:GetHeight()))
        currentHealth=1999
        event="UNIT_HEALTH"
        call(panel,"OnEvent","target")
        assert(panel.lines[1].right.content==2300)
        call(panel,"OnEvent","player")
        assert(panel.lines[1].right.content==1999)
        assert(panel.lines[2].right.content==1457 and panel.lines[3].right.content=="57.84%")
        shiftTooltip(panel,false)
        assert(panel.tag.content=="57.84%" and panel.lines[1].right.content==1457)
        currentHealth=3456
        call(panel,"OnEvent","player")
        assert(panel.title.content=="生命值   3456" and panel.tag.content=="满血")
        assert(panel.lines[1].left.content=="满血物理有效生命" and not panel.lines[2].left:IsShown())
        currentHealth=1999
        call(panel,"OnEvent","player")
        assert(panel.title.content=="生命值   1999 / 3456" and panel.tag.content=="57.84%")
        call(health,"OnLeave")
        assert(not rawget(panel,"UNIT_HEALTH") and not rawget(panel,"UNIT_RAGE"),"hidden tooltip listener")
        call(power,"OnEnter")
        assert(rawget(panel,"UNIT_RAGE"),"listener after tooltip reopened")
        currentPower=0
        event="UNIT_RAGE"
        call(panel,"OnEvent","player")
        assert(panel.hover=="怒气" and panel.lines[1].right.content==100 and not panel.tag:IsShown())
        shiftTooltip(panel,true)
        assert(panel.lines[1].right.content==0 and panel.lines[3].right.content=="0.00%")
        shiftTooltip(panel,false)
        assert(tip.scans==scans)
        call(power,"OnLeave")
        assert(not panel:IsVisible())
        event=nil
        scrollToEquipment()
        local listFn,listed=DFUI.ItemInfo.List
        local set,owned,owner=GameTooltip.SetOwner,GameTooltip.IsOwned
        function GameTooltip:SetOwner(frame) owner=frame end
        function GameTooltip:IsOwned(frame) return frame==owner and self:IsShown() end
        function DFUI.ItemInfo:List(gear) listed=gear GameTooltip:Show() end
        call(average,"OnEnter")
        assert(panel:IsVisible() and listed==level.data.gear and GameTooltip:IsOwned(level))
        assert(panel.note:IsShown() and panel.note.content==DFUI.L("取已穿戴装备的物品等级平均值。仅计算已识别等级的装备，不计衬衫、战袍和弹药。"))
        assert(not rawget(panel,"UNIT_HEALTH"),"static comparison was listening to raid health")
        call(average,"OnLeave")
        assert(not panel:IsVisible() and not GameTooltip:IsShown())
        listed=nil
        call(score,"OnEnter")
        assert(panel.entry==score.metric and panel.note:IsVisible() and not listed and not GameTooltip:IsShown())
        assert(panel.title.content==DFUI.L("装备评分").."   "..score.metric.value)
        call(score,"OnLeave")
        assert(not panel:IsVisible())
        DFUI.ItemInfo.List=listFn
        GameTooltip.SetOwner,GameTooltip.IsOwned=set,owned
        log("PASS stats: live resources, zero rage, unit filter, hover transfer, gear list and no extra gear scans")
    end
    checkCharacterFont(group.nameText,"groupTitle")
    checkCharacterFont(strength.nameText,"note")
    checkCharacterFont(strength.valueText,"value")
    assert(level.stripe.texture==doll.."itemlevel.tga" and level.stripe.alpha==.4 and strength.stripe.alpha==0)
    assert(level.height==strength.height and level.divider:IsShown() and not visible("装备评分"))
    local function checkCells()
        for _,cell in ipairs({average,score}) do
            assert(cell.height==level.height and cell.valueText.x==-8)
            assert(cell.nameText.green==strength.nameText.green and cell.valueText.fontFlags==strength.valueText.fontFlags)
            if DFUICharacterQA then
                local label,value=cell.nameText,cell.valueText
                assert(label.x+label:GetStringWidth()+3<=cell.width+value.x-value:GetStringWidth(),label.content)
            end
        end
    end
    if DFUICharacterQA then
        for _,cell in ipairs({average,score}) do
            cell.nameText.GetStringWidth=DFUICharacterQA.measure
            cell.valueText.GetStringWidth=DFUICharacterQA.measure
        end
    end
    local player=DFUI.ItemInfo.player
    DFUI.ItemInfo.player={count=16,total=16,average="36.7",score="21.8"}
    call(pane,"OnShow")
    assert(average.valueText.content=="36.7" and score.valueText.content=="21.8")
    assert(average.valueText.green==DFUI.Typography.style.value.color[2] and score.valueText.green==1)
    checkCells()
    local mouse=MouseIsOver
    MouseIsOver=function(frame) return frame==score end
    call(score,"OnEnter")
    DFUI.ItemInfo.player={count=15,total=16,average="64.1"}
    call(pane,"OnShow")
    assert(average.valueText.content=="64.1*" and score.valueText.content=="—")
    assert(average.valueText.green==DFUI.Typography.style.value.color[2] and score.valueText.red==DFUI.Typography.style.value.disabled[1])
    assert(string.find(DFUI.ItemInfo:LevelText(level.data.gear,true),"已识别 15/16"))
    assert(string.find(DFUI.ItemInfo:LevelText({count=1,total=1,average="65.0"},true),"评分|r —",1,true))
    assert(pane.dfComparison.entry==score.metric and string.find(pane.dfComparison.note.content,DFUI.L("部分装备信息尚未获取，暂时无法计算评分。"),1,true))
    assert(pane.dfComparison.lines[2].right.content=="15 / 16")
    checkCells()
    call(score,"OnLeave")
    MouseIsOver=mouse
    DFUI.ItemInfo.player={count=15,total=16,average="100.0"}
    call(pane,"OnShow")
    assert(average.valueText.content=="100.0*")
    checkCells()
    DFUI.ItemInfo.player={count=0,total=16}
    call(pane,"OnShow")
    assert(average.valueText.content=="—" and score.valueText.content=="—")
    checkCells()
    DFUI.ItemInfo.player={count=0,total=0}
    call(pane,"OnShow")
    assert(not visible("装等") and not visible("平均装等") and not visible("权重评分") and visible("主属性").y==0)
    checkSidebarSpacing()
    DFUI.ItemInfo.player=player
    E.onLevels()
    call(pane,"OnUpdate",.2)
    assert(visible("装等").y==0 and visible("主属性").y==-48)
    assert(score:IsVisible() and score.valueText.content==(player.score or "—"))
    checkSidebarSpacing()
    log("PASS stats: cold layout, delayed item levels, stripe bounds and scrollbar clearance")
    call(score,"OnEnter")
    call(list,"OnMouseWheel",-1)
    assert(not visible("装等") and not visible("平均装等") and visible("主属性").y==0)
    assert(not average:IsVisible() and not score:IsVisible() and not pane.dfComparison:IsShown())
    scrollToEquipment()
    call(group,"OnClick","LeftButton")
    assert(E.db.statGroups.primary and not visible("力量") and score:IsVisible() and visible("平均装等"))
    call(pane,"OnShow")
    assert(not visible("力量") and group.fold.uv[3]==0)
    call(group,"OnClick","LeftButton")
    assert(visible("力量") and not E.db.statGroups.primary)
    tip.pending=true
    event="UNIT_INVENTORY_CHANGED"
    call(pane,"OnEvent","player")
    call(pane,"OnUpdate",.2)
    assert(E.bonuses.pending)
    local scans=tip.scans
    call(pane,"OnUpdate",.1)
    assert(tip.scans==scans)
    for _,d in ipairs(E:Stats()) do if d.label=="近战命中" then assert(d.value=="—") end end
    tip.pending=false
    call(pane,"OnUpdate",.4)
    assert(not E.bonuses.pending and E.bonuses.hit==2 and not E.bonuses.spellHit)
    assert(tip.scans>scans)
    tip.pending=true
    call(pane,"OnEvent","player")
    call(pane,"OnUpdate",.2)
    for j=1,4 do call(pane,"OnUpdate",3) end
    scans=tip.scans
    call(pane,"OnUpdate",10)
    assert(E.bonuses.pending and tip.scans==scans)
    tip.pending=false
    call(pane,"OnShow")
    assert(not E.bonuses.pending)
    event=nil
    log("PASS stats: single equipment row, separate level and score hovers, persistent group toggle, missing tooltip, recovery and retry bound")
end
do
    local oldWorn,oldScan,oldStat=worn,tip.SetInventoryItem,UnitStat
    local oldBuff,oldTabs,oldTalents,oldTalentInfo=GetPlayerBuff,GetNumTalentTabs,GetNumTalents,GetTalentInfo
    local gear={
        [1]={"头盔","装备： 提高所有法术和魔法效果所造成的伤害和治疗效果，最多33点。",
            "法术治疗和伤害 +18/法术命中 +1%","套装甲（2/5）","套装：提高自然法术和效果所造成的伤害，最多8点。",
            "(4) 套装：提高所有法术和魔法效果所造成的伤害和治疗效果，最多100点。"},
        [3]={"肩甲","装备： 使暗影法术所造成的伤害提高最多22点。","套装甲（2/5）",
            "套装：提高自然法术和效果所造成的伤害，最多8点。"},
        [5]={"Chest","Equip: Increases damage done by Holy spells and effects by up to 10.",
            "Cloth (2/4)","Set: Improves your chance to hit by 1%.","(3) Set: Improves your chance to hit by 9%."},
        [10]={"手套","|cff00ff00火焰伤害 +20|r","装备： 使你的物理攻击和法术击中敌人的几率提高1%。"},
        [11]={"Ring","+11 Arcane Spell Damage","Equip: Increases damage done by Frost spells and effects by up to 9."},
        [12]={"戒指","装备： 提高火焰法术和效果所造成的伤害，最多20点。","使用：法术伤害提高100点。"},
        [16]={"Staff","Spell Damage +30","Brilliant Wizard Oil (12 min)","Equip: Improves your chance to hit with spells by 1%."}
    }
    worn={[1]="item:1:2588:0:0",[3]=key(3),[5]=key(5),[10]="item:10:2616:0:0",[11]=key(11),
        [12]=key(12),[16]="item:16:2504:0:0"}
    function tip:SetInventoryItem(_,id) self.scans=self.scans+1 self.lines=gear[id] end
    local buffs,talents={},{}
    function GetPlayerBuff(slot,filter)
        assert(filter=="HELPFUL")
        if buffs[slot+1] then return slot+5 end
        return -1
    end
    function tip:SetPlayerBuff(index) self.lines=assert(buffs[index-4]) end
    function GetNumTalentTabs() return 1 end
    function GetNumTalents() return table.getn(talents) end
    function GetTalentInfo(tab,i) return talents[i][1],nil,nil,nil,talents[i][2] end
    local function update(ev)
        event=ev
        call(pane,"OnEvent","player")
        call(pane,"OnUpdate",.2)
        event=nil
        local values,details={},{}
        for _,d in ipairs(E:Stats()) do values[d.label],details[d.label]=d.value,d.detail end
        return values,details
    end
    call(pane,"OnShow")
    assert(rawget(pane,"UNIT_AURA"))
    call(pane,"OnHide")
    assert(not rawget(pane,"UNIT_AURA"))
    call(pane,"OnShow")
    assert(rawget(pane,"UNIT_AURA"))
    local v=update("UNIT_INVENTORY_CHANGED")
    assert(v["通用法伤"]==117 and v["治疗加成"]==117 and v["法术命中"]=="3%" and v["近战命中"]=="2%")
    assert(v["法术暴击加成"]=="1%" and not v["每5秒回蓝"])
    local function casterStat(label)
        for _,d in ipairs(E:Stats()) do if d.label==label then return d end end
        error("missing caster stat "..label)
    end
    local spellPower=casterStat("火焰法伤")
    assert(spellPower.summary[1].value==117 and spellPower.summary[2].value=="+40")
    assert(table.getn(casterStat("治疗加成").summary)<=2 and casterStat("法术暴击加成").summary.tag=="仅计加成")
    for _,d in ipairs(E:Stats()) do
        if d.label=="火焰法伤" then
            assert(d.analysis[1].value==117 and d.analysis[2].value==40 and d.analysis[3].divider)
        elseif d.label=="治疗加成" then
            assert(d.analysis[1] and string.find(d.analysis.note,"治疗"))
        end
    end
    assert(v["火焰法伤"]==157 and v["暗影法伤"]==139 and v["神圣法伤"]==127)
    assert(v["自然法伤"]==125 and v["奥术法伤"]==128 and v["冰霜法伤"]==126)
    checkSidebarSpacing()
    local scans=tip.scans
    buffs={{"至高能量","法术伤害提高最多150点。"},{"强效火力","火焰法术所造成的伤害提高最多40点。"},
        {"暗影强化","法术所造成的暗影伤害提高最多40点。"},{"强效自然力量药剂","法术和技能造成的自然伤害最多增加55。"},
        {"Frost Power","Frost damage dealt by spells and abilities is increased by up to 15."},
        {"梦境精华药剂","法术伤害增加15点，治疗效果增加15点，使用法术造成致命一击的几率增加1%。"},
        {"秘法分离","法术命中几率提高3%。"},{"乘数","法术伤害提高10%。","受到火焰伤害提高75点。"}}
    local detail
    v,detail=update("PLAYER_AURAS_CHANGED")
    assert(tip.scans==scans and v["通用法伤"]==282 and v["治疗加成"]==132 and v["法术命中"]=="6%")
    assert(v["火焰法伤"]==362 and v["暗影法伤"]==344 and v["自然法伤"]==345 and v["冰霜法伤"]==306)
    assert(string.find(detail["通用法伤"],"增益效果 +165",1,true) and string.find(detail["火焰法伤"],"火焰专属 80"))
    buffs={{"Greater Arcane Elixir","Magical damage dealt by spells and abilities is increased by up to 35."},
        {"Power","Spell damage increased by up to 100.\nHealing increased by up to 190."}}
    v=update("PLAYER_DAMAGE_DONE_MODS")
    assert(v["通用法伤"]==252 and v["治疗加成"]==307 and v["火焰法伤"]==292)
    buffs={}
    v=update("PLAYER_AURAS_CHANGED")
    assert(v["通用法伤"]==117 and v["治疗加成"]==117 and v["法术命中"]=="3%" and tip.scans==scans)
    talents={{"元素精准",3},{"Arcane Focus",2}}
    v,detail=update("CHARACTER_POINTS_CHANGED")
    assert(v["法术命中"]=="3%" and string.find(detail["法术命中"],"火焰额外命中 +6%",1,true))
    assert(string.find(detail["法术命中"],"团本首领还差 7.00%",1,true))
    local brief=casterStat("法术命中").summary
    assert(brief[1].value=="差 13%" and brief[2].value=="已达标")
    assert(brief[3].label=="火焰、冰霜对首领" and brief[3].value=="差 7%")
    assert(brief[4].label=="奥术对首领" and brief[4].value=="差 9%" and not brief[5])
    talents={{"Suppression",5}}
    update("CHARACTER_POINTS_CHANGED")
    brief=casterStat("法术命中").summary
    assert(brief[3].label=="痛苦法术对首领" and brief[3].value=="差 3%")
    buffs={{"法术专注","法术命中几率提高3%。"}}
    update("PLAYER_AURAS_CHANGED")
    brief=casterStat("法术命中").summary
    assert(brief[1].value=="差 10%" and brief[3].value=="已达标" and brief[3].tone=="up")
    buffs={}
    update("PLAYER_AURAS_CHANGED")
    talents={{"精神指引",5}}
    v=update("SPELLS_CHANGED")
    assert(v["通用法伤"]==123 and v["治疗加成"]==123)
    function UnitStat(_,id) return 20,80,60,0 end
    v=update("UNIT_STATS")
    assert(v["通用法伤"]==137 and v["治疗加成"]==137 and tip.scans==scans)
    assert(casterStat("精神").summary[2].value=="法伤和治疗 +20")
    talents={}
    update("CHARACTER_POINTS_CHANGED")
    gear[16]={"法杖","卓越巫师之油（10分钟）","Equip: Increases the damage you do with Frost spells and attacks by 4."}
    v=update("UNIT_INVENTORY_CHANGED")
    assert(v["通用法伤"]==117 and v["治疗加成"]==117 and v["冰霜法伤"]==130)
    gear[16]={"Staff","Brilliant Mana Oil (12 min)","装备： 每5秒恢复4点法力值。",
        "Equip: Improves your chance to get a critical strike with spells by 2%.",
        "法术暴击 +1%","Equip: Chance on hit: Restores 100 mana every 5 sec.",
        "Set (2/4)","Set: Restores 3 mana per 5 sec.","(4) Set: Restores 30 mana per 5 sec."}
    v=update("UNIT_INVENTORY_CHANGED")
    assert(v["每5秒回蓝"]==19 and v["法术暴击加成"]=="3%" and v["治疗加成"]==106)
    local mana=casterStat("每5秒回蓝")
    assert(mana.summary[1].value=="+12" and mana.summary[2].value=="+7" and table.getn(mana.analysis)==3)
    local function checkCasterHover()
        local seen={}
        local panel=pane.dfComparison
        local scans=tip.scans
        for step=0,10 do
            drag(step/10)
            for _,w in ipairs(frames) do
                local d=w.data
                if w.parent==list and w:IsVisible() and d and d.summary and not d.gear and not seen[d.label] then
                    call(w,"OnEnter")
                    assert(panel:IsVisible() and panel.height<=150 and not panel.note:IsShown(),d.label)
                    shiftTooltip(panel,true)
                    assert(panel.note:IsShown() and panel.note.content==d.analysis.note)
                    shiftTooltip(panel,false)
                    assert(panel.lines[1].right.content==d.summary[1].value,d.label)
                    call(w,"OnLeave")
                    seen[d.label]=true
                end
            end
        end
        assert(tip.scans==scans)
        for _,name in ipairs({"每5秒回蓝","法术暴击加成","通用法伤","治疗加成","法术命中","火焰法伤","暗影法伤",
            "神圣法伤","自然法伤","奥术法伤","冰霜法伤"}) do assert(seen[name],name) end
        scrollToEquipment()
    end
    checkCasterHover()
    buffs={{"法术增效","使用法术造成致命一击的几率增加1%。"}}
    v=update("PLAYER_AURAS_CHANGED")
    local crit=casterStat("法术暴击加成").summary
    assert(v["法术暴击加成"]=="4%" and crit[1].value=="+2%" and crit[2].value=="+2%")
    local savedClass,savedType=UnitClass,UnitPowerType
    function UnitPowerType() return 0 end
    for _,case in ipairs({{"MAGE","+1.49%"},{"PRIEST","+1.35%"},{"WARLOCK","+1.32%"},
        {"SHAMAN","+1.34%"},{"DRUID","+1.34%"},{"PALADIN","+1.49%"}}) do
        function UnitClass() return case[1],case[1] end
        local intel=casterStat("智力")
        assert(field(intel,"智力提供法暴约")==case[2] and intel.summary[2].value=="+15 法力" and not intel.summary[3],case[1])
        assert(casterStat("法力值").summary.value==currentPower.." / 100")
    end
    function UnitClass() return "战士","WARRIOR" end
    v=update("SPELLS_CHANGED")
    assert(not v["法术暴击加成"] and not v["每5秒回蓝"])
    UnitClass,UnitPowerType=savedClass,savedType
    buffs={}
    update("PLAYER_AURAS_CHANGED")
    worn[16]=nil
    v=update("UNIT_INVENTORY_CHANGED")
    assert(v["通用法伤"]==51 and v["治疗加成"]==51)
    assert(not v["法术暴击加成"] and not v["每5秒回蓝"])
    do
        local oldCreature,oldAttack,oldPlayer,oldEnchant=UnitCreatureType,UnitCanAttack,UnitIsPlayer,GetWeaponEnchantInfo
        local creature,player,timer="野兽",false,30000
        function UnitCreatureType() return creature end
        function UnitCanAttack() return true end
        function UnitIsPlayer() return player end
        function GetWeaponEnchantInfo() return timer>0,timer,0,nil,nil,nil end
        worn={[1]="item:1:2715:0:0",[3]="item:3:2721:0:0",[16]="item:16:2504:0:0",[10]="item:10:2685:0:0"}
        gear[1]={"复合治疗附魔","治疗+31点，每5秒回复5点法力值"}
        gear[3]={"复合法伤附魔","法术伤害+15点，法术致命一击率+1%"}
        gear[10]={"条件附魔","+60 法术伤害vs亡灵","装备： 使你的火焰法术命中几率提高2%。",
            "Equip: Increases Frost spell damage against Undead and Demons by 10."}
        gear[16]={"Weapon","Spell Damage +30","Brilliant Wizard Oil (30 min)","Equip: Increases spell damage by 70 for 10 sec.",
            "Equip: Increases attack power against Undead by 100."}
        buffs={{"至高能量","法术伤害提高最多150点。"},{"烈焰强化","火焰法术伤害提高40点。火焰法术暴击几率提高2%。"},
            {"急速爆发","Spell damage increased by 25 for 10 sec."},{"元素之力","火焰伤害提高10%。"},
            {"无关","受到的伤害提高100点。"}}
        update("UNIT_INVENTORY_CHANGED")
        v,detail=update("UNIT_AURA")
        assert(v["通用法伤"]==256 and v["火焰法伤"]==296 and v["治疗加成"]==112)
        assert(v["每5秒回蓝"]==5 and v["法术暴击加成"]=="2%" and v["火焰法暴加成"]=="4%")
        assert(v["法术命中"]=="0%" and casterStat("法术命中").summary[3].value=="差 14%")
        assert(string.find(detail["通用法伤"],"至高能量 +150",1,true) and string.find(detail["火焰法伤"],"另有增伤效果 +10%",1,true))
        assert(string.find(detail["通用法伤"],"仅对亡灵 +60",1,true))
        local prev=tip.scans
        creature="Demon"
        v,detail=update("PLAYER_TARGET_CHANGED")
        assert(string.find(detail["冰霜法伤"],"对当前恶魔目标 266 (+10)",1,true))
        assert(not string.find(detail["通用法伤"],"对当前",1,true))
        creature="Undead"
        v,detail=update("PLAYER_TARGET_CHANGED")
        assert(v["通用法伤"]==256 and string.find(detail["通用法伤"],"对当前亡灵目标 316 (+60)",1,true))
        assert(v["火焰法伤"]==296 and string.find(detail["火焰法伤"],"对当前亡灵目标 356 (+60)",1,true))
        assert(v["冰霜法伤"]==256 and string.find(detail["冰霜法伤"],"对当前亡灵目标 326 (+70)",1,true))
        assert(v["攻击强度"]==270 and string.find(detail["攻击强度"],"对当前亡灵目标 370 (+100)",1,true))
        player=true
        v,detail=update("PLAYER_TARGET_CHANGED")
        assert(not string.find(detail["通用法伤"],"对当前亡灵目标",1,true))
        timer=29000
        call(pane,"OnUpdate",.6)
        assert(tip.scans==prev)
        timer=0
        gear[16][3]=""
        call(pane,"OnUpdate",.6)
        assert(tip.scans>prev and casterStat("通用法伤").value==220)
        buffs={}
        v=update("PLAYER_AURAS_CHANGED")
        assert(v["通用法伤"]==45 and not v["火焰法伤"] and not v["火焰法暴加成"])
        assert(v["法术暴击加成"]=="1%" and v["治疗加成"]==76)
        UnitCreatureType,UnitCanAttack,UnitIsPlayer,GetWeaponEnchantInfo=oldCreature,oldAttack,oldPlayer,oldEnchant
        log("PASS current state: elixirs, active procs, composite enchants, school effects, target types and weapon oil expiry")
    end
    do
        local oldSpeed=UnitAttackSpeed
        local dual,resource=false,0
        function UnitAttackSpeed() if dual then return 2,1 end return 2 end
        function UnitPowerType() return resource end
        worn={}
        update("UNIT_INVENTORY_CHANGED")
        -- Class, talent, rank, melee/spell hit, AP per ten strength, spirit tick at 80.
        for _,c in ipairs({
            {"HUNTER","稳固",3,"3%","0%",10,"31.0"},
            {"ROGUE","Precision",5,"5%","0%",10},
            {"PALADIN","精确",3,"3%","3%",20,"31.0"},
            {"SHAMAN","Elemental Devastation",3,"3%","3%",20,"33.0"},
            {"DRUID","武器平衡",3,"3%","3%",20,"31.0"},
            {"MAGE","元素精准",3,"0%","0%",10,"32.5","冰霜额外命中 +6%"},
            {"WARLOCK","镇压",5,"0%","0%",10,"31.0","痛苦法术额外命中 +10%"},
            {"PRIEST","Shadow Focus",5,"0%","0%",10,"32.5","暗影额外命中 +10%"},
            {"WARRIOR","双武器专精",5,"0%","0%",20}
        }) do
            function UnitClass() return c[1],c[1] end
            talents={{c[2],c[3]}}
            v,detail=update("CHARACTER_POINTS_CHANGED")
            assert(v["近战命中"]==c[4] and v["法术命中"]==c[5],c[1])
            assert(casterStat("力量").summary[1].value=="+"..c[6].." 近战强度",c[1])
            assert(casterStat("敏捷").summary[1].value=="+160" and casterStat("耐力").summary[1].value=="+620")
            assert(not casterStat("敏捷").summary[2])
            if c[7] then
                assert(casterStat("智力").summary[1].value=="+920" and field(casterStat("精神"),"每 2 秒约")==c[7],c[1])
            else assert(casterStat("智力").summary[1].value=="职业不使用法力") end
            if c[8] then assert(string.find(detail["法术命中"],c[8],1,true),c[1]) end
            if c[1]=="HUNTER" then
                dual=true
                assert(update("UNIT_INVENTORY_CHANGED")["近战命中"]=="6%","hunter dual wield")
                dual=false
                assert(update("UNIT_INVENTORY_CHANGED")["近战命中"]=="3%")
                talents={{"闪电反射",5}}
                update("CHARACTER_POINTS_CHANGED")
                assert(field(casterStat("敏捷"),"每 10 点敏捷")=="+20 近战强度")
                assert(casterStat("攻击强度").value==270)
            elseif c[1]=="MAGE" then
                talents={{"火焰重击",3},{"Arcane Impact",1}}
                v=update("CHARACTER_POINTS_CHANGED")
                assert(v["火焰法暴加成"]=="6%" and v["奥术法暴加成"]=="2%" and not v["法术暴击加成"])
            elseif c[1]=="PRIEST" then
                talents={{"神圣专精",5}}
                v=update("CHARACTER_POINTS_CHANGED")
                assert(v["神圣法暴加成"]=="5%" and not v["法术暴击加成"])
            elseif c[1]=="DRUID" then
                resource=3
                update("UNIT_DISPLAYPOWER")
                assert(field(casterStat("敏捷"),"每 10 点敏捷")=="+10 近战强度")
                resource=0
                update("UNIT_DISPLAYPOWER")
                assert(not casterStat("敏捷").summary[2])
            elseif c[1]=="WARRIOR" or c[1]=="ROGUE" then
                assert(string.find(detail["敏捷"],"+10 远程强度",1,true))
            elseif c[1]=="SHAMAN" then
                buffs={{"Elemental Devastation","Chance to hit with spells increased by an additional 9%."}}
                assert(update("UNIT_AURA")["法术命中"]=="12%")
                buffs={}
                assert(update("UNIT_AURA")["法术命中"]=="3%")
            end
        end
        UnitClass,UnitPowerType,UnitAttackSpeed=savedClass,savedType,oldSpeed
        talents={}
        update("SPELLS_CHANGED")
        log("PASS nine classes: melee and spell hit, form, dual wield, primary stats and proc expiry")
    end
    do
        worn={[16]="item:16:2721:0:0"}
        gear[16]={"Weapon","Brilliant Wizard Oil (10 min)","+18 Spell Damage / +1% Spell Hit"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["法术暴击加成"]=="2%" and v["法术命中"]=="1%" and v["通用法伤"]==69,"oil and permanent enchant")
        buffs={{"卓越巫师之油","法术伤害提高36点。法术暴击几率提高1%。"},{"独立药剂","法术伤害提高36点。"}}
        v=update("UNIT_AURA")
        assert(v["通用法伤"]==105 and v["法术暴击加成"]=="2%","oil duplicate")
        buffs={}
        update("UNIT_AURA")
        worn={[16]="item:16:2628:0:0"}
        gear[16]={"Weapon","Brilliant Wizard Oil (10 min)"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["通用法伤"]==36 and v["法术暴击加成"]=="1%")
        worn={}
        update("UNIT_INVENTORY_CHANGED")
        buffs={{"Schools","Fire spell damage increased by 40. Frost spell damage increased by 25.",
            "Improves your chance to hit with Fire spells by 2%.","Improves your chance to get a critical strike with Frost spells by 3%."},
            {"法力","法术伤害提高10点，受到的伤害提高50点。"},{"火焰药剂","火焰伤害提高10%。"}}
        v,detail=update("PLAYER_AURAS_CHANGED")
        assert(v["通用法伤"]==10 and v["火焰法伤"]==50 and v["冰霜法伤"]==35,"independent clauses")
        assert(v["法术命中"]=="0%" and string.find(detail["法术命中"],"火焰额外命中 +2%",1,true))
        assert(not v["法术暴击加成"] and v["冰霜法暴加成"]=="3%")
        buffs={{"复合增益","提高所有法术和魔法效果所造成的伤害和治疗效果，最多33点。",
            "法术所造成的暗影伤害提高最多20点，火焰法术伤害提高25点。"},
            {"多系命中","冰霜法术命中几率提高3%。火焰法术命中几率提高2%。暗影法术命中几率提高1%。"}}
        v,detail=update("UNIT_AURA")
        assert(v["通用法伤"]==33 and v["治疗加成"]==33 and v["暗影法伤"]==53 and v["火焰法伤"]==58)
        assert(table.getn(casterStat("法术命中").summary)==4 and string.find(detail["法术命中"],"暗影额外命中 +1%",1,true))
        buffs={{"火焰药剂","火焰伤害提高10%。"}}
        v=update("UNIT_AURA")
        assert(v["火焰法伤"]==0 and not v["冰霜法伤"] and casterStat("火焰法伤").summary[2].value=="+10%")
        worn={[16]=key(16)}
        gear[16]={"Weapon","Durability 40 / 40"}
        update("UNIT_INVENTORY_CHANGED")
        local before=tip.scans
        buffs={{"后到的药剂"}}
        update("UNIT_AURA")
        buffs[1]={"后到的药剂","法术伤害提高35点。"}
        call(pane,"OnUpdate",.5)
        assert(casterStat("通用法伤").value==35 and tip.scans==before)
        buffs={}
        assert(update("UNIT_AURA")["通用法伤"]==0)
        local relic,ranged,damage,rap=UnitHasRelicSlot,UnitRangedAttack,UnitRangedDamage,UnitRangedAttackPower
        function UnitHasRelicSlot() return false end
        function UnitRangedAttack() return 300,0 end
        function UnitRangedDamage() return 2.5,100,150 end
        function UnitRangedAttackPower() return 300,0,0 end
        worn={[16]="item:16:2286:0:0",[18]="item:18:2523:0:0"}
        local itemInfo=GetItemInfo
        function GetItemInfo(item)
            if item==worn[18] then return "Bow",item,3,55,"Weapon","弓",1,"INVTYPE_RANGED" end
            return itemInfo(item)
        end
        gear[18]={"Bow","瞄准镜 （+3% 命中）"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["自然法伤"]==26 and v["通用法伤"]==0 and v["治疗加成"]==0)
        assert(v["近战命中"]=="0%" and E.bonuses.extra.rangedHit==3)
        gear[16]={"Weapon","+26 Nature Spell Damage"}
        gear[18]={"Bow","Scope (+3% Ranged Hit)"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["自然法伤"]==26 and v["近战命中"]=="0%" and E.bonuses.extra.rangedHit==3)
        assert(field(casterStat("远程技能"),"瞄准镜远程命中")=="+3%")
        assert(casterStat("远程技能").summary.tag=="弓")
        GetItemInfo=itemInfo
        UnitHasRelicSlot,UnitRangedAttack,UnitRangedDamage,UnitRangedAttackPower=relic,ranged,damage,rap
        worn={[16]="item:16:2080:0:0"}
        gear[16]={"Weapon","+3 Arcane Spell Damage","+8 Mana every 5 sec."}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["奥术法伤"]==3 and v["每5秒回蓝"]==8,"English enchant must not stack with localized fallback")
        gear[16]={"Weapon","+2 奥术法术伤害"}
        assert(update("UNIT_INVENTORY_CHANGED")["奥术法伤"]==3)
        gear[16]={"Weapon","+2 奥术法术伤害","+7 奥术法术伤害"}
        assert(update("UNIT_INVENTORY_CHANGED")["奥术法伤"]==10)
        -- An item link has separate enchant and random property fields.
        worn={[16]="item:16:2544:1815:77",[11]="item:11:440:1997:0"}
        gear[16]={"Head","治疗和法术伤害 +12","+24 奥术法术伤害"}
        gear[11]={"Ring","Healing +12","+13 Nature Spell Damage"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["通用法伤"]==12 and v["治疗加成"]==31 and v["奥术法伤"]==29 and v["自然法伤"]==21,"mixed enchant and suffix")
        gear[16]={"Head","Durability"}
        gear[11]={"Ring","Durability"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["通用法伤"]==12 and v["治疗加成"]==31 and v["奥术法伤"]==29 and v["自然法伤"]==21)
        worn={[16]="item:16:0:2138:0"}
        gear[16]={"Vitality","每5秒恢复9点生命值"}
        v=update("UNIT_INVENTORY_CHANGED")
        assert(v["治疗加成"]==0 and not v["每5秒回蓝"] and not v["奥术法伤"] and not v["自然法伤"])
        worn={[16]=key(16)}
        gear[16]={"Weapon","Equip: Increases healing done by spells and effects by up to 19."}
        update("UNIT_INVENTORY_CHANGED")
        local healing=casterStat("治疗加成")
        assert(healing.summary[1].label=="主要来源" and healing.summary[1].value=="装备")
        assert(healing.value==19 and field(healing,"装备加成")=="+19")
        worn={}
        update("UNIT_INVENTORY_CHANGED")
        assert(casterStat("治疗加成").value==0)
        log("PASS Octo enchants: spell masks, permanent and suffix contributions, linked fallback and unequip")
        worn={}
        update("UNIT_INVENTORY_CHANGED")
        buffs={{"Power Infusion","Spell damage and healing done increased by 20%."}}
        v,detail=update("UNIT_AURA")
        assert(v["通用法伤"]==0 and v["治疗加成"]==0 and string.find(detail["通用法伤"],"另有增伤效果 +20%",1,true))
        assert(string.find(detail["治疗加成"],"另有治疗增幅 +20%",1,true))
        buffs={}
        update("UNIT_AURA")
        log("PASS effect isolation: equal bonuses, oil sources, school hit and crit, mixed clauses and delayed tooltip")
    end
    log("PASS caster summaries: class intellect, mana, school hit caps, all six schools, healing, oils, MP5 and spell crit sources")
    worn,tip.SetInventoryItem,UnitStat=oldWorn,oldScan,oldStat
    GetPlayerBuff,GetNumTalentTabs,GetNumTalents,GetTalentInfo=oldBuff,oldTabs,oldTalents,oldTalentInfo
    tip.SetPlayerBuff=nil
    call(pane,"OnShow")
    log("PASS stats: six schools, active sets, enchants, oil, aura gain/loss, talents and live spirit")
end
drag(0)
assert(string.find(list.parent.bg.texture,"classbg-mage.tga",1,true) and not list.topShadow:IsShown() and list.bottomShadow:IsShown())
drag(.5)
assert(list.topShadow:IsShown() and list.bottomShadow:IsShown())
local seen={}
for step=0,100 do
    drag(step/100)
    checkSidebarSpacing()
    for _,w in ipairs(frames) do
        if w.parent==list and w.data and w:IsVisible() then
            if w.data.gear and not seen[w.data.label] then
                local panel=pane.dfComparison
                for _,cell in ipairs({w.averageCell,w.scoreCell}) do
                    call(cell,"OnEnter")
                    assert(panel:IsVisible() and panel.entry==cell.metric and panel.note:IsShown())
                    shiftTooltip(panel,true)
                    shiftTooltip(panel,false)
                    assert(panel.note:IsShown() and panel.note.content==cell.metric.analysis.note)
                    call(cell,"OnLeave")
                    assert(not panel:IsVisible())
                end
            elseif w.data.value and not seen[w.data.label] then
                local panel=pane.dfComparison
                call(w,"OnEnter")
                assert(panel:IsVisible() and not panel.note:IsShown() and panel.height<=150,w.data.label)
                assert(w.data.summary and w.data.summary[1],w.data.label)
                shiftTooltip(panel,true)
                assert(panel:IsVisible() and panel.note.content==w.data.analysis.note,w.data.label)
                shiftTooltip(panel,false)
                assert(not panel.note:IsShown() and panel.lines[1].left.content==w.data.summary[1].label,w.data.label)
                call(w,"OnClick","LeftButton")
                call(w,"OnLeave")
                assert(not panel:IsVisible() and not w.selection:IsShown(),w.data.label)
            end
            seen[w.data.label]=true
        end
    end
end
for _,d in ipairs(E:Stats()) do assert(seen[d.label],d.label) end
if DFUICharacterQA then DFUICharacterQA.finish(log) end
drag(0)
call(list,"OnMouseWheel",-100)
local row=find(function(w) return w.data and w.data.label=="奥术抗性" end)
assert(row:IsVisible() and list.topShadow:IsShown() and not list.bottomShadow:IsShown())
scrollToEquipment()
assert(group.data.group=="primary" and (not row:IsVisible() or row.data.label~="奥术抗性"))
drag(1)
assert(row.data.label=="奥术抗性")
local toggle=find(function(w) return w.currentType=="minimize" end)
assert(toggle.anchor=="CENTER" and toggle.relativeTo==playerScene.parent and toggle.relativePoint=="TOPRIGHT")
assert(toggle.x==12 and toggle.y==CharacterLevelText.y)
call(toggle,"OnClick")
assert(E.db.collapsed and not row:IsVisible() and not UIPanelWindows.CharacterFrame.width and CharacterLevelText.alpha~=0)
assert(playerScene:IsVisible())
assert(bg.width==338 and bg.height==424 and CharacterLevelText.y==-37 and toggle.icon.texture==doll.."forward.tga")
assert(toggle:IsVisible() and toggle.relativeTo==CharacterHandsSlot and toggle.x==0)
call(toggle,"OnClick")
call(pane,"OnShow")
assert(row:IsVisible())
checkSidebarSpacing()
OutfitterFrame:Show()
call(OutfitterFrame,"OnShow")
assert(not pane:IsVisible() and bg.width==338 and bg.Tabs[1]:IsVisible())
assert(playerScene:IsVisible())
OutfitterFrame:Hide()
call(pane,"OnShow")
assert(bg.width==540 and bg.Tabs[1]:IsVisible() and pane:IsVisible())
log("PASS character: full module, Dragonflight dimensions, slot anchors, skills round trip, pet layout and Outfitter fallback")
local popup
function StaticPopup_Show(k,name) popup=StaticPopupDialogs[k] end
local function update()
    for i=1,45 do
        if not E.job then break end
        call(E.worker,"OnUpdate",.2)
    end
    assert(not E.job and not I.equipping)
    call(pane,"OnUpdate",.3)
end
local function click(name) call(button(name),"OnClick","LeftButton") end
local function marker(id) return find(function(w) return w.ignoreID==id end) end
assert(marker(18):GetFrameLevel()>CharacterRangedSlot.qualityBorder:GetFrameLevel())
assert(marker(18):GetFrameLevel()>CharacterRangedSlotCooldown:GetFrameLevel())
local function setRow(set)
    return find(function(w) return w.data and w.data.set==set and w:IsVisible() end)
end
function Outfitter_IsInitialized() return true end
function Outfitter_GetCategoryOrder() error("native list should not mix in Outfitter") end
click("称号")
assert(not button("称号").mask:IsShown() and button("属性").mask:IsShown())
assert(button("属性").icon.y==button("属性").mask.y and button("属性").icon.texture=="player portrait")
assert(PaperDollFrameTitlesDropdown:IsVisible() and not strength:IsVisible())
do
    local heading,inset=pane.dfHeading,list.parent
    local art=find(function(w) return w.parent==inset and w.texture==doll.."title.tga" end)
    local tab=button("称号")
    local tabBottom=-tab.parent.y-tab.y-tab.bg.y
    assert(art.anchor=="TOP" and art.relativeTo==inset and art.relativePoint=="TOP",
        "title backing must not follow font height")
    assert(art:IsVisible() and -art.y>=math.max(tabBottom,inset.edges.top.height)+2,
        "title backing intersects sidebar tabs or inset border")
    assert(heading.relativeTo==art and heading.anchor=="CENTER" and heading.relativePoint=="CENTER")
    assert(-list.y>=-art.y+art.height+1 and list.height==14*22 and -list.y+list.height<=356)
    assert(PaperDollFrameTitlesDropdown.y<=list.y)
    click("属性")
    assert(not art:IsShown() and heading.relativeTo==inset and heading.y==-7 and list.y==-5)
    click("称号")
    assert(art:IsVisible() and heading.relativeTo==art and list.y==-38 and PaperDollFrameTitlesDropdown:IsVisible())
end
local chosen
function TitlesDropDown_ChangeTitle(id) chosen=id end
PVP_MEDAL11="幸存者"
PVP_MEDAL12="勇士"
local function titleEvent(prefix,message)
    event,arg2="CHAT_MSG_ADDON",message
    call(pane,"OnEvent",prefix)
    event,arg2=nil,nil
end
titleEvent("OTHER","TW_AVAILABLE_TITLES:0:0 11:1")
assert(PaperDollFrameTitlesDropdown:IsVisible())
titleEvent("TWT_TITLES","TW_AVAILABLE_TITLES:0:0 11:1 12:0")
local current=find(function(w) return w.data and w.data.titleID=="11" end)
local nextTitle=find(function(w) return w.data and w.data.titleID=="12" end)
assert(nextTitle.valueText.fontFlags=="" and nextTitle.valueText.shadowX==1 and nextTitle.valueText.shadowY==-1)
assert(not PaperDollFrameTitlesDropdown:IsVisible() and current.selection:IsShown() and not nextTitle.selection:IsShown())
assert(current.check:IsShown() and current.check.relativeTo==current.valueText)
call(nextTitle,"OnEnter")
assert(nextTitle.valueText.content==DFUI.L("可切换") and not nextTitle.check:IsShown())
call(nextTitle,"OnLeave")
assert(nextTitle.valueText.content=="")
call(current,"OnClick","LeftButton")
assert(not chosen)
call(nextTitle,"OnClick","LeftButton")
assert(chosen=="12" and not nextTitle.selection:IsShown())
titleEvent("TWT_TITLES","TW_AVAILABLE_TITLES:0:0 11:0 12:1")
assert(nextTitle.selection:IsShown() and not current.selection:IsShown())
assert(nextTitle.accent:IsShown() and not current.accent:IsShown() and nextTitle.valueText.red==.4)
local noTitle=find(function(w) return w.data and w.data.titleID=="0" end)
call(noTitle,"OnClick","LeftButton")
assert(chosen=="0")
call(toggle,"OnClick")
local titleList="TW_AVAILABLE_TITLES:0:1"
for i=1,20 do
    _G["PVP_MEDAL"..i]="称号"..i
    titleList=titleList.." "..i..":0"
end
titleEvent("TWT_TITLES",titleList)
assert(not pane:IsVisible())
call(toggle,"OnClick")
call(pane,"OnShow")
assert(noTitle.selection:IsShown() and noTitle:IsVisible())
assert(list.y==-38 and find(function(w) return w.data and w.data.titleID=="13" and w:IsVisible() end).y==-13*22)
drag(1)
assert(find(function(w) return w.data and w.data.titleID=="20" and w:IsVisible() end))
checkSidebarSpacing()
click("装备管理器")
checkSidebarSpacing()
assert(pane.dfHeading.relativeTo==list.parent and pane.dfHeading.y==-7 and list.y==-6)
assert(button("属性").mask:IsShown() and not button("装备管理器").mask:IsShown())
assert(button("属性").icon.y==button("属性").mask.y and button("属性").icon.height==31)
assert(not list.topShadow:IsShown() and not list.bottomShadow:IsShown())
log("PASS character: CommonIcons controls, three masked tabs, native titles and acknowledgement, stats and shadows")
do
    local sets,id=E.db.sets,E.db.lastID
    local createSet=button("+ 新建套装")
    local note=find(function(w) return w.relativeTo==createSet and w.anchor=="BOTTOM" and w.relativePoint=="TOP" end)
    E.db.sets={}
    E.onChanged()
    update()
    local empty=find(function(w) return w.heading and w.heading.content==DFUI.L("尚未保存套装") end)
    assert(empty:IsVisible() and empty.parent==list and not note:IsShown())
    assert(button("穿戴").dfDisabled and button("保存").dfDisabled and not button("+ 新建套装").dfDisabled)
    assert(not list.topShadow:IsShown() and not list.bottomShadow:IsShown())
    click("+ 新建套装")
    assert(not empty:IsVisible())
    local input=find(function(w) return w.kind=="EditBox" end)
    input:SetText("first")
    click("确定")
    assert(table.getn(E.db.sets)==1 and not empty:IsVisible() and note:IsVisible())
    call(setRow(E.db.sets[1]).edit,"OnClick")
    click("删除")
    popup.OnAccept()
    assert(empty:IsVisible() and not note:IsVisible() and not E.db.sets[1])
    local priorBags,head=bags,worn[1]
    local fly=DFUI_EquipmentFlyout
    local watch=fly:GetParent()
    bags={}
    call(CharacterHeadSlot,"OnEnter")
    assert(not fly:IsShown())
    IsAltKeyDown=function() return 1 end
    call(watch,"OnUpdate",.016)
    assert(fly:IsVisible() and fly.buttons[1].choice.items[1]==false and empty:IsVisible())
    worn[1]=nil
    event="UNIT_INVENTORY_CHANGED"
    call(watch,"OnEvent","player")
    call(watch,"OnUpdate",.016)
    assert(not fly:IsShown() and empty:IsVisible())
    call(CharacterHeadSlot,"OnLeave")
    IsAltKeyDown=noop
    assert(not watch:GetScript("OnUpdate"))
    E.job={}
    E.onChanged()
    assert(not empty:IsVisible() and note:IsVisible() and note.content==DFUI.L("正在换装…"))
    E.job=nil
    bags,worn[1]=priorBags,head
    E.onChanged()
    update()
    assert(empty:IsVisible() and not note:IsShown() and empty.heading.content==DFUI.L("尚未保存套装"))
    click("属性")
    assert(not empty:IsVisible())
    E.db.sets,E.db.lastID=sets,id
    click("装备管理器")
    assert(not empty:IsVisible() and note:IsVisible())
    log("PASS character: first and last set, slot with only unequip, empty slot, busy and page recovery")
end
local r=setRow(rings)
do
    local set,owned,add,pair=GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.AddLine,GameTooltip.AddDoubleLine
    local owner,lines,slots=nil,{},{}
    function GameTooltip:SetOwner(widget) owner=widget end
    function GameTooltip:IsOwned(widget) return widget==owner end
    function GameTooltip:AddLine(s) table.insert(lines,s) end
    function GameTooltip:AddDoubleLine(slot,item) slots[slot]=item end
    call(r,"OnEnter")
    assert(owner==r and string.find(lines[1],"双击穿戴") and string.find(lines[2],"复用角色宏"))
    assert(slots["戒指 1"] and slots["戒指 2"])
    owner=toggle
    call(r,"OnLeave")
    assert(GameTooltip:IsShown())
    owner=r
    call(r,"OnHide")
    assert(not GameTooltip:IsShown())
    GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.AddLine,GameTooltip.AddDoubleLine=set,owned,add,pair
    log("PASS character: set instructions, slot details and tooltip ownership")
end
assert(r.stripe.texture==doll.."card.tga" and r.hover.texture==doll.."hover.tga")
assert(r.height==44 and r.icon.width==36 and r.icon:IsVisible())
assert(r.width==169 and not r.selection:IsShown() and r.hover.alpha==.4)
assert(button("+ 新建套装"):IsVisible() and button("穿戴").dfDisabled and button("保存").dfDisabled)
do
    local equip,save=button("穿戴"),button("保存")
    assert(equip.height==24 and save.height==24 and equip.width==88 and save.width==88)
    assert(save.x-equip.x-equip.width==6 and save.x==-equip.x and equip.y==save.y)
end
before=moves
do
    local previous,wear=r.data,E.Wear
    E.Wear=function() error("rebound row wore a different outfit") end
    call(r,"OnMouseDown","LeftButton")
    r.data={set={name="rebound"}}
    call(r,"OnDoubleClick","LeftButton")
    r.data,E.Wear=previous,wear
end
call(r,"OnClick","LeftButton")
assert(r.selection:IsShown() and r.selection.texture==doll.."selected.tga" and not r.check:IsShown())
assert(r.hover.alpha==0)
assert(moves==before and not E.job and not button("穿戴").dfDisabled)
assert(not marker(11):IsVisible() and not marker(12):IsVisible() and marker(5):IsVisible())
local function togglePart(id)
    local fly=DFUI_EquipmentFlyout
    call(_G["Character"..E.slots[id].."Slot"].dfPopout,"OnClick","LeftButton")
    for _,b in ipairs(fly.buttons) do
        if b.choice and b.choice.draft then
            call(b,"OnClick","LeftButton")
            assert(not fly:IsShown())
            return
        end
    end
    error("missing equipment set action")
end
call(r,"OnDoubleClick","LeftButton")
update()
assert(E:Status(rings)==2 and r.check:IsVisible() and button("穿戴").dfDisabled)
do
    local fly=DFUI_EquipmentFlyout
    local watch=fly:GetParent()
    local function tick() call(watch,"OnUpdate",.016) end
    local function changed()
        event="BAG_UPDATE"
        call(watch,"OnEvent",0)
        tick()
    end
    local oldBags,oldMain,oldOff,oldSize=bags,worn[16],worn[17],GetContainerNumSlots
    do
        local feet=CharacterFeetSlot
        local priorInfo,priorFeet=GetItemInfo,worn[8]
        function GetItemInfo(item)
            if item==key(90) then return "Boots",item,3,55,"Armor","Plate",1,"INVTYPE_FEET" end
            return priorInfo(item)
        end
        bags,worn[8]={key(90)},key(89)
        local before=moves
        call(feet,"OnEnter")
        call(feet,"OnClick","LeftButton")
        assert(feet.nativeClick=="LeftButton" and not fly:IsShown())
        call(feet,"OnLeave")
        local arrow=feet.dfPopout
        local blade=CharacterMainHandSlot.dfPopout
        assert(arrow:IsVisible() and arrow.width==16 and arrow.height==38 and arrow.x==-8)
        assert(arrow.anchor=="LEFT" and arrow.relativeTo==feet and arrow.relativePoint=="RIGHT")
        assert(blade:IsVisible() and blade.width==38 and blade.height==16 and blade.y==4)
        assert(blade.anchor=="TOP" and blade.relativePoint=="BOTTOM" and not CharacterAmmoSlot.dfPopout)
        assert(arrow.normal.uv[2]==.5 and blade.normal.uv[3]==.5)
        do
            local oldLevel,oldTemplate,oldTimer,oldCD,oldScanner,oldMenu=DFUI.ItemInfo.Level,DURABILITY_TEMPLATE,
                CooldownFrame_SetTimer,GetContainerItemCooldown,DFUI_Libs.libtipscan.GetScanner,ToggleGameMenu
            function DFUI.ItemInfo:Level(id) return id end
            DURABILITY_TEMPLATE="Durability %d / %d"
            function DFUI_Libs.libtipscan:GetScanner(name)
                if name~="EquipmentFlyout" then return oldScanner(self,name) end
                return {SetBagItem=function(_,bag,s) assert(bag==0 and s==1) end,
                    FindText=function(_,text,exact)
                        if exact then return text=="Durability 0 / 65" end
                        return 2,"65"
                    end}
            end
            function GetContainerItemCooldown() return 4,10,1 end
            function CooldownFrame_SetTimer(m,start,duration) assert(start==4 and duration==10); m:Show() end
            call(arrow,"OnClick","LeftButton")
            local b=fly.buttons[3]
            assert(b.gain==1 and b.up:IsShown() and b.broken and b.cooldown:IsShown())
            ToggleGameMenu()
            assert(ToggleGameMenu==oldMenu and not fly:IsShown() and pane:IsVisible())
            DFUI.ItemInfo.Level,DURABILITY_TEMPLATE,CooldownFrame_SetTimer,GetContainerItemCooldown,
                DFUI_Libs.libtipscan.GetScanner=oldLevel,oldTemplate,oldTimer,oldCD,oldScanner
            worn[8]=key(90)
            call(arrow,"OnClick","LeftButton")
            assert(not b.broken and not b.cooldown:IsShown() and not b.up:IsShown())
            call(b,"OnClick","LeftButton")
            assert(not E.job and moves==before and string.find(message,"未更换",1,true))
            worn[8]=key(89)
        end
        call(arrow,"OnClick","LeftButton")
        assert(fly:IsVisible() and fly.slotID==8 and fly.pinned==feet)
        assert(moves==before and not cursor and fly.buttons[3].choice.items[8]==key(90))
        assert(arrow.normal.uv[2]==0 and arrow.highlight.uv[2]==.5)
        call(watch,"OnUpdate",2)
        assert(fly:IsVisible())
        call(arrow,"OnClick","LeftButton")
        assert(not fly:IsShown() and not fly.pinned and arrow.normal.uv[2]==.5)
        call(arrow,"OnClick","LeftButton")
        call(blade,"OnClick","LeftButton")
        assert(fly.pinned==CharacterMainHandSlot and blade.normal.uv[3]==0 and arrow.normal.uv[2]==.5)
        call(arrow,"OnClick","LeftButton")
        assert(blade.normal.uv[3]==.5)
        call(fly.buttons[3],"OnClick","LeftButton")
        update()
        assert(worn[8]==key(90) and bags[1]==key(89) and not fly:IsShown() and not cursor)
        assert(not fly.pinned and arrow.normal.uv[2]==.5)
        call(arrow,"OnClick","LeftButton")
        click("属性")
        assert(not arrow:IsVisible() and not fly:IsShown() and not watch:GetScript("OnUpdate"))
        click("装备管理器")
        call(arrow,"OnClick","LeftButton")
        IsAltKeyDown=function() return 1 end
        call(CharacterHeadSlot,"OnEnter")
        assert(not fly.pinned and fly.slotID==1 and fly:IsVisible())
        call(CharacterHeadSlot,"OnLeave")
        IsAltKeyDown=noop
        tick()
        assert(not fly:IsShown())
        call(feet,"OnClick","RightButton")
        assert(feet.nativeClick=="RightButton")
        for _,modifier in ipairs({"IsShiftKeyDown","IsControlKeyDown","IsAltKeyDown"}) do
            feet.nativeClick=nil
            _G[modifier]=function() return 1 end
            call(feet,"OnClick","LeftButton")
            _G[modifier]=noop
            assert(not fly:IsShown())
            if modifier=="IsAltKeyDown" then assert(not feet.nativeClick) else assert(feet.nativeClick=="LeftButton") end
        end
        feet.nativeClick,cursor=nil,key(91)
        call(feet,"OnClick","LeftButton")
        assert(feet.nativeClick=="LeftButton" and not fly:IsShown())
        cursor=nil
        call(feet,"OnDragStart")
        call(feet,"OnReceiveDrag")
        assert(feet.dragged and feet.received)
        bags,worn[8],GetItemInfo=oldBags,priorFeet,priorInfo
        log("PASS Dragonflight popouts: arrow directions, pin, switch, equip, tab, Alt, native clicks and drag")
    end
    call(toggle,"OnClick")
    assert(not pane:IsVisible() and not CharacterMainHandSlot.dfPopout:IsVisible())
    bags,worn[16],worn[17]={key(33),key(4),nil,key(33)},key(444),nil
    IsAltKeyDown=function() return 1 end
    call(CharacterMainHandSlot,"OnEnter")
    assert(fly:IsVisible() and fly.relativeTo==CharacterMainHandSlot and fly.relativePoint=="BOTTOMLEFT")
    local weapon=fly.buttons[3]
    assert(weapon.width==37 and weapon.height==37 and weapon.choice.items[16]==key(33))
    assert(fly.buttons[1].choice.items[16]==false and table.getn(fly.choices)==3)
    call(CharacterMainHandSlot,"OnLeave")
    tick()
    assert(fly:IsVisible() and I:MovementBlocked() and E:Blocked())
    combat=true
    call(weapon,"OnClick","LeftButton")
    combat=nil
    assert(not E.job and worn[16]==key(444))
    call(weapon,"OnClick","LeftButton")
    update()
    assert(worn[16]==key(33) and bags[1]==key(33) and bags[4]==key(444) and not E.job)
    bags[1]=key(4)
    changed()
    assert(not weapon:IsVisible() and fly.width==40)
    call(fly.buttons[1],"OnClick","LeftButton")
    update()
    assert(not worn[16] and bags[3]==key(33))
    IsAltKeyDown=noop
    tick()
    assert(not fly:IsVisible() and not watch:GetScript("OnUpdate"))
    bags={}
    for i=1,22 do bags[i]=key(100+i) end
    function GetContainerNumSlots(id) return id==0 and 22 or 0 end
    IsAltKeyDown=function() return 1 end
    call(CharacterHeadSlot,"OnEnter")
    assert(fly.nav:IsVisible() and fly.page==1 and fly.buttons[20]:IsVisible())
    assert(fly.relativePoint=="TOPRIGHT" and fly.buttons[6].y==-45)
    call(fly.next,"OnClick")
    assert(fly.page==2 and fly.buttons[1].choice.items[1]==key(120) and not fly.buttons[4]:IsVisible())
    call(fly.prev,"OnClick")
    call(CharacterHeadSlot,"OnLeave")
    call(watch,"OnHide")
    assert(not fly:IsShown() and not watch:GetScript("OnUpdate"))
    bags,worn[16],worn[17],GetContainerNumSlots=oldBags,oldMain,oldOff,oldSize
    call(toggle,"OnClick")
    call(pane,"OnShow")
    call(CharacterHeadSlot,"OnEnter")
    call(CharacterHeadSlot,"OnLeave")
    assert(worn[1]==key(1) and bags[1]==key(4) and fly.page==1)
    local choice=fly.buttons[fly.buttons[2].choice.draft and 3 or 2]
    assert(choice.choice.items[1]==key(4))
    call(choice,"OnMouseDown","LeftButton")
    bags[1]=key(8)
    changed()
    call(choice,"OnClick","LeftButton")
    assert(worn[1]==key(1) and not E.job)
    bags[1]=key(4)
    call(choice,"OnClick","LeftButton")
    assert(worn[1]==key(1) and not E.job)
    tick()
    call(choice,"OnClick","LeftButton")
    IsAltKeyDown=noop
    tick()
    update()
    assert(worn[1]==key(4) and not E.job and not fly:IsVisible())
    log("PASS equipment flyout: both Alt orders, collapsed, weapon, unequip, paging, stale press and combat")
end
click("+ 新建套装")
click("全不选")
togglePart(11)
click("取消")
assert(table.getn(E.db.sets)==2)
click("+ 新建套装")
local input=find(function(w) return w.kind=="EditBox" end)
assert(input:IsVisible() and not r:IsVisible() and not button("穿戴"):IsVisible())
assert(not marker(1):IsVisible() and marker(4):IsVisible())
input:SetText("new")
local firstIcon=find(function(w) return w.iconIndex==1 end)
click("下页")
assert(firstIcon.iconIndex==31)
checkItemUV(firstIcon.icon)
call(firstIcon,"OnClick")
checkItemUV(find(function(w) return w.texture=="icon31" and w.width==28 end))
click("确定")
local third=E.db.sets[3]
assert(third.name=="new" and third.icon==31 and third.items[4]==nil and third.items[19]==nil)
assert(third.items[1]==key(4) and third.items[5]==false)
local original=third.items
checkItemUV(setRow(third).icon)
checkItemUV(setRow(third).edit.icon)
worn[1],bags[1]=bags[1],worn[1]
call(setRow(third).edit,"OnClick","LeftButton")
assert(not marker(1):IsVisible())
input:SetText("changed")
click("上页")
call(firstIcon,"OnClick")
click("确定")
assert(third.name=="changed" and third.icon==1 and third.items==original and third.items[1]==key(4))
togglePart(5)
click("保存")
assert(third.items==original)
call(setRow(rings),"OnClick","LeftButton")
popup.OnAccept()
assert(third.items==original and rings.items[1]==nil)
call(setRow(third),"OnClick","LeftButton")
togglePart(5)
click("保存")
popup.OnAccept()
assert(third.items[1]==key(1) and third.items[5]==nil and third.icon==1)
worn[1],bags[1]=bags[1],nil
call(setRow(third),"OnClick","LeftButton")
assert(setRow(third).data.lost==1 and button("穿戴").dfDisabled)
do
    local missing=find(function(w) return w.warning and w.warning.heading==DFUI.L("无法穿戴") end)
    assert(missing.warning:IsVisible() and string.find(missing.content,string.format(DFUI.L("缺少 %d 件，无法穿戴"),1),1,true))
    assert(missing.help:IsVisible() and missing.help.body==DFUI.L("按住 Alt 悬停装备槽可临时展开，点击槽旁箭头可固定展开。单击选中套装，双击穿戴，右键编辑名称和图标。在展开列表中忽略或恢复部位，点击保存更新套装内容，拖到动作条可创建或复用角色宏。"))
end
assert(setRow(third).nameText.green==DFUI.Typography.style.rowMain.selected[2] and setRow(third).valueText.content==string.format(DFUI.L("缺少 %d 件"),1))
assert(setRow(third).valueText.green==.4 and not setRow(third).check:IsShown())
bags[1]=key(1)
event="BAG_UPDATE" call(pane,"OnEvent",0) update()
assert(not button("穿戴").dfDisabled)
assert(setRow(third).valueText.green==DFUI.Typography.style.rowSub.color[2] and setRow(third).valueText.red==DFUI.Typography.style.rowSub.color[1])
do
    local status=find(function(w) return w.warning and w.help and w.help.heading==DFUI.L("装备管理器") end)
    assert(not status.warning:IsVisible() and status.content=="")
end
click("穿戴")
update()
assert(worn[1]==key(1))
assert(setRow(third).check:IsShown() and setRow(third).valueText.red==.4)
log("PASS character: select, double click, icons, ignored shirt/tabard, metadata, stale confirmation, lost and equip")

local picked,created,body=nil,0,nil
function GetNumMacros() return 0,18 end
function GetMacroInfo(i) return "other","tex","/sit" end
function CreateMacro() error("full character macro list") end
call(setRow(third),"OnDragStart")
assert(string.find(message,"角色宏已满"))
function GetNumMacros() return 0,created end
function GetMacroInfo(i)
    assert(i==19)
    return "DFSet"..third.id,"tex",body
end
function CreateMacro(name,icon,command,unused,localOnly)
    assert(localOnly and name=="DFSet"..third.id and icon==1)
    created=created+1
    body=command
    return 19
end
function PickupMacro(i) picked=i end
call(setRow(third),"OnDragStart")
call(setRow(third),"OnDragStart")
assert(created==1 and picked==19 and body=="/script DFUI.Equipment:WearID("..third.id..")")
CharacterFrame:Hide()
call(pane,"OnHide")
worn[1],bags[1]=bags[1],worn[1]
E:WearID(third.id)
update()
assert(worn[1]==key(1))
openCharacter()
call(setRow(third),"OnClick","RightButton")
click("删除")
click("取消")
popup.OnAccept()
assert(E.db.sets[3])
call(setRow(third),"OnClick","RightButton")
click("删除")
popup.OnAccept()
assert(not E.db.sets[3] and table.getn(E.db.sets)==2 and E.db.sets[2]==rings)
before=moves
E:WearID(third.id)
assert(not E.job and moves==before)
for i=1,8 do assert(E:Save("gear"..i,full)) end
assert(E.db.sets[3].id~=third.id)
click("装备管理器")
drag(1)
assert(setRow(E.db.sets[10]):IsVisible())
click("属性")
assert(not DFUI_EquipmentFlyout:IsShown() and not marker(1):IsVisible())
scrollToEquipment()
assert(strength:IsVisible() and not button("+ 新建套装"):IsVisible())
CharacterFrame:Hide()
call(PaperDollFrame,"OnHide")
assert(not playerScene:IsVisible())
assert(bg.x==-32 and bg.y==75 and not UIPanelWindows.CharacterFrame.width and not strength:IsVisible())
assert(bg.Tabs[1]:IsShown() and not bg.Tabs[2]:IsShown())
openCharacter()
assert(strength:IsVisible() and playerScene:IsVisible())
DFUI_CharacterDB={sets={{name="old",items={[11]=false}}}}
E:Init()
assert(E.db.sets[1].id==1 and E.db.sets[1].items[11]==false)
log("PASS character: ancestor visibility, gear paging, action bar macro reuse, closed panel, deletion and legacy sets")

-- An inspect unit need not be the current target. One delayed record and target replacement.
do
    local T=DFUI.ItemInfo
    local self=T.player
    local loaded,exists=false,true
    function UnitIsPlayer() return true end
    local target="party1"
    function UnitExists(u) return exists and (u=="party1" or u=="party2" or u=="target" and target) end
    function UnitIsUnit(a,b) return a==(b=="target" and target or b) end
    function UnitName(unit) return unit=="target" and target or unit end
    local received,honorUpdates,ready=0,0,false
    local opened,clock,available=0,10,true
    local oldTime,oldLoaded=GetTime,IsAddOnLoaded
    function GetTime() return clock end
    function IsAddOnLoaded(name)
        if name=="Blizzard_TalentUI" then return available end
        return oldLoaded(name)
    end
    local diagnose
    function InspectPaperDollFrame_OnShow()
        SendAddonMessage("TW_CHAT_MSG_WHISPER<"..UnitName("target")..">","INSShowTransmogs","GUILD")
    end
    function InspectTalentsFrame_OnShow()
        if diagnose then
            if diagnose~="noRequest" then SendAddonMessage("TW_CHAT_MSG_WHISPER<party1>","INSTalentShow","GUILD") end
        else opened=opened+1 end
    end
    function InspectTalentsFrame_HandleMessage(msg,sender)
        if diagnose then return end
        received=received+1
        if msg=="INSTalentEND;" then
            TWTalentFrame:Show()
            call(TWTalentFrame,"OnShow")
        end
    end
    function HasInspectHonorData() return ready end
    function InspectHonorFrame_Update() honorUpdates=honorUpdates+1 end
    function GetInventoryItemLink(u,id)
        if id==1 and u=="party1" then return link("item:123456:96:-7:99") end
        if id==16 and u=="party2" then return link(key(33)) end
    end
    GetInventoryItemTexture=noop
    function GetInventoryItemQuality(u,id) if GetInventoryItemLink(u,id) then return 5 end end
    function GetItemStatsField(id,field)
        assert(field=="itemLevel")
        if loaded and id==123456 then return 93 end
    end
    function GetItemLevel(id) if id==33 then return 88 end error("not loaded") end
    InspectFrame=CreateFrame("Frame")
    InspectFrame.unit="party1"
    InspectPaperDollFrame=CreateFrame("Frame",nil,InspectFrame)
    local paper=InspectPaperDollFrame
    function UnitRace(u) if u=="party1" then return "高等精灵","HighElf" end return "兽人","Orc" end
    for _,name in ipairs(E.slots) do
        local slot=CreateFrame("Button","Inspect"..name.."Slot",paper)
        CreateFrame("Texture","Inspect"..name.."SlotIconTexture",slot)
    end
    local helm,main=InspectHeadSlot,InspectMainHandSlot
    local function inspectClick() end
    helm:SetScript("OnClick",inspectClick)
    CreateFrame("Frame","InspectNameText",InspectFrame)
    CreateFrame("Texture","InspectFramePortrait",InspectFrame)
    CreateFrame("Frame","InspectLevelText",paper)
    local model=CreateFrame("Frame","InspectModelFrame",paper)
    function model:SetPosition(x) self.zoom=x end
    model.GetFacing=CharacterModelFrame.GetFacing
    model.SetFacing=CharacterModelFrame.SetFacing
    local rotate=CreateFrame("Button","InspectModelFrameRotateLeftButton",model)
    rotate:SetScript("OnClick",nativeRotate)
    CreateFrame("Button","InspectModelFrameRotateRightButton",model)
    for _,name in ipairs({"InspectHonorFrame","InspectTalentsFrame","InspectArenaFrame"}) do
        CreateFrame("Frame",name,InspectFrame):Hide()
    end
    CreateFrame("Frame","TWTalentFrame",InspectTalentsFrame):Hide()
    function InspectTalentsFrame:Show()
        if self:IsShown() then return end
        self.hidden=false
        InspectTalentsFrame_OnShow()
    end
    CreateFrame("ScrollFrame","TWTalentFrameScrollFrame",TWTalentFrame)
    CreateFrame("Texture","TWTalentFrameBackgroundTopLeft",TWTalentFrame)
    for i=1,3 do CreateFrame("Button","TWTalentFrameTab"..i,TWTalentFrame):SetWidth(148) end
    function TWTalentFrame_Update()
        TWTalentFrameBackgroundTopLeft:SetTexture(TWTalentFrame.testTree or "Interface\\TalentFrame\\MageFire-TopLeft")
    end
    CreateFrame("Button","InspectArenaFrameTeam1",InspectArenaFrame)
    InspectArenaFrameTeam1.SetAlpha=recordAlpha
    CreateFrame("Frame","InspectArenaFrameTeam1Details",InspectArenaFrameTeam1)
    for _,key in ipairs({"WeekRank","WeekLabel","WeekGames","WeekWins","WeekSeparator","RankLabel","WinLossLabel","GamesLabel"}) do
        CreateFrame("FontString","InspectArenaFrameTeam1Details"..key,InspectArenaFrameTeam1Details)
    end
    InspectArenaFrameTeam1DetailsWeekGames:SetText("5")
    InspectArenaFrameTeam1DetailsWeekWins:SetText("3")
    CreateFrame("FontString","InspectArenaFrameTeam1Text",InspectArenaFrameTeam1)
    InspectArenaFrame:SetScript("OnShow",function() InspectArenaFrameTeam1Details:Hide() end)
    InspectArenaFrame:SetScript("OnEvent",function()
        InspectArenaFrameTeam1Details:Show()
        InspectArenaFrameTeam1DetailsWeekRank:SetText("0")
    end)
    CreateFrame("FontString","InspectArenaFrameTeam1DetailsName",InspectArenaFrameTeam1Details)
    local setup=DFUI.modules.Inspect.func
    setfenv(setup,DFUI:GetEnv())
    local startCheck,oldLFT=table.getn(frames),LFT_ADDON_PREFIX
    LFT_ADDON_PREFIX="TW_LFG"
    setup()
    LFT_ADDON_PREFIX=oldLFT
    do
        local check
        for i=startCheck+1,table.getn(frames) do
            local f=frames[i]
            if f.CHAT_MSG_ADDON==true and f:GetScript("OnUpdate") and not f.parent then check=f break end
        end
        assert(check and SLASH_DFUIINSPECT1=="/dfinspect")
        function check:UnregisterEvent(k) self[k]=false end
        local oldSend,oldFrame,oldMessage=SendAddonMessage,TransmogFrame,I.Message
        local oldA,oldB,oldD,oldEv=arg1,arg2,arg4,event
        local cmd,n,lines=SlashCmdList.DFUIINSPECT,0,{}
        local function packet(prefix,body,who)
            event,arg2,arg4="CHAT_MSG_ADDON",body,who
            call(check,"OnEvent",prefix)
        end
        TransmogFrame={}
        function I:Message(s) table.insert(lines,s) end
        function SendAddonMessage(prefix,body,channel)
            assert(prefix=="TW_CHAT_MSG_WHISPER<player>" and body=="INSShowTransmogs" and channel=="GUILD")
            n=n+1
        end
        packet("TW_LFG","S2C_GROUPS_STATUS;1","server")
        assert(not check.CHAT_MSG_ADDON and not check:GetScript("OnUpdate") and n==0)
        cmd()
        assert(n==0)
        local realInspect=InspectFrame
        InspectFrame=nil
        cmd() cmd()
        assert(n==1 and check.CHAT_MSG_ADDON)
        packet("TW_CHAT_MSG_WHISPER","INSTransmogs;start;0;0","party1")
        packet("TW_CHAT_MSG_WHISPER<player>","INSShowTransmogs","player")
        clock=clock+8
        call(check,"OnUpdate")
        assert(string.find(lines[table.getn(lines)-1],"1  %D+0  %D+0  %D+1$"))
        cmd()
        packet("TW_CHAT_MSG_WHISPER","INSShowTransmogs","player")
        packet("TW_CHAT_MSG_WHISPER","INSTransmogs;start;0;0","player")
        clock=clock+8
        call(check,"OnUpdate")
        assert(n==2 and string.find(lines[table.getn(lines)-1],"1  %D+1  %D+1  %D+0$"))
        function SendAddonMessage() error("mock transport") end
        cmd()
        assert(not check.CHAT_MSG_ADDON and not check:GetScript("OnUpdate"))
        InspectFrame,SendAddonMessage,TransmogFrame,I.Message=realInspect,oldSend,oldFrame,oldMessage
        arg1,arg2,arg4,event=oldA,oldB,oldD,oldEv
        clock=clock-16
        log("PASS inspect self check: passive LFT, player only, wrong sender, echo, success, failure, cleanup")
    end
    assert(InspectHonorFrame.dfHonor[1].width+InspectHonorFrame.dfHonor[2].width==319)
    assert(string.find(InspectHonorFrame.dfHonor[3].texture,"honor-bl.tga",1,true))
    assert(InspectArenaFrameTeam1.y==-12 and InspectArenaFrameTeam1DetailsName.x==18)
    call(InspectArenaFrame,"OnShow")
    assert(InspectArenaFrameTeam1.alpha==.4)
    local savedEvent,savedArg2=event,arg2
    event,arg2="CHAT_MSG_ADDON","S2C_INFO;Test;example"
    call(InspectArenaFrame,"OnEvent","TW_ARENA")
    assert(InspectArenaFrameTeam1.alpha==1 and InspectArenaFrameTeam1DetailsWeekRank:GetText()=="—")
    assert(InspectArenaFrame.dfArenaRows[1].rates.Week.content=="60%")
    call(InspectArenaFrame,"OnShow")
    assert(InspectArenaFrameTeam1.alpha==.4)
    event,arg2=savedEvent,savedArg2
    assert(InspectNameText.width==216)
    local tracker=paper.dfEquipment
    assert(paper.dfLayout.width==338 and paper.dfLayout.height==424)
    assert(model.width==231 and model.height==320 and model.y==-66)
    local rim=checkRim(model,main,rotate)
    assert(tracker.y==-51 and InspectLevelText.y==-32 and tracker.y-tracker.height/2>model.y)
    dofile("tests/panel_matrix.lua")(log,"inspect",function(w,h,pixels)
        local width=paper.dfLayout.width
        assert(width<=w and paper.dfLayout.height+34<=h)
        assert((width-model.width)/2>=helm.x+helm.width)
        assert((tracker.y-tracker.height/2-model.y)*pixels>=1)
        assert(-InspectWristSlot.y+helm.height<=paper.dfLayout.height)
    end)
    assert(rotate.width==22 and rotate.icon.texture==doll.."rotateleft.tga" and rotate:GetScript("OnClick")==nativeRotate)
    assert(helm:GetScript("OnClick")==inspectClick and helm.width==37 and helm.x==8)
    assert(InspectWristSlot.y==-353 and InspectHandsSlot.x==-8 and main.x==-42 and main.y==16)
    assert(InspectHeadSlotIconTexture.x==-2 and helm.qualityBorder:IsShown())
    checkItemUV(InspectHeadSlotIconTexture)
    local scene=texture("scene-bloodelf")
    assert(scene==checkScene(model,paper,DFUI_InspectBg) and scene.desaturated)
    local shade=rim.sceneShade
    assert(shade.allPoints==scene and shade.fillAlpha==.8 and not rotate:IsShown())
    do
        local cursor,over,x=GetCursorPosition,MouseIsOver,100
        function GetCursorPosition() return x,0 end
        function MouseIsOver(frame) return frame==model end
        call(model,"OnEnter")
        call(model,"OnLeave")
        assert(rotate:IsShown())
        call(model,"OnMouseDown","LeftButton")
        x=x+model:GetWidth()*model:GetEffectiveScale()/4
        call(rim,"OnUpdate",.016)
        assert(math.abs(model:GetFacing()-math.pi/2)<.001)
        call(model,"OnMouseUp","LeftButton")
        GetCursorPosition,MouseIsOver=cursor,over
        call(rotate,"OnLeave")
        assert(not rotate:IsShown() and not rim:GetScript("OnUpdate"))
    end
    do
        local face=InspectFramePortrait
        assert(face.anchor=="CENTER" and face.relativeTo==DFUI_InspectBg.edges[1] and face.relativePoint=="CENTER")
        assert(face.x==.75 and face.y==-.75 and face.width==62 and face.height==62)
    end
    call(model,"OnMouseWheel",1)
    assert(model.zoom>0 and CharacterModelFrame.zoom==.11)
    local tabs=DFUI_InspectBg.Tabs
    target="party2"
    for i=2,4 do
        call(tabs[i],"OnClick")
        assert(paper:IsVisible() and DFUI_InspectBg.selectedTab==tabs[1] and message)
    end
    target="party1"
    call(tabs[2],"OnClick")
    assert(InspectHonorFrame.alpha==0)
    local honorWait=find(function(w) return type(w.content)=="string" and string.find(w.content,"party1 · ",1,true) end)
    assert(honorWait:IsShown())
    ready=true
    InspectHonorFrame_Update()
    assert(honorUpdates==1 and InspectHonorFrame.alpha==1 and not honorWait:IsShown())
    call(tabs[3],"OnClick")
    local status,waiting
    for _,w in ipairs(frames) do
        if w.parent==DFUI_InspectBg and w.CHAT_MSG_ADDON==true and w:GetScript("OnUpdate") then status=w end
        if w.content=="正在读取天赋…" or w.content=="Waiting for talents…" then waiting=w end
    end
    assert(status and waiting and waiting:IsShown() and opened==1)
    function status:UnregisterEvent(key) self[key]=false end
    local function addon(prefix,msg,sender)
        local ev,a,b,d=event,arg1,arg2,arg4
        event,arg2,arg4="CHAT_MSG_ADDON",msg,sender
        call(status,"OnEvent",prefix)
        event,arg1,arg2,arg4=ev,a,b,d
    end
    call(tabs[3],"OnClick")
    assert(opened==1,"repeated click while waiting must not send another request")
    addon("TW_CHAT_MSG_WHISPER","INSTalentEND;","party2")
    addon("TW_CHAT_MSG_WHISPER","INSTalentShow","party2")
    addon("OTHER","INSTalentEND;","party1")
    assert(received==0)
    clock=clock+9
    call(status,"OnUpdate")
    assert(not status:GetScript("OnUpdate") and waiting:IsShown())
    assert(string.find(waiting.content,GetLocale()=="zhCN" and "重试" or "retry"))
    assert(string.find(waiting.content,GetLocale()=="zhCN" and "目标不符" or "Target mismatch",1,true))
    assert(status.diagnostic:IsVisible() and string.find(status.diagnostic.body,GetLocale()=="zhCN" and "姓名不符" or "did not match",1,true))
    addon("TW_CHAT_MSG_WHISPER","INSTalentEND;","party1")
    assert(received==0 and not TWTalentFrame:IsShown())
    do
        local oldSend,oldCan=SendAddonMessage,CanInspect
        local calls,fail,block=0,false,false
        local function send(prefix,msg,channel)
            calls=calls+1
            assert(prefix=="TW_CHAT_MSG_WHISPER<party1>" and msg=="INSTalentShow" and channel=="GUILD")
            if fail then error("test send error") end
        end
        local paperCalls=0
        local function sendPaper(prefix,msg,channel)
            assert(prefix=="TW_CHAT_MSG_WHISPER<party1>" and msg=="INSShowTransmogs" and channel=="GUILD")
            paperCalls=paperCalls+1
        end
        SendAddonMessage=sendPaper
        InspectPaperDollFrame_OnShow()
        assert(SendAddonMessage==sendPaper and paperCalls==1)
        local route=find(function(w) return w.parent==InspectFrame and w.CHAT_MSG_ADDON==true and w~=InspectArenaFrame end)
        assert(route)
        function route:UnregisterEvent(key) self[key]=false end
        local function routeEvent(prefix,msg,sender)
            local ev,a,b,d=event,arg1,arg2,arg4
            event,arg2,arg4="CHAT_MSG_ADDON",msg,sender
            call(route,"OnEvent",prefix)
            event,arg1,arg2,arg4=ev,a,b,d
        end
        routeEvent("TW_CHAT_MSG_WHISPER","INSTransmogs;start;0;0","party2")
        routeEvent("OTHER","INSTransmogs;start;0;0","party1")
        SendAddonMessage=send
        function CanInspect() return not block end
        local function timeout(cn,en)
            clock=clock+9
            call(status,"OnUpdate")
            assert(not status:GetScript("OnUpdate") and not status.CHAT_MSG_ADDON)
            assert(status.diagnostic:IsVisible() and string.find(status.diagnostic.body,GetLocale()=="zhCN" and cn or en,1,true))
            assert(not string.find(waiting.content,GetLocale()=="zhCN" and "回包" or "Packets",1,true))
            assert(string.find(waiting.content,GetLocale()=="zhCN" and "重试" or "retry",1,true))
        end
        diagnose="noRequest"
        call(tabs[3],"OnClick")
        timeout("未检测到天赋请求","No talent request")
        assert(string.find(status.diagnostic.body,GetLocale()=="zhCN" and "幻化请求 1  回复 0" or "Transmog sent 1  reply 0",1,true))
        routeEvent("TW_CHAT_MSG_WHISPER","INSTransmogs;start;0;0","party1")
        for _,case in ipairs({"empty","prefix","partial","blocked","hidden","error"}) do
            diagnose=case
            local before=calls
            fail=case=="error"
            block=case=="blocked"
            local ok=pcall(call,tabs[3],"OnClick")
            assert((not ok)==fail and SendAddonMessage==send and calls==before+1)
            if fail then
                assert(not status:GetScript("OnUpdate") and not status.CHAT_MSG_ADDON)
            elseif block then
                addon("TW_CHAT_MSG_WHISPER","INSTalentEND;","party1")
                timeout("无法观察目标","Target unavailable")
            elseif case=="hidden" then
                addon("TW_CHAT_MSG_WHISPER","INSTalentEND;","party1")
                timeout("天赋树未显示","tree did not open")
            elseif case=="prefix" then
                addon("OTHER","INSTalentEND;","party1")
                timeout("前缀不匹配","Unexpected talent message prefix")
            elseif case=="partial" then
                addon("TW_CHAT_MSG_WHISPER","INSTalentTabInfo;1;Arcane;1;1","party1")
                addon("TW_CHAT_MSG_WHISPER","INSTalentInfo;1;1;Test;1;1;1;5;1;-1;-1;-1","party1")
                timeout("缺少结束包","no end marker")
                assert(string.find(status.diagnostic.body,GetLocale()=="zhCN" and "回包 2" or "Packets 2",1,true))
            else
                routeEvent("TW_CHAT_MSG_WHISPER<party1>","INSTalentShow","player")
                routeEvent("TW_CHAT_MSG_WHISPER","INSTalentInfo;","party1")
                timeout("客户端收到天赋回复","Talent replies reached the client")
                local body=status.diagnostic.body
                assert(string.find(body,GetLocale()=="zhCN" and "幻化请求 1  回复 1  ·  天赋请求 1" or "Transmog sent 1  reply 1  ·  Talents sent 1",1,true))
                assert(string.find(body,GetLocale()=="zhCN" and "目标消息 1  天赋 1  回显 1" or "Target messages 1  talents 1  echo 1",1,true))
                assert(paperCalls==1)
                call(tabs[3],"OnClick")
                timeout("未收到天赋回包","no talent replies")
                assert(string.find(status.diagnostic.body,GetLocale()=="zhCN" and "目标消息 0  天赋 0  回显 0" or "Target messages 0  talents 0  echo 0",1,true))
            end
        end
        SendAddonMessage,CanInspect=oldSend,oldCan
        diagnose=nil
        log("PASS inspect diagnostics: no request, no replies, mismatch, partial, range, send error and cleanup")
    end
    available=false
    call(tabs[3],"OnClick")
    assert(opened==2 and not status:GetScript("OnUpdate"))
    assert(string.find(waiting.content,GetLocale()=="zhCN" and "组件" or "failed"))
    available=true
    call(tabs[3],"OnClick")
    assert(opened==3 and status:GetScript("OnUpdate"))
    addon("TW_CHAT_MSG_WHISPER","INSTalentTabInfo;1;Arcane;1;1","party1")
    addon("TW_CHAT_MSG_WHISPER","INSTalentInfo;1;1;Test;1;1;1;5;1;-1;-1;-1","party1")
    addon("TW_CHAT_MSG_WHISPER","INSTalentEND;","party1")
    assert(received==3 and TWTalentFrame:IsVisible() and not waiting:IsShown() and not status:GetScript("OnUpdate"))
    call(tabs[3],"OnClick")
    assert(opened==3)
    log("PASS inspect talents: missing bridge, timeout, retry, failed load, matching replies, cleanup")
    for tree=1,3 do
        TWTalentFrame.selectedTab=tree
        TWTalentFrame_Update()
        for i=1,3 do
            local tab=_G["TWTalentFrameTab"..i]
            assert(tab._dfSelState==(i==tree) and tab.width==91 and tab.x+tab.width<=335)
        end
    end
    assert(TWTalentFrameScrollFrame.height==345)
    do
        local art
        for _,t in ipairs(frames) do
            if t.parent==DFUI_InspectTalentInset and t.texture and type(t.texture)=="string"
                and string.find(t.texture,"dfbg_magefire",1,true) then art=t end
        end
        assert(art and art:IsShown())
        local bind,attempts=art.SetTexture,0
        function art:SetTexture(path)
            attempts=attempts+1
            if attempts==1 then return nil end -- the previous tree stays bound
            bind(self,path)
        end
        TWTalentFrame.testTree="Interface/TalentFrame/MageFrost-TopLeft.BLP"
        TWTalentFrame_Update()
        assert(not art:IsShown() and attempts==1)
        TWTalentFrame_Update()
        TWTalentFrame_Update()
        assert(art:IsShown() and attempts==2 and string.find(art.texture,"dfbg_magefrost",1,true))
        TWTalentFrame.testTree="unknown"
        TWTalentFrame_Update()
        assert(not art:IsShown())
        TWTalentFrame.testTree="MageFire-TOPLEFT.tga"
        TWTalentFrame_Update()
        assert(art:IsShown() and string.find(art.texture,"dfbg_magefire",1,true))
        art.SetTexture=bind
        TWTalentFrame.testTree=nil
        log("PASS inspect illustration: retry, extension, stale tree removal and fallback")
    end
    call(tabs[1],"OnClick")
    call(tabs[3],"OnClick")
    opened,received=0,0
    InspectTalentsFrame_HandleMessage("INSTalentInfo;","party2")
    InspectTalentsFrame_HandleMessage("INSTalentTabInfo;","party2")
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party2")
    assert(received==0)
    InspectTalentsFrame_HandleMessage("INSTalentShow","party2")
    InspectTalentsFrame_HandleMessage("INSTalentInfo;","party1")
    assert(received==2)
    target="party2"
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party1")
    event="PLAYER_TARGET_CHANGED"
    call(InspectFrame,"OnEvent")
    assert(received==2 and paper:IsVisible() and DFUI_InspectBg.selectedTab==tabs[1])
    assert(not TWTalentFrame:IsShown() and not status:GetScript("OnUpdate") and not waiting:IsShown())
    target="party1"
    local function talentsFor(unit)
        InspectFrame:Hide()
        target=unit
        InspectFrame.unit=unit
        InspectFrame:Show()
        call(tabs[3],"OnClick")
    end
    talentsFor("party1")
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party1")
    talentsFor("party1")
    assert(opened==2 and received==3)
    talentsFor("party2")
    talentsFor("party1")
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party1")
    assert(opened==3 and received==3,"must not render a partially reset native talent cache")
    talentsFor("party2")
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party2")
    talentsFor("party1")
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party1")
    assert(opened==5 and received==5)
    talentsFor("party2")
    local ev,a,b=event,arg1,arg2
    event,arg1,arg2="CHAT_MSG_ADDON","TW_CHAT_MSG_WHISPER","INSTalentTabInfo;2;Fire;0;0"
    InspectTalentsFrame_HandleMessage(arg2,"party2")
    addon(arg1,arg2,"party2")
    assert(received==6,"native dispatch and fallback must not deliver twice")
    event,arg1,arg2=ev,a,b
    call(tabs[2],"OnClick")
    assert(not status:GetScript("OnUpdate") and not waiting:IsShown())
    InspectTalentsFrame_HandleMessage("INSTalentEND;","party2")
    assert(received==6)
    target,InspectFrame.unit="party1","party1"
    log("PASS inspect: cached A, interrupted B, suppressed stale A, complete B, fresh A")
    call(tabs[4],"OnClick")
    do
        local oldDate,oldEvent,oldArg2=date,event,arg2
        date=function() return "2026-12-13 11:11:11" end
        local cmd=SlashCmdList.DFUIARENA
        assert(SLASH_DFUIARENA1=="/dfarena" and cmd)
        local db=DFUI_CharacterDB
        local raw="S2C_INFO;party1;2v2:队名:Captain:1500:18:7:11:2:3::extra|3v3:None:None|5v5:None:None"
        local function reply(payload,prefix)
            event,arg2="CHAT_MSG_ADDON",payload
            call(InspectArenaFrame,"OnEvent",prefix or "TW_ARENA")
        end
        reply(raw)
        assert(not db.arenaInspectLog)
        cmd(" ON ")
        reply(raw,"OTHER")
        reply("S2C_INFO;party2;No teams found")
        reply("S2C_INFO;2v2:Team:Captain:1500:18:7:11:2:3")
        reply("S2C_ROSTER;party1;S2C_INFO;party1;other")
        target="party2"
        reply(raw)
        target="party1"
        call(tabs[1],"OnClick")
        reply(raw)
        assert(not db.arenaInspectLog)
        call(tabs[4],"OnClick")
        reply(raw)
        local entries=db.arenaInspectLog
        assert(entries[1].raw==raw and entries[1].prefix=="TW_ARENA" and entries[1].target=="party1")
        cmd("show")
        assert(message==string.gsub(raw,"|","||") and entries[1].raw==raw)
        for i=1,20 do reply(raw..i) end
        assert(table.getn(entries)==20 and entries[1].raw==raw.."1" and entries[20].raw==raw.."20")
        cmd("off")
        reply(raw)
        assert(entries[20].raw==raw.."20")
        cmd("clear")
        assert(not db.arenaInspectLog and db.sets[1].name=="old")
        date,event,arg2=oldDate,oldEvent,oldArg2
        log("PASS inspect arena diagnostics: opt-in, matched page and target, exact raw, bounded storage, off and clear")
    end
    InspectFrame:Hide()
    assert(paper:IsShown() and not InspectArenaFrame:IsShown())
    InspectFrame:Show()
    log("PASS inspect: mismatch fallback, honor pending, stale talent replies, incoming requests, reopen")
    for i,page in ipairs({InspectHonorFrame,InspectTalentsFrame,InspectArenaFrame}) do
        call(tabs[i+1],"OnClick")
        assert(page:IsVisible() and not paper.dfLayout:IsVisible() and not tracker:IsVisible())
    end
    call(tabs[1],"OnClick")
    call(paper,"OnShow")
    assert(model.zoom==0 and tracker:IsVisible())
    log("PASS inspect: full skin, model controls, header clearance, native clicks, slots, honor, talents and arena")
    GetTime,IsAddOnLoaded=oldTime,oldLoaded
    assert(not helm.dfLevel:IsShown() and tracker.snap.total==1 and tracker.summary.content=="平均装等  —" and tracker.shade:IsShown())
    loaded=true
    call(tracker,"OnUpdate",.3)
    assert(helm.dfLevel:IsShown() and helm.dfLevel.content=="93" and helm.dfLevel.green==.5)
    assert(helm.dfEffect:IsShown() and tracker.snap[1].stone and tracker.snap.average=="93.0")
    assert(helm.dfEffectEdge:IsShown() and helm.dfEffectEdge.texture==.58)
    checkItemUV(helm.dfEffect)
    assert(string.find(tracker.summary.content,"93.0",1,true))
    assert(tracker.snap.score==string.format("%.1f",93*1.3/17*1.355))
    do
        local quality,color=GetInventoryItemQuality,GetItemQualityColor
        local q=3
        function GetInventoryItemQuality(u,id) if GetInventoryItemLink(u,id) then return q end end
        function GetItemQualityColor() return .1,.3,.7 end
        for _,value in ipairs({3,4,2,1}) do
            q=value
            call(paper,"OnShow")
            assert(helm.dfLevelBG:IsVisible() and helm.dfLevelBG.fillAlpha==.82)
            assert(helm.qualityBorder:IsShown()==(value>1) and helm.qualityBorderTex.red==(value>1 and .1 or 1))
            assert(math.abs(helm.dfLevel.red-(value>2 and .568 or .1))<.0001)
            assert(math.abs(helm.dfLevel.blue-(value>2 and .856 or .7))<.0001)
            assert(T:Color(value)==.1 and T.player==self)
        end
        GetInventoryItemQuality,GetItemQualityColor=quality,color
        log("PASS inspect: blue and purple level lift, native quality colours and untouched borders")
    end
    InspectFrame.unit="party2"
    call(paper,"OnShow")
    assert(scene.texture==doll.."scene-orc.tga" and not helm.qualityBorder:IsShown() and main.qualityBorder:IsShown())
    assert(rim.sceneShade==shade and shade.fillAlpha==.6 and model:GetFacing()==0)
    event="PLAYER_TARGET_CHANGED" call(tracker,"OnEvent")
    assert(not helm.dfLevel:IsShown() and not helm.dfLevelBG:IsShown() and main.dfLevel.content=="88")
    checkItemUV(InspectHeadSlotIconTexture,true)
    checkItemUV(InspectMainHandSlotIconTexture)
    assert(tracker.snap.score==string.format("%.1f",88*1.3*2.6836/17*1.355))
    function UnitClass() return "猎人","HUNTER" end
    call(paper,"OnShow")
    for _,part in ipairs(rim.trim) do assert(string.find(part.texture,"classbg-hunter.tga",1,true)) end
    event="INSPECT_READY" call(tracker,"OnEvent")
    assert(tracker.snap.score==string.format("%.1f",88*1.3/17*1.355))
    exists=false
    call(tracker,"OnUpdate",.5)
    assert(not main.dfLevel:IsShown() and tracker.summary.content=="" and not tracker.shade:IsShown() and T.player==self)
    checkItemUV(InspectMainHandSlotIconTexture,true)
    log("PASS inspect: delayed Nampower, unknown ID, stone effect, target swap, hunter weighting and self isolation")
end
