local log=print
DFUI_TEST_HUD_SETTINGS=true
local E,I,parts,find,fire,click,screen=dofile("tests/ui_hud_parts.lua")
DFUI_TEST_HUD_SETTINGS=nil
local A=assert(DFUI.SkillAlerts)
A.db=A:Defaults()
A.db.enabled=true
A:Reset()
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
    click(A.done.simCooldown)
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
local prev,old=GetCursorPosition,arg1
local scale,ratio=UIParent:GetEffectiveScale(),DFUI:UIParentToFrameScale(b)
local mx,my=x*scale/ratio,y*scale/ratio
function GetCursorPosition() return mx,my end
arg1="LeftButton"
lib.meta.locks=lib.meta.locks or {}
lib.meta.locks[id]=true
fire(b,"OnMouseDown")
assert(not b.grabX)
lib.meta.locks[id]=nil
fire(b,"OnMouseDown")
mx,my=mx-40*scale,my-30*scale
fire(b,"OnDragStart")
fire(b,"OnDragStop")
GetCursorPosition,arg1=prev,old
x,y=x-40*ratio,y-30*ratio
kept()
assert(not A.db.shortcutPos and lib.positions[id].ox==DFUI_FRAMEPOS[id].ox)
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
