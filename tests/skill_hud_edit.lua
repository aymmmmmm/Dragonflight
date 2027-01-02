local log=print
DFUI_TEST_HUD_SETTINGS=true
local E,I,parts,find,fire,click,screen=dofile("tests/ui_hud_parts.lua")
DFUI_TEST_HUD_SETTINGS=nil
local A=assert(DFUI.SkillAlerts)
A.db=A:Defaults()
A.db.enabled=true
A:Reset()
-- Exercise the HUD atlas branch even on the texture-free Lua fixture.
local probe,art=DFUI.TrySetTexture,E.SelectionArt
function DFUI.TrySetTexture(tex,path)
    if string.find(path,"editmodeui",1,true) then return true end
    return probe(tex,path)
end
function E:SelectionArt(box,on,highlight)
    box.testSelected=on and true or false
    return art(self,box,on,highlight)
end
I.skills.SelectionArt=E.SelectionArt
-- Enter through the HUD while the advanced preview checkbox is hidden.
local function direct(w,h,scale)
    screen(w,h,scale)
    local width,height=UIParent.GetWidth,UIParent.GetHeight
    function UIParent:GetWidth() return w/self:GetEffectiveScale() end
    function UIParent:GetHeight() return h/self:GetEffectiveScale() end
    local create=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local frame=create(kind,name,parent,template)
        function frame:EnableMouseWheel(on) self.wheelEnabled=on end
        -- The settings fixture overrides Show/Hide but not native IsVisible.
        function frame:IsVisible() return self:IsShown() end
        return frame
    end
    if not I.skills.view then
        A:Move(true)
        assert(I.mode==I.skills and not E.items and not E.view)
        assert(A.done:IsShown() and table.getn(I.skills.items)==4)
        click(A.done.controls.size.plus)
        local eventBefore=event
        event="PLAYER_REGEN_DISABLED" fire(I.root,"OnEvent") event=eventBefore
        assert(not I.mode and not A.moving and not A.hudOwner and A.db.groups[1].size==50)
    end
    I:Open("editor")
    CreateFrame=create
    assert(I.mode==E and E.simpleView and not E.skillCheck:IsShown())
    local old,combat,cursor=arg1,UnitAffectingCombat,GetCursorPosition
    local row=A.groups[2]
    function row:EnableMouse(v) self.mouse=v end
    local hit=E.skillRows[2].box
    assert(hit.parent==E.view and hit.item.f==row and hit:IsShown() and not row.shade:IsShown())
    assert(hit.selection:IsShown() and not hit.testSelected)
    arg1="RightButton" fire(hit,"OnMouseDown")
    arg1="LeftButton" UnitAffectingCombat=function() return true end
    fire(hit,"OnMouseDown")
    UnitAffectingCombat=combat
    assert(not E.drag and not E.selected)
    E:Preview(true) assert(not hit:IsShown()) E:Preview(false)
    local add,lines=GameTooltip.AddLine,{}
    function GameTooltip:AddLine(text) table.insert(lines,text) end
    for _,i in ipairs({2,3,4,1}) do
        local a=E.skillRows[i]
        local r,box=a.f,a.box
        assert(E.byId[a.id]==a and box.item==a and box.caption.allPointsTarget==r.caption)
        local size=A.db.groups[i].size
        local width,height=r:GetWidth(),r:GetHeight()
        assert(width==(i==4 and 220 or 155),"default empty group "..i)
        for _,target in ipairs({box,box.caption}) do
            assert(target.wheelEnabled)
            lines={}
            fire(target,"OnEnter")
            assert(E.hovered==a and GameTooltip:IsOwned(target) and GameTooltip:GetText()==A.L.groups[i])
            assert(lines[1]==A.L.size.."  "..size and lines[2]==A.L.hudHint and A.L.hudHint)
            arg1="LeftButton" fire(target,"OnMouseDown")
            assert(E.drag and E.drag.a==a and E.selected==a)
            assert(box.selection:IsShown() and box.testSelected)
            fire(target,"OnMouseUp")
            assert(not E.drag and E.quick:IsShown() and E.grip:IsShown() and not A.moving)
            local center,bottom=a.x+a.w/2,a.y+a.h
            arg1=1 fire(target,"OnMouseWheel")
            assert(E.skillDraft and E.skillDraft[i].size==size+2 and A.db.groups[i].size==size,"wheel "..i)
            assert(r:GetHeight()>height and box:GetHeight()==r:GetHeight())
            local wider=r:GetWidth()
            assert(wider>width and box:GetWidth()==wider,"wheel width "..i.." "..width.." -> "..wider)
            assert(math.abs(a.x+a.w/2-center)<.01 and math.abs(a.y+a.h-bottom)<.01,"bottom anchor "..i)
            E:Undo() assert(a.value==size and r:GetWidth()==width)
            E:Undo(true) assert(a.value==size+2 and r:GetWidth()==wider)
            arg1=-1 fire(target,"OnMouseWheel")
            assert(a.value==size and r:GetHeight()==height and r:GetWidth()==width)
            fire(target,"OnLeave")
            assert(not E.hovered and not GameTooltip:IsShown())
        end
    end
    GameTooltip.AddLine=add
    E:RevertMoves()
    assert(not E.skillDraft and row:GetHeight()==30)
    local x=0
    function GetCursorPosition() return x,0 end
    arg1="LeftButton" fire(hit,"OnMouseDown")
    assert(E.drag and E.drag.a==E.skillRows[2])
    local target=false
    for _,v in ipairs(E.drag.targets) do if v==E.skillRows[1] then target=true end end
    assert(target)
    local snap=E.SnapRect
    local calls=0
    function E:SnapRect(s,x,y) calls=calls+1 return snap(self,s,x,y) end
    E.snap,E.dist,E.gridSnap=true,7,false
    -- Isolate the screen magnet after verifying the real neighbour list.
    E.drag.targets={}
    x=4*E.pixel/E.cursor E:Drag()
    assert(calls==1 and E.drag.moved and E.skillDraft[2].moved and not A.db.groups[2].moved)
    assert(E.gx:IsShown() and math.abs(E.skillDraft[2].x)<.01,"center snap")
    x=9*E.pixel/E.cursor E:Drag()
    assert(E.gx:IsShown() and math.abs(E.skillDraft[2].x)<.01,"snap hysteresis")
    local alt=IsAltKeyDown
    function IsAltKeyDown() return true end
    E:Drag()
    assert(calls==2 and not E.gx:IsShown() and not E.gy:IsShown())
    assert(math.abs(E.skillDraft[2].x-9*E.pixel)<.01,"Alt releases snap")
    E.SnapRect,IsAltKeyDown=snap,alt
    E:Key("ESCAPE")
    assert(not E.drag and not E.skillDraft and not E.gx:IsShown())
    fire(hit,"OnMouseDown") x=120 fire(hit,"OnMouseUp")
    assert(not E.drag and E.skillDraft[2].moved)
    local prev=E.skillDraft[2].x
    E:Key("RIGHT") assert(E.skillDraft[2].x>prev)
    E:Undo() assert(E.skillDraft[2].x==prev)
    I:Close()
    assert(not A.db.groups[2].moved and not E.skillDraft and not hit:IsShown())
    -- The manager owns only the four groups. No HUD tools or other frames.
    A:Move(true)
    local s=I.skills
    assert(I.mode==s and s~=E and not E.view:IsShown() and not E.items)
    assert(A.done:IsShown() and not A.owner and A.hudOwner==s and table.getn(s.items)==4)
    assert(s.Drag==E.Drag and s.SnapRect==E.SnapRect and s.Wheel==E.Wheel)
    local b=s.skillRows[2].box
    assert(b~=hit and b:IsShown() and b.selection:IsShown() and b.testSelected)
    arg1="LeftButton" fire(b,"OnMouseDown")
    assert(s.drag and s.drag.a==s.skillRows[2] and not E.drag)
    assert(table.getn(s.drag.targets)>3 and not E.items)
    local start=x
    s.snap,s.dist,s.gridSnap=true,7,false
    x=start+4*s.pixel/s.cursor s:Drag()
    assert(s.gx:IsShown() and math.abs(A.preview[2].x)<.01)
    x=start+9*s.pixel/s.cursor s:Drag()
    assert(s.gx:IsShown() and math.abs(A.preview[2].x)<.01)
    function IsAltKeyDown() return true end
    s:Drag()
    assert(not s.gx:IsShown() and math.abs(A.preview[2].x-9*s.pixel)<.01)
    IsAltKeyDown=alt
    s:Key("ESCAPE")
    assert(not s.drag and not A.preview[2].moved)
    local other=s.skillRows[3].box
    fire(other.caption,"OnMouseDown") fire(other.caption,"OnMouseUp")
    assert(s.selected==s.skillRows[3] and A.done.id==3 and other.testSelected and s.grip:IsShown())
    local initialWidth=other:GetWidth()
    arg1=1 fire(other,"OnMouseWheel")
    assert(A.preview[3].size==42 and A.db.groups[3].size==40)
    assert(other:GetWidth()>initialWidth and other:GetWidth()==A.groups[3]:GetWidth())
    local ctrl=IsControlKeyDown
    function IsControlKeyDown() return true end
    s:Key("Z") assert(A.preview[3].size==40)
    s:Key("Y") assert(A.preview[3].size==42)
    IsControlKeyDown=ctrl
    local beforeGrip=other:GetWidth()
    arg1="LeftButton" fire(s.grip,"OnMouseDown")
    assert(s.slide)
    x=x+20/s.cursor fire(s.grip,"OnMouseUp")
    assert(not s.slide and A.preview[3].size>42 and other:GetWidth()>beforeGrip)
    click(A.done.selector) click(A.done.menu.rows[1])
    assert(s.selected==s.skillRows[1] and s.selected.box.testSelected)
    -- A saved bar width must not turn wheel zoom into a height-only change.
    local bars=s.skillRows[4]
    A.preview[4].width=180
    s:Select(bars)
    assert(bars.w==180 and bars.h==30)
    arg1=1 fire(s.grip,"OnMouseWheel")
    assert(bars.w==190 and bars.h==32 and bars.box:GetWidth()==bars.w,"custom timer width "..bars.w)
    arg1=-1 fire(bars.box.caption,"OnMouseWheel")
    assert(bars.w==180 and bars.h==30)
    arg1="LeftButton" fire(s.grip,"OnMouseDown")
    local startX=x
    x=startX+12/s.cursor s:Slide()
    assert(bars.w==190 and bars.h==32)
    x=startX+24/s.cursor fire(s.grip,"OnMouseUp")
    assert(bars.w==200 and bars.h==34)
    function IsControlKeyDown() return true end
    s:Key("Z") assert(bars.w==180 and bars.h==30)
    IsControlKeyDown=ctrl
    A.preview[4].width=440
    A.done:Refresh()
    arg1=1 fire(bars.box,"OnMouseWheel")
    assert(bars.w==440 and bars.h==32)
    arg1=-1 fire(bars.box,"OnMouseWheel")
    assert(bars.w==430 and bars.h==30)
    A.preview[4].width=120
    A.done:Refresh()
    assert(bars.w==120)
    fire(bars.box,"OnMouseWheel")
    assert(bars.w==120 and bars.h==28)
    assert(not A.db.groups[4].width)
    A:Simulate("combat") assert(not s.grip:IsShown() and not b:IsShown())
    A:Simulate("combat") assert(s.grip:IsShown() and b:IsShown())
    click(A.done.cancel)
    assert(not I.mode and not A.moving and not A.hudOwner and A.db.groups[3].size==40)
    assert(not A.db.groups[4].width and A.db.groups[4].size==30)
    -- Populated groups use real slot geometry, never the empty footprint.
    local original=A.db
    A.db=A:Defaults()
    for i,g in ipairs(A.db.groups) do
        g.limit,g.vertical,g.reverse=2,i==2 or i==3,true
        if i==4 then g.x,g.width=0,180 end
        for j=1,3 do
            table.insert(A.db.items,{group=i,name="Test"..i..j,kind=i<3 and "spell" or "buff",rules={}})
        end
    end
    A:Move(true)
    for i,a in ipairs(s.skillRows) do
        local g=A.db.groups[i]
        s:Select(a)
        local w0,h0=a.w,a.h
        arg1=1 fire(a.box,"OnMouseWheel")
        local slot=a.f.pool[1]
        local size=g.size+2
        assert(slot:GetHeight()==size and slot:GetWidth()==(i==4 and 190 or size))
        assert(a.w==2*slot:GetWidth()+g.gap and a.h==2*size+g.gap)
        assert(a.box:GetWidth()==a.w and a.box:GetHeight()==a.h)
        arg1=-1 fire(a.box,"OnMouseWheel")
        assert(a.w==w0 and a.h==h0)
    end
    local g=A.preview[4]
    g.barHeight,g.barColor,g.gap=40,0,0
    A.done:Refresh()
    local row=A.groups[4]
    local first,third=row.pool[1],row.pool[3]
    assert(first.bar:GetHeight()==40 and first:GetHeight()>=40+2*first.bar.barPixel)
    assert(third.y==first:GetHeight() and row:GetHeight()==2*third.y)
    assert(s.skillRows[4].box:GetHeight()==row:GetHeight())
    arg1=1 fire(s.skillRows[4].box,"OnMouseWheel")
    assert(g.size==32 and first.bar:GetHeight()==40 and first.box:GetHeight()==32)
    click(A.done.cancel)
    A.db=original
    arg1,GetCursorPosition=old,cursor
    UIParent.GetWidth,UIParent.GetHeight=width,height
