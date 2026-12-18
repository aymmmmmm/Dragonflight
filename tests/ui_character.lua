-- Lua 5.0.3, real TOC and panel factories with simulated 1.12 inventory events.
local log=print
local f=assert(io.open("tests/ui_interaction.lua","r"))
local src=f:read("*a")
f:close()
local frames,call=assert(loadstring(string.sub(src,1,string.find(src,"DFUI.gui.Base=",1,true)-1).."\nreturn frames,call"))()
local E,I=DFUI.Equipment,DFUI.Inventory
local worn,bags,cursor,origin,slot,locked,combat,stall,moves,message={},{},nil,nil,nil,nil,nil,nil,0
local function key(i) return "item:"..i..":0:0:0" end
local function link(k) if k then return "|cffffffff|H"..k.."|h[Item]|h|r" end end
function I:Message(t) message=t end
function UnitAffectingCombat() return combat end
UnitIsDeadOrGhost=noop
function CursorHasItem() return cursor end
CursorHasSpell=noop SpellIsTargeting=noop IsShiftKeyDown=noop IsControlKeyDown=noop IsAltKeyDown=noop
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
function UnitArmor() return 4000,4123 end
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
assert(stats["近战暴击"]=="14.75%" and stats["攻击强度"]==270 and stats["防御技能"]=="309 / 300" and stats["近战技能"]==295)
log("PASS character: damage, defense, attack tooltip, localized bonus parsing, set exclusion")

local function recordAlpha(self,a) self.alpha=a end
local function recordNormal(self,t) self.normal=t end
local function recordPushed(self,t) self.pushed=t end
local createWidget=CreateFrame
function CreateFrame(kind,name,parent)
    local w=createWidget(kind,name,parent)
    function w:CreateTexture(key,layer)
        local t=CreateFrame("Texture",key,self)
        t.layer=layer
        return t
    end
    function w:SetPoint(point,target,relative,x,y)
        self.anchor,self.relativeTo,self.relativePoint,self.x,self.y=point,target,relative,x,y
    end
    function w:SetFrameLevel(v) self.level=v end
    -- 1.12 assigns the initial level once. Raising the parent later does
    -- not raise pre-existing XML children with it.
    w.level=parent and parent:GetFrameLevel()+1 or 1
    function w:GetFrameLevel() return self.level end
    function w:EnableMouse(on) self.mouse=on end
    function w:SetHitRectInsets(l,r,t,b) self.hit={l,r,t,b} end
    function w:SetTexture(t,g,b,a) self.texture,self.fillAlpha=t,a end
    function w:SetAllPoints(target) self.allPoints=target end
    function w:SetDrawLayer(layer) self.layer=layer end
    function w:SetBlendMode(mode) self.blend=mode end
    function w:SetGradientAlpha(axis,r,g,b,a,r2,g2,b2,a2) self.gradient={axis,a,a2} end
    function w:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
    function w:GetTexture() return self.texture end
    function w:SetAlpha(a) self.alpha=a end
    function w:SetStatusBarColor(r,g,b) self.sr,self.sg,self.sb=r,g,b end
    function w:SetHighlightTexture(t) self.highlight=t end
    function w:SetStatusBarTexture(t) self.barTexture=t end
    function w:SetFont(path,size,flags) self.fontSize,self.fontFlags=size,flags end
    function w:EnableMouseWheel(on) self.wheel=on end
    w.SetNormalTexture=recordNormal
    w.SetPushedTexture=recordPushed
    function w:SetTextColor(r,g,b) self.red,self.green,self.blue=r,g,b end
    function w:SetVertexColor(r,g,b,a) self.red,self.green,self.blue,self.tintAlpha=r,g,b,a end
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
UIPanelWindows={CharacterFrame={}}
CharacterFrame:SetWidth(384)
function CharacterModelFrame:SetPosition(x) self.zoom=x end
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
    CreateFrame("Button","ReputationHeader1",ReputationFrame):SetScript("OnClick",function() native.folded=true end)
    CreateFrame("Frame","ReputationBar1AtWarCheck",ReputationBar1)
    CreateFrame("Frame","ReputationDetailFrame",ReputationFrame)
    CreateFrame("Texture","ReputationDetailDivider",ReputationDetailFrame)
    function ReputationDetailDivider:GetObjectType() return "Texture" end
    function ReputationDetailFrame:GetRegions() return ReputationDetailDivider end
    for _,suffix in ipairs({"AtWar","Inactive","MainScreen"}) do
        CreateFrame("CheckButton","ReputationDetail"..suffix.."CheckBox",ReputationDetailFrame)
    end
    CreateFrame("FontString","ReputationDetailFactionDescription",ReputationDetailFrame)
    CreateFrame("FontString","ReputationDetailFactionName",ReputationDetailFrame)
    CreateFrame("Frame","SkillFrameExpandButtonFrame",SkillFrame):SetWidth(54)
    function SkillFrameExpandButtonFrame:DisableDrawLayer(layer) self.disabledLayer=layer end
    CreateFrame("Button","SkillFrameCollapseAllButton",SkillFrameExpandButtonFrame)
    CreateFrame("FontString","SkillRankFrame2SkillRank",SkillFrame)
    bar("SkillRankFrame2",SkillFrame,271)
    CreateFrame("Button","SkillTypeLabel1",SkillFrame)
    local normal=CreateFrame("Texture",nil,SkillTypeLabel1)
    function SkillTypeLabel1:GetNormalTexture() return normal end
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
    desc:SetHeight(200)
    CreateFrame("FontString","SkillDetailCostText",child):SetHeight(16)
    local b=bar("SkillDetailStatusBar",child,211)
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
local init=DFUI.modules.Character.func
setfenv(init,DFUI:GetEnv())
init()
local bg=DFUI_CharacterBg
local pane=DFUI_CharacterSidebar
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
    assert(math.abs(hitStart)<.001 and math.abs(detail.thumb.hit[1]+3.2)<.001)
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
                assert(w.data and w.y==-y and w.nameText.anchor and w.stripe.height==w.height)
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
openCharacter()
assert(pane:IsVisible() and UIPanelWindows.CharacterFrame.width==586)
do
    local first=find(function(w) return w.data and w.data.label=="生命值" and w:IsVisible() end)
    local data=first.data
    call(pane,"OnUpdate",.2)
    assert(first.data==data, "equipment scan caused duplicate first layout")
