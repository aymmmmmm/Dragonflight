-- Exercise presentation in the same workspace used by the settings pages.
local log=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
function GameTooltip:AddLine(line) self.body=(self.body or "")..line end
local function contains(text,part,id)
    assert(text and part and part~="" and string.find(text,part,1,true),id.." / "..tostring(part))
end
assert(table.getn(W.dashboard.links)==10)
for _,button in ipairs(W.dashboard.links) do
    assert(not button.detail and button:GetScript("OnClick"))
    GameTooltip.body=""
    fire(button,"OnEnter")
    assert(GameTooltip:IsOwned(button) and GameTooltip.body~="")
    fire(button,"OnLeave")
    assert(not GameTooltip:IsOwned(button))
end
local expected={hover=68,group=29,conditional=80,status=28,warning=13}
assert(S.hintModes["full.dfui.controlMarker"]=="conditional")
local groups={}
-- All of these controls can be pinned to the current dashboard.
W:Open("概览")
W:Clear()
for id,mode in pairs(S.hintModes) do
    local r=assert(S.entries[id],id)
    local g=assert(W.routes[id],id)
    expected[mode]=expected[mode]-1
    if r.pendingKind then S:EnsureSettingsTab(r.tab) end
    local brief=S:RowHint(r)
    local running=id=="Assist.masterOn" and DFUI.tempDB.Assist.masterOn
    if running then assert(brief=="",id)
    elseif mode=="warning" or mode=="status" then
        assert(brief and brief~="",id)
        if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
            assert(not string.find(brief,"[\228-\233][\128-\191][\128-\191]"),id)
        end
    else assert(brief=="",id) end
    if mode=="group" then
        groups[g]=true
    end
    local blocked=S:RowHint(r,"<offline>",true)
    contains(blocked,"<offline>",id)
    contains(blocked,DFUI.L(S.reasonText.reload),id)
    if mode=="warning" and id~="Loot.autopickup_bop" and not running then contains(blocked,brief,id) end
    W:Row(r,0)
    local row=assert(W.rows[id],id)
    local why=S:Reason(r)
    local shown=S:RowHint(r,why,W.pending[id])
    assert(row.hint:GetText()==shown,id)
    assert(not row.expand or not row.expand:IsShown(),id)
    if id=="Assist.masterOn" then assert(not row.warning or not row.warning:IsShown())
    elseif mode=="warning" then assert(row.warning:IsShown() and row.warning.w==16,id) end
    if mode=="hover" or mode=="group" then assert(shown=="",id) end
    GameTooltip.body=""
    fire(row,"OnEnter")
    assert(GameTooltip:IsOwned(row),id)
    if id=="Meter.enabled" then contains(GameTooltip.body,"/dfmeter",id) end
    if id=="GUI-Dragonflight.homeTimeColor" then contains(GameTooltip.body,DFUI.L("在档案与诊断 → 关于查看时间颜色"),id) end
    if id=="Loot.autoloot" then contains(GameTooltip.body,DFUI.L("按住 Shift 可快速拾取"),id) end
    local detail=S:Detail(r)
    if detail and detail~="" and r.note~=r.title then contains(GameTooltip.body,detail,id) end
    fire(row,"OnLeave")
    assert(not GameTooltip:IsOwned(row),id)
    W:Clear()
end
for mode,left in pairs(expected) do assert(left==0,mode) end
do
    local db,alerts=DFUI.tempDB.Auras,DFUI.SkillAlerts
    local watched={watchBars=true,watchNames="Alpha|Beta|Gamma",buffBarShowBuffs=true,buffBarMode="Buff Bar"}
    DFUI.tempDB.Auras=watched
    DFUI.SkillAlerts={db={enabled=true},items={
        {kind="buff",name="Alpha"},{kind="target",name="Beta"},{kind="buff",name="Beta",team=true},
        {kind="buff",name="Gamma",hidden=true}}}
    local function help(id)
        local r=assert(S.entries[id],id)
        GameTooltip.body=""
        S:SettingTip(W.dashboard.links[1],r)
        GameTooltip:Hide()
        return GameTooltip.body
    end
    local body=help("Auras.watchBars")
    contains(body,DFUI.L("技能提醒也在追踪"),"overlap")
    contains(body,"Alpha","personal rule")
    assert(not string.find(body,"Beta") and not string.find(body,"Gamma"))
    DFUI.SkillAlerts.db.enabled=false
    assert(not string.find(help("Auras.watchBars"),"Alpha"))
    DFUI.tempDB.Auras,DFUI.SkillAlerts=db,alerts
    contains(help("Meter.enabled"),DFUI.L("隐藏统计窗仍会记录战斗。关闭统计模块可停止记录。"),"meter")
    contains(help("Ui.lowHpWarn"),DFUI.L("低血量红边与危急闪屏和声音可同时生效。"),"health")
    local matches={}
    for _,r in ipairs(S:Find(DFUI.L("连击点"))) do matches[r.id]=true end
    assert(matches["ComboPoints.enabled"] and matches["full.nameplates.cpdisplay"],"combo point locations")
