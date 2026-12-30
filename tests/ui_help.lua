-- Run in an isolated addon copy. Reuse the public settings harness before it writes test values.
local f=assert(io.open("tests/ui_settings.lua"))
local src=f:read("*a")
f:close()
local start=assert(string.find(src,"DFUI.tempDB.Shield.shieldAlpha=",1,true))
local harness=assert(loadstring(string.sub(src,1,start-1).."return log,run,fire,frames"))
local log,run,fire,frames=harness()
local w,h,scale=tonumber(arg[4]),tonumber(arg[5]),tonumber(arg[6])
function UIParent:GetWidth() return w/scale end
function UIParent:GetHeight() return h/scale end
function UIParent:GetEffectiveScale() return scale end
local original=GetCVar
function GetCVar(k)
    if k=="gxResolution" then return w.."x"..h end
    if k=="uiScale" then return tostring(scale) end
    if k=="useUiScale" then return "1" end
    return original(k)
end
-- Predictable advances, not actual font rendering.
local make=CreateFrame
function CreateFrame(kind,name,parent)
    local b=make(kind,name,parent)
    function b:GetStringWidth()
        local text=string.gsub(string.gsub(tostring(self:GetText() or ""),"|c%x%x%x%x%x%x%x%x",""),"|r","")
        local _,ascii=string.gsub(text,"[%z\1-\127]","")
        local _,wide=string.gsub(text,"[\192-\255]","")
        return (self.fontSize or 12)*(ascii*.56+wide)
    end
    if not kind then
        function b:GetHeight()
            if self.h then return self.h end
            local lines=self.w and self.w>0 and math.ceil(self:GetStringWidth()/self.w) or 1
            return math.max(1,lines)*((self.fontSize or 12)+2)
        end
    end
    return b
end
run("Gui-base")
local base=DFUI.gui.Base
run("Gui-mods")
run("Gui-elem")
local S=DFUI.gui.Settings
GameTooltip=CreateFrame()
function GameTooltip:IsOwned(f) return self.owner==f and self:IsShown() end
function GameTooltip:SetOwner(f,side) self.owner,self.side=f,side end
function GameTooltip:AddLine(line) self.body=line end
run("Gui-assist")
run("Gui-superwow")
local sw=DFUI.gui.SuperWoW
if scale==.8 then
    -- A direct visit before the extension is detected must not lock out the real page.
    S:EnsureSettingsTab(6)
    assert(sw.waiting and not sw.init and S:LocalReason(S.entries["SuperWoW.fov"]))
    assert(not sw.warning and sw.status:IsShown())
    assert(sw.status:GetText()==DFUI.L("未检测到 SuperWoW — 请在登录器中开启增强模式"))
    local status=sw.status
    local count=table.getn(frames)
    S:EnsureSettingsTab(6)
    assert(sw.status==status and count==table.getn(frames))