end
assert(bg.width==540 and bg.height==424 and pane.width==202 and CharacterLevelText.y==-37)
assert(bg.portrait:IsShown() and CharacterFramePortrait.alpha==0)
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
do
    local ammo=CharacterAmmoSlot
    assert(ammo:GetFrameLevel()==CharacterRangedSlot:GetFrameLevel() and ammo.relativeTo==CharacterRangedSlot)
    assert(ammo.x==15 and ammo:GetScript("OnClick")==nativeAmmo)
    assert(CharacterAmmoSlotCooldown:GetFrameLevel()>ammo:GetFrameLevel())
    assert(CharacterRangedSlotCooldown:GetFrameLevel()>CharacterRangedSlot:GetFrameLevel())
    assert(ammo.qualityBorder:IsShown() and ammo.qualityBorder:GetFrameLevel()>ammo:GetFrameLevel())
end
assert(CharacterHeadSlot.qualityBorder:IsShown() and CharacterHeadSlotIconTexture.x==-2)
do
    local head=CharacterHeadSlot
    assert(head.dfLevel:IsShown() and head.dfLevel.content=="37" and head.dfLevel.red==.52)
    assert(math.abs(head.dfLevel.blue-.9376)<.0001 and head.qualityBorderTex.blue==.87)
    assert(head.dfLevelBG:IsShown() and head.dfLevelBG.fillAlpha==.82)
    assert(not CharacterNeckSlot.dfLevel:IsShown() and not CharacterShirtSlot.dfLevel:IsShown())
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
    assert(head.dfEffectEdge:IsShown() and head.dfEffectEdge.texture==1 and head.dfEffect.width==12)
    local left,right=GameTooltip.AddLine,GameTooltip.AddDoubleLine
    local lines={}
    function GameTooltip:AddLine(text) table.insert(lines,text) end
    function GameTooltip:AddDoubleLine(name,level) table.insert(lines,name.." "..level) end
    DFUI.ItemInfo:List({{name="A",level=76,effect="十字军"},{name="B",effect="+6 智力",stone=true}})
    assert(lines[1]=="A 76" and lines[2]=="    附魔  十字军")
    assert(lines[3]=="B 未知" and lines[4]=="    宝石  +6 智力")
    GameTooltip.AddLine,GameTooltip.AddDoubleLine=left,right
    DFUI:TriggerCallback("Character_showItemLevel_changed",false)
    assert(not head.dfEffectEdge:IsShown() and not head.dfEffect:IsShown() and head.qualityBorder:IsShown())
    DFUI:TriggerCallback("Character_showItemLevel_changed",true)
    worn[1]=nil
    call(PaperDollFrame.dfEquipment,"OnEvent","player")
    assert(not head.qualityBorder:IsShown() and not head.dfLevel:IsShown() and not head.dfLevelBG:IsShown() and not head.dfEffect:IsShown())
    worn[1]=old
    GetInventoryItemQuality=original
    call(PaperDollFrame.dfEquipment,"OnEvent","player")
    event=nil
    log("PASS character: quality numbers, independent settings, enchant and empty slot replacement")
end
assert(bg.Tabs[1]:IsVisible() and not bg.Tabs[2]:IsVisible() and bg.Tabs[3]:IsVisible())
local function checkNavigation(page)
    for _,tab in ipairs(bg.Tabs) do
        assert(tab:GetFrameLevel()>page:GetFrameLevel() and tab:GetScript("OnClick"))
    end
end
for _,page in ipairs({PaperDollFrame,PetPaperDollFrame,ReputationFrame,SkillFrame,HonorFrame}) do
    checkNavigation(page)