end
for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({.8,1}) do direct(res[1],res[2],scale) end
end
screen(1366,768,1)
DFUI.TrySetTexture,E.SelectionArt=probe,art
I.skills.SelectionArt=art
A.lastHUDGroup=nil
local function begin()
    I:Open("editor")
    assert(I.mode==E and E.skillCheck)
    assert(A.hudOwner==E and A.groups[4]:IsShown() and not A.moving)
    E.simpleView=false
    E:Refresh()
    assert(E.skillCheck:IsShown())
    click(E.skillCheck)
    assert(A.moving and A.owner==E and A.done:IsShown())
    click(A.done.controls.size.plus)
    assert(A.preview[1].size==52 and A.db.groups[1].size==50)
    click(A.done.preview) click(A.done.menu.rows[2])
    assert(A.simEnd)
    click(A.done.save)
    assert(not A.simEnd and A.hudOwner==E and A.groups[1]:IsShown())
    assert(not A.moving and E.skillDraft[1].size==52 and A.db.groups[1].size==50)
end
begin()
assert(A.groups[1]:GetHeight()==52)
E:RevertMoves()
assert(not E.skillDraft and A.groups[1]:GetHeight()==50)
I:Close()
assert(not E.skillDraft and A.db.groups[1].size==50)
assert(not A.hudOwner and not A.groups[4]:IsShown())
begin()
click(E.saveButton)
assert(not I.mode and not E.skillDraft and A.db.groups[1].size==52)
-- Both entry points must share the character layout without sharing windows.
local buff=A:Add({kind="buff",name="Fort",icon="Icons\\Fort1"},4)
assert(A.running)
I:Open("editor")
assert(A.bound[buff])
local old=arg1
local box=E.skillRows[4].box
arg1="LeftButton" fire(box,"OnMouseDown") fire(box,"OnMouseUp")
arg1=1 fire(box.caption,"OnMouseWheel") arg1=old
assert(A.db.groups[4].size==30 and A.bound[buff]:GetHeight()==32)
assert(A.bound[buff]:GetWidth()==230 and box:GetWidth()==230 and not A.db.groups[4].width)
E:SkillOptions(4)
click(A.done.more)
click(A.done.controls.barHeight.plus)
assert(A.preview[4].barHeight==14)
click(A.done.save)
assert(E.skillDraft[4].barHeight==14 and not A.db.groups[4].barHeight)
assert(A.bound[buff].bar:GetHeight()==14)
click(E.saveButton)
assert(not I.mode and not E.skillRows and not box:IsShown() and A.db.groups[4].size==32)
assert(A.db.groups[4].width==230 and A.db.groups[4].barHeight==14)
A:Options()
click(A.options.move)
assert(I.mode==I.skills and I.skills.selected.value==32 and A.done.id==4)
assert(not E.view:IsShown() and not A.options:IsShown())
I.skills:Key("LEFT")
local soloX=A.preview[4].x
assert(soloX~=A.db.groups[4].x)
local tabs=GetNumSpellTabs
function GetNumSpellTabs() return 0 end
click(A.done.save)
GetNumSpellTabs=tabs
assert(not I.mode and not A.moving and A.db.groups[4].x==soloX)
assert(A.panel:IsShown())
click(A.panel.gear)
local edit
for i=1,A.panel.menu.count do
    local r=A.panel.menu.rows[i]
    if r.label:GetText()==A.L.edit then edit=r end