end
SUPERWOW_VERSION=1
-- Indexing, searching and ordinary page visits must not construct these panels.
assert(not DFUI.Assist.guiBuilt and not DFUI.gui.SuperWoW.init)
-- Exercise real search handlers before the unit controls exist.
do
    local master,child=S.entries["Player.textShow"],S.entries["Player.textMaxShow"]
    local target=S.entries["Player.healthSize"]
    local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
    assert(target.pendingKind and not target.widget and not master.widget)
    -- A cold search must not open a page, bypass a warning or lose its value.
    local history=S.entries["Chat.history"]
    assert(history.pendingKind and not history.widget)
    local previous=S:Values(history)
    S:Shortcut("Chat","history",true)
    S:Open(history.id)
    local toggle=S.rows[1].toggle
    assert(S.rows[1].entry==history and toggle:IsShown())
    toggle:SetChecked(false)
    fire(toggle,"OnClick")
    assert(S.confirm:IsShown() and S:Values(history) and not history.widget)
    fire(S.confirm.no,"OnClick")
    S:Shortcut("Chat","history",previous)
    S:Dismiss()
    base:SelectTab(10)
    assert(history.widget and (not not history.widget:GetChecked())==previous)
    S:Open(child.id)
    local row=S.rows[1]
    assert(row.entry==child and row.toggle:IsShown() and row.parentLink.entry==master)
    local before=S:Values(child)
    row.toggle:SetChecked(not before)
    fire(row.toggle,"OnClick")
    assert(S:Values(child)==not before and not child.widget)
    S:Shortcut("Player","textShow",false)
    assert(not row.toggle:IsShown() and row.parentLink.entry==master and not master.widget)
    S:Shortcut("Player","textShow",true)
    S:Open(target.id)
    local path=target.path
    assert(row.entry==target and not target.widget and not S:Reason(target))
    if scale==1 then
        fire(row,"OnClick")
        assert(S.selected==target and base.selectedTab==14)
    else
        S:Dismiss()
        base:SelectTab(14)
    end
    assert(target.widget and not target.pendingKind and target.top and target.path==path)
    assert((not not child.widget:GetChecked())==not before and not child.widget.isDisabled)
    S:Shortcut("Player","textMaxShow",before)
    local widget=target.widget
    base:SelectTab(10)
    base:SelectTab(14)
    assert(target.widget==widget and DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
end
-- The two scale cases cover direct navigation and jumping from a search.
do
    local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
    local ids={"Assist.autoRoll","SuperWoW.fov","Micro.microScale","Bags.bagScale","Xprep.barFont","Map.mapAlpha",
        "GUI-Dragonflight.globalFont","Bars.barsColor","Nameplates.renderMode","GuildRegistrar.enabled"}
    for _,id in ipairs(ids) do
        local r=assert(S.entries[id],id)
        assert(r.pendingKind and not r.widget,id)
        S:Open(id)
        assert(S.rows[1].entry==r and not r.widget,id)
        if r.tab==17 or r.tab==6 then assert(not S.rows[1].toggle:IsShown(),id) end
        if scale==1 then
            fire(S.rows[1],"OnClick")
            assert(S.selected==r,id)
        else
            S:Dismiss()
            base:SelectTab(r.tab)
        end
        assert(base.selectedTab==r.tab and r.widget and r.top and not r.pendingKind,id)
        if r.tab==6 then
            assert(sw.init and not sw.waiting and not sw.warning)
            assert(string.find(sw.status:GetText(),"SuperWoW v1",1,true))
        end
        local widget=r.widget
        base:SelectTab(10)
        base:SelectTab(r.tab)
        assert(r.widget==widget,id)
    end
    assert(S.plateButton and S.plateButton.parent==base.scrollChildren[9])
    assert(DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
end
local info,warn,modules,assist,super,ordinary=0,0,0,0,0,0
local function checkHover(r,widget)
    local value=DFUI:GetTempDB(r.m,r.k)
    fire(widget,"OnEnter")
    assert(GameTooltip:IsOwned(widget) and GameTooltip:GetText()==S:Title(r),r.id)
    assert(string.find(GameTooltip.body,S:Detail(r),1,true),r.id)
    fire(widget,"OnLeave")
    assert(not GameTooltip:IsOwned(widget) and DFUI:GetTempDB(r.m,r.k)==value,r.id)
end
for id,r in pairs(S.entries) do
    local row=S.elements.controls[id]
    if r.icon=="info" then info=info+1 end
    if r.icon=="warning" then
        warn=warn+1
        assert(r.caption and r.caption:GetText()==DFUI.L(r.status) and r.caption:IsShown(),id)
    end
    if r.icon then
        assert(r.help.w==24 and r.help.h==24 and r.help.parent==r.widget.parent,id)
        if r.widget.label then assert(-r.widget.hit[2]<=r.help.x+5,id) end
        checkHover(r,r.help)
    end
    if row and r.note~="" and id~="Chat.history" then
        assert(not row.note and row.desc:GetText()~=S:Detail(r),id)
        checkHover(r,r.widget)
        ordinary=ordinary+1
    elseif r.tab==4 and r.widget then
        checkHover(r,r.widget)
        modules=modules+1
    elseif r.tab==17 and r.widget and r.widget.label and r.k~="masterOn" then
        assert(not r.widget.assistDesc and r.rowHeight>=34,id)
        checkHover(r,r.widget)
        assist=assist+1
    elseif r.tab==6 and r.widget and r.note~="" then
        checkHover(r,r.widget)
        super=super+1
    end
end
log("COVERAGE",ordinary,assist,super,modules,info,warn)
assert(ordinary>=30 and assist==27 and super==11 and modules==65 and info==10 and warn==6)
for _,id in ipairs({"Loot.autoloot","Loot.autopickup_bop"}) do
    local r=assert(S.entries[id])
    assert(r.widget.dfItems and table.getn(r.widget.dfItems)==3)
    checkHover(r,r.widget)
end
assert(not S.entries["SuperWoW.shiftloot"] and not S.entries["Assist.autoBoP"])
for _,id in ipairs({"Shield.shieldSuppressCutout","Loot.extend_quality","Assist.uiAttackBar"}) do
    local r=S.entries[id]
    base:SelectTab(r.tab)
    S:RevealTopic(r,true,true)
    for _,narrow in ipairs({false,true,false}) do
        S:PreviewColumns(narrow,0)
        assert(r.help.x+24<=r.widget.parent.w-30 and r.rowHeight>=34,id)
        if r.widget.dfInline then
            assert(-r.widget.hit[1]<=8 and r.widget.x-r.help.x>=24,id)
            checkHover(r,S.elements.controls[id].reason)
        end
    end
end
local r=S.entries["Assist.autoRelease"]
local b,stored=r.help,DFUI.tempDB.Assist.autoRelease
local calls=0
local function previous() calls=calls+1 end
ToggleGameMenu=previous
b.x,b.y=w-24,h-24
fire(b,"OnEnter")
assert(GameTooltip.side=="ANCHOR_LEFT")
local first=table.getn(frames)+1
fire(b,"OnClick")
local pin=frames[first]
assert(pin.owner==b and pin:IsShown() and not GameTooltip:IsOwned(b))
assert(pin.x>=0 and pin.x+pin.w<=UIParent:GetWidth() and pin.y>=0 and pin.y+pin.h<=UIParent:GetHeight())
GameTooltip:SetOwner(base) GameTooltip:Show()
fire(b,"OnLeave")
assert(GameTooltip:IsOwned(base) and pin:IsShown())
ToggleGameMenu()
assert(calls==0 and not pin:IsShown() and ToggleGameMenu==previous)
fire(b,"OnClick") fire(b,"OnClick")
assert(not pin:IsShown() and ToggleGameMenu==previous)
fire(b,"OnClick") fire(pin.close,"OnClick")
assert(not pin:IsShown() and ToggleGameMenu==previous)
fire(b,"OnClick") b.y=b.y-1 fire(pin,"OnUpdate")
assert(not pin:IsShown() and ToggleGameMenu==previous)
fire(b,"OnClick") base:SetScrollPosition(base.currentScroll+1)
assert(not pin:IsShown())
fire(b,"OnClick") base:SelectTab(4)
assert(not pin:IsShown())
fire(b,"OnClick") b:Hide()
assert(not pin:IsShown() and DFUI.tempDB.Assist.autoRelease==stored)
local compare=S.entries["ItemCompare.showDelta"]
DFUI.tempDB.ItemCompare.enableItemCompare=false
S.elements:RefreshDependencies()
local _,explain=compare.help.provider()
assert(string.find(explain,DFUI.L("请先开启"),1,true) and string.find(explain,DFUI.L("默认值"),1,true)
    and string.find(explain,DFUI.L("绿色表示增加，红色表示减少。只计固定属性，不含天赋、触发效果和套装联动。"),1,true))
assert(string.find(S.entries["ItemCompare.enableItemCompare"].desc:GetText(),DFUI.L("已关闭 · 子项保留原值"),1,true))
assert(not DFUI.tempDB.ItemCompare.enableItemCompare)
local loot=S.entries["Loot.extend_quality"]
S:Describe(loot)
assert(string.find(loot.search,"最高品质",1,true) and string.find(loot.search,"loot.extend_quality",1,true))
DFUI.tempDB.Player.textShow=false
S.elements:RefreshDependencies()
assert(S:Prerequisite(S.entries["Shield.shieldShowText"])=="Player.textShow")
assert(string.find(S.entries["Shield.shieldShowText"].desc:GetText(),DFUI.L("请先开启玩家数值"),1,true))
log("PASS help",GetLocale(),arg[2],w,h,scale)