end
pet=true
event="PET_UI_UPDATE"
call(bg,"OnEvent")
assert(bg.Tabs[2]:IsVisible())
call(bg.Tabs[4],"OnClick")
assert(visited=="SkillFrame" and not pane:IsVisible() and bg.Tabs[1]:IsVisible())
assert(not playerScene:IsVisible())
do
    assert(not SkillFrameExpandButtonFrame.disabledLayer and SkillFrameExpandButtonFrame._dfSelState==false)
    assert(SkillListScrollFrame.width==300 and SkillRankFrame2.width==260)
    assert(SkillRankFrame2Border:IsShown() and SkillRankFrame2Border.width==270)
    assert(SkillListScrollFrame.mouse==false and SkillTypeLabel1:GetFrameLevel()>SkillListScrollFrame:GetFrameLevel())
    assert(SkillListScrollFrame:GetFrameLevel()>SkillFrame:GetFrameLevel())
    assert(SkillRankFrame2Border:GetFrameLevel()>SkillRankFrame2:GetFrameLevel())
    assert(SkillRankFrame2:GetFrameLevel()>SkillListScrollFrame:GetFrameLevel())
    call(SkillRankFrame2Border,"OnClick")
    local bar=SkillRankFrame2
    assert(native.clicks==1 and string.find(bar.barTexture,"character\\barfill-mid.tga",1,true))
    assert(string.find(SkillRankFrame2Border.normal,"skills-barborder.tga",1,true))
    assert(string.find(SkillRankFrame2Border.highlight,"skills-barborderhighlight.tga",1,true))
    assert(bar.sr==.62 and bar.sg==.62 and bar.sb==.62 and SkillRankFrame2SkillRank.x==-7)
    assert(SkillFrameExpandButtonFrame.x==60 and SkillFrameExpandButtonFrame.y==-35)
    assert(SkillTypeLabel1.x==3 and SkillTypeLabel1.y==-21 and SkillTypeLabel1.dfHeader)
    for _,v in ipairs({0,1,270,2999,3000,1}) do
        bar:SetValue(v)
        SkillFrame_UpdateSkills()
        assert(bar:GetValue()==v and bar.width==260)
    end
    call(SkillRankFrame2Border,"OnMouseWheel",-2)
    assert(native.skillOffset==2 and bar.sr==.22 and bar.sg==.48 and bar.sb==.72)
    call(SkillTypeLabel1,"OnMouseWheel",2)
    assert(native.skillOffset==0 and SkillListScrollFrameScrollChildFrame.height==220+8*15)
    assert(SkillDetailStatusBarUnlearnButton:GetScript("OnClick")==native.confirm)
    local detail,child=SkillDetailScrollFrame,SkillDetailScrollChildFrame
    assert(child:IsShown() and SkillDetailDescriptionText.parent==child and child.height==262)
    assert(SkillDetailDescriptionText.content=="|cffff0000warning|r")
    assert(SkillDetailStatusBar.sr==nil and SkillDetailStatusBar.barTexture==bar.barTexture)
    call(detail,"OnMouseWheel",-1)
    assert(detail.scroll==24)
    nativeDragDetail(1)
    assert(detail.scroll==158 and SkillDetailScrollFrameScrollBar.value==158)
    SkillDetailCostText:Hide()
    SkillFrame_UpdateSkills()
    assert(detail.scroll==132 and SkillDetailStatusBar.sr==.62)
    native.selection=4
    SkillFrame_UpdateSkills()
    assert(SkillDetailStatusBar.sr==.22 and SkillDetailStatusBar.sg==.48 and SkillDetailStatusBar.sb==.72)
    assert(detail.scroll==0)
    SkillDetailDescriptionText:SetHeight(25)
    SkillFrame_UpdateSkills()
    assert(child.height==104)
    do
        local original=GetSkillLineInfo
        local cap=300
        function GetSkillLineInfo(index)
            if index==4 then return "Mining",nil,nil,cap,0,0,300 end
            return original(index)
        end
        native.selection=4
        local text=CreateFrame("FontString","SkillDetailStatusBarSkillRank",SkillDetailStatusBar)
        call(SkillRankFrame2Border,"OnMouseWheel",-2)
        assert(bar.dfMax:IsShown() and SkillRankFrame2SkillRank.red==.66)
        assert(text.content==(GetLocale()=="zhCN" and "已达上限" or "Max"))
        cap=279
        SkillFrame_UpdateSkills()
        assert(not bar.dfMax:IsShown() and string.find(text.content,"21"))
        GetSkillLineInfo=original
        call(SkillTypeLabel1,"OnMouseWheel",2)
    end
    SkillDetailCostText:Show()
    native.selection=0
    SkillFrame_UpdateSkills()
    assert(not SkillDetailCostText:IsShown() and detail.scroll==0)
    local prompt=find(function(w) return w.content=="选择一项技能查看详情" or w.content=="Select a skill to view details" end)
    assert(prompt:IsShown())
    native.selection=2
    SkillFrame_UpdateSkills()
    assert(not prompt:IsShown())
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
    assert(ReputationListScrollFrame.width==303 and ReputationBar1.y==-10)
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
        assert(b:GetValue()==v and b.width==101 and b.barTexture==SkillRankFrame2.barTexture)
        assert(math.abs(b.sr-.08979)<.00001 and math.abs(b.sg-.43419)<.00001 and math.abs(b.sb-.14719)<.00001)
    end
    assert(ReputationListScrollFrame.mouse==false and b:GetFrameLevel()>ReputationListScrollFrame:GetFrameLevel())
    assert(ReputationBar1ReputationBarLeft.x==b.hit[1] and ReputationBar1ReputationBarLeft.width==165)
    assert(ReputationBar1ReputationBarRight.x==62 and ReputationBar1ReputationBarRight.width==42)
    assert(ReputationBar1FactionName.x==-155 and ReputationHeader1.width==291)
    assert(b.dfLeft.width==62 and b.dfRight.width==42 and b.height==13)
    assert(ReputationBar1Highlight1.width==255 and ReputationBar1Highlight2.width==17)
    assert(ReputationDetailFrame.width==212 and ReputationDetailFrame.y==-28)
    for _,bar in ipairs({b,SkillRankFrame2,SkillDetailStatusBar}) do
        local shade=find(function(w) return w.allPoints==bar and w.gradient end)
        assert(shade.gradient[1]=="VERTICAL" and shade.gradient[2]==.14 and shade.gradient[3]==0)
    end
    local dialog,rim,inset=ReputationDetailFrame,DFUI_ReputationDetailBorder,DFUI_ReputationDetailInset
    local rock=find(function(w) return w.allPoints==dialog and w.texture and string.find(w.texture,"UI-Background-Rock.blp",1,true) end)
    local paper=find(function(w) return w.texture and string.find(w.texture,"questlog_right_bg.blp",1,true) end)
    assert(rock.red==.55 and rock.green==.55 and rock.blue==.55 and not ReputationDetailDivider:IsShown())
    assert(paper.layer=="BORDER" and paper.x==-8 and paper.y==68)
    assert(inset.parent==dialog and inset:IsVisible() and not inset.bg:IsShown())
    assert(rim.parent==dialog and rim.corners.tl.width==30 and rim.edges.right.width==30)
    assert(ReputationDetailFactionName.green==.15 and ReputationDetailFactionDescription.blue==.05)
    local oldSelect,oldInfo=GetSelectedFaction,GetFactionInfo
    function GetSelectedFaction() return 1 end
    function GetFactionInfo() return "Test","",6,3000,6000,4800 end
    b:SetValue(1800)
    b.standingText="Test"
    ReputationFrame_Update()
    assert(dialog.dfProgress:IsShown() and dialog.dfProgress.content=="1800 / 3000")
    b.tooltip="1800 / 3000"
    call(b,"OnEnter")
    ReputationFrame_Update()
    assert(ReputationBar1FactionStanding.content==b.tooltip)
    call(b,"OnLeave")
    assert(b.dfSelected:IsShown() and ReputationBar1FactionStanding.content=="Test · 60%")
    function GetFactionInfo() return "Test","",8,42000,42000,42000 end
    ReputationFrame_Update()
    assert(not dialog.dfProgress:IsShown())
    GetSelectedFaction,GetFactionInfo=oldSelect,oldInfo
    local close=find(function(w) return w.parent==dialog and w.currentType=="close" end)
    above(close,rim)
    ReputationBar1Check:Show()
    ReputationBar1AtWarCheck:Show()
    ReputationFrame_Update()
    call(ReputationBar1AtWarCheck,"OnMouseUp")
    assert(native.chosen==1)
    assert(b.dfWatch:IsShown() and not b.dfSelected:IsShown())
    assert(ReputationBar1FactionName.width==ReputationBar1Check.x and ReputationBar1Check.x<=92)
    ReputationBar1Check:Hide()
    ReputationBar1AtWarCheck:Hide()
    ReputationFrame_Update()
    assert(ReputationBar1FactionName.width==152 and not b.dfWatch:IsShown())
    local controls=ReputationListScrollFrame.controls
    for i,w in ipairs({ReputationFrame,ReputationHeader1,b,ReputationBar1AtWarCheck,ReputationListScrollFrame}) do
        assert(w.wheel and w:GetScript("OnMouseWheel"))
        call(w,"OnMouseWheel",-1)
        assert(native.repOffset==i and b.id==i+1 and ReputationListScrollFrameScrollBar.value==i*26)
        assert(math.abs(b.sr-.684618)<.00001 and math.abs(b.sg-.569818)<.00001 and math.abs(b.sb-.168018)<.00001)
    end
    assert(ReputationListScrollFrameScrollChildFrame.height==347+10*26)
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
    ReputationDetailFactionDescription:SetHeight(241)
    call(ReputationListScrollFrame,"OnMouseWheel",-100)
    assert(ReputationListScrollFrame.offset==10)
    native.factions=7
    ReputationFrame_Update()
    assert(native.repOffset==0 and ReputationDetailFrame.height>=241+110)
    assert(rim:IsVisible() and inset:IsVisible() and paper.y==68)
    ReputationDetailFactionDescription:SetHeight(13)
    ReputationFrame_Update()
    assert(ReputationDetailFrame.height==203)
    call(close,"OnClick")
    assert(not dialog:IsShown() and not rim:IsVisible() and not inset:IsVisible())
    dialog:Show()
    assert(rim:IsVisible() and inset:IsVisible())
    log("PASS reputation: tab, hotkey, frame levels, header, native progress, recycled row and war marker clicks, detail sizing")
