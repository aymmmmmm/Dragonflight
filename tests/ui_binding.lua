-- Reuse the TOC and widget fixtures, then exercise production events, with no game data.
local log=print
local f=assert(io.open("tests/ui_interaction.lua"))
local src=f:read("*a") f:close()
local start=assert(string.find(src,"local log=print",1,true))
local stop=assert(string.find(src,"local function click(label",1,true))
local prepare=assert(loadstring(string.sub(src,start,stop-1).." return frames,call,run"))
local frames,call,run=prepare()
DFUI:InitTempDB()
local I=DFUI.Interaction
local B=I.binding
GameTooltip=CreateFrame()
GameTooltip.AddLine=noop
local cursorX,cursorY,combat,shift=0,0,false,false
function GetCursorPosition() return cursorX,cursorY end
function UnitAffectingCombat() return combat end
function IsShiftKeyDown() return shift end
IsAltKeyDown=noop IsControlKeyDown=noop
function GetCVar(k) return k=="gxResolution" and "1280x768" or "1" end
local function fireEvent(frame,name,value)
    event=name call(frame,"OnEvent",value) event=nil
end
local function newFrame(name,x,y,w,h)
    local p=CreateFrame("Frame",name,UIParent)
    p:SetWidth(w) p:SetHeight(h)
    function p:SetPoint(a,parent,c,l,t) self.pt={a,parent,c,l,t} self.x,self.y=l,t end
    function p:GetNumPoints() return 1 end
    function p:GetPoint(i) return unpack(self.pt) end
    function p:GetLeft() return self.x end
    function p:GetRight() return self.x+self.width end
    function p:GetTop() return 768/self:GetScale()+self.y end
    function p:GetBottom() return self:GetTop()-self.height end
    p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
    return p
end
local keys={ACTIONBUTTON1={"1","CTRL-1"},ASSISTTARGET={"F"},TOGGLEWORLDMAP={"M"}}
local saves,writes,scope,fail=0,0,1
function GetCurrentBindingSet() return scope end
function GetBindingKey(cmd) return unpack(keys[cmd] or {}) end
function GetBindingAction(key)
    for cmd,ks in pairs(keys) do for _,k in ipairs(ks) do if k==key then return cmd end end end
    return ""
end
function GetNumBindings() return 2 end
function GetBinding(i) return i==1 and "ASSISTTARGET" or "TOGGLEWORLDMAP" end
function SetBinding(key,cmd)
    writes=writes+1
    if fail==key then return false end
    local old=keys[GetBindingAction(key)]
    if old then table.remove(old,old[1]==key and 1 or 2) end
    if cmd then keys[cmd]=keys[cmd] or {} table.insert(keys[cmd],key) end
    return true
end
function SaveBindings(which) assert(which==scope) saves=saves+1 end
local a1=newFrame("ActionButton1",82,560,36,36)
local a2=newFrame("ActionButton2",122,560,36,36)
local slots={[1]="寒冰箭"}
function ActionButton_GetPagedID(b) return b==a1 and 1 or 2 end
function HasAction(i) return slots[i]~=nil end
function GetActionText(i) return slots[i] end
function GetActionTexture(i) return "icon" end
a1:Hide() a2:Hide()
SlashCmdList.DFUIBIND()
assert(not I.mode and writes==0 and keys.ASSISTTARGET[1]=="F")
a1:Show() a2:Show()
SlashCmdList.DFUIBIND()
assert(I.mode==B and not B.current and B.save.dfDisabled and B.clear.disabled)
call(I.root,"OnKeyDown","Z")
assert(not B.conflict and B.pending.ACTIONBUTTON1[1]=="1")
call(B.rows[1],"OnEnter")
assert(not B.current and B.preview.button==a1)
do
    local crop=B.icon.SetTexCoord
    local uv
    function B.icon:SetTexCoord(...) uv=arg return crop(self,unpack(arg)) end
    call(B.rows[1],"OnClick")
    assert(B.icon.width==42 and B.icon.height==42)
    assert(uv and uv[1]==4/64 and uv[2]==60/64 and uv[3]==4/64 and uv[4]==60/64)
    B.icon.SetTexCoord=crop
    log("PASS quick binding: action icon crop and preserved size")
end
assert(B.current.button==a1 and not B.preview and not B.clear.disabled)
do
    assert(B.help:IsShown() and B.hint=="分页与姿态共用此键" and string.find(B.help.body,"更换技能"))
    local prior=ToggleGameMenu
    call(B.help,"OnClick")
    assert(ToggleGameMenu~=prior and B.pending.ACTIONBUTTON1[1]=="1")
    call(I.root,"OnKeyDown","ESCAPE")
    assert(ToggleGameMenu==prior and I.mode==B and B.current.button==a1 and writes==0)
