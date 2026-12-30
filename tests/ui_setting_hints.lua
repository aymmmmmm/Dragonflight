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
local expected={hover=68,group=31,conditional=79,status=28,warning=13}
local groups={}
W:Open("玩家")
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
        local _,body=S:GroupDetails(g)
        contains(body,S:Detail(r),id)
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
for g in pairs(groups) do
    W:Heading(g,0)
    assert(g.help and g.help:IsShown() and g.help.provider)
    fire(g.help,"OnEnter")
    assert(GameTooltip:IsOwned(g.help))
    fire(g.help,"OnLeave")
    W:Clear()
end
function IsShiftKeyDown() return false end
W:Open("SuperWoW")
assert(W.extensionNotice and W.rows["SuperWoW.clickthrough"].hint:GetText()=="")
W:Search("SuperWoW.clickthrough")
assert(not W.extensionNotice)
contains(W.resultRows[1].text:GetText(),DFUI.L("未检测到 SuperWoW"),"search")
fire(W.resultRows[1],"OnEnter")
assert(GameTooltip:IsOwned(W.resultRows[1]))
fire(W.resultRows[1],"OnLeave")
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
local row=W.resultRows[1]
assert(GameTooltip:IsOwned(row))
W:ExitSearch()
assert(not GameTooltip:IsOwned(row))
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
    assert(S:Title(S.entries["Assist.masterOn"])==L("辅助总开关"))
    assert(string.find(tip(W.rows["Assist.masterOn"]),L("临时暂停辅助，不改变各项选择"),1,true))
    W:Open("档案")
    local p=base.scrollChildren[3].profile
    assert(W.scope:GetText()==L("账号共享"))
    fire(p.newProfileBtn,"OnClick")
    for _,pair in ipairs({{"α头像test",7},{"  中文档案  ",4},{"abcdefghijk",11}}) do
        p.editBox:SetText(pair[1]) fire(p.editBox,"OnTextChanged")
        assert(p.editBoxLabel:GetText()==pair[2].." / 10")
    end
    assert(tip(p.editBox)==L("最多 10 个字符，回车创建，Esc 取消"))
    fire(p.editBox,"OnEscapePressed")
    assert(not p.editBox:IsShown() and not p.editBoxLabel:IsShown())
    fire(p.importBtn,"OnClick")
    local share=p.shareDialog
    assert(tip(share.modeBtn)~="" and share.hint:GetText()==L("确认导入后自动重载界面"))
    fire(share.editBox,"OnEscapePressed")
end
log("PASS 219 setting hints, group help, keyboard focus and 10 shortcuts",GetLocale(),arg[2])