end
do
    call(bg.Tabs[5],"OnClick")
    local arena=button("竞技场")
    assert(not arena:IsVisible() and HonorFrame:IsVisible())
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
    assert(string.find(ArenaFrameDetailsFrameTitle.content,"Eagles") and label.content==(GetLocale()=="zhCN" and "队长" or "Leader"))
    captain:Hide()
    kick:Show()
    call(ArenaFrame,"OnEvent","TW_ARENA")
    assert(label.content==(GetLocale()=="zhCN" and "移除" or "Remove") and kick:GetScript("OnClick")==nativeRotate)
    kick:Hide()
    call(ArenaFrame,"OnEvent","TW_ARENA")
    assert(label.content=="")
    assert(string.find(ArenaFrameTeam3Text.content,"5v5") and string.find(ArenaFrameTeam3Text.content,GetLocale()=="zhCN" and "未加入" or "No team"))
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
assert(find(function(w) return w.data and w.data.label=="生命值" and w:IsVisible() end))
pet=false
call(bg,"OnEvent")
event=nil
local doll=DFUI:GetInfoOrCons("tex").."character\\doll-"
local function texture(name)
    return find(function(w) return w.texture==doll..name..".tga" end)
end
assert(texture("left").width==49 and texture("right").width==50 and texture("bottom").height==53)
assert(texture("scene-human")==playerScene and playerScene:IsVisible())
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
    "scene-scourge","scene-goblin","scene-bloodelf"}) do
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
    local visible=false
    for i=22,string.len(bytes),4 do
        if string.byte(bytes,i)>0 then visible=true break end
    end
    assert(visible,name)