end
click(assert(edit))
assert(I.mode==I.skills and A.done:IsShown() and not E.view:IsShown() and not A.panel:IsShown())
click(A.done.cancel)
assert(not I.mode and not A.hudOwner and not A.done:IsShown())
I:Open("editor")
E:Select(E.skillRows[4])
assert(E.selected.box==box and E.selected.value==32)
click(E.minor)
assert(A.owner==E and A.preview[4].size==32 and A.done.id==4)
click(A.done.cancel)
arg1="LeftButton" fire(box,"OnMouseDown") fire(box,"OnMouseUp")
E:ToggleLock()
arg1=1 fire(box,"OnMouseWheel")
assert(not E.skillDraft)
E:ToggleLock()
fire(box,"OnMouseWheel")
E:Key("LEFT")
local savedX=E.skillDraft[4].x
assert(E.selected.value==34 and savedX~=A.db.groups[4].x)
click(E.saveButton)
assert(not I.mode and A.db.groups[4].x==savedX and A.db.groups[4].size==34)
assert(A.db.groups[4].width==240)
assert(not DFUI_FRAMEPOS.DFUISkillGroup4)
arg1=old
-- Use the normal HUD collection and hit overlay. Model the actual anchor
-- orientations used by a minimap child and by the shared position saver.
local id="DFUISkillAlertButton"
A:RefreshShortcut()
local b=assert(A.shortcut)
function b:GetPoint() return self.anchor,self.relative,self.point,self.x,self.y end
function b:GetEffectiveScale() return self:GetScale()*UIParent:GetEffectiveScale() end
function b:IsVisible() return self:IsShown() end
function b:GetLeft()
    local sw=DFUI:GetScreenSizeFor(self)
    if self.relative==Minimap then return Minimap:GetLeft()+self.x-self:GetWidth()/2 end
    if string.find(self.anchor,"RIGHT") then return sw+self.x-self:GetWidth() end
    if string.find(self.anchor,"LEFT") then return self.x end
    return self.x+(self.point=="BOTTOMLEFT" and 0 or sw/2)-self:GetWidth()/2