end
-- The same controls regain the inline notes of the classic pages.
W:Open("玩家")
W:Clear()
for g in pairs(groups) do
    W:Heading(g,0)
    assert(not g.help)
    W:Clear()
end
for _,id in ipairs({"Meter.enabled","GUI-Dragonflight.homeTimeColor","Loot.autoloot","Assist.masterOn"}) do
    local r=S.entries[id]
    W:Row(r,0)
    local row=W.rows[id]
    assert(row.hint:GetText()~="" and (not row.warning or not row.warning:IsShown()),id)
    W:Clear()
end
function IsShiftKeyDown() return false end
W:Open("SuperWoW")
W:Search("SuperWoW.clickthrough")
assert(W.resultRows[1] and W.resultRows[1]:IsShown())
W:ExitSearch()
local roll=S.entries["Assist.rollGray"]
local saved=DFUI.tempDB.Assist.rollGray
DFUI.tempDB.Assist.rollGray=0
local message,warning=S:RowHint(roll)
assert(warning and message==DFUI.L("选「放弃」会自动放弃物品"))
DFUI.tempDB.Assist.rollGray=2
assert(S:RowHint(roll)=="")
DFUI.tempDB.Assist.rollGray=saved
local master=DFUI.tempDB.Assist.masterOn
DFUI.tempDB.Assist.masterOn=false
assert(S:RowHint(S.entries["Assist.masterOn"])==DFUI.L("已暂停"))
DFUI.tempDB.Assist.masterOn=true
assert(S:RowHint(S.entries["Assist.masterOn"])=="")
-- Multiple pages, including the group bind confirmation which uses a composite row.
local old=DFUI.Tweaks.Clone(DFUI.tempDB.Assist)
DFUI.tempDB.Assist.masterOn=false
DFUI.tempDB.Assist.enabled=true
for _,id in ipairs(DFUI.Assist.order) do DFUI.tempDB.Assist[id]=true end
local applied=false
assert(W:GuardChoice("Assist","masterOn",true,function() applied=true end))
local modal=W.modal
local list=assert(modal.resume)
assert(list:IsShown() and table.getn(list.items)==table.getn(DFUI.Assist.order))
local index=0
while true do
    for _,label in ipairs(list.labels) do
        if label:GetText()~="" then
            index=index+1
            assert(label:GetText()==list.items[index])
        end
    end
    if not list.next:IsShown() then break end
    fire(list.next,"OnClick")
end
assert(index==table.getn(list.items) and index>6)
fire(list.prev,"OnClick")
DFUI.tempDB.Assist.autoSell=false
fire(modal.yes,"OnClick")
assert(not applied and not list.items and not DFUI.tempDB.Assist.masterOn)
DFUI.tempDB.Assist=old
DFUI.tempDB.Assist.masterOn=master
W:Search("Player.frameScale")
fire(S.edit,"OnTabPressed")
assert(W.resultIndex==1 and W.resultRows[1]:IsShown())
W:ExitSearch()
-- Verify the actual legacy tab, recycled list rows and input focus.
do
    local L=DFUI.L
    local function tip(w)
        GameTooltip.body=""
        fire(w,"OnEnter")
        assert(GameTooltip:IsOwned(w),"no tip")
        fire(w,"OnLeave")
        assert(not GameTooltip:IsOwned(w))
        return GameTooltip.body
    end
    W:Open("批量管理")
    local r=S.entries["Bags.enabled"]
    assert(string.find(tip(r.widget),S:Detail(r),1,true))
    W:Open("辅助功能")
    assert(string.find(tip(W.rows["Assist.masterOn"]),L("临时暂停辅助，不改变各项选择"),1,true))
    W:Open("档案")
    local p=base.scrollChildren[3].profile
    fire(p.newProfileBtn,"OnClick")
    assert(p.editBox:IsShown())
    fire(p.editBox,"OnEscapePressed")
    assert(not p.editBox:IsShown())
    fire(p.importBtn,"OnClick")
    local share=p.shareDialog
    assert(share:IsShown() and share.editBox:IsShown())
    fire(share.editBox,"OnEscapePressed")
end
log("PASS 218 home hints, classic inline notes, keyboard focus and 10 shortcuts",GetLocale(),arg[2])