end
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
log("PASS character: class scrollwork, ammo and cooldown layers, five neutral controls after release, leave and hide")
assert(button("向左旋转"):GetScript("OnClick")==nativeRotate and button("向右旋转"):GetScript("OnClick")==nativeRotate)
assert(button("属性").bg.texture==doll.."tabactive.tga" and button("装备管理器").mask:IsShown())
do
    local tab=button("属性")
    assert(tab.classIcon:IsShown() and tab.classIcon.texture==DFUI:GetInfoOrCons("tex").."ui\\UI-Classes-Circles.tga")
    assert(tab.classIcon.uv[1]==.25 and tab.classIcon.uv[2]==.49609375)
    assert(tab.icon.width==29 and tab.icon.height==31 and tab.icon.x==1 and tab.icon.y==0)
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
    assert(tab.icon.uv[1]==.109375 and tab.icon.uv[4]==.90625)
    tab.icon:SetTexture(nil)
    call(tab,"OnShow")
    assert(tab.icon.texture=="player portrait" and portraitUpdates==n+2)
    event=nil
    local score=find(function(w) return w.data and w.data.label=="权重评分" end)
    local previous=GameTooltip.AddLine
    local description
    function GameTooltip:AddLine(line) description=line end
    call(score,"OnEnter")
    GameTooltip.AddLine=previous
    assert(description and string.find(description,"品质") and not string.find(description,"S_ItemTip",1,true))
    log("PASS character: stats tab fallback, delayed portrait, reopen, player-only updates and score tooltip")
end
assert(button("称号").icon.texture==doll.."titles.tga" and not PaperDollFrameTitlesDropdown:IsVisible())
local group=find(function(w) return w.data and w.data.label=="综合" end)
assert(group.stripe.texture==doll.."title.tga" and group.height==40 and group.hover.alpha==0)
assert(group.stripe.height==40 and group.stripe.width==group.width)
assert(button("属性").width==33 and button("装备管理器").height==35)
local health=find(function(w) return w.data and w.data.label=="生命值" end)
assert(health.stripe.texture==doll.."line.tga" and health.hover.alpha>0 and health.height==15 and health.stripe.alpha==0)
local power=find(function(w) return w.data and w.data.label=="怒气" end)
assert(power.stripe.width==157 and power.stripe.alpha==.3)
assert(health:IsVisible() and tonumber(health.valueText.content)==3456,
    "character opened with a hidden or empty stats list")