end
function b:GetTop()
    local sw,sh=DFUI:GetScreenSizeFor(self)
    if self.relative==Minimap then return Minimap:GetBottom()+self.y+self:GetHeight()/2 end
    if string.find(self.anchor,"TOP") then return sh+self.y end
    if string.find(self.anchor,"BOTTOM") then return self.y+self:GetHeight() end
    return self.y+(self.point=="BOTTOMLEFT" and 0 or sh/2)+self:GetHeight()/2
end
function b:GetRight() return self:GetLeft()+self:GetWidth() end
function b:GetBottom() return self:GetTop()-self:GetHeight() end
function b:GetCenter() return self:GetLeft()+self:GetWidth()/2,self:GetBottom()+self:GetHeight()/2 end
local function near(x,y) return math.abs(x-y)<.01 end
local function dragWatch()
    I:Open("editor")
    local a=assert(E.byId[id],"watch missing from HUD")
    assert(a.f==b and a.common and a.category==5 and a.box:IsShown())
    E:Panel("list")
    E.search:SetText("怀表") E:Filter()
    assert(E.rows[1].item==a)
    E:Panel(nil)
    local prev,old=GetCursorPosition,arg1
    local x,y=100,100
    function GetCursorPosition() return x,y end
    arg1="LeftButton"
    local ix,iy=a.x,a.y
    E.snap=false
    fire(a.box,"OnMouseDown")
    assert(E.drag and E.selected==a)
    x,y=x-110/E.cursor,y-70/E.cursor
    fire(a.box,"OnMouseUp")
    GetCursorPosition,arg1=prev,old
    assert(not E.drag and a.dirty and near(a.x,ix-110) and near(a.y,iy+70))
    assert(not DFUI_FRAMEPOS[id] and not A.db.shortcutPos)
    return b:GetCenter()