end
assert(string.find(B.scopeText:GetText(),"等待按键",1,true))
call(B.rows[2],"OnEnter")
call(I.root,"OnKeyDown","Z")
assert(B.current.button==a1 and B.preview.button==a2 and B.pending.ACTIONBUTTON1[1]=="1")
call(B.rows[2],"OnLeave")
call(B.search,"OnEditFocusGained")
call(B.boxes[a2],"OnEnter")
assert(B.current.button==a1)
call(B.search,"OnEditFocusLost")
call(B.boxes[a2],"OnEnter")
assert(B.current.button==a2 and B.clear.disabled)
a2:Hide() B:Key("Z") assert(B.pending.ACTIONBUTTON2[1]=="")
a2:Show() B:Key("Z") assert(B.pending.ACTIONBUTTON2[1]=="Z" and not B.save.dfDisabled)
B:Capture("") assert(B.save.dfDisabled and B.clear.disabled)
call(I.root,"OnKeyDown","ESCAPE") assert(not I.mode and writes==0)
log("PASS: explicit target, search preview, input focus, hidden target and save/clear states")
I:Open("binding",a1)
slots[1]="冰霜新星"
B:Capture("F")
assert(B.conflict and B.title:GetText()==slots[1] and string.find(B.detail:GetText(),slots[1],1,true))
slots[1]="寒冰箭"
B:Confirm(true)
assert(not B.conflict and B.pending.ACTIONBUTTON1[1]=="1" and B.pending.ASSISTTARGET[1]=="F")
I:Close()
log("PASS: hidden action bars cannot select a system key, changed skills invalidate stale confirmations")
I:Open("binding",a2)
assert(B.current.button==a2)
call(I.root,"OnKeyDown","F")
assert(B.conflict.old=="ASSISTTARGET" and writes==0)
B:Confirm(false) assert(keys.ASSISTTARGET[1]=="F")
B:Capture("F") B:Confirm(true)
assert(B.pending.ACTIONBUTTON2[1]=="F" and B.pending.ASSISTTARGET[1]=="" and writes==0)
B:Key("ESCAPE") assert(not I.mode and writes==0)
I:Open("binding",a2)
call(B.search,"OnEditFocusGained")
B.search:SetText("CTRL-1") B:Filter()
assert(B.total==1 and B.rows[1].action.button==a1)
call(I.root,"OnKeyDown","P")
assert(B.pending.ACTIONBUTTON2[1]=="")
call(B.search,"OnEditFocusLost")
B:Capture("F") B:Confirm(true)
call(B.columns[2],"OnClick")
shift=true B:Key("Z") shift=false
B:Commit()
assert(GetBindingAction("F")=="ACTIONBUTTON2" and GetBindingAction("SHIFT-Z")=="ACTIONBUTTON2")
assert(GetBindingAction("M")=="TOGGLEWORLDMAP" and not keys.ASSISTTARGET[1] and saves==1 and not I.mode)
I:Open("binding",a1)
B:Capture("P")
fail="P" B:Commit()
assert(I.mode==B and saves==1 and keys.ACTIONBUTTON1[1]=="1" and keys.ACTIONBUTTON1[2]=="CTRL-1")
fail=nil scope=2 B:Commit() assert(saves==1)
scope=1 keys.UNRELATED={"P"} B:Commit()
assert(saves==1 and GetBindingAction("P")=="UNRELATED")
fireEvent(I.root,"PLAYER_REGEN_DISABLED") assert(not I.mode)
I:Open("binding",a1)
B:Capture("F") B:Confirm(true)
B:Capture("F")
B:Commit()
assert(saves==2 and keys.ACTIONBUTTON1[1]=="F" and keys.ACTIONBUTTON1[2]=="CTRL-1" and keys.ACTIONBUTTON2[1]=="SHIFT-Z")
I:Open("binding",a1)
call(B.boxes[a1],"OnMouseWheel",-1)
assert(B.pending.ACTIONBUTTON1[1]=="MOUSEWHEELDOWN")
call(B.boxes[a1],"OnMouseDown","Button4")
assert(B.pending.ACTIONBUTTON1[1]=="BUTTON4")
I:Close() assert(GetBindingAction("F")=="ACTIONBUTTON1")
log("PASS: staged dual bindings, conflicts, confirmation, search, scope guard, rollback, foreign changes, wheel and side buttons")