call(CharacterModelFrame,"OnMouseWheel",1)
assert(CharacterModelFrame.zoom>0)
call(button("复位"),"OnClick")
assert(CharacterModelFrame.zoom==0)
local list=group.parent
local function checkSidebarSpacing()
    local bar=find(function(w) return w.relativeTo==list and rawget(w,"UpdateThumb") end)
    assert(bar.relativePoint=="BOTTOMRIGHT" and bar.x-bar.width>=3, "scrollbar overlaps sidebar rows")
    assert(bar.thumb.width==8 and bar.thumb.hit[1]==-4 and bar.thumb.hit[2]==-4)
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
    local heading,level,score=visible("装等"),visible("平均装等"),visible("权重评分")
    assert(heading.y==0 and level.y==-40 and score.y==-55 and group.y==-70)
    assert(heading.stripe.texture==group.stripe.texture and heading.nameText.fontSize==group.nameText.fontSize)
    call(heading,"OnClick","LeftButton")
    assert(heading.fold.uv[3]==0 and heading.fold:IsShown() and not visible("平均装等") and not visible("权重评分"))
    assert(visible("综合").y==-40 and visible("生命值"))
    call(heading,"OnClick","LeftButton")
    assert(heading.fold.uv[3]==1 and heading.fold:IsShown() and visible("平均装等")==level and visible("权重评分")==score)
    assert(group.nameText.fontSize==14 and health.nameText.fontSize==12 and health.valueText.fontSize==12)
    for _,r in ipairs({level,score}) do
        assert(r.height==health.height and r.stripe.texture==health.stripe.texture)
        for _,key in ipairs({"nameText","valueText"}) do
            local text,ref=r[key],health[key]
            assert(text.fontSize==ref.fontSize and text.fontFlags==ref.fontFlags)
            assert(text.anchor==ref.anchor and text.x==ref.x and text.y==ref.y)
            if key=="nameText" then assert(text.red==.91 and text.green==.87 and ref.green==.87) end
        end
    end
    assert(level.stripe.alpha==health.stripe.alpha and score.stripe.alpha==power.stripe.alpha)
    assert(not visible("装备评分"))
    local player=DFUI.ItemInfo.player
    DFUI.ItemInfo.player={count=16,total=16,average="64.1",score="58.5"}
    call(pane,"OnShow")
    assert(level.valueText.content=="64.1" and score.valueText.content=="58.5")
    assert(level.valueText.green==.94 and score.valueText.green==1 and group.nameText.green==.85)
    DFUI.ItemInfo.player={count=15,total=16,average="64.1"}
    call(pane,"OnShow")
    assert(level.valueText.content=="64.1 · 15/16" and score.valueText.content=="—")
    assert(level.valueText.green==.81 and score.valueText.red==.71)
    assert(string.find(DFUI.ItemInfo:LevelText(level.data.gear,true),"已识别 15/16"))
    assert(string.find(DFUI.ItemInfo:LevelText({count=1,total=1,average="65.0"},true),"评分|r —",1,true))
    assert(string.find(score.data.detail,"尚未获取"))
    DFUI.ItemInfo.player={count=0,total=0}
    call(pane,"OnShow")
    assert(not visible("装等") and not visible("平均装等") and not visible("权重评分") and visible("综合").y==0)
    checkSidebarSpacing()
    DFUI.ItemInfo.player=player
    E.onLevels()
    call(pane,"OnUpdate",.2)
    assert(visible("装等").y==0 and visible("综合").y==-70)
    assert(score:IsVisible() and score.valueText.content==(player.score or "—"))
    checkSidebarSpacing()
    log("PASS stats: cold layout, delayed item levels, stripe bounds and scrollbar clearance")
    call(list,"OnMouseWheel",-1)
    assert(not visible("装等") and not visible("平均装等") and visible("权重评分").y==0 and visible("综合").y==-15)
    drag(0)
    call(group,"OnClick","LeftButton")
    assert(E.db.statGroups.general and not visible("生命值") and visible("权重评分") and visible("平均装等"))
    call(pane,"OnShow")
    assert(not visible("生命值") and group.fold.uv[3]==0)
    call(group,"OnClick","LeftButton")
    assert(visible("生命值") and not E.db.statGroups.general)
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
    log("PASS stats: matching level and weighted score rows, persistent group toggle, missing tooltip, recovery and retry bound")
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
    local v=update("UNIT_INVENTORY_CHANGED")
    assert(v["通用法伤"]==117 and v["治疗加成"]==117 and v["法术命中"]=="3%" and v["近战命中"]=="2%")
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
    assert(string.find(detail["通用法伤"],"增益 165") and string.find(detail["火焰法伤"],"火焰专属 80"))
    buffs={{"Greater Arcane Elixir","Magical damage dealt by spells and abilities is increased by up to 35."},
        {"Power","Spell damage increased by up to 100.\nHealing increased by up to 190."}}
    v=update("PLAYER_DAMAGE_DONE_MODS")
    assert(v["通用法伤"]==252 and v["治疗加成"]==307 and v["火焰法伤"]==292)
    buffs={}
    v=update("PLAYER_AURAS_CHANGED")
    assert(v["通用法伤"]==117 and v["治疗加成"]==117 and v["法术命中"]=="3%" and tip.scans==scans)
    talents={{"元素精准",3},{"Arcane Focus",2}}
    v,detail=update("CHARACTER_POINTS_CHANGED")
    assert(v["法术命中"]=="3%" and string.find(detail["法术命中"],"火焰法术额外降低抵抗几率 6%%"))
    talents={{"精神指引",5}}
    v=update("SPELLS_CHANGED")
    assert(v["通用法伤"]==123 and v["治疗加成"]==123)
    function UnitStat(_,id) return 20,80,60,0 end
    v=update("UNIT_STATS")
    assert(v["通用法伤"]==137 and v["治疗加成"]==137 and tip.scans==scans)
    talents={}
    update("CHARACTER_POINTS_CHANGED")
    gear[16]={"法杖","卓越巫师之油（10分钟）","Equip: Increases the damage you do with Frost spells and attacks by 4."}
    v=update("UNIT_INVENTORY_CHANGED")
    assert(v["通用法伤"]==117 and v["治疗加成"]==117 and v["冰霜法伤"]==130)
    worn[16]=nil
    v=update("UNIT_INVENTORY_CHANGED")
    assert(v["通用法伤"]==51 and v["治疗加成"]==51)
    worn,tip.SetInventoryItem,UnitStat=oldWorn,oldScan,oldStat
    GetPlayerBuff,GetNumTalentTabs,GetNumTalents,GetTalentInfo=oldBuff,oldTabs,oldTalents,oldTalentInfo
    tip.SetPlayerBuff=nil
    call(pane,"OnShow")
    log("PASS stats: six schools, active sets, enchants, oil, aura gain/loss, talents and live spirit")
end
assert(string.find(list.parent.bg.texture,"classbg-mage.tga",1,true) and not list.topShadow:IsShown() and list.bottomShadow:IsShown())
local seen={}
for step=0,100 do
    drag(step/100)
    checkSidebarSpacing()
    for _,w in ipairs(frames) do
        if w.parent==list and w.data and w:IsVisible() then
            seen[w.data.label]=true
        end
    end
