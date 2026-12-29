-- Runs in a temporary Dragonflight copy. Reuse its native frame fixture.
local report=print
local f=assert(io.open("tests/ui_talents.lua","r"))
local src=f:read("*a") f:close()
local cut=assert(string.find(src,"local init = DFUI.modules.Talents.func",1,true))
local base, frames, fire=assert(loadstring(string.sub(src,1,cut-1).."return CreateFrame,frames,fire"))()
function CreateFrame(kind,name,parent)
    local w=base(kind,name,parent)
    function w:IsShown() return not self.hidden end
    function w:Show()
        if self.hidden then self.hidden=false if self._scripts.OnShow then self._scripts.OnShow() end end
    end
    function w:Hide()
        if not self.hidden then self.hidden=true if self._scripts.OnHide then self._scripts.OnHide() end end
    end
    function w:GetText() return self.content end
    function w:GetStringWidth() return string.len(self.content or "")*5 end
    function w:GetFont() return "test",self.fontSize or 13,"" end
    function w:GetCheckedTexture() return nil end
    function w:CreateTexture() return base("Texture",nil,self) end
    return w
end
local function click(w) fire(w,"OnClick","LeftButton") end
local function find(s)
    for _,w in ipairs(frames) do if w.label and w.label.content==DFUI.L(s) then return w end end
    error("no button "..s)
end
function UnitAffectingCombat() end
function SpellIsTargeting() end
function CursorHasMoney() end
function CursorHasSpell() end
function CursorHasItem() end
function UIDropDownMenu_Initialize() end
DEFAULT_CHAT_FRAME={AddMessage=noop}
local A=assert(DFUI.ActionProfiles)
assert(not ABP_Talents and not ABP_LoadProfile and not ABP_Layout)
assert(not SlashCmdList.DFUIACTIONPROFILES,"command claimed before PLAYER_LOGIN")
local init=DFUI.modules.Talents.func
setfenv(init,DFUI:GetEnv()) init()
ToggleTalentFrame()
local entry=find("动作条方案")
local saves,loads=0,0
function A.Save(name) saves=saves+1 A.Profiles()[name]={spells={}} return true end
function A.Load(name, backup, clearConfirmed) assert(A.Profiles()[name] and clearConfirmed and not backup) loads=loads+1 return true end
click(entry)
local pane,modal=DFUITalentActionsPane,DFUITalentActionsConfirm
assert(pane:IsShown() and not modal:IsShown())
assert(find("删除").dfDisabled)
click(find("新建")) assert(modal:IsVisible() and pane.shield:IsVisible())
modal.input:SetText(" 武器 ") click(modal.ok)
assert(saves==1 and A.Profiles()["武器"] and not pane.shield:IsVisible())
click(find("新建")) modal.input:SetText("武器") click(modal.ok)
assert(saves==1 and modal:IsShown()) modal:Hide()
local first,cb,option,manage
for _, w in ipairs(frames) do
    if w.index==1 and w.dfMenuArrow then first=w end
    if not w.index and w.dfMenuArrow then manage=w end
    if w.label and w.label.content==DFUI.L("切换天赋成功后自动加载动作条") then cb=w end
end
assert(first and first.parent:IsShown() and cb)
assert(manage.point[4]+manage.w==15+first.point[4]+first.w)
for _,b in ipairs({first,manage}) do
    assert(b.dfMenuArrow.point[4]==-13 and b.dfMenuArrow.w==10)
    assert(b.text.point[1]=="LEFT" and b.text.point[4]==14)
    fire(b,"OnEnter") fire(b,"OnMouseDown") fire(b,"OnMouseUp") fire(b,"OnLeave")
    assert(not b.pressed)
end
click(first)
assert(first.dfMenuArrow.uv[3]>first.dfMenuArrow.uv[4])
for _, w in ipairs(frames) do if w.value=="武器" then option=w end end
click(assert(option)) cb:SetChecked(1)
assert(first.dfMenuArrow.uv[3]<first.dfMenuArrow.uv[4])
click(find("应用绑定"))
assert(A.DB().links[1]=="武器" and A.DB().enabled and loads==0)
do
    local list=A.Profiles()
    list.dps={spells={}}
    list.tank={spells={}}
    A.OnProfileLoaded("tank")
    click(entry)
    assert(manage.text.content=="tank")
    click(find("保存"))
    assert(modal.name=="tank")
    A.OnProfileLoaded("dps")
    assert(manage.text.content=="dps" and not modal:IsShown() and not pane.shield:IsShown())
    click(manage)
    A.OnProfileLoaded("tank")
    assert(not option.parent:IsShown() and manage.text.content=="tank")
    click(find("保存"))
    assert(modal.name=="tank" and saves==1 and loads==0)
    modal:Hide()
    click(entry)
    list.dps=nil list.tank=nil
    A.OnProfileLoaded("武器")
end
click(entry) click(find("保存")) click(modal.ok) assert(saves==2)
click(find("加载")) assert(modal.hint.content==DFUI.L("空方案将清空全部动作条。")) click(modal.ok) assert(loads==1)
click(find("删除")) click(modal.ok)
assert(not A.DB().links[1] and not A.Profiles()["武器"])
for i=1,10 do A.Profiles()["test"..i]={spells={}} end
A.DB().points[4]="0/0/51"
pane:Hide()
dofile("tests/panel_matrix.lua")(report,"DFUI action profiles",function(w,h)
    click(entry)
    assert(pane:GetHeight()==439 and pane:GetHeight()+37<555 and pane:GetWidth()<w)
    click(first)
    local menu=option.parent
    assert(menu:IsShown() and menu.more:IsShown())
    click(menu.more)
    assert(menu.offset==5)
    click(menu.entries[6])
    assert(not menu:IsShown())
    click(entry)
    assert(not pane:IsShown() and not A.DB().links[1])
end)
report("PASS DFUI panel, create, duplicate, binding, overwrite, load, delete")