end
local bx,by=b:GetCenter()
dragWatch()
I:Close()
local cx,cy=b:GetCenter()
assert(near(bx,cx) and near(by,cy) and b.relative==Minimap and not DFUI_FRAMEPOS[id])
local x,y=dragWatch()
A:RefreshShortcut()
local tx,ty=b:GetCenter()
assert(near(tx,x) and near(ty,y))
E:Undo()
assert(b.relative==Minimap or near(b:GetLeft(),bx-b:GetWidth()/2))
E:Undo(true)
local base=b:GetScale()
E:Zoom(1)
assert(b:GetScale()>base)
x,y=b:GetCenter()
click(E.saveButton)
assert(not I.mode and DFUI_FRAMEPOS[id] and DFUI_FRAMEPOS[id].point)
local function kept()
    local a,bottom=b:GetCenter()
    assert(near(x,a) and near(y,bottom),"watch position drift")
end
kept()
A:RefreshShortcut()
kept()
A.db.hideShortcut=true
A:RefreshShortcut()
I:Open("editor")
assert(not E.byId[id])
I:Close()
A.db.hideShortcut=nil
A:RefreshShortcut()
kept()
b:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
DFUI:RestoreFramePositions()
kept()
local lib=E:CurrentLibrary()
local active=DFUI_FRAMEPOS[id]
fire(b,"OnMouseDown") fire(b,"OnDragStart") fire(b,"OnDragStop") fire(b,"OnClick")
kept()
assert(A.db.enabled and not A.db.shortcutPos and DFUI_FRAMEPOS[id]==active)
local replay=E.ReplayLayout
E.ReplayLayout=function() error("combat exit replayed the entire HUD") end
A.db.watchCombat=true
event="PLAYER_REGEN_DISABLED" fire(b,"OnEvent") assert(not b:IsShown())
event="PLAYER_REGEN_ENABLED" fire(b,"OnEvent") assert(b:IsShown())
A.db.watchCombat=nil
E.ReplayLayout=replay
kept()
DFUI:RestoreFramePositions()
kept()
A:ResetShortcut()
assert(b.relative==Minimap and not DFUI_FRAMEPOS[id] and not A.db.shortcutPos)
assert(base==b:GetScale() and not lib.positions[id] and not lib.hudScales[id])
A.db.shortcutPos={x=.48,y=.56}
A:RefreshShortcut()
x,y=UIParent:GetWidth()*.48,UIParent:GetHeight()*.56
kept()
I:Open("editor")
I:Close()
kept()
log("PASS skill HUD save and cancel")