end
for _,d in ipairs(E:Stats()) do assert(seen[d.label],d.label) end
drag(0)
call(list,"OnMouseWheel",-100)
local row=find(function(w) return w.data and w.data.label=="奥术抗性" end)
assert(row:IsVisible() and list.topShadow:IsShown() and not list.bottomShadow:IsShown())
drag(0)
assert(group.data.label=="综合" and (not row:IsVisible() or row.data.label~="奥术抗性"))
drag(1)
assert(row.data.label=="奥术抗性")
local toggle=find(function(w) return w.currentType=="minimize" end)
assert(toggle.anchor=="CENTER" and toggle.relativeTo==CharacterHandsSlot and toggle.relativePoint=="TOP")
assert(toggle.x==0 and CharacterHandsSlot.y+toggle.y==CharacterLevelText.y)
call(toggle,"OnClick")
assert(E.db.collapsed and not row:IsVisible() and not UIPanelWindows.CharacterFrame.width)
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
dofile("tests/panel_matrix.lua")(log,"character",function(w,h)
    call(pane,"OnUpdate",.3)
    assert(bg.width==540 and bg.width<=w and bg.height+30<=h)
    assert(pane:IsVisible() and pane.width<=bg.width)
    checkSidebarSpacing()
end)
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
assert(PaperDollFrameTitlesDropdown:IsVisible() and not health:IsVisible())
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
assert(not PaperDollFrameTitlesDropdown:IsVisible() and current.selection:IsShown() and not nextTitle.selection:IsShown())
assert(current.check:IsShown() and current.check.relativeTo==current.valueText)
call(nextTitle,"OnEnter")
assert(nextTitle.valueText.content=="可切换" and not nextTitle.check:IsShown())
call(nextTitle,"OnLeave")
assert(nextTitle.valueText.content=="")
call(current,"OnClick","LeftButton")
assert(not chosen)
call(nextTitle,"OnClick","LeftButton")
assert(chosen=="12" and not nextTitle.selection:IsShown())
titleEvent("TWT_TITLES","TW_AVAILABLE_TITLES:0:0 11:0 12:1")
assert(nextTitle.selection:IsShown() and not current.selection:IsShown())
assert(nextTitle.accent:IsShown() and not current.accent:IsShown() and nextTitle.valueText.red==.48)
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
drag(1)
assert(find(function(w) return w.data and w.data.titleID=="20" and w:IsVisible() end))
checkSidebarSpacing()
click("装备管理器")
checkSidebarSpacing()
assert(button("属性").mask:IsShown() and not button("装备管理器").mask:IsShown())
assert(not list.topShadow:IsShown() and not list.bottomShadow:IsShown())
log("PASS character: CommonIcons controls, three masked tabs, native titles and acknowledgement, stats and shadows")
do
    local sets,id=E.db.sets,E.db.lastID
    local note=find(function(w) return w.content=="双击穿戴  ·  右键编辑" end)
    E.db.sets={}
    E.onChanged()
    update()
    local empty=find(function(w) return w.heading and w.heading.content=="尚未保存套装" end)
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
    bags={}
    local arrow=find(function(w) return w.slotID==1 end)
    call(arrow,"OnClick")
    assert(not empty:IsVisible() and find(function(w) return w.data and w.data.label=="卸下当前装备" end):IsVisible())
    worn[1]=nil
    event="UNIT_INVENTORY_CHANGED"
    call(pane,"OnEvent","player")
    update()
    assert(empty:IsVisible() and empty.heading.content=="背包内没有同部位装备" and button("返回套装"):IsVisible())
    E.job={}
    E.onChanged()
    assert(not empty:IsVisible() and note:IsVisible() and note.content=="正在换装…")
    E.job=nil
    bags,worn[1]=priorBags,head
    E.onChanged()
    update()
    assert(not empty:IsVisible() and not note:IsShown())
    click("返回套装")
    assert(empty:IsVisible() and empty.heading.content=="尚未保存套装")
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
assert(marker(11):IsVisible() and marker(12):IsVisible())
call(r,"OnDoubleClick","LeftButton")
update()
assert(E:Status(rings)==2 and r.check:IsVisible() and button("穿戴").dfDisabled)
local arrow=find(function(w) return w.slotID==1 end)
assert(arrow:IsVisible())
call(arrow,"OnClick")
assert(worn[1]==key(1) and bags[1]==key(4))
local choice=find(function(w) return w.data and w.data.choice and w.data.item==key(4) end)
call(choice,"OnClick","LeftButton")
update()
assert(worn[1]==key(4) and not E.job)
click("返回套装")
click("+ 新建套装")
click("全不选")
call(marker(11),"OnClick")
click("取消")
assert(table.getn(E.db.sets)==2)
click("+ 新建套装")
local input=find(function(w) return w.kind=="EditBox" end)
assert(input:IsVisible() and not r:IsVisible() and not button("穿戴"):IsVisible())
assert(marker(1):IsVisible())
input:SetText("new")
local firstIcon=find(function(w) return w.iconIndex==1 end)
click("下页")
assert(firstIcon.iconIndex==31)
call(firstIcon,"OnClick")
click("确定")
local third=E.db.sets[3]
assert(third.name=="new" and third.icon==31 and third.items[4]==nil and third.items[19]==nil)
assert(third.items[1]==key(4) and third.items[5]==false)
local original=third.items
worn[1],bags[1]=bags[1],worn[1]
call(setRow(third).edit,"OnClick","LeftButton")
assert(not marker(1):IsVisible())
input:SetText("changed")
click("上页")
call(firstIcon,"OnClick")
click("确定")
assert(third.name=="changed" and third.icon==1 and third.items==original and third.items[1]==key(4))
call(marker(5),"OnClick")
click("保存")
assert(third.items==original)
call(setRow(rings),"OnClick","LeftButton")
popup.OnAccept()
assert(third.items==original and rings.items[1]==nil)
call(setRow(third),"OnClick","LeftButton")
call(marker(5),"OnClick")
click("保存")
popup.OnAccept()
assert(third.items[1]==key(1) and third.items[5]==nil and third.icon==1)
worn[1],bags[1]=bags[1],nil
call(setRow(third),"OnClick","LeftButton")
assert(setRow(third).data.lost==1 and button("穿戴").dfDisabled)
assert(setRow(third).nameText.green==.82 and setRow(third).valueText.content=="缺少 1 件")
assert(setRow(third).valueText.green==.46 and not setRow(third).check:IsShown())
bags[1]=key(1)
event="BAG_UPDATE" call(pane,"OnEvent",0) update()
assert(not button("穿戴").dfDisabled)
assert(setRow(third).valueText.green==1 and setRow(third).valueText.red==1)
click("穿戴")
update()
assert(worn[1]==key(1))
assert(setRow(third).check:IsShown() and setRow(third).valueText.red==.48)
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
assert(not arrow:IsShown() and not marker(1):IsVisible())
drag(0)
assert(health:IsVisible() and not button("+ 新建套装"):IsVisible())
CharacterFrame:Hide()
call(PaperDollFrame,"OnHide")
assert(not playerScene:IsVisible())
assert(bg.x==-32 and bg.y==75 and not UIPanelWindows.CharacterFrame.width and not health:IsVisible())
assert(bg.Tabs[1]:IsShown() and not bg.Tabs[2]:IsShown())
openCharacter()
assert(health:IsVisible() and playerScene:IsVisible())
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
    CreateFrame("Frame","InspectLevelText",paper)
    local model=CreateFrame("Frame","InspectModelFrame",paper)
    function model:SetPosition(x) self.zoom=x end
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
        TWTalentFrameBackgroundTopLeft:SetTexture("Interface\\TalentFrame\\MageFire-TopLeft")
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
    setup()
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
    assert(rotate.width==22 and rotate.icon.texture==doll.."rotateleft.tga" and rotate:GetScript("OnClick")==nativeRotate)
    assert(helm:GetScript("OnClick")==inspectClick and helm.width==37 and helm.x==8)
    assert(InspectWristSlot.y==-353 and InspectHandsSlot.x==-8 and main.x==-42 and main.y==16)
    assert(InspectHeadSlotIconTexture.x==-2 and helm.qualityBorder:IsShown())
    local scene=texture("scene-bloodelf")
    assert(scene==checkScene(model,paper,DFUI_InspectBg))
    call(model,"OnMouseWheel",1)
    assert(model.zoom>0 and CharacterModelFrame.zoom==0)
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
    assert(string.find(waiting.content,GetLocale()=="zhCN" and "姓名不符" or "did not match",1,true))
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
        SendAddonMessage=send
        function CanInspect() return not block end
        local function timeout(cn,en)
            clock=clock+9
            call(status,"OnUpdate")
            assert(not status:GetScript("OnUpdate") and not status.CHAT_MSG_ADDON)
            assert(string.find(waiting.content,GetLocale()=="zhCN" and cn or en,1,true),waiting.content)
        end
        diagnose="noRequest"
        call(tabs[3],"OnClick")
        timeout("未检测到天赋请求","No talent request")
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
                assert(string.find(waiting.content,GetLocale()=="zhCN" and "回包 2" or "Packets 2",1,true))
            else
                timeout("未收到天赋回包","no talent replies")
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
            assert(helm.qualityBorder:IsShown()==(value>1) and helm.qualityBorderTex.red==.1)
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
    event="PLAYER_TARGET_CHANGED" call(tracker,"OnEvent")
    assert(not helm.dfLevel:IsShown() and not helm.dfLevelBG:IsShown() and main.dfLevel.content=="88")
    assert(tracker.snap.score==string.format("%.1f",88*1.3*2.6836/17*1.355))
    function UnitClass() return "猎人","HUNTER" end
    call(paper,"OnShow")
    for _,part in ipairs(rim.trim) do assert(string.find(part.texture,"classbg-hunter.tga",1,true)) end
    event="INSPECT_READY" call(tracker,"OnEvent")
    assert(tracker.snap.score==string.format("%.1f",88*1.3/17*1.355))
    exists=false
    call(tracker,"OnUpdate",.5)
    assert(not main.dfLevel:IsShown() and tracker.summary.content=="" and not tracker.shade:IsShown() and T.player==self)
    log("PASS inspect: delayed Nampower, unknown ID, stone effect, target swap, hunter weighting and self isolation")
end
